local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
if not player then return end

local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 15)
if not playerGui then return end

local REPO_RAW = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/"
local BUILD_ID = "v7-reworked-04"
local ICON_ASSET_ID = "rbxassetid://81069588413317"

local HUB_CANDIDATES = {
	"src/core/hub.lua",
	"scr/core/hub.lua",
	"core/hub.lua",
	"hub.lua",
}

local DEVICE_OPTIONS = {
	{ id = "Tablet", label = "Tablet", desc = "Ecrã grande touch + UI adaptada" },
	{ id = "Mobile", label = "Mobile (Celular)", desc = "Controlos touch compactos" },
	{ id = "PC", label = "PC", desc = "Teclado, rato e atalho F8" },
	{ id = "VR", label = "VR", desc = "Modo launcher VR (Meta Quest)" },
}

for _, name in ipairs({
	"YuriHubV6",
	"YuriHubV7",
	"YuriHubV7_Reworked",
	"YuriHubV7_LoadError",
	"LoadingScreenYuriHubV7",
	"DeviceSelectorYuriHubV7",
}) do
	local old = playerGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
end

local cancelled = false

local function httpGetDetailed(url)
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not ok or type(body) ~= "string" then
		ok, body = pcall(function()
			return game:HttpGet(url)
		end)
	end
	if not ok then
		return nil, "HttpGet erro: " .. tostring(body)
	end
	if type(body) ~= "string" or #body < 15 then
		return nil, "Resposta vazia/curta"
	end
	body = body:gsub("\r\n", "\n")
	local head = body:sub(1, 220):lower()
	if head:find("<!doctype html", 1, true) or head:find("<html", 1, true) then
		return nil, "HTML/404 (caminho inexistente ou repo privado)"
	end
	if head:find("404: not found", 1, true) then
		return nil, "404 Not Found"
	end
	return body, nil
end

local function fetchRaw(path)
	if cancelled then return nil, "Cancelado" end
	local clean = tostring(path or ""):gsub("^/+", "")
	if clean == "" then return nil, "Caminho vazio" end

	local bases = {
		REPO_RAW,
		"https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/refs/heads/main/",
	}
	local lastReason = "Falha ao baixar " .. clean

	for _, base in ipairs(bases) do
		local nonce = tostring(os.clock()):gsub("%.", "") .. "_" .. tostring(math.random(1000, 9999))
		local sep = clean:find("?", 1, true) and "&" or "?"
		local src, reason = httpGetDetailed(base .. clean .. sep .. "cb=" .. nonce)
		if src then return src, nil end

		src, reason = httpGetDetailed(base .. clean)
		if src then return src, nil end
		lastReason = clean .. " -> " .. tostring(reason)
	end

	return nil, lastReason
end

local function compileSource(src, chunkName)
	local loaderFn = (type(loadstring) == "function" and loadstring) or (type(load) == "function" and load)
	if not loaderFn then
		return nil, "Executor sem loadstring/load"
	end
	local ok, fnOrErr = pcall(loaderFn, src, chunkName)
	if not ok or type(fnOrErr) ~= "function" then
		return nil, tostring(fnOrErr)
	end
	return fnOrErr, nil
end

local function autoSuggestDevice()
	local vrServiceOk, vrEnabled = pcall(function()
		return game:GetService("VRService").VREnabled
	end)
	if vrServiceOk and vrEnabled then return "VR" end
	if GuiService:IsTenFootInterface() then return "PC" end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		local diag = math.sqrt(vp.X * vp.X + vp.Y * vp.Y)
		return (diag >= 1350 and math.min(vp.X, vp.Y) >= 700) and "Tablet" or "Mobile"
	end
	return "PC"
end

-- 1. UI de carregamento
local loadGui = Instance.new("ScreenGui")
loadGui.Name = "LoadingScreenYuriHubV7"
loadGui.ResetOnSpawn = false
loadGui.IgnoreGuiInset = true
loadGui.DisplayOrder = 999
loadGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
loadGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 420, 0, 186)
panel.Position = UDim2.new(0.5, -210, 0.5, -93)
panel.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
panel.BorderSizePixel = 0
panel.Parent = loadGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)

local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 1.6

