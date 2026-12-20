--!strict
--========================================================
-- TNS HUD | PAGE: SCRIPT MANAGER
--========================================================

local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local makeGlassCard = Utils.makeGlassCard

return function(contentScroll: ScrollingFrame, liveLabel: TextLabel, onRescan: () -> ())
	local startY = Utils.addSectionHeader(contentScroll, "Script Manager", "Status and runtime controls for TNS Script Liquid Glass Dashboard")
	local list = create("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.fromOffset(0, startY),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, contentScroll) :: Frame
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local info = makeGlassCard(list, UDim2.new(1, 0, 0, 96), nil, 10)
	info.LayoutOrder = 1
	create("TextLabel", {
		Size = UDim2.new(1, -28, 1, -20),
		Position = UDim2.fromOffset(14, 10),
		BackgroundTransparency = 1,
		Text = string.format(
			"Module: %s (UI Only v2.0)\nStatus: %s\nTracked Connections: %d\nLast Scene Scan: %s (%d instances)\nEnvironment: Roblox Studio LocalScript",
			Config.GUI_NAME,
			if State.liveMonitorEnabled then "Monitoring Live" else "Paused",
			#State.connections,
			State.sceneStats.lastScan,
			State.sceneStats.total
		),
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, info)

	Utils.makeToggleRow(list, 2, "Live Telemetry Polling", "Enable or pause FPS, Ping, Players, and Memory updates.", State.liveMonitorEnabled, function(v)
		State.liveMonitorEnabled = v
		liveLabel.Text = if v then "Live" else "Off"
		State.logActivity(if v then "Live monitoring resumed" else "Live monitoring paused", COLORS.AccentCyan)
	end)

	local actRow = create("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
	}, list) :: Frame
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) }, actRow)

	local rescanBtn = create("TextButton", {
		Size = UDim2.fromOffset(160, 36),
		BackgroundColor3 = COLORS.AccentIndigo,
		Text = "RESCAN SCENE",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	}, actRow) :: TextButton
	addCorner(rescanBtn, 8)
	rescanBtn.MouseButton1Click:Connect(onRescan)
end
