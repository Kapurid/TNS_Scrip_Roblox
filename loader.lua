--========================================================
-- TNS SCRIPT | SOLARA / EXECUTOR LOADER
-- Jalankan 1 baris ini di Solara:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Kapurid/TNS_Scrip_Roblox/main/loader.lua"))()
--========================================================

local BASE_URL = "https://raw.githubusercontent.com/Kapurid/TNS_Scrip_Roblox/main/"
local moduleCache = {}
local loading = {}

local function dirname(path)
	return (string.match(path, "^(.*)/[^/]+$") or "")
end

local function makeScriptNode(path)
	local node = {
		__tnsPath = path,
	}
	return setmetatable(node, {
		__index = function(_, key)
			if key == "Parent" then
				return makeScriptNode(dirname(path))
			end
			if path == "" then
				return makeScriptNode(key)
			end
			return makeScriptNode(path .. "/" .. key)
		end,
	})
end

local function fetchSource(filePath)
	local url = BASE_URL .. filePath .. ".lua"
	local ok, src = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not ok or type(src) ~= "string" or src == "" then
		error("[TNS Loader] Gagal download: " .. url .. " (" .. tostring(src) .. ")", 2)
	end
	return src
end

local loadModule

local function customRequire(target)
	if type(target) == "table" and type(target.__tnsPath) == "string" then
		return loadModule(target.__tnsPath)
	end
	return require(target)
end

loadModule = function(path)
	if moduleCache[path] ~= nil then
		return moduleCache[path]
	end
	if loading[path] then
		error("[TNS Loader] Circular require terdeteksi: " .. path, 2)
	end

	loading[path] = true
	local src = fetchSource(path)
	-- Bungkus agar `script` dan `require` memakai shim tanpa perlu mengubah file asli
	local wrapped = "local script, require = ...\n" .. src

	local chunk, compileErr = loadstring(wrapped, "@" .. path .. ".lua")
	if type(chunk) ~= "function" then
		loading[path] = nil
		error("[TNS Loader] Compile error di " .. path .. ".lua: " .. tostring(compileErr), 2)
	end

	local fakeScript = makeScriptNode(if path == "init" then "" else path)
	local ok, result = pcall(chunk, fakeScript, customRequire)
	loading[path] = nil
	if not ok then
		error("[TNS Loader] Runtime error di " .. path .. ".lua: " .. tostring(result), 2)
	end

	if result == nil then
		result = true
	end
	moduleCache[path] = result
	return result
end

loadModule("init")
