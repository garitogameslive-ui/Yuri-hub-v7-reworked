local args = ...
args = type(args) == "table" and args or {}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"
local BUILD_ID = tostring(args.buildId or "v7-reworked-04")
local REPO_RAW = tostring(args.repoRaw or "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/")
local CONFIG_FILE_PATH = "YuriHubV7Reworked/config.json"

local VALID_DEVICES = { Tablet = true, Mobile = true, PC = true, VR = true }
local selectedDevice = VALID_DEVICES[args.device] and args.device or (args.isVR and "VR" or "PC")
local isVR = (selectedDevice == "VR")
local vrPlatform = "Meta Quest"

local GAME_MODULES = {
	{ code = "MM2", slug = "mm2", name = "Murder Mystery 2" },
	{ code = "FTAP", slug = "ftap", name = "Fling Things And People" },
	{ code = "BLD", slug = "bladeball", name = "Blade Ball" },
	{ code = "PGY", slug = "pgy", name = "Piggy" },
	{ code = "SPD", slug = "spd", name = "Spider" },
	{ code = "DRS", slug = "drs", name = "Doors" },
	{ code = "MES", slug = "mes", name = "Meme Sea" },
	{ code = "NDS", slug = "nds", name = "Natural Disaster Survival" },
}

local PLACE_TO_GAME = {
	[142823291] = "mm2",
	[13772394625] = "bladeball",
	[5663992448] = "pgy",
	[189707] = "nds",
}

local THEMES = {
	lilas = {
		bg = Color3.fromRGB(26, 16, 39),
		top = Color3.fromRGB(17, 10, 27),
		side = Color3.fromRGB(20, 12, 31),
		content = Color3.fromRGB(33, 21, 49),
		row = Color3.fromRGB(45, 28, 66),
		accent = Color3.fromRGB(168, 85, 247),
		accentStrong = Color3.fromRGB(124, 58, 237),
		textSoft = Color3.fromRGB(216, 180, 254),
	},
	cyber = {
		bg = Color3.fromRGB(18, 13, 36),
		top = Color3.fromRGB(11, 8, 24),
		side = Color3.fromRGB(15, 11, 30),
		content = Color3.fromRGB(25, 19, 48),
		row = Color3.fromRGB(37, 28, 68),
		accent = Color3.fromRGB(217, 70, 239),
		accentStrong = Color3.fromRGB(147, 51, 234),
		textSoft = Color3.fromRGB(245, 208, 254),
	},
	dark = {
		bg = Color3.fromRGB(16, 16, 22),
		top = Color3.fromRGB(10, 10, 14),
		side = Color3.fromRGB(13, 13, 18),
		content = Color3.fromRGB(22, 22, 30),
		row = Color3.fromRGB(32, 32, 43),
		accent = Color3.fromRGB(139, 92, 246),
		accentStrong = Color3.fromRGB(91, 33, 182),
		textSoft = Color3.fromRGB(196, 181, 253),
	},
}

local ESP_COLORS = {
	{ name = "Roxo Neon", col = Color3.fromRGB(168, 85, 247) },
	{ name = "Ciano", col = Color3.fromRGB(34, 211, 238) },
	{ name = "Rosa", col = Color3.fromRGB(244, 114, 182) },
	{ name = "Verde", col = Color3.fromRGB(74, 222, 128) },
}

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 15)
if not playerGui then return end

for _, name in ipairs({
	"YuriHubV6",
	"YuriHubV7",
	"YuriHubV7_Reworked",
	"YuriHubV7_LoadError",
	"LoadingScreenYuriHubV7",
	"YuriHubV7_QuestLauncher",
}) do
	local old = playerGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
end

local savedConfig = { theme = "lilas", keybind = "F8", soundEnabled = true, espColorIdx = 1, flySpeed = 65 }
pcall(function()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE_PATH) then
		local decoded = HttpService:JSONDecode(readfile(CONFIG_FILE_PATH))
		if type(decoded) == "table" then
			if THEMES[decoded.theme] then savedConfig.theme = decoded.theme end
			if type(decoded.keybind) == "string" and Enum.KeyCode[decoded.keybind] then savedConfig.keybind = decoded.keybind end
			if type(decoded.soundEnabled) == "boolean" then savedConfig.soundEnabled = decoded.soundEnabled end
			if type(decoded.espColorIdx) == "number" and ESP_COLORS[decoded.espColorIdx] then savedConfig.espColorIdx = decoded.espColorIdx end
			if type(decoded.flySpeed) == "number" then savedConfig.flySpeed = math.clamp(decoded.flySpeed, 20, 220) end
		end
	end
end)

local function saveConfig()
	pcall(function()
		if type(writefile) == "function" then
			if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder("YuriHubV7Reworked") then
				makefolder("YuriHubV7Reworked")
			end
			writefile(CONFIG_FILE_PATH, HttpService:JSONEncode(savedConfig))
		end
	end)
end

local hubToggleKey = Enum.KeyCode[savedConfig.keybind] or Enum.KeyCode.F8
local activeTheme = THEMES[savedConfig.theme] or THEMES.lilas
local soundEnabled = savedConfig.soundEnabled
local espColorIdx = savedConfig.espColorIdx or 1
local flySpeed = savedConfig.flySpeed or 65
local destroyed = false
local connections = {}

local function trackConn(c)
	if c then table.insert(connections, c) end
	return c
end

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://9118823101"
clickSound.Volume = 0.25
pcall(function() clickSound.Parent = SoundService end)

local function playClick()
	if destroyed or not soundEnabled then return end
	pcall(function() clickSound:Play() end)
end

