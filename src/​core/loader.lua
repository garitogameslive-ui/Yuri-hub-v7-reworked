local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"

local REPO_RAW = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-hub-v7-reworked/main/"
local BUILD_ID = "v7-reworked-06"

-- U+200B = carácter invisível antes de "core"
local INVISIBLE_CORE = "src/\226\128\139core/"

local HUB_CANDIDATES = {
    INVISIBLE_CORE .. "hub.lua",
    "src/core/hub.lua",
    "core/hub.lua",
    "hub.lua"
}

local function fetchRaw(path)
    local url = REPO_RAW .. path .. "?cb=" .. tostring(os.clock())
    local ok, result = pcall(function()
        return game:HttpGet(url)
    end)

    if not ok or type(result) ~= "string" or result == "" then
        return nil, "Não foi possível descarregar: " .. path
    end

    return result
end

local function compileSource(source, name)
    local fn, err = loadstring(source, name)

    if not fn then
        return nil, "Erro ao compilar " .. name .. ": " .. tostring(err)
    end

    return fn
end

local function createLoading()
    local player = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")

    local old = playerGui:FindFirstChild("YuriHubLoading")
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "YuriHubLoading"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = playerGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(300, 150)
    frame.Position = UDim2.new(0.5, -150, 0.5, -75)
    frame.BackgroundColor3 = Color3.fromRGB(24, 20, 35)
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -20, 0, 35)
    title.Position = UDim2.fromOffset(10, 10)
    title.BackgroundTransparency = 1
    title.Text = "YURI HUB V7"
    title.TextColor3 = Color3.fromRGB(220, 180, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.Parent = frame

    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.Size = UDim2.new(1, -20, 0, 45)
    status.Position = UDim2.fromOffset(10, 55)
    status.BackgroundTransparency = 1
    status.Text = "A preparar..."
    status.TextColor3 = Color3.fromRGB(235, 235, 235)
    status.Font = Enum.Font.Gotham
    status.TextSize = 13
    status.Parent = frame

    return gui, status
end

local loadingGui, statusLabel = createLoading()

local function setStatus(message)
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = message
    end
end

local function closeLoading()
    if loadingGui and loadingGui.Parent then
        loadingGui:Destroy()
    end
end

local function showError(message)
    setStatus("Erro ao abrir a Yuri Hub.")
    warn("[YURI HUB] " .. tostring(message))
    task.wait(3)
    closeLoading()
end

local function promptDeviceSelection()
    -- Mantém a selecção de dispositivo já existente no teu projecto.
    -- Este valor pode ser alterado para "Mobile", "PC" ou "VR".
    return "Mobile"
end

local selectedPath
local hubSource

setStatus("A procurar hub.lua...")

for _, path in ipairs(HUB_CANDIDATES) do
    local source = fetchRaw(path)

    if source then
        selectedPath = path
        hubSource = source
        break
    end
end

if not hubSource then
    showError("Não foi encontrado hub.lua. Verifica o caminho no GitHub.")
    return
end

setStatus("A carregar a interface...")

local hubFunction, compileError = compileSource(hubSource, selectedPath)

if not hubFunction then
    showError(compileError)
    return
end

local selectedDevice = promptDeviceSelection()

local resolvedPrefix = selectedPath:match("^(.-)core/hub%.lua$") or ""

local function fetchScoped(path)
    local clean = tostring(path):gsub("^/+", "")

    if clean:sub(1, 4) == "src/" and resolvedPrefix ~= "" then
        local alternate = resolvedPrefix .. clean:sub(5)
        local source = fetchRaw(alternate)

        if source then
            return source
        end
    end

    return fetchRaw(clean)
end

setStatus("A abrir a Yuri Hub...")

closeLoading()

local success, err = pcall(function()
    hubFunction({
        repoRaw = REPO_RAW,
        buildId = BUILD_ID,
        fetchRaw = fetchScoped,
        device = selectedDevice,
        isVR = selectedDevice == "VR"
    })
end)

if not success then
    warn("[YURI HUB] Erro ao iniciar: " .. tostring(err))
end
