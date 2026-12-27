do
	local ExtraTarget = {
		pallet = nil,
		palletSpawning = false,
		banana = nil,
		bananaSpawning = false,
		snowballLast = 0,
		spawnCooldowns = {},
		blobFlyConn = nil,
		blobFlyBV = nil,
		blobFlyBG = nil,
	}

	local function exists(parent, child)
		return parent ~= nil and child ~= nil and child.Parent == parent
	end

	local function getCharAndParts(plr)
		local char = plr and plr.Character
		local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
		local hum = char and getHum(char)
		return char, hrp, hum
	end

	local function networkHold(part, cf, count, gap)
		if not part or not part.Parent then
			return
		end
		for _ = 1, count or 1 do
			if not part.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, part, cf or part.CFrame)
			if gap and gap > 0 then
				task.wait(gap)
			end
		end
	end

	local function zeroVelocity(part)
		if not part or not part.Parent then
			return
		end
		pcall(function()
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end)
	end

	local function getMyToys()
		return workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	end

	local function spawnToyAndWait(toyName, cf, timeout)
		local folder = getMyToys()
		if not folder then
			return nil
		end
		local before = {}
		for _, child in ipairs(folder:GetChildren()) do
			before[child] = true
		end
		invokeRemote(Remotes.SpawnToy, toyName, cf, Vector3.zero)
		local start = os.clock()
		repeat
			task.wait(0.03)
			folder = getMyToys()
			if folder then
				for _, child in ipairs(folder:GetChildren()) do
					if child.Name == toyName and not before[child] then
						return child
					end
				end
			end
		until os.clock() - start > (timeout or 1.5)
		return nil
	end

	local function getToyRoot(toy)
		if not toy then
			return nil
		end
		return toy:FindFirstChild("SoundPart")
			or toy:FindFirstChild("Hitbox")
			or toy.PrimaryPart
			or toy:FindFirstChildWhichIsA("BasePart", true)
	end

	local function freezeTarget(plr, announce)
		local char, hrp, hum = getCharAndParts(plr)
		if not hrp then
			return false
		end
		networkHold(hrp, hrp.CFrame, 12, 0.02)
		if hrp.Parent then
			pcall(function()
				hrp.Anchored = true
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			if hum then
				pcall(function()
					hum.WalkSpeed = 0
					hum.JumpPower = 0
					hum.PlatformStand = false
				end)
			end
		end
		if announce then
			UI:LogActivity("Hedef donduruldu: " .. tostring(plr and plr.Name))
		end
		return true
	end

	local function unfreezeTarget(plr)
		local char, hrp, hum = getCharAndParts(plr)
		if not hrp then
			return
		end
		pcall(function()
			hrp.Anchored = false
		end)
		if hum then
			pcall(function()
				hum.WalkSpeed = 16
				hum.JumpPower = 50
				hum.PlatformStand = false
			end)
		end
	end

	local function flingTarget(plr)
		local char, hrp, hum = getCharAndParts(plr)
		if not hrp then
			return false
		end
		local myHRP = getHRP()
		networkHold(hrp, hrp.CFrame, 10, 0.015)
		if not hrp.Parent then
			return false
		end
		local dir = (myHRP and (hrp.Position - myHRP.Position)) or Vector3.new(0, 1, 0)
		if dir.Magnitude < 0.1 then
			dir = Vector3.new(0, 1, 0)
		else
			dir = dir.Unit
		end
		local bv = hrp:FindFirstChild("C11K_ExtraFling")
		if bv then
			bv:Destroy()
		end
		bv = Instance.new("BodyVelocity")
		bv.Name = "C11K_ExtraFling"
		bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		bv.P = 12500
		bv.Velocity = Vector3.new(dir.X * 350, 450, dir.Z * 350)
		bv.Parent = hrp
		game:GetService("Debris"):AddItem(bv, 0.35)
		if hum then
			pcall(function()
				hum.PlatformStand = true
			end)
		end
		return true
	end

	local function spinTarget(plr)
		local char, hrp = getCharAndParts(plr)
		if not hrp then
			return false
		end
		networkHold(hrp, hrp.CFrame, 6, 0.015)
		if not hrp.Parent then
			return false
		end
		local bav = hrp:FindFirstChild("C11K_ExtraSpin")
		if bav then
			bav:Destroy()
		end
		bav = Instance.new("BodyAngularVelocity")
		bav.Name = "C11K_ExtraSpin"
		bav.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
		bav.P = 12500
		bav.AngularVelocity = Vector3.new(0, 120, 0)
		bav.Parent = hrp
		game:GetService("Debris"):AddItem(bav, 0.4)
		return true
	end

	local function ensureBlobForExtra()
		local hum = getHum()
		local seat = hum and hum.SeatPart
		local blob = seat and seat.Parent
		if blob and blob.Name == "CreatureBlobman" then
			return blob, seat
		end
		blob = sitBlobman()
		if not blob then
			return nil, nil
		end
		hum = getHum()
		seat = hum and hum.SeatPart
		if not seat then
			seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildWhichIsA("VehicleSeat", true)
			if seat and hum then
				pcall(function()
					seat:Sit(hum)
				end)
			end
		end
		return blob, seat
	end

	local function getBlobComps()
		local blob, seat = ensureBlobForExtra()
		if not blob then
			return nil
		end
		local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
			or blob:FindFirstChild("BlobmanSeatAndOwnerScript[old]", true)
		if not scriptObj then
			return nil
		end
		local det = blob:FindFirstChild("RightDetector") or blob:FindFirstChild("LeftDetector")
		local weld = det and (det:FindFirstChild("RightWeld") or det:FindFirstChild("LeftWeld") or det:FindFirstChild("RigidConstraint") or det:FindFirstChildWhichIsA("Weld"))
		return {
			blob = blob,
			seat = seat,
			grab = scriptObj:FindFirstChild("CreatureGrab"),
			drop = scriptObj:FindFirstChild("CreatureDrop") or scriptObj:FindFirstChild("CreatureRelease"),
			det = det,
			weld = weld,
		}
	end

	local function blobHardKick(plr)
		local target = plr or getSelectedTarget()
		local char, tHRP, hum = getCharAndParts(target)
		if not tHRP then
			return false
		end
		local comps = getBlobComps()
		if not comps or not comps.grab or not comps.det or not comps.weld then
			return false
		end
		for _ = 1, 10 do
			local myHRP = getHRP()
			local curTarget = getTargetHRP(target)
			if not myHRP or not curTarget or not curTarget.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, curTarget, curTarget.CFrame)
			fireRemote(comps.grab, comps.det, curTarget, comps.weld)
			task.wait(0.03)
			if curTarget.Parent then
				pcall(function()
					curTarget.CFrame = myHRP.CFrame * CFrame.new(0, 26, 0)
					curTarget.AssemblyLinearVelocity = Vector3.zero
					curTarget.AssemblyAngularVelocity = Vector3.zero
					if hum then
						hum.PlatformStand = true
						hum.Sit = true
					end
				end)
			end
			if comps.drop then
				fireRemote(comps.drop, comps.weld, curTarget)
			end
			task.wait(0.03)
		end
		return true
	end

	local function blobBringTick(plr)
		local target = plr or requireTarget()
		if not target then
			return false
		end
		local char, tHRP = getCharAndParts(target)
		local myHRP = getHRP()
		if not tHRP or not myHRP then
			return false
		end
		local comps = getBlobComps()
		if comps and comps.grab and comps.det and comps.weld then
			fireRemote(comps.grab, comps.det, tHRP, comps.weld)
		end
		for _ = 1, 8 do
			local th = getTargetHRP(target)
			if not th or not th.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, th, myHRP.CFrame * CFrame.new(0, 2, -4))
			task.wait(0.02)
		end
		if comps and comps.drop and comps.weld then
			fireRemote(comps.drop, comps.weld, tHRP)
		end
		return true
	end

	local function blobLockTick(plr)
		local target = plr or requireTarget()
		if not target then
			return false
		end
		local char, tHRP, hum = getCharAndParts(target)
		local myHRP = getHRP()
		if not tHRP or not myHRP then
			return false
		end
		local comps = getBlobComps()
		if not comps or not comps.grab or not comps.det or not comps.weld then
			return false
		end
		fireRemote(Remotes.SetNetworkOwner, tHRP, tHRP.CFrame)
		fireRemote(comps.grab, comps.det, tHRP, comps.weld)
		if hum then
			pcall(function()
				hum.PlatformStand = true
				hum.Sit = true
			end)
		end
		pcall(function()
			tHRP.CFrame = myHRP.CFrame * CFrame.new(0, 20, -4)
			tHRP.AssemblyLinearVelocity = Vector3.zero
			tHRP.AssemblyAngularVelocity = Vector3.zero
		end)
		return true
	end

	local function releaseBlobLock()
		local comps = getBlobComps()
		if comps and comps.drop and comps.weld then
			fireRemote(comps.drop, comps.weld)
		end
	end

	local function stopPalletRagdoll()
		local pallet = ExtraTarget.pallet
		if pallet and pallet.Parent then
			fireRemote(Remotes.DestroyToy, pallet)
		end
		ExtraTarget.pallet = nil
		ExtraTarget.palletSpawning = false
	end

	local function palletTick()
		local target = getSelectedTarget()
		local char, tHRP, hum = getCharAndParts(target)
		local myHRP = getHRP()
		if not target or not tHRP or not hum or hum.Health <= 0 or not myHRP then
			return
		end
		local pallet = ExtraTarget.pallet
		if not pallet or not pallet.Parent then
			if ExtraTarget.palletSpawning then
				return
			end
			ExtraTarget.palletSpawning = true
			ExtraTarget.pallet = nil
			task.spawn(function()
				local model = spawnToyAndWait("PalletLightBrown", myHRP.CFrame * CFrame.new(0, 12, 20), 2)
				ExtraTarget.palletSpawning = false
				if model and model.Parent then
					model.Name = "C11K_RagdollPallet"
					ExtraTarget.pallet = model
				end
			end)
			return
		end
		local soundPart = pallet:FindFirstChild("SoundPart") or pallet:FindFirstChildWhichIsA("BasePart", true)
		if not soundPart then
			return
		end
		for _, part in ipairs(pallet:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.Transparency = 1
				part.Anchored = false
			end
		end
		local now = os.clock()
		ExtraTarget.palletFlip = not ExtraTarget.palletFlip
		fireRemote(Remotes.SetNetworkOwner, soundPart, soundPart.CFrame)
		pcall(function()
			if ExtraTarget.palletFlip then
				soundPart.CFrame = tHRP.CFrame * CFrame.new(0, 2, 0)
				soundPart.AssemblyLinearVelocity = Vector3.new(0, -900000, 0)
			else
				soundPart.CFrame = tHRP.CFrame * CFrame.new(0, -1, 0)
				soundPart.AssemblyLinearVelocity = Vector3.new(0, 900000, 0)
			end
			soundPart.AssemblyAngularVelocity = Vector3.zero
		end)
		if now - (ExtraTarget.lastRagdoll or 0) > 0.2 then
			ExtraTarget.lastRagdoll = now
			fireRemote(Remotes.RagdollRemote, tHRP, 1)
		end
	end

	local function stopBananaLoop()
		local banana = ExtraTarget.banana
		if banana and banana.Parent then
			fireRemote(Remotes.DestroyToy, banana)
		end
		ExtraTarget.banana = nil
		ExtraTarget.bananaSpawning = false
	end

	local function bananaTick()
		local target = getSelectedTarget()
		local char, tHRP, hum = getCharAndParts(target)
		local myHRP = getHRP()
		if not tHRP or not hum or hum.Health <= 0 or not myHRP then
			return
		end
		local banana = ExtraTarget.banana
		if not banana or not banana.Parent then
			if ExtraTarget.bananaSpawning then
				return
			end
			ExtraTarget.bananaSpawning = true
			ExtraTarget.banana = nil
			task.spawn(function()
				local model = spawnToyAndWait("FoodBanana", myHRP.CFrame * CFrame.new(0, 12, 20), 2)
				ExtraTarget.bananaSpawning = false
				if model and model.Parent then
					ExtraTarget.banana = model
				end
			end)
			return
		end
		local root = getToyRoot(banana) or banana:FindFirstChildWhichIsA("BasePart", true)
		if not root then
			return
		end
		fireRemote(Remotes.SetNetworkOwner, root, root.CFrame)
		pcall(function()
			root.CFrame = tHRP.CFrame * CFrame.new(0, 0.4, 0)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end)
		if banana:FindFirstChild("HoldPart") then
			fireRemote(Remotes.Use, banana)
		end
		fireRemote(Remotes.RagdollRemote, tHRP, 0.5)
	end

	local function snowballTick()
		local target = getSelectedTarget()
		local char, tHRP, hum = getCharAndParts(target)
		if not tHRP or not hum or hum.Health <= 0 then
			return
		end
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or tHRP
		local now = os.clock()
		local folder = getMyToys()
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				if child.Name == "BallSnowball" and child.Parent then
					local root = getToyRoot(child)
					if root then
						pcall(function()
							root.CFrame = torso.CFrame * CFrame.new(math.random(-20, 20) / 100, math.random(-20, 20) / 100, 0)
							root.AssemblyLinearVelocity = Vector3.zero
							root.AssemblyAngularVelocity = Vector3.zero
						end)
						fireRemote(Remotes.SetNetworkOwner, root, root.CFrame)
					end
				end
			end
		end
		if now - ExtraTarget.snowballLast > 0.18 then
			ExtraTarget.snowballLast = now
			invokeRemote(Remotes.SpawnToy, "BallSnowball", torso.CFrame * CFrame.new(0, 0, 1), Vector3.zero)
		end
		fireRemote(Remotes.RagdollRemote, tHRP, 0.4)
	end

	local function findHolePart()
		local map = workspace:FindFirstChild("Map")
		local hole = map and map:FindFirstChild("Hole")
		if hole then
			local big = hole:FindFirstChild("PoisonBigHole")
			local part = (big and big:FindFirstChildWhichIsA("BasePart", true)) or hole:FindFirstChildWhichIsA("BasePart", true)
			if part then
				return part
			end
		end
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and (obj.Name == "Hole" or obj.Name == "PoisonBigHole" or obj.Name == "PoisonHole") then
				return obj
			end
		end
		return nil
	end

	local function holeTargetTick()
		local target = getSelectedTarget()
		local char, tHRP, hum = getCharAndParts(target)
		if not tHRP or not hum or hum.Health <= 0 then
			return
		end
		local hole = findHolePart()
		local dest = hole and (hole.CFrame + Vector3.new(0, 2, 0)) or CFrame.new(0, -350, 0)
		for _ = 1, 10 do
			local th = getTargetHRP(target)
			if not th or not th.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, th, dest)
			pcall(function()
				th.CFrame = dest
				th.AssemblyLinearVelocity = Vector3.zero
				th.AssemblyAngularVelocity = Vector3.zero
			end)
			task.wait(0.015)
		end
	end

	local function skyLockTick()
		local target = getSelectedTarget()
		local char, tHRP, hum = getCharAndParts(target)
		local myHRP = getHRP()
		if not tHRP or not myHRP or not hum or hum.Health <= 0 then
			return
		end
		local height = tonumber(UI:GetFeatureValue("SkyLockHeight")) or 35
		local goal = myHRP.CFrame * CFrame.new(0, height, -4)
		fireRemote(Remotes.SetNetworkOwner, tHRP, tHRP.CFrame)
		pcall(function()
			tHRP.CFrame = goal
			tHRP.AssemblyLinearVelocity = Vector3.zero
			tHRP.AssemblyAngularVelocity = Vector3.zero
			hum.PlatformStand = true
		end)
	end

	local function destroyEnemyGucci()
		local names = { CreatureBlobman = true, TractorGreen = true, TractorRed = true, TractorOrange = true, SantaSleigh = true }
		local count = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local folder = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
				if folder then
					for _, child in ipairs(folder:GetChildren()) do
						if names[child.Name] then
							fireRemote(Remotes.DestroyToy, child)
							count += 1
						end
					end
				end
			end
		end
		UI:Notify("C11K_FTAP", "Rakip Gucci toy'ları yok edildi: " .. tostring(count), 2.5, Theme.Success)
	end

	local actionSec = UI:CreateSection(Tabs.Target, "Gelişmiş Hedef Eylemleri", "Dondurma, fırlatma, döndürme, Sky Lock ve rakip Gucci temizliği")

	UI:AddButton(actionSec, {
		Name = "Hedefi Dondur",
		Accent = true,
		Callback = function()
			local target = requireTarget()
			if target then
				freezeTarget(target, true)
				UI:Notify("C11K_FTAP", "Hedef donduruldu: " .. tostring(target.DisplayName), 2)
			end
		end,
	})
	UI:AddButton(actionSec, {
		Name = "Hedefin Donmasını Çöz",
		Callback = function()
			local target = getSelectedTarget()
			if target then
				unfreezeTarget(target)
				UI:Notify("C11K_FTAP", "Hedefin donması çözüldü.", 2)
			end
		end,
	})
	UI:AddButton(actionSec, {
		Name = "Hedefi Fırlat (Fling)",
		Accent = true,
		Callback = function()
			local target = requireTarget()
			if target then
				flingTarget(target)
			end
		end,
	})
	UI:AddButton(actionSec, {
		Name = "Hedefi Döndür (Spin)",
		Callback = function()
			local target = requireTarget()
			if target then
				spinTarget(target)
			end
		end,
	})
	UI:AddButton(actionSec, {
		Name = "Rakip Gucci Toy'larını Yok Et",
		Callback = function()
			destroyEnemyGucci()
		end,
	})
	UI:AddToggle(actionSec, {
		Name = "Loop Freeze Target",
		Desc = "Seçili hedefi sürekli dondurur",
		Flag = "LoopFreezeTarget",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XFreeze", function()
					local target = getSelectedTarget()
					if target then
						freezeTarget(target, false)
					end
				end, 0.25)
			else
				stopLoop("XFreeze")
			end
		end,
	})
	UI:AddToggle(actionSec, {
		Name = "Loop Fling Target",
		Desc = "Seçili hedefi sürekli fırlatır",
		Flag = "LoopFlingTarget",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XFling", function()
					local target = getSelectedTarget()
					if target then
						flingTarget(target)
					end
				end, 0.18)
			else
				stopLoop("XFling")
			end
		end,
	})
	UI:AddToggle(actionSec, {
		Name = "Loop Spin Target",
		Desc = "Seçili hedefe sürekli dönme kuvveti uygular",
		Flag = "LoopSpinTarget",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XSpin", function()
					local target = getSelectedTarget()
					if target then
						spinTarget(target)
					end
				end, 0.2)
			else
				stopLoop("XSpin")
			end
		end,
	})
	UI:AddToggle(actionSec, {
		Name = "Ragdoll Spam",
		Desc = "Seçili hedefe sürekli RagdollRemote uygular",
		Flag = "RagdollSpam",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XRagdollSpam", function()
					local target = getSelectedTarget()
					local char, hrp = getCharAndParts(target)
					if hrp then
						fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
						fireRemote(Remotes.RagdollRemote, hrp, 1)
					end
				end, 0.08)
			else
				stopLoop("XRagdollSpam")
			end
		end,
	})
	UI:AddToggle(actionSec, {
		Name = "Sky Lock Target",
		Desc = "Hedefi başının üstünde havada kilitler",
		Flag = "SkyLockTarget",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XSkyLock", skyLockTick, 0.08)
			else
				stopLoop("XSkyLock")
			end
		end,
	})
	UI:AddSlider(actionSec, {
		Name = "Sky Lock Yüksekliği",
		Flag = "SkyLockHeight",
		Min = 10,
		Max = 150,
		Default = 35,
	})

	local specialSec = UI:CreateSection(Tabs.Target, "Özel Hedef Sistemleri", "Pallet, Banana, Snowball, Hole, Blobman ve Toplu Blob Kick")

	UI:AddToggle(specialSec, {
		Name = "Pallet Ragdoll (Görünmez)",
		Desc = "Görünmez paleti hedefe çarparak sürekli ragdoll uygular",
		Flag = "PalletRagdoll",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XPallet", palletTick, 0.04)
			else
				stopLoop("XPallet")
				stopPalletRagdoll()
			end
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Loop Banana Ragdoll",
		Desc = "Muzu hedefe yapıştırıp Use remote'u ile ragdoll tetikler",
		Flag = "BananaRagdoll",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XBanana", bananaTick, 0.12)
			else
				stopLoop("XBanana")
				stopBananaLoop()
			end
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Loop Snowball Ragdoll",
		Desc = "Hedefin üzerine sürekli kartopu oluşturur",
		Flag = "SnowballRagdoll",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XSnowball", snowballTick, 0.12)
			else
				stopLoop("XSnowball")
			end
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Hole Target",
		Desc = "Hedefi Haritadaki deliğe/zehre doğru sürekli çeker",
		Flag = "HoleTarget",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XHole", holeTargetTick, 0.25)
			else
				stopLoop("XHole")
			end
		end,
	})
	UI:AddButton(specialSec, {
		Name = "Blobman Hard Kick",
		Accent = true,
		Callback = function()
			task.spawn(function()
				local target = requireTarget()
				if target then
					blobHardKick(target)
				end
			end)
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Loop Blobman Hard Kick",
		Desc = "Blobman ile hedefe sürekli sert kick uygular",
		Flag = "BlobmanHardKickLoop",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XBlobHard", function()
					local target = getSelectedTarget()
					if target then
						blobHardKick(target)
					end
				end, 0.25)
			else
				stopLoop("XBlobHard")
			end
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Blobman Bring",
		Desc = "Blobman ile hedefi sürekli yanına çeker",
		Flag = "BlobmanBring",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XBlobBring", function()
					blobBringTick()
				end, 0.35)
			else
				stopLoop("XBlobBring")
			end
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Blobman Lock",
		Desc = "Blobman ile hedefi havada kilitli tutar",
		Flag = "BlobmanLock",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XBlobLock", function()
					blobLockTick()
				end, 0.12)
			else
				stopLoop("XBlobLock")
				releaseBlobLock()
			end
		end,
	})
	UI:AddToggle(specialSec, {
		Name = "Kick All (Blobman Loop)",
		Desc = "Tüm diğer oyunculara sırayla Blobman kick uygular (riskli)",
		Flag = "LoopBlobKickAll",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XBlobKickAll", function()
					local old = TargetState.player
					for _, plr in ipairs(Players:GetPlayers()) do
						if plr ~= LocalPlayer and plr.Character then
							TargetState.player = plr
							pcall(Target.blobKickOnce)
							task.wait(0.08)
						end
					end
					TargetState.player = old
				end, 0.6)
			else
				stopLoop("XBlobKickAll")
			end
		end,
	})

	local function stopBlobFly()
		if ExtraTarget.blobFlyConn then
			ExtraTarget.blobFlyConn:Disconnect()
			ExtraTarget.blobFlyConn = nil
		end
		if ExtraTarget.blobFlyBV then
			ExtraTarget.blobFlyBV:Destroy()
			ExtraTarget.blobFlyBV = nil
		end
		if ExtraTarget.blobFlyBG then
			ExtraTarget.blobFlyBG:Destroy()
			ExtraTarget.blobFlyBG = nil
		end
	end

	UI:AddToggle(specialSec, {
		Name = "Blobman Fly (Uçan Blob)",
		Desc = "Blobman üzerinde WASD/Space/LeftShift ile uçmayı sağlar",
		Flag = "BlobmanFly",
		Default = false,
		Callback = function(v)
			stopBlobFly()
			if not v then
				return
			end
			ExtraTarget.blobFlyConn = RunService.Heartbeat:Connect(function()
				if not UI:GetFeatureValue("BlobmanFly") then
					return
				end
				local hum = getHum()
				local seat = hum and hum.SeatPart
				local blob = seat and seat.Parent
				if not (seat and blob and blob.Name == "CreatureBlobman") then
					if ExtraTarget.blobFlyBV then
						ExtraTarget.blobFlyBV:Destroy()
						ExtraTarget.blobFlyBV = nil
					end
					if ExtraTarget.blobFlyBG then
						ExtraTarget.blobFlyBG:Destroy()
						ExtraTarget.blobFlyBG = nil
					end
					return
				end
				local root = blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart or seat
				if not root then
					return
				end
				if not ExtraTarget.blobFlyBV or ExtraTarget.blobFlyBV.Parent ~= root then
					if ExtraTarget.blobFlyBV then
						ExtraTarget.blobFlyBV:Destroy()
					end
					if ExtraTarget.blobFlyBG then
						ExtraTarget.blobFlyBG:Destroy()
					end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "C11K_BlobFlyVelocity"
					bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
					bv.P = 10000
					bv.Velocity = Vector3.zero
					bv.Parent = root
					local bg = Instance.new("BodyGyro")
					bg.Name = "C11K_BlobFlyGyro"
					bg.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
					bg.P = 10000
					bg.CFrame = root.CFrame
					bg.Parent = root
					ExtraTarget.blobFlyBV = bv
					ExtraTarget.blobFlyBG = bg
				end
				local cam = workspace.CurrentCamera
				if not cam then
					return
				end
				local dir = Vector3.zero
				pcall(function()
					if UserInputService:IsKeyDown(Enum.KeyCode.W) then
						dir += cam.CFrame.LookVector
					end
					if UserInputService:IsKeyDown(Enum.KeyCode.S) then
						dir -= cam.CFrame.LookVector
					end
					if UserInputService:IsKeyDown(Enum.KeyCode.D) then
						dir += cam.CFrame.RightVector
					end
					if UserInputService:IsKeyDown(Enum.KeyCode.A) then
						dir -= cam.CFrame.RightVector
					end
					if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
						dir += Vector3.new(0, 1, 0)
					end
					if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
						dir -= Vector3.new(0, 1, 0)
					end
				end)
				local speed = tonumber(UI:GetFeatureValue("BlobmanFlySpeed")) or 80
				if dir.Magnitude > 0 then
					ExtraTarget.blobFlyBV.Velocity = dir.Unit * speed
				else
					ExtraTarget.blobFlyBV.Velocity = Vector3.zero
				end
				ExtraTarget.blobFlyBG.CFrame = cam.CFrame
			end)
		end,
	})
	UI:AddSlider(specialSec, {
		Name = "Blobman Fly Hızı",
		Flag = "BlobmanFlySpeed",
		Min = 20,
		Max = 300,
		Default = 80,
	})

	local function getHeldGrabPart()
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

	UI:AddToggle(specialSec, {
		Name = "Grab Kill (Loop)",
		Desc = "Tutulan oyuncuya sürekli ölüm etkisi uygular (riskli)",
		Flag = "GrabKillLoop",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("XGrabKill", function()
					local part = getHeldGrabPart()
					if not part or not part:IsA("BasePart") then
						return
					end
					local model = part:FindFirstAncestorOfClass("Model")
					local plr = model and Players:GetPlayerFromCharacter(model)
					if not plr or plr == LocalPlayer then
						return
					end
					local hrp = model:FindFirstChild("HumanoidRootPart") or part
					local hum = getHum(model)
					if not hum then
						return
					end
					fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
					fireRemote(Remotes.RagdollRemote, hrp, 1)
					if hum.Health > 0 then
						pcall(function()
							hum.BreakJointsOnDeath = false
							hum:ChangeState(Enum.HumanoidStateType.Dead)
							hum.Health = 0
						end)
					end
				end, 0.1)
			else
				stopLoop("XGrabKill")
			end
		end,
	})
end