local function fetchModule(relPath)
	local clean = tostring(relPath or ""):gsub("^/+", "")
	local src
	if type(args.fetchRaw) == "function" then
		src = args.fetchRaw(clean)
		if not src then
			local baseName = clean:match("([^/]+)$")
			if baseName then src = args.fetchRaw(baseName) end
		end
	else
		local candidates = { clean }
		local baseName = clean:match("([^/]+)$")
		if baseName and baseName ~= clean then table.insert(candidates, baseName) end
		for _, cand in ipairs(candidates) do
			local sep = cand:find("?", 1, true) and "&" or "?"
			local url = REPO_RAW .. cand .. sep .. "cb=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
			local ok, raw = pcall(function() return game:HttpGet(url) end)
			if ok and type(raw) == "string" and #raw >= 20 and not raw:find("<!DOCTYPE html>", 1, true) and not raw:find("<html", 1, true) then
				src = raw
				break
			end
		end
	end
	if not src then return nil end
	local fn = loadstring(src, "@" .. clean)
	if type(fn) ~= "function" then return nil end
	local okMod, mod = pcall(fn, args)
	return okMod and mod or nil
end

local function detectGame()
	local slug = PLACE_TO_GAME[game.PlaceId]
	if not slug then return nil end
	for _, g in ipairs(GAME_MODULES) do
		if g.slug == slug then return g end
	end
	return nil
end
local detectedGame = detectGame()

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "YuriHubV7_Reworked"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 70
screenGui.Parent = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Scale = (selectedDevice == "Mobile") and 0.88 or (selectedDevice == "Tablet" and 0.95 or 1.0)
uiScale.Parent = screenGui

local themeTargets = { bg = {}, top = {}, side = {}, content = {}, row = {}, accent = {}, accentStrong = {}, textSoft = {} }
local function registerTheme(bucket, inst, prop)
	table.insert(themeTargets[bucket], { inst = inst, prop = prop })
end

local function applyTheme(key)
	if destroyed then return end
	local t = THEMES[key] or THEMES.lilas
	activeTheme = t
	savedConfig.theme = key
	saveConfig()
	for bucket, list in pairs(themeTargets) do
		local col = t[bucket]
		for _, item in ipairs(list) do
			if item.inst and item.inst.Parent then
				pcall(function() item.inst[item.prop] = col end)
			end
		end
	end
end

-- Toasts
local notifyHolder = Instance.new("Frame")
notifyHolder.Size = UDim2.new(0, 310, 1, -24)
notifyHolder.Position = UDim2.new(1, -324, 0, 12)
notifyHolder.BackgroundTransparency = 1
notifyHolder.Parent = screenGui
local notifyLayout = Instance.new("UIListLayout")
notifyLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifyLayout.Padding = UDim.new(0, 8)
notifyLayout.Parent = notifyHolder

local function notify(msg)
	if destroyed then return end
	local toast = Instance.new("Frame")
	toast.Size = UDim2.new(1, 0, 0, 48)
	toast.BackgroundColor3 = activeTheme.top
	toast.BorderSizePixel = 0
	toast.Parent = notifyHolder
	Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 9)
	local st = Instance.new("UIStroke", toast); st.Color = activeTheme.accent; st.Thickness = 1

	local ico = Instance.new("ImageLabel")
	ico.Size = UDim2.new(0, 26, 0, 26); ico.Position = UDim2.new(0, 10, 0.5, -13)
	ico.BackgroundColor3 = activeTheme.row; ico.Image = ICON_ASSET_ID; ico.ScaleType = Enum.ScaleType.Crop; ico.Parent = toast
	Instance.new("UICorner", ico).CornerRadius = UDim.new(1, 0)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -48, 1, 0); lbl.Position = UDim2.new(0, 42, 0, 0)
	lbl.BackgroundTransparency = 1; lbl.Text = tostring(msg); lbl.TextColor3 = Color3.fromRGB(247, 238, 255)
	lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextWrapped = true; lbl.Parent = toast

	task.delay(2.8, function()
		if toast and toast.Parent then toast:Destroy() end
	end)
end

-- Janelas flutuantes
local floatingWindows = {}
local function createFloatingWindow(name, titleText, size, pos)
	local win = Instance.new("Frame")
	win.Name = name; win.Size = size; win.Position = pos
	win.BackgroundColor3 = activeTheme.bg; win.BorderSizePixel = 0
	win.Active = true; win.Draggable = true; win.Visible = false; win.Parent = screenGui
	Instance.new("UICorner", win).CornerRadius = UDim.new(0, 12); registerTheme("bg", win, "BackgroundColor3")
	local st = Instance.new("UIStroke", win); st.Color = activeTheme.accent; st.Thickness = 1.4; registerTheme("accent", st, "Color")

	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, 0, 0, 38); top.BackgroundColor3 = activeTheme.top; top.BorderSizePixel = 0; top.Parent = win
	Instance.new("UICorner", top).CornerRadius = UDim.new(0, 12); registerTheme("top", top, "BackgroundColor3")

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -86, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1; lbl.Text = titleText; lbl.TextColor3 = Color3.fromRGB(247, 238, 255)
	lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 13; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = top

	local minB = Instance.new("TextButton")
	minB.Size = UDim2.new(0, 26, 0, 26); minB.Position = UDim2.new(1, -62, 0.5, -13)
	minB.BackgroundColor3 = activeTheme.accentStrong; minB.Text = "-"; minB.TextColor3 = Color3.fromRGB(255, 255, 255); minB.Font = Enum.Font.GothamBold; minB.Parent = top
	Instance.new("UICorner", minB).CornerRadius = UDim.new(0, 6); registerTheme("accentStrong", minB, "BackgroundColor3")

	local closeB = Instance.new("TextButton")
	closeB.Size = UDim2.new(0, 26, 0, 26); closeB.Position = UDim2.new(1, -32, 0.5, -13)
	closeB.BackgroundColor3 = Color3.fromRGB(139, 44, 118); closeB.Text = "X"; closeB.TextColor3 = Color3.fromRGB(255, 255, 255); closeB.Font = Enum.Font.GothamBold; closeB.Parent = top
	Instance.new("UICorner", closeB).CornerRadius = UDim.new(0, 6)

	local body = Instance.new("ScrollingFrame")
	body.Size = UDim2.new(1, -16, 1, -48); body.Position = UDim2.new(0, 8, 0, 44)
	body.BackgroundTransparency = 1; body.BorderSizePixel = 0; body.ScrollBarThickness = 4
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y; body.CanvasSize = UDim2.new(0, 0, 0, 0); body.Parent = win
	Instance.new("UIListLayout", body).Padding = UDim.new(0, 6)

	local collapsed = false
	minB.MouseButton1Click:Connect(function()
		playClick(); collapsed = not collapsed; body.Visible = not collapsed
		win.Size = collapsed and UDim2.new(size.X.Scale, size.X.Offset, 0, 38) or size
	end)
	closeB.MouseButton1Click:Connect(function() playClick(); win.Visible = false end)

	table.insert(floatingWindows, win)
	return win, body
