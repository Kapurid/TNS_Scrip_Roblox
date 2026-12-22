--!strict
--========================================================
-- TNS SCRIPT | LIQUID GLASS DASHBOARD V2.0
-- ENTRY POINT (LocalScript)
-- Menghubungkan folder `hud/` (UI) dan `scripts/` (Fitur)
--========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	warn("[TNS HUD] LocalPlayer not found. Run this as a LocalScript in Roblox Studio Play/Test mode.")
	return
end

-- HUD Core
local Config = require(script.hud.config)
local State = require(script.hud.state)
local Utils = require(script.hud.utils)
local Shell = require(script.hud.shell)

-- HUD Pages
local renderDashboard = require(script.hud.pages.dashboard)
local renderMonitor = require(script.hud.pages.monitors)
local renderPlayers = require(script.hud.pages.players)
local renderExplorer = require(script.hud.pages.explorer)
local renderScripts = require(script.hud.pages.scripts)
local renderManager = require(script.hud.pages.manager)
local renderSettings = require(script.hud.pages.settings)

-- Feature Scripts
local MapScanner = require(script.scripts.map_scanner)
local FPSBooster = require(script.scripts.fps_booster)
local buildScriptRegistry = require(script.scripts.registry)

local COLORS = Config.COLORS
local tween = Utils.tween

-- Build HUD shell
local shell = Shell.create(LocalPlayer)
shell.screenGui.Destroying:Once(function()
	FPSBooster.cleanup()
end)
local registeredScripts = buildScriptRegistry(shell.main)

--========================================================
-- PAGE ROUTER & NAVIGATION
--========================================================
local function triggerSceneScan()
	MapScanner.runSceneScan()
end

local navigateTo: (pageName: string) -> ()

local pageRenderers: { [string]: () -> () } = {
	["Dashboard"] = function()
		renderDashboard(shell.contentScroll, triggerSceneScan)
	end,
	["Scripts"] = function()
		renderScripts(shell.contentScroll, registeredScripts)
	end,
	["FPS Booster"] = function()
		FPSBooster.renderPage(shell.contentScroll, function()
			navigateTo("FPS Booster")
		end)
	end,
	["Script Manager"] = function()
		renderManager(shell.contentScroll, shell.liveLabel, triggerSceneScan)
	end,
	["FPS Monitor"] = function()
		renderMonitor(
			shell.contentScroll,
			"FPS Monitor",
			"Live client frame rate sampled via RunService.RenderStepped",
			COLORS.AccentCyan,
			"FPS",
			true
		)
	end,
	["Player Monitor"] = function()
		renderPlayers(shell.contentScroll, LocalPlayer)
	end,
	["Ping Monitor"] = function()
		renderMonitor(
			shell.contentScroll,
			"Ping Monitor",
			"Live server round-trip latency parsed cleanly from Stats",
			COLORS.AccentMint,
			"ms",
			false
		)
	end,
	["Explorer"] = function()
		renderExplorer(shell.contentScroll)
	end,
	["Settings"] = function()
		renderSettings(shell.contentScroll, shell.main, function()
			shell.playCloseAnimation(shell.cleanup)
		end)
	end,
}

navigateTo = function(pageName: string)
	State.activePage = pageName
	shell.clearContent()
	shell.updateNavVisuals(pageName)
	local renderer = pageRenderers[pageName]
	if renderer then
		renderer()
	end
	shell.playPageTransition()
	State.logActivity("Opened " .. pageName, COLORS.AccentIndigo)
end

shell.buildSidebar({
	{
		header = nil,
		items = {
			{ name = "Dashboard", glyph = "▪" },
			{ name = "Scripts", glyph = "▸" },
			{ name = "FPS Booster", glyph = "⚡" },
		},
	},
	{
		header = "ANALYTICS",
		items = {
			{ name = "FPS Monitor", glyph = "▲" },
			{ name = "Ping Monitor", glyph = "●" },
		},
	},
	{
		header = "WORKSPACE",
		items = {
			{ name = "Player Monitor", glyph = "◆" },
			{ name = "Explorer", glyph = "≡" },
		},
	},
	{
		header = "SYSTEM",
		items = {
			{ name = "Script Manager", glyph = "+" },
			{ name = "Settings", glyph = "⚙" },
		},
	},
}, navigateTo)

-- Search box live filtering
State.track(shell.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	State.searchQuery = shell.searchBox.Text
	if State.activePage == "Player Monitor" then
		shell.clearContent()
		renderPlayers(shell.contentScroll, LocalPlayer)
	elseif State.activePage == "Explorer" then
		shell.clearContent()
		renderExplorer(shell.contentScroll)
	end
end))

State.track(shell.searchBox.FocusLost:Connect(function(enterPressed)
	if enterPressed and State.searchQuery ~= "" then
		local q = string.lower(State.searchQuery)
		for name in pairs(pageRenderers) do
			if string.find(string.lower(name), q, 1, true) then
				navigateTo(name)
				return
			end
		end
	end
end))

