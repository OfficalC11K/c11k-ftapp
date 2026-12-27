local Anti = {
	antiGrabConn = nil,
	antiGrabStart = nil,
	lastStruggle = 0,
	lastOcarina = 0,
	lastGucci = 0,
	ocarinaBusy = false,
	gucciSpawned = false,
	gucciSpawning = false,
	itemConn = nil,
	itemModel = nil,
	shurikenConn = nil,
	antiLagOn = false,
	autoAntiLagOn = false,
	autoAntiLagTriggered = false,
	autoAntiLagThreshold = 20,
	antiStickyOn = false,
	antiVoidOriginal = nil,
	antiBurnConn = nil,
	antiBurnOriginalCF = nil,
	antiExplosionConn = nil,
	antiPaintConns = {},
	antiRagdollConns = {},
	autoResetConn = nil,
	autoLeaveConn = nil,
	inputLagConn = nil,
	gucciToyConn = nil,
	dispatcherConn = nil,
}

local GucciAssetMap = {
	["Blobman"] = "CreatureBlobman",
	["Tractor"] = "TractorGreen",
	["Santa Sleigh"] = "SantaSleigh",
}

local ItemAssetMap = {
	["Spooky Candle"] = "SpookyCandle1",
	["Japanese Lantern"] = "JapaneseLantern",
	["Spray Can"] = "SprayCanWD",
}

local InputToyMap = {
	["Burger"] = "FoodHamburger",
	["Banana"] = "FoodBanana",
	["Coconut"] = "FoodCoconut",
	["Ocarina"] = "InstrumentWoodwindOcarina",
	["Pizza"] = "FoodPizzaCheese",
	["Cake"] = "FoodCakePink",
	["Donut"] = "FoodDonut",
	["Bread"] = "FoodBread",
}

local function getIsHeld()
	local char = getChar()
	if not char then
		return false
	end
	local isHeld = LocalPlayer:FindFirstChild("IsHeld")
	if isHeld and isHeld:IsA("BoolValue") and isHeld.Value then
		return true
	end
	local head = char:FindFirstChild("Head")
	local owner = head and head:FindFirstChild("PartOwner")
	return owner ~= nil and tostring(owner.Value) ~= ""
end

local function getExtinguishPart()
	local map = workspace:FindFirstChild("Map")
	local hole = map and map:FindFirstChild("Hole")
	local bigHole = hole and hole:FindFirstChild("PoisonBigHole")
	return bigHole and bigHole:FindFirstChild("ExtinguishPart")
end

local function trySeatlessOcarina()
	if Anti.ocarinaBusy then
		return false
	end
	local char = getChar()
	if not char or not isAlive(char) then
		return false
	end
	local hum = getHum(char)
	local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	local ocarina = toys and toys:FindFirstChild("InstrumentWoodwindOcarina")
	if not ocarina then
		local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
		if canSpawn and canSpawn.Value then
			Anti.ocarinaBusy = true
			task.spawn(function()
				invokeRemote(Remotes.SpawnToy, "InstrumentWoodwindOcarina", CFrame.new(1e5, 1e5, 1e5), Vector3.zero)
				task.wait(0.15)
				Anti.ocarinaBusy = false
			end)
		end
		return false
	end
	local holdPart = ocarina:FindFirstChild("HoldPart")
	local holdFunc = holdPart and holdPart:FindFirstChild("HoldItemRemoteFunction")
	if not holdFunc then
		return false
	end
	pcall(function()
		holdFunc:InvokeServer(ocarina, char)
	end)
	fireRemote(Remotes.DestroyToy, ocarina)
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		hum.AutoRotate = true
		if hum.Sit and not (hum.SeatPart and hum.SeatPart.Parent and hum.SeatPart.Parent.Name == "CreatureBlobman") then
			hum.Sit = false
		end
	end
	pcall(function()
		ContextActionService:UnbindAction("Escape")
		ContextActionService:UnbindAction("JumpRemover")
	end)
	for _, prt in ipairs(char:GetChildren()) do
		local owner = prt:FindFirstChild("PartOwner")
		if owner then
			owner.Value = ""
		end
	end
	return true
end

local function getGucciAsset()
	local label = UI:GetFeatureValue("GucciType") or "Blobman"
	return GucciAssetMap[label] or "CreatureBlobman"
end

local function tryGucciSeat()
	local char = getChar()
	if not char or not isAlive(char) then
		return false
	end
	local hrp = getHRP(char)
	local hum = getHum(char)
	if not hrp or not hum then
		return false
	end
	local asset = getGucciAsset()
	local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	local model = toys and toys:FindFirstChild(asset)
	if not model then
		local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
		if canSpawn and canSpawn.Value and not Anti.gucciSpawning then
			Anti.gucciSpawning = true
			task.spawn(function()
				invokeRemote(Remotes.SpawnToy, asset, hrp.CFrame * CFrame.new(0, 0, -4), Vector3.zero)
				Anti.gucciSpawned = true
				task.wait(0.25)
				Anti.gucciSpawning = false
			end)
		end
		return false
	end
	local seat = model:FindFirstChild("VehicleSeat") or model:FindFirstChildWhichIsA("VehicleSeat", true)
	if seat and hum.SeatPart ~= seat then
		pcall(function()
			hrp.CFrame = seat.CFrame + Vector3.new(0, 2, 0)
		end)
		task.wait(0.02)
		pcall(function()
			seat:Sit(hum)
		end)
	end
	return true
