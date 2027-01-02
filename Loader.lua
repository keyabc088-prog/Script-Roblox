-- Check for table that is shared between executions.
if not shared then
	return warn("[Loader] No shared table available.")
end

-- Constants.
local TARGET_SCRIPT = "Kaitun.lua"
local LOCAL_PATHS = {
	TARGET_SCRIPT,
	"Script-Roblox/" .. TARGET_SCRIPT
}
local REMOTE_URL = "https://raw.githubusercontent.com/keyabc088-prog/Script-Roblox/main/" .. TARGET_SCRIPT
local SUPPORTED_PLACE_IDS = {
	[2753915549] = true, -- Sea 1
	[85211729168715] = true, -- Sea 1 (alt)
	[4442272183] = true, -- Sea 2
	[79091703265657] = true, -- Sea 2 (alt)
	[7449423635] = true, -- Sea 3
	[100117331123089] = true -- Sea 3 (alt)
}

-- State.
local currentStage = "Init"

---Log a stage-tagged error with traceback so failures are easy to pinpoint.
---@param stage string
---@param detail any
local function reportFailure(stage, detail)
	warn("========== [Loader ERROR] ==========")
	warn("Stage   :", stage)
	warn("Target  :", TARGET_SCRIPT)
	warn("PlaceId :", tostring(game.PlaceId))
	warn("Error   :", tostring(detail))
	warn("Trace   :\n" .. debug.traceback("", 2))
	warn("====================================")
end

---Try reading the script from local workspace files first.
---@return string?, string?
local function tryReadLocal()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then
		return nil, nil
	end

	for _, path in ipairs(LOCAL_PATHS) do
		local okExists, exists = pcall(isfile, path)
		if okExists and exists then
			local okRead, content = pcall(readfile, path)
			if okRead and type(content) == "string" and #content > 0 then
				return content, "local:" .. path
			end
		end
	end

	return nil, nil
end

---Fetch remote source using the executor's custom request function.
---@param url string
---@return string
local function fetchRemoteSource(url)
	local httpRequest = request or http_request or (syn and syn.request) or (http and http.request)
	if type(httpRequest) ~= "function" then
		error("No custom HTTP request function found on this executor.")
	end

	local ok, response = pcall(httpRequest, {
		Url = url,
		Method = "GET"
	})

	if not ok then
		error("HTTP request threw an error: " .. tostring(response))
	end
	if type(response) ~= "table" then
		error("HTTP request returned invalid response type: " .. typeof(response))
	end
	if response.StatusCode ~= 200 then
		error("HTTP status " .. tostring(response.StatusCode) .. " for " .. url)
	end
	if type(response.Body) ~= "string" or #response.Body == 0 then
		error("HTTP response body is empty for " .. url)
	end

	return response.Body
end

---Validate PlaceId, load source (local or remote), compile, and execute.
local function runLoader()
	currentStage = "1_PlaceIdCheck"
	if not SUPPORTED_PLACE_IDS[game.PlaceId] then
		return warn("[Loader] Unsupported PlaceId:", game.PlaceId)
	end

	currentStage = "2_FetchSource"
	local source, origin = tryReadLocal()
	if not source then
		local cacheBustedUrl = REMOTE_URL .. "?v=" .. tostring(os.time())
		source = fetchRemoteSource(cacheBustedUrl)
		origin = "remote:" .. cacheBustedUrl
	end

	currentStage = "3_Compile(" .. origin .. ")"
	local chunk, compileError = loadstring(source, "@" .. TARGET_SCRIPT)
	if not chunk then
		error("Syntax/Compile error: " .. tostring(compileError))
	end

	currentStage = "4_Runtime(" .. origin .. ")"
	chunk()
	print("[Loader] Loaded " .. TARGET_SCRIPT .. " successfully from " .. origin)
end

---Error handler for xpcall.
---@param errorMessage string
local function onLoaderError(errorMessage)
	reportFailure(currentStage, errorMessage)
end

-- Execute with full stage + traceback diagnostics.
xpcall(runLoader, onLoaderError)
