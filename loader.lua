local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local REPO_RAW = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/"
local BUILD_ID = "v7-reworked-01"
local ICON_ASSET_ID = "rbxassetid://81069588413317"

for _, name in ipairs({ "YuriHubV6", "YuriHubV7", "YuriHubV7_Reworked", "YuriHubV7_LoadError", "LoadingScreenYuriHubV7" }) do
	local old = playerGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
end

local function fetchRaw(path)
	local sep = path:find("?", 1, true) and "&" or "?"
	local url = REPO_RAW .. path .. sep .. "cb=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
	local ok, src = pcall(function()
		return game:HttpGet(url)
	end)
	if not ok or type(src) ~= "string" or #src < 20 or src:find("<!DOCTYPE html>", 1, true) then
		return nil, "Falha ao baixar " .. path
	end
	return src, nil
end

local loadGui = Instance.new("ScreenGui")
loadGui.Name = "LoadingScreenYuriHubV7"
loadGui.ResetOnSpawn = false
loadGui.IgnoreGuiInset = true
loadGui.DisplayOrder = 100
loadGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 360, 0, 134)
panel.Position = UDim2.new(0.5, -180, 0.5, -67)
panel.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
panel.BorderSizePixel = 0
panel.Parent = loadGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 1.5

local iconHolder = Instance.new("Frame")
iconHolder.Size = UDim2.new(0, 62, 0, 62)
iconHolder.Position = UDim2.new(0, 14, 0, 16)
iconHolder.BackgroundTransparency = 1
iconHolder.Parent = panel

local icon = Instance.new("ImageLabel")
icon.Size = UDim2.new(1, 0, 1, 0)
icon.Position = UDim2.new(0, 0, 0, 0)
icon.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
icon.Image = ICON_ASSET_ID
icon.ScaleType = Enum.ScaleType.Crop
icon.Parent = iconHolder
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)
local iconStroke = Instance.new("UIStroke", icon)
iconStroke.Color = Color3.fromRGB(216, 180, 254)
iconStroke.Thickness = 1.5

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -96, 0, 26)
title.Position = UDim2.new(0, 86, 0, 14)
title.BackgroundTransparency = 1
title.Text = "Yuri Hub v7 Reworked"
title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, -96, 0, 18)
credit.Position = UDim2.new(0, 86, 0, 38)
credit.BackgroundTransparency = 1
credit.Text = "made by giselecorreglian"
credit.TextColor3 = Color3.fromRGB(196, 181, 253)
credit.Font = Enum.Font.GothamSemibold
credit.TextSize = 12
credit.TextXAlignment = Enum.TextXAlignment.Left
credit.Parent = panel

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -96, 0, 22)
status.Position = UDim2.new(0, 86, 0, 58)
status.BackgroundTransparency = 1
status.Text = "Baixando core (" .. BUILD_ID .. ")..."
status.TextColor3 = Color3.fromRGB(216, 180, 254)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -28, 0, 8)
barBg.Position = UDim2.new(0, 14, 1, -22)
barBg.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
barBg.BorderSizePixel = 0
barBg.Parent = panel
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0.35, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
barFill.BorderSizePixel = 0
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

-- Headbop puro no ícone (sem TweenSlop)
local bopActive = true
local bopClock = 0
local bopConn = RunService.RenderStepped:Connect(function(dt)
	if not bopActive or not icon or not icon.Parent then return end
	bopClock += dt * 7.5
	local wave = math.sin(bopClock)
	local tilt = math.cos(bopClock * 0.5) * 4.5
	icon.Rotation = tilt
	icon.Position = UDim2.new(0, 0, 0, wave * 3.5)
end)

local function stopBopAndClose()
	bopActive = false
	if bopConn then
		pcall(function() bopConn:Disconnect() end)
		bopConn = nil
	end
	if loadGui and loadGui.Parent then
		pcall(function() loadGui:Destroy() end)
	end
end

local src, err = fetchRaw("src/core/hub.lua")
if not src then
	status.Text = tostring(err)
	task.wait(2)
	stopBopAndClose()
	return
end

barFill.Size = UDim2.new(0.85, 0, 1, 0)
status.Text = "Compilando hub..."

local fn, loadErr = loadstring(src, "@YuriHubV7_Reworked")
if type(fn) ~= "function" then
	status.Text = "Erro de sintaxe: " .. tostring(loadErr)
	task.wait(3)
	stopBopAndClose()
	return
end

barFill.Size = UDim2.new(1, 0, 1, 0)
task.wait(0.15)
stopBopAndClose()

local ok, runErr = pcall(fn, {
	repoRaw = REPO_RAW,
	buildId = BUILD_ID,
	fetchRaw = fetchRaw,
})
if not ok then
	warn("[YuriHubV7 Reworked] Falha ao iniciar: " .. tostring(runErr))
end
