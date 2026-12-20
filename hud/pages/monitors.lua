--!strict
--========================================================
-- TNS HUD | PAGE: FPS & PING MONITORS
--========================================================

local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local makeGlassCard = Utils.makeGlassCard

return function(contentScroll: ScrollingFrame, titleText: string, subText: string, color: Color3, unit: string, isFPS: boolean)
	local startY = Utils.addSectionHeader(contentScroll, titleText, subText)
	local topCard = makeGlassCard(contentScroll, UDim2.new(1, -4, 0, 96), UDim2.fromOffset(0, startY), 12)

	local valLbl = create("TextLabel", {
		Size = UDim2.new(0.45, -16, 0, 44),
		Position = UDim2.fromOffset(18, 22),
		BackgroundTransparency = 1,
		Text = "—",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 32,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, topCard) :: TextLabel

	local statsLbl = create("TextLabel", {
		Size = UDim2.new(0.55, -24, 0, 56),
		Position = UDim2.new(0.45, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = "Collecting samples...",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, topCard) :: TextLabel

	local chartCard = makeGlassCard(contentScroll, UDim2.new(1, -4, 0, 220), UDim2.fromOffset(0, startY + 110), 12)
	create("TextLabel", {
		Size = UDim2.new(1, -28, 0, 20),
		Position = UDim2.fromOffset(14, 12),
		BackgroundTransparency = 1,
		Text = string.format("Live History (last %d samples, %s)", Config.MAX_HISTORY, unit),
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, chartCard)

	local chartArea = create("Frame", {
		Size = UDim2.new(1, -28, 0, 162),
		Position = UDim2.fromOffset(14, 42),
		BackgroundTransparency = 1,
	}, chartCard) :: Frame

	local bars: { Frame } = {}
	for i = 1, Config.MAX_HISTORY do
		local bar = create("Frame", {
			Size = UDim2.new(1 / Config.MAX_HISTORY, -4, 0.1, 0),
			Position = UDim2.new((i - 1) / Config.MAX_HISTORY, 2, 1, 0),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		}, chartArea) :: Frame
		addCorner(bar, 4)
		table.insert(bars, bar)
	end

	if isFPS then
		State.fpsPageRefs = { val = valLbl, stats = statsLbl, bars = bars }
	else
		State.pingPageRefs = { val = valLbl, stats = statsLbl, bars = bars }
	end
end
