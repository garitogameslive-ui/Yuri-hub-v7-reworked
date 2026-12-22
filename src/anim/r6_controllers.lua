local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer

local R6Controllers = {}

local function getCharacterParts()
	local char = player and player.Character
	if not char then return nil, nil, nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local torso = char:FindFirstChild("Torso")
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, torso, root, hum
end

local function triggerWave()
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channels = TextChatService:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general and general.SendAsync then
				general:SendAsync("/e wave")
				return
			end
		end
		if player then
			player:Chat("/e wave")
		end
	end)
end

function R6Controllers.create(opts)
	opts = type(opts) == "table" and opts or {}
	local floorSpan = tonumber(opts.floorSpan) or 2048
	local floorThickness = tonumber(opts.floorThickness) or 0.8
	local tweenSpeed = tonumber(opts.tweenSpeed) or 5.0
	local headbopSpeed = tonumber(opts.headbopSpeed) or 7.5
	local headbopAngle = tonumber(opts.headbopAngle) or 18

	local state = {
		tweenSlop = false,
		headbop = false,
		cartoonFloor = false,
		cartoonAnim = false,
		floorPart = nil,
		tweenConn = nil,
		headbopConn = nil,
		cartoonConn = nil,
		baseJoints = {},
		neckJoint = nil,
		neckBaseC0 = nil,
		charConn = nil,
		destroyed = false,
	}

	local function clearFloor()
		if state.floorPart and state.floorPart.Parent then
			pcall(function() state.floorPart:Destroy() end)
		end
		state.floorPart = nil
	end

	local function stopTweenSlop()
		if state.tweenConn then
			pcall(function() state.tweenConn:Disconnect() end)
			state.tweenConn = nil
		end
		for _, entry in pairs(state.baseJoints) do
			if entry.joint and entry.joint.Parent and entry.baseC0 then
				pcall(function() entry.joint.C0 = entry.baseC0 end)
			end
		end
		table.clear(state.baseJoints)
	end

	local function startTweenSlop()
		stopTweenSlop()
		local _, torso = getCharacterParts()
		if not torso then return end

		for _, name in ipairs({ "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }) do
			local joint = torso:FindFirstChild(name)
			if joint and joint:IsA("Motor6D") then
				state.baseJoints[name] = { joint = joint, baseC0 = joint.C0 }
			end
		end

		local t = 0
		state.tweenConn = RunService.RenderStepped:Connect(function(dt)
			if state.destroyed or not state.tweenSlop then return end
			t += dt * tweenSpeed
			local s, c = math.sin(t), math.cos(t)

			local neck = state.baseJoints["Neck"]
			if neck and neck.joint.Parent then
				neck.joint.C0 = neck.baseC0 * CFrame.Angles(math.rad(10 * s), math.rad(12 * c), 0)
			end
			local rSh = state.baseJoints["Right Shoulder"]
			if rSh and rSh.joint.Parent then
				rSh.joint.C0 = rSh.baseC0 * CFrame.Angles(math.rad(-25 * s), 0, math.rad(15 * c))
			end
			local lSh = state.baseJoints["Left Shoulder"]
			if lSh and lSh.joint.Parent then
				lSh.joint.C0 = lSh.baseC0 * CFrame.Angles(math.rad(25 * s), 0, math.rad(-15 * c))
			end
			local rHip = state.baseJoints["Right Hip"]
			if rHip and rHip.joint.Parent then
				rHip.joint.C0 = rHip.baseC0 * CFrame.Angles(math.rad(12 * c), 0, 0)
			end
			local lHip = state.baseJoints["Left Hip"]
			if lHip and lHip.joint.Parent then
				lHip.joint.C0 = lHip.baseC0 * CFrame.Angles(math.rad(-12 * c), 0, 0)
			end
		end)
	end

	local function stopHeadbop()
		if state.headbopConn then
			pcall(function() state.headbopConn:Disconnect() end)
			state.headbopConn = nil
		end
		if state.neckJoint and state.neckJoint.Parent and state.neckBaseC0 then
			pcall(function() state.neckJoint.C0 = state.neckBaseC0 end)
		end
		state.neckJoint = nil
		state.neckBaseC0 = nil
	end

	local function startHeadbop()
		stopHeadbop()
		local _, torso = getCharacterParts()
		local neck = torso and torso:FindFirstChild("Neck")
		if not neck or not neck:IsA("Motor6D") then return end

		state.neckJoint = neck
		state.neckBaseC0 = neck.C0
		local t = 0
		state.headbopConn = RunService.RenderStepped:Connect(function(dt)
			if state.destroyed or not state.headbop then return end
			if not state.neckJoint or not state.neckJoint.Parent then
				stopHeadbop()
				return
			end
			t += dt * headbopSpeed
			state.neckJoint.C0 = state.neckBaseC0 * CFrame.Angles(
				math.rad(headbopAngle * math.sin(t)),
				0,
				math.rad((headbopAngle * 0.25) * math.cos(t * 0.5))
			)
		end)
	end

	local function stopCartoonAnim()
		if state.cartoonConn then
			pcall(function() state.cartoonConn:Disconnect() end)
			state.cartoonConn = nil
		end
	end

	local function startCartoonAnim()
		stopCartoonAnim()
		local t = 0
		state.cartoonConn = RunService.RenderStepped:Connect(function(dt)
			if state.destroyed or not state.cartoonAnim then return end
			local _, torso = getCharacterParts()
			if not torso then return end
			t += dt * 10
			local rSh = torso:FindFirstChild("Right Shoulder")
			local lSh = torso:FindFirstChild("Left Shoulder")
			if rSh then
				rSh.Transform = CFrame.Angles(math.rad(-20 + math.sin(t) * 22), 0, math.rad(15))
			end
			if lSh then
				lSh.Transform = CFrame.Angles(math.rad(-20 + math.cos(t) * 22), 0, math.rad(-15))
			end
		end)
	end

	local function buildCartoonFloor()
		clearFloor()
		local _, _, root = getCharacterParts()
		if not root then return end
		local part = Instance.new("Part")
		part.Name = "YuriHub_CartoonAirFloor"
		part.Size = Vector3.new(floorSpan, floorThickness, floorSpan)
		part.Anchored = true
		part.Transparency = 1
		part.CanCollide = true
		part.CFrame = CFrame.new(root.Position.X, root.Position.Y - 3.3, root.Position.Z)
		part.Parent = workspace
		state.floorPart = part
	end

	if player then
		state.charConn = player.CharacterAdded:Connect(function()
			task.wait(0.25)
			if state.destroyed then return end
			if state.tweenSlop then startTweenSlop() end
			if state.headbop then startHeadbop() end
			if state.cartoonAnim then startCartoonAnim() end
			if state.cartoonFloor then buildCartoonFloor() end
		end)
	end

	local controller = {}

	function controller.setTweenSlop(on)
		state.tweenSlop = (on == true)
		if state.tweenSlop then startTweenSlop() else stopTweenSlop() end
	end

	function controller.setHeadbop(on)
		state.headbop = (on == true)
		if state.headbop then startHeadbop() else stopHeadbop() end
	end

	function controller.setCartoonFloor(on)
		state.cartoonFloor = (on == true)
		if state.cartoonFloor then buildCartoonFloor() else clearFloor() end
	end

	function controller.setCartoonAnim(on)
		state.cartoonAnim = (on == true)
		if state.cartoonAnim then startCartoonAnim() else stopCartoonAnim() end
	end

	function controller.wave()
		triggerWave()
	end

	function controller.destroy()
		state.destroyed = true
		state.tweenSlop = false
		state.headbop = false
		state.cartoonFloor = false
		state.cartoonAnim = false
		stopTweenSlop()
		stopHeadbop()
		stopCartoonAnim()
		clearFloor()
		if state.charConn then
			pcall(function() state.charConn:Disconnect() end)
			state.charConn = nil
		end
	end

	return controller
end

return R6Controllers