end

-- Janela principal (começa fechada no VR até clicar em "Abrir Hub")
local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"; mainFrame.Size = UDim2.new(0, 650, 0, 440); mainFrame.Position = UDim2.new(0.5, -325, 0.5, -220)
mainFrame.BackgroundColor3 = activeTheme.bg; mainFrame.BorderSizePixel = 0; mainFrame.Active = true; mainFrame.Draggable = true
mainFrame.Visible = not isVR; mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12); registerTheme("bg", mainFrame, "BackgroundColor3")
local mainStroke = Instance.new("UIStroke", mainFrame); mainStroke.Color = activeTheme.accent; mainStroke.Thickness = 1.4; registerTheme("accent", mainStroke, "Color")

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 48); topBar.BackgroundColor3 = activeTheme.top; topBar.BorderSizePixel = 0; topBar.Parent = mainFrame
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12); registerTheme("top", topBar, "BackgroundColor3")

local topIcon = Instance.new("ImageLabel")
topIcon.Size = UDim2.new(0, 30, 0, 30); topIcon.Position = UDim2.new(0, 12, 0.5, -15)
topIcon.BackgroundColor3 = activeTheme.row; topIcon.Image = ICON_ASSET_ID; topIcon.ScaleType = Enum.ScaleType.Crop; topIcon.Parent = topBar
Instance.new("UICorner", topIcon).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 420, 1, 0); title.Position = UDim2.new(0, 50, 0, 0)
title.BackgroundTransparency = 1; title.Text = "Yuri Hub v7 Reworked  •  " .. selectedDevice; title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold; title.TextSize = 14; title.TextXAlignment = Enum.TextXAlignment.Left; title.Parent = topBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30); minBtn.Position = UDim2.new(1, -74, 0.5, -15)
minBtn.BackgroundColor3 = activeTheme.accentStrong; minBtn.Text = "-"; minBtn.TextColor3 = Color3.fromRGB(255, 255, 255); minBtn.Font = Enum.Font.GothamBold; minBtn.TextSize = 16; minBtn.Parent = topBar
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7); registerTheme("accentStrong", minBtn, "BackgroundColor3")

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30); closeBtn.Position = UDim2.new(1, -40, 0.5, -15)
closeBtn.BackgroundColor3 = Color3.fromRGB(139, 44, 118); closeBtn.Text = "X"; closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255); closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 13; closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local miniIconBtn = Instance.new("ImageButton")
miniIconBtn.Name = "YuriMiniCircle"; miniIconBtn.Size = UDim2.new(0, 58, 0, 58); miniIconBtn.Position = UDim2.new(0, 18, 1, -78)
miniIconBtn.BackgroundColor3 = activeTheme.bg; miniIconBtn.Image = ICON_ASSET_ID; miniIconBtn.ScaleType = Enum.ScaleType.Crop
miniIconBtn.Active = true; miniIconBtn.Draggable = true; miniIconBtn.Visible = false; miniIconBtn.Parent = screenGui
Instance.new("UICorner", miniIconBtn).CornerRadius = UDim.new(1, 0); registerTheme("bg", miniIconBtn, "BackgroundColor3")
local miniStroke = Instance.new("UIStroke", miniIconBtn); miniStroke.Color = activeTheme.accent; miniStroke.Thickness = 2.5; registerTheme("accent", miniStroke, "Color")

local function sendChatMsg(txt)
	if type(txt) ~= "string" or txt == "" then return end
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local ch = TextChatService:FindFirstChild("TextChannels")
			local gen = ch and ch:FindFirstChild("RBXGeneral")
			if gen and gen.SendAsync then gen:SendAsync(txt); return end
		end
		player:Chat(txt)
	end)
end

local function triggerEmote(name)
	sendChatMsg("/e " .. name)
end

-- Submódulos
local espMod = fetchModule("src/core/esp.lua")
local movMod = fetchModule("src/core/movement.lua")
local botMod = fetchModule("src/tools/yuri_bot.lua")

local function detectRigType()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.RigType == Enum.HumanoidRigType.R15 then
		return "R15"
	end
	return "R6"
end

local activeRigMode = detectRigType()

local function loadRigController(rigMode)
	local path = (rigMode == "R15") and "src/anim/r15/controllers.lua" or "src/anim/r6/controllers.lua"
	local mod = fetchModule(path)
	if mod and type(mod.create) == "function" then
		local ok, inst = pcall(mod.create)
		if ok and type(inst) == "table" then
			return inst
		end
	end
	return {
		rigType = rigMode,
		setTweenSlop = function() notify("Modulo " .. path .. " pendente") end,
		setHeadbop = function() notify("Modulo " .. path .. " pendente") end,
		setBeatSway = function() notify("Modulo " .. path .. " pendente") end,
		setCartoonFloor = function() notify("Modulo " .. path .. " pendente") end,
		setCartoonAnim = function() notify("Modulo " .. path .. " pendente") end,
		wave = function() triggerEmote("wave") end,
		destroy = function() end,
	}
end