end

local function stopAntiGrab()
	if Anti.antiGrabConn then
		Anti.antiGrabConn:Disconnect()
		Anti.antiGrabConn = nil
	end
	Anti.antiGrabStart = nil
	local char = getChar()
	local hrp = getHRP(char)
	if hrp then
		hrp.Anchored = false
	end
	if Anti.gucciSpawned then
		local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
		local asset = getGucciAsset()
		local model = toys and toys:FindFirstChild(asset)
		if model then
			fireRemote(Remotes.DestroyToy, model)
		end
		Anti.gucciSpawned = false
	end
end

local function antiGrabTick()
	if State.unloaded then
		return
	end
	local char = getChar()
	if not char or not isAlive(char) then
		Anti.antiGrabStart = nil
		return
	end
	local hrp = getHRP(char)
	local hum = getHum(char)
	if not hrp or not hum then
		return
	end
	local mode = UI:GetFeatureValue("AntiGrabMode") or "Combined (Best)"
	if not getIsHeld() then
		Anti.antiGrabStart = nil
		hrp.Anchored = false
		return
	end
	if not Anti.antiGrabStart then
		Anti.antiGrabStart = os.clock()
	end
	local elapsed = os.clock() - Anti.antiGrabStart
	local now = os.clock()

	if now - Anti.lastStruggle >= 0.033 then
		Anti.lastStruggle = now
		fireRemote(Remotes.Struggle, LocalPlayer)
		if mode ~= "Anchor + Move" then
			fireRemote(Remotes.RagdollRemote, hrp, 0)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hum.AutoRotate = true
		if hum.Sit and not (hum.SeatPart and hum.SeatPart.Parent and hum.SeatPart.Parent.Name == "CreatureBlobman") then
			hum.Sit = false
		end
	end

	if mode == "Anchor + Move" then
		hrp.Anchored = true
		hrp.CFrame = hrp.CFrame + hum.MoveDirection * 0.43
	elseif mode == "Combined (Best)" or mode == "Struggle + Ragdoll" then
		hrp.CFrame = hrp.CFrame + hum.MoveDirection * 0.43
	end

	local wantOcarina = (mode == "Seatless Gucci") or (mode == "Combined (Best)" and elapsed < 1.0)
	local wantGucci = (mode == "Gucci Toy") or (mode == "Combined (Best)" and elapsed >= 0.9)

	if wantOcarina and elapsed > 0.18 and now - Anti.lastOcarina > 0.5 then
		Anti.lastOcarina = now
		trySeatlessOcarina()
	end
	if wantGucci and elapsed > 0.5 and now - Anti.lastGucci > 0.5 then
		Anti.lastGucci = now
		tryGucciSeat()
	end
end

local function refreshAntiStickyScript()
	local ps = LocalPlayer:FindFirstChild("PlayerScripts")
	local sticky = ps and ps:FindFirstChild("StickyPartsTouchDetection")
	local beam = ps and ps:FindFirstChild("CharacterAndBeamMove")
	local disableSticky = Anti.antiLagOn or Anti.autoAntiLagTriggered or Anti.antiStickyOn
	if sticky then
		sticky.Enabled = not disableSticky
	end
	if beam then
		beam.Enabled = not (Anti.antiLagOn or Anti.autoAntiLagTriggered)
	end
end

local function clearBeamVisuals()
	local grabParts = workspace:FindFirstChild("GrabParts")
	if not grabParts then
		return
	end
	for _, gp in ipairs(grabParts:GetChildren()) do
		local bp = gp:FindFirstChild("BeamPart")
		if bp then
			for _, obj in ipairs(bp:GetChildren()) do
				if obj:IsA("Beam") or obj:IsA("Trail") or obj:IsA("ParticleEmitter") or obj:IsA("PointLight") then
					pcall(function()
						obj:Destroy()
					end)
				end
			end
		end
	end
end

do
	local frames = 0
	local last = os.clock()
	local lowTime = 0
	local highTime = 0
	trackConn(RunService.RenderStepped:Connect(function()
		frames += 1
		local now = os.clock()
		local dt = now - last
		if dt >= 1 then
			local fps = frames / dt
			frames = 0
			last = now
			if Anti.autoAntiLagOn and Anti.autoAntiLagMethod ~= "Sadece Spam" then
				if fps < Anti.autoAntiLagThreshold then
					lowTime += dt
					highTime = 0
					if lowTime >= 1.5 and not Anti.autoAntiLagTriggered then
						Anti.autoAntiLagTriggered = true
						refreshAntiStickyScript()
						clearBeamVisuals()
					end
				elseif fps > Anti.autoAntiLagThreshold + 10 then
					highTime += dt
					lowTime = 0
					if highTime >= 5 and Anti.autoAntiLagTriggered then
						Anti.autoAntiLagTriggered = false
						refreshAntiStickyScript()
					end
				end
			end
		end
	end))
