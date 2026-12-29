-- Check for table that is shared between executions.
if not shared then
	return warn("No shared, no script.")
end

-- Constants.
local SCRIPT_URL = "https://raw.githubusercontent.com/keyabc088-prog/Script-Roblox/main/FarmRewrite.lua"
local SUPPORTED_PLACE_IDS = {
	[2753915549] = true, -- Sea 1
	[85211729168715] = true, -- Sea 1 (alt)
	[4442272183] = true, -- Sea 2
	[79091703265657] = true, -- Sea 2 (alt)
	[7449423635] = true, -- Sea 3
	[100117331123089] = true -- Sea 3 (alt)
}

---Fetch remote source using the executor's custom request function.
---@param url string
---@return string?
local function fetchSource(url)
	local httpRequest = request or http_request or (syn and syn.request) or (http and http.request)
	if type(httpRequest) ~= "function" then
		error("Custom request function is not available.")
	end

	local response = httpRequest({
		Url = url,
		Method = "GET"
	})

	if not response or response.StatusCode ~= 200 or type(response.Body) ~= "string" then
		error("Failed to fetch script (status: " .. tostring(response and response.StatusCode) .. ").")
	end

	return response.Body
end

---Validate PlaceId, download, and execute the remote script.
local function loadMainScript()
	if not SUPPORTED_PLACE_IDS[game.PlaceId] then
		return warn("Unsupported PlaceId:", game.PlaceId)
	end

	local source = fetchSource(SCRIPT_URL)
	local chunk, compileError = loadstring(source)
	if not chunk then
		error("Compile error: " .. tostring(compileError))
	end

	chunk()
end

---This is called when loading fails.
---@param errorMessage string
local function onLoadError(errorMessage)
	warn("Loader failed.")
	warn(errorMessage)
	warn(debug.traceback())
end

-- Safely fetch and run the main script.
xpcall(loadMainScript, onLoadError)
