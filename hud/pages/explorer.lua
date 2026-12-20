--!strict
--========================================================
-- TNS HUD | PAGE: WORKSPACE EXPLORER
--========================================================

local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local makeGlassCard = Utils.makeGlassCard

return function(contentScroll: ScrollingFrame)
	local startY = Utils.addSectionHeader(contentScroll, "Workspace Explorer", "Top-level Workspace children (supports top search bar)")
	local q = string.lower(State.searchQuery)

	local listWrap = create("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.fromOffset(0, startY),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, contentScroll) :: Frame
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, listWrap)

	local shown = 0
	for i, child in ipairs(Workspace:GetChildren()) do
		local matches = (q == "")
			or string.find(string.lower(child.Name), q, 1, true) ~= nil
			or string.find(string.lower(child.ClassName), q, 1, true) ~= nil

		if matches then
			shown += 1
			local row = makeGlassCard(listWrap, UDim2.new(1, 0, 0, 36), nil, 8)
			row.LayoutOrder = i
			create("TextLabel", {
				Size = UDim2.new(0.68, -14, 1, 0),
				Position = UDim2.fromOffset(14, 0),
				BackgroundTransparency = 1,
				Text = child.Name,
				TextColor3 = COLORS.Text,
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, row)
			create("TextLabel", {
				Size = UDim2.new(0.32, -14, 1, 0),
				Position = UDim2.new(0.68, 0, 0, 0),
				BackgroundTransparency = 1,
				Text = child.ClassName,
				TextColor3 = COLORS.AccentCyan,
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, row)
		end
	end

	if shown == 0 then
		local empty = makeGlassCard(listWrap, UDim2.new(1, 0, 0, 44), nil, 8)
		create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "No Workspace objects match \"" .. State.searchQuery .. "\"",
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.Gotham,
			TextSize = 12,
		}, empty)
	end
end
