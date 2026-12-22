local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local hasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")

local HubESP = {
	playersEnabled = false,
	namesEnabled = false,
	metersEnabled = false,
	tracersEnabled = false,
	maxDistance = 850,
	color = Color3.fromRGB(168, 85, 247),
	highlights = {},
	tags = {},
	tracers = {},
	conn = nil,
}

local function clearTracer(plr)
	local line = HubESP.tracers[plr]
	if line then
		pcall(function() line.Visible = false; line:Remove() end)
		HubESP.tracers[plr] = nil
	end
end

function HubESP:clear()
	if self.conn then
		pcall(function() self.conn:Disconnect() end)
		self.conn = nil
	end
	for _, h in pairs(self.highlights) do pcall(function() h:Destroy() end) end
	table.clear(self.highlights)
	for _, e in pairs(self.tags) do pcall(function() e.gui:Destroy() end) end
	table.clear(self.tags)
	for plr in pairs(self.tracers) do clearTracer(plr) end
end

local function attachPlayerVisuals(plr)
	if plr == player or not plr.Character then return end
	local col = HubESP.color

	if HubESP.playersEnabled and not HubESP.highlights[plr] then
		local hl = Instance.new("Highlight")
		hl.Name = "YuriHub_PlayerESP"
		hl.Adornee = plr.Character
		hl.FillColor = col
		hl.OutlineColor = Color3.fromRGB(245, 235, 255)
		hl.FillTransparency = 0.65
		hl.Parent = plr.Character
		HubESP.highlights[plr] = hl
	elseif HubESP.highlights[plr] then
		HubESP.highlights[plr].FillColor = col
	end

	local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
	if (HubESP.namesEnabled or HubESP.metersEnabled) and head and not HubESP.tags[plr] then
		local bb = Instance.new("BillboardGui")
		bb.Name = "YuriHub_InfoTag"
		bb.Size = UDim2.new(0, 175, 0, 34)
		bb.StudsOffset = Vector3.new(0, 2.9, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = head
		bb.Parent = head

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = col
		lbl.TextStrokeTransparency = 0.3
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11
		lbl.Parent = bb
		HubESP.tags[plr] = { gui = bb, label = lbl }
	end

	if HubESP.tracersEnabled and hasDrawing and not HubESP.tracers[plr] then
		local ok, line = pcall(function()
			local l = Drawing.new("Line")
			l.Thickness = 1.6
			l.Transparency = 0.85
			l.Color = col
			l.Visible = false
			return l
		end)
		if ok and line then HubESP.tracers[plr] = line end
	end
end

function HubESP:refresh()
	local needAny = self.playersEnabled or self.namesEnabled or self.metersEnabled or self.tracersEnabled
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			if not self.playersEnabled and self.highlights[plr] then
				self.highlights[plr]:Destroy()
				self.highlights[plr] = nil
			end
			if not (self.namesEnabled or self.metersEnabled) and self.tags[plr] then
				self.tags[plr].gui:Destroy()
				self.tags[plr] = nil
			end
			if not self.tracersEnabled then clearTracer(plr) end
			if needAny then attachPlayerVisuals(plr) end
		end
	end

	if needAny and not self.conn then
		self.conn = RunService.RenderStepped:Connect(function()
			local cam = workspace.CurrentCamera
			local myRoot = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local origin = cam and Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y) or Vector2.new(640, 720)
			local col = self.color

			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player then
					attachPlayerVisuals(plr)
					local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					local distStuds = (myRoot and root) and (myRoot.Position - root.Position).Magnitude or 9999
					local inRange = distStuds <= self.maxDistance

					local entry = self.tags[plr]
					if entry and entry.gui and entry.label then
						entry.gui.Enabled = inRange and (self.namesEnabled or self.metersEnabled)
						if entry.gui.Enabled then
							local parts = {}
							if self.namesEnabled then table.insert(parts, plr.DisplayName) end
							if self.metersEnabled then table.insert(parts, tostring(math.floor(distStuds * 0.28)) .. "m") end
							entry.label.Text = table.concat(parts, " • ")
							entry.label.TextColor3 = col
						end
					end

					local line = self.tracers[plr]
					if line then
						if self.tracersEnabled and inRange and cam and root then
							local pos, onScreen = cam:WorldToViewportPoint(root.Position)
							if onScreen then
								line.From = origin
								line.To = Vector2.new(pos.X, pos.Y)
								line.Color = col
								line.Visible = true
							else
								line.Visible = false
							end
						else
							line.Visible = false
						end
					end
				end
			end
		end)
	elseif not needAny then
		self:clear()
	end
end

return HubESP
