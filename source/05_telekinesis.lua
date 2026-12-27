local TkState = {
	conn = nil,
	parts = {},
	partSet = {},
	lastScan = 0,
	spawnedParts = {},
	frozen = {},
	frozenBase = {},
	freezeMainPart = nil,
	freezeAutoRecoverTask = nil,
	freezeRotateConn = nil,
	freezeAngle = 0,
	freezeBlobmanTask = nil,
	freezeBlobmanSaved = {},
	controlTask = nil,
	controlTarget = nil,
	controlBP = nil,
	controlBG = nil,
	highlightFrozen = false,
}

local function tkShapeOffset(style, index, total, elapsed, speed, radius, height, treeHeight)
	local frac = (total > 0) and (index / total) or 0
	local a = frac * math.pi * 2 + elapsed * speed
	if style == "Square" then
		local p = frac * 4
		local side = math.floor(p)
		local f = p - side
		local x, z
		if side == 0 then
			x, z = -1 + f * 2, -1
		elseif side == 1 then
			x, z = 1, -1 + f * 2
		elseif side == 2 then
			x, z = 1 - f * 2, 1
		else
			x, z = -1, 1 - f * 2
		end
		return Vector3.new(x * radius, height, z * radius)
	elseif style == "Heart" then
		local x = 16 * math.sin(a) ^ 3
		local y = 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)
		local sc = radius / 16
		return Vector3.new(x * sc, height + math.sin(elapsed * 2) * 0.5, -y * sc)
	elseif style == "Infinity" then
		local d = 1 + math.sin(a) ^ 2
		return Vector3.new(radius * math.cos(a) / d, height + math.sin(elapsed * 2 + index) * 0.3, radius * math.sin(a) * math.cos(a) / d)
	elseif style == "Tornado" then
		local y = (frac * 2 - 1) * height
		local rr = radius * (0.25 + 0.75 * (1 - math.abs(frac * 2 - 1)))
		return Vector3.new(math.cos(a * 2) * rr, y + height, math.sin(a * 2) * rr)
	elseif style == "Christmas Tree" then
		local th = treeHeight or height
		local y = frac * th
		local rr = radius * (1 - frac) * 0.8 + 0.5
		return Vector3.new(math.cos(a * 3) * rr, y, math.sin(a * 3) * rr)
	elseif style == "Wings" then
		local side = (index % 2 == 0) and 1 or -1
		local wing = math.abs(math.sin(a))
		return Vector3.new(side * (1 + wing) * radius * 0.6, height + math.sin(a * 2) * height * 0.25, math.cos(a) * radius * 0.5)
	elseif style == "Circle Up Down" then
		return Vector3.new(math.cos(a) * radius, height + math.sin(elapsed * 2 + frac * math.pi * 2) * height * 0.35, math.sin(a) * radius)
	end
	return Vector3.new(math.cos(a) * radius, height, math.sin(a) * radius)
end

local function tkDestroyMovers(part)
	if not part then
		return
	end
	local bp = part:FindFirstChild("C11K_TK_BP")
	if bp then
		bp:Destroy()
	end
	local bg = part:FindFirstChild("C11K_TK_BG")
	if bg then
		bg:Destroy()
	end
end

local function tkCleanup()
	if TkState.conn then
		TkState.conn:Disconnect()
		TkState.conn = nil
	end
	for part in pairs(TkState.parts) do
		if part and part.Parent then
			tkDestroyMovers(part)
		end
	end
	TkState.parts = {}
	TkState.partSet = {}
end

local function tkCollectParts(maxCount)
	local hrp = getHRP()
	if not hrp then
		return
	end
	local count = 0
	local newList = {}
	local toysFolder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	if toysFolder then
		for _, model in ipairs(toysFolder:GetChildren()) do
			if count >= maxCount then
				break
			end
			if model:IsA("Model") or model:IsA("BasePart") then
				for _, part in ipairs(model:GetDescendants()) do
					if count >= maxCount then
						break
					end
					if part:IsA("BasePart") and part.Parent and not part.Anchored and part.Name ~= "HumanoidRootPart" then
						count += 1
						newList[count] = part
					end
				end
			end
		end
	end
	if count < maxCount then
		local grabParts = workspace:FindFirstChild("GrabParts")
		local grabPart = grabParts and grabParts:FindFirstChild("GrabPart")
		local weld = grabPart and (grabPart:FindFirstChild("WeldConstraint") or grabPart:FindFirstChild("Weld"))
		local target = weld and weld.Part1
		if target and target:IsA("BasePart") and not target:IsDescendantOf(LocalPlayer.Character) then
			count += 1
			newList[count] = target
		end
	end
	for _, part in ipairs(newList) do
		if not TkState.partSet[part] then
			fireRemote(Remotes.SetNetworkOwner, part, hrp.CFrame)
		end
	end
	for part in pairs(TkState.parts) do
		if not table.find(newList, part) then
			tkDestroyMovers(part)
		end
	end
	TkState.parts = {}
	TkState.partSet = {}
	for i, part in ipairs(newList) do
		TkState.parts[part] = i
		TkState.partSet[part] = true
	end
