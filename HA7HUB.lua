-- HA7HUB loader: one line for every map. A map can be free or need a 24 hour key.
local SERVER = "https://ha7hub.hub-server.workers.dev"
local KEY_FILE = "HA7HUB/key.txt"

local LANG_FILE = "HA7HUB/lang.txt"

local HttpService = game:GetService("HttpService")
local env = getgenv and getgenv() or {}
local lang = "en"
local function L(english, arabic) return lang == "ar" and arabic or english end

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

-- a key typed into the script first, then the one saved on this device
local function savedKeys()
	local list = {}
	if type(env.HA7KEY) == "string" and env.HA7KEY ~= "" then table.insert(list, (string.gsub(env.HA7KEY, "%s", ""))) end
	local ok, text = pcall(function()
		if isfile(KEY_FILE) then return readfile(KEY_FILE) end
	end)
	if ok and type(text) == "string" then
		text = string.gsub(text, "%s", "")
		if text ~= "" and text ~= list[1] then table.insert(list, text) end
	end
	return list
end

local function saveKey(key)
	pcall(function()
		if makefolder and not (isfolder and isfolder("HA7HUB")) then makefolder("HA7HUB") end
		if writefile then writefile(KEY_FILE, key) end
	end)
end

-- the number of this device, only sent with a premium key: it helps when the internet at home gets a new address
local function device()
	local ok, id = pcall(function() return gethwid() end)
	return ok and type(id) == "string" and id or ""
end

-- why a key was refused; nil = an answer that says nothing about the key
local function why(body)
	if body == "HWID_RESET" then return L("This script needs an HWID reset: the key is used at another place. Reset it in our Discord (every 48 hours)", "السكربت يحتاج ريست HWID: المفتاح شغال بمكان ثاني. سو ريست من الديسكورد (كل 48 ساعة)") end
	if body == "KEY_REMOVED" then return L("This key was switched off", "هذا المفتاح توقف") end
	if body == "KEY_EXPIRED" then return L("Your key ran out, get a new one", "مفتاحك خلص وقته، خذ واحد جديد") end
	if body == "KEY_REQUIRED" then return L("This map needs a key", "هذا الماب يحتاج مفتاح") end
end

local function ask(key)
	local url = SERVER .. "/load?place=" .. game.PlaceId .. "&id=" .. game:GetService("Players").LocalPlayer.UserId .. "&key=" .. HttpService:UrlEncode(key or "")
	if string.find(string.upper(key or ""), "^HA7P%-") then url = url .. "&hw=" .. HttpService:UrlEncode(device()) end
	return fetchUrl(url)
end

-- the flags are downloaded once and kept in the executor's folder
local function picture(name)
	local ok, id = pcall(function()
		local path = "HA7HUB/flag_" .. name .. ".png"
		if not isfile(path) then
			local bytes = game:HttpGet(SERVER .. "/flag/" .. name .. ".png")
			if string.sub(bytes, 2, 4) ~= "PNG" then return nil end
			if not isfolder("HA7HUB") then makefolder("HA7HUB") end
			writefile(path, bytes)
		end
		return getcustomasset(path)
	end)
	return ok and id or nil
end

