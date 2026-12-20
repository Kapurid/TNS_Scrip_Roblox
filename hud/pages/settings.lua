--!strict
--========================================================
-- TNS HUD | PAGE: SETTINGS
--========================================================

local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local addStroke = Utils.addStroke
local tween = Utils.tween

return function(contentScroll: ScrollingFrame, main: Frame, onUnload: () -> ())
	local startY = Utils.addSectionHeader(contentScroll, "Settings", "Customize appearance and lifecycle of TNS Liquid Glass Dashboard")
	local list = create("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.fromOffset(0, startY),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, contentScroll) :: Frame
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	Utils.makeToggleRow(list, 1, "Smooth Tween Animations", "Toggle smooth transitions on sidebar tabs and live charts.", State.animationsEnabled, function(v)
		State.animationsEnabled = v
	end)

	Utils.makeToggleRow(list, 2, "High Glass Translucency", "Switch between subtle frost glass and deeper solid dark panel.", State.glassTransparency > 0.1, function(v)
		State.glassTransparency = if v then 0.18 else 0.04
		tween(main, 0.2, { BackgroundTransparency = State.glassTransparency })
	end)

	local btnRow = create("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
	}, list) :: Frame
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) }, btnRow)

	local resetBtn = create("TextButton", {
		Size = UDim2.fromOffset(160, 36),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "RESET POSITION",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	}, btnRow) :: TextButton
	addCorner(resetBtn, 8)
	addStroke(resetBtn, COLORS.CardBorder, 0.5, 1)
	resetBtn.MouseButton1Click:Connect(function()
		tween(main, 0.2, { Position = UDim2.new(0.5, -Config.BASE_WIDTH / 2, 0.5, -Config.BASE_HEIGHT / 2) })
	end)

	local unloadBtn = create("TextButton", {
		Size = UDim2.fromOffset(160, 36),
		BackgroundColor3 = COLORS.AccentDanger,
		Text = "CLOSE & UNLOAD",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	}, btnRow) :: TextButton
	addCorner(unloadBtn, 8)
	unloadBtn.MouseButton1Click:Connect(onUnload)
end
