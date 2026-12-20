--!strict
--========================================================
-- TNS HUD | SHELL (Window, Sidebar, TopBar, Pill, Animations)
--========================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.config)
local State = require(script.Parent.state)
local Utils = require(script.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local addStroke = Utils.addStroke
local tween = Utils.tween

export type ShellHandle = {
	screenGui: ScreenGui,
	main: Frame,
	navScroll: ScrollingFrame,
	contentScroll: ScrollingFrame,
	searchBox: TextBox,
	liveLabel: TextLabel,
	clearContent: () -> (),
	updateNavVisuals: (pageName: string) -> (),
	playPageTransition: () -> (),
	playOpenAnimation: () -> (),
	playCloseAnimation: (onFinished: () -> ()) -> (),
	setMinimized: (minimized: boolean) -> (),
	cleanup: () -> (),
	buildSidebar: (navGroups: { { header: string?, items: { { name: string, glyph: string } } } }, onNavigate: (pageName: string) -> ()) -> (),
}

local Shell = {}

local function getGuiParent(localPlayer: Player): Instance
	local ok, gethuiFn = pcall(function()
		return (getgenv and getgenv().gethui) or gethui
	end)
	if ok and type(gethuiFn) == "function" then
		local okParent, target = pcall(gethuiFn)
		if okParent and typeof(target) == "Instance" then
			return target
		end
	end
	return localPlayer:WaitForChild("PlayerGui")
end

function Shell.create(localPlayer: Player): ShellHandle
	local guiParent = getGuiParent(localPlayer)

	-- Clean old GUI
	local oldGui = guiParent:FindFirstChild(Config.GUI_NAME)
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = create("ScreenGui", {
		Name = Config.GUI_NAME,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = false,
		AutoLocalize = false,
	}, guiParent) :: ScreenGui

	local main = create("Frame", {
		Name = "MainWindow",
		Size = UDim2.fromOffset(Config.BASE_WIDTH, Config.BASE_HEIGHT),
		Position = UDim2.new(0.5, -Config.BASE_WIDTH / 2, 0.5, -Config.BASE_HEIGHT / 2),
		BackgroundColor3 = COLORS.BgMain,
		BackgroundTransparency = State.glassTransparency,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, screenGui) :: Frame

	addCorner(main, 16)
	addStroke(main, COLORS.AccentCyan, 0.62, 1.2)

	local mainScale = create("UIScale", { Scale = 1 }, main) :: UIScale
	local isWindowAnimating = false
	local windowAnimToken = 0
	local savedOpenPos = main.Position

	local function getTargetScale(): number
		local cam = Workspace.CurrentCamera
		if not cam then
			return 1
		end
		local vp = cam.ViewportSize
		return math.clamp(math.min((vp.X - 32) / Config.BASE_WIDTH, (vp.Y - 32) / Config.BASE_HEIGHT), 0.55, 1)
	end

	local function updateResponsiveScale()
		if isWindowAnimating then
			return
		end
		mainScale.Scale = getTargetScale()
	end
	updateResponsiveScale()

	local camChangedConn: RBXScriptConnection? = nil
	local function bindViewportResize()
		if camChangedConn and camChangedConn.Connected then
			camChangedConn:Disconnect()
		end
		local cam = Workspace.CurrentCamera
		if cam then
			camChangedConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale)
		end
	end
	bindViewportResize()
	State.track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindViewportResize()
		updateResponsiveScale()
	end))

	-- Soft liquid-glass ambient gradient backdrop
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.BgGlow),
			ColorSequenceKeypoint.new(0.38, COLORS.BgMain),
			ColorSequenceKeypoint.new(1, COLORS.BgDeep),
		}),
		Rotation = 140,
	}, main)

	-- Top subtle cyan highlight glow strip
	local topGlow = create("Frame", {
		Size = UDim2.new(0.65, 0, 0, 120),
		Position = UDim2.new(0.18, 0, 0, -85),
		BackgroundColor3 = COLORS.AccentCyan,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, main) :: Frame
	addCorner(topGlow, 60)

	-- Sidebar
	local sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 186, 1, 0),
		BackgroundColor3 = COLORS.Sidebar,
		BackgroundTransparency = 0.16,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, main) :: Frame
	addCorner(sidebar, 16)

	create("Frame", {
		Size = UDim2.new(0, 1, 1, -24),
		Position = UDim2.new(0, 186, 0, 12),
		BackgroundColor3 = COLORS.CardBorder,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, main)

	-- Brand Header
	local brandRow = create("Frame", {
		Name = "BrandHeader",
		Size = UDim2.new(1, -24, 0, 44),
		Position = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, sidebar) :: Frame

	local brandLogo = create("Frame", {
		Size = UDim2.fromOffset(32, 32),
		Position = UDim2.new(0, 0, 0.5, -16),
		BackgroundColor3 = COLORS.AccentIndigo,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, brandRow) :: Frame
	addCorner(brandLogo, 10)
	addStroke(brandLogo, COLORS.AccentCyan, 0.35, 1.2)
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.AccentCyan),
			ColorSequenceKeypoint.new(1, COLORS.AccentIndigo),
		}),
		Rotation = 135,
	}, brandLogo)

	create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "TNS",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 4,
	}, brandLogo)

	create("TextLabel", {
		Size = UDim2.new(1, -76, 0, 22),
		Position = UDim2.fromOffset(40, 6),
		BackgroundTransparency = 1,
		Text = "TNS Script",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, brandRow)

	local uiTag = create("TextLabel", {
		Size = UDim2.fromOffset(26, 17),
		Position = UDim2.new(1, -28, 0, 8),
		BackgroundColor3 = COLORS.AccentMint,
		BackgroundTransparency = 0.82,
		Text = "UI",
		TextColor3 = COLORS.AccentMint,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		ZIndex = 3,
	}, brandRow) :: TextLabel
	addCorner(uiTag, 5)
	addStroke(uiTag, COLORS.AccentMint, 0.5, 1)

	create("TextLabel", {
		Size = UDim2.new(1, -42, 0, 14),
		Position = UDim2.fromOffset(40, 26),
		BackgroundTransparency = 1,
		Text = "Liquid Glass v2.0",
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, brandRow)

	local navScroll = create("ScrollingFrame", {
		Name = "NavScroll",
		Size = UDim2.new(1, -18, 1, -74),
		Position = UDim2.fromOffset(10, 64),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = COLORS.AccentCyan,
		ZIndex = 3,
	}, sidebar) :: ScrollingFrame

	create("UIListLayout", {
		Padding = UDim.new(0, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, navScroll)

	-- Top Bar
	local topBar = create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, -216, 0, 38),
		Position = UDim2.fromOffset(202, 14),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, main) :: Frame

	local searchWrap = create("Frame", {
		Size = UDim2.new(0, 360, 1, 0),
		BackgroundColor3 = COLORS.Card,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, topBar) :: Frame
	addCorner(searchWrap, 10)
	addStroke(searchWrap, COLORS.CardBorder, 0.55, 1)

	create("TextLabel", {
		Size = UDim2.fromOffset(26, 38),
		Position = UDim2.fromOffset(6, 0),
		BackgroundTransparency = 1,
		Text = "Q",
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		ZIndex = 4,
	}, searchWrap)

	local searchBox = create("TextBox", {
		Name = "SearchBox",
		Size = UDim2.new(1, -84, 1, 0),
		Position = UDim2.fromOffset(30, 0),
		BackgroundTransparency = 1,
		Text = "",
		PlaceholderText = "Search pages, players, or objects...",
		PlaceholderColor3 = COLORS.TextMuted,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 4,
	}, searchWrap) :: TextBox

	local shortcutBadge = create("TextLabel", {
		Size = UDim2.fromOffset(44, 22),
		Position = UDim2.new(1, -52, 0.5, -11),
		BackgroundColor3 = COLORS.CardElevated,
		BackgroundTransparency = 0.2,
		Text = "Ctrl K",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		ZIndex = 4,
	}, searchWrap) :: TextLabel
	addCorner(shortcutBadge, 6)
	addStroke(shortcutBadge, COLORS.CardBorder, 0.65, 1)

	local topRight = create("Frame", {
		Size = UDim2.fromOffset(180, 38),
		Position = UDim2.new(1, -180, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, topBar) :: Frame

	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, topRight)

	local livePill = create("Frame", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(62, 28),
		BackgroundColor3 = COLORS.AccentMint,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, topRight) :: Frame
	addCorner(livePill, 14)
	addStroke(livePill, COLORS.AccentMint, 0.5, 1)

	State.liveDot = create("Frame", {
		Size = UDim2.fromOffset(7, 7),
		Position = UDim2.new(0, 10, 0.5, -3.5),
		BackgroundColor3 = COLORS.AccentMint,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, livePill) :: Frame
	addCorner(State.liveDot :: Frame, 4)

	local liveLabel = create("TextLabel", {
		Size = UDim2.new(1, -22, 1, 0),
		Position = UDim2.fromOffset(20, 0),
		BackgroundTransparency = 1,
		Text = "Live",
		TextColor3 = COLORS.AccentMint,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	}, livePill) :: TextLabel

	local minBtn = create("TextButton", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = COLORS.CardElevated,
		BackgroundTransparency = 0.25,
		Text = "—",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = true,
		ZIndex = 3,
	}, topRight) :: TextButton
	addCorner(minBtn, 8)
	addStroke(minBtn, COLORS.CardBorder, 0.6, 1)

	local closeBtn = create("TextButton", {
		LayoutOrder = 3,
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = COLORS.AccentDanger,
		BackgroundTransparency = 0.25,
		Text = "X",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		AutoButtonColor = true,
		ZIndex = 3,
	}, topRight) :: TextButton
	addCorner(closeBtn, 8)
	addStroke(closeBtn, COLORS.AccentDanger, 0.45, 1)

	-- Floating Minimized Pill
	local floatingPill = create("TextButton", {
		Name = "TNSFloatingPill",
		Size = UDim2.fromOffset(56, 56),
		Position = UDim2.new(0, 20, 0.5, -28),
		BackgroundColor3 = COLORS.Card,
		BackgroundTransparency = 0.12,
		Text = "TNS",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Visible = false,
		AutoButtonColor = true,
	}, screenGui) :: TextButton
	addCorner(floatingPill, 28)
	addStroke(floatingPill, COLORS.AccentCyan, 0.25, 1.5)
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.AccentIndigo),
			ColorSequenceKeypoint.new(1, COLORS.BgMain),
		}),
		Rotation = 135,
	}, floatingPill)
	local pillScale = create("UIScale", { Scale = 1 }, floatingPill) :: UIScale

	-- Content Area
	local contentScroll = create("ScrollingFrame", {
		Name = "ContentArea",
		Size = UDim2.new(1, -216, 1, -74),
		Position = UDim2.fromOffset(202, 62),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = COLORS.AccentIndigo,
		ZIndex = 3,
	}, main) :: ScrollingFrame

	local function clearContent()
		State.dashRefs = nil
		State.fpsPageRefs = nil
		State.pingPageRefs = nil
		for _, child in ipairs(contentScroll:GetChildren()) do
			child:Destroy()
		end
		contentScroll.CanvasPosition = Vector2.zero
	end

	local function updateNavVisuals(pageName: string)
		for name, btn in pairs(State.navButtons) do
			local isActive = (name == pageName)
			tween(btn, 0.16, {
				BackgroundTransparency = if isActive then 0.35 else 1,
				BackgroundColor3 = if isActive then COLORS.AccentIndigo else COLORS.Card,
			})
			local lbl = State.navLabels[name]
			if lbl then
				tween(lbl, 0.16, {
					TextColor3 = if isActive then COLORS.Text else COLORS.TextSub,
				})
			end
			local ind = State.navIndicators[name]
			if ind then
				tween(ind, 0.16, {
					BackgroundTransparency = if isActive then 0 else 1,
				})
			end
		end
	end

	local function playPageTransition()
		if not State.animationsEnabled then
			contentScroll.Position = UDim2.fromOffset(202, 62)
			return
		end
		contentScroll.Position = UDim2.fromOffset(218, 62)
		local info = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(contentScroll, info, {
			Position = UDim2.fromOffset(202, 62),
		}):Play()
	end

	local function playOpenAnimation()
		windowAnimToken += 1
		local myToken = windowAnimToken
		local targetScale = getTargetScale()
		local targetPos = savedOpenPos

		floatingPill.Visible = false
		main.Visible = true

		if not State.animationsEnabled then
			isWindowAnimating = false
			mainScale.Scale = targetScale
			main.Position = targetPos
			main.BackgroundTransparency = State.glassTransparency
			return
		end

		isWindowAnimating = true
		mainScale.Scale = targetScale * 0.88
		main.Position = UDim2.new(targetPos.X.Scale, targetPos.X.Offset, targetPos.Y.Scale, targetPos.Y.Offset + 18)
		main.BackgroundTransparency = 0.72

		TweenService:Create(
			mainScale,
			TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = targetScale }
		):Play()
		TweenService:Create(
			main,
			TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = targetPos }
		):Play()
		TweenService:Create(
			main,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = State.glassTransparency }
		):Play()

		task.delay(0.44, function()
			if myToken == windowAnimToken and not State.cleanedUp then
				isWindowAnimating = false
				mainScale.Scale = getTargetScale()
			end
		end)
	end

	local function playCloseAnimation(onFinished: () -> ())
		windowAnimToken += 1
		local myToken = windowAnimToken
		savedOpenPos = main.Position

		if not State.animationsEnabled or not main.Visible then
			isWindowAnimating = false
			onFinished()
			return
		end

		isWindowAnimating = true
		local targetScale = getTargetScale()
		local exitPos = UDim2.new(savedOpenPos.X.Scale, savedOpenPos.X.Offset, savedOpenPos.Y.Scale, savedOpenPos.Y.Offset + 14)

		TweenService:Create(
			mainScale,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = targetScale * 0.88 }
		):Play()
		TweenService:Create(
			main,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = exitPos }
		):Play()
		TweenService:Create(
			main,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ BackgroundTransparency = 0.85 }
		):Play()

		task.delay(0.23, function()
			if myToken == windowAnimToken then
				isWindowAnimating = false
				onFinished()
			end
		end)
	end

	local function cleanup()
		if State.cleanedUp then
			return
		end
		State.cleanedUp = true
		State.sceneScanId += 1
		State.liveMonitorEnabled = false
		if camChangedConn and camChangedConn.Connected then
			camChangedConn:Disconnect()
		end
		for _, conn in ipairs(State.connections) do
			if conn.Connected then
				conn:Disconnect()
			end
		end
		table.clear(State.connections)
		if screenGui.Parent then
			screenGui:Destroy()
		end
	end

	local function setMinimized(minimized: boolean)
		if minimized then
			playCloseAnimation(function()
				if State.cleanedUp then
					return
				end
				main.Visible = false
				floatingPill.Visible = true
				if State.animationsEnabled then
					pillScale.Scale = 0.55
					TweenService:Create(
						pillScale,
						TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Scale = 1 }
					):Play()
				else
					pillScale.Scale = 1
				end
			end)
		else
			playOpenAnimation()
		end
	end

	local function attachDrag(handle: GuiObject, target: GuiObject, onClick: (() -> ())?)
		local dragging = false
		local dragged = false
		local dragInput: InputObject? = nil
		local dragStart = Vector3.zero
		local startPos = target.Position

		State.track(handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragged = false
				dragInput = input
				dragStart = input.Position
				startPos = target.Position
			end
		end))

		State.track(UserInputService.InputChanged:Connect(function(input)
			if not dragging then
				return
			end
			local validMove = input.UserInputType == Enum.UserInputType.MouseMovement
				or (input.UserInputType == Enum.UserInputType.Touch and input == dragInput)
			if not validMove then
				return
			end
			local delta = input.Position - dragStart
			if delta.Magnitude >= 6 then
				dragged = true
			end
			local cam = Workspace.CurrentCamera
			local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
			local nx = math.clamp(startPos.X.Offset + delta.X, -vp.X * startPos.X.Scale + 12, vp.X * (1 - startPos.X.Scale) - 80)
			local ny = math.clamp(startPos.Y.Offset + delta.Y, -vp.Y * startPos.Y.Scale + 12, vp.Y * (1 - startPos.Y.Scale) - 56)
			target.Position = UDim2.new(startPos.X.Scale, nx, startPos.Y.Scale, ny)
		end))

		State.track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging and not dragged and onClick then
					onClick()
				end
				dragging = false
				dragInput = nil
			end
		end))
	end

	attachDrag(brandRow, main, nil)
	attachDrag(topBar, main, nil)
	attachDrag(floatingPill, floatingPill, function()
		setMinimized(false)
	end)

	State.track(minBtn.MouseButton1Click:Connect(function()
		setMinimized(true)
	end))
	State.track(closeBtn.MouseButton1Click:Connect(function()
		if not State.cleanedUp then
			playCloseAnimation(cleanup)
		end
	end))
	State.track(screenGui.Destroying:Connect(cleanup))

	State.track(UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.K and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			if main.Visible then
				searchBox:CaptureFocus()
			end
		end
	end))

	local function buildSidebar(
		navGroups: { { header: string?, items: { { name: string, glyph: string } } } },
		onNavigate: (pageName: string) -> ()
	)
		local layoutOrder = 0
		for _, group in ipairs(navGroups) do
			if group.header then
				layoutOrder += 1
				create("TextLabel", {
					LayoutOrder = layoutOrder,
					Size = UDim2.new(1, -12, 0, 22),
					BackgroundTransparency = 1,
					Text = "  " .. group.header,
					TextColor3 = COLORS.TextMuted,
					Font = Enum.Font.GothamBold,
					TextSize = 9,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Bottom,
					ZIndex = 3,
				}, navScroll)
			end

			for _, item in ipairs(group.items) do
				layoutOrder += 1
				local btn = create("TextButton", {
					Name = "Nav_" .. item.name,
					LayoutOrder = layoutOrder,
					Size = UDim2.new(1, -4, 0, 34),
					BackgroundColor3 = COLORS.Card,
					BackgroundTransparency = 1,
					Text = "",
					AutoButtonColor = false,
					ZIndex = 3,
				}, navScroll) :: TextButton
				addCorner(btn, 8)

				local ind = create("Frame", {
					Size = UDim2.fromOffset(3, 18),
					Position = UDim2.new(0, 4, 0.5, -9),
					BackgroundColor3 = COLORS.AccentCyan,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ZIndex = 4,
				}, btn) :: Frame
				addCorner(ind, 2)

				create("TextLabel", {
					Size = UDim2.fromOffset(18, 34),
					Position = UDim2.fromOffset(11, 0),
					BackgroundTransparency = 1,
					Text = item.glyph,
					TextColor3 = COLORS.AccentCyan,
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					ZIndex = 4,
				}, btn)

				local nameLbl = create("TextLabel", {
					Size = UDim2.new(1, -40, 1, 0),
					Position = UDim2.fromOffset(34, 0),
					BackgroundTransparency = 1,
					Text = item.name,
					TextColor3 = COLORS.TextSub,
					Font = Enum.Font.GothamMedium,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 4,
				}, btn) :: TextLabel

				State.navButtons[item.name] = btn
				State.navLabels[item.name] = nameLbl
				State.navIndicators[item.name] = ind

				btn.MouseEnter:Connect(function()
					if State.activePage ~= item.name then
						tween(btn, 0.12, { BackgroundTransparency = 0.72 })
						tween(nameLbl, 0.12, { TextColor3 = COLORS.Text })
					end
				end)
				btn.MouseLeave:Connect(function()
					if State.activePage ~= item.name then
						tween(btn, 0.12, { BackgroundTransparency = 1 })
						tween(nameLbl, 0.12, { TextColor3 = COLORS.TextSub })
					end
				end)
				btn.MouseButton1Click:Connect(function()
					onNavigate(item.name)
				end)
			end
		end
	end

	return {
		screenGui = screenGui,
		main = main,
		navScroll = navScroll,
		contentScroll = contentScroll,
		searchBox = searchBox,
		liveLabel = liveLabel,
		clearContent = clearContent,
		updateNavVisuals = updateNavVisuals,
		playPageTransition = playPageTransition,
		playOpenAnimation = playOpenAnimation,
		playCloseAnimation = playCloseAnimation,
		setMinimized = setMinimized,
		cleanup = cleanup,
		buildSidebar = buildSidebar,
	}
end

return Shell
