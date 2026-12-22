local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then return end

local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 15)
if not playerGui then return end

local REPO_RAW = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/"
local BUILD_ID = "v7-reworked-02"
local ICON_ASSET_ID = "rbxassetid://81069588413317"

local HUB_CANDIDATES = {
	"src/core/hub.lua",
	"scr/core/hub.lua",
	"core/hub.lua",
	"hub.lua",
}

for _, name in ipairs({
	"YuriHubV6",
	"YuriHubV7",
	"YuriHubV7_Reworked",
	"YuriHubV7_LoadError",
	"LoadingScreenYuriHubV7",
}) do
	local old = playerGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
end

local function httpGetSafe(url)
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not ok or type(body) ~= "string" then
		ok, body = pcall(function()
			return game:HttpGet(url)
		end)
	end
	if not ok or type(body) ~= "string" then
		return nil
	end
	body = body:gsub("\r\n", "\n")
	if #body < 15 then return nil end
	local head = body:sub(1, 200):lower()
	if head:find("<!doctype html", 1, true) or head:find("<html", 1, true) or head:find("404: not found", 1, true) then
		return nil
	end
	return body
end

local function fetchRaw(path)
	local clean = tostring(path or ""):gsub("^/+", "")
	if clean == "" then return nil, "Caminho vazio" end

	local nonce = tostring(os.clock()):gsub("%.", "") .. "_" .. tostring(math.random(1000, 9999))
	local sep = clean:find("?", 1, true) and "&" or "?"
	local urlWithCb = REPO_RAW .. clean .. sep .. "cb=" .. nonce

	local src = httpGetSafe(urlWithCb)
	if not src then
		src = httpGetSafe(REPO_RAW .. clean)
	end
	if not src then
		return nil, "Falha ao baixar " .. clean
	end
	return src, nil
end

local function compileSource(src, chunkName)
	local loaderFn = (type(loadstring) == "function" and loadstring) or (type(load) == "function" and load)
	if not loaderFn then
		return nil, "Executor sem loadstring/load"
	end
	local ok, fnOrErr = pcall(loaderFn, src, chunkName)
	if not ok then
		return nil, tostring(fnOrErr)
	end
	if type(fnOrErr) ~= "function" then
		return nil, tostring(fnOrErr)
	end
	return fnOrErr, nil
end

-- UI de carregamento
local loadGui = Instance.new("ScreenGui")
loadGui.Name = "LoadingScreenYuriHubV7"
loadGui.ResetOnSpawn = false
loadGui.IgnoreGuiInset = true
loadGui.DisplayOrder = 999
loadGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
loadGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 380, 0, 146)
panel.Position = UDim2.new(0.5, -190, 0.5, -73)
panel.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
panel.BorderSizePixel = 0
panel.Parent = loadGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)

local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 1.6

local iconBaseX, iconBaseY = 16, 18
local icon = Instance.new("ImageLabel")
icon.Size = UDim2.new(0, 64, 0, 64)
icon.Position = UDim2.new(0, iconBaseX, 0, iconBaseY)
icon.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
icon.Image = ICON_ASSET_ID
icon.ScaleType = Enum.ScaleType.Crop
icon.BorderSizePixel = 0
icon.Parent = panel
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

local iconStroke = Instance.new("UIStroke", icon)
iconStroke.Color = Color3.fromRGB(216, 180, 254)
iconStroke.Thickness = 1.6

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -104, 0, 26)
title.Position = UDim2.new(0, 92, 0, 14)
title.BackgroundTransparency = 1
title.Text = "Yuri Hub v7 Reworked"
title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, -104, 0, 18)
credit.Position = UDim2.new(0, 92, 0, 40)
credit.BackgroundTransparency = 1
credit.Text = "made by giselecorreglian"
credit.TextColor3 = Color3.fromRGB(196, 181, 253)
credit.Font = Enum.Font.GothamSemibold
credit.TextSize = 12
credit.TextXAlignment = Enum.TextXAlignment.Left
credit.Parent = panel

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -104, 0, 36)
status.Position = UDim2.new(0, 92, 0, 60)
status.BackgroundTransparency = 1
status.Text = "Iniciando (" .. BUILD_ID .. ")..."
status.TextColor3 = Color3.fromRGB(216, 180, 254)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -32, 0, 9)
barBg.Position = UDim2.new(0, 16, 1, -24)
barBg.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
barBg.BorderSizePixel = 0
barBg.Parent = panel
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0.2, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
barFill.BorderSizePixel = 0
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

