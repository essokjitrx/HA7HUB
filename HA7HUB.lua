-- HA7HUB | one loader for every supported map
-- A map's script lives in games/<PlaceId>.lua in this repo
local BASE = "https://raw.githubusercontent.com/essokjitrx/HA7HUB/main/games/"

local function tell(text)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = "HA7HUB", Text = text, Duration = 6 })
	end)
	warn("[HA7HUB] " .. text)
end

local ok, code = pcall(function()
	return game:HttpGet(BASE .. game.PlaceId .. ".lua")
end)
if not ok or type(code) ~= "string" or code == "" or string.sub(code, 1, 3) == "404" then
	return tell("This map is not supported yet (" .. game.PlaceId .. ")")
end

local fn, err = loadstring(code, "=HA7HUB")
if not fn then
	return tell("Could not load this map: " .. tostring(err))
end
return fn()