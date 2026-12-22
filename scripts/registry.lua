--!strict
--========================================================
-- TNS SCRIPT | FEATURE REGISTRY
-- Tambahkan script/fitur baru di sini agar otomatis tampil
-- di halaman "Scripts" pada HUD.
--========================================================

local MapScanner = require(script.Parent.map_scanner)
local TNSDump = require(script.Parent.tns_dump)

local ScriptsPage = require(script.Parent.Parent.hud.pages.scripts)

return function(main: Frame): { ScriptsPage.ScriptModuleEntry }
	return {
		{
			name = "Dump Map (TNS_DUMP)",
			description = "Run saveinstance.luau with live progress bar while HUD stays active",
			category = "Executor • Kapurid/TNS_DUMP",
			enabled = true,
			onRun = function()
				TNSDump.showConfirmation(main)
			end,
		},
		{
			name = "Map Scanner",
			description = "Confirm, scan Workspace, and view real scan progress",
			category = "Workspace • Studio-safe audit",
			enabled = true,
			onRun = function()
				MapScanner.showConfirmation(main)
			end,
		},
		-- Tambahkan script baru di bawah ini:
	}
end
