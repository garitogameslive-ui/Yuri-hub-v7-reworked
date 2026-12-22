local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local REPO_RAW = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/"
local BUILD_ID = "v7-reworked-01"

-- Limpa instâncias antigas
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

-- Tela de loading rápida com build visível
local loadGui = Instance.new("ScreenGui")
loadGui.Name = "LoadingScreenYuriHubV7"
loadGui.ResetOnSpawn = false
loadGui.IgnoreGuiInset = true
loadGui.DisplayOrder = 100
loadGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 340, 0, 118)
panel.Position = UDim2.new(0.5, -170, 0.5, -59)
panel.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
panel.BorderSizePixel = 0
panel.Parent = loadGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 1.5

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 0, 32)
title.Position = UDim2.new(0, 12, 0, 12)
title.BackgroundTransparency = 1
title.Text = "Yuri Hub v7 Reworked"
title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 26)
status.Position = UDim2.new(0, 12, 0, 48)
status.BackgroundTransparency = 1
status.Text = "Baixando core (" .. BUILD_ID .. ")..."
status.TextColor3 = Color3.fromRGB(216, 180, 254)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -24, 0, 8)
barBg.Position = UDim2.new(0, 12, 1, -22)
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

local src, err = fetchRaw("src/core/hub.lua")
if not src then
	status.Text = tostring(err)
	task.wait(2)
	pcall(function() loadGui:Destroy() end)
	return
end

barFill.Size = UDim2.new(0.85, 0, 1, 0)
status.Text = "Compilando hub..."

local fn, loadErr = loadstring(src, "@YuriHubV7_Reworked")
if type(fn) ~= "function" then
	status.Text = "Erro de sintaxe: " .. tostring(loadErr)
	task.wait(3)
	pcall(function() loadGui:Destroy() end)
	return
end

barFill.Size = UDim2.new(1, 0, 1, 0)
task.wait(0.15)
pcall(function() loadGui:Destroy() end)

local ok, runErr = pcall(fn, {
	repoRaw = REPO_RAW,
	buildId = BUILD_ID,
	fetchRaw = fetchRaw,
})
if not ok then
	warn("[YuriHubV7 Reworked] Falha ao iniciar: " .. tostring(runErr))
end