local iconBaseX, iconBaseY = 16, 20
local icon = Instance.new("ImageLabel")
icon.Size = UDim2.new(0, 72, 0, 72)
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
title.Size = UDim2.new(1, -146, 0, 24)
title.Position = UDim2.new(0, 98, 0, 14)
title.BackgroundTransparency = 1
title.Text = "Yuri Hub v7 Reworked"
title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local badge = Instance.new("TextLabel")
badge.Size = UDim2.new(0, 86, 0, 20)
badge.Position = UDim2.new(1, -130, 0, 16)
badge.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
badge.Text = BUILD_ID
badge.TextColor3 = Color3.fromRGB(216, 180, 254)
badge.Font = Enum.Font.GothamBold
badge.TextSize = 10
badge.Parent = panel
Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -38, 0, 13)
closeBtn.BackgroundColor3 = Color3.fromRGB(68, 32, 86)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(247, 238, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.Parent = panel
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, -114, 0, 18)
credit.Position = UDim2.new(0, 98, 0, 40)
credit.BackgroundTransparency = 1
credit.Text = "made by giselecorreglian"
credit.TextColor3 = Color3.fromRGB(196, 181, 253)
credit.Font = Enum.Font.GothamSemibold
credit.TextSize = 12
credit.TextXAlignment = Enum.TextXAlignment.Left
credit.Parent = panel

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -114, 0, 44)
status.Position = UDim2.new(0, 98, 0, 60)
status.BackgroundTransparency = 1
status.Text = "A iniciar..."
status.TextColor3 = Color3.fromRGB(216, 180, 254)
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local metaLbl = Instance.new("TextLabel")
metaLbl.Size = UDim2.new(1, -32, 0, 18)
metaLbl.Position = UDim2.new(0, 16, 1, -56)
metaLbl.BackgroundTransparency = 1
metaLbl.Text = "Tempo: 0.0s  •  Etapa: Loading"
metaLbl.TextColor3 = Color3.fromRGB(165, 140, 205)
metaLbl.Font = Enum.Font.Code
metaLbl.TextSize = 11
metaLbl.TextXAlignment = Enum.TextXAlignment.Left
metaLbl.Parent = panel

local pctLbl = Instance.new("TextLabel")
pctLbl.Size = UDim2.new(0, 60, 0, 18)
pctLbl.Position = UDim2.new(1, -76, 1, -56)
pctLbl.BackgroundTransparency = 1
pctLbl.Text = "0%"
pctLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
pctLbl.Font = Enum.Font.GothamBold
pctLbl.TextSize = 11
pctLbl.TextXAlignment = Enum.TextXAlignment.Right
pctLbl.Parent = panel

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -32, 0, 10)
barBg.Position = UDim2.new(0, 16, 1, -30)
barBg.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
barBg.BorderSizePixel = 0
barBg.Parent = panel
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0.05, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
barFill.BorderSizePixel = 0
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

local function setProgress(ratio, text)
	local clamped = math.clamp(ratio, 0, 1)
	barFill.Size = UDim2.new(clamped, 0, 1, 0)
	pctLbl.Text = tostring(math.floor(clamped * 100)) .. "%"
	if text then status.Text = text end
end

