--!strict
--========================================================
-- TNS HUD | PAGE: PLAYER MONITOR
--========================================================

local Players = game:GetService("Players")
local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local makeGlassCard = Utils.makeGlassCard

return function(contentScroll: ScrollingFrame, localPlayer: Player)
	local startY = Utils.addSectionHeader(contentScroll, "Player Monitor", "Live list of Players API members (supports top search bar)")

	local listWrap = create("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.fromOffset(0, startY),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, contentScroll) :: Frame
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, listWrap)

	local q = string.lower(State.searchQuery)
	local myChar = localPlayer.Character
	local myRoot = if myChar then myChar:FindFirstChild("HumanoidRootPart") else nil
	local matched = 0

	for idx, p in ipairs(Players:GetPlayers()) do
		local matches = (q == "")
			or string.find(string.lower(p.Name), q, 1, true) ~= nil
			or string.find(string.lower(p.DisplayName), q, 1, true) ~= nil

		if matches then
			matched += 1
			local row = makeGlassCard(listWrap, UDim2.new(1, 0, 0, 52), nil, 10)
			row.LayoutOrder = idx

			local char = p.Character
			local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local hp = if hum then string.format("%d / %d HP", math.floor(hum.Health), math.floor(hum.MaxHealth)) else "No Character"
			local dist = "YOU"
			if p ~= localPlayer then
				if root and root:IsA("BasePart") and myRoot and myRoot:IsA("BasePart") then
					dist = string.format("%d studs", math.floor((root.Position - myRoot.Position).Magnitude))
				else
					dist = "N/A"
				end
			end

			local avatar = create("Frame", {
				Size = UDim2.fromOffset(32, 32),
				Position = UDim2.fromOffset(12, 10),
				BackgroundColor3 = if p == localPlayer then COLORS.AccentMint else COLORS.AccentIndigo,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
			}, row) :: Frame
			addCorner(avatar, 16)
			create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = string.upper(string.sub(p.DisplayName, 1, 2)),
				TextColor3 = COLORS.Text,
				Font = Enum.Font.GothamBold,
				TextSize = 11,
			}, avatar)

			create("TextLabel", {
				Size = UDim2.new(0.55, -52, 0, 20),
				Position = UDim2.fromOffset(54, 7),
				BackgroundTransparency = 1,
				Text = string.format("%s (@%s)", p.DisplayName, p.Name),
				TextColor3 = COLORS.Text,
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, row)

			create("TextLabel", {
				Size = UDim2.new(0.55, -52, 0, 16),
				Position = UDim2.fromOffset(54, 27),
				BackgroundTransparency = 1,
				Text = "UserId: " .. tostring(p.UserId),
				TextColor3 = COLORS.TextMuted,
				Font = Enum.Font.Gotham,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, row)

			create("TextLabel", {
				Size = UDim2.new(0.42, -16, 0, 32),
				Position = UDim2.new(0.58, 0, 0, 10),
				BackgroundTransparency = 1,
				Text = hp .. "  |  " .. dist,
				TextColor3 = COLORS.AccentCyan,
				Font = Enum.Font.GothamMedium,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, row)
		end
	end

	if matched == 0 then
		local empty = makeGlassCard(listWrap, UDim2.new(1, 0, 0, 48), nil, 10)
		create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "No players match \"" .. State.searchQuery .. "\"",
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.Gotham,
			TextSize = 12,
		}, empty)
	end
end
