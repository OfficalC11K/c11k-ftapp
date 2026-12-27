local VisState = {
	espConn = nil,
	espObjects = {},
	pcldConn = nil,
	pcldObjects = {},
	originalFov = nil,
	originalLighting = nil,
	crosshairGui = nil,
	stickyConn = nil,
	stickyObjects = {},
	blackholeConn = nil,
	blackholeObjects = {},
	timeConn = nil,
	originalTime = nil,
	espColor = Theme.Accent,
	espOutline = Theme.Text,
}

local function removeEspForPlayer(plr)
	local data = VisState.espObjects[plr]
	if data then
		if data.highlight and data.highlight.Parent then
			data.highlight:Destroy()
		end
		if data.billboard and data.billboard.Parent then
			data.billboard:Destroy()
		end
		VisState.espObjects[plr] = nil
	end
end

local function clearAllEsp()
	for plr in pairs(VisState.espObjects) do
		removeEspForPlayer(plr)
	end
	VisState.espObjects = {}
end

local function updateEsp()
	if not UI:GetFeatureValue("PlayerESP") then
		return
	end
	local localHRP = getHRP()
	local showNames = UI:GetFeatureValue("EspNames") ~= false
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == LocalPlayer then
			continue
		end
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if char and hrp then
			local data = VisState.espObjects[plr]
			if not data or (data.highlight and data.highlight.Parent ~= char) then
				removeEspForPlayer(plr)
				local hl = Instance.new("Highlight")
				hl.Name = "C11K_ESP_HL"
				hl.Adornee = char
				hl.FillColor = VisState.espColor or Theme.Accent
				hl.OutlineColor = VisState.espOutline or Theme.Text
				hl.FillTransparency = 0.72
				hl.OutlineTransparency = 0
				hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				hl.Parent = char

				local bb = Instance.new("BillboardGui")
				bb.Name = "C11K_ESP_Label"
				bb.Adornee = hrp
				bb.Size = UDim2.new(0, 220, 0, 40)
				bb.StudsOffset = Vector3.new(0, 3.2, 0)
				bb.AlwaysOnTop = true
				bb.Parent = hrp
				local label = Instance.new("TextLabel")
				label.Name = "Text"
				label.BackgroundTransparency = 1
				label.Size = UDim2.new(1, 0, 1, 0)
				label.Font = FONT_BOLD
				label.TextSize = 14
				label.TextColor3 = VisState.espOutline or Color3.fromRGB(255, 255, 255)
				label.TextStrokeTransparency = 0
				label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
				label.TextScaled = true
				label.Text = plr.DisplayName
				label.Parent = bb
				data = { highlight = hl, billboard = bb, label = label }
				VisState.espObjects[plr] = data
			end
			if data then
				data.highlight.Adornee = char
				if showNames then
					local dist = localHRP and math.floor((hrp.Position - localHRP.Position).Magnitude) or 0
					data.label.Text = string.format("%s  [%d studs]", plr.DisplayName, dist)
				else
					data.label.Text = ""
				end
			end
		else
			removeEspForPlayer(plr)
		end
	end
	for plr in pairs(VisState.espObjects) do
		if not plr.Parent then
			removeEspForPlayer(plr)
		end
	end
end

local function clearPcldEsp()
	for obj, box in pairs(VisState.pcldObjects) do
		if box and box.Parent then
			box:Destroy()
		end
	end
	VisState.pcldObjects = {}
end

local function addPcldBox(obj)
	if not obj or not obj.Parent or VisState.pcldObjects[obj] then
		return
	end
	if obj:IsA("BasePart") and (string.lower(obj.Name) == "playercharacterlocationdetector" or string.lower(obj.Name) == "partesp") then
		local box = Instance.new("BoxHandleAdornment")
		box.Name = "C11K_PCLD_Box"
		box.Adornee = obj
		box.Size = obj.Size
		box.Color3 = Theme.Accent
		box.Transparency = 0.45
		box.AlwaysOnTop = true
		box.ZIndex = 5
		box.Parent = game:GetService("CoreGui")
		VisState.pcldObjects[obj] = box
		obj.AncestryChanged:Connect(function(_, parent)
			if not parent and VisState.pcldObjects[obj] then
				if VisState.pcldObjects[obj] then
					VisState.pcldObjects[obj]:Destroy()
				end
				VisState.pcldObjects[obj] = nil
			end
		end)
	end
end

