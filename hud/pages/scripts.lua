--!strict
--========================================================
-- TNS HUD | PAGE: SCRIPTS HUB
--========================================================

local Config = require(script.Parent.Parent.config)
local State = require(script.Parent.Parent.state)
local Utils = require(script.Parent.Parent.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local addStroke = Utils.addStroke
local makeGlassCard = Utils.makeGlassCard

export type ScriptModuleEntry = {
	name: string,
	description: string,
	category: string,
	enabled: boolean,
	onToggle: ((enabled: boolean) -> ())?,
	onRun: (() -> ())?,
}

return function(contentScroll: ScrollingFrame, registeredScripts: { ScriptModuleEntry })
	local startY = Utils.addSectionHeader(contentScroll, "Scripts", "Modular feature hub ready for new Roblox Studio tools and plugins")

	local list = create("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.fromOffset(0, startY),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, contentScroll) :: Frame
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	if #registeredScripts == 0 then
		local emptyCard = makeGlassCard(list, UDim2.new(1, 0, 0, 128), nil, 12)
		emptyCard.LayoutOrder = 1

		local icon = create("Frame", {
			Size = UDim2.fromOffset(38, 38),
			Position = UDim2.fromOffset(18, 22),
			BackgroundColor3 = COLORS.AccentIndigo,
			BackgroundTransparency = 0.28,
			BorderSizePixel = 0,
		}, emptyCard) :: Frame
		addCorner(icon, 10)
		addStroke(icon, COLORS.AccentCyan, 0.5, 1)
		create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "+",
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 20,
		}, icon)

		create("TextLabel", {
			Size = UDim2.new(1, -88, 0, 22),
			Position = UDim2.fromOffset(70, 22),
			BackgroundTransparency = 1,
			Text = "No custom scripts registered yet",
			TextColor3 = COLORS.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, emptyCard)

		create("TextLabel", {
			Size = UDim2.new(1, -88, 0, 44),
			Position = UDim2.fromOffset(70, 48),
			BackgroundTransparency = 1,
			Text = "Add entries to scripts/registry.lua whenever you want to add a new tool, toggle, or action button.",
			TextColor3 = COLORS.TextSub,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}, emptyCard)
		return
	end

	for idx, entry in ipairs(registeredScripts) do
		if entry.onToggle then
			local callback = entry.onToggle
			Utils.makeToggleRow(list, idx, entry.name, entry.category .. "  •  " .. entry.description, entry.enabled, function(v)
				entry.enabled = v
				callback(v)
				State.logActivity(string.format("%s: %s", entry.name, if v then "ON" else "OFF"), COLORS.AccentCyan)
			end)
		else
			local card = makeGlassCard(list, UDim2.new(1, 0, 0, 56), nil, 10)
			card.LayoutOrder = idx

			create("TextLabel", {
				Size = UDim2.new(1, -120, 0, 20),
				Position = UDim2.fromOffset(14, 9),
				BackgroundTransparency = 1,
				Text = entry.name,
				TextColor3 = COLORS.Text,
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, card)

			create("TextLabel", {
				Size = UDim2.new(1, -120, 0, 16),
				Position = UDim2.fromOffset(14, 30),
				BackgroundTransparency = 1,
				Text = entry.category .. "  •  " .. entry.description,
				TextColor3 = COLORS.TextMuted,
				Font = Enum.Font.Gotham,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, card)

			local runBtn = create("TextButton", {
				Size = UDim2.fromOffset(80, 28),
				Position = UDim2.new(1, -94, 0.5, -14),
				BackgroundColor3 = COLORS.AccentIndigo,
				BackgroundTransparency = 0.2,
				Text = "RUN",
				TextColor3 = COLORS.Text,
				Font = Enum.Font.GothamBold,
				TextSize = 11,
			}, card) :: TextButton
			addCorner(runBtn, 8)
			runBtn.MouseButton1Click:Connect(function()
				if entry.onRun then
					entry.onRun()
					State.logActivity("Ran " .. entry.name, COLORS.AccentMint)
				end
			end)
		end
	end
end
