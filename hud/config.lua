--!strict
--========================================================
-- TNS HUD | CONFIGURATION & PALETTE
--========================================================

local Config = {
	GUI_NAME = "TNSScriptDashboard",
	BASE_WIDTH = 940,
	BASE_HEIGHT = 560,
	MAX_HISTORY = 24,
	SCAN_BATCH_SIZE = 300,
	MAX_ACTIVITY_LOGS = 20,

	COLORS = {
		BgDeep = Color3.fromHex("#070C1A"),
		BgMain = Color3.fromHex("#0B1326"),
		BgGlow = Color3.fromHex("#182E5C"),
		Sidebar = Color3.fromHex("#091021"),
		Card = Color3.fromHex("#10192D"),
		CardElevated = Color3.fromHex("#15223C"),
		CardBorder = Color3.fromHex("#364B75"),
		AccentIndigo = Color3.fromHex("#6C5CE7"),
		AccentViolet = Color3.fromHex("#816BFF"),
		AccentCyan = Color3.fromHex("#57B8FF"),
		AccentMint = Color3.fromHex("#45E3A8"),
		AccentAmber = Color3.fromHex("#F5B749"),
		AccentDanger = Color3.fromHex("#F05D72"),
		Text = Color3.fromHex("#F2F6FF"),
		TextSub = Color3.fromHex("#9FB0CE"),
		TextMuted = Color3.fromHex("#667899"),
	},
}

return Config
