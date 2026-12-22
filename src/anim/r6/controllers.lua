local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local M = {}

function M.create()
	local player = Players.LocalPlayer
	local conns = {}
	local state = {
		tweenSlop = false,
		headbop = false,
		beatSway = false,
		cartoonFloor = false,
		cartoonAnim = false,
	}

	local clock = 0
	local floorPart = nil
	local origJoints = {}

	local function disconnectAll()
		for i = #conns, 1, -1 do
			local c = conns[i]
			conns[i] = nil
			pcall(function() c:Disconnect() end)
		end
	end

	local function getR6Rig()
		local char = player and player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local torso = char and char:FindFirstChild("Torso")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not char or not hum or not torso or not root then return nil end
		if hum.RigType ~= Enum.HumanoidRigType.R6 then return nil end

		return {
			char = char,
			hum = hum,
			root = root,
			rootJoint = torso:FindFirstChild("RootJoint"),
			neck = torso:FindFirstChild("Neck"),
			leftShoulder = torso:FindFirstChild("Left Shoulder"),
			rightShoulder = torso:FindFirstChild("Right Shoulder"),
		}
	end

	local function captureDefaults(rig)
		if rig.rootJoint and not origJoints.rootJoint then origJoints.rootJoint = rig.rootJoint.C0 end
		if rig.neck and not origJoints.neck then origJoints.neck = rig.neck.C0 end
		if rig.leftShoulder and not origJoints.leftShoulder then origJoints.leftShoulder = rig.leftShoulder.C0 end
		if rig.rightShoulder and not origJoints.rightShoulder then origJoints.rightShoulder = rig.rightShoulder.C0 end
	end

	local function restoreDefaults()
		local rig = getR6Rig()
		if not rig then return end
		if rig.rootJoint and origJoints.rootJoint then rig.rootJoint.C0 = origJoints.rootJoint end
		if rig.neck and origJoints.neck then rig.neck.C0 = origJoints.neck end
		if rig.leftShoulder and origJoints.leftShoulder then rig.leftShoulder.C0 = origJoints.leftShoulder end
		if rig.rightShoulder and origJoints.rightShoulder then rig.rightShoulder.C0 = origJoints.rightShoulder end
	end

	local function setFloor(on)
		state.cartoonFloor = on
		if not on then
			if floorPart then
				pcall(function() floorPart:Destroy() end)
				floorPart = nil
			end
			return
		end

		if not floorPart then
			floorPart = Instance.new("Part")
			floorPart.Name = "YuriHub_R6_CartoonFloor"
			floorPart.Anchored = true
			floorPart.CanCollide = true
			floorPart.Transparency = 1
			floorPart.Size = Vector3.new(2048, 2, 2048)
			floorPart.Parent = workspace
		end
	end

	local renderConn = RunService.RenderStepped:Connect(function(dt)
		local step = math.min(dt, 0.05)
		clock += step

		local rig = getR6Rig()
		if not rig then return end
		captureDefaults(rig)

		if state.cartoonFloor and floorPart then
			floorPart.Position = Vector3.new(rig.root.Position.X, rig.root.Position.Y - 4.2, rig.root.Position.Z)
		end

		local anyAnim = state.tweenSlop or state.headbop or state.beatSway or state.cartoonAnim
		if not anyAnim then
			restoreDefaults()
			return
		end

		local bobY = 0
		local yaw = 0
		local roll = 0
		local armSwing = 0

		if state.headbop then
			bobY += math.abs(math.sin(clock * 7.5)) * 0.14
			roll += math.cos(clock * 3.75) * 0.06
		end

		if state.beatSway then
			local sway = math.sin(clock * 6.5) * 0.11
			bobY += math.abs(math.cos(clock * 6.5)) * 0.12
			yaw += sway
			roll -= sway * 0.45
			armSwing += sway * 0.6
		end

		if state.tweenSlop then
			yaw += math.sin(clock * 11) * 0.22
			roll += math.cos(clock * 9) * 0.14
		end

		if state.cartoonAnim then
			bobY += math.sin(clock * 14) * 0.25
			armSwing += math.cos(clock * 12) * 0.45
		end

		if rig.rootJoint and origJoints.rootJoint then
			rig.rootJoint.C0 = origJoints.rootJoint * CFrame.new(0, bobY, 0) * CFrame.Angles(0, yaw, roll)
		end
		if rig.neck and origJoints.neck then
			rig.neck.C0 = origJoints.neck * CFrame.Angles(0, -yaw * 0.4, -roll * 0.7)
		end
		if rig.leftShoulder and origJoints.leftShoulder then
			rig.leftShoulder.C0 = origJoints.leftShoulder * CFrame.Angles(0, 0, armSwing)
		end
		if rig.rightShoulder and origJoints.rightShoulder then
			rig.rightShoulder.C0 = origJoints.rightShoulder * CFrame.Angles(0, 0, -armSwing)
		end
	end)
	table.insert(conns, renderConn)

	return {
		rigType = "R6",
		setTweenSlop = function(v) state.tweenSlop = not not v end,
		setHeadbop = function(v) state.headbop = not not v end,
		setBeatSway = function(v) state.beatSway = not not v end,
		setCartoonFloor = function(v) setFloor(not not v) end,
		setCartoonAnim = function(v) state.cartoonAnim = not not v end,
		wave = function()
			pcall(function() player:Chat("/e wave") end)
		end,
		destroy = function()
			state.tweenSlop = false
			state.headbop = false
			state.beatSway = false
			state.cartoonAnim = false
			setFloor(false)
			restoreDefaults()
			disconnectAll()
		end,
	}
end

return M