local animCtrl = loadRigController(activeRigMode)

local hasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")
local HubESP = espMod or {
	playersEnabled = false, namesEnabled = false, metersEnabled = false, tracersEnabled = false,
	maxDistance = 850, highlights = {}, tags = {}, tracers = {}, conn = nil,
	clear = function(self)
		if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
		for _, h in pairs(self.highlights) do pcall(function() h:Destroy() end) end; table.clear(self.highlights)
		for _, e in pairs(self.tags) do pcall(function() e.gui:Destroy() end) end; table.clear(self.tags)
		for _, l in pairs(self.tracers) do pcall(function() l.Visible = false; l:Remove() end) end; table.clear(self.tracers)
	end,
	refresh = function(self)
		local needAny = self.playersEnabled or self.namesEnabled or self.metersEnabled or self.tracersEnabled
		if not needAny then self:clear(); return end
		local col = (ESP_COLORS[espColorIdx] and ESP_COLORS[espColorIdx].col) or activeTheme.accent
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				if self.playersEnabled and not self.highlights[plr] then
					local hl = Instance.new("Highlight"); hl.Adornee = plr.Character; hl.FillColor = col; hl.FillTransparency = 0.65; hl.Parent = plr.Character
					self.highlights[plr] = hl
				end
				local head = plr.Character:FindFirstChild("Head")
				if (self.namesEnabled or self.metersEnabled) and head and not self.tags[plr] then
					local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 175, 0, 32); bb.StudsOffset = Vector3.new(0, 2.8, 0); bb.AlwaysOnTop = true; bb.Adornee = head; bb.Parent = head
					local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.TextColor3 = col; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11; lbl.Parent = bb
					self.tags[plr] = { gui = bb, label = lbl }
				end
			end
		end
	end,
}

if not botMod then
	botMod = {
		enabled = false, followEnabled = false, autoJumpEnabled = false, autoReplyEnabled = true, targetName = "",
		setEnabled = function(self, on) self.enabled = on end,
		destroy = function(self) self.enabled = false end,
	}
end

local flyEnabled, flyConn, flyBV, flyBG = false, nil, nil, nil
local function setFly(on)
	if movMod and movMod.setFly then movMod.setFly(on, flySpeed); return end
	flyEnabled = on
	if flyConn then flyConn:Disconnect(); flyConn = nil end
	if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
	if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
	local char = player.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not on then if hum then hum.PlatformStand = false end; return end
	if not root or not hum then return end
	hum.PlatformStand = true
	flyBV = Instance.new("BodyVelocity"); flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5); flyBV.Velocity = Vector3.zero; flyBV.Parent = root
	flyBG = Instance.new("BodyGyro"); flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5); flyBG.P = 3000; flyBG.CFrame = root.CFrame; flyBG.Parent = root
	flyConn = RunService.RenderStepped:Connect(function()
		if not flyEnabled or not root.Parent then setFly(false); return end
		local cam = workspace.CurrentCamera; local dir = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
		flyBV.Velocity = (dir.Magnitude > 0 and dir.Unit * flySpeed or Vector3.zero); flyBG.CFrame = cam.CFrame
	end)
end

local function flingPlayer(query)
	if movMod and movMod.fling then movMod.fling(query, notify); return end
	local q = string.lower(tostring(query or "")); local target = nil
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and (q == "" or string.find(string.lower(plr.Name), q, 1, true) or string.find(string.lower(plr.DisplayName), q, 1, true)) then
			target = plr; break
		end
	end
	if not target or not target.Character then notify("Alvo nao encontrado."); return end
	local tRoot = target.Character:FindFirstChild("HumanoidRootPart"); local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not tRoot or not myRoot then return end
	local oldCF = myRoot.CFrame
	local bav = Instance.new("BodyAngularVelocity"); bav.AngularVelocity = Vector3.new(0, 9999, 0); bav.MaxTorque = Vector3.new(1e9, 1e9, 1e9); bav.Parent = myRoot
	for _ = 1, 14 do
		if not tRoot.Parent or not myRoot.Parent then break end
		myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, -1.2)
		myRoot.AssemblyLinearVelocity = (tRoot.Position - myRoot.Position).Unit * 140 + Vector3.new(0, 95, 0)
		task.wait(0.03)
	end
	pcall(function() bav:Destroy() end)
	myRoot.AssemblyLinearVelocity = Vector3.zero; myRoot.CFrame = oldCF + Vector3.new(0, 3, 0)
	notify("Fling aplicado em " .. target.DisplayName)
end

local noclipConn, infJumpConn, antiAfkConn = nil, nil, nil
local savedCheckpoints = {}
local function setNoclip(on)
	if noclipConn then noclipConn:Disconnect(); noclipConn = nil end; if not on then return end
	noclipConn = RunService.Stepped:Connect(function()
		local c = player.Character; if not c then return end
		for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
	end)
end
local function setInfJump(on)
	if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end; if not on then return end
	infJumpConn = UserInputService.JumpRequest:Connect(function()
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)
end
local function setAntiAfk(on)
	if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end; if not on then return end
	antiAfkConn = player.Idled:Connect(function()
		pcall(function() local vu = game:GetService("VirtualUser"); vu:CaptureController(); vu:ClickButton2(Vector2.new()) end)
	end)
end

local questLauncherGui = nil
local function selfDestroyHub()
	if destroyed then return end
	destroyed = true; setFly(false)
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	if noclipConn then noclipConn:Disconnect() end; if infJumpConn then infJumpConn:Disconnect() end; if antiAfkConn then antiAfkConn:Disconnect() end
	if animCtrl and animCtrl.destroy then pcall(animCtrl.destroy) end
	if botMod and botMod.destroy then pcall(function() botMod:destroy() end) end
	HubESP.playersEnabled = false; HubESP.namesEnabled = false; HubESP.metersEnabled = false; HubESP.tracersEnabled = false; HubESP:clear()
	for _, w in ipairs(floatingWindows) do pcall(function() w:Destroy() end) end
	if questLauncherGui then pcall(function() questLauncherGui:Destroy() end) end
	pcall(function() clickSound:Destroy() end); pcall(function() screenGui:Destroy() end)