end

local function tkTick()
	if State.unloaded then
		return
	end
	local hrp = getHRP()
	if not hrp then
		return
	end
	local now = os.clock()
	local maxObjects = tonumber(UI:GetFeatureValue("TkMaxObjects")) or 15
	if now - TkState.lastScan > 0.5 then
		TkState.lastScan = now
		tkCollectParts(maxObjects)
	end
	local style = UI:GetFeatureValue("TkStyle") or "Circle"
	local radius = tonumber(UI:GetFeatureValue("TkRadius")) or 20
	local height = tonumber(UI:GetFeatureValue("TkHeight")) or 5
	local speed = tonumber(UI:GetFeatureValue("TkSpeed")) or 2
	local treeHeight = tonumber(UI:GetFeatureValue("TkTreeHeight")) or 20
	local rotX = tonumber(UI:GetFeatureValue("TkRotX")) or 0
	local rotY = tonumber(UI:GetFeatureValue("TkRotY")) or 0
	local rotZ = tonumber(UI:GetFeatureValue("TkRotZ")) or 0
	local rotCF = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))
	local lookAtMe = UI:GetFeatureValue("TkLookAtMe") ~= false
	local crazy = UI:GetFeatureValue("TkCrazyRadius") == true
	local elapsed = os.clock()
	local total = 0
	for _ in pairs(TkState.partSet) do
		total += 1
	end
	local idx = 0
	for part in pairs(TkState.parts) do
		idx += 1
		if part.Parent and not part.Anchored then
			local offset = tkShapeOffset(style, idx, total, elapsed, speed, radius, height, treeHeight)
			if crazy then
				offset = Vector3.new(offset.X * (0.5 + math.random() * 1.2), offset.Y, offset.Z * (0.5 + math.random() * 1.2))
			end
			local worldPos = hrp.CFrame:PointToWorldSpace(offset)
			local bp = part:FindFirstChild("C11K_TK_BP")
			if not bp then
				bp = Instance.new("BodyPosition")
				bp.Name = "C11K_TK_BP"
				bp.MaxForce = Vector3.new(1e7, 1e7, 1e7)
				bp.P = 50000
				bp.D = 1500
				bp.Parent = part
			end
			bp.Position = worldPos
			local bg = part:FindFirstChild("C11K_TK_BG")
			if not bg then
				bg = Instance.new("BodyGyro")
				bg.Name = "C11K_TK_BG"
				bg.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
				bg.P = 50000
				bg.Parent = part
			end
			if lookAtMe then
				bg.CFrame = CFrame.lookAt(worldPos, hrp.Position) * rotCF
			else
				bg.CFrame = CFrame.new(worldPos) * rotCF
			end
			if idx % 8 == 0 then
				fireRemote(Remotes.SetNetworkOwner, part, hrp.CFrame)
			end
		else
			tkDestroyMovers(part)
		end
	end
end