local bopActive = true
local bopClock = 0
local startClock = os.clock()
local bopConn = RunService.RenderStepped:Connect(function(dt)
	if not bopActive or not icon or not icon.Parent then return end
	local step = math.min(dt, 0.05)
	bopClock += step * 7.5
	local bounce = math.abs(math.sin(bopClock)) * -4.0
	local tilt = math.sin(bopClock * 0.5) * 5.0
	icon.Rotation = tilt
	icon.Position = UDim2.new(0, iconBaseX, 0, iconBaseY + bounce)
	metaLbl.Text = string.format("Tempo: %.1fs  •  Etapa: Loading", os.clock() - startClock)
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

closeBtn.MouseButton1Click:Connect(function()
	cancelled = true
	closeLoading()
end)

local function showError(msg)
	stopBop()
	barFill.BackgroundColor3 = Color3.fromRGB(220, 60, 90)
	status.TextColor3 = Color3.fromRGB(255, 130, 150)
	setProgress(1, tostring(msg))
	warn("[YuriHubV7 Loader] " .. tostring(msg))

	local retryBtn = panel:FindFirstChild("RetryBtn")
	if not retryBtn then
		retryBtn = Instance.new("TextButton")
		retryBtn.Name = "RetryBtn"
		retryBtn.Size = UDim2.new(0, 110, 0, 24)
		retryBtn.Position = UDim2.new(1, -126, 1, -84)
		retryBtn.BackgroundColor3 = Color3.fromRGB(124, 58, 237)
		retryBtn.Text = "Tentar dnv"
		retryBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		retryBtn.Font = Enum.Font.GothamBold
		retryBtn.TextSize = 11
		retryBtn.Parent = panel
		Instance.new("UICorner", retryBtn).CornerRadius = UDim.new(0, 6)
		retryBtn.MouseButton1Click:Connect(function()
			closeLoading()
			local srcRetry = httpGetDetailed(REPO_RAW .. "loader.lua?cb=" .. tostring(os.time()))
			if srcRetry then
				local fnRetry = loadstring(srcRetry, "@loader_retry")
				if type(fnRetry) == "function" then pcall(fnRetry) end
			end
		end)
	end
end

-- Busca e compilação da hub antes de abrir o seletor
local src, usedPath, lastErr = nil, nil, "Falha ao baixar hub"
for i, path in ipairs(HUB_CANDIDATES) do
	if cancelled then return end
	setProgress(0.15 + (i * 0.12), "A procurar " .. path .. "...")
	local candidate, err = fetchRaw(path)
	if candidate then
		src = candidate
		usedPath = path
		break
	end
	lastErr = err or lastErr
	task.wait(0.06)
end

if cancelled then return end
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

setProgress(0.84, "A compilar " .. usedPath .. "...")
local fn, compileErr = compileSource(src, "@YuriHubV7_Reworked_Hub")
if not fn then
	showError("Sintaxe: " .. tostring(compileErr))
	return
end

setProgress(1, "Carregamento concluído")
task.wait(0.15)
closeLoading()

-- 2. Seletor de dispositivo
local function promptDeviceSelection()
	local suggested = autoSuggestDevice()
	local pickerGui = Instance.new("ScreenGui")
	pickerGui.Name = "DeviceSelectorYuriHubV7"
	pickerGui.ResetOnSpawn = false
	pickerGui.IgnoreGuiInset = true
	pickerGui.DisplayOrder = 999
	pickerGui.Parent = playerGui

	local box = Instance.new("Frame")
	box.Size = UDim2.new(0, 420, 0, 310)
	box.Position = UDim2.new(0.5, -210, 0.5, -155)
	box.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
	box.BorderSizePixel = 0
	box.Parent = pickerGui
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)

	local boxStroke = Instance.new("UIStroke", box)
	boxStroke.Color = Color3.fromRGB(168, 85, 247)
	boxStroke.Thickness = 1.6

	local pTitle = Instance.new("TextLabel")
	pTitle.Size = UDim2.new(1, -24, 0, 28)
	pTitle.Position = UDim2.new(0, 12, 0, 12)
	pTitle.BackgroundTransparency = 1
	pTitle.Text = "Selecione o seu dispositivo"
	pTitle.TextColor3 = Color3.fromRGB(247, 238, 255)
	pTitle.Font = Enum.Font.GothamBold
	pTitle.TextSize = 18
	pTitle.TextXAlignment = Enum.TextXAlignment.Left
	pTitle.Parent = box

	local pSub = Instance.new("TextLabel")
	pSub.Size = UDim2.new(1, -24, 0, 20)
	pSub.Position = UDim2.new(0, 12, 0, 38)
	pSub.BackgroundTransparency = 1
	pSub.Text = "Sugestão automática: " .. suggested .. "  •  VR pronto para o seu launcher"
	pSub.TextColor3 = Color3.fromRGB(196, 181, 253)
	pSub.Font = Enum.Font.Gotham
	pSub.TextSize = 12
	pSub.TextXAlignment = Enum.TextXAlignment.Left
	pSub.Parent = box

	local grid = Instance.new("Frame")
	grid.Size = UDim2.new(1, -24, 1, -76)
	grid.Position = UDim2.new(0, 12, 0, 64)
	grid.BackgroundTransparency = 1
	grid.Parent = box

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -6, 0.5, -6)
	layout.CellPadding = UDim2.new(0, 12, 0, 12)
	layout.Parent = grid

	local chosen = nil
	local done = false

	for _, opt in ipairs(DEVICE_OPTIONS) do
		local btn = Instance.new("TextButton")
		btn.BackgroundColor3 = (opt.id == suggested) and Color3.fromRGB(64, 34, 102) or Color3.fromRGB(36, 22, 54)
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.Parent = grid
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

		local bStroke = Instance.new("UIStroke", btn)
		bStroke.Color = (opt.id == suggested) and Color3.fromRGB(216, 180, 254) or Color3.fromRGB(124, 58, 237)
		bStroke.Thickness = (opt.id == suggested) and 1.6 or 1

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -14, 0, 26)
		lbl.Position = UDim2.new(0, 7, 0, 14)
		lbl.BackgroundTransparency = 1
		lbl.Text = opt.label
		lbl.TextColor3 = Color3.fromRGB(247, 238, 255)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 15
		lbl.Parent = btn

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -14, 0, 38)
		desc.Position = UDim2.new(0, 7, 0, 42)
		desc.BackgroundTransparency = 1
		desc.Text = opt.desc
		desc.TextColor3 = Color3.fromRGB(205, 182, 235)
		desc.Font = Enum.Font.Gotham
		desc.TextSize = 11
		desc.TextWrapped = true
		desc.Parent = btn

		btn.MouseButton1Click:Connect(function()
			chosen = opt.id
			done = true
		end)
	end

	while not done and pickerGui.Parent do
		task.wait(0.05)
	end

	if pickerGui and pickerGui.Parent then
		pcall(function() pickerGui:Destroy() end)
	end
	return chosen
end

local selectedDevice = promptDeviceSelection()
if not selectedDevice then return end

-- 3. Abrir hub com o dispositivo escolhido
local ok, runErr = pcall(fn, {
	repoRaw = REPO_RAW,
	buildId = BUILD_ID,
	fetchRaw = fetchScoped,
	device = selectedDevice,
	isVR = (selectedDevice == "VR"),
})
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
