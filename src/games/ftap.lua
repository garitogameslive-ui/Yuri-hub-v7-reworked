return function(api)
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	api.addSection("FTAP")
	api.addButton("Dash Frente", "Dash", function()
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if r then r.AssemblyLinearVelocity = r.CFrame.LookVector * 85 + Vector3.new(0, 12, 0) end
	end)
end
