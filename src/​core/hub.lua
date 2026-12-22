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
local BUILD_ID = tostring(args.buildId or "v7-reworked-01")
local REPO_RAW = tostring(args.repoRaw or "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/")
local CONFIG_FILE_PATH = "YuriHubV7Reworked/config.json"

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
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

for _, name in ipairs({ "YuriHubV6", "YuriHubV7", "YuriHubV7_Reworked", "YuriHubV7_LoadError" }) do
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
	local src
	if type(args.fetchRaw) == "function" then
		src = args.fetchRaw(relPath)
	else
		local url = REPO_RAW .. relPath .. "?cb=" .. tostring(os.time())
		local ok, raw = pcall(function() return game:HttpGet(url) end)
		if ok and type(raw) == "string" and #raw >= 20 and not raw:find("<!DOCTYPE html>", 1, true) then
			src = raw
		end
	end
	if not src then return nil end
	local fn = loadstring(src, "@" .. relPath)
	if type(fn) ~= "function" then return nil end
	local okMod, mod = pcall(fn, args)
	return okMod and mod or nil
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "YuriHubV7_Reworked"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 70
screenGui.Parent = playerGui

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

-- Janela principal
local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"; mainFrame.Size = UDim2.new(0, 650, 0, 440); mainFrame.Position = UDim2.new(0.5, -325, 0.5, -220)
mainFrame.BackgroundColor3 = activeTheme.bg; mainFrame.BorderSizePixel = 0; mainFrame.Active = true; mainFrame.Draggable = true; mainFrame.Parent = screenGui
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
title.Size = UDim2.new(0, 380, 1, 0); title.Position = UDim2.new(0, 50, 0, 0)
title.BackgroundTransparency = 1; title.Text = "Yuri Hub v7 Reworked  •  " .. BUILD_ID; title.TextColor3 = Color3.fromRGB(247, 238, 255)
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

-- Submódulos (com fallback local caso ainda não estejam no repo)
local espMod = fetchModule("src/core/esp.lua")
local movMod = fetchModule("src/core/movement.lua")
local animMod = fetchModule("src/anim/r6_controllers.lua")
local botMod = fetchModule("src/tools/yuri_bot.lua")

-- Fallback ESP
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

-- Fallback Animações R6
local function getAnimCtrl()
	if animMod and animMod.create then return animMod.create() end
	return {
		setTweenSlop = function() notify("Modulo r6_controllers.lua pendente") end,
		setHeadbop = function() notify("Modulo r6_controllers.lua pendente") end,
		setCartoonFloor = function() notify("Modulo r6_controllers.lua pendente") end,
		setCartoonAnim = function() notify("Modulo r6_controllers.lua pendente") end,
		wave = function() triggerEmote("wave") end,
		destroy = function() end,
	}
end
local animCtrl = getAnimCtrl()

-- Fallback Bot
if not botMod then
	botMod = {
		enabled = false, followEnabled = false, autoJumpEnabled = false, autoReplyEnabled = true, targetName = "",
		setEnabled = function(self, on) self.enabled = on end,
		destroy = function(self) self.enabled = false end,
	}
end

-- Movimento (Fly + Fling + Noclip + InfJump)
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

local function selfDestroyHub()
	if destroyed then return end
	destroyed = true; setFly(false)
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	if noclipConn then noclipConn:Disconnect() end; if infJumpConn then infJumpConn:Disconnect() end; if antiAfkConn then antiAfkConn:Disconnect() end
	if animCtrl and animCtrl.destroy then pcall(animCtrl.destroy) end
	if botMod and botMod.destroy then pcall(function() botMod:destroy() end) end
	HubESP.playersEnabled = false; HubESP.namesEnabled = false; HubESP.metersEnabled = false; HubESP.tracersEnabled = false; HubESP:clear()
	for _, w in ipairs(floatingWindows) do pcall(function() w:Destroy() end) end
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

local tabList = Instance.
