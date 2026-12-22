local args = ...
args = type(args) == "table" and args or {}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local ICON_ASSET_ID = "rbxassetid://81069588413317"
local BUILD_ID = tostring(args.buildId or "v7-reworked-09-ptbr")
local REPO_RAW = tostring(args.repoRaw or "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/")
local CONFIG_FILE_PATH = "YuriHubV7Reworked/config_ptbr.json"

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

-- =========================================================
-- MOTOR DE ANIMAÇÃO (Part 2048 fixa + Slots Headbop/TweenSlop)
-- =========================================================
local CUSTOM_PRESETS = {
	headbop = nil,
	tweenSlop = nil,
}
local function setCustomPreset(slot, fn)
	if slot == "headbop" or slot == "tweenSlop" then
		CUSTOM_PRESETS[slot] = fn
	end
end

local function createBodyAnimController(rigMode)
	local state = {
		tweenSlop = false,
		headbop = false,
		beatSway = false,
		cartoonFloor = false,
		cartoonAnim = false,
	}
	local clock = 0
	local floorPart = nil
	local origC0 = {}

	local function ensureFloorPart()
		if floorPart and floorPart.Parent == workspace then return floorPart end
		local p = Instance.new("Part")
		p.Name = "YuriHub_CartoonFloor_2048"
		p.Anchored = true
		p.CanCollide = true
		p.Transparency = 1
		p.Material = Enum.Material.SmoothPlastic
		p.Size = Vector3.new(2048, 2, 2048)
		p.Parent = workspace
		floorPart = p
		return floorPart
	end

	local function setFloor(on)
		state.cartoonFloor = not not on
		if state.cartoonFloor then
			ensureFloorPart()
		elseif floorPart then
			pcall(function() floorPart:Destroy() end)
			floorPart = nil
		end
	end

	local function getJoints(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not hum or not root then return nil end

		if hum.RigType == Enum.HumanoidRigType.R15 then
			local lt = char:FindFirstChild("LowerTorso")
			local ut = char:FindFirstChild("UpperTorso")
			local head = char:FindFirstChild("Head")
			local lua = char:FindFirstChild("LeftUpperArm")
			local rua = char:FindFirstChild("RightUpperArm")
			local lul = char:FindFirstChild("LeftUpperLeg")
			local rul = char:FindFirstChild("RightUpperLeg")
			return {
				rig = "R15", hum = hum, root = root,
				rootJoint = root:FindFirstChild("RootJoint") or (lt and lt:FindFirstChild("Root")),
				waist = ut and ut:FindFirstChild("Waist"),
				neck = head and head:FindFirstChild("Neck"),
				ls = lua and lua:FindFirstChild("LeftShoulder"),
				rs = rua and rua:FindFirstChild("RightShoulder"),
				lh = lul and lul:FindFirstChild("LeftHip"),
				rh = rul and rul:FindFirstChild("RightHip"),
			}
		else
			local torso = char:FindFirstChild("Torso")
			if not torso then return nil end
			return {
				rig = "R6", hum = hum, root = root,
				rootJoint = root:FindFirstChild("RootJoint") or torso:FindFirstChild("RootJoint"),
				neck = torso:FindFirstChild("Neck"),
				ls = torso:FindFirstChild("Left Shoulder"),
				rs = torso:FindFirstChild("Right Shoulder"),
				lh = torso:FindFirstChild("Left Hip"),
				rh = torso:FindFirstChild("Right Hip"),
			}
		end
	end

	local function restoreJoints(j)
		if not j then return end
		for k, cf in pairs(origC0) do
			local m = j[k]
			if m and m:IsA("Motor6D") and m.Parent then
				pcall(function() m.C0 = cf end)
			end
		end
	end

	local conn = RunService.RenderStepped:Connect(function(dt)
		if destroyed then return end
		clock += math.min(dt, 0.05)

		local char = player.Character
		if not char then return end
		local j = getJoints(char)
		if not j then return end

		for k, m in pairs(j) do
			if type(m) == "userdata" and m:IsA("Motor6D") and not origC0[k] then
				origC0[k] = m.C0
			end
		end

		if state.cartoonFloor then
			local part = ensureFloorPart()
			local footOffset = (j.rig == "R15") and -4.35 or -4.15
			part.Position = Vector3.new(j.root.Position.X, j.root.Position.Y + footOffset, j.root.Position.Z)
		end

		local anyAnim = state.tweenSlop or state.headbop or state.beatSway or state.cartoonAnim
		if not anyAnim then
			if j.hum.PlatformStand then j.hum.PlatformStand = false end
			restoreJoints(j)
			return
		end

		if state.cartoonAnim then
			j.hum.PlatformStand = true
			j.root.AssemblyLinearVelocity = Vector3.new(
				j.root.AssemblyLinearVelocity.X * 0.85,
				-7.5 + math.sin(clock * 8) * 2.5,
				j.root.AssemblyLinearVelocity.Z * 0.85
			)
		elseif j.hum.PlatformStand then
			j.hum.PlatformStand = false
		end

		local out = {
			bobY = 0, pitch = 0, yaw = 0, roll = 0,
			armSwing = 0, armSpread = 0, legSwing = 0, legSpread = 0,
		}

		if state.headbop then
			if type(CUSTOM_PRESETS.headbop) == "function" then
				pcall(CUSTOM_PRESETS.headbop, clock, j, out)
			else
				local b = math.abs(math.sin(clock * 8.0))
				out.bobY += b * 0.14
				out.roll += math.cos(clock * 4.0) * 0.06
				out.armSwing += math.sin(clock * 8.0) * 0.25
				out.legSwing -= math.sin(clock * 8.0) * 0.16
			end
		end

		if state.beatSway then
			local s = math.sin(clock * 6.5)
			out.bobY += math.abs(math.cos(clock * 6.5)) * 0.12
			out.yaw += s * 0.14
			out.armSwing += s * 0.32
			out.legSwing -= s * 0.20
		end

		if state.tweenSlop then
			if type(CUSTOM_PRESETS.tweenSlop) == "function" then
				pcall(CUSTOM_PRESETS.tweenSlop, clock, j, out)
			else
				local w1, w2 = math.sin(clock * 11.5), math.cos(clock * 9.2)
				out.yaw += w1 * 0.28
				out.roll += w2 * 0.18
				out.armSwing += w2 * 0.65
				out.armSpread += math.abs(w1) * 0.35
				out.legSwing += w1 * 0.50
			end
		end

		if state.cartoonAnim then
			out.pitch -= 0.32
			out.armSwing += math.sin(clock * 22) * 1.25 + 0.85
			out.armSpread += 0.45
			out.legSwing += math.cos(clock * 18) * 1.05
		end

		if j.rootJoint and origC0.rootJoint then
			j.rootJoint.C0 = origC0.rootJoint * CFrame.new(0, out.bobY, 0) * CFrame.Angles(out.pitch, out.yaw, out.roll)
		end
		if j.waist and origC0.waist then
			j.waist.C0 = origC0.waist * CFrame.Angles(0, out.yaw * 0.65, out.roll * 0.55)
		end
		if j.neck and origC0.neck then
			j.neck.C0 = origC0.neck * CFrame.Angles(-out.pitch * 0.45, -out.yaw * 0.4, -out.roll * 0.6)
		end
		if j.ls and origC0.ls then
			j.ls.C0 = origC0.ls * CFrame.Angles(out.armSwing, 0, out.armSpread)
		end
		if j.rs and origC0.rs then
			j.rs.C0 = origC0.rs * CFrame.Angles(-out.armSwing, 0, -out.armSpread)
		end
		if j.lh and origC0.lh then
			j.lh.C0 = origC0.lh * CFrame.Angles(out.legSwing, 0, out.legSpread)
		end
		if j.rh and origC0.rh then
			j.rh.C0 = origC0.rh * CFrame.Angles(-out.legSwing, 0, -out.legSpread)
		end
	end)
	trackConn(conn)

	return {
		rigType = rigMode,
		setTweenSlop = function(v) state.tweenSlop = not not v end,
		setHeadbop = function(v) state.headbop = not not v end,
		setBeatSway = function(v) state.beatSway = not not v end,
		setCartoonFloor = function(v) setFloor(v) end,
		setCartoonAnim = function(v) state.cartoonAnim = not not v end,
		resetAll = function()
			state.tweenSlop = false
			state.headbop = false
			state.beatSway = false
			state.cartoonAnim = false
			setFloor(false)
			local char = player.Character
			local j = char and getJoints(char)
			if j then
				if j.hum then j.hum.PlatformStand = false end
				restoreJoints(j)
			end
		end,
		wave = function() triggerEmote("wave") end,
		destroy = function()
			state.tweenSlop = false; state.headbop = false; state.beatSway = false; state.cartoonAnim = false
			setFloor(false)
			local char = player.Character
			local j = char and getJoints(char)
			if j then
				if j.hum then j.hum.PlatformStand = false end
				restoreJoints(j)
			end
		end,
	}
end

local function detectRigType()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.RigType == Enum.HumanoidRigType.R15 then return "R15" end
	return "R6"
end

local activeRigMode = detectRigType()
local animCtrl = createBodyAnimController(activeRigMode)

-- ESP básico
local hasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")
local HubESP = fetchModule("src/core/esp.lua") or {
	playersEnabled = false, tracersEnabled = false, highlights = {}, conn = nil,
	clear = function(self)
		if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
		for _, h in pairs(self.highlights) do pcall(function() h:Destroy() end) end
		table.clear(self.highlights)
	end,
	refresh = function(self)
		if not self.playersEnabled then self:clear(); return end
		local col = (ESP_COLORS[espColorIdx] and ESP_COLORS[espColorIdx].col) or activeTheme.accent
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character and not self.highlights[plr] then
				local hl = Instance.new("Highlight")
				hl.Adornee = plr.Character; hl.FillColor = col; hl.FillTransparency = 0.65; hl.Parent = plr.Character
				self.highlights[plr] = hl
			end
		end
	end,
}

-- Movimento
local flyEnabled, flyConn, flyBV, flyBG = false, nil, nil, nil
local function setFly(on)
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
	HubESP.playersEnabled = false; HubESP:clear()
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

-- Layout principal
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

-- Helpers para jogos (ESP por papel, TP, Auto Farm)
local roleHighlights = {}
local function clearRoleESP()
	for plr, hl in pairs(roleHighlights) do
		pcall(function() hl:Destroy() end)
		roleHighlights[plr] = nil
	end
end

local function getRoleColor(plr)
	local bp = plr:FindFirstChildOfClass("Backpack")
	local char = plr.Character
	local function hasTool(namePart)
		if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") and string.find(string.lower(t.Name), namePart, 1, true) then return true end end end
		if char then for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") and string.find(string.lower(t.Name), namePart, 1, true) then return true end end end
		return false
	end
	if hasTool("knife") or hasTool("murder") then return "murder", Color3.fromRGB(239, 68, 68) end
	if hasTool("gun") or hasTool("revolver") or hasTool("sheriff") then return "sheriff", Color3.fromRGB(59, 130, 246) end
	return "innocent", Color3.fromRGB(34, 197, 94)
end

local mm2Flags = { autoCoins = false, espMurder = false, espSheriff = false, espInn = false, autoTpGun = false, holdInn = false }
local function refreshMM2ESP()
	clearRoleESP()
	if not (mm2Flags.espMurder or mm2Flags.espSheriff or mm2Flags.espInn) then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			local role, col = getRoleColor(plr)
			local show = (role == "murder" and mm2Flags.espMurder) or (role == "sheriff" and mm2Flags.espSheriff) or (role == "innocent" and mm2Flags.espInn)
			if show then
				local hl = Instance.new("Highlight")
				hl.Adornee = plr.Character; hl.FillColor = col; hl.FillTransparency = 0.55; hl.Parent = plr.Character
				roleHighlights[plr] = hl
			end
		end
	end
end

local function findDroppedGun()
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and (string.lower(obj.Name) == "gunrop" or string.find(string.lower(obj.Name), "gun", 1, true)) then
			if obj.Parent and not obj.Parent:FindFirstChildOfClass("Humanoid") then
				return obj
			end
		end
	end
	return nil
end

local function tpToPart(part)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and part then root.CFrame = part.CFrame + Vector3.new(0, 3, 0) end
end

local gameLoops = {}
local function setGameLoop(key, enabled, delaySec, fn)
	gameLoops[key] = enabled
	if not enabled then return end
	task.spawn(function()
		while not destroyed and gameLoops[key] do
			pcall(fn)
			task.wait(delaySec or 0.35)
		end
	end)
end

-- Janelas de cada jogo em PT-BR
local gameWindows = {}
local function populateGameWindow(slug, body)
	if slug == "mm2" then
		addSection(body, "MM2 • Farm e ESP")
		addToggle(body, "Auto Farm Coins", false, function(on)
			mm2Flags.autoCoins = on
			setGameLoop("mm2_coins", on, 0.45, function()
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not root then return end
				for _, d in ipairs(workspace:GetDescendants()) do
					if d:IsA("BasePart") and string.find(string.lower(d.Name), "coin", 1, true) then
						root.CFrame = d.CFrame + Vector3.new(0, 1.5, 0); break
					end
				end
			end)
		end)
		addToggle(body, "ESP Murderer", false, function(on) mm2Flags.espMurder = on; refreshMM2ESP() end)
		addToggle(body, "ESP Sheriff", false, function(on) mm2Flags.espSheriff = on; refreshMM2ESP() end)
		addToggle(body, "ESP Innocents", false, function(on) mm2Flags.espInn = on; refreshMM2ESP() end)
		addSection(body, "Arma e Controle (Murder)")
		addButton(body, "TP até a Gun", "TP Gun", function()
			local g = findDroppedGun(); if g then tpToPart(g); notify("TP para Gun!") else notify("Nenhuma Gun no chão.") end
		end)
		addButton(body, "Pegar Gun (Get Gun)", "Get Gun", function()
			local g = findDroppedGun(); if g then tpToPart(g); pcall(function() firetouchinterest(player.Character.HumanoidRootPart, g, 0); firetouchinterest(player.Character.HumanoidRootPart, g, 1) end) else notify("Sem Gun disponível.") end
		end)
		addToggle(body, "Auto TP Gun", false, function(on)
			mm2Flags.autoTpGun = on
			setGameLoop("mm2_autogun", on, 0.35, function() local g = findDroppedGun(); if g then tpToPart(g) end end)
		end)
		addToggle(body, "Hold All Innocents (Murder)", false, function(on)
			mm2Flags.holdInn = on
			setGameLoop("mm2_hold", on, 0.12, function()
				local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not myRoot then return end
				local front = myRoot.CFrame * CFrame.new(0, 0, -5)
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= player and plr.Character then
						local role = getRoleColor(plr)
						local r = plr.Character:FindFirstChild("HumanoidRootPart")
						if role == "innocent" and r then
							pcall(function() r.Anchored = true; r.CFrame = front end)
						end
					end
				end
			end)
			if not on then
				for _, plr in ipairs(Players:GetPlayers()) do
					local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					if r then pcall(function() r.Anchored = false end) end
				end
			end
		end)
	elseif slug == "ftap" then
		addSection(body, "Fling Things And People")
		addToggle(body, "Anti-Fling (Estabilizar)", false, function(on)
			setGameLoop("ftap_antifling", on, 0.15, function()
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if r then r.AssemblyAngularVelocity = Vector3.zero end
			end)
		end)
		addToggle(body, "Auto Puxar Partes Próximas", false, function(on)
			setGameLoop("ftap_pull", on, 0.25, function()
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not r then return end
				for _, p in ipairs(workspace:GetDescendants()) do
					if p:IsA("BasePart") and not p.Anchored and not p:IsDescendantOf(player.Character) and (p.Position - r.Position).Magnitude < 35 then
						pcall(function() p.CFrame = r.CFrame * CFrame.new(0, 2, -6) end)
					end
				end
			end)
		end)
		addButton(body, "TP para o Céu / Seguro", "TP", function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then r.CFrame = r.CFrame + Vector3.new(0, 120, 0) end
		end)
	elseif slug == "bladeball" then
		addSection(body, "Blade Ball")
		addToggle(body, "Auto Parry (F)", false, function(on)
			setGameLoop("bb_parry", on, 0.08, function()
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not r then return end
				for _, b in ipairs(workspace:GetDescendants()) do
					if b:IsA("BasePart") and string.find(string.lower(b.Name), "ball", 1, true) and (b.Position - r.Position).Magnitude < 18 then
						pcall(function() game:GetService("VirtualInputManager"):SendKeyEvent(true, Enum.KeyCode.F, false, game); task.wait(0.03); game:GetService("VirtualInputManager"):SendKeyEvent(false, Enum.KeyCode.F, false, game) end)
					end
				end
			end)
		end)
		addButton(body, "TP Centro da Arena", "TP", function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then r.CFrame = CFrame.new(0, 18, 0) end
		end)
	elseif slug == "pgy" then
		addSection(body, "Piggy")
		addToggle(body, "Fullbright (Clarão)", false, function(on) Lighting.Brightness = on and 3 or 1; Lighting.GlobalShadows = not on end)
		addButton(body, "TP para Itens / Chaves", "TP Item", function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("BasePart") and (string.find(string.lower(d.Name), "key", 1, true) or string.find(string.lower(d.Name), "wrench", 1, true)) then
					if r then r.CFrame = d.CFrame + Vector3.new(0, 3, 0); break end
				end
			end
		end)
	elseif slug == "spd" then
		addSection(body, "Spider")
		addToggle(body, "Noclip Rápido", false, setNoclip)
		addToggle(body, "Fullbright", false, function(on) Lighting.Brightness = on and 3 or 1 end)
	elseif slug == "drs" then
		addSection(body, "Doors")
		addToggle(body, "Fullbright / Sem Escuridão", false, function(on) Lighting.Brightness = on and 3 or 1; Lighting.Ambient = on and Color3.fromRGB(220, 220, 220) or Color3.new(0, 0, 0) end)
		addButton(body, "TP para Chave Mais Próxima", "TP Chave", function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("BasePart") and string.find(string.lower(d.Name), "key", 1, true) then
					if r then r.CFrame = d.CFrame + Vector3.new(0, 3, 0); break end
				end
			end
		end)
	elseif slug == "mes" then
		addSection(body, "Meme Sea")
		addToggle(body, "Auto Farm Mob Próximo", false, function(on)
			setGameLoop("mes_farm", on, 0.35, function()
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not r then return end
				for _, m in ipairs(workspace:GetDescendants()) do
					if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart") and not Players:GetPlayerFromCharacter(m) then
						local h = m:FindFirstChildOfClass("Humanoid")
						if h.Health > 0 then r.CFrame = m.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4); break end
					end
				end
			end)
		end)
	elseif slug == "nds" then
		addSection(body, "Natural Disaster Survival")
		addButton(body, "TP Torre Segura", "TP Torre", function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then r.CFrame = CFrame.new(-264, 195, 288) end
		end)
		addToggle(body, "Part 2048 Sob os Pés", false, function(on) animCtrl.setCartoonFloor(on) end)
	end
