local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"

local REPO_RAW = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/"
local BUILD_ID = "v7-reworked-07"

-- U+200B = carácter invisível antes de "core"
local INVISIBLE_CORE = "src/\226\128\139core/"

local HUB_CANDIDATES = {
	INVISIBLE_CORE .. "hub.lua",
	"src/core/hub.lua",
	"core/hub.lua",
	"hub.lua",
}

local DEVICE_OPTIONS = {
	{ id = "Tablet", label = "Tablet", desc = "Ecrã grande touch + UI adaptada" },
	{ id = "Mobile", label = "Mobile (Celular)", desc = "Controlos touch compactos" },
	{ id = "PC", label = "PC", desc = "Teclado, rato e atalho F8" },
	{ id = "VR", label = "VR", desc = "Modo launcher VR (Meta Quest)" },
}

local player = Players.LocalPlayer
if not player then return end

local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 15)
if not playerGui then return end

local cancelled = false

local function httpGetDetailed(url)
	local ok, result = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not ok or type(result) ~= "string" then
		ok, result = pcall(function()
			return game:HttpGet(url)
		end)
	end
	if not ok then
		return nil, "HttpGet erro: " .. tostring(result)
	end
	if type(result) ~= "string" or #result < 15 then
		return nil, "Resposta vazia/curta"
	end
	result = result:gsub("\r\n", "\n")
	local head = result:sub(1, 220):lower()
	if head:find("<!doctype html", 1, true) or head:find("<html", 1, true) then
		return nil, "HTML/404 (caminho inexistente ou repo privado)"
	end
	if head:find("404: not found", 1, true) then
		return nil, "404 Not Found"
	end
	return result, nil
end

local function fetchRaw(path)
	if cancelled then return nil, "Cancelado" end
	local clean = tostring(path or ""):gsub("^/+", "")
	if clean == "" then return nil, "Caminho vazio" end

	local bases = {
		REPO_RAW,
		"https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/refs/heads/main/",
	}
	local lastReason = "Não foi possível descarregar: " .. clean

	for _, base in ipairs(bases) do
		local nonce = tostring(os.clock()):gsub("%.", "") .. "_" .. tostring(math.random(1000, 9999))
		local sep = path:find("?", 1, true) and "&" or "?"
		local src, reason = httpGetDetailed(base .. path .. sep .. "cb=" .. nonce)
		if src then return src, nil end

		src, reason = httpGetDetailed(base .. path)
		if src then return src, nil end
		lastReason = clean .. " -> " .. tostring(reason)
	end

	return nil, lastReason
end

local function compileSource(source, name)
	local fn, err = loadstring(source, name)
	if not fn then
		return nil, "Erro ao compilar " .. name .. ": " .. tostring(err)
	end
	return fn, nil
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

