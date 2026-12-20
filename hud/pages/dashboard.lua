--!strict
--========================================================
-- TNS HUD | PAGE: DASHBOARD
--========================================================

local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local addStroke = Utils.addStroke
local makeGlassCard = Utils.makeGlassCard

return function(contentScroll: ScrollingFrame, onRescan: () -> ())
	local refs: State.DashboardRefs = {
		fpsVal = nil :: any,
		fpsDelta = nil :: any,
		fpsBars = {},
		playerVal = nil :: any,
		playerDelta = nil :: any,
		playerDots = {},
		pingVal = nil :: any,
		pingDelta = nil :: any,
		pingBars = {},
		memVal = nil :: any,
		memDelta = nil :: any,
		memDots = {},
		sceneTotal = nil :: any,
		sceneLegend = {},
		flowVals = {} :: any,
		flowPills = {} :: any,
		healthValue = nil :: any,
		classBars = {},
		bubbles = {},
		activityLabels = {},
	}

	local cardW = 172
	local gap = 12
	local row1H = 122

	local function makeKPICard(index: number, titleText: string, showLive: boolean): (Frame, TextLabel, TextLabel)
		local card = makeGlassCard(contentScroll, UDim2.fromOffset(cardW, row1H), UDim2.fromOffset((index - 1) * (cardW + gap), 0), 12)

		create("TextLabel", {
			Size = UDim2.new(1, -56, 0, 18),
			Position = UDim2.fromOffset(12, 10),
			BackgroundTransparency = 1,
			Text = titleText,
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, card)

		if showLive then
			local badge = create("Frame", {
				Size = UDim2.fromOffset(38, 16),
				Position = UDim2.new(1, -48, 0, 11),
				BackgroundColor3 = COLORS.AccentMint,
				BackgroundTransparency = 0.82,
				BorderSizePixel = 0,
			}, card) :: Frame
			addCorner(badge, 8)
			create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "● Live",
				TextColor3 = COLORS.AccentMint,
				Font = Enum.Font.GothamBold,
				TextSize = 9,
			}, badge)
		end

		local bigVal = create("TextLabel", {
			Size = UDim2.new(1, -24, 0, 30),
			Position = UDim2.fromOffset(12, 28),
			BackgroundTransparency = 1,
			Text = "—",
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 23,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, card) :: TextLabel

		local deltaLabel = create("TextLabel", {
			Size = UDim2.new(1, -24, 0, 16),
			Position = UDim2.fromOffset(12, 57),
			BackgroundTransparency = 1,
			Text = "Waiting...",
			TextColor3 = COLORS.AccentMint,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, card) :: TextLabel

		return card, bigVal, deltaLabel
	end

	-- Card 1: FPS + Mini Bar Sparkline
	local fpsCard, fpsVal, fpsDelta = makeKPICard(1, "Frame Rate", true)
	refs.fpsVal = fpsVal
	refs.fpsDelta = fpsDelta
	local fpsChart = create("Frame", {
		Size = UDim2.new(1, -20, 0, 34),
		Position = UDim2.new(0, 10, 1, -42),
		BackgroundTransparency = 1,
	}, fpsCard) :: Frame
	for i = 1, 18 do
		local bar = create("Frame", {
			Size = UDim2.new(0, 6, 0.25, 0),
			Position = UDim2.new(0, (i - 1) * 8.4, 1, 0),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = if i > 11 then COLORS.AccentCyan else COLORS.AccentIndigo,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		}, fpsChart) :: Frame
		addCorner(bar, 2)
		table.insert(refs.fpsBars, bar)
	end

	-- Card 2: Players + Dot Matrix
	local playerCard, playerVal, playerDelta = makeKPICard(2, "Active Players", false)
	refs.playerVal = playerVal
	refs.playerDelta = playerDelta
	local dotMatrix = create("Frame", {
		Size = UDim2.new(1, -20, 0, 36),
		Position = UDim2.new(0, 10, 1, -42),
		BackgroundTransparency = 1,
	}, playerCard) :: Frame
	create("UIGridLayout", {
		CellSize = UDim2.fromOffset(5, 5),
		CellPadding = UDim2.fromOffset(5.4, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, dotMatrix)
	for i = 1, 42 do
		local d = create("Frame", {
			LayoutOrder = i,
			BackgroundColor3 = COLORS.AccentIndigo,
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
		}, dotMatrix) :: Frame
		addCorner(d, 3)
		table.insert(refs.playerDots, d)
	end

	-- Card 3: Ping + Mint Wave Bars
	local pingCard, pingVal, pingDelta = makeKPICard(3, "Network Ping", false)
	refs.pingVal = pingVal
	refs.pingDelta = pingDelta
	local pingChart = create("Frame", {
		Size = UDim2.new(1, -20, 0, 34),
		Position = UDim2.new(0, 10, 1, -42),
		BackgroundTransparency = 1,
	}, pingCard) :: Frame
	for i = 1, 18 do
		local bar = create("Frame", {
			Size = UDim2.new(0, 7, 0.2, 0),
			Position = UDim2.new(0, (i - 1) * 8.4, 1, 0),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = COLORS.AccentMint,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
		}, pingChart) :: Frame
		addCorner(bar, 3)
		table.insert(refs.pingBars, bar)
	end

	-- Card 4: Memory + Dot Trendline
	local memCard, memVal, memDelta = makeKPICard(4, "Client Memory", false)
	refs.memVal = memVal
	refs.memDelta = memDelta
	local memChart = create("Frame", {
		Size = UDim2.new(1, -20, 0, 34),
		Position = UDim2.new(0, 10, 1, -42),
		BackgroundTransparency = 1,
	}, memCard) :: Frame
	for i = 1, 14 do
		local dot = create("Frame", {
			Size = UDim2.fromOffset(6, 6),
			Position = UDim2.new(0, (i - 1) * 11, 0.6, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = COLORS.AccentCyan,
			BorderSizePixel = 0,
		}, memChart) :: Frame
		addCorner(dot, 3)
		addStroke(dot, COLORS.AccentIndigo, 0.35, 1)
		table.insert(refs.memDots, dot)
	end

	-- Row 2: Scene Breakdown & Telemetry Flow
	local row2Y = row1H + 14
	local row2H = 186

	local sceneCard = makeGlassCard(contentScroll, UDim2.fromOffset(278, row2H), UDim2.fromOffset(0, row2Y), 12)
	create("TextLabel", {
		Size = UDim2.new(1, -80, 0, 22),
		Position = UDim2.fromOffset(14, 10),
		BackgroundTransparency = 1,
		Text = "Scene Breakdown",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, sceneCard)

	local scanTag = create("TextButton", {
		Size = UDim2.fromOffset(62, 20),
		Position = UDim2.new(1, -74, 0, 11),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "Rescan",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
	}, sceneCard) :: TextButton
	addCorner(scanTag, 6)
	addStroke(scanTag, COLORS.CardBorder, 0.6, 1)
	scanTag.MouseButton1Click:Connect(onRescan)

	local ringOuter = create("Frame", {
		Size = UDim2.fromOffset(112, 112),
		Position = UDim2.fromOffset(14, 48),
		BackgroundColor3 = COLORS.AccentIndigo,
		BorderSizePixel = 0,
	}, sceneCard) :: Frame
	addCorner(ringOuter, 56)
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.AccentIndigo),
			ColorSequenceKeypoint.new(0.45, COLORS.AccentCyan),
			ColorSequenceKeypoint.new(0.75, COLORS.AccentMint),
			ColorSequenceKeypoint.new(1, COLORS.AccentViolet),
		}),
		Rotation = 45,
	}, ringOuter)

	local ringInner = create("Frame", {
		Size = UDim2.fromOffset(82, 82),
		Position = UDim2.new(0.5, -41, 0.5, -41),
		BackgroundColor3 = COLORS.BgMain,
		BorderSizePixel = 0,
	}, ringOuter) :: Frame
	addCorner(ringInner, 41)

	refs.sceneTotal = create("TextLabel", {
		Size = UDim2.new(1, -8, 0, 26),
		Position = UDim2.new(0, 4, 0.5, -18),
		BackgroundTransparency = 1,
		Text = "—",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
	}, ringInner) :: TextLabel
	create("TextLabel", {
		Size = UDim2.new(1, -8, 0, 14),
		Position = UDim2.new(0, 4, 0.5, 6),
		BackgroundTransparency = 1,
		Text = "Instances",
		TextColor3 = COLORS.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 9,
	}, ringInner)

	local legendItems = {
		{ key = "baseParts", label = "BaseParts", color = COLORS.AccentIndigo },
		{ key = "models", label = "Models", color = COLORS.AccentCyan },
		{ key = "folders", label = "Folders", color = COLORS.AccentMint },
		{ key = "scripts", label = "Scripts", color = COLORS.AccentViolet },
		{ key = "other", label = "Other", color = Color3.fromHex("#5A6E94") },
	}
	for i, item in ipairs(legendItems) do
		local ly = 40 + (i - 1) * 28
		local dot = create("Frame", {
			Size = UDim2.fromOffset(7, 7),
			Position = UDim2.fromOffset(138, ly + 4),
			BackgroundColor3 = item.color,
			BorderSizePixel = 0,
		}, sceneCard) :: Frame
		addCorner(dot, 4)

		create("TextLabel", {
			Size = UDim2.fromOffset(76, 13),
			Position = UDim2.fromOffset(150, ly),
			BackgroundTransparency = 1,
			Text = item.label,
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, sceneCard)

		local cLbl = create("TextLabel", {
			Size = UDim2.fromOffset(76, 11),
			Position = UDim2.fromOffset(150, ly + 12),
			BackgroundTransparency = 1,
			Text = "0",
			TextColor3 = COLORS.TextMuted,
			Font = Enum.Font.Gotham,
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, sceneCard) :: TextLabel

		local pLbl = create("TextLabel", {
			Size = UDim2.fromOffset(42, 16),
			Position = UDim2.new(1, -50, 0, ly + 3),
			BackgroundTransparency = 1,
			Text = "0%",
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, sceneCard) :: TextLabel

		refs.sceneLegend[item.key] = { count = cLbl, pct = pLbl }
	end

	-- Telemetry Flow
	local flowCard = makeGlassCard(contentScroll, UDim2.fromOffset(434, row2H), UDim2.fromOffset(290, row2Y), 12)
	create("TextLabel", {
		Size = UDim2.new(1, -28, 0, 22),
		Position = UDim2.fromOffset(14, 10),
		BackgroundTransparency = 1,
		Text = "Telemetry Flow",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, flowCard)

	local stages = {
		{ key = "fps", label = "1. Frame Rate" },
		{ key = "players", label = "2. Players" },
		{ key = "ping", label = "3. Latency" },
		{ key = "mem", label = "4. Memory" },
	}
	for i, st in ipairs(stages) do
		local sx = 14 + (i - 1) * 102
		create("TextLabel", {
			Size = UDim2.fromOffset(96, 14),
			Position = UDim2.fromOffset(sx, 36),
			BackgroundTransparency = 1,
			Text = st.label,
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.Gotham,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, flowCard)

		local valLbl = create("TextLabel", {
			Size = UDim2.fromOffset(96, 22),
			Position = UDim2.fromOffset(sx, 50),
			BackgroundTransparency = 1,
			Text = "—",
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, flowCard) :: TextLabel

		local pillLbl = create("TextLabel", {
			Size = UDim2.fromOffset(58, 18),
			Position = UDim2.fromOffset(sx, 75),
			BackgroundColor3 = COLORS.CardElevated,
			Text = "—",
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 9,
		}, flowCard) :: TextLabel
		addCorner(pillLbl, 6)
		addStroke(pillLbl, COLORS.CardBorder, 0.5, 1)

		;(refs.flowVals :: any)[st.key] = valLbl
		;(refs.flowPills :: any)[st.key] = pillLbl

		if i < 4 then
			create("Frame", {
				Size = UDim2.fromOffset(1, 78),
				Position = UDim2.fromOffset(sx + 98, 52),
				BackgroundColor3 = COLORS.CardBorder,
				BackgroundTransparency = 0.72,
				BorderSizePixel = 0,
			}, flowCard)
		end
	end

	local ribbonCount = 32
	local ribbonWrap = create("Frame", {
		Size = UDim2.new(1, -28, 0, 36),
		Position = UDim2.fromOffset(14, 102),
		BackgroundTransparency = 1,
	}, flowCard) :: Frame

	local function ribbonColorAt(t: number): Color3
		if t < 0.5 then
			return COLORS.AccentIndigo:Lerp(COLORS.AccentCyan, t * 2)
		end
		return COLORS.AccentCyan:Lerp(COLORS.AccentMint, (t - 0.5) * 2)
	end

	for i = 1, ribbonCount do
		local t0 = (i - 1) / ribbonCount
		local t1 = i / ribbonCount
		local wave = math.sin(t0 * math.pi * 1.6) * 2.5
		local h = math.clamp(34 * ((1 - t0) ^ 0.85) + 4 + wave, 4, 34)
		local seg = create("Frame", {
			Size = UDim2.new(1 / ribbonCount, 1, 0, h),
			Position = UDim2.new(t0, 0, 0.5, -h / 2),
			BackgroundColor3 = ribbonColorAt((t0 + t1) * 0.5),
			BackgroundTransparency = 0.16,
			BorderSizePixel = 0,
		}, ribbonWrap) :: Frame
		addCorner(seg, 1)
	end

	local healthBar = create("Frame", {
		Size = UDim2.new(1, -28, 0, 28),
		Position = UDim2.fromOffset(14, 146),
		BackgroundColor3 = COLORS.BgDeep,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, flowCard) :: Frame
	addCorner(healthBar, 8)
	addStroke(healthBar, COLORS.CardBorder, 0.55, 1)

	create("TextLabel", {
		Size = UDim2.new(0.65, 0, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1,
		Text = "Overall Client Health",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, healthBar)

	refs.healthValue = create("TextLabel", {
		Size = UDim2.new(0.35, -12, 1, 0),
		Position = UDim2.new(0.65, 0, 0, 0),
		BackgroundTransparency = 1,
		Text = "Good",
		TextColor3 = COLORS.AccentMint,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, healthBar) :: TextLabel

	-- Row 3: 3 Bottom Cards
	local row3Y = row2Y + row2H + 14
	local row3H = 148

	local classCard = makeGlassCard(contentScroll, UDim2.fromOffset(252, row3H), UDim2.fromOffset(0, row3Y), 12)
	create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 20),
		Position = UDim2.fromOffset(12, 10),
		BackgroundTransparency = 1,
		Text = "Top Object Classes",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, classCard)

	local barDefs = {
		{ key = "baseParts", label = "BasePart", color = Color3.fromHex("#5A4FD6") },
		{ key = "models", label = "Model", color = Color3.fromHex("#735BE8") },
		{ key = "folders", label = "Folder", color = Color3.fromHex("#369FE0") },
		{ key = "scripts", label = "Scripts", color = Color3.fromHex("#2CC28B") },
		{ key = "other", label = "Other", color = Color3.fromHex("#5E7399") },
	}
	for i, bd in ipairs(barDefs) do
		local by = 36 + (i - 1) * 21
		create("TextLabel", {
			Size = UDim2.fromOffset(58, 16),
			Position = UDim2.fromOffset(12, by),
			BackgroundTransparency = 1,
			Text = bd.label,
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.Gotham,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, classCard)

		local trackBg = create("Frame", {
			Size = UDim2.fromOffset(122, 6),
			Position = UDim2.fromOffset(74, by + 5),
			BackgroundColor3 = COLORS.BgDeep,
			BorderSizePixel = 0,
		}, classCard) :: Frame
		addCorner(trackBg, 3)

		local fill = create("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = bd.color,
			BorderSizePixel = 0,
		}, trackBg) :: Frame
		addCorner(fill, 3)

		local val = create("TextLabel", {
			Size = UDim2.fromOffset(42, 16),
			Position = UDim2.new(1, -50, 0, by),
			BackgroundTransparency = 1,
			Text = "0",
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, classCard) :: TextLabel

		refs.classBars[bd.key] = { fill = fill, val = val }
	end

	-- Instance Mix Bubbles
	local bubbleCard = makeGlassCard(contentScroll, UDim2.fromOffset(210, row3H), UDim2.fromOffset(264, row3Y), 12)
	create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 20),
		Position = UDim2.fromOffset(12, 10),
		BackgroundTransparency = 1,
		Text = "Instance Mix",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, bubbleCard)

	local function makeBubble(key: string, x: number, y: number, d: number, color: Color3, label: string)
		local b = create("Frame", {
			Size = UDim2.fromOffset(d, d),
			Position = UDim2.fromOffset(x, y),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.22,
			BorderSizePixel = 0,
		}, bubbleCard) :: Frame
		addCorner(b, d / 2)
		addStroke(b, Color3.new(1, 1, 1), 0.72, 1)

		local pctText = create("TextLabel", {
			Size = UDim2.new(1, -4, 0, d * 0.42),
			Position = UDim2.new(0, 2, 0.21, 0),
			BackgroundTransparency = 1,
			Text = "0%",
			TextColor3 = COLORS.Text,
			TextStrokeColor3 = Color3.fromHex("#060B17"),
			TextStrokeTransparency = 0.55,
			Font = Enum.Font.GothamBold,
			TextSize = if d >= 66 then 13 else 11,
		}, b) :: TextLabel

		create("TextLabel", {
			Size = UDim2.new(1, -4, 0, 12),
			Position = UDim2.new(0, 2, 0.58, 0),
			BackgroundTransparency = 1,
			Text = label,
			TextColor3 = COLORS.Text,
			TextStrokeColor3 = Color3.fromHex("#060B17"),
			TextStrokeTransparency = 0.55,
			Font = Enum.Font.GothamMedium,
			TextSize = if d >= 66 then 9 else 8,
		}, b)

		refs.bubbles[key] = pctText
	end

	makeBubble("baseParts", 14, 42, 74, Color3.fromHex("#4F46CE"), "Parts")
	makeBubble("models", 96, 32, 60, Color3.fromHex("#1F9D75"), "Models")
	makeBubble("folders", 84, 86, 52, Color3.fromHex("#2578B5"), "Folders")
	makeBubble("other", 142, 72, 54, Color3.fromHex("#694CD4"), "Other")

	-- Recent Activity
	local actCard = makeGlassCard(contentScroll, UDim2.fromOffset(238, row3H), UDim2.fromOffset(486, row3Y), 12)
	create("TextLabel", {
		Size = UDim2.new(1, -76, 0, 20),
		Position = UDim2.fromOffset(12, 10),
		BackgroundTransparency = 1,
		Text = "Recent Activity",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, actCard)

	local clearBtn = create("TextButton", {
		Size = UDim2.fromOffset(52, 18),
		Position = UDim2.new(1, -62, 0, 11),
		BackgroundColor3 = COLORS.CardElevated,
		Text = "Clear",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
	}, actCard) :: TextButton
	addCorner(clearBtn, 5)
	addStroke(clearBtn, COLORS.CardBorder, 0.65, 1)
	clearBtn.MouseButton1Click:Connect(function()
		table.clear(State.activityLog)
		State.logActivity("Activity log cleared", COLORS.TextSub)
	end)

	for i = 1, 5 do
		local ry = 36 + (i - 1) * 21
		local txt = create("TextLabel", {
			Size = UDim2.new(1, -70, 0, 16),
			Position = UDim2.fromOffset(12, ry),
			BackgroundTransparency = 1,
			Text = "",
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.Gotham,
			TextSize = 9,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, actCard) :: TextLabel

		local tm = create("TextLabel", {
			Size = UDim2.fromOffset(52, 16),
			Position = UDim2.new(1, -60, 0, ry),
			BackgroundTransparency = 1,
			Text = "",
			TextColor3 = COLORS.TextMuted,
			Font = Enum.Font.Gotham,
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, actCard) :: TextLabel

		table.insert(refs.activityLabels, { text = txt, time = tm })
	end

	State.dashRefs = refs
end
