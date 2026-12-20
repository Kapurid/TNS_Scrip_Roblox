--!strict
--========================================================
-- TNS SCRIPT | MAP SCANNER (Non-blocking Workspace Audit)
--========================================================

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.hud.config)
local State = require(script.Parent.Parent.hud.state)
local Utils = require(script.Parent.Parent.hud.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local makeGlassCard = Utils.makeGlassCard

local MapScanner = {}

function MapScanner.runSceneScan(onComplete: (() -> ())?, onProgress: ((number, number) -> ())?)
	State.sceneScanId += 1
	local myId = State.sceneScanId
	State.isScanningScene = true

	local descendants = Workspace:GetDescendants()
	local totalToScan = #descendants
	if onProgress then
		onProgress(0, totalToScan)
	end

	task.spawn(function()
		local parts, models, folders, scripts, other = 0, 0, 0, 0, 0
		for i, obj in ipairs(descendants) do
			if myId ~= State.sceneScanId or State.cleanedUp then
				return
			end
			if obj:IsA("BasePart") then
				parts += 1
			elseif obj:IsA("Model") then
				models += 1
			elseif obj:IsA("Folder") then
				folders += 1
			elseif obj:IsA("LuaSourceContainer") then
				scripts += 1
			else
				other += 1
			end
			if i % Config.SCAN_BATCH_SIZE == 0 then
				if onProgress then
					onProgress(i, totalToScan)
				end
				task.wait()
			end
		end

		if myId ~= State.sceneScanId or State.cleanedUp then
			return
		end

		if onProgress then
			onProgress(totalToScan, totalToScan)
		end

		State.sceneStats = {
			baseParts = parts,
			models = models,
			folders = folders,
			scripts = scripts,
			other = other,
			total = parts + models + folders + scripts + other,
			lastScan = os.date("%H:%M:%S") :: string,
		}
		State.isScanningScene = false
		State.logActivity(string.format("Scene scanned (%d instances)", State.sceneStats.total), COLORS.AccentMint)
		if onComplete then
			onComplete()
		end
	end)
end

function MapScanner.showConfirmation(main: Frame)
	if main:FindFirstChild("MapScanConfirmation") then
		return
	end

	local overlay = create("Frame", {
		Name = "MapScanConfirmation",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(3, 7, 16),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, main) :: Frame

	local dialog = makeGlassCard(overlay, UDim2.fromOffset(390, 218), UDim2.new(0.5, -195, 0.5, -109), 14)
	dialog.ZIndex = 21

	create("TextLabel", {
		Size = UDim2.new(1, -32, 0, 28),
		Position = UDim2.fromOffset(16, 14),
		BackgroundTransparency = 1,
		Text = "SCAN WORKSPACE MAP?",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, dialog)

	create("TextLabel", {
		Size = UDim2.new(1, -32, 0, 58),
		Position = UDim2.fromOffset(16, 48),
		BackgroundTransparency = 1,
		Text = "Do you want to scan Workspace instances? This Studio-safe scan reports counts and progress only. It will not dump, copy, or export the map.",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 22,
	}, dialog)

	local progressText = create("TextLabel", {
		Size = UDim2.new(1, -32, 0, 18),
		Position = UDim2.fromOffset(16, 112),
		BackgroundTransparency = 1,
		Text = "Waiting for confirmation...",
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, dialog) :: TextLabel

	local progressBack = create("Frame", {
		Size = UDim2.new(1, -32, 0, 8),
		Position = UDim2.fromOffset(16, 136),
		BackgroundColor3 = COLORS.BgDeep,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, dialog) :: Frame
	addCorner(progressBack, 5)

	local progressFill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = COLORS.AccentCyan,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, progressBack) :: Frame
	addCorner(progressFill, 5)

	local noBtn = create("TextButton", {
		Size = UDim2.fromOffset(92, 32),
		Position = UDim2.new(1, -204, 1, -48),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "NO",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 22,
	}, dialog) :: TextButton
	addCorner(noBtn, 8)

	local yesBtn = create("TextButton", {
		Size = UDim2.fromOffset(92, 32),
		Position = UDim2.new(1, -104, 1, -48),
		BackgroundColor3 = COLORS.AccentIndigo,
		Text = "YES, SCAN",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		ZIndex = 22,
	}, dialog) :: TextButton
	addCorner(yesBtn, 8)

	noBtn.MouseButton1Click:Connect(function()
		overlay:Destroy()
		State.logActivity("Map scan cancelled", COLORS.AccentAmber)
	end)

	yesBtn.MouseButton1Click:Connect(function()
		yesBtn.Active = false
		noBtn.Active = false
		yesBtn.Text = "SCANNING"
		progressText.TextColor3 = COLORS.AccentCyan
		progressText.Text = "Preparing Workspace scan..."
		State.logActivity("Workspace map scan started", COLORS.AccentCyan)

		MapScanner.runSceneScan(function()
			progressText.Text = string.format("Scan complete • %d instances", State.sceneStats.total)
			progressText.TextColor3 = COLORS.AccentMint
			yesBtn.Text = "DONE"
			yesBtn.Active = true
			yesBtn.MouseButton1Click:Once(function()
				overlay:Destroy()
			end)
		end, function(done, total)
			local pct = if total > 0 then math.clamp(done / total, 0, 1) else 1
			progressFill.Size = UDim2.fromScale(pct, 1)
			progressText.Text = string.format("Scanning Workspace... %d%% (%d/%d)", math.floor(pct * 100 + 0.5), done, total)
		end)
	end)
end

return MapScanner
