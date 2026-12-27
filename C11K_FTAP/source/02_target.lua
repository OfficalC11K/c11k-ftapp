UI:CreateWindow()

local Tabs = {}
do
	local defs = {
		{ "Main", "⌂" },
		{ "Target", "◎" },
		{ "Anti", "◈" },
		{ "Misc", "⚙" },
		{ "Telekinesis", "✦" },
		{ "Visuals", "◉" },
		{ "Clicker", "✥" },
		{ "Config", "▤" },
		{ "Settings", "⚑" },
	}
	for _, d in ipairs(defs) do
		Tabs[d[1]] = UI:AddTab(d[1], d[2])
	end
end
UI:SelectTab(Tabs.Main)

local TargetState = {
	player = nil,
	loops = {},
	busy = false,
}

local function formatPlayer(plr)
	if not plr then
		return "Hedef yok"
	end
	return tostring(plr.DisplayName) .. " (@" .. tostring(plr.Name) .. ")"
end

local function getPlayerLabels()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			table.insert(list, formatPlayer(plr))
		end
	end
	table.sort(list)
	return list
end

local function findPlayerByLabel(label)
	if not label then
		return nil
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and formatPlayer(plr) == label then
			return plr
		end
	end

	local raw = tostring(label):match("@([^%)]+)") or tostring(label)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and (plr.Name == raw or plr.DisplayName == raw) then
			return plr
		end
	end
	return nil
end

local function getSelectedTarget()
	if TargetState.player and TargetState.player.Parent then
		return TargetState.player
	end
	local label = UI:GetFeatureValue("TargetPlayer")
	TargetState.player = findPlayerByLabel(label)
	return TargetState.player
end

local function getTargetHRP(plr)
	local char = plr and plr.Character
	if not char then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart")
end

local function requireTarget()
	local target = getSelectedTarget()
	if not target then
		if not TargetState.suppressNotify then
			UI:Notify("C11K_FTAP", "Önce Target sekmesinden bir oyuncu seçin.", 3, Theme.Warning)
		end
		return nil
	end
	if not target.Character or not target.Character:FindFirstChild("HumanoidRootPart") then
		if not TargetState.suppressNotify then
			UI:Notify("C11K_FTAP", "Hedefin karakteri hazır değil: " .. target.Name, 3, Theme.Warning)
		end
		return nil
	end
	return target
end

local function stopLoop(name)
	local loop = TargetState.loops[name]
	if loop then
		loop.active = false
		TargetState.loops[name] = nil
	end
end

local function startLoop(name, fn, interval)
	stopLoop(name)
	local loop = { active = true }
	TargetState.loops[name] = loop
	task.spawn(function()
		while loop.active and not State.unloaded do
			local prev = TargetState.suppressNotify
			TargetState.suppressNotify = true
			local ok, err = pcall(fn)
			TargetState.suppressNotify = prev
			if not ok then
				warn("[C11K_FTAP] loop " .. name .. " hatası:", err)
			end
			task.wait(interval or 0.2)
		end
	end)
end

local Target = {}

function Target.bringOnce()
	local target = requireTarget()
	if not target then
		return false
	end
	local myHRP = getHRP()
	local tHRP = getTargetHRP(target)
	if not myHRP or not tHRP then
		return false
	end
	local saved = myHRP.CFrame
	if (tHRP.Position - myHRP.Position).Magnitude > 24 then
		myHRP.CFrame = tHRP.CFrame * CFrame.new(0, 0, 3)
	end
	local t0 = os.clock()
	while os.clock() - t0 < 0.45 and target.Parent and target.Character do
		local th = getTargetHRP(target)
		if not th then
			break
		end
		fireRemote(Remotes.SetNetworkOwner, th, th.CFrame)
		task.wait(0.01)
	end
	for _ = 1, 15 do
		if not target.Parent or not target.Character then
			break
		end
		local th = getTargetHRP(target)
		if not th then
			break
		end
		fireRemote(Remotes.SetNetworkOwner, th, saved * CFrame.new(0, 0, -4))
		task.wait(0.015)
	end
	myHRP.CFrame = saved
	return true
end