end

minBtn.MouseButton1Click:Connect(function() playClick(); mainFrame.Visible = false; miniIconBtn.Visible = true end)
miniIconBtn.MouseButton1Click:Connect(function() playClick(); mainFrame.Visible = true; miniIconBtn.Visible = false end)
closeBtn.MouseButton1Click:Connect(function() playClick(); selfDestroyHub() end)

local listeningKeybind = false; local keybindBtnRef = nil
trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if destroyed then return end
	if listeningKeybind and input.UserInputType == Enum.UserInputType.Keyboard then
		hubToggleKey = input.KeyCode; savedConfig.keybind = input.KeyCode.Name; saveConfig(); listeningKeybind = false
		if keybindBtnRef then keybindBtnRef.Text = input.KeyCode.Name end
		notify("Nova tecla: " .. input.KeyCode.Name); return
	end
	if not gp and input.KeyCode == hubToggleKey then mainFrame.Visible = not mainFrame.Visible; miniIconBtn.Visible = not mainFrame.Visible end
end))

-- Layout com sidebar rolável
local sidebar = Instance.new("Frame"); sidebar.Size = UDim2.new(0, 162, 1, -62); sidebar.Position = UDim2.new(0, 10, 0, 54)
sidebar.BackgroundColor3 = activeTheme.side; sidebar.BorderSizePixel = 0; sidebar.Parent = mainFrame
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 9); registerTheme("side", sidebar, "BackgroundColor3")

local searchBox = Instance.new("TextBox"); searchBox.Size = UDim2.new(1, -14, 0, 30); searchBox.Position = UDim2.new(0, 7, 0, 8)
searchBox.BackgroundColor3 = activeTheme.row; searchBox.PlaceholderText = "Buscar..."; searchBox.Text = ""; searchBox.TextColor3 = Color3.fromRGB(245, 235, 255)
searchBox.Font = Enum.Font.Gotham; searchBox.TextSize = 12; searchBox.ClearTextOnFocus = false; searchBox.Parent = sidebar
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6); registerTheme("row", searchBox, "BackgroundColor3")

local tabList = Instance.new("ScrollingFrame"); tabList.Size = UDim2.new(1, -14, 1, -48); tabList.Position = UDim2.new(0, 7, 0, 44)
tabList.BackgroundTransparency = 1; tabList.BorderSizePixel = 0; tabList.ScrollBarThickness = 3
tabList.AutomaticCanvasSize = Enum.AutomaticSize.Y; tabList.CanvasSize = UDim2.new(0, 0, 0, 0); tabList.Parent = sidebar
Instance.new("UIListLayout", tabList).Padding = UDim.new(0, 5)

local content = Instance.new("Frame"); content.Size = UDim2.new(1, -188, 1, -62); content.Position = UDim2.new(0, 180, 0, 54)
content.BackgroundColor3 = activeTheme.content; content.BorderSizePixel = 0; content.Parent = mainFrame
Instance.new("UICorner", content).CornerRadius = UDim.new(0, 9); registerTheme("content", content, "BackgroundColor3")

local pages, tabBtns, searchableRows = {}, {}, {}

local function createPage(name)
	local scroll = Instance.new("ScrollingFrame"); scroll.Name = name; scroll.Size = UDim2.new(1, -16, 1, -16); scroll.Position = UDim2.new(0, 8, 0, 8)
	scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0; scroll.ScrollBarThickness = 4; scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.CanvasSize = UDim2.new(0, 0, 0, 0); scroll.Visible = false; scroll.Parent = content
	Instance.new("UIListLayout", scroll).Padding = UDim.new(0, 7)
	pages[name] = scroll; return scroll
end
local function addSection(parent, text)
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -6, 0, 22); lbl.BackgroundTransparency = 1; lbl.Text = string.upper(text)
	lbl.TextColor3 = activeTheme.textSoft; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = parent
	registerTheme("textSoft", lbl, "TextColor3")
end
local function addToggle(parent, labelText, initial, cb)
	local cur = initial or false
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, -6, 0, 40); row.BackgroundColor3 = activeTheme.row; row.BorderSizePixel = 0; row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7); registerTheme("row", row, "BackgroundColor3")
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -92, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0); lbl.BackgroundTransparency = 1
	lbl.Text = labelText; lbl.TextColor3 = Color3.fromRGB(242, 233, 255); lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
	local btn = Instance.new("TextButton"); btn.Size = UDim2.new(0, 62, 0, 26); btn.Position = UDim2.new(1, -72, 0.5, -13); btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.Parent = row
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	local function refresh() btn.Text = cur and "ON" or "OFF"; btn.BackgroundColor3 = cur and activeTheme.accent or Color3.fromRGB(68, 46, 96) end
	refresh()
	btn.MouseButton1Click:Connect(function() playClick(); cur = not cur; refresh(); notify(labelText .. (cur and " ON" or " OFF")); if cb then pcall(cb, cur) end end)
	table.insert(searchableRows, { frame = row, name = string.lower(labelText) })
end
local function addButton(parent, labelText, btnText, cb)
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, -6, 0, 40); row.BackgroundColor3 = activeTheme.row; row.BorderSizePixel = 0; row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7); registerTheme("row", row, "BackgroundColor3")
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -124, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0); lbl.BackgroundTransparency = 1
	lbl.Text = labelText; lbl.TextColor3 = Color3.fromRGB(242, 233, 255); lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
	local btn = Instance.new("TextButton"); btn.Size = UDim2.new(0, 96, 0, 26); btn.Position = UDim2.new(1, -106, 0.5, -13); btn.BackgroundColor3 = activeTheme.accentStrong; btn.Text = btnText; btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.Parent = row
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6); registerTheme("accentStrong", btn, "BackgroundColor3")
	btn.MouseButton1Click:Connect(function() playClick(); if cb then pcall(cb) end end)
	table.insert(searchableRows, { frame = row, name = string.lower(labelText) })
	return btn