-- Asks for the language every time the script is started. After a rejoin nobody may be at the computer, so the last
-- choice counts there, and an open window goes on with it after 25 seconds.
local function chooseLanguage()
	local last
	pcall(function() if isfile(LANG_FILE) then last = string.match(readfile(LANG_FILE), "%a+") end end)
	if last ~= "ar" and last ~= "en" then last = nil end
	local auto = env.HA7AUTO
	env.HA7AUTO = nil
	if auto and last then return last end

	-- not every executor has a working gethui, or lets a script draw in CoreGui
	local holder
	for _, find in { function() return gethui() end, function() return game:GetService("CoreGui") end, function() return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui", 5) end } do
		local ok, where = pcall(find)
		if ok and typeof(where) == "Instance" and pcall(function() Instance.new("Folder", where):Destroy() end) then holder = where break end
	end
	if not holder then return last or "en" end
	local old = holder:FindFirstChild("HA7Language")
	if old then old:Destroy() end
	-- the window does not wait for the flags: each one appears when it is there
	local flags = {}
	for _, name in { "jo", "us" } do
		task.spawn(function()
			for _ = 1, 4 do
				flags[name] = picture(name)
				if flags[name] then break end
				task.wait(1)
			end
		end)
	end
	local from = os.clock()
	while not (flags.jo and flags.us) and os.clock() - from < 1.5 do task.wait() end

	local function make(class, props, parent)
		local object = Instance.new(class)
		for key, v in props do object[key] = v end
		object.Parent = parent
		return object
	end
	local PURPLE, WHITE, DIM = Color3.fromRGB(164, 92, 255), Color3.fromRGB(240, 240, 255), Color3.fromRGB(143, 147, 184)
	local gui = make("ScreenGui", { Name = "HA7Language", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2200 })
	local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 278), BackgroundColor3 = Color3.fromRGB(16, 17, 30), BorderSizePixel = 0, Active = true }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, card)
	make("UIStroke", { Color = PURPLE, Thickness = 2 }, card)
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local fit = math.min(1, view.X / 480, view.Y / 300)
	local scale = make("UIScale", { Scale = fit * 0.85 }, card)
	local function text(y, height, size, color, font, words)
		return make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, height), Font = font, TextSize = size, TextColor3 = color, RichText = true, Text = words }, card)
	end
	text(14, 30, 26, WHITE, Enum.Font.GothamBlack, 'HA<font color="#a45cff">7</font>HUB')
	text(44, 24, 21, WHITE, Enum.Font.GothamMedium, "اختار لغتك")
	text(68, 18, 14, DIM, Enum.Font.GothamMedium, "Choose your language")
	local foot = text(252, 18, 12, DIM, Enum.Font.GothamMedium, "")

	local picked
	for i, one in { { "ar", "jo", "عربي" }, { "en", "us", "English" } } do
		local mine = one[1] == last
		local button = make("TextButton", { Position = UDim2.fromOffset(i == 1 and 20 or 225, 96), Size = UDim2.fromOffset(195, 148), BackgroundColor3 = Color3.fromRGB(26, 28, 48), BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, card)
		make("UICorner", { CornerRadius = UDim.new(0, 12) }, button)
		local edge = make("UIStroke", { Color = mine and PURPLE or Color3.fromRGB(48, 51, 82), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		local letters
		local function showFlag()
			local flag = make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 14), Size = UDim2.fromOffset(155, 82), Image = flags[one[2]], ScaleType = Enum.ScaleType.Fit }, button)
			make("UICorner", { CornerRadius = UDim.new(0, 6) }, flag)
			if letters then letters:Destroy() end
		end
		if flags[one[2]] then
			showFlag()
		else
			task.spawn(function()
				while not flags[one[2]] do
					task.wait(0.2)
					if os.clock() - from > 20 then return end
				end
				pcall(showFlag)
			end)
			letters = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 82), Font = Enum.Font.GothamBlack, TextSize = 44, TextColor3 = PURPLE, Text = one[2] == "jo" and "JO" or "USA" }, button)
		end
		make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 102), Size = UDim2.new(1, 0, 0, 38), Font = Enum.Font.GothamBold, TextSize = i == 1 and 27 or 22, TextColor3 = WHITE, Text = one[3] }, button)
		button.MouseEnter:Connect(function() edge.Color = PURPLE end)
		button.MouseLeave:Connect(function() edge.Color = mine and PURPLE or Color3.fromRGB(48, 51, 82) end)
		button.Activated:Connect(function() picked = one[1] end)
	end
	gui.Parent = holder
	game:GetService("TweenService"):Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()

	-- running the line twice closes this window: the newer one asks
	local till = os.clock() + 25
	while not picked and gui.Parent do
		if last then
			local left = math.ceil(till - os.clock())
			if left <= 0 then picked = last break end
			foot.Text = last == "ar" and "يكمل بالعربي بعد " .. left .. " ثانية" or "Goes on in English in " .. left .. "s"
		end
		task.wait(0.1)
	end
	gui:Destroy()
	if not picked then return nil end
	pcall(function()
		if not isfolder("HA7HUB") then makefolder("HA7HUB") end
		writefile(LANG_FILE, picked)
	end)
	return picked
end

local function run(code)
	local fn, err = loadstring(code, "=HA7HUB")
	if not fn then return tell(L("Could not load this map: ", "ما قدر يشغّل هذا الماب: ") .. tostring(err)) end
	return fn()
end

