-- HA7HUB loader: one line for every map. A map can be free or need a 24 hour key.
local SERVER = "https://ha7hub.hub-server.workers.dev"
local KEY_FILE = "HA7HUB/key.txt"

local HttpService = game:GetService("HttpService")

local function tell(text)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = "HA7HUB", Text = text, Duration = 6 })
	end)
	warn("[HA7HUB] " .. text)
end

local function fetchUrl(url)
	local req = (syn and syn.request) or request or http_request or (http and http.request)
	if req then
		local ok, res = pcall(req, { Url = url, Method = "GET" })
		if ok and type(res) == "table" then
			return res.StatusCode, tostring(res.Body or "")
		end
		return 0, ""
	end
	local ok, body = pcall(game.HttpGet, game, url)
	if ok then return 200, body end
	return 0, ""
end

local function savedKey()
	local env = getgenv and getgenv() or {}
	if type(env.HA7KEY) == "string" and env.HA7KEY ~= "" then return env.HA7KEY end
	if isfile and readfile then
		local ok, text = pcall(function()
			if isfile(KEY_FILE) then return readfile(KEY_FILE) end
		end)
		if ok and type(text) == "string" then return (string.gsub(text, "%s", "")) end
	end
	return ""
end

local function saveKey(key)
	pcall(function()
		if makefolder and not (isfolder and isfolder("HA7HUB")) then makefolder("HA7HUB") end
		if writefile then writefile(KEY_FILE, key) end
	end)
end

local function ask(key)
	local url = SERVER .. "/load?place=" .. game.PlaceId .. "&id=" .. game:GetService("Players").LocalPlayer.UserId .. "&key=" .. HttpService:UrlEncode(key or "")
	return fetchUrl(url)
end

local function run(code)
	local fn, err = loadstring(code, "=HA7HUB")
	if not fn then return tell("Could not load this map: " .. tostring(err)) end
	return fn()
end

local function keyWindow(firstReason)
	local okLib, SN = pcall(function()
		return loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()
	end)
	if not okLib or not SN then return tell("A key is needed: open " .. SERVER .. "/getkey") end

	local Window = SN:CreateWindow({ Title = "HA7HUB", Subtitle = "Key", Theme = "Midnight", ConfigFolder = "HA7HUB_Key" })
	local tab = Window:CreateTab({ Name = "Key", Icon = "key" })
	local sec = tab:CreateSection("Enter your key")
	local status = sec:CreateLabel(firstReason or "This map needs a key")
	local typed = ""
	sec:CreateInput({ Name = "Key", Placeholder = "HA7-...", Default = "", Callback = function(text)
		typed = string.gsub(text or "", "%s", "")
	end })
	sec:CreateButton({ Name = "Copy Key Link", Callback = function()
		if setclipboard then setclipboard(SERVER .. "/getkey") end
		status:SetText("Link copied: open it in your browser to get a key (valid 24 hours)")
	end })
	sec:CreateButton({ Name = "Check Key", Callback = function()
		if typed == "" then return status:SetText("Type your key first") end
		local code, body = ask(typed)
		if code == 200 then
			saveKey(typed)
			status:SetText("Key accepted")
			task.wait(0.5)
			Window:Destroy()
			run(body)
		elseif body == "KEY_EXPIRED" then
			status:SetText("This key ran out. Get a new one with Copy Key Link")
		elseif code == 0 then
			status:SetText("Could not reach the server, try again")
		else
			status:SetText("That key is not valid")
		end
	end })
end

local key = savedKey()
local code, body = ask(key)

if code == 200 then
	return run(body)
elseif body == "NOT_SUPPORTED" then
	return tell("This map is not supported yet (" .. game.PlaceId .. ")")
elseif body == "KEY_REQUIRED" or body == "KEY_EXPIRED" then
	return keyWindow(body == "KEY_EXPIRED" and "Your key ran out, get a new one" or nil)
end

-- the server did not answer: free maps still load from GitHub
local rawCode, rawBody = fetchUrl("https://raw.githubusercontent.com/essokjitrx/HA7HUB/main/games/" .. game.PlaceId .. ".lua")
if rawCode == 200 and rawBody ~= "" then return run(rawBody) end
tell("Could not reach HA7HUB, try again in a moment")