local tkSec = UI:CreateSection(Tabs.Telekinesis, "Telekinesis", "Spawn edilmiş toy'ları ve tutulan nesneyi şekillerde döndürür")
UI:AddToggle(tkSec, {
	Name = "Telekinesis",
	Desc = "SpawnedInToys içindeki hareketli parçaları seçilen şekilde konumlandırır",
	Flag = "Telekinesis",
	Default = false,
	Callback = function(v)
		if v then
			TkState.lastScan = 0
			if TkState.conn then
				TkState.conn:Disconnect()
			end
			TkState.conn = RunService.Heartbeat:Connect(tkTick)
		else
			tkCleanup()
		end
	end,
})
UI:AddDropdown(tkSec, {
	Name = "Şekil",
	Flag = "TkStyle",
	Options = { "Circle", "Circle Up Down", "Square", "Heart", "Tornado", "Infinity", "Christmas Tree", "Wings" },
	Default = "Circle",
})
UI:AddSlider(tkSec, {
	Name = "Yarıçap",
	Flag = "TkRadius",
	Min = 5,
	Max = 60,
	Default = 20,
})
UI:AddSlider(tkSec, {
	Name = "Yükseklik",
	Flag = "TkHeight",
	Min = 0,
	Max = 40,
	Default = 5,
})
UI:AddSlider(tkSec, {
	Name = "Hız",
	Flag = "TkSpeed",
	Min = 0.5,
	Max = 10,
	Default = 2,
	Step = 0.5,
})
UI:AddSlider(tkSec, {
	Name = "Maksimum Nesne",
	Flag = "TkMaxObjects",
	Min = 1,
	Max = 50,
	Default = 15,
})
UI:AddSlider(tkSec, {
	Name = "Ağaç Yüksekliği (Christmas Tree)",
	Flag = "TkTreeHeight",
	Min = 1,
	Max = 100,
	Default = 20,
})
UI:AddSlider(tkSec, {
	Name = "Dönüş X (Derece)",
	Flag = "TkRotX",
	Min = -180,
	Max = 180,
	Default = 0,
})
UI:AddSlider(tkSec, {
	Name = "Dönüş Y (Derece)",
	Flag = "TkRotY",
	Min = -180,
	Max = 180,
	Default = 0,
})
UI:AddSlider(tkSec, {
	Name = "Dönüş Z (Derece)",
	Flag = "TkRotZ",
	Min = -180,
	Max = 180,
	Default = 0,
})
UI:AddToggle(tkSec, {
	Name = "Bana Bak (Look At Me)",
	Desc = "Nesneleri karakterine doğru döndürür",
	Flag = "TkLookAtMe",
	Default = true,
})
UI:AddToggle(tkSec, {
	Name = "Crazy Radius",
	Desc = "Nesnelerin yarıçapına sürekli rastgele sapma ekler",
	Flag = "TkCrazyRadius",
	Default = false,
})

local freezeSec = UI:CreateSection(Tabs.Telekinesis, "Freeze Objects", "Yakındaki nesneleri dondurma")
UI:AddButton(freezeSec, {
	Name = "En Yakın Nesneyi Dondur",
	Callback = function()
		local hrp = getHRP()
		if not hrp then
			return
		end
		local best, bestDist = nil, 30
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Parent and not obj.Anchored and not obj:IsDescendantOf(LocalPlayer.Character) then
				if obj.Name ~= "Baseplate" and obj.Name ~= "Terrain" then
					local d = (obj.Position - hrp.Position).Magnitude
					if d < bestDist then
						best, bestDist = obj, d
					end
				end
			end
		end
		if best then
			best.Anchored = true
			best.AssemblyLinearVelocity = Vector3.zero
			best.AssemblyAngularVelocity = Vector3.zero
			TkState.frozenBase[best] = best.CFrame
			if not table.find(TkState.frozen, best) then
				table.insert(TkState.frozen, best)
			end
			if UI:GetFeatureValue("FreezeHighlight") ~= false then
				local hl = best:FindFirstChild("C11K_FreezeHL") or Instance.new("Highlight")
				hl.Name = "C11K_FreezeHL"
				hl.Adornee = best
				hl.FillColor = Theme.Accent
				hl.FillTransparency = 0.6
				hl.OutlineColor = Theme.Text
				hl.Parent = best
			end
			UI:Notify("C11K_FTAP", "Donduruldu: " .. best.Name, 2)
		else
			UI:Notify("C11K_FTAP", "30 stud içinde dondurulabilir nesne bulunamadı.", 2, Theme.Warning)
		end
	end,
})
UI:AddButton(freezeSec, {
	Name = "Dondurulmuş Nesneleri Bırak",
	Callback = function()
		for _, part in ipairs(TkState.frozen) do
			if part and part.Parent then
				part.Anchored = false
				local hl = part:FindFirstChild("C11K_FreezeHL")
				if hl then
					hl:Destroy()
				end
			end
		end
		TkState.frozen = {}
		TkState.frozenBase = {}
		TkState.freezeMainPart = nil
		UI:Notify("C11K_FTAP", "Dondurulmuş nesneler serbest bırakıldı.", 2)
	end,
})
UI:AddToggle(freezeSec, {
	Name = "Dondurulanları Highlight'la",
	Desc = "Dondurulmuş nesneleri vurgular",
	Flag = "FreezeHighlight",
	Default = true,
})

