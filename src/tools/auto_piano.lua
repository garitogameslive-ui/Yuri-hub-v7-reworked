local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local AutoPiano = { playing = false }

local PRESETS = {
	["Escala Do Maior"] = "t y u i o p a s",
	["Brilha Brilha"] = "t t o o p p o i i u u y y t",
}

local KEYS = {
	t = Enum.KeyCode.T, y = Enum.KeyCode.Y, u = Enum.KeyCode.U, i = Enum.KeyCode.I,
	o = Enum.KeyCode.O, p = Enum.KeyCode.P, a = Enum.KeyCode.A, s = Enum.KeyCode.S,
}

function AutoPiano.stop()
	AutoPiano.playing = false
end

function AutoPiano.playPreset(name, bpm, onStatus)
	local seq = PRESETS[name]
	if not seq then
		if onStatus then onStatus("Preset nao encontrado") end
		return
	end
	AutoPiano.playing = false
	task.wait(0.05)
	AutoPiano.playing = true
	local delaySec = math.clamp(60 / math.max(tonumber(bpm) or 120, 40), 0.12, 1.2)
	if onStatus then onStatus("Tocando: " .. tostring(name)) end

	task.spawn(function()
		for tok in string.gmatch(seq, "%S+") do
			if not AutoPiano.playing then break end
			local kc = KEYS[string.lower(tok)]
			if kc and VirtualInputManager then
				pcall(function()
					VirtualInputManager:SendKeyEvent(true, kc, false, game)
					task.wait(0.06)
					VirtualInputManager:SendKeyEvent(false, kc, false, game)
				end)
			end
			task.wait(delaySec)
		end
		AutoPiano.playing = false
		if onStatus then onStatus("Pronto") end
	end)
end

return AutoPiano