end

local antiGrabSec = UI:CreateSection(Tabs.Anti, "Anti-Grab (Birleşik)", "Struggle, RagdollRemote, CFrame ve Gucci korumalarını tek modda birleştirir")
UI:AddToggle(antiGrabSec, {
	Name = "Anti-Grab (Combined)",
	Desc = "IsHeld/PartOwner algılanınca Struggle + RagdollRemote + CFrame + Seatless Gucci + Gucci toy",
	Flag = "AntiGrab",
	Default = false,
	Callback = function(v)
		if v then
			if Anti.antiGrabConn then
				Anti.antiGrabConn:Disconnect()
			end
			Anti.lastStruggle = 0
			Anti.antiGrabConn = RunService.Heartbeat:Connect(antiGrabTick)
		else
			stopAntiGrab()
		end
	end,
})
UI:AddDropdown(antiGrabSec, {
	Name = "Anti-Grab Modu",
	Desc = "Combined (Best) = tüm teknikler; diğerleri tek tek",
	Flag = "AntiGrabMode",
	Options = { "Combined (Best)", "Struggle + Ragdoll", "Seatless Gucci", "Gucci Toy", "Anchor + Move" },
	Default = "Combined (Best)",
})
UI:AddDropdown(antiGrabSec, {
	Name = "Gucci Türü",
	Desc = "Gucci anti-grab için toy türü",
	Flag = "GucciType",
	Options = { "Blobman", "Tractor", "Santa Sleigh" },
	Default = "Blobman",
})
UI:AddToggle(antiGrabSec, {
	Name = "Gucci Toy Modu (Sürekli)",
	Desc = "Sürekli Gucci toy'una oturmaya çalışır (sürekli koruma)",
	Flag = "GucciToy",
	Default = false,
	Callback = function(v)
		if v then
			if Anti.gucciToyConn then
				Anti.gucciToyConn:Disconnect()
			end
			Anti.gucciToyConn = task.spawn(function()
				while UI:GetFeatureValue("GucciToy") and not State.unloaded do
					pcall(tryGucciSeat)
					task.wait(0.25)
				end
			end)
		elseif Anti.gucciToyConn then
			Anti.gucciToyConn = nil
		end
	end,
})