end

local gameWindows = {}
local function openGameWindow(g)
	if not gameWindows[g.slug] then
		local win, body = createFloatingWindow("YuriHub_Game_" .. g.slug, g.code .. " • " .. g.name, UDim2.new(0, 320, 0, 220), UDim2.new(0.5, 205, 0.5, -110))
		local mod = fetchModule("src/games/" .. g.slug .. ".lua")
		if type(mod) == "function" then
			pcall(function() mod({ addSection = function(t) addSection(body, t) end, addToggle = function(t, d, cb) addToggle(body, t, d, cb) end, addButton = function(t, b, cb) addButton(body, t, b, cb) end, notify = notify }) end)
		else
			addButton(body, "Modulo src/games/" .. g.slug .. ".lua", "OK", function() notify("Pronto para subir no repo") end)
		end
		gameWindows[g.slug] = win
	end
	gameWindows[g.slug].Visible = true
end

local pMain = createPage("Main")
addSection(pMain, "Status & Atalhos")
local statsLbl = Instance.new("TextLabel"); statsLbl.Size = UDim2.new(1, -6, 0, 36); statsLbl.BackgroundColor3 = activeTheme.row; statsLbl.TextColor3 = Color3.fromRGB(245, 235, 255)
statsLbl.Font = Enum.Font.GothamBold; statsLbl.TextSize = 12; statsLbl.Text = "FPS: -- | Ping: -- ms | " .. selectedDevice; statsLbl.Parent = pMain
Instance.new("UICorner", statsLbl).CornerRadius = UDim.new(0, 7); registerTheme("row", statsLbl, "BackgroundColor3")
addButton(pMain, "Jogo detectado", detectedGame and detectedGame.name or "Universal", function()
	if detectedGame then openGameWindow(detectedGame) else notify("Nenhum PlaceId mapeado; hub universal ativa.") end
end)
addButton(pMain, "Rejoin Servidor", "Rejoin", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end) end)

local pBot = createPage("Bot")
addSection(pBot, "Yuri Companion Bot")
local botRow = Instance.new("Frame"); botRow.Size = UDim2.new(1, -6, 0, 40); botRow.BackgroundColor3 = activeTheme.row; botRow.BorderSizePixel = 0; botRow.Parent = pBot
Instance.new("UICorner", botRow).CornerRadius = UDim.new(0, 7); registerTheme("row", botRow, "BackgroundColor3")
local botTargetBox = Instance.new("TextBox"); botTargetBox.Size = UDim2.new(1, -116, 1, -8); botTargetBox.Position = UDim2.new(0, 8, 0, 4)
botTargetBox.BackgroundColor3 = activeTheme.content; botTargetBox.PlaceholderText = "Alvo para seguir"; botTargetBox.Text = ""
botTargetBox.TextColor3 = Color3.fromRGB(245, 235, 255); botTargetBox.Font = Enum.Font.Gotham; botTargetBox.TextSize = 11; botTargetBox.Parent = botRow
Instance.new("UICorner", botTargetBox).CornerRadius = UDim.new(0, 6)
local botSetBtn = Instance.new("TextButton"); botSetBtn.Size = UDim2.new(0, 96, 0, 26); botSetBtn.Position = UDim2.new(1, -104, 0.5, -13)
botSetBtn.BackgroundColor3 = activeTheme.accentStrong; botSetBtn.Text = "Definir"; botSetBtn.TextColor3 = Color3.fromRGB(255, 255, 255); botSetBtn.Font = Enum.Font.GothamBold; botSetBtn.TextSize = 11; botSetBtn.Parent = botRow
Instance.new("UICorner", botSetBtn).CornerRadius = UDim.new(0, 6); registerTheme("accentStrong", botSetBtn, "BackgroundColor3")
botSetBtn.MouseButton1Click:Connect(function() playClick(); botMod.targetName = botTargetBox.Text; notify("Alvo: " .. botTargetBox.Text) end)
addToggle(pBot, "Ativar Bot", false, function(on) botMod:setEnabled(on) end)
addToggle(pBot, "Seguir Alvo", false, function(on) botMod.followEnabled = on end)
addToggle(pBot, "Auto Jump", false, function(on) botMod.autoJumpEnabled = on end)
addToggle(pBot, "Auto Responder Chat", true, function(on) botMod.autoReplyEnabled = on end)
addButton(pBot, "Falar no Chat Agora", "Enviar", function() sendChatMsg("Opa, Yuri Bot Reworked ativo!") end)
addButton(pBot, "Acenar (/e wave)", "Wave", function() triggerEmote("wave") end)

local pGames = createPage("Games")
addSection(pGames, "Jogos Suportados")
for _, g in ipairs(GAME_MODULES) do addButton(pGames, g.code .. " • " .. g.name, "Janela", function() openGameWindow(g) end) end