local function keyWindow(firstReason)
	local okLib, SN = pcall(function()
		return loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()
	end)
	if not okLib or not SN then return tell(L("A key is needed: open ", "تحتاج مفتاح، افتح: ") .. SERVER .. "/getkey") end

	local Window = SN:CreateWindow({ Title = "HA7HUB", Subtitle = L("Key", "المفتاح"), Theme = "Midnight", ConfigFolder = "HA7HUB_Key" })
	local tab = Window:CreateTab({ Name = L("Key", "المفتاح"), Icon = "key" })
	local sec = tab:CreateSection(L("Enter your key", "حط مفتاحك"))
	local status = sec:CreateLabel(firstReason or L("This map needs a key", "هذا الماب يحتاج مفتاح"))
	sec:CreateLabel(L("Free key or premium key: paste it here, then press Check Key", "المفتاح المجاني أو البريميوم: الصقه هنا واضغط تأكيد المفتاح"))
	local typed = ""
	sec:CreateInput({ Name = L("Key", "المفتاح"), Placeholder = "HA7-...  /  HA7P-...", Default = "", Callback = function(text)
		typed = string.gsub(text or "", "%s", "")
	end })
	sec:CreateButton({ Name = L("Get Free Key (copy link)", "خذ مفتاح مجاني (نسخ الرابط)"), Callback = function()
		if setclipboard then setclipboard(SERVER .. "/getkey") end
		status:SetText(L("Link copied: open it in your browser to get a key (valid 24 hours)", "انتسخ الرابط، افتحه بالمتصفح وخذ مفتاحك (يشتغل 24 ساعة)"))
	end })
	sec:CreateButton({ Name = L("Reset HWID in our Discord (copy link)", "ريست HWID من الديسكورد (نسخ الرابط)"), Callback = function()
		if setclipboard then setclipboard("https://discord.gg/TjTVrby2Gc") end
		status:SetText(L("Link copied: open it, go to premium-panel and press Reset HWID", "انتسخ الرابط: افتحه، ادخل لوحة البريميوم واضغط ريست HWID"))
	end })
	sec:CreateButton({ Name = L("Check Key", "تأكيد المفتاح"), Callback = function()
		if typed == "" then return status:SetText(L("Type your key first", "اكتب المفتاح أول")) end
		local code, body = ask(typed)
		if code == 200 then
			saveKey(typed)
			status:SetText(L("Key accepted", "المفتاح صحيح"))
			task.wait(0.5)
			Window:Destroy()
			run(body)
		elseif body == "HWID_RESET" or body == "KEY_REMOVED" then
			status:SetText(why(body))
		elseif body == "KEY_EXPIRED" then
			status:SetText(L("This key ran out. Get a new one with Get Free Key", "هذا المفتاح خلص وقته. خذ واحد جديد من زر خذ مفتاح مجاني"))
		elseif code == 0 then
			status:SetText(L("Could not reach the server, try again", "السيرفر ما رد، جرب مرة ثانية"))
		else
			status:SetText(L("That key is not valid", "المفتاح غلط"))
		end
	end })
end

-- the maps that have Arabic so far, the others start in English without a question
local ARABIC = { [127888232241302] = true, [86473586185495] = true, [142823291] = true, [80469437126309] = true, [636649648] = true, [335132309] = true, [79546208627805] = true, [126371807511901] = true, [126509999114328] = true }
local chosen = not ARABIC[game.PlaceId] and "en" or chooseLanguage()
if not chosen then return end
lang = chosen
env.HA7LANG = chosen

-- a saved key that still works starts the script right away, without a question
local keys = savedKeys()
if #keys == 0 then keys[1] = "" end
local code, body
for _, key in keys do
	for try = 1, 3 do
		code, body = ask(key)
		-- a server that did not answer says nothing about the key
		if code == 200 or body == "NOT_SUPPORTED" or why(body) then break end
		if try < 3 then task.wait(1.5) end
	end
	if code == 200 or body == "NOT_SUPPORTED" then break end
end

if code == 200 then
	return run(body)
elseif body == "NOT_SUPPORTED" then
	return tell(L("This map is not supported yet (", "هذا الماب مو مدعوم لسا (") .. game.PlaceId .. ")")
elseif why(body) then
	return keyWindow(why(body))
end

-- the server did not answer: free maps still load from GitHub
local rawCode, rawBody = fetchUrl("https://raw.githubusercontent.com/essokjitrx/HA7HUB/main/games/" .. game.PlaceId .. ".lua")
if rawCode == 200 and rawBody ~= "" then return run(rawBody) end
tell(L("Could not reach HA7HUB, try again in a moment", "HA7HUB ما رد، جرب بعد شوي"))
