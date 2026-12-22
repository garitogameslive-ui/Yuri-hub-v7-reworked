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
	local origC0 = {}

	local function disconnectAll()
		for i = #conns, 1, -1 do
			local c = conns[i]
			conns[i] = nil
			pcall(function() c:Disconnect() end)
		end
	end

	local function getR15Rig()
		local char = player and player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local lowerTorso = char and char:FindFirstChild("LowerTorso")
		local upperTorso = char and char:FindFirstChild("UpperTorso")
		local head = char and char:FindFirstChild("Head")
		if not char or not hum or not root or not lowerTorso or not upperTorso or not head then
			return nil
		end
		if hum.RigType ~= Enum.HumanoidRigType.R15 then return nil end

		return {
			char = char,
			hum = hum,
			root = root,
			rootJoint = root:FindFirstChild("RootJoint") or lowerTorso:FindFirstChild("Root"),
			waist = upperTorso:FindFirstChild("Waist"),
			neck = head:FindFirstChild("Neck"),
		}
	end

	local function captureDefaults(rig)
		for key, joint in pairs({
			rootJoint = rig.rootJoint,
			waist = rig.waist,
			neck = rig.neck,
		}) do
			if joint and joint:IsA("Motor6D") and not origC0[key] then
				origC0[key] = joint.C0
			end
		end
	end

	local function restoreDefaults()
		local rig = getR15Rig()
		if not rig then return end
		if rig.rootJoint and origC0.rootJoint then rig.rootJoint.C0 = origC0.rootJoint end
		if rig.waist and origC0.waist then rig.waist.C0 = origC0.waist end
		if rig.neck and origC0.neck then rig.neck.C0 = origC0.neck end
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
			floorPart.Name = "YuriHub_R15_CartoonFloor"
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

		local rig = getR15Rig()
		if not rig then return end
		captureDefaults(rig)

		if state.cartoonFloor and floorPart then
			floorPart.Position = Vector3.new(rig.root.Position.X, rig.root.Position.Y - 4.4, rig.root.Position.Z)
		end

		local anyAnim = state.tweenSlop or state.headbop or state.beatSway or state.cartoonAnim
		if not anyAnim then
			restoreDefaults()
			return
		end

		local bobY = 0
		local yaw = 0
		local roll = 0

		if state.headbop then
			bobY += math.abs(math.sin(clock * 7.5)) * 0.12
			roll += math.cos(clock * 3.75) * 0.05
		end

		if state.beatSway then
			local sway = math.sin(clock * 6.5) * 0.10
			bobY += math.abs(math.cos(clock * 6.5)) * 0.11
			yaw += sway
			roll -= sway * 0.4
		end

		if state.tweenSlop then
			yaw += math.sin(clock * 11) * 0.18
			roll += math.cos(clock * 9) * 0.12
		end

		if state.cartoonAnim then
			bobY += math.sin(clock * 14) * 0.22
		end

		if rig.rootJoint and origC0.rootJoint then
			rig.rootJoint.C0 = origC0.rootJoint * CFrame.new(0, bobY, 0)
		end
		if rig.waist and origC0.waist then
			rig.waist.C0 = origC0.waist * CFrame.Angles(0, yaw * 0.7, roll * 0.6)
		end
		if rig.neck and origC0.neck then
			rig.neck.C0 = origC0.neck * CFrame.Angles(0, -yaw * 0.4, -roll * 0.7)
		end
	end)
	table.insert(conns, renderConn)

	return {
		rigType = "R15",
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
