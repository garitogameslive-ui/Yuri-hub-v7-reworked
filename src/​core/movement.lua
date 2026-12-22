local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Movement = {
	flyEnabled = false,
	flySpeed = 65,
	flyConn = nil,
	flyBV = nil,
	flyBG = nil,
}

function Movement.setFly(on, speed)
	if speed then Movement.flySpeed = tonumber(speed) or Movement.flySpeed end
	Movement.flyEnabled = (on == true)

	if Movement.flyConn then Movement.flyConn:Disconnect(); Movement.flyConn = nil end
	if Movement.flyBV then pcall(function() Movement.flyBV:Destroy() end); Movement.flyBV = nil end
	if Movement.flyBG then pcall(function() Movement.flyBG:Destroy() end); Movement.flyBG = nil end

	local char = player and player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if not Movement.flyEnabled then
		if hum then hum.PlatformStand = false end
		return
	end
	if not root or not hum then return end

	hum.PlatformStand = true
	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	Movement.flyBV = bv

	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
	bg.P = 3000
	bg.CFrame = root.CFrame
	bg.Parent = root
	Movement.flyBG = bg

	Movement.flyConn = RunService.RenderStepped:Connect(function()
		if not Movement.flyEnabled or not root.Parent then
			Movement.setFly(false)
			return
		end
		local cam = workspace.CurrentCamera
		local dir = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
		if hum.MoveDirection.Magnitude > 0 and dir.Magnitude == 0 then
			dir = cam.CFrame:VectorToWorldSpace(Vector3.new(hum.MoveDirection.X, 0, -hum.MoveDirection.Z))
		end
		bv.Velocity = (dir.Magnitude > 0 and dir.Unit * Movement.flySpeed or Vector3.zero)
		bg.CFrame = cam.CFrame
	end)
end

function Movement.fling(query, notifyFn)
	local q = string.lower(tostring(query or ""))
	local target = nil
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			if q == "" or string.find(string.lower(plr.Name), q, 1, true) or string.find(string.lower(plr.DisplayName), q, 1, true) then
				target = plr
				break
			end
		end
	end
	if not target or not target.Character then
		if notifyFn then notifyFn("Alvo nao encontrado.") end
		return
	end
	local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
	local myRoot = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not tRoot or not myRoot then return end

	local oldCF = myRoot.CFrame
	local bav = Instance.new("BodyAngularVelocity")
	bav.AngularVelocity = Vector3.new(0, 9999, 0)
	bav.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	bav.Parent = myRoot

	for _ = 1, 14 do
		if not tRoot.Parent or not myRoot.Parent then break end
		myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, -1.2)
		myRoot.AssemblyLinearVelocity = (tRoot.Position - myRoot.Position).Unit * 140 + Vector3.new(0, 95, 0)
		task.wait(0.03)
	end
	pcall(function() bav:Destroy() end)
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.CFrame = oldCF + Vector3.new(0, 3, 0)
	if notifyFn then notifyFn("Fling aplicado em " .. target.DisplayName) end
end

return Movement