-- Tela inicial: "made by" (branco) e depois "giselecorreglian" (roxo) embaixo
local function showMadeBySplash()
	local oldSplash = playerGui:FindFirstChild("YuriHubSplash")
	if oldSplash then pcall(function() oldSplash:Destroy() end) end

	local splashGui = Instance.new("ScreenGui")
	splashGui.Name = "YuriHubSplash"
	splashGui.ResetOnSpawn = false
	splashGui.IgnoreGuiInset = true
	splashGui.DisplayOrder = 1000
	splashGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	splashGui.Parent = playerGui

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(12, 8, 18)
	bg.BackgroundTransparency = 0
	bg.BorderSizePixel = 0
	bg.Parent = splashGui

	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(440, 110)
	holder.Position = UDim2.new(0.5, -220, 0.5, -55)
	holder.BackgroundTransparency = 1
	holder.Parent = bg

	local madeByLbl = Instance.new("TextLabel")
	madeByLbl.Size = UDim2.new(1, 0, 0, 36)
	madeByLbl.Position = UDim2.fromOffset(0, 8)
	madeByLbl.BackgroundTransparency = 1
	madeByLbl.Text = "made by"
	madeByLbl.TextColor3 = Color3.fromRGB(255, 255, 255) -- branco
	madeByLbl.TextTransparency = 1
	madeByLbl.Font = Enum.Font.GothamBold
	madeByLbl.TextSize = 26
	madeByLbl.Parent = holder

	local authorLbl = Instance.new("TextLabel")
	authorLbl.Size = UDim2.new(1, 0, 0, 42)
	authorLbl.Position = UDim2.fromOffset(0, 56) -- logo embaixo
	authorLbl.BackgroundTransparency = 1
	authorLbl.Text = "giselecorreglian"
	authorLbl.TextColor3 = Color3.fromRGB(185, 105, 255) -- roxo
	authorLbl.TextTransparency = 1
	authorLbl.Font = Enum.Font.GothamBold
	authorLbl.TextSize = 30
	authorLbl.Parent = holder

	TweenService:Create(madeByLbl, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 0,
		Position = UDim2.fromOffset(0, 4),
	}):Play()

	task.wait(0.65)

	TweenService:Create(authorLbl, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 0,
		Position = UDim2.fromOffset(0, 44),
	}):Play()

	task.wait(1.35)

	local fadeOut1 = TweenService:Create(madeByLbl, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
	local fadeOut2 = TweenService:Create(authorLbl, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
	local fadeBg = TweenService:Create(bg, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
	fadeOut1:Play()
	fadeOut2:Play()
	fadeBg:Play()
	fadeBg.Completed:Wait()

	if splashGui and splashGui.Parent then
		pcall(function() splashGui:Destroy() end)
	end
end

showMadeBySplash()

local function createLoading()
	for _, name in ipairs({
		"YuriHubLoading",
		"LoadingScreenYuriHubV7",
		"DeviceSelectorYuriHubV7",
		"YuriHubV7_LoadError",
	}) do
		local old = playerGui:FindFirstChild(name)
		if old then pcall(function() old:Destroy() end) end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "YuriHubLoading"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(420, 186)
	frame.Position = UDim2.new(0.5, -210, 0.5, -93)
	frame.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(168, 85, 247)
	stroke.Thickness = 1.6
	stroke.Parent = frame

	local iconBaseX, iconBaseY = 16, 20
	local icon = Instance.new("ImageLabel")
	icon.Size = UDim2.fromOffset(72, 72)
	icon.Position = UDim2.fromOffset(iconBaseX, iconBaseY)
	icon.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
	icon.Image = ICON_ASSET_ID
	icon.ScaleType = Enum.ScaleType.Crop
	icon.BorderSizePixel = 0
	icon.Parent = frame
	Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

	local iconStroke = Instance.new("UIStroke")
	iconStroke.Color = Color3.fromRGB(216, 180, 254)
	iconStroke.Thickness = 1.6
	iconStroke.Parent = icon

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -146, 0, 24)
	title.Position = UDim2.fromOffset(98, 14)
	title.BackgroundTransparency = 1
	title.Text = "YURI HUB V7"
	title.TextColor3 = Color3.fromRGB(247, 238, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromOffset(86, 20)
	badge.Position = UDim2.new(1, -130, 0, 16)
	badge.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
	badge.Text = BUILD_ID
	badge.TextColor3 = Color3.fromRGB(216, 180, 254)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 10
	badge.Parent = frame
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(26, 26)
	closeBtn.Position = UDim2.new(1, -38, 0, 13)
	closeBtn.BackgroundColor3 = Color3.fromRGB(68, 32, 86)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(247, 238, 255)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.Parent = frame
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

	local credit = Instance.new("TextLabel")
	credit.Size = UDim2.new(1, -114, 0, 18)
	credit.Position = UDim2.fromOffset(98, 40)
	credit.BackgroundTransparency = 1
	credit.Text = "made by giselecorreglian"
	credit.TextColor3 = Color3.fromRGB(196, 181, 253)
	credit.Font = Enum.Font.GothamSemibold
	credit.TextSize = 12
	credit.TextXAlignment = Enum.TextXAlignment.Left
	credit.Parent = frame

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Size = UDim2.new(1, -114, 0, 44)
	status.Position = UDim2.fromOffset(98, 60)
	status.BackgroundTransparency = 1
	status.Text = "A preparar..."
	status.TextColor3 = Color3.fromRGB(216, 180, 254)
	status.Font = Enum.Font.Gotham
	status.TextSize = 11
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Parent = frame

	local metaLbl = Instance.new("TextLabel")
	metaLbl.Size = UDim2.new(1, -32, 0, 18)
	metaLbl.Position = UDim2.new(0, 16, 1, -56)
	metaLbl.BackgroundTransparency = 1
	metaLbl.Text = "Tempo: 0.0s  •  Etapa: Loading"
	metaLbl.TextColor3 = Color3.fromRGB(165, 140, 205)
	metaLbl.Font = Enum.Font.Code
	metaLbl.TextSize = 11
	metaLbl.TextXAlignment = Enum.TextXAlignment.Left
	metaLbl.Parent = frame

	local pctLbl = Instance.new("TextLabel")
	pctLbl.Size = UDim2.fromOffset(60, 18)
	pctLbl.Position = UDim2.new(1, -76, 1, -56)
	pctLbl.BackgroundTransparency = 1
	pctLbl.Text = "0%"
	pctLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
	pctLbl.Font = Enum.Font.GothamBold
	pctLbl.TextSize = 11
	pctLbl.TextXAlignment = Enum.TextXAlignment.Right
	pctLbl.Parent = frame

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -32, 0, 10)
	barBg.Position = UDim2.new(0, 16, 1, -30)
	barBg.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
	barBg.BorderSizePixel = 0
	barBg.Parent = frame
	Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.new(0.05, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

	-- Headbop puro (sem TweenSlop)
	local bopActive = true
	local bopClock = 0
	local startClock = os.clock()
	local bopConn = RunService.RenderStepped:Connect(function(dt)
		if not bopActive or not icon or not icon.Parent then return end
		bopClock += math.min(dt, 0.05) * 7.5
		local bounce = math.abs(math.sin(bopClock)) * -4.0
		local tilt = math.sin(bopClock * 0.5) * 5.0
		icon.Rotation = tilt
		icon.Position = UDim2.fromOffset(iconBaseX, iconBaseY + bounce)
		metaLbl.Text = string.format("Tempo: %.1fs  •  Etapa: Loading", os.clock() - startClock)
	end)

	local function stopBop()
		bopActive = false
		if bopConn then
			pcall(function() bopConn:Disconnect() end)
			bopConn = nil
		end
	end

	closeBtn.MouseButton1Click:Connect(function()
		cancelled = true
		stopBop()
		if gui and gui.Parent then pcall(function() gui:Destroy() end) end
	end)

	return gui, status, barFill, pctLbl, frame, stopBop
end

local loadingGui, statusLabel, barFill, pctLbl, panelFrame, stopBop = createLoading()

local function setStatus(message, progress)
	if statusLabel and statusLabel.Parent then
		statusLabel.Text = tostring(message)
	end
	if type(progress) == "number" and barFill and pctLbl then
		local clamped = math.clamp(progress, 0, 1)
		barFill.Size = UDim2.new(clamped, 0, 1, 0)
		pctLbl.Text = tostring(math.floor(clamped * 100)) .. "%"
	end
end

local function closeLoading()
	stopBop()
	if loadingGui and loadingGui.Parent then
		pcall(function() loadingGui:Destroy() end)
	end
end

local function showError(message)
	stopBop()
	if barFill then barFill.BackgroundColor3 = Color3.fromRGB(220, 60, 90) end
	if statusLabel then statusLabel.TextColor3 = Color3.fromRGB(255, 130, 150) end
	setStatus("Erro ao abrir a Yuri Hub: " .. tostring(message), 1)
	warn("[YURI HUB] " .. tostring(message))

	if panelFrame and not panelFrame:FindFirstChild("RetryBtn") then
		local retryBtn = Instance.new("TextButton")
		retryBtn.Name = "RetryBtn"
		retryBtn.Size = UDim2.fromOffset(110, 24)
		retryBtn.Position = UDim2.new(1, -126, 1, -84)
		retryBtn.BackgroundColor3 = Color3.fromRGB(124, 58, 237)
		retryBtn.Text = "Tentar dnv"
		retryBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		retryBtn.Font = Enum.Font.GothamBold
		retryBtn.TextSize = 11
		retryBtn.Parent = panelFrame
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

local function promptDeviceSelection()
	local suggested = autoSuggestDevice()
	local pickerGui = Instance.new("ScreenGui")
	pickerGui.Name = "DeviceSelectorYuriHubV7"
	pickerGui.ResetOnSpawn = false
	pickerGui.IgnoreGuiInset = true
	pickerGui.DisplayOrder = 999
	pickerGui.Parent = playerGui

	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(420, 310)
	box.Position = UDim2.new(0.5, -210, 0.5, -155)
	box.BackgroundColor3 = Color3.fromRGB(18, 11, 28)
	box.BorderSizePixel = 0
	box.Parent = pickerGui
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)

	local boxStroke = Instance.new("UIStroke")
	boxStroke.Color = Color3.fromRGB(168, 85, 247)
	boxStroke.Thickness = 1.6
	boxStroke.Parent = box

	local pTitle = Instance.new("TextLabel")
	pTitle.Size = UDim2.new(1, -24, 0, 28)
	pTitle.Position = UDim2.fromOffset(12, 12)
	pTitle.BackgroundTransparency = 1
	pTitle.Text = "Selecione o seu dispositivo"
	pTitle.TextColor3 = Color3.fromRGB(247, 238, 255)
	pTitle.Font = Enum.Font.GothamBold
	pTitle.TextSize = 18
	pTitle.TextXAlignment = Enum.TextXAlignment.Left
	pTitle.Parent = box

	local pSub = Instance.new("TextLabel")
	pSub.Size = UDim2.new(1, -24, 0, 20)
	pSub.Position = UDim2.fromOffset(12, 38)
	pSub.BackgroundTransparency = 1
	pSub.Text = "Sugestão automática: " .. suggested .. "  •  made by giselecorreglian"
	pSub.TextColor3 = Color3.fromRGB(196, 181, 253)
	pSub.Font = Enum.Font.Gotham
	pSub.TextSize = 12
	pSub.TextXAlignment = Enum.TextXAlignment.Left
	pSub.Parent = box

	local grid = Instance.new("Frame")
	grid.Size = UDim2.new(1, -24, 1, -76)
	grid.Position = UDim2.fromOffset(12, 64)
	grid.BackgroundTransparency = 1
	grid.Parent = box

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -6, 0.5, -6)
	layout.CellPadding = UDim2.fromOffset(12, 12)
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

		local bStroke = Instance.new("UIStroke")
		bStroke.Color = (opt.id == suggested) and Color3.fromRGB(216, 180, 254) or Color3.fromRGB(124, 58, 237)
		bStroke.Thickness = (opt.id == suggested) and 1.6 or 1
		bStroke.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -14, 0, 26)
		lbl.Position = UDim2.fromOffset(7, 14)
		lbl.BackgroundTransparency = 1
		lbl.Text = opt.label
		lbl.TextColor3 = Color3.fromRGB(247, 238, 255)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 15
		lbl.Parent = btn

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -14, 0, 38)
		desc.Position = UDim2.fromOffset(7, 42)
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