local pVisuals = createPage("Visuals")
addSection(pVisuals, "ESP & Tracers")
addToggle(pVisuals, "ESP Players", false, function(on) HubESP.playersEnabled = on; HubESP:refresh() end)
addToggle(pVisuals, "ESP Names", false, function(on) HubESP.namesEnabled = on; HubESP:refresh() end)
addToggle(pVisuals, "Meters ESP", false, function(on) HubESP.metersEnabled = on; HubESP:refresh() end)
addToggle(pVisuals, "Trace ESP", false, function(on)
	if on and not hasDrawing then notify("Sem Drawing API; usando Highlight/Tag."); return end
	HubESP.tracersEnabled = on; HubESP:refresh()
end)
local espColBtn = addButton(pVisuals, "Cor do ESP", ESP_COLORS[espColorIdx].name, function()
	espColorIdx = (espColorIdx % #ESP_COLORS) + 1; savedConfig.espColorIdx = espColorIdx; saveConfig()
	espColBtn.Text = ESP_COLORS[espColorIdx].name; HubESP:refresh()
end)
addSection(pVisuals, "Temas")
addButton(pVisuals, "Tema: Lilas Neon", "Aplicar", function() applyTheme("lilas") end)
addButton(pVisuals, "Tema: Cyber Roxo", "Aplicar", function() applyTheme("cyber") end)
addButton(pVisuals, "Tema: Dark Contraste", "Aplicar", function() applyTheme("dark") end)

local pAnim = createPage("Animations")
addSection(pAnim, "Rig & Controllers (R6 / R15)")
local rigBtn = addButton(pAnim, "Pasta de Animacao Ativa", activeRigMode, function()
	activeRigMode = (activeRigMode == "R6") and "R15" or "R6"
	if animCtrl and animCtrl.destroy then pcall(animCtrl.destroy) end
	animCtrl = loadRigController(activeRigMode)
	rigBtn.Text = activeRigMode
	notify("Controller trocado para " .. activeRigMode)
end)
addToggle(pAnim, "TweenSlop", false, function(on) animCtrl.setTweenSlop(on) end)
addToggle(pAnim, "Headbop", false, function(on) animCtrl.setHeadbop(on) end)
addToggle(pAnim, "Beat Sway", false, function(on) animCtrl.setBeatSway(on) end)
addToggle(pAnim, "Cartoon Fall: Andar no ar (2048)", false, function(on) animCtrl.setCartoonFloor(on) end)
addToggle(pAnim, "Cartoon Fall: Animacao", false, function(on) animCtrl.setCartoonAnim(on) end)
addButton(pAnim, "Cartoon Fall: /e wave", "Tchau", function() animCtrl.wave() end)

local pMov = createPage("Movimento")
addSection(pMov, "Fly & Fling")
addToggle(pMov, "Fly", false, setFly)
local flySpdBtn = addButton(pMov, "Velocidade do Fly", tostring(flySpeed), function()
	flySpeed = (flySpeed >= 180) and 45 or (flySpeed + 30); savedConfig.flySpeed = flySpeed; saveConfig()
	flySpdBtn.Text = tostring(flySpeed); notify("Fly speed: " .. tostring(flySpeed))
end)
local flingRow = Instance.new("Frame"); flingRow.Size = UDim2.new(1, -6, 0, 40); flingRow.BackgroundColor3 = activeTheme.row; flingRow.BorderSizePixel = 0; flingRow.Parent = pMov
Instance.new("UICorner", flingRow).CornerRadius = UDim.new(0, 7); registerTheme("row", flingRow, "BackgroundColor3")
local flingBox = Instance.new("TextBox"); flingBox.Size = UDim2.new(1, -116, 1, -8); flingBox.Position = UDim2.new(0, 8, 0, 4)
flingBox.BackgroundColor3 = activeTheme.content; flingBox.PlaceholderText = "Nome do player (vazio = mais perto)"; flingBox.Text = ""
flingBox.TextColor3 = Color3.fromRGB(245, 235, 255); flingBox.Font = Enum.Font.Gotham; flingBox.TextSize = 11; flingBox.Parent = flingRow
Instance.new("UICorner", flingBox).CornerRadius = UDim.new(0, 6)
local flingBtn = Instance.new("TextButton"); flingBtn.Size = UDim2.new(0, 96, 0, 26); flingBtn.Position = UDim2.new(1, -104, 0.5, -13)
flingBtn.BackgroundColor3 = activeTheme.accentStrong; flingBtn.Text = "Fling"; flingBtn.TextColor3 = Color3.fromRGB(255, 255, 255); flingBtn.Font = Enum.Font.GothamBold; flingBtn.TextSize = 11; flingBtn.Parent = flingRow
Instance.new("UICorner", flingBtn).CornerRadius = UDim.new(0, 6); registerTheme("accentStrong", flingBtn, "BackgroundColor3")
flingBtn.MouseButton1Click:Connect(function() playClick(); flingPlayer(flingBox.Text) end)
addSection(pMov, "Fisica & Checkpoints")
addToggle(pMov, "Noclip", false, setNoclip)
addToggle(pMov, "Infinite Jump", false, setInfJump)
addButton(pMov, "Salvar Checkpoint A", "Salvar A", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then savedCheckpoints.A = r.CFrame; notify("Checkpoint A salvo!") end end)
addButton(pMov, "TP Checkpoint A", "Ir A", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r and savedCheckpoints.A then r.CFrame = savedCheckpoints.A end end)

local pConfig = createPage("Config")
addSection(pConfig, "Sistema")
keybindBtnRef = addButton(pConfig, "Tecla da Hub (PC)", hubToggleKey.Name, function() listeningKeybind = true; keybindBtnRef.Text = "..." end)
addToggle(pConfig, "Som de clique", soundEnabled, function(on) soundEnabled = on; savedConfig.soundEnabled = on; saveConfig() end)
addToggle(pConfig, "Anti-AFK", false, setAntiAfk)
addButton(pConfig, "Self-Destroy", "Remover", selfDestroyHub)

local pAbout = createPage("About")
addSection(pAbout, "Sobre o Yuri Hub v7 Reworked")
local aboutBox = Instance.new("TextLabel"); aboutBox.Size = UDim2.new(1, -6, 0, 148); aboutBox.BackgroundColor3 = activeTheme.row; aboutBox.TextColor3 = Color3.fromRGB(245, 235, 255)
aboutBox.Font = Enum.Font.GothamSemibold; aboutBox.TextSize = 12; aboutBox.TextWrapped = true
aboutBox.Text = "Yuri Hub v7 Reworked • " .. BUILD_ID .. "\nmade by giselecorreglian\nModo: " .. selectedDevice .. (isVR and (" (" .. vrPlatform .. ")") or "") .. "\nAbas: Main, Bot, Games, Visuals, Animations, Movimento, Config, About"
aboutBox.Parent = pAbout; Instance.new("UICorner", aboutBox).CornerRadius = UDim.new(0, 8); registerTheme("row", aboutBox, "BackgroundColor3")

local tabNames = { "Main", "Bot", "Games", "Visuals", "Animations", "Movimento", "Config", "About" }
local activePage = "Main"
local function selectTab(name)
	activePage = name
	for k, p in pairs(pages) do p.Visible = (k == name) end
	for k, b in pairs(tabBtns) do
		local act = (k == name)
		b.BackgroundColor3 = act and activeTheme.accentStrong or activeTheme.row
		b.TextColor3 = act and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(192, 170, 220)
	end
end
for _, name in ipairs(tabNames) do
	local b = Instance.new("TextButton"); b.Size = UDim2.new(1, 0, 0, 32); b.Text = name; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.BorderSizePixel = 0; b.Parent = tabList
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6); tabBtns[name] = b
	b.MouseButton1Click:Connect(function() playClick(); selectTab(name) end)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(searchBox.Text)
	if q == "" then selectTab(activePage); for _, item in ipairs(searchableRows) do item.frame.Visible = true end; return end
	for _, p in pairs(pages) do p.Visible = true end
	for _, item in ipairs(searchableRows) do item.frame.Visible = string.find(item.name, q, 1, true) ~= nil end