--========================================================
-- LIVE TELEMETRY LOOP (0.5s)
--========================================================
local function updateUI()
	local playersCount = #Players:GetPlayers()
	local maxPlayers = math.max(Players.MaxPlayers, 1)
	local occPct = math.clamp(math.floor((playersCount / maxPlayers) * 100), 0, 100)

	local fpsMin, fpsAvg, fpsMax = State.computeMinAvgMax(State.fpsHistory)
	local pingMin, pingAvg, pingMax = State.computeMinAvgMax(State.pingHistory)
	local baseMem = State.baselineMemory or State.currentMemory
	local memDiff = State.currentMemory - baseMem

	local healthText = "Good"
	local healthColor = COLORS.AccentMint
	if State.currentFPS < 30 or State.currentPing > 180 then
		healthText = "High Load"
		healthColor = COLORS.AccentDanger
	elseif State.currentFPS < 50 or State.currentPing > 100 then
		healthText = "Moderate"
		healthColor = COLORS.AccentAmber
	end

	local r = State.dashRefs
	if r then
		r.fpsVal.Text = tostring(State.currentFPS)
		local fpsDiff = State.currentFPS - math.floor(fpsAvg + 0.5)
		r.fpsDelta.Text = string.format("%s %+d vs avg", if fpsDiff >= 0 then "▲" else "▼", fpsDiff)
		r.fpsDelta.TextColor3 = if fpsDiff >= 0 then COLORS.AccentMint else COLORS.AccentAmber

		local fpsFloor = math.max(0, fpsMin - 15)
		local fpsCeil = math.max(fpsMax + 10, fpsFloor + 20)
		local barCount = #r.fpsBars
		for i = 1, barCount do
			local histIdx = #State.fpsHistory - (barCount - i)
			local val = if histIdx >= 1 then State.fpsHistory[histIdx] else fpsFloor
			local hScale = math.clamp((val - fpsFloor) / (fpsCeil - fpsFloor), 0.14, 1)
			tween(r.fpsBars[i], 0.25, { Size = UDim2.new(0, 6, hScale, 0) })
		end

		r.playerVal.Text = string.format("%d / %d", playersCount, maxPlayers)
		r.playerDelta.Text = string.format("%d%% server capacity", occPct)
		r.playerDelta.TextColor3 = COLORS.AccentCyan
		local litDots = math.clamp(math.ceil((playersCount / maxPlayers) * #r.playerDots), if playersCount > 0 then 1 else 0, #r.playerDots)
		for i, dot in ipairs(r.playerDots) do
			dot.BackgroundTransparency = if i <= litDots then 0.05 else 0.78
			dot.BackgroundColor3 = if i <= litDots then COLORS.AccentCyan else COLORS.AccentIndigo
		end

		r.pingVal.Text = if State.currentPing > 0 then string.format("%d ms", State.currentPing) else "N/A"
		r.pingDelta.Text = if State.currentPing > 0 then string.format("avg %.0f ms", pingAvg) else "Studio / unavailable"
		r.pingDelta.TextColor3 = if State.currentPing <= 100 then COLORS.AccentMint else COLORS.AccentAmber

		local pingFloor = math.max(0, pingMin - 10)
		local pingCeil = math.max(pingMax + 10, pingFloor + 20)
		local pBarCount = #r.pingBars
		for i = 1, pBarCount do
			local histIdx = #State.pingHistory - (pBarCount - i)
			local val = if histIdx >= 1 then State.pingHistory[histIdx] else pingFloor
			local hScale = math.clamp((val - pingFloor) / (pingCeil - pingFloor), 0.16, 1)
			tween(r.pingBars[i], 0.25, { Size = UDim2.new(0, 7, hScale, 0) })
		end

		r.memVal.Text = string.format("%.0f MB", State.currentMemory)
		r.memDelta.Text = string.format("%+.0f MB vs start", memDiff)
		r.memDelta.TextColor3 = if memDiff <= 60 then COLORS.AccentMint else COLORS.AccentAmber

		local memMinV, _, memMaxV = State.computeMinAvgMax(State.memHistory)
		local memRefMin = math.max(0, memMinV - 8)
		local memRefMax = math.max(memMaxV + 8, memRefMin + 16)
		local mDotCount = #r.memDots
		for i = 1, mDotCount do
			local histIdx = #State.memHistory - (mDotCount - i)
			local val = if histIdx >= 1 then State.memHistory[histIdx] else State.currentMemory
			local norm = math.clamp((val - memRefMin) / (memRefMax - memRefMin), 0.12, 0.88)
			tween(r.memDots[i], 0.25, { Position = UDim2.new(0, (i - 1) * 11, 1 - norm, 0) })
		end

		local st = State.sceneStats
		r.sceneTotal.Text = tostring(st.total)
		local mapCounts: { [string]: number } = {
			baseParts = st.baseParts,
			models = st.models,
			folders = st.folders,
			scripts = st.scripts,
			other = st.other,
		}
		for key, lblPair in pairs(r.sceneLegend) do
			local c = mapCounts[key] or 0
			lblPair.count.Text = tostring(c)
			lblPair.pct.Text = string.format("%.1f%%", State.safePct(c, st.total))
		end

		r.flowVals.fps.Text = tostring(State.currentFPS)
		r.flowPills.fps.Text = string.format("avg %.0f", fpsAvg)
		r.flowVals.players.Text = tostring(playersCount)
		r.flowPills.players.Text = string.format("%d%%", occPct)
		r.flowVals.ping.Text = if State.currentPing > 0 then string.format("%dms", State.currentPing) else "N/A"
		r.flowPills.ping.Text = if State.currentPing > 0 then string.format("min %.0f", pingMin) else "—"
		r.flowVals.mem.Text = string.format("%.0fMB", State.currentMemory)
		r.flowPills.mem.Text = if State.isScanningScene then "scan" else "ok"
		r.healthValue.Text = healthText
		r.healthValue.TextColor3 = healthColor

		local maxClassCount = math.max(st.baseParts, st.models, st.folders, st.scripts, st.other, 1)
		for key, pair in pairs(r.classBars) do
			local c = mapCounts[key] or 0
			pair.val.Text = tostring(c)
			tween(pair.fill, 0.3, { Size = UDim2.fromScale(math.clamp(c / maxClassCount, 0.03, 1), 1) })
		end

		r.bubbles.baseParts.Text = string.format("%.0f%%", State.safePct(st.baseParts, st.total))
		r.bubbles.models.Text = string.format("%.0f%%", State.safePct(st.models, st.total))
		r.bubbles.folders.Text = string.format("%.0f%%", State.safePct(st.folders, st.total))
		r.bubbles.other.Text = string.format("%.0f%%", State.safePct(st.scripts + st.other, st.total))

		for i, slot in ipairs(r.activityLabels) do
			local entry = State.activityLog[i]
			if entry then
				slot.text.Text = entry.text
				slot.text.TextColor3 = COLORS.TextSub
				slot.time.Text = entry.time
			else
				slot.text.Text = ""
				slot.time.Text = ""
			end
		end
	end

	local fr = State.fpsPageRefs
	if fr then
		fr.val.Text = string.format("%d FPS", State.currentFPS)
		fr.stats.Text = string.format("Min: %.0f  |  Avg: %.0f  |  Max: %.0f", fpsMin, fpsAvg, fpsMax)
		local refMax = math.max(fpsMax, 60)
		local cnt = #fr.bars
		for i = 1, cnt do
			local histIdx = #State.fpsHistory - (cnt - i)
			local val = if histIdx >= 1 then State.fpsHistory[histIdx] else 0
			tween(fr.bars[i], 0.25, { Size = UDim2.new(1 / cnt, -4, math.clamp(val / refMax, 0.06, 1), 0) })
		end
	end

	local pr = State.pingPageRefs
	if pr then
		pr.val.Text = if State.currentPing > 0 then string.format("%d ms", State.currentPing) else "N/A"
		pr.stats.Text = if State.currentPing > 0
			then string.format("Min: %.0f ms  |  Avg: %.0f ms  |  Max: %.0f ms", pingMin, pingAvg, pingMax)
			else "Ping unavailable in this context"
		local refMax = math.max(pingMax, 100)
		local cnt = #pr.bars
		for i = 1, cnt do
			local histIdx = #State.pingHistory - (cnt - i)
			local val = if histIdx >= 1 then State.pingHistory[histIdx] else 0
			tween(pr.bars[i], 0.25, { Size = UDim2.new(1 / cnt, -4, math.clamp(val / refMax, 0.06, 1), 0) })
		end
	end

	local dot = State.liveDot
	if dot and State.liveMonitorEnabled then
		tween(dot, 0.25, { BackgroundTransparency = if dot.BackgroundTransparency < 0.2 then 0.55 else 0 })
	end
end

State.track(Players.PlayerAdded:Connect(function(p)
	State.logActivity(p.Name .. " joined", COLORS.AccentMint)
end))
State.track(Players.PlayerRemoving:Connect(function(p)
	State.logActivity(p.Name .. " left", COLORS.AccentAmber)
end))

local frames = 0
local elapsed = 0
State.track(RunService.RenderStepped:Connect(function(dt)
	if not State.liveMonitorEnabled or State.cleanedUp then
		return
	end
	frames += 1
	elapsed += dt
	if elapsed >= 0.5 then
		State.currentFPS = math.floor(frames / elapsed + 0.5)
		frames = 0
		elapsed = 0

		local pingMs, okPing = State.parsePingMs()
		State.currentPing = if okPing then pingMs else 0

		State.currentMemory = Stats:GetTotalMemoryUsageMb()
		if not State.baselineMemory then
			State.baselineMemory = State.currentMemory
		end

		State.pushHistory(State.fpsHistory, State.currentFPS)
		State.pushHistory(State.pingHistory, State.currentPing)
		State.pushHistory(State.memHistory, State.currentMemory)

		updateUI()
	end
end))

--========================================================
-- INITIALIZE
--========================================================
State.logActivity("Dashboard loaded", COLORS.AccentMint)
navigateTo("Dashboard")
shell.playOpenAnimation()
MapScanner.runSceneScan(updateUI)
print("[TNS HUD] LIQUID GLASS DASHBOARD V2.0 LOADED")