function Target.kickOnce(duration)
	local target = requireTarget()
	if not target then
		return false
	end
	local myHRP = getHRP()
	local tHRP = getTargetHRP(target)
	if not myHRP or not tHRP then
		return false
	end
	local saved = myHRP.CFrame

	local att0 = tHRP:FindFirstChild("C11K_KickAtt0") or Instance.new("Attachment", tHRP)
	att0.Name = "C11K_KickAtt0"
	local att1 = workspace.Terrain:FindFirstChild("C11K_KickAtt1") or Instance.new("Attachment", workspace.Terrain)
	att1.Name = "C11K_KickAtt1"

	local alignPos = tHRP:FindFirstChild("C11K_KickAlign") or Instance.new("AlignPosition", tHRP)
	alignPos.Name = "C11K_KickAlign"
	alignPos.Attachment0 = att0
	alignPos.Attachment1 = att1
	alignPos.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	alignPos.Responsiveness = 200
	alignPos.Parent = tHRP

	local alignRot = tHRP:FindFirstChild("C11K_KickRot") or Instance.new("AlignOrientation", tHRP)
	alignRot.Name = "C11K_KickRot"
	alignRot.Attachment0 = att0
	alignRot.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alignRot.CFrame = CFrame.new()
	alignRot.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
	alignRot.Responsiveness = 200
	alignRot.Parent = tHRP

	local startTime = os.clock()
	local dur = duration or 1.2
	while os.clock() - startTime < dur and target.Parent and target.Character do
		local curMy = getHRP()
		local th = getTargetHRP(target)
		if not curMy or not th then
			break
		end
		local dist = (th.Position - curMy.Position).Magnitude
		if dist > 26 then
			curMy.CFrame = th.CFrame * CFrame.new(0, 2, 4)
		end
		local kickPos = (curMy.CFrame * CFrame.new(0, 22, 0)).Position
		att1.WorldPosition = kickPos
		fireRemote(Remotes.SetNetworkOwner, th, th.CFrame)
		fireRemote(Remotes.CreateGrabLine, th, kickPos)
		if math.random() < 0.35 then
			fireRemote(Remotes.DestroyGrabLine, th)
		end
		task.wait(0.02)
	end
	for _, obj in ipairs({ alignPos, alignRot, att0, att1 }) do
		if obj and obj.Parent then
			pcall(function()
				obj:Destroy()
			end)
		end
	end
	myHRP.CFrame = saved
	return true
end

function Target.ragdollOnce()
	local target = requireTarget()
	if not target then
		return false
	end
	local tHRP = getTargetHRP(target)
	if not tHRP then
		return false
	end
	for _ = 1, 20 do
		if not target.Character or not target.Character.Parent then
			break
		end
		local th = getTargetHRP(target)
		if not th then
			break
		end
		fireRemote(Remotes.SetNetworkOwner, th, th.CFrame)
		fireRemote(Remotes.RagdollRemote, th, 1)
		task.wait(0.02)
	end
	return true
end

function Target.voidOnce()
	local target = requireTarget()
	if not target then
		return false
	end
	for _ = 1, 30 do
		local th = getTargetHRP(target)
		if not th then
			break
		end
		fireRemote(Remotes.SetNetworkOwner, th, CFrame.new(0, -5000, 0))
		task.wait(0.01)
	end
	return true
end

function Target.explodeAt(position, explosionType)
	local folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	local before = {}
	if folder then
		for _, c in ipairs(folder:GetChildren()) do
			before[c] = true
		end
	end
	local myHRP = getHRP()
	if not myHRP then
		return false
	end
	invokeRemote(Remotes.SpawnToy, explosionType, myHRP.CFrame * CFrame.new(0, 10, 0), Vector3.zero)
	local bomb = nil
	local t0 = os.clock()
	repeat
		task.wait(0.03)
		folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
		if folder then
			for _, c in ipairs(folder:GetChildren()) do
				if not before[c] and c.Name == explosionType then
					bomb = c
					break
				end
			end
		end
	until bomb or os.clock() - t0 > 2
	if not bomb then
		return false
	end
	local hitbox = bomb:FindFirstChild("PartHitDetector") or bomb:FindFirstChild("Balloon") or bomb:FindFirstChild("Box") or waitChild(bomb, "PartHitDetector", 0.5)
	local posPart = bomb:FindFirstChild("Body") or bomb:FindFirstChild("Pyramid") or bomb:FindFirstChild("Hitbox") or hitbox
	if not hitbox then
		return false
	end
	local pos = position or myHRP.Position
	fireRemote(Remotes.BombExplode, {
		Radius = 17.5,
		TimeLength = 2,
		Hitbox = hitbox,
		ExplodesByFire = false,
		MaxForcePerStudSquared = 225,
		Model = bomb,
		ImpactSpeed = 100,
		ExplodesByPointy = false,
		DestroysModel = false,
		PositionPart = posPart or hitbox,
	}, pos)
	return true