local antiKickSec = UI:CreateSection(Tabs.Anti, "Anti-Kick", "Item, shuriken ve EndGrabEarly korumaları")
UI:AddToggle(antiKickSec, {
	Name = "Anti-Kick [Item]",
	Desc = "Seçili toy'u (Spooky Candle vb.) HRP/PCLD üzerinde tutarak anti-kick denemesi",
	Flag = "AntiKickItem",
	Default = false,
	Callback = function(v)
		if not v and Anti.itemConn then
			Anti.itemConn = nil
			local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
			if toys then
				for _, c in ipairs(toys:GetChildren()) do
					if c.Name == "C11K_AntiKickItem" then
						fireRemote(Remotes.DestroyToy, c)
					end
				end
			end
			return
		end
		if v then
			if Anti.itemConn then
				Anti.itemConn = nil
			end
			Anti.itemConn = task.spawn(function()
				local lastSpawn = 0
				while UI:GetFeatureValue("AntiKickItem") and not State.unloaded do
					local char = getChar()
					local hrp = getHRP(char)
					local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
					if char and isAlive(char) and hrp and toys then
						local item = toys:FindFirstChild("C11K_AntiKickItem")
						if not item then
							local asset = ItemAssetMap[UI:GetFeatureValue("AntiKickItemType") or "Spooky Candle"] or "SpookyCandle1"
							local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
							if (not canSpawn or canSpawn.Value) and os.clock() - lastSpawn > 0.5 then
								lastSpawn = os.clock()
								invokeRemote(Remotes.SpawnToy, asset, hrp.CFrame * CFrame.new(0, 0, 8), Vector3.zero)
							end
							for _, c in ipairs(toys:GetChildren()) do
								if c.Name == asset and c:IsA("Model") then
									c.Name = "C11K_AntiKickItem"
									item = c
									break
								end
							end
						end
						if item then
							local targetPart = findPCLD(hrp) or hrp:FindFirstChild("FirePlayerPart") or hrp
							local hitbox = item:FindFirstChild("Hitbox") or item:FindFirstChild("SoundPart") or item:FindFirstChildWhichIsA("BasePart", true)
							if hitbox then
								if not hitbox:FindFirstChild("PartOwner") or hitbox.PartOwner.Value ~= LocalPlayer.Name then
									fireRemote(Remotes.SetNetworkOwner, hitbox, hitbox.CFrame)
								end
								hitbox.CFrame = targetPart.CFrame
								hitbox.AssemblyLinearVelocity = Vector3.zero
								hitbox.AssemblyAngularVelocity = Vector3.zero
							end
							for _, prt in ipairs(item:GetDescendants()) do
								if prt:IsA("BasePart") then
									prt.CanCollide = false
									prt.Transparency = 0.8
									prt.Color = Color3.fromRGB(0, 255, 255)
								end
							end
						end
					end
					task.wait(0.1)
				end
			end)
		end
	end,
})
UI:AddDropdown(antiKickSec, {
	Name = "Anti-Kick Item Türü",
	Flag = "AntiKickItemType",
	Options = { "Spooky Candle", "Japanese Lantern", "Spray Can" },
	Default = "Spooky Candle",
})
UI:AddToggle(antiKickSec, {
	Name = "Anti-Kick [Shuriken]",
	Desc = "NinjaShuriken'i karaktere Stick ederek anti-kick denemesi",
	Flag = "AntiKickShuriken",
	Default = false,
	Callback = function(v)
		if not v and Anti.shurikenConn then
			Anti.shurikenConn = nil
			local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
			if toys then
				for _, c in ipairs(toys:GetChildren()) do
					if c.Name == "C11K_AntiKick" then
						fireRemote(Remotes.DestroyToy, c)
					end
				end
			end
			return
		end
		if v then
			if Anti.shurikenConn then
				Anti.shurikenConn = nil
			end
			Anti.shurikenConn = task.spawn(function()
				local lastSpawn = 0
				while UI:GetFeatureValue("AntiKickShuriken") and not State.unloaded do
					local char = getChar()
					local hrp = getHRP(char)
					local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
					if char and isAlive(char) and hrp and toys then
						local kunai = toys:FindFirstChild("C11K_AntiKick")
						if not kunai then
							local existing = toys:FindFirstChild("NinjaShuriken")
							if existing then
								existing.Name = "C11K_AntiKick"
								kunai = existing
							else
								local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
								if (not canSpawn or canSpawn.Value) and os.clock() - lastSpawn > 0.7 then
									lastSpawn = os.clock()
									invokeRemote(Remotes.SpawnToy, "NinjaShuriken", hrp.CFrame * CFrame.new(0, 12, 20), Vector3.zero)
								end
							end
						end
						if kunai then
							local sticky = kunai:FindFirstChild("StickyPart")
							local sound = kunai:FindFirstChild("SoundPart")
							local firePart = hrp:FindFirstChild("FirePlayerPart") or hrp
							if sticky then
								if sticky.Position and (sticky.Position - hrp.Position).Magnitude > 20 then
									fireRemote(Remotes.DestroyToy, kunai)
								else
									if sound and (not sound:FindFirstChild("PartOwner") or sound.PartOwner.Value ~= LocalPlayer.Name) then
										fireRemote(Remotes.SetNetworkOwner, sound, sound.CFrame)
									end
									fireRemote(Remotes.StickyPartEvent, sticky, firePart, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)))
									for _, prt in ipairs(kunai:GetChildren()) do
										if prt:IsA("BasePart") then
											prt.CanTouch = false
											prt.CanCollide = false
											prt.CanQuery = false
											prt.Transparency = 1
										end
									end
								end
							end
						end
					end
					task.wait(0.25)
				end
			end)
		end
	end,
})
UI:AddToggle(antiKickSec, {
	Name = "Block EndGrabEarly (Deneysel)",
	Desc = "GrabEvents.EndGrabEarly remote'unu geçici olarak devre dışı bırakır (orijinali geri yüklenebilir)",
	Flag = "DisableEndGrabEarly",
	Default = false,
	Callback = function(v)
		local ge = Remotes.GrabEvents
		if not ge then
			return
		end
		if v then
			if not Anti.endGrabOriginal then
				local cur = ge:FindFirstChild("EndGrabEarly")
				if cur then
					Anti.endGrabOriginal = cur
					local fake = Instance.new("RemoteEvent")
					fake.Name = "EndGrabEarly"
					fake.Parent = ge
					cur.Parent = nil
					Remotes.EndGrabEarly = fake
				end
			end
		elseif Anti.endGrabOriginal then
			local fake = ge:FindFirstChild("EndGrabEarly")
			if fake and fake ~= Anti.endGrabOriginal then
				fake:Destroy()
			end
			Anti.endGrabOriginal.Parent = ge
			Remotes.EndGrabEarly = Anti.endGrabOriginal
			Anti.endGrabOriginal = nil
		end
	end,
})
UI:AddToggle(antiKickSec, {
	Name = "Anti-Kick [Pencil]",
	Desc = "ToolPencil'i Torso'ya StickyPartEvent ile bağlar",
	Flag = "AntiKickPencil",
	Default = false,
	Callback = function(v)
		if not v and Anti.pencilTask then
			Anti.pencilTask = nil
			local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
			if toys then
				for _, c in ipairs(toys:GetChildren()) do
					if c.Name == "C11K_AntiKickPencil" or c.Name == "PencilDDD" then
						fireRemote(Remotes.DestroyToy, c)
					end
				end
			end
			return
		end
		if v then
			if Anti.pencilTask then
				Anti.pencilTask = nil
			end
			Anti.pencilTask = task.spawn(function()
				local lastSpawn = 0
				while UI:GetFeatureValue("AntiKickPencil") and not State.unloaded do
					local char = getChar()
					local hrp = getHRP(char)
					local torso = char and (char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
					local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
					if char and isAlive(char) and hrp and torso and toys then
						local pencil = toys:FindFirstChild("C11K_AntiKickPencil")
						if not pencil then
							local existing = toys:FindFirstChild("ToolPencil")
							if existing then
								existing.Name = "C11K_AntiKickPencil"
								pencil = existing
							else
								local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
								if (not canSpawn or canSpawn.Value) and os.clock() - lastSpawn > 0.7 then
									lastSpawn = os.clock()
									invokeRemote(Remotes.SpawnToy, "ToolPencil", hrp.CFrame * CFrame.new(0, 0, 12), Vector3.zero)
								end
							end
						end
						if pencil then
							local sticky = pencil:FindFirstChild("StickyPart")
							local sound = pencil:FindFirstChild("SoundPart")
							if sticky then
								if sticky.Position and (sticky.Position - hrp.Position).Magnitude > 20 then
									fireRemote(Remotes.DestroyToy, pencil)
								else
									if sound and (not sound:FindFirstChild("PartOwner") or sound.PartOwner.Value ~= LocalPlayer.Name) then
										fireRemote(Remotes.SetNetworkOwner, sound, sound.CFrame)
									end
									local weld = sticky:FindFirstChild("StickyWeld")
									if not weld or weld.Part1 ~= torso then
										fireRemote(Remotes.StickyPartEvent, sticky, torso, CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0))
									end
									for _, prt in ipairs(pencil:GetDescendants()) do
										if prt:IsA("BasePart") then
											prt.CanQuery = false
											prt.CanCollide = false
											prt.CanTouch = false
										end
									end
								end
							end
						end
					end
					task.wait(0.25)
				end
			end)
		end
	end,
})