-- Headbop puro no ícone (sem TweenSlop)
local bopActive = true
local bopClock = 0
local bopConn = RunService.RenderStepped:Connect(function(dt)
	if not bopActive or not icon or not icon.Parent then return end
	bopClock += math.min(dt, 0.05) * 7.5
	local bounce = math.abs(math.sin(bopClock)) * -4.0
	local tilt = math.sin(bopClock * 0.5) * 5.0
	icon.Rotation = tilt
	icon.Position = UDim2.new(0, iconBaseX, 0, iconBaseY + bounce)
end)

local function stopBop()
	bopActive = false
	if bopConn then
		pcall(function() bopConn:Disconnect() end)
		bopConn = nil
	end
end

local function closeLoading()
	stopBop()
	if loadGui and loadGui.Parent then
		pcall(function() loadGui:Destroy() end)
	end
end

local function showError(msg)
	stopBop()
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(220, 60, 90)
	status.TextColor3 = Color3.fromRGB(255, 130, 150)
	status.Text = tostring(msg)
	warn("[YuriHubV7 Loader] " .. tostring(msg))
end

-- Busca da hub
local src, usedPath, lastErr = nil, nil, "Falha ao baixar hub"
for i, path in ipairs(HUB_CANDIDATES) do
	status.Text = "Buscando " .. path .. "..."
	barFill.Size = UDim2.new(0.2 + (i * 0.12), 0, 1, 0)
	local candidate, err = fetchRaw(path)
	if candidate then
		src = candidate
		usedPath = path
		break
	end
	lastErr = err or lastErr
	task.wait(0.08)
end

if not src then
	showError(lastErr)
	return
end

local resolvedPrefix = usedPath:match("^(.-)core/hub%.lua$") or ""
local function fetchScoped(relPath)
	local clean = tostring(relPath or ""):gsub("^/+", "")
	if clean:sub(1, 4) == "src/" and resolvedPrefix ~= "" then
		local altSrc = fetchRaw(resolvedPrefix .. clean:sub(5))
		if altSrc then return altSrc end
	end
	return fetchRaw(clean)
end

barFill.Size = UDim2.new(0.85, 0, 1, 0)
status.Text = "Compilando " .. usedPath .. "..."

local fn, compileErr = compileSource(src, "@YuriHubV7_Reworked_Hub")
if not fn then
	showError("Sintaxe: " .. tostring(compileErr))
	return
end

barFill.Size = UDim2.new(1, 0, 1, 0)
task.wait(0.15)
closeLoading()

local ctx = {
	repoRaw = REPO_RAW,
	buildId = BUILD_ID,
	fetchRaw = fetchScoped,
}

local ok, runErr = pcall(fn, ctx)
if not ok then
	local errMsg = tostring(runErr)
	warn("[YuriHubV7 Loader] Runtime: " .. errMsg)

	local errGui = Instance.new("ScreenGui")
	errGui.Name = "YuriHubV7_LoadError"
	errGui.ResetOnSpawn = false
	errGui.DisplayOrder = 999
	errGui.Parent = playerGui

	local card = Instance.new("Frame")
	card.Size = UDim2.new(0, 440, 0, 120)
	card.Position = UDim2.new(0.5, -220, 0.5, -60)
	card.BackgroundColor3 = Color3.fromRGB(28, 12, 26)
	card.BorderSizePixel = 0
	card.Parent = errGui
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local st = Instance.new("UIStroke", card)
	st.Color = Color3.fromRGB(220, 60, 90)
	st.Thickness = 1.5

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 1, -20)
	lbl.Position = UDim2.new(0, 10, 0, 10)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(255, 175, 190)
	lbl.TextWrapped = true
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.Text = "Erro ao abrir hub (" .. tostring(usedPath) .. "):\n" .. errMsg
	lbl.Parent = card
end
