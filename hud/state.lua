--!strict
--========================================================
-- TNS HUD | RUNTIME STATE & TELEMETRY HELPERS
--========================================================

local Stats = game:GetService("Stats")
local Config = require(script.Parent.config)

export type SceneStats = {
	baseParts: number,
	models: number,
	folders: number,
	scripts: number,
	other: number,
	total: number,
	lastScan: string,
}

export type ActivityEntry = {
	text: string,
	time: string,
	color: Color3,
}

export type DashboardRefs = {
	fpsVal: TextLabel,
	fpsDelta: TextLabel,
	fpsBars: { Frame },
	playerVal: TextLabel,
	playerDelta: TextLabel,
	playerDots: { Frame },
	pingVal: TextLabel,
	pingDelta: TextLabel,
	pingBars: { Frame },
	memVal: TextLabel,
	memDelta: TextLabel,
	memDots: { Frame },
	sceneTotal: TextLabel,
	sceneLegend: { [string]: { count: TextLabel, pct: TextLabel } },
	flowVals: { fps: TextLabel, players: TextLabel, ping: TextLabel, mem: TextLabel },
	flowPills: { fps: TextLabel, players: TextLabel, ping: TextLabel, mem: TextLabel },
	healthValue: TextLabel,
	classBars: { [string]: { fill: Frame, val: TextLabel } },
	bubbles: { [string]: TextLabel },
	activityLabels: { { text: TextLabel, time: TextLabel } },
}

export type MetricPageRefs = {
	val: TextLabel,
	stats: TextLabel,
	bars: { Frame },
}

local State = {
	connections = {} :: { RBXScriptConnection },
	cleanedUp = false,
	liveMonitorEnabled = true,
	animationsEnabled = true,
	glassTransparency = 0.14,
	activePage = "Dashboard",
	searchQuery = "",

	fpsHistory = {} :: { number },
	pingHistory = {} :: { number },
	memHistory = {} :: { number },
	currentFPS = 0,
	currentPing = 0,
	currentMemory = 0,
	baselineMemory = nil :: number?,

	sceneStats = {
		baseParts = 0,
		models = 0,
		folders = 0,
		scripts = 0,
		other = 0,
		total = 0,
		lastScan = "Scanning...",
	} :: SceneStats,
	isScanningScene = false,
	sceneScanId = 0,
	isDumpingMap = false,

	activityLog = {} :: { ActivityEntry },
	navButtons = {} :: { [string]: TextButton },
	navLabels = {} :: { [string]: TextLabel },
	navIndicators = {} :: { [string]: Frame },

	dashRefs = nil :: DashboardRefs?,
	fpsPageRefs = nil :: MetricPageRefs?,
	pingPageRefs = nil :: MetricPageRefs?,
	liveDot = nil :: Frame?,
}

function State.track(conn: RBXScriptConnection): RBXScriptConnection
	table.insert(State.connections, conn)
	return conn
end

function State.pushHistory(list: { number }, value: number)
	table.insert(list, value)
	if #list > Config.MAX_HISTORY then
		table.remove(list, 1)
	end
end

function State.computeMinAvgMax(list: { number }): (number, number, number)
	if #list == 0 then
		return 0, 0, 0
	end
	local minV = list[1]
	local maxV = list[1]
	local sum = 0
	for _, v in ipairs(list) do
		if v < minV then
			minV = v
		end
		if v > maxV then
			maxV = v
		end
		sum += v
	end
	return minV, sum / #list, maxV
end

function State.parsePingMs(): (number, boolean)
	local ok, raw = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValueString()
	end)
	if not ok or type(raw) ~= "string" then
		return 0, false
	end
	local numeric = string.match(raw, "[%d%.]+")
	local value = if numeric then tonumber(numeric) else nil
	if not value then
		return 0, false
	end
	return math.floor(value + 0.5), true
end

function State.logActivity(text: string, color: Color3?)
	table.insert(State.activityLog, 1, {
		text = text,
		time = os.date("%H:%M:%S") :: string,
		color = color or Config.COLORS.AccentCyan,
	})
	while #State.activityLog > Config.MAX_ACTIVITY_LOGS do
		table.remove(State.activityLog)
	end
end

function State.safePct(part: number, total: number): number
	if total <= 0 then
		return 0
	end
	return (part / total) * 100
end

return State
