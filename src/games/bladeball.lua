return function(api)
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	api.addSection("Blade Ball")
	api.addButton("Speed 42", "Ativar", function()
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = 42 end
	end)
end