end

local function openGameWindow(g)
	if not gameWindows[g.slug] then
		local win, body = createFloatingWindow("YuriHub_Game_" .. g.slug, g.code .. " • " .. g.name, UDim2.new(0, 340, 0, 295), UDim2.new(0.5, 205, 0.5, -145))
		populateGameWindow(g.slug, body)
		gameWindows[g.slug] = win
	end
	gameWindows[g.slug].Visible = true
end

-- Janela flutuante de Animações (Cartoon Fall 2048 + Slots Headbop/TweenSlop)
local animWindow = nil
local rigBtn = nil
local function openAnimWindow()
	if not animWindow then
		local win, body = createFloatingWindow(
			"YuriHub_AnimWindow",
			"Animações • Cartoon Fall / Headbop / TweenSlop",
			UDim2.new(0, 355, 0, 320),
			UDim2.new(0.5, 210, 0.5, -160)
		)
		addSection(body, "Rig Ativo (" .. activeRigMode .. ")")
		local winRigBtn = addButton(body, "Trocar R6 / R15", activeRigMode, function()
			activeRigMode = (activeRigMode == "R6") and "R15" or "R6"
			if animCtrl and animCtrl.destroy then pcall(animCtrl.destroy) end
			animCtrl = createBodyAnimController(activeRigMode)
			winRigBtn.Text = activeRigMode
			if rigBtn then rigBtn.Text = activeRigMode end
			notify("Rig trocado para " .. activeRigMode)
		end)
		addSection(body, "Cartoon Fall (Part 2048)")
		addToggle(body, "Cartoon Fall: Part 2048 (Andar no ar)", false, function(on) animCtrl.setCartoonFloor(on) end)
		addToggle(body, "Cartoon Fall: Queda / Animação", false, function(on) animCtrl.setCartoonAnim(on) end)
		addSection(body, "Headbop & TweenSlop (Slots Prontos)")
		addToggle(body, "Headbop (Corpo inteiro)", false, function(on) animCtrl.setHeadbop(on) end)
		addToggle(body, "TweenSlop (Corpo inteiro)", false, function(on) animCtrl.setTweenSlop(on) end)
		addToggle(body, "Beat Sway", false, function(on) animCtrl.setBeatSway(on) end)
		addButton(body, "Acenar (/e wave)", "Tchau", function() animCtrl.wave() end)
		addButton(body, "Resetar Tudo + Remover Part 2048", "Resetar", function() animCtrl.resetAll(); notify("Resetado!") end)
		animWindow = win
	end
	animWindow.Visible = true