local protectionSec = UI:CreateSection(Tabs.Anti, "Diğer Korumalar", "Anti-Void, Anti-Burn, Anti-Explosion, Anti-Paint, Anti-Sticky, Anti-Ragdoll")
UI:AddToggle(protectionSec, {
	Name = "Anti-Lag (Derin)",
	Desc = "CharacterAndBeamMove ve StickyPartsTouchDetection scriptlerini devre dışı bırakır",
	Flag = "AntiLag",
	Default = false,
	Callback = function(v)
		Anti.antiLagOn = v
		refreshAntiStickyScript()
		if v then
			clearBeamVisuals()
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Auto Anti-Lag",
	Desc = "FPS belirli bir eşiğin altına düşerse Anti-Lag'i otomatik açar",
	Flag = "AutoAntiLag",
	Default = false,
	Callback = function(v)
		Anti.autoAntiLagOn = v
		if not v then
			Anti.autoAntiLagTriggered = false
			refreshAntiStickyScript()
		end
	end,
})
UI:AddSlider(protectionSec, {
	Name = "Auto Anti-Lag FPS Eşiği",
	Desc = "Bu FPS değerinin altına düşünce tetiklenir",
	Flag = "AutoAntiLagFps",
	Min = 10,
	Max = 60,
	Default = 20,
	Callback = function(v)
		Anti.autoAntiLagThreshold = v
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Void",
	Desc = "workspace.FallenPartsDestroyHeight değerini 0/0 yapar; kapatınca geri yükler",
	Flag = "AntiVoid",
	Default = false,
	Callback = function(v)
		if v then
			if Anti.antiVoidOriginal == nil then
				Anti.antiVoidOriginal = workspace.FallenPartsDestroyHeight
			end
			workspace.FallenPartsDestroyHeight = 0 / 0
		else
			workspace.FallenPartsDestroyHeight = Anti.antiVoidOriginal or -100
			Anti.antiVoidOriginal = nil
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Burn",
	Desc = "Yanarken ExtinguishPart'ı FirePlayerPart üzerine taşır ve firetouchinterest uygular",
	Flag = "AntiBurn",
	Default = false,
	Callback = function(v)
		if v then
			if Anti.antiBurnConn then
				Anti.antiBurnConn:Disconnect()
			end
			Anti.antiBurnConn = task.spawn(function()
				while UI:GetFeatureValue("AntiBurn") and not State.unloaded do
					local char = getChar()
					local hrp = getHRP(char)
					local ep = getExtinguishPart()
					if char and hrp and ep then
						local fp = char:FindFirstChild("FirePlayerPart") or hrp
						local burning = false
						local canBurn = fp:FindFirstChild("CanBurn")
						if canBurn and canBurn.Value then
							burning = true
						end
						if fp:FindFirstChild("FireLight") or fp:FindFirstChild("FireParticleEmitter") then
							burning = true
						end
						if burning then
							if not Anti.antiBurnOriginalCF then
								Anti.antiBurnOriginalCF = ep.CFrame
							end
							ep.CFrame = fp.CFrame
							if firetouchinterest then
								pcall(function()
									firetouchinterest(fp, ep, 0)
									firetouchinterest(fp, ep, 1)
								end)
							end
						end
					end
					task.wait(0.05)
				end
				if Anti.antiBurnOriginalCF then
					local ep = getExtinguishPart()
					if ep then
						ep.CFrame = Anti.antiBurnOriginalCF
					end
					Anti.antiBurnOriginalCF = nil
				end
			end)
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Explosion",
	Desc = "Yakınında (20 stud) yeni Part oluşunca HRP'yi kısa süre anchor'lar ve hızları sıfırlar",
	Flag = "AntiExplosion",
	Default = false,
	Callback = function(v)
		if not v and Anti.antiExplosionConn then
			Anti.antiExplosionConn:Disconnect()
			Anti.antiExplosionConn = nil
			return
		end
		if v then
			if Anti.antiExplosionConn then
				Anti.antiExplosionConn:Disconnect()
			end
			Anti.antiExplosionConn = workspace.ChildAdded:Connect(function(obj)
				if not UI:GetFeatureValue("AntiExplosion") then
					return
				end
				local char = getChar()
				local hrp = getHRP(char)
				local hum = getHum(char)
				if not char or not hrp or not hum or hum.Health <= 0 then
					return
				end
				if obj:IsA("BasePart") and (obj.Position - hrp.Position).Magnitude <= 20 then
					hrp.Anchored = true
					task.wait(0.01)
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					hrp.Anchored = false
				end
			end)
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Paint",
	Desc = "PaintPlayerPart nesnelerini siler ve yenilerini izleyerek temizler",
	Flag = "AntiPaint",
	Default = false,
	Callback = function(v)
		if v then
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then
					obj:Destroy()
				end
			end
			table.insert(Anti.antiPaintConns, workspace.DescendantAdded:Connect(function(obj)
				if UI:GetFeatureValue("AntiPaint") and obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then
					task.defer(function()
						if obj and obj.Parent then
							obj:Destroy()
						end
					end)
				end
			end))
		else
			for _, c in ipairs(Anti.antiPaintConns) do
				safeDisconnect(c)
			end
			Anti.antiPaintConns = {}
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Sticky",
	Desc = "StickyPartsTouchDetection LocalScript'ini devre dışı bırakır",
	Flag = "AntiSticky",
	Default = false,
	Callback = function(v)
		Anti.antiStickyOn = v
		refreshAntiStickyScript()
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Poison",
	Desc = "PoisonBigHole/PoisonSmallHole içindeki zararlı parçaların temasını ve scriptlerini kapatır",
	Flag = "AntiPoison",
	Default = false,
	Callback = function(v)
		local map = workspace:FindFirstChild("Map")
		local hole = map and map:FindFirstChild("Hole")
		if not hole then
			return
		end
		for _, folderName in ipairs({ "PoisonBigHole", "PoisonSmallHole" }) do
			local folder = hole:FindFirstChild(folderName)
			if folder then
				for _, obj in ipairs(folder:GetDescendants()) do
					if obj:IsA("Script") or obj:IsA("LocalScript") then
						obj.Disabled = v
					elseif obj:IsA("BasePart") then
						if v then
							if obj:GetAttribute("C11K_OrigCanTouch") == nil then
								obj:SetAttribute("C11K_OrigCanTouch", obj.CanTouch)
								obj:SetAttribute("C11K_OrigCanCollide", obj.CanCollide)
							end
							obj.CanTouch = false
							obj.CanCollide = false
						else
							local ct = obj:GetAttribute("C11K_OrigCanTouch")
							local cc = obj:GetAttribute("C11K_OrigCanCollide")
							obj.CanTouch = (ct == nil) and true or ct
							obj.CanCollide = (cc == nil) and true or cc
						end
					end
				end
			end
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Snowball",
	Desc = "Ragdoll/PlatformStand durumunda RagdollRemote(0) ve Running durumuna döndürme",
	Flag = "AntiSnowball",
	Default = false,
	Callback = function(v)
		if not v and Anti.antiSnowballTask then
			Anti.antiSnowballTask = nil
			return
		end
		if v then
			if Anti.antiSnowballTask then
				Anti.antiSnowballTask = nil
			end
			Anti.antiSnowballTask = task.spawn(function()
				while UI:GetFeatureValue("AntiSnowball") and not State.unloaded do
					local char = getChar()
					local hum = getHum(char)
					local hrp = getHRP(char)
					if hum and hrp and hum.Health > 0 then
						local st = hum:GetState()
						if hum.PlatformStand or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown then
							fireRemote(Remotes.RagdollRemote, hrp, 0)
							pcall(function()
								hum:ChangeState(Enum.HumanoidStateType.Running)
							end)
						end
					end
					task.wait(0.1)
				end
			end)
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Banana",
	Desc = "Muzla oturtulmayı engeller: Sit=true + Running + kameraya dönme",
	Flag = "AntiBanana",
	Default = false,
	Callback = function(v)
		if not v and Anti.antiBananaTask then
			Anti.antiBananaTask = nil
			return
		end
		if v then
			if Anti.antiBananaTask then
				Anti.antiBananaTask = nil
			end
			Anti.antiBananaTask = task.spawn(function()
				while UI:GetFeatureValue("AntiBanana") and not State.unloaded do
					local char = getChar()
					local hum = getHum(char)
					local hrp = getHRP(char)
					if hum and hrp and hum.Health > 0 then
						hum.Sit = true
						pcall(function()
							hum:ChangeState(Enum.HumanoidStateType.Running)
						end)
						local cam = workspace.CurrentCamera
						if cam then
							local look = cam.CFrame.LookVector
							local dir = Vector3.new(look.X, 0, look.Z)
							if dir.Magnitude > 0.01 then
								hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + dir)
							end
						end
					end
					task.wait(0.05)
				end
			end)
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Ownership",
	Desc = "Tutulurken Struggle atar ve karakteri geçici olarak anchor'lar",
	Flag = "AntiOwnership",
	Default = false,
	Callback = function(v)
		if not v and Anti.ownershipTask then
			Anti.ownershipTask = nil
			local char = getChar()
			if char then
				for _, part in ipairs(char:GetChildren()) do
					if part:IsA("BasePart") then
						part.Anchored = false
					end
				end
			end
			return
		end
		if v then
			if Anti.ownershipTask then
				Anti.ownershipTask = nil
			end
			Anti.ownershipTask = task.spawn(function()
				while UI:GetFeatureValue("AntiOwnership") and not State.unloaded do
					local char = getChar()
					if char and isAlive(char) then
						local head = char:FindFirstChild("Head")
						if head and head:FindFirstChild("PartOwner") then
							fireRemote(Remotes.Struggle, LocalPlayer)
							for _, part in ipairs(char:GetChildren()) do
								if part:IsA("BasePart") then
									pcall(function()
										part.Anchored = true
									end)
								end
							end
							local isHeld = LocalPlayer:FindFirstChild("IsHeld")
							local t0 = os.clock()
							while isHeld and isHeld.Value and UI:GetFeatureValue("AntiOwnership") and isAlive(char) and os.clock() - t0 < 1.5 do
								task.wait(0.05)
							end
							for _, part in ipairs(char:GetChildren()) do
								if part:IsA("BasePart") then
									pcall(function()
										part.Anchored = false
									end)
								end
							end
						end
					end
					task.wait(0.1)
				end
				local char = getChar()
				if char then
					for _, part in ipairs(char:GetChildren()) do
						if part:IsA("BasePart") then
							part.Anchored = false
						end
					end
				end
			end)
		end
	end,
})
UI:AddToggle(protectionSec, {
	Name = "Anti-Ragdoll",
	Desc = "Sağlık/PlatformStand/AutoRotate değerlerini korur ve boşta oturmayı engeller",
	Flag = "AntiRagdoll",
	Default = false,
	Callback = function(v)
		for _, c in ipairs(Anti.antiRagdollConns) do
			safeDisconnect(c)
		end
		Anti.antiRagdollConns = {}
		if not v then
			return
		end
		local function applyToChar(char)
			if not char or not UI:GetFeatureValue("AntiRagdoll") then
				return
			end
			local hum = getHum(char)
			if not hum then
				return
			end
			table.insert(Anti.antiRagdollConns, hum.HealthChanged:Connect(function(h)
				if UI:GetFeatureValue("AntiRagdoll") and h <= 0 then
					pcall(function()
						hum.Health = 1
					end)
				end
			end))
			table.insert(Anti.antiRagdollConns, hum:GetPropertyChangedSignal("AutoRotate"):Connect(function()
				if UI:GetFeatureValue("AntiRagdoll") and hum.AutoRotate == false then
					hum.AutoRotate = true
				end
			end))
			table.insert(Anti.antiRagdollConns, hum:GetPropertyChangedSignal("PlatformStand"):Connect(function()
				if UI:GetFeatureValue("AntiRagdoll") and hum.PlatformStand then
					hum.PlatformStand = false
				end
			end))
			table.insert(Anti.antiRagdollConns, RunService.RenderStepped:Connect(function()
				if UI:GetFeatureValue("AntiRagdoll") and hum.Parent and hum.Sit and hum.SeatPart == nil then
					hum.Sit = false
				end
			end))
		end
		applyToChar(getChar())
		table.insert(Anti.antiRagdollConns, LocalPlayer.CharacterAdded:Connect(applyToChar))
	end,
})