local visSec = UI:CreateSection(Tabs.Visuals, "ESP / Görsel", "Oyuncu ve PCLD kutuları, FOV, üçüncü şahıs, tam parlaklık, nişangâh")
UI:AddToggle(visSec, {
	Name = "Player ESP",
	Desc = "Oyuncuları Highlight ve isim/mesafe etiketiyle gösterir",
	Flag = "PlayerESP",
	Default = false,
	Callback = function(v)
		if v then
			if not VisState.espConn then
				local lastEsp = 0
				VisState.espConn = RunService.Heartbeat:Connect(function()
					local now = os.clock()
					if now - lastEsp < 0.1 then
						return
					end
					lastEsp = now
					updateEsp()
				end)
			end
			updateEsp()
		else
			if VisState.espConn then
				VisState.espConn:Disconnect()
				VisState.espConn = nil
			end
			clearAllEsp()
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "ESP İsimleri Göster",
	Flag = "EspNames",
	Default = true,
})
UI:AddToggle(visSec, {
	Name = "PCLD ESP",
	Desc = "PlayerCharacterLocationDetector / partesp parçalarını kutu ile gösterir",
	Flag = "PcldESP",
	Default = false,
	Callback = function(v)
		if not v and VisState.pcldConn then
			VisState.pcldConn:Disconnect()
			VisState.pcldConn = nil
			clearPcldEsp()
			return
		end
		if v then
			for _, obj in ipairs(workspace:GetDescendants()) do
				addPcldBox(obj)
			end
			if VisState.pcldConn then
				VisState.pcldConn:Disconnect()
			end
			VisState.pcldConn = workspace.DescendantAdded:Connect(function(obj)
				if UI:GetFeatureValue("PcldESP") then
					addPcldBox(obj)
				end
			end)
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "FOV Ayarı",
	Flag = "FovEnabled",
	Default = false,
	Callback = function(v)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if v then
			if not VisState.originalFov then
				VisState.originalFov = cam.FieldOfView
			end
			cam.FieldOfView = tonumber(UI:GetFeatureValue("FOVValue")) or 90
		else
			cam.FieldOfView = VisState.originalFov or 70
			VisState.originalFov = nil
		end
	end,
})
UI:AddSlider(visSec, {
	Name = "FOV Değeri",
	Flag = "FOVValue",
	Min = 40,
	Max = 120,
	Default = 90,
	Callback = function(v)
		if UI:GetFeatureValue("FovEnabled") then
			local cam = workspace.CurrentCamera
			if cam then
				cam.FieldOfView = v
			end
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Üçüncü Şahıs",
	Flag = "ThirdPerson",
	Default = false,
	Callback = function(v)
		if v then
			LocalPlayer.CameraMode = Enum.CameraMode.Classic
			LocalPlayer.CameraMaxZoomDistance = 16456456546
			LocalPlayer.CameraMinZoomDistance = 0.5
		else
			LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
			LocalPlayer.CameraMaxZoomDistance = 0
			LocalPlayer.CameraMinZoomDistance = 0
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Fullbright",
	Flag = "Fullbright",
	Default = false,
	Callback = function(v)
		if v then
			if not VisState.originalLighting then
				VisState.originalLighting = {
					Brightness = Lighting.Brightness,
					GlobalShadows = Lighting.GlobalShadows,
					OutdoorAmbient = Lighting.OutdoorAmbient,
					Ambient = Lighting.Ambient,
					ClockTime = Lighting.ClockTime,
				}
			end
			Lighting.Brightness = 3
			Lighting.GlobalShadows = false
			Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
			Lighting.Ambient = Color3.fromRGB(180, 180, 180)
			Lighting.ClockTime = 12
		elseif VisState.originalLighting then
			Lighting.Brightness = VisState.originalLighting.Brightness
			Lighting.GlobalShadows = VisState.originalLighting.GlobalShadows
			Lighting.OutdoorAmbient = VisState.originalLighting.OutdoorAmbient
			Lighting.Ambient = VisState.originalLighting.Ambient
			Lighting.ClockTime = VisState.originalLighting.ClockTime
			VisState.originalLighting = nil
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Özel Nişangâh",
	Flag = "CustomCrosshair",
	Default = false,
	Callback = function(v)
		if v then
			if VisState.crosshairGui then
				VisState.crosshairGui:Destroy()
			end
			local gui = Instance.new("ScreenGui")
			gui.Name = "C11K_Crosshair"
			gui.IgnoreGuiInset = true
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 99998
			gui.Parent = getGuiParent()
			local dot = Instance.new("Frame")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.new(0.5, 0, 0.5, 0)
			dot.Size = UDim2.new(0, 4, 0, 4)
			dot.BackgroundColor3 = Theme.Accent
			dot.BorderSizePixel = 0
			dot.Parent = gui
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
			local hL = Instance.new("Frame")
			hL.AnchorPoint = Vector2.new(1, 0.5)
			hL.Position = UDim2.new(0.5, -6, 0.5, 0)
			hL.Size = UDim2.new(0, 8, 0, 2)
			hL.BackgroundColor3 = Theme.Text
			hL.BorderSizePixel = 0
			hL.Parent = gui
			local hR = hL:Clone()
			hR.AnchorPoint = Vector2.new(0, 0.5)
			hR.Position = UDim2.new(0.5, 6, 0.5, 0)
			hR.Parent = gui
			local vT = Instance.new("Frame")
			vT.AnchorPoint = Vector2.new(0.5, 1)
			vT.Position = UDim2.new(0.5, 0, 0.5, -6)
			vT.Size = UDim2.new(0, 2, 0, 8)
			vT.BackgroundColor3 = Theme.Text
			vT.BorderSizePixel = 0
			vT.Parent = gui
			local vB = vT:Clone()
			vB.AnchorPoint = Vector2.new(0.5, 0)
			vB.Position = UDim2.new(0.5, 0, 0.5, 6)
			vB.Parent = gui
			VisState.crosshairGui = gui
		elseif VisState.crosshairGui then
			VisState.crosshairGui:Destroy()
			VisState.crosshairGui = nil
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Sticky ESP",
	Desc = "Envanterindeki StickyPart'lı toy'ları Highlight ile gösterir",
	Flag = "StickyESP",
	Default = false,
	Callback = function(v)
		if not v and VisState.stickyConn then
			VisState.stickyConn:Disconnect()
			VisState.stickyConn = nil
		end
		for model, hl in pairs(VisState.stickyObjects) do
			if hl and hl.Parent then
				hl:Destroy()
			end
		end
		VisState.stickyObjects = {}
		if v then
			local function refresh()
				local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
				if toys then
					for _, model in ipairs(toys:GetChildren()) do
						local sticky = model:FindFirstChild("StickyPart", true)
						if sticky then
							if not VisState.stickyObjects[model] then
								local hl = Instance.new("Highlight")
								hl.Name = "C11K_StickyHL"
								hl.Adornee = model
								hl.OutlineColor = Theme.Text
								hl.FillTransparency = 0.5
								hl.Parent = model
								VisState.stickyObjects[model] = hl
							end
							local hl = VisState.stickyObjects[model]
							local weld = sticky:FindFirstChild("StickyWeld")
							local attached = weld and weld:FindFirstChild("Part1") ~= nil
							hl.FillColor = attached and Color3.fromRGB(192, 173, 0) or Color3.fromRGB(0, 194, 0)
						end
					end
				end
				for model, hl in pairs(VisState.stickyObjects) do
					if not model.Parent then
						hl:Destroy()
						VisState.stickyObjects[model] = nil
					end
				end
			end
			refresh()
			VisState.stickyConn = RunService.Heartbeat:Connect(function()
				refresh()
			end)
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Blackhole ESP",
	Desc = "BlackHoleKick nesnelerini Highlight ile gösterir",
	Flag = "BlackholeESP",
	Default = false,
	Callback = function(v)
		if not v and VisState.blackholeConn then
			VisState.blackholeConn:Disconnect()
			VisState.blackholeConn = nil
		end
		for obj, hl in pairs(VisState.blackholeObjects) do
			if hl and hl.Parent then
				hl:Destroy()
			end
		end
		VisState.blackholeObjects = {}
		if v then
			local function refresh()
				for _, obj in ipairs(workspace:GetChildren()) do
					if obj.Name == "BlackHoleKick" and not VisState.blackholeObjects[obj] then
						local hl = Instance.new("Highlight")
						hl.Name = "C11K_BHEsp"
						hl.Adornee = obj
						hl.FillColor = Theme.Accent
						hl.OutlineColor = Theme.Text
						hl.FillTransparency = 0.5
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Parent = obj
						VisState.blackholeObjects[obj] = hl
					end
				end
				for obj, hl in pairs(VisState.blackholeObjects) do
					if not obj.Parent then
						hl:Destroy()
						VisState.blackholeObjects[obj] = nil
					end
				end
			end
			refresh()
			VisState.blackholeConn = RunService.Heartbeat:Connect(function()
				refresh()
			end)
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Gün Saati Değiştir",
	Desc = "Lighting.ClockTime değerini ayarlar",
	Flag = "TimeChanger",
	Default = false,
	Callback = function(v)
		if v then
			if VisState.originalTime == nil then
				VisState.originalTime = Lighting.ClockTime
			end
			if VisState.timeConn then
				VisState.timeConn:Disconnect()
			end
			VisState.timeConn = RunService.Heartbeat:Connect(function()
				if UI:GetFeatureValue("TimeChanger") then
					Lighting.ClockTime = tonumber(UI:GetFeatureValue("TimeOfDay")) or 12
				end
			end)
		else
			if VisState.timeConn then
				VisState.timeConn:Disconnect()
				VisState.timeConn = nil
			end
			if VisState.originalTime then
				Lighting.ClockTime = VisState.originalTime
				VisState.originalTime = nil
			end
		end
	end,
})
UI:AddSlider(visSec, {
	Name = "Saat (0-24)",
	Flag = "TimeOfDay",
	Min = 0,
	Max = 24,
	Default = 12,
})