end

-- Abas em PT-BR
local pMain = createPage("Início")
addSection(pMain, "Status e Atalhos")
local statsLbl = Instance.new("TextLabel"); statsLbl.Size = UDim2.new(1, -6, 0, 36); statsLbl.BackgroundColor3 = activeTheme.row; statsLbl.TextColor3 = Color3.fromRGB(245, 235, 255)
statsLbl.Font = Enum.Font.GothamBold; statsLbl.TextSize = 12; statsLbl.Text = "FPS: -- | Ping: -- ms | " .. selectedDevice; statsLbl.Parent = pMain
Instance.new("UICorner", statsLbl).CornerRadius = UDim.new(0, 7); registerTheme("row", statsLbl, "BackgroundColor3")
addButton(pMain, "Jogo detectado", detectedGame and detectedGame.name or "Universal", function()
	if detectedGame then openGameWindow(detectedGame) else notify("Hub universal ativa.") end
end)
addButton(pMain, "Reentrar no Servidor", "Rejoin", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end) end)

local pGames = createPage("Jogos")
addSection(pGames, "Todos os Jogos (8)")
for _, g in ipairs(GAME_MODULES) do addButton(pGames, g.code .. " • " .. g.name, "Abrir", function() openGameWindow(g) end) end

local pAnim = createPage("Animações")
addSection(pAnim, "Janela Flutuante")
addButton(pAnim, "Cartoon Fall / Headbop / TweenSlop", "Abrir", openAnimWindow)
addSection(pAnim, "Controles Diretos")
rigBtn = addButton(pAnim, "Rig Ativo", activeRigMode, function()
	activeRigMode = (activeRigMode == "R6") and "R15" or "R6"
	if animCtrl and animCtrl.destroy then pcall(animCtrl.destroy) end
	animCtrl = createBodyAnimController(activeRigMode)
	rigBtn.Text = activeRigMode
end)
addToggle(pAnim, "Cartoon Fall: Part 2048", false, function(on) animCtrl.setCartoonFloor(on) end)
addToggle(pAnim, "Cartoon Fall: Queda / Animação", false, function(on) animCtrl.setCartoonAnim(on) end)
addToggle(pAnim, "Headbop", false, function(on) animCtrl.setHeadbop(on) end)
addToggle(pAnim, "TweenSlop", false, function(on) animCtrl.setTweenSlop(on) end)
addToggle(pAnim, "Beat Sway", false, function(on) animCtrl.setBeatSway(on) end)

