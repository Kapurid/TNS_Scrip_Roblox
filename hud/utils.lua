--!strict
--========================================================
-- TNS HUD | UI BUILDER HELPERS
--========================================================

local TweenService = game:GetService("TweenService")
local Config = require(script.Parent.config)
local State = require(script.Parent.state)

local COLORS = Config.COLORS
local Utils = {}

function Utils.create(className: string, props: { [string]: any }, parent: Instance?): Instance
	local obj = Instance.new(className)
	for k, v in pairs(props) do
		(obj :: any)[k] = v
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

function Utils.addCorner(parent: Instance, radius: number): UICorner
	return Utils.create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent) :: UICorner
end

function Utils.addStroke(parent: Instance, color: Color3, transparency: number?, thickness: number?): UIStroke
	return Utils.create("UIStroke", {
		Color = color,
		Transparency = transparency or 0.65,
		Thickness = thickness or 1,
	}, parent) :: UIStroke
end

function Utils.addPadding(parent: Instance, top: number, bottom: number, left: number, right: number): UIPadding
	return Utils.create("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
	}, parent) :: UIPadding
end

function Utils.tween(obj: Instance, duration: number, props: { [string]: any })
	if not State.animationsEnabled or not obj.Parent then
		for k, v in pairs(props) do
			(obj :: any)[k] = v
		end
		return
	end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(obj, info, props):Play()
end

function Utils.makeGlassCard(parent: Instance, size: UDim2, pos: UDim2?, radius: number?): Frame
	local card = Utils.create("Frame", {
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundColor3 = COLORS.Card,
		BackgroundTransparency = 0.24,
		BorderSizePixel = 0,
	}, parent) :: Frame
	Utils.addCorner(card, radius or 12)
	Utils.addStroke(card, COLORS.CardBorder, 0.58, 1)

	Utils.create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#1B2A4A")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("#0C1324")),
		}),
		Rotation = 135,
	}, card)

	return card
end

function Utils.addSectionHeader(contentScroll: ScrollingFrame, titleText: string, subtitleText: string, y: number?): number
	Utils.create("TextLabel", {
		Size = UDim2.new(1, -8, 0, 26),
		Position = UDim2.fromOffset(0, y or 0),
		BackgroundTransparency = 1,
		Text = titleText,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, contentScroll)

	Utils.create("TextLabel", {
		Size = UDim2.new(1, -8, 0, 18),
		Position = UDim2.fromOffset(0, (y or 0) + 25),
		BackgroundTransparency = 1,
		Text = subtitleText,
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, contentScroll)

	return (y or 0) + 52
end

function Utils.makeToggleRow(parent: Instance, order: number, titleText: string, descText: string, state: boolean, onToggle: (boolean) -> ())
	local card = Utils.makeGlassCard(parent, UDim2.new(1, 0, 0, 56), nil, 10)
	card.LayoutOrder = order

	Utils.create("TextLabel", {
		Size = UDim2.new(1, -110, 0, 20),
		Position = UDim2.fromOffset(14, 9),
		BackgroundTransparency = 1,
		Text = titleText,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	Utils.create("TextLabel", {
		Size = UDim2.new(1, -110, 0, 16),
		Position = UDim2.fromOffset(14, 30),
		BackgroundTransparency = 1,
		Text = descText,
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	local current = state
	local btn = Utils.create("TextButton", {
		Size = UDim2.fromOffset(74, 28),
		Position = UDim2.new(1, -88, 0.5, -14),
		BackgroundColor3 = if current then COLORS.AccentMint else COLORS.CardElevated,
		BackgroundTransparency = if current then 0.25 else 0.1,
		Text = if current then "ON" else "OFF",
		TextColor3 = if current then COLORS.BgDeep else COLORS.TextSub,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	}, card) :: TextButton
	Utils.addCorner(btn, 14)

	btn.MouseButton1Click:Connect(function()
		current = not current
		Utils.tween(btn, 0.15, {
			BackgroundColor3 = if current then COLORS.AccentMint else COLORS.CardElevated,
			BackgroundTransparency = if current then 0.25 else 0.1,
			TextColor3 = if current then COLORS.BgDeep else COLORS.TextSub,
		})
		btn.Text = if current then "ON" else "OFF"
		onToggle(current)
	end)
end

return Utils
