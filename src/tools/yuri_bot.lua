local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer

local YuriBot = {
	enabled = false,
	followEnabled = false,
	autoJumpEnabled = false,
	autoReplyEnabled = true,
	targetName = "",
	replyCooldown = 4.0,
	followDistance = 6.0,
	lastGlobalReply = 0,
	lastUserReply = {},
	conns = {},
	loopThread = nil,
	onLog = nil,
}

local function log(msg)
	if YuriBot.onLog then pcall(YuriBot.onLog, tostring(msg)) end
end

local function getRoot(char)
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

local function sendChat(text)
	if not YuriBot.enabled or type(text) ~= "string" or text == "" then return end
	local now = os.clock()
	if (now - YuriBot.lastGlobalReply) < 2.2 then return end
	YuriBot.lastGlobalReply = now

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local ch = TextChatService:FindFirstChild("TextChannels")
			local gen = ch and ch:FindFirstChild("RBXGeneral")
			if gen and gen.SendAsync then gen:SendAsync(text); return end
		end
		if player then player:Chat(text) end
	end)
end

local function triggerWave()
	sendChat("/e wave")
end

local function findTargetPlayer(query)
	if query and query ~= "" then
		local q = string.lower(query)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				if string.find(string.lower(plr.Name), q, 1, true)
					or string.find(string.lower(plr.DisplayName), q, 1, true) then
					return plr
				end
			end
		end
	end
	return nil
end

local function facePlayer(plr)
	local myRoot = getRoot(player and player.Character)
	local tRoot = plr and getRoot(plr.Character)
	if myRoot and tRoot and myRoot:IsA("BasePart") and tRoot:IsA("BasePart") then
		local lookPos = Vector3.new(tRoot.Position.X, myRoot.Position.Y, tRoot.Position.Z)
		myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookPos)
	end
end

local function buildReply(sender, rawMsg)
	local msg = string.lower(string.gsub(tostring(rawMsg or ""), "^%s*(.-)%s*$", "%1"))
	if msg == "" then return nil end

	local mentionsBot = string.find(msg, "yuri", 1, true) or string.find(msg, "bot", 1, true)

	if msg == "!oi" or msg == "oi yuri" or msg == "ola yuri" then
		return "Opa " .. sender.DisplayName .. "! To online aqui."
	elseif msg == "!pula" or (mentionsBot and string.find(msg, "pula", 1, true)) then
		local hum = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		return "Pulando!"
	elseif msg == "!vem" or (mentionsBot and (string.find(msg, "vem", 1, true) or string.find(msg, "segue", 1, true))) then
		YuriBot.targetName = sender.Name
		YuriBot.followEnabled = true
		return "Fechado, seguindo " .. sender.DisplayName .. "."
	elseif msg == "!fica" or (mentionsBot and string.find(msg, "para", 1, true)) then
		YuriBot.followEnabled = false
		return "Parei aqui."
	elseif msg == "!tchau" or (mentionsBot and string.find(msg, "tchau", 1, true)) then
		triggerWave()
		return "Flw " .. sender.DisplayName .. "!"
	elseif msg == "!status" then
		return string.format("Bot v7 | Seguir: %s | Pulo: %s",
			YuriBot.followEnabled and "ON" or "OFF",
			YuriBot.autoJumpEnabled and "ON" or "OFF")
	elseif mentionsBot then
		facePlayer(sender)
		return "Fala " .. sender.DisplayName .. ", manda !vem, !pula, !fica ou !tchau."
	end
	return nil
end

local function handleIncomingMessage(senderUserId, text)
	if not YuriBot.enabled or not YuriBot.autoReplyEnabled then return end
	if not senderUserId or not player or senderUserId == player.UserId then return end
	local sender = Players:GetPlayerByUserId(senderUserId)
	if not sender then return end

	local now = os.clock()
	if (now - (YuriBot.lastUserReply[senderUserId] or 0)) < YuriBot.replyCooldown then return end

	local reply = buildReply(sender, text)
	if reply then
		YuriBot.lastUserReply[senderUserId] = now
		facePlayer(sender)
		log("Chat <- " .. sender.DisplayName .. ": " .. tostring(text))
		task.delay(0.45, function() sendChat(reply) end)
	end
end

local function hookChatListeners()
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			table.insert(YuriBot.conns, TextChatService.MessageReceived:Connect(function(msg)
				local src = msg.TextSource
				handleIncomingMessage(src and src.UserId, msg.Text)
			end))
		end
	end)
	local function hookPlayer(plr)
		table.insert(YuriBot.conns, plr.Chatted:Connect(function(msg)
			handleIncomingMessage(plr.UserId, msg)
		end))
	end
	for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
	table.insert(YuriBot.conns, Players.PlayerAdded:Connect(hookPlayer))
end

local function startMovementLoop()
	if YuriBot.loopThread then return end
	YuriBot.loopThread = task.spawn(function()
		local nextJump = os.clock() + 2.5
		while YuriBot.enabled do
			local char = player and player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local myRoot = getRoot(char)
			if hum and myRoot and myRoot:IsA("BasePart") then
				if YuriBot.followEnabled then
					local target = findTargetPlayer(YuriBot.targetName)
					local tRoot = target and getRoot(target.Character)
					if tRoot and tRoot:IsA("BasePart") and (tRoot.Position - myRoot.Position).Magnitude > YuriBot.followDistance then
						hum:MoveTo(tRoot.Position)
					end
				end
				if YuriBot.autoJumpEnabled and os.clock() >= nextJump then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
					nextJump = os.clock() + math.random(2, 4)
				end
			end
			task.wait(0.35)
		end
		YuriBot.loopThread = nil
	end)
end

function YuriBot:setEnabled(on)
	self.enabled = (on == true)
	if self.enabled then
		hookChatListeners()
		startMovementLoop()
		log("Bot ativado.")
	else
		self:stopListeners()
		log("Bot desativado.")
	end
end

function YuriBot:stopListeners()
	for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
	table.clear(self.conns)
end

function YuriBot:destroy()
	self.enabled = false
	self.followEnabled = false
	self.autoJumpEnabled = false
	self:stopListeners()
end

return YuriBot