end)

task.spawn(function()
	local frames, last = 0, os.clock()
	trackConn(RunService.RenderStepped:Connect(function()
		if destroyed then return end; frames += 1; local now = os.clock()
		if now - last >= 1 then
			local pingMs = 0; pcall(function() pingMs = math.floor(player:GetNetworkPing() * 1000) end)
			statsLbl.Text = string.format("FPS: %d | Ping: %d ms | %s%s", frames, pingMs, selectedDevice, detectedGame and (" • " .. detectedGame.code) or "")
			frames = 0; last = now
		end
	end))
end)

applyTheme(savedConfig.theme)
selectTab("Main")

-- Launcher exclusivo Meta Quest VR (abre a hub só no clique)
if isVR then
	local qGui = Instance.new("ScreenGui")
	qGui.Name = "YuriHubV7_QuestLauncher"
	qGui.ResetOnSpawn = false
	qGui.IgnoreGuiInset = true
	qGui.DisplayOrder = 120
	qGui.Parent = playerGui
	questLauncherGui = qGui

	local card = Instance.new("Frame")
	card.Size = UDim2.new(0, 390, 0, 175)
	card.Position = UDim2.new(0.5, -195, 0.5, -87)
	card.BackgroundColor3 = activeTheme.top
	card.BorderSizePixel = 0
	card.Parent = qGui
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
	local st = Instance.new("UIStroke", card); st.Color = activeTheme.accent; st.Thickness = 1.6

	local qTitle = Instance.new("TextLabel")
	qTitle.Size = UDim2.new(1, -24, 0, 28); qTitle.Position = UDim2.new(0, 12, 0, 14)
	qTitle.BackgroundTransparency = 1; qTitle.Text = "Meta Quest VR Launcher"
	qTitle.TextColor3 = Color3.fromRGB(247, 238, 255); qTitle.Font = Enum.Font.GothamBold; qTitle.TextSize = 17
	qTitle.TextXAlignment = Enum.TextXAlignment.Left; qTitle.Parent = card

	local qSub = Instance.new("TextLabel")
	qSub.Size = UDim2.new(1, -24, 0, 44); qSub.Position = UDim2.new(0, 12, 0, 46)
	qSub.BackgroundTransparency = 1; qSub.TextWrapped = true
	qSub.Text = "Launcher exclusivo para Meta Quest. A hub fica recolhida até você confirmar."
	qSub.TextColor3 = activeTheme.textSoft; qSub.Font = Enum.Font.Gotham; qSub.TextSize = 12
	qSub.TextXAlignment = Enum.TextXAlignment.Left; qTitle.Parent = card

	local openHubBtn = Instance.new("TextButton")
	openHubBtn.Size = UDim2.new(0, 180, 0, 42); openHubBtn.Position = UDim2.new(0, 12, 1, -56)
	openHubBtn.BackgroundColor3 = activeTheme.accentStrong; openHubBtn.Text = "Abrir Hub"
	openHubBtn.TextColor3 = Color3.fromRGB(255, 255, 255); openHubBtn.Font = Enum.Font.GothamBold; openHubBtn.TextSize = 14
	openHubBtn.Parent = card
	Instance.new("UICorner", openHubBtn).CornerRadius = UDim.new(0, 9)

	local exitBtn = Instance.new("TextButton")
	exitBtn.Size = UDim2.new(0, 174, 0, 42); exitBtn.Position = UDim2.new(1, -186, 1, -56)
	exitBtn.BackgroundColor3 = Color3.fromRGB(92, 34, 78); exitBtn.Text = "Fechar"
	exitBtn.TextColor3 = Color3.fromRGB(255, 255, 255); exitBtn.Font = Enum.Font.GothamBold; exitBtn.TextSize = 14
	exitBtn.Parent = card
	Instance.new("UICorner", exitBtn).CornerRadius = UDim.new(0, 9)

	openHubBtn.MouseButton1Click:Connect(function()
		playClick()
		mainFrame.Visible = true
		miniIconBtn.Visible = false
		qGui:Destroy()
		questLauncherGui = nil
		notify("Hub aberta no Meta Quest VR")
	end)

	exitBtn.MouseButton1Click:Connect(function()
		playClick()
		selfDestroyHub()
	end)
else
	notify("Yuri Hub v7 Reworked carregada (" .. selectedDevice .. ")!")
end

if detectedGame and not isVR then
	task.defer(function() openGameWindow(detectedGame) end)
end