end

function Target.explodeTarget()
	local target = requireTarget()
	if target then
		local tHRP = getTargetHRP(target)
		if tHRP then
			local explosionType = UI:GetFeatureValue("ExplosionType") or "BombMissile"
			return Target.explodeAt(tHRP.Position, explosionType)
		end
	end
	return false
end

local function ensureBlobman()
	local folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	local blob = folder and folder:FindFirstChild("CreatureBlobman")
	if blob then
		return blob
	end
	local hrp = getHRP()
	if not hrp then
		return nil
	end
	local canSpawn = LocalPlayer:FindFirstChild("CanSpawnToy")
	if canSpawn and not canSpawn.Value then
		return nil
	end
	invokeRemote(Remotes.SpawnToy, "CreatureBlobman", hrp.CFrame * CFrame.new(0, -1, 6), Vector3.zero)
	local t0 = os.clock()
	repeat
		task.wait(0.05)
		folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
		blob = folder and folder:FindFirstChild("CreatureBlobman")
	until blob or os.clock() - t0 > 2.5
	return blob
end

local function sitBlobman()
	local blob = ensureBlobman()
	if not blob then
		return nil
	end
	local seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildWhichIsA("VehicleSeat", true)
	local hum = getHum()
	local hrp = getHRP()
	if seat and hum and hrp and hum.SeatPart ~= seat then
		hrp.CFrame = seat.CFrame + Vector3.new(0, 1, 0)
		task.wait(0.05)
		pcall(function()
			seat:Sit(hum)
		end)
	end
	return blob
end

function Target.blobKickOnce()
	local target = requireTarget()
	if not target then
		return false
	end
	local blob = sitBlobman()
	if not blob then
		UI:Notify("C11K_FTAP", "Blobman oluşturulamadı (toy limiti veya CanSpawnToy).", 3, Theme.Warning)
		return false
	end
	local hum = getHum()
	local seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildWhichIsA("VehicleSeat", true)
	if seat and hum and hum.SeatPart ~= seat then
		pcall(function()
			seat:Sit(hum)
		end)
		task.wait(0.15)
	end
	local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript") or blob:FindFirstChild("BlobmanSeatAndOwnerScript[old]", true)
	local grab = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
	local drop = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
	local det = blob:FindFirstChild("RightDetector") or blob:FindFirstChild("LeftDetector")
	local weld = det and (det:FindFirstChild("RightWeld") or det:FindFirstChild("LeftWeld") or det:FindFirstChild("RigidConstraint") or det:FindFirstChildWhichIsA("Weld"))
	local tHRP = getTargetHRP(target)
	if grab and weld and det and tHRP then
		fireRemote(grab, det, tHRP, weld)
		task.wait(0.05)
		if drop then
			fireRemote(drop, weld, tHRP)
		end
		return true
	end
	return false
end

local function destroyMyBlobman()
	local folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	local blob = folder and folder:FindFirstChild("CreatureBlobman")
	if blob then
		fireRemote(Remotes.DestroyToy, blob)
	end
end

local targetSection = UI:CreateSection(Tabs.Target, "Hedef Oyuncu", "Saldırı ve getirme işlemlerinde kullanılacak oyuncu")
UI:AddDropdown(targetSection, {
	Name = "Hedef Oyuncu",
	Desc = "Target sekmesindeki tüm eylemler bu oyuncuya uygulanır",
	Flag = "TargetPlayer",
	Options = getPlayerLabels(),
	Callback = function(value)
		TargetState.player = findPlayerByLabel(value)
	end,
})
UI:AddButton(targetSection, {
	Name = "Oyuncu Listesini Yenile",
	Callback = function()
		local f = UI:GetFeature("TargetPlayer")
		if f and f.setOptions then
			f.setOptions(getPlayerLabels(), false)
		end
		UI:Notify("C11K_FTAP", "Oyuncu listesi yenilendi.", 2)
	end,
})
Players.PlayerAdded:Connect(function(plr)
	if plr ~= LocalPlayer then
		local f = UI:GetFeature("TargetPlayer")
		if f and f.setOptions then
			f.setOptions(getPlayerLabels(), false)
		end
	end
end)
Players.PlayerRemoving:Connect(function()
	local f = UI:GetFeature("TargetPlayer")
	if f and f.setOptions then
		f.setOptions(getPlayerLabels(), false)
	end
end)