local pVisuals = createPage("Visuais")
addSection(pVisuals, "ESP e Temas")
addToggle(pVisuals, "ESP Jogadores", false, function(on) HubESP.playersEnabled = on; HubESP:refresh() end)
local espColBtn = addButton(pVisuals, "Cor do ESP", ESP_COLORS[espColorIdx].name, function()
	espColorIdx = (espColorIdx % #ESP_COLORS) + 1; savedConfig.espColorIdx = espColorIdx; saveConfig()
	espColBtn.Text = ESP_COLORS[espColorIdx].name; HubESP:refresh()
end)
addButton(pVisuals, "Tema: Lilás Neon", "Aplicar", function() applyTheme("lilas") end)
addButton(pVisuals, "Tema: Cyber Roxo", "Aplicar", function() applyTheme("cyber") end)
addButton(pVisuals, "Tema: Escuro", "Aplicar", function() applyTheme("dark") end)

local pMov = createPage("Movimento")
addSection(pMov, "Física e Checkpoints")
addToggle(pMov, "Voar (Fly)", false, setFly)
local flySpdBtn = addButton(pMov, "Velocidade do Fly", tostring(flySpeed), function()
	flySpeed = (flySpeed >= 180) and 45 or (flySpeed + 30); savedConfig.flySpeed = flySpeed; saveConfig()
	flySpdBtn.Text = tostring(flySpeed)
end)
addToggle(pMov, "Atravessar Paredes (Noclip)", false, setNoclip)
addToggle(pMov, "Pulo Infinito", false, setInfJump)
addButton(pMov, "Salvar Checkpoint A", "Salvar", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then savedCheckpoints.A = r.CFrame; notify("Checkpoint A salvo!") end end)
addButton(pMov, "Ir para Checkpoint A", "TP A", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r and savedCheckpoints.A then r.CFrame = savedCheckpoints.A end end)

local pConfig = createPage("Config")
addSection(pConfig, "Sistema")
keybindBtnRef = addButton(pConfig, "Tecla da Hub (PC)", hubToggleKey.Name, function() listeningKeybind = true; keybindBtnRef.Text = "..." end)
addToggle(pConfig, "Som de clique", soundEnabled, function(on) soundEnabled = on; savedConfig.soundEnabled = on; saveConfig() end)
addToggle(pConfig, "Anti-AFK", false, setAntiAfk)
addButton(pConfig, "Desativar Hub", "Remover", selfDestroyHub)

local pAbout = createPage("Sobre")
local aboutBox = Instance.new("TextLabel"); aboutBox.Size = UDim2.new(1, -6, 0, 120); aboutBox.BackgroundColor3 = activeTheme.row; aboutBox.TextColor3 = Color3.fromRGB(245, 235, 255)
aboutBox.Font = Enum.Font.GothamSemibold; aboutBox.TextSize = 12; aboutBox.TextWrapped = true
aboutBox.Text = "Yuri Hub v7 Reworked • " .. BUILD_ID .. "\nmade by giselecorreglian\nModo: " .. selectedDevice .. (isVR and (" (" .. vrPlatform .. ")") or "")
aboutBox.Parent = pAbout; Instance.new("UICorner", aboutBox).CornerRadius = UDim.new(0, 8); registerTheme("row", aboutBox, "BackgroundColor3")

local tabNames = { "Início", "Jogos", "Animações", "Visuais", "Movimento", "Config", "Sobre" }
local activePage = "Início"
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
selectTab("Início")

if isVR then
	local qGui = Instance.new("ScreenGui")
	qGui.Name = "YuriHubV7_QuestLauncher"; qGui.ResetOnSpawn = false; qGui.IgnoreGuiInset = true; qGui.DisplayOrder = 120; qGui.Parent = playerGui
	questLauncherGui = qGui
	local card = Instance.new("Frame"); card.Size = UDim2.new(0, 390, 0, 175); card.Position = UDim2.new(0.5, -195, 0.5, -87)
	card.BackgroundColor3 = activeTheme.top; card.BorderSizePixel = 0; card.Parent = qGui
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
	local openHubBtn = Instance.new("TextButton"); openHubBtn.Size = UDim2.new(0, 180, 0, 42); openHubBtn.Position = UDim2.new(0, 12, 1, -56)
	openHubBtn.BackgroundColor3 = activeTheme.accentStrong; openHubBtn.Text = "Abrir Hub"; openHubBtn.TextColor3 = Color3.fromRGB(255, 255, 255); openHubBtn.Font = Enum.Font.GothamBold; openHubBtn.TextSize = 14; openHubBtn.Parent = card
	Instance.new("UICorner", openHubBtn).CornerRadius = UDim.new(0, 9)
	local exitBtn = Instance.new("TextButton"); exitBtn.Size = UDim2.new(0, 174, 0, 42); exitBtn.Position = UDim2.new(1, -186, 1, -56)
	exitBtn.BackgroundColor3 = Color3.fromRGB(92, 34, 78); exitBtn.Text = "Fechar"; exitBtn.TextColor3 = Color3.fromRGB(255, 255, 255); exitBtn.Font = Enum.Font.GothamBold; exitBtn.TextSize = 14; exitBtn.Parent = card
	Instance.new("UICorner", exitBtn).CornerRadius = UDim.new(0, 9)
	openHubBtn.MouseButton1Click:Connect(function() playClick(); mainFrame.Visible = true; miniIconBtn.Visible = false; qGui:Destroy(); questLauncherGui = nil; notify("Hub aberta no Meta Quest VR") end)
	exitBtn.MouseButton1Click:Connect(function() playClick(); selfDestroyHub() end)
else
	notify("Yuri Hub v7 Reworked carregada (" .. selectedDevice .. ")!")
end

if detectedGame and not isVR then
	task.defer(function() openGameWindow(detectedGame) end)
end