local banSec = UI:CreateSection(Tabs.Anti, "Anti-Ban Koruması", "GameCorrectionsNotify 'Flying' uyarılarına karşı otomatik önlem")
UI:AddToggle(banSec, {
	Name = "Auto Reset (Ban Önleme)",
	Desc = "'Flying' uyarısı geldiğinde karakteri resetler",
	Flag = "AutoReset",
	Default = false,
	Callback = function(v)
		if not v and Anti.autoResetConn then
			Anti.autoResetConn:Disconnect()
			Anti.autoResetConn = nil
			return
		end
		if v and Remotes.GameCorrectionsNotify then
			if Anti.autoResetConn then
				Anti.autoResetConn:Disconnect()
			end
			Anti.autoResetConn = Remotes.GameCorrectionsNotify.OnClientEvent:Connect(function(msg)
				if not UI:GetFeatureValue("AutoReset") then
					return
				end
				if msg == "Flying" then
					local hum = getHum()
					if hum then
						pcall(function()
							hum:ChangeState(Enum.HumanoidStateType.Dead)
						end)
					end
				end
			end)
		end
	end,
})
UI:AddToggle(banSec, {
	Name = "Auto Leave (Ban Önleme)",
	Desc = "1 saniye içinde 3 'Flying' uyarısı gelirse sunucudan ayrılır",
	Flag = "AutoLeave",
	Default = false,
	Callback = function(v)
		if not v and Anti.autoLeaveConn then
			Anti.autoLeaveConn:Disconnect()
			Anti.autoLeaveConn = nil
			return
		end
		if v and Remotes.GameCorrectionsNotify then
			if Anti.autoLeaveConn then
				Anti.autoLeaveConn:Disconnect()
			end
			local stamps = {}
			Anti.autoLeaveConn = Remotes.GameCorrectionsNotify.OnClientEvent:Connect(function(msg)
				if not UI:GetFeatureValue("AutoLeave") then
					return
				end
				if msg == "Flying" then
					local now = os.clock()
					table.insert(stamps, now)
					for i = #stamps, 1, -1 do
						if now - stamps[i] > 1 then
							table.remove(stamps, i)
						end
					end
					if #stamps >= 3 then
						LocalPlayer:Kick("C11K_FTAP Auto Leave (ban önleme)")
					end
				end
			end)
		end
	end,
})