do
	local function findGrabbedPart()
		local root = workspace:FindFirstChild("GrabParts")
		local gp = root and root:FindFirstChild("GrabPart")
		if not gp then
			return nil
		end
		for _, cls in ipairs({ "WeldConstraint", "Weld", "ManualWeld" }) do
			local weld = gp:FindFirstChildOfClass(cls)
			if weld then
				local p1 = weld.Part1
				local p0 = weld.Part0
				if p1 and p1 ~= gp then
					return p1
				end
				if p0 and p0 ~= gp then
					return p0
				end
			end
		end
		return nil
	end

	local function freezePart(part, announce)
		if not part or not part:IsA("BasePart") or not part.Parent then
			return false
		end
		if not TkState.frozenBase[part] then
			TkState.frozenBase[part] = part.CFrame
		end
		pcall(function()
			part.Anchored = true
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end)
		if not table.find(TkState.frozen, part) then
			table.insert(TkState.frozen, part)
		end
		if UI:GetFeatureValue("FreezeHighlight") ~= false then
			local hl = part:FindFirstChild("C11K_FreezeHL")
			if not hl then
				hl = Instance.new("Highlight")
				hl.Name = "C11K_FreezeHL"
				hl.Adornee = part
				hl.FillColor = Theme.Accent
				hl.FillTransparency = 0.6
				hl.OutlineColor = Theme.Text
				hl.Parent = part
			end
		end
		if announce then
			UI:Notify("C11K_FTAP", "Donduruldu: " .. tostring(part.Name), 2)
		end
		return true
	end

	local function unfreezePart(part)
		if part and part.Parent then
			pcall(function()
				part.Anchored = false
			end)
			local hl = part:FindFirstChild("C11K_FreezeHL")
			if hl then
				hl:Destroy()
			end
		end
		TkState.frozenBase[part] = nil
	end

	local function clearAllFrozen()
		for _, part in ipairs(TkState.frozen) do
			unfreezePart(part)
		end
		for part in pairs(TkState.frozenBase) do
			unfreezePart(part)
		end
		TkState.frozen = {}
		TkState.frozenBase = {}
		TkState.freezeMainPart = nil
		TkState.freezeAngle = 0
	end

	UI:AddButton(freezeSec, {
		Name = "Tutulan Nesneyi Dondur (Freeze Hold Object)",
		Accent = true,
		Callback = function()
			local part = findGrabbedPart()
			if freezePart(part, true) then
				TkState.freezeMainPart = part
			else
				UI:Notify("C11K_FTAP", "Tutulan bir nesne bulunamadı.", 2, Theme.Warning)
			end
		end,
	})
	UI:AddButton(freezeSec, {
		Name = "Ana Parçayı Seç (Set Main Part)",
		Callback = function()
			local part = findGrabbedPart()
			if not part or not part.Parent then
				part = TkState.frozen[1]
			end
			if not part and TkState.frozen[1] then
				part = TkState.frozen[1]
			end
			if part and part.Parent then
				freezePart(part, false)
				TkState.freezeMainPart = part
				UI:Notify("C11K_FTAP", "Ana parça: " .. tostring(part.Name), 2, Theme.Success)
			else
				UI:Notify("C11K_FTAP", "Ana parça için tutulan/dondurulmuş nesne yok.", 2, Theme.Warning)
			end
		end,
	})
	UI:AddButton(freezeSec, {
		Name = "Ana Parçayı Sıfırla (Reset Main Part)",
		Callback = function()
			TkState.freezeMainPart = nil
			UI:Notify("C11K_FTAP", "Ana parça sıfırlandı.", 1.5)
		end,
	})
	UI:AddButton(freezeSec, {
		Name = "Tüm Dondurmaları Sıfırla (Reset Freeze Grabs)",
		Callback = function()
			clearAllFrozen()
			UI:Notify("C11K_FTAP", "Tüm dondurmalar sıfırlandı.", 2)
		end,
	})
	UI:AddToggle(freezeSec, {
		Name = "Auto Recover (Donmayı Koru)",
		Desc = "Dondurulmuş nesneler 6 stud'dan fazla sürüklenirse eski konumuna geri çeker",
		Flag = "FreezeAutoRecover",
		Default = false,
		Callback = function(v)
			if not v and TkState.freezeAutoRecoverTask then
				TkState.freezeAutoRecoverTask.active = false
				TkState.freezeAutoRecoverTask = nil
				return
			end
			if v then
				if TkState.freezeAutoRecoverTask then
					TkState.freezeAutoRecoverTask.active = false
				end
				local token = { active = true }
				TkState.freezeAutoRecoverTask = token
				task.spawn(function()
					while token.active and UI:GetFeatureValue("FreezeAutoRecover") and not State.unloaded do
						if not UI:GetFeatureValue("FreezeRotate") then
							local mainPart = TkState.freezeMainPart
							for part, base in pairs(TkState.frozenBase) do
								if part and part.Parent then
									local dist = (part.Position - base.Position).Magnitude
									if dist > 6 then
										pcall(function()
											if UI:GetFeatureValue("FreezeLookAtMain") ~= false and mainPart and mainPart.Parent and part ~= mainPart then
												part.CFrame = CFrame.lookAt(base.Position, mainPart.Position)
											else
												part.CFrame = base
											end
											part.AssemblyLinearVelocity = Vector3.zero
											part.AssemblyAngularVelocity = Vector3.zero
										end)
									end
								end
							end
						end
						task.wait(0.2)
					end
				end)
			end
		end,
	})
	UI:AddToggle(freezeSec, {
		Name = "Look At Main Part",
		Desc = "Auto Recover sırasında nesneleri ana parçaya döndürür",
		Flag = "FreezeLookAtMain",
		Default = true,
	})
	UI:AddToggle(freezeSec, {
		Name = "Rotate (Dondurulmuşları Döndür)",
		Desc = "Dondurulmuş nesneleri kendi eksenlerinde döndürür",
		Flag = "FreezeRotate",
		Default = false,
		Callback = function(v)
			if v then
				if TkState.freezeRotateConn then
					TkState.freezeRotateConn:Disconnect()
					TkState.freezeRotateConn = nil
				end
				TkState.freezeAngle = 0
				TkState.freezeRotateConn = RunService.Heartbeat:Connect(function(dt)
					if not UI:GetFeatureValue("FreezeRotate") then
						return
					end
					local speed = tonumber(UI:GetFeatureValue("FreezeRotateSpeed")) or 1
					TkState.freezeAngle += speed * dt * 0.5
					for part, base in pairs(TkState.frozenBase) do
						if part and part.Parent then
							pcall(function()
								part.CFrame = base * CFrame.Angles(0, TkState.freezeAngle, 0)
							end)
						end
					end
				end)
			else
				if TkState.freezeRotateConn then
					TkState.freezeRotateConn:Disconnect()
					TkState.freezeRotateConn = nil
				end
				for part, base in pairs(TkState.frozenBase) do
					if part and part.Parent then
						TkState.frozenBase[part] = part.CFrame
					end
				end
				TkState.freezeAngle = 0
			end
		end,
	})
	UI:AddSlider(freezeSec, {
		Name = "Rotate Speed",
		Flag = "FreezeRotateSpeed",
		Min = 0.1,
		Max = 10,
		Default = 1,
		Step = 0.1,
	})
	UI:AddToggle(freezeSec, {
		Name = "Freeze Blobman (Rakip)",
		Desc = "Yakındaki rakip Blobman araçlarını dondurur",
		Flag = "FreezeBlobman",
		Default = false,
		Callback = function(v)
			if not v then
				if TkState.freezeBlobmanTask then
					TkState.freezeBlobmanTask.active = false
					TkState.freezeBlobmanTask = nil
				end
				for part, anchored in pairs(TkState.freezeBlobmanSaved) do
					if part and part.Parent then
						pcall(function()
							part.Anchored = anchored
						end)
					end
				end
				TkState.freezeBlobmanSaved = {}
				return
			end
			if TkState.freezeBlobmanTask then
				TkState.freezeBlobmanTask.active = false
			end
			local token = { active = true }
			TkState.freezeBlobmanTask = token
			task.spawn(function()
				while token.active and UI:GetFeatureValue("FreezeBlobman") and not State.unloaded do
					local myHRP = getHRP()
					if myHRP then
						for _, plr in ipairs(Players:GetPlayers()) do
							if plr ~= LocalPlayer then
								local folder = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
								if folder then
									for _, model in ipairs(folder:GetChildren()) do
										if model.Name == "CreatureBlobman" then
											local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
											local ok, near = pcall(function()
												return root and (root.Position - myHRP.Position).Magnitude <= 45
											end)
											if ok and near then
												local parts = { root }
												local seat = model:FindFirstChild("VehicleSeat") or model:FindFirstChildWhichIsA("VehicleSeat", true)
												if seat then
													table.insert(parts, seat)
												end
												for _, part in ipairs(parts) do
													if part and part:IsA("BasePart") and not TkState.freezeBlobmanSaved[part] then
														TkState.freezeBlobmanSaved[part] = part.Anchored
														pcall(function()
															part.Anchored = true
														end)
													end
												end
											end
										end
									end
								end
							end
						end
					end
					task.wait(0.2)
				end
			end)
		end,
	})

	local function stopControlObject()
		if TkState.controlTask then
			TkState.controlTask.active = false
			TkState.controlTask = nil
		end
		for _, key in ipairs({ "controlBP", "controlBG" }) do
			local obj = TkState[key]
			if obj and obj.Parent then
				pcall(function()
					obj:Destroy()
				end)
			end
			TkState[key] = nil
		end
		TkState.controlTarget = nil
	end

	local function findControlTarget()
		local grabbed = findGrabbedPart()
		if grabbed and grabbed:IsA("BasePart") then
			return grabbed
		end
		local mouse
		pcall(function()
			mouse = LocalPlayer:GetMouse()
		end)
		local target = mouse and mouse.Target
		local myChar = getChar()
		if target and target:IsA("BasePart") and target.Name ~= "Baseplate" and not (myChar and target:IsDescendantOf(myChar)) then
			return target
		end
		return nil
	end

	UI:AddToggle(freezeSec, {
		Name = "Control Object (Nesne Kontrolü)",
		Desc = "Tutulan nesneyi veya fareyle hedeflenen parçayı kameranın önünde hareket ettirir",
		Flag = "TkControlObject",
		Default = false,
		Callback = function(v)
			stopControlObject()
			if not v then
				return
			end
			local token = { active = true }
			TkState.controlTask = token
			task.spawn(function()
				while token.active and UI:GetFeatureValue("TkControlObject") and not State.unloaded do
					local cam = workspace.CurrentCamera
					if not cam then
						break
					end
					local target = TkState.controlTarget
					if not target or not target.Parent then
						target = findControlTarget()
						if TkState.controlTarget ~= target then
							for _, key in ipairs({ "controlBP", "controlBG" }) do
								local old = TkState[key]
								if old and old.Parent then
									old:Destroy()
								end
								TkState[key] = nil
							end
							TkState.controlTarget = target
						end
						if target then
							TkState.controlBP = Instance.new("BodyPosition")
							TkState.controlBP.Name = "C11K_TkControlBP"
							TkState.controlBP.MaxForce = Vector3.new(1e7, 1e7, 1e7)
							TkState.controlBP.P = 50000
							TkState.controlBP.D = 1500
							TkState.controlBP.Parent = target
							TkState.controlBG = Instance.new("BodyGyro")
							TkState.controlBG.Name = "C11K_TkControlBG"
							TkState.controlBG.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
							TkState.controlBG.P = 50000
							TkState.controlBG.D = 1500
							TkState.controlBG.Parent = target
						end
					end
					if target and target.Parent then
						local dist = tonumber(UI:GetFeatureValue("TkObjectDistance")) or 12
						local pos = cam.CFrame.Position + cam.CFrame.LookVector * dist
						local up = 0
						pcall(function()
							if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
								up += 1
							end
							if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
								up -= 1
							end
						end)
						if up ~= 0 then
							pos += Vector3.new(0, up * 4, 0)
						end
						fireRemote(Remotes.SetNetworkOwner, target, target.CFrame)
						if TkState.controlBP and TkState.controlBP.Parent == target then
							TkState.controlBP.Position = pos
						end
						if TkState.controlBG and TkState.controlBG.Parent == target then
							TkState.controlBG.CFrame = cam.CFrame.Rotation
						end
					end
					task.wait(0.03)
				end
				stopControlObject()
			end)
		end,
	})
	UI:AddSlider(freezeSec, {
		Name = "Kontrol Mesafesi",
		Flag = "TkObjectDistance",
		Min = 5,
		Max = 40,
		Default = 12,
	})
end