local actionSection = UI:CreateSection(Tabs.Target, "Hedef Eylemleri", "Bring, Kick, Ragdoll, Void ve Kill (Explosion)")
UI:AddButton(actionSection, {
	Name = "Bring (Hedefi Getir)",
	Accent = true,
	Callback = function()
		task.spawn(Target.bringOnce)
	end,
})
UI:AddButton(actionSection, {
	Name = "Kick (Hedefi Havaya Fırlat)",
	Callback = function()
		task.spawn(function()
			Target.kickOnce(1.5)
		end)
	end,
})
UI:AddButton(actionSection, {
	Name = "Ragdoll (Hedefe)",
	Callback = function()
		task.spawn(Target.ragdollOnce)
	end,
})
UI:AddButton(actionSection, {
	Name = "Void (Hedefi Aşağı Gönder)",
	Callback = function()
		task.spawn(Target.voidOnce)
	end,
})
UI:AddButton(actionSection, {
	Name = "Teleport to Target (Kendin)",
	Callback = function()
		local target = requireTarget()
		if target then
			local hrp = getHRP()
			local tHRP = getTargetHRP(target)
			if hrp and tHRP then
				hrp.CFrame = tHRP.CFrame * CFrame.new(0, 0, 3)
			end
		end
	end,
})

UI:AddToggle(actionSection, {
	Name = "Loop Bring",
	Desc = "Hedefi sürekli yanına çeker",
	Flag = "LoopBring",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Bring", Target.bringOnce, 0.35)
		else
			stopLoop("Bring")
		end
	end,
})
UI:AddToggle(actionSection, {
	Name = "Loop Kick",
	Desc = "Hedefe sürekli kick döngüsü uygular",
	Flag = "LoopKick",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Kick", function()
				Target.kickOnce(0.8)
			end, 0.15)
		else
			stopLoop("Kick")
		end
	end,
})
UI:AddToggle(actionSection, {
	Name = "Loop Ragdoll",
	Desc = "Hedefi sürekli ragdoll durumuna sokmaya çalışır",
	Flag = "LoopRagdollTarget",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Ragdoll", Target.ragdollOnce, 0.3)
		else
			stopLoop("Ragdoll")
		end
	end,
})

local explosionSection = UI:CreateSection(Tabs.Target, "Patlama", "Hedef konumunda patlama oluşturma")
UI:AddDropdown(explosionSection, {
	Name = "Patlama Türü",
	Flag = "ExplosionType",
	Options = { "BombMissile", "FireworkMissile", "BombDarkMatter", "BombBalloon", "BallSnowball" },
	Default = "BombMissile",
})
UI:AddButton(explosionSection, {
	Name = "Hedefi Patlat",
	Accent = true,
	Callback = function()
		task.spawn(Target.explodeTarget)
	end,
})
UI:AddToggle(explosionSection, {
	Name = "Loop Explode Target",
	Desc = "Hedefte sürekli patlama oluşturur (riskli)",
	Flag = "LoopExplodeTarget",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Explode", Target.explodeTarget, 0.8)
		else
			stopLoop("Explode")
		end
	end,
})

local blobSection = UI:CreateSection(Tabs.Target, "Blobman", "Blobman ile hedefe vurma sistemleri")
UI:AddToggle(blobSection, {
	Name = "Auto Sit Blobman",
	Desc = "Blobman otomatik oluşturup üzerine oturur",
	Flag = "AutoSitBlobman",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("AutoSitBlob", function()
				sitBlobman()
			end, 0.3)
		else
			stopLoop("AutoSitBlob")
		end
	end,
})
UI:AddButton(blobSection, {
	Name = "Blob Kick (Tek)",
	Accent = true,
	Callback = function()
		task.spawn(Target.blobKickOnce)
	end,
})
UI:AddToggle(blobSection, {
	Name = "Loop Blob Kick",
	Desc = "Blobman ile hedefe sürekli kick uygular",
	Flag = "LoopBlobKick",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("BlobKick", Target.blobKickOnce, 0.25)
		else
			stopLoop("BlobKick")
		end
	end,
})
UI:AddButton(blobSection, {
	Name = "Blobman'ı Yok Et",
	Callback = function()
		destroyMyBlobman()
		UI:Notify("C11K_FTAP", "Spawn edilmiş Blobman yok ediliyor.", 2)
	end,
})
