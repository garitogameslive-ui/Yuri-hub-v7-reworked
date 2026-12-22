return function(api)
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	local autoCoins = false

	api.addSection("MM2")
	api.addToggle("Auto Farm Coins", false, function(on)
		autoCoins = on
		task.spawn(function()
			while autoCoins do
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if r then
					for _, o in ipairs(workspace:GetDescendants()) do
						if not autoCoins then break end
						if o.Name == "Coin_Server" and o:IsA("BasePart") then
							r.CFrame = o.CFrame + Vector3.new(0, 2, 0)
							task.wait(0.28)
						end
					end
				end
				task.wait(0.35)
			end
		end)
	end)
	api.addButton("TP GunDrop", "Ir", function()
		local gDrop = workspace:FindFirstChild("GunDrop", true)
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if gDrop and gDrop:IsA("BasePart") and r then
			r.CFrame = gDrop.CFrame + Vector3.new(0, 3, 0)
		end
	end)
end