local VisExtra = {
	trail = nil,
	hat = nil,
	forceBackup = nil,
	charConn = nil,
}

local function applyExtraVisuals()
	local char = getChar()
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local head = char:FindFirstChild("Head")
	if UI:GetFeatureValue("PlayerTrail") and hrp and not VisExtra.trail then
		local a0 = Instance.new("Attachment")
		a0.Name = "C11K_TrailA0"
		a0.Position = Vector3.new(0, 1.2, 0)
		a0.Parent = hrp
		local a1 = Instance.new("Attachment")
		a1.Name = "C11K_TrailA1"
		a1.Position = Vector3.new(0, -1.2, 0)
		a1.Parent = hrp
		local trail = Instance.new("Trail")
		trail.Name = "C11K_Trail"
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.45
		trail.LightEmission = 0.4
		trail.Color = ColorSequence.new(Theme.Accent, Theme.Accent2)
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Parent = hrp
		VisExtra.trail = { a0 = a0, a1 = a1, trail = trail }
	end
	if not UI:GetFeatureValue("PlayerTrail") and VisExtra.trail then
		for _, o in pairs(VisExtra.trail) do
			if o and o.Parent then
				o:Destroy()
			end
		end
		VisExtra.trail = nil
	end
	if UI:GetFeatureValue("ChinaHat") and head and not VisExtra.hat then
		local hat = Instance.new("Part")
		hat.Name = "C11K_ChinaHat"
		hat.Anchored = false
		hat.CanCollide = false
		hat.CanTouch = false
		hat.CanQuery = false
		hat.Massless = true
		hat.Size = Vector3.new(1, 1, 1)
		hat.Color = Theme.Accent
		hat.Material = Enum.Material.Neon
		hat.CFrame = head.CFrame * CFrame.new(0, 1.1, 0)
		hat.Parent = char
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshId = "rbxassetid://1033714"
		mesh.Scale = Vector3.new(2.4, 1.6, 2.4)
		mesh.Parent = hat
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = hat
		weld.Parent = hat
		VisExtra.hat = hat
	end
	if not UI:GetFeatureValue("ChinaHat") and VisExtra.hat then
		if VisExtra.hat.Parent then
			VisExtra.hat:Destroy()
		end
		VisExtra.hat = nil
	end
	if UI:GetFeatureValue("ForcefieldSkin") and head and not VisExtra.forceBackup then
		VisExtra.forceBackup = {}
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				VisExtra.forceBackup[part] = { Color = part.Color, Material = part.Material }
				part.Material = Enum.Material.ForceField
				part.Color = Theme.Accent
			end
		end
	elseif not UI:GetFeatureValue("ForcefieldSkin") and VisExtra.forceBackup then
		for part, data in pairs(VisExtra.forceBackup) do
			if part and part.Parent then
				part.Color = data.Color
				part.Material = data.Material
			end
		end
		VisExtra.forceBackup = nil
	end
end

local function ensureExtraCharConn()
	if VisExtra.charConn then
		return
	end
	VisExtra.charConn = LocalPlayer.CharacterAdded:Connect(function()
		task.wait(1)
		applyExtraVisuals()
	end)
end

UI:AddToggle(visSec, {
	Name = "Player Trail",
	Desc = "HumanoidRootPart'e kırmızı tonlu iz ekler",
	Flag = "PlayerTrail",
	Default = false,
	Callback = function(v)
		if v then
			ensureExtraCharConn()
		end
		applyExtraVisuals()
	end,
})
UI:AddToggle(visSec, {
	Name = "China Hat",
	Desc = "Karakterin başına şapka ekler",
	Flag = "ChinaHat",
	Default = false,
	Callback = function(v)
		if v then
			ensureExtraCharConn()
		end
		applyExtraVisuals()
	end,
})
UI:AddToggle(visSec, {
	Name = "Forcefield Skin",
	Desc = "Karakterin tamamına ForceField görünümü uygular",
	Flag = "ForcefieldSkin",
	Default = false,
	Callback = function(v)
		if v then
			ensureExtraCharConn()
		end
		applyExtraVisuals()
	end,
})