local selectedPath
local hubSource
local lastErr = "Não foi encontrado hub.lua. Verifica o caminho no GitHub."

setStatus("A procurar hub.lua...", 0.15)

for i, path in ipairs(HUB_CANDIDATES) do
	if cancelled then return end
	setStatus("A procurar " .. path .. "...", 0.2 + (i * 0.12))
	local source, err = fetchRaw(path)
	if source then
		selectedPath = path
		hubSource = source
		break
	end
	if err then lastErr = err end
end

if cancelled then return end
if not hubSource then
	showError(lastErr)
	return
end

setStatus("A carregar a interface...", 0.82)

local hubFunction, compileError = compileSource(hubSource, selectedPath)
if not hubFunction then
	showError(compileError)
	return
end

setStatus("Carregamento concluído", 1)
task.wait(0.15)
closeLoading()

local selectedDevice = promptDeviceSelection()
if not selectedDevice then return end

local resolvedPrefix = selectedPath:match("^(.-)core/hub%.lua$") or ""

local function fetchScoped(path)
	local clean = tostring(path):gsub("^/+", "")

	if clean:sub(1, 4) == "src/" and resolvedPrefix ~= "" then
		local alternate = resolvedPrefix .. clean:sub(5)
		local source = fetchRaw(alternate)
		if source then return source end
	end

	return fetchRaw(clean)
end

closeLoading()

local success, err = pcall(function()
	hubFunction({
		repoRaw = REPO_RAW,
		buildId = BUILD_ID,
		fetchRaw = fetchScoped,
		device = selectedDevice,
		isVR = selectedDevice == "VR",
	})
end)

if not success then
	warn("[YURI HUB] Erro ao iniciar: " .. tostring(err))
end