local inputSec = UI:CreateSection(Tabs.Anti, "Anti-Input Lag", "Seçili toy'u tut/bırak döngüsüyle input-lag temizleme")
UI:AddToggle(inputSec, {
	Name = "Anti-Input Lag",
	Desc = "Seçili toy'u sürekli tutup bırakır; düşük etkileşim için 0.1 sn aralık",
	Flag = "AntiInputLag",
	Default = false,
	Callback = function(v)
		if not v and Anti.inputLagConn then
			Anti.inputLagConn = nil
			return
		end
		if v then
			if Anti.inputLagConn then
				Anti.inputLagConn = nil
			end
			Anti.inputLagConn = task.spawn(function()
				while UI:GetFeatureValue("AntiInputLag") and not State.unloaded do
					local char = getChar()
					local hrp = getHRP(char)
					local toyName = InputToyMap[UI:GetFeatureValue("AntiInputLagToy") or "Burger"] or "FoodHamburger"
					if char and isAlive(char) and hrp then
						local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
						local item = toys and toys:FindFirstChild(toyName)
						if not item then
							local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
							if not canSpawn or canSpawn.Value then
								invokeRemote(Remotes.SpawnToy, toyName, hrp.CFrame * CFrame.new(0, -12, 0), Vector3.zero)
							end
						else
							local holdPart = item:FindFirstChild("HoldItemRemoteFunction") and item or item:FindFirstChild("HoldPart")
							local holdFn = holdPart and (holdPart:FindFirstChild("HoldItemRemoteFunction") or (holdPart == item and item:FindFirstChild("HoldItemRemoteFunction")))
							local dropFn = holdPart and (holdPart:FindFirstChild("DropItemRemoteFunction") or (holdPart == item and item:FindFirstChild("DropItemRemoteFunction")))
							if not holdFn then
								local hp = item:FindFirstChild("HoldPart")
								holdFn = hp and hp:FindFirstChild("HoldItemRemoteFunction")
								dropFn = hp and hp:FindFirstChild("DropItemRemoteFunction")
							end
							if holdFn then
								pcall(function()
									holdFn:InvokeServer(item, char)
								end)
								task.wait(0.02)
								if dropFn then
									pcall(function()
										dropFn:InvokeServer(item, CFrame.new(0, 5000, 0), Vector3.zero)
									end)
								end
							end
						end
					end
					task.wait(0.1)
				end
			end)
		end
	end,
})
UI:AddDropdown(inputSec, {
	Name = "Anti-Input Lag Toy",
	Flag = "AntiInputLagToy",
	Options = { "Burger", "Banana", "Coconut", "Ocarina", "Pizza", "Cake", "Donut", "Bread" },
	Default = "Burger",
})
