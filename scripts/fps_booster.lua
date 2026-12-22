--!strict
--========================================================
-- TNS SCRIPT | FPS BOOSTER & VISUAL OPTIMIZER
-- Engine terinspirasi dari Vesper v1.0.0 (by indogamer777)
-- Diperbarui: dedup queue, default OFF (aman), Liquid Glass UI,
-- auto-restore penuh saat fitur dimatikan / HUD di-unload.
--========================================================

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Parent.hud.config)
local State = require(script.Parent.Parent.hud.state)
local Utils = require(script.Parent.Parent.hud.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local addStroke = Utils.addStroke
local makeGlassCard = Utils.makeGlassCard

local SETTINGS_FILE = "TNS_FPSBooster.json"

local DEFAULTS: { [string]: any } = {
	-- Performance (default OFF agar tidak tiba-tiba menurunkan grafis saat HUD dibuka)
	LowerQualityLevel = false,
	LowerMeshDetail = false,
	DisableShadows = false,
	DisableParticles = false,
	DisablePostEffects = false,
	SimplifyLighting = false,
	RemoveGrass = false,
	ReduceInterpolation = false,
	DisableReverb = false,
	UnlockFPS = false,
	-- Visuals
	SmoothMaterials = false,
	RemoveTextures = false,
	SimplifyWater = false,
	DisableLights = false,
	-- Engine
	WorkBudgetMs = 2,
}

local BOOST_LIST = {
	{ "LowerQualityLevel", "Lower Quality Level", "Turunkan kualitas render ke minimum (Level01)" },
	{ "LowerMeshDetail", "Lower Mesh Detail", "Gunakan detail mesh terendah (Level00)" },
	{ "DisableShadows", "Disable Shadows", "Matikan GlobalShadows dan CastShadow pada part" },
	{ "DisableParticles", "Disable Particles", "Matikan ParticleEmitter, Trail, Beam, Fire, Smoke" },
	{ "DisablePostEffects", "Disable Post Effects", "Matikan Bloom, Blur, ColorCorrection, DoF, SunRays" },
	{ "SimplifyLighting", "Simplify Lighting", "Mode Compatibility tanpa diffuse/specular reflection" },
	{ "RemoveGrass", "Remove Grass", "Sembunyikan dekorasi rumput di Terrain" },
	{ "ReduceInterpolation", "Reduce Interpolation", "Aktifkan InterpolationThrottling di Workspace" },
	{ "DisableReverb", "Disable Reverb", "Matikan pemrosesan AmbientReverb" },
	{ "UnlockFPS", "Unlock FPS", "Lepas batas FPS (setfpscap 999 jika didukung executor)" },
}

local VISUAL_LIST = {
	{ "SmoothMaterials", "Smooth Materials", "Ubah material semua part menjadi SmoothPlastic" },
	{ "RemoveTextures", "Remove Textures", "Sembunyikan Decal dan Texture (Transparency = 1)" },
	{ "SimplifyWater", "Simplify Water", "Matikan gelombang dan refleksi air Terrain" },
	{ "DisableLights", "Disable Lights", "Matikan PointLight, SpotLight, dan SurfaceLight" },
}

-- Load saved settings
local S: { [string]: any } = {}
for k, v in pairs(DEFAULTS) do
	S[k] = v
end

pcall(function()
	local env: any = (getgenv and getgenv()) or _G
	local isfileFn = env.isfile or isfile
	local readfileFn = env.readfile or readfile
	if type(isfileFn) == "function" and type(readfileFn) == "function" and isfileFn(SETTINGS_FILE) then
		local decoded = HttpService:JSONDecode(readfileFn(SETTINGS_FILE))
		if type(decoded) == "table" then
			for k, v in pairs(DEFAULTS) do
				if type(decoded[k]) == type(v) then
					S[k] = decoded[k]
				end
			end
		end
	end
end)
S.WorkBudgetMs = math.clamp(math.floor(S.WorkBudgetMs), 1, 10)

local saveQueued = false
local function saveSettings()
	if saveQueued then
		return
	end
	saveQueued = true
	task.delay(0.5, function()
		saveQueued = false
		pcall(function()
			local env: any = (getgenv and getgenv()) or _G
			local writefileFn = env.writefile or writefile
			if type(writefileFn) == "function" then
				writefileFn(SETTINGS_FILE, HttpService:JSONEncode(S))
			end
		end)
	end)
end

-- Safe property helpers (fallback ke sethiddenproperty/gethiddenproperty jika tersedia)
local function gset(inst: Instance, prop: string, val: any)
	local ok = pcall(function()
		(inst :: any)[prop] = val
	end)
	if not ok then
		local env: any = (getgenv and getgenv()) or _G
		local fn = env.sethiddenproperty or sethiddenproperty
		if type(fn) == "function" then
			pcall(fn, inst, prop, val)
		end
	end
end

local function gget(inst: Instance, prop: string): any
	local ok, v = pcall(function()
		return (inst :: any)[prop]
	end)
	if ok then
		return v
	end
	local env: any = (getgenv and getgenv()) or _G
	local fn = env.gethiddenproperty or gethiddenproperty
	if type(fn) == "function" then
		local ok2, v2 = pcall(fn, inst, prop)
		if ok2 then
			return v2
		end
	end
	return nil
end

-- Global settings map
local GLOBALS: { [string]: () -> { { any } } } = {
	LowerQualityLevel = function()
		return { { settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01 } }
	end,
	LowerMeshDetail = function()
		return { { settings().Rendering, "MeshPartDetailLevel", Enum.MeshPartDetailLevel.Level00 } }
	end,
	DisableShadows = function()
		return { { Lighting, "GlobalShadows", false } }
	end,
	SimplifyLighting = function()
		return {
			{ Lighting, "Technology", Enum.Technology.Compatibility },
			{ Lighting, "EnvironmentDiffuseScale", 0 },
			{ Lighting, "EnvironmentSpecularScale", 0 },
		}
	end,
	RemoveGrass = function()
		return { { Workspace.Terrain, "Decoration", false } }
	end,
	ReduceInterpolation = function()
		return { { Workspace, "InterpolationThrottling", Enum.InterpolationThrottlingMode.Enabled } }
	end,
	DisableReverb = function()
		return { { SoundService, "AmbientReverb", Enum.ReverbType.NoReverb } }
	end,
	SimplifyWater = function()
		local t = Workspace.Terrain
		return {
			{ t, "WaterWaveSize", 0 },
			{ t, "WaterWaveSpeed", 0 },
			{ t, "WaterReflectance", 0 },
		}
	end,
}

local gOrig: { [string]: { { any } } } = {}
local function applyGlobal(key: string, on: boolean)
	local def = GLOBALS[key]
	if not def then
		return
	end
	if on then
		if gOrig[key] then
			return
		end
		local ok, list = pcall(def)
		if not ok or type(list) ~= "table" then
			return
		end
		local saved: { { any } } = {}
		for _, t in ipairs(list) do
			table.insert(saved, { t[1], t[2], gget(t[1], t[2]) })
			gset(t[1], t[2], t[3])
		end
		gOrig[key] = saved
	else
		local saved = gOrig[key]
		if not saved then
			return
		end
		gOrig[key] = nil
		for _, t in ipairs(saved) do
			if t[3] ~= nil then
				gset(t[1], t[2], t[3])
			end
		end
	end
end

local fpsOrig: number? = nil
local function applyFpsCap(on: boolean)
	local env: any = (getgenv and getgenv()) or _G
	local setCap = env.setfpscap or setfpscap
	local getCap = env.getfpscap or getfpscap
	if type(setCap) ~= "function" then
		return
	end
	if on then
		if not fpsOrig then
			local c = if type(getCap) == "function" then tonumber(getCap()) else 60
			fpsOrig = if c and c > 0 then c else 60
		end
		pcall(setCap, 999)
	elseif fpsOrig then
		pcall(setCap, fpsOrig)
		fpsOrig = nil
	end
end

-- Instance class mapping
type ClassRule = { feature: string, prop: string, value: any }
local CLASSMAP: { [string]: { ClassRule } } = {}
local INST_FEATURES: { [string]: boolean } = {}

local function registerRule(feature: string, classes: { string }, prop: string, value: any)
	INST_FEATURES[feature] = true
	for _, cls in ipairs(classes) do
		local list = CLASSMAP[cls]
		if not list then
			list = {}
			CLASSMAP[cls] = list
		end
		table.insert(list, { feature = feature, prop = prop, value = value })
	end
end

local PARTS = {
	"Part",
	"MeshPart",
	"WedgePart",
	"CornerWedgePart",
	"TrussPart",
	"UnionOperation",
	"SpawnLocation",
	"Seat",
	"VehicleSeat",
}

registerRule("DisableParticles", { "ParticleEmitter", "Trail", "Beam", "Fire", "Smoke", "Sparkles" }, "Enabled", false)
registerRule(
	"DisablePostEffects",
	{ "BloomEffect", "BlurEffect", "ColorCorrectionEffect", "DepthOfFieldEffect", "SunRaysEffect" },
	"Enabled",
	false
)
registerRule("DisableLights", { "PointLight", "SpotLight", "SurfaceLight" }, "Enabled", false)
registerRule("DisableShadows", PARTS, "CastShadow", false)
registerRule("SmoothMaterials", PARTS, "Material", Enum.Material.SmoothPlastic)
registerRule("RemoveTextures", { "Decal", "Texture" }, "Transparency", 1)

-- Weak-key original value storage & deduplicated time-budgeted queue
local orig: { [Instance]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
local inQueueApply: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local Q: { Instance } = {}
local QF: { any } = {}
local qh, qt = 1, 0
local alive = true
local started = false

local function pushQueue(inst: Instance, feature: string?)
	if not feature then
		if inQueueApply[inst] then
			return
		end
		inQueueApply[inst] = true
	end
	qt += 1
	Q[qt] = inst
	QF[qt] = if feature then feature else false
end

local function processInstance(inst: Instance, feature: any)
	local rules = CLASSMAP[inst.ClassName]
	if not rules then
		return
	end
	if feature then
		local saved = orig[inst]
		if not saved then
			return
		end
		for _, r in ipairs(rules) do
			if r.feature == feature then
				local val = saved[r.prop]
				if val ~= nil then
					saved[r.prop] = nil
					pcall(function()
						(inst :: any)[r.prop] = val
					end)
				end
			end
		end
	else
		inQueueApply[inst] = nil
		for _, r in ipairs(rules) do
			if S[r.feature] then
				local saved = orig[inst]
				if not saved or saved[r.prop] == nil then
					local ok, cur = pcall(function()
						return (inst :: any)[r.prop]
					end)
					if ok and cur ~= r.value then
						if not saved then
							saved = {}
							orig[inst] = saved
						end
						saved[r.prop] = cur
						pcall(function()
							(inst :: any)[r.prop] = r.value
						end)
					end
				end
			end
		end
	end
end

local function restoreFeature(feature: string)
	for inst in pairs(orig) do
		pushQueue(inst, feature)
	end
end

local function rescan(feature: string?)
	task.spawn(function()
		for _, root in ipairs({ Workspace, Lighting }) do
			local ok, list = pcall(root.GetDescendants, root)
			if ok then
				for i = 1, #list do
					if not alive or State.cleanedUp then
						return
					end
					local inst = list[i]
					local rules = CLASSMAP[inst.ClassName]
					if rules then
						for _, r in ipairs(rules) do
							if S[r.feature] and (not feature or r.feature == feature) then
								pushQueue(inst, nil)
								break
							end
						end
					end
					if i % 4000 == 0 then
						task.wait()
					end
				end
			end
		end
	end)
end

local function hasAnyInstanceFeature(): boolean
	for f in pairs(INST_FEATURES) do
		if S[f] then
			return true
		end
	end
	return false
end

local function onDescendantAdded(inst: Instance)
	if not alive or not hasAnyInstanceFeature() then
		return
	end
	local rules = CLASSMAP[inst.ClassName]
	if rules then
		for _, r in ipairs(rules) do
			if S[r.feature] then
				pushQueue(inst, nil)
				return
			end
		end
	end
end

local FPSBooster = {}

function FPSBooster.start()
	if started then
		return
	end
	started = true

	State.track(Workspace.DescendantAdded:Connect(onDescendantAdded))
	State.track(Lighting.DescendantAdded:Connect(onDescendantAdded))
	State.track(RunService.Heartbeat:Connect(function()
		if not alive or qh > qt then
			return
		end
		local budget = (S.WorkBudgetMs :: number) / 1000
		local t0 = os.clock()
		local n = 0
		while qh <= qt do
			local inst = Q[qh]
			local f = QF[qh]
			Q[qh] = nil
			QF[qh] = nil
			qh += 1
			processInstance(inst, f)
			n += 1
			if n % 16 == 0 and (os.clock() - t0) >= budget then
				break
			end
		end
		if qh > qt then
			Q, QF, qh, qt = {}, {}, 1, 0
		end
	end))

	-- Apply saved ON features
	local anyInst = false
	for k in pairs(GLOBALS) do
		if S[k] then
			applyGlobal(k, true)
		end
	end
	if S.UnlockFPS then
		applyFpsCap(true)
	end
	if hasAnyInstanceFeature() then
		anyInst = true
	end
	if anyInst then
		rescan(nil)
	end
end

function FPSBooster.setFeature(key: string, on: boolean)
	FPSBooster.start()
	S[key] = on
	saveSettings()

	if GLOBALS[key] then
		applyGlobal(key, on)
	end
	if key == "UnlockFPS" then
		applyFpsCap(on)
	end
	if INST_FEATURES[key] then
		if on then
			rescan(key)
		else
			restoreFeature(key)
		end
	end
	State.logActivity(string.format("FPS Booster • %s: %s", key, if on then "ON" else "OFF"), COLORS.AccentCyan)
end

function FPSBooster.restoreAll()
	for k in pairs(GLOBALS) do
		S[k] = false
		applyGlobal(k, false)
	end
	S.UnlockFPS = false
	applyFpsCap(false)
	for f in pairs(INST_FEATURES) do
		S[f] = false
	end
	for inst, saved in pairs(orig) do
		local rules = CLASSMAP[inst.ClassName]
		if rules then
			for _, r in ipairs(rules) do
				local v = saved[r.prop]
				if v ~= nil then
					saved[r.prop] = nil
					pcall(function()
						(inst :: any)[r.prop] = v
					end)
				end
			end
		end
	end
	Q, QF, qh, qt = {}, {}, 1, 0
	saveSettings()
	State.logActivity("FPS Booster • semua perubahan dipulihkan", COLORS.AccentMint)
end

function FPSBooster.cleanup()
	if not alive then
		return
	end
	alive = false
	FPSBooster.restoreAll()
end

function FPSBooster.countTracked(): number
	local count = 0
	for _ in pairs(orig) do
		count += 1
	end
	return count
end

function FPSBooster.renderPage(contentScroll: ScrollingFrame, onRefresh: (() -> ())?)
	FPSBooster.start()
	local startY = Utils.addSectionHeader(
		contentScroll,
		"FPS Booster",
		string.format("Queue time-budgeted (%d ms/frame) • Tracked: %d • Config: %s", S.WorkBudgetMs, FPSBooster.countTracked(), SETTINGS_FILE)
	)

	local list = create("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.fromOffset(0, startY),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, contentScroll) :: Frame
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local order = 0
	local function addHeader(text: string)
		order += 1
		create("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, 20),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = COLORS.AccentCyan,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, list)
	end

	local function addToggles(items: { { string } })
		for _, item in ipairs(items) do
			order += 1
			local key, title, desc = item[1], item[2], item[3]
			Utils.makeToggleRow(list, order, title, desc, S[key] == true, function(v)
				FPSBooster.setFeature(key, v)
			end)
		end
	end

	addHeader("PERFORMANCE BOOST")
	addToggles(BOOST_LIST)
	addHeader("VISUAL QUALITY")
	addToggles(VISUAL_LIST)

	-- Work Budget stepper row
	order += 1
	local bRow = makeGlassCard(list, UDim2.new(1, 0, 0, 56), nil, 10)
	bRow.LayoutOrder = order
	create("TextLabel", {
		Size = UDim2.new(1, -160, 0, 20),
		Position = UDim2.fromOffset(14, 9),
		BackgroundTransparency = 1,
		Text = "Work Budget (Queue)",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, bRow)
	create("TextLabel", {
		Size = UDim2.new(1, -160, 0, 16),
		Position = UDim2.fromOffset(14, 30),
		BackgroundTransparency = 1,
		Text = "Batas ms per frame saat memproses objek (1–10 ms)",
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, bRow)

	local bVal = create("TextLabel", {
		Size = UDim2.fromOffset(48, 28),
		Position = UDim2.new(1, -94, 0.5, -14),
		BackgroundTransparency = 1,
		Text = tostring(S.WorkBudgetMs) .. " ms",
		TextColor3 = COLORS.AccentMint,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
	}, bRow) :: TextLabel

	local function updateBudget(delta: number)
		S.WorkBudgetMs = math.clamp(S.WorkBudgetMs + delta, 1, 10)
		bVal.Text = tostring(S.WorkBudgetMs) .. " ms"
		saveSettings()
	end

	local minusBtn = create("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, -124, 0.5, -13),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "-",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	}, bRow) :: TextButton
	addCorner(minusBtn, 6)
	minusBtn.MouseButton1Click:Connect(function()
		updateBudget(-1)
	end)

	local plusBtn = create("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, -40, 0.5, -13),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "+",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	}, bRow) :: TextButton
	addCorner(plusBtn, 6)
	plusBtn.MouseButton1Click:Connect(function()
		updateBudget(1)
	end)

	-- Action row
	order += 1
	local actRow = create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundTransparency = 1,
	}, list) :: Frame

	local restoreBtn = create("TextButton", {
		Size = UDim2.fromOffset(160, 34),
		Position = UDim2.fromOffset(0, 4),
		BackgroundColor3 = COLORS.AccentDanger,
		BackgroundTransparency = 0.2,
		Text = "RESTORE ALL",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	}, actRow) :: TextButton
	addCorner(restoreBtn, 8)
	restoreBtn.MouseButton1Click:Connect(function()
		FPSBooster.restoreAll()
		if onRefresh then
			onRefresh()
		end
	end)
end

function FPSBooster.showPanel(main: Frame)
	FPSBooster.start()
	if main:FindFirstChild("FPSBoosterPanel") then
		return
	end

	local overlay = create("Frame", {
		Name = "FPSBoosterPanel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(3, 7, 16),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, main) :: Frame

	local dialog = makeGlassCard(overlay, UDim2.fromOffset(520, 440), UDim2.new(0.5, -260, 0.5, -220), 14)
	dialog.ZIndex = 21

	-- Header
	create("TextLabel", {
		Size = UDim2.new(1, -120, 0, 26),
		Position = UDim2.fromOffset(16, 12),
		BackgroundTransparency = 1,
		Text = "FPS Booster & Visual Optimizer",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, dialog)

	local statusLbl = create("TextLabel", {
		Size = UDim2.new(1, -120, 0, 16),
		Position = UDim2.fromOffset(16, 36),
		BackgroundTransparency = 1,
		Text = string.format("Engine: Vesper-style Queue • Budget %d ms/frame • Default OFF", S.WorkBudgetMs),
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, dialog) :: TextLabel

	local closeBtn = create("TextButton", {
		Size = UDim2.fromOffset(64, 26),
		Position = UDim2.new(1, -80, 0, 14),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "CLOSE",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		ZIndex = 22,
	}, dialog) :: TextButton
	addCorner(closeBtn, 8)
	addStroke(closeBtn, COLORS.CardBorder, 0.6, 1)

	-- Scroll list
	local scroll = create("ScrollingFrame", {
		Size = UDim2.new(1, -32, 1, -108),
		Position = UDim2.fromOffset(16, 60),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COLORS.AccentCyan,
		ZIndex = 22,
	}, dialog) :: ScrollingFrame
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

	local order = 0
	local function addHeader(text: string)
		order += 1
		create("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, 20),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = COLORS.AccentCyan,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 23,
		}, scroll)
	end

	local function addToggles(items: { { string } })
		for _, item in ipairs(items) do
			order += 1
			local key, title, desc = item[1], item[2], item[3]
			Utils.makeToggleRow(scroll, order, title, desc, S[key] == true, function(v)
				FPSBooster.setFeature(key, v)
			end)
		end
		-- Pastikan semua elemen toggle tampil di atas modal dialog (Sibling ZIndex)
		for _, ch in ipairs(scroll:GetChildren()) do
			if ch:IsA("GuiObject") and ch.ZIndex < 23 then
				ch.ZIndex = 23
				for _, d in ipairs(ch:GetDescendants()) do
					if d:IsA("GuiObject") and d.ZIndex < 24 then
						d.ZIndex = 24
					end
				end
			end
		end
	end

	addHeader("PERFORMANCE BOOST")
	addToggles(BOOST_LIST)
	addHeader("VISUAL QUALITY")
	addToggles(VISUAL_LIST)

	-- Work Budget stepper row
	order += 1
	local bRow = makeGlassCard(scroll, UDim2.new(1, -4, 0, 52), nil, 10)
	bRow.LayoutOrder = order
	bRow.ZIndex = 23
	create("TextLabel", {
		Size = UDim2.new(1, -160, 0, 18),
		Position = UDim2.fromOffset(14, 8),
		BackgroundTransparency = 1,
		Text = "Work Budget (Queue)",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, bRow)
	create("TextLabel", {
		Size = UDim2.new(1, -160, 0, 14),
		Position = UDim2.fromOffset(14, 28),
		BackgroundTransparency = 1,
		Text = "Batas ms per frame saat memproses objek (1–10 ms)",
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, bRow)

	local bVal = create("TextLabel", {
		Size = UDim2.fromOffset(48, 26),
		Position = UDim2.new(1, -94, 0.5, -13),
		BackgroundTransparency = 1,
		Text = tostring(S.WorkBudgetMs) .. " ms",
		TextColor3 = COLORS.AccentMint,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		ZIndex = 24,
	}, bRow) :: TextLabel

	local function updateBudget(delta: number)
		S.WorkBudgetMs = math.clamp(S.WorkBudgetMs + delta, 1, 10)
		bVal.Text = tostring(S.WorkBudgetMs) .. " ms"
		statusLbl.Text = string.format("Engine: Vesper-style Queue • Budget %d ms/frame • Tracked %d", S.WorkBudgetMs, FPSBooster.countTracked())
		saveSettings()
	end

	local minusBtn = create("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, -124, 0.5, -13),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "-",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		ZIndex = 24,
	}, bRow) :: TextButton
	addCorner(minusBtn, 6)
	minusBtn.MouseButton1Click:Connect(function()
		updateBudget(-1)
	end)

	local plusBtn = create("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, -40, 0.5, -13),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "+",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		ZIndex = 24,
	}, bRow) :: TextButton
	addCorner(plusBtn, 6)
	plusBtn.MouseButton1Click:Connect(function()
		updateBudget(1)
	end)

	-- Footer buttons
	local restoreBtn = create("TextButton", {
		Size = UDim2.fromOffset(140, 30),
		Position = UDim2.fromOffset(16, 400),
		BackgroundColor3 = COLORS.AccentDanger,
		BackgroundTransparency = 0.2,
		Text = "RESTORE ALL",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		ZIndex = 22,
	}, dialog) :: TextButton
	addCorner(restoreBtn, 8)
	restoreBtn.MouseButton1Click:Connect(function()
		FPSBooster.restoreAll()
		overlay:Destroy()
		FPSBooster.showPanel(main)
	end)

	local footerInfo = create("TextLabel", {
		Size = UDim2.new(1, -190, 0, 20),
		Position = UDim2.fromOffset(168, 405),
		BackgroundTransparency = 1,
		Text = string.format("Tracked: %d • Config: %s", FPSBooster.countTracked(), SETTINGS_FILE),
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 22,
	}, dialog) :: TextLabel

	closeBtn.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)
	-- suppress unused warning
	local _ = footerInfo
end

return FPSBooster
