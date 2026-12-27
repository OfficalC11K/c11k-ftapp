do
	Anti.autoAntiLagMethod = "FPS + Spam"
	Anti.explosionVisualSaved = {}
	Anti.safePosActive = false
	Anti.posLockActive = false
	Anti.pcldBreakActive = false
	Anti.autoEnableConn = nil
	Anti.antiGrabTPActive = false
	Anti.antiBlobmanActive = false
	Anti.removeAntiInputActive = false
	Anti.removeAntiKickActive = false
	Anti.antiAntiKickActive = false
	Anti.inputBanjoActive = false
	Anti.explosionVisualConns = {}
	Anti.explosionVisualScripts = {}

	do
		local packetCount = 0
		local windowStart = os.clock()
		local function onPacket()
			if not UI:GetFeatureValue("AutoAntiLag") then
				return
			end
			local method = Anti.autoAntiLagMethod or "FPS + Spam"
			if method == "Sadece FPS" then
				return
			end
			packetCount += 1
			local now = os.clock()
			if now - windowStart >= 1 then
				if packetCount >= 35 then
					Anti.autoAntiLagTriggered = true
					refreshAntiStickyScript()
				end
				packetCount = 0
				windowStart = now
			end
		end
		for _, remote in ipairs({ Remotes.ExtendGrabLine, Remotes.CreateGrabLine }) do
			if remote and remote.OnClientEvent then
				pcall(function()
					remote.OnClientEvent:Connect(onPacket)
				end)
			end
		end
	end

	local function getHeldOwner()
		local char = getChar()
		if not char or not isAlive(char) then
			return nil
		end
		local found = ""
		local head = char:FindFirstChild("Head")
		local po = head and head:FindFirstChild("PartOwner")
		if po then
			found = tostring(po.Value or "")
		end
		if found == "" then
			for _, d in ipairs(char:GetDescendants()) do
				if d.Name == "PartOwner" then
					local val = tostring(d.Value or "")
					if val ~= "" then
						found = val
						break
					end
				end
			end
		end
		if found == "" then
			return nil
		end
		local plr = Players:FindFirstChild(found)
		if plr and plr ~= LocalPlayer and plr.Character and isAlive(plr.Character) then
			return plr
		end
		return nil
	end

	local function withTempTarget(plr, fn, ...)
		local oldPlayer = TargetState.player
		local oldSuppress = TargetState.suppressNotify
		TargetState.player = plr
		TargetState.suppressNotify = true
		local ok, res = pcall(fn, ...)
		TargetState.player = oldPlayer
		TargetState.suppressNotify = oldSuppress
		return ok and res
	end

	local function counterPush(hrp, velocity, duration)
		local bv = hrp:FindFirstChild("C11K_CounterVelocity")
		if bv then
			bv:Destroy()
		end
		bv = Instance.new("BodyVelocity")
		bv.Name = "C11K_CounterVelocity"
		bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		bv.P = 12500
		bv.Velocity = velocity
		bv.Parent = hrp
		game:GetService("Debris"):AddItem(bv, duration or 0.3)
	end

	local function counterRagdoll(hrp)
		for _ = 1, 8 do
			if not hrp.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
			fireRemote(Remotes.RagdollRemote, hrp, 1)
			task.wait(0.02)
		end
	end

	local function counterVoid(hrp)
		for _ = 1, 10 do
			if not hrp.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, hrp, CFrame.new(0, -5000, 0))
			task.wait(0.02)
		end
	end

	local function counterFreeze(hrp, hum)
		for _ = 1, 8 do
			if not hrp.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
			task.wait(0.02)
		end
		pcall(function()
			hrp.Anchored = true
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end)
		if hum then
			pcall(function()
				hum.WalkSpeed = 0
				hum.JumpPower = 0
				hum.Sit = false
			end)
		end
		task.delay(1.5, function()
			if hrp and hrp.Parent then
				pcall(function()
					hrp.Anchored = false
				end)
			end
			if hum and hum.Parent then
				pcall(function()
					hum.WalkSpeed = 16
					hum.JumpPower = 50
				end)
			end
		end)
	end

	local function counterDeath(hrp, hum)
		for _ = 1, 8 do
			if not hrp.Parent then
				break
			end
			fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
			task.wait(0.02)
		end
		if hum and hum.Parent then
			pcall(function()
				hum.BreakJointsOnDeath = false
				hum:ChangeState(Enum.HumanoidStateType.Dead)
				hum.Health = 0
			end)
		end
		fireRemote(Remotes.DestroyGrabLine, hrp)
	end

	local function runCounter(attacker, modeOverride)
		if not attacker or attacker == LocalPlayer then
			return
		end
		local char = attacker.Character
		local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
		if not hrp then
			return
		end
		local hum = getHum(char)
		local myHRP = getHRP()
		local mode = modeOverride or UI:GetFeatureValue("CounterMode") or "Ragdoll"
		fireRemote(Remotes.Struggle, LocalPlayer)
		if mode == "Ragdoll" then
			counterRagdoll(hrp)
		elseif mode == "Fling" then
			for _ = 1, 8 do
				if not hrp.Parent then
					break
				end
				fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
				task.wait(0.02)
			end
			local dir = myHRP and (hrp.Position - myHRP.Position) or Vector3.new(0, 1, 0)
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 1, 0)
			counterPush(hrp, Vector3.new(dir.X * 400, 500, dir.Z * 400), 0.35)
		elseif mode == "Void" then
			counterVoid(hrp)
		elseif mode == "Kick" then
			withTempTarget(attacker, Target.kickOnce, 0.6)
		elseif mode == "Bring" then
			withTempTarget(attacker, Target.bringOnce)
		elseif mode == "Freeze" then
			counterFreeze(hrp, hum)
		elseif mode == "Repulsion" then
			local dir = myHRP and (hrp.Position - myHRP.Position) or Vector3.new(0, 0, 1)
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)
			for _ = 1, 6 do
				if not hrp.Parent then
					break
				end
				fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
				task.wait(0.015)
			end
			counterPush(hrp, Vector3.new(dir.X * 300, 120, dir.Z * 300), 0.25)
			fireRemote(Remotes.DestroyGrabLine, hrp)
		elseif mode == "Sky Launch" then
			for _ = 1, 8 do
				if not hrp.Parent then
					break
				end
				fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
				task.wait(0.02)
			end
			counterPush(hrp, Vector3.new(0, 900, 0), 0.4)
		elseif mode == "Death" then
			counterDeath(hrp, hum)
		elseif mode == "Grab Line" then
			local anchor = myHRP and (myHRP.CFrame + Vector3.new(0, 40, 0)) or CFrame.new(0, 500, 0)
			for _ = 1, 10 do
				if not hrp.Parent then
					break
				end
				fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
				fireRemote(Remotes.CreateGrabLine, hrp, anchor)
				task.wait(0.02)
			end
			task.delay(0.15, function()
				if hrp and hrp.Parent then
					fireRemote(Remotes.DestroyGrabLine, hrp)
				end
			end)
		elseif mode == "Combined" then
			counterRagdoll(hrp)
			if hrp.Parent then
				counterPush(hrp, Vector3.new(0, 650, 0), 0.35)
			end
			if hrp.Parent then
				counterVoid(hrp)
			end
			fireRemote(Remotes.DestroyGrabLine, hrp)
		end
	end

	local counterSec = UI:CreateSection(Tabs.Anti, "Saldırgana Karşılık (Counter)", "Tutulduğunda saldırgana otomatik veya manuel karşılık verir")
	UI:AddDropdown(counterSec, {
		Name = "Karşılık Modu",
		Flag = "CounterMode",
		Options = { "Ragdoll", "Fling", "Void", "Kick", "Bring", "Freeze", "Repulsion", "Sky Launch", "Death", "Grab Line", "Combined" },
		Default = "Ragdoll",
	})
	UI:AddButton(counterSec, {
		Name = "Saldırgana Karşılık Ver (Tek)",
		Accent = true,
		Callback = function()
			local owner = getHeldOwner()
			if owner then
				task.spawn(function()
					runCounter(owner)
				end)
			else
				UI:Notify("C11K_FTAP", "Şu anda seni tutan bir saldırgan bulunamadı.", 2.5, Theme.Warning)
			end
		end,
	})
	UI:AddToggle(counterSec, {
		Name = "Auto Attacker",
		Desc = "Seni tutan oyuncuya seçili modla otomatik karşılık verir",
		Flag = "AutoAttacker",
		Default = false,
		Callback = function(v)
			if v then
				if Anti.autoAttackerTask then
					Anti.autoAttackerTask.active = false
				end
				local token = { active = true }
				Anti.autoAttackerTask = token
				task.spawn(function()
					local lastOwner = nil
					local lastRun = 0
					while token.active and UI:GetFeatureValue("AutoAttacker") and not State.unloaded do
						local owner = getHeldOwner()
						local now = os.clock()
						if owner then
							if lastOwner ~= owner or now - lastRun > 1.2 then
								lastOwner = owner
								lastRun = now
								runCounter(owner)
							end
						else
							lastOwner = nil
						end
						task.wait(0.2)
					end
				end)
			elseif Anti.autoAttackerTask then
				Anti.autoAttackerTask.active = false
				Anti.autoAttackerTask = nil
			end
		end,
	})
	UI:AddToggle(counterSec, {
		Name = "Fight Back",
		Desc = "Tutulduğun süre boyunca saldırgana sürekli karşılık verir",
		Flag = "FightBack",
		Default = false,
		Callback = function(v)
			if v then
				if Anti.fightBackTask then
					Anti.fightBackTask.active = false
				end
				local token = { active = true }
				Anti.fightBackTask = token
				task.spawn(function()
					while token.active and UI:GetFeatureValue("FightBack") and not State.unloaded do
						local owner = getHeldOwner()
						if owner then
							runCounter(owner)
						end
						task.wait(0.25)
					end
				end)
			elseif Anti.fightBackTask then
				Anti.fightBackTask.active = false
				Anti.fightBackTask = nil
			end
		end,
	})

	local function refreshSafePositionLoop()
		local want = UI:GetFeatureValue("AntiLoopTP") or UI:GetFeatureValue("AntiLoopKill")
		if not want then
			Anti.safePosActive = false
			return
		end
		if Anti.safePosActive then
			return
		end
		Anti.safePosActive = true
		task.spawn(function()
			local safeCF = nil
			while Anti.safePosActive and not State.unloaded do
				local char = getChar()
				local hrp = getHRP(char)
				local hum = getHum(char)
				if hrp and hum and hum.Health > 0 then
					local grounded = false
					pcall(function()
						grounded = hum.FloorMaterial ~= Enum.Material.Air
					end)
					local speed = 0
					pcall(function()
						speed = hrp.AssemblyLinearVelocity.Magnitude
					end)
					if grounded and speed < 150 then
						safeCF = hrp.CFrame
					end
					if safeCF then
						local moved = 0
						pcall(function()
							moved = (hrp.Position - safeCF.Position).Magnitude
						end)
						local threshold = tonumber(UI:GetFeatureValue("AntiLoopThreshold")) or 50
						local triggered = false
						if UI:GetFeatureValue("AntiLoopTP") and (moved > threshold or speed > 350) then
							triggered = true
						end
						if UI:GetFeatureValue("AntiLoopKill") and (moved > math.max(threshold * 2, 100) or hrp.Position.Y < -60) then
							triggered = true
						end
						if triggered then
							pcall(function()
								hum.Sit = false
								hum.PlatformStand = false
								hrp.AssemblyLinearVelocity = Vector3.zero
								hrp.AssemblyAngularVelocity = Vector3.zero
								hrp.CFrame = safeCF
							end)
							fireRemote(Remotes.Struggle, LocalPlayer)
						end
					end
				else
					safeCF = nil
				end
				task.wait(0.06)
			end
			Anti.safePosActive = false
		end)
	end

	local loopSec = UI:CreateSection(Tabs.Anti, "Anti-Loop / Konum Koruması", "Loop TP, loop kill, pozisyon kilidi ve donma korumaları")
	UI:AddToggle(loopSec, {
		Name = "Anti Loop TP",
		Desc = "Güvenli konumdan uzağa ışınlanırsan seni geri çeker",
		Flag = "AntiLoopTP",
		Default = false,
		Callback = function(v)
			if v then
				refreshSafePositionLoop()
			elseif not UI:GetFeatureValue("AntiLoopKill") then
				Anti.safePosActive = false
			end
		end,
	})
	UI:AddToggle(loopSec, {
		Name = "Anti Loop Kill",
		Desc = "Seni void'e/uzak noktaya taşıyan loop saldırılarına karşı güvenli konuma döner",
		Flag = "AntiLoopKill",
		Default = false,
		Callback = function(v)
			if v then
				refreshSafePositionLoop()
			elseif not UI:GetFeatureValue("AntiLoopTP") then
				Anti.safePosActive = false
			end
		end,
	})
	UI:AddSlider(loopSec, {
		Name = "Anti Loop Eşiği",
		Flag = "AntiLoopThreshold",
		Min = 20,
		Max = 200,
		Default = 50,
	})
	UI:AddToggle(loopSec, {
		Name = "Pos Lock (Pozisyon Kilidi)",
		Desc = "Açıldığı andaki konumda seni kilitler; kapatınca eski konuma döner",
		Flag = "PosLock",
		Default = false,
		Callback = function(v)
			if v then
				local hrp = getHRP()
				if not hrp then
					Anti.posLockActive = false
					return
				end
				Anti.posLockActive = true
				local lockCF = hrp.CFrame
				Anti.posLockCF = lockCF
				task.spawn(function()
					while Anti.posLockActive and UI:GetFeatureValue("PosLock") and not State.unloaded do
						local cur = getHRP()
						if cur then
							pcall(function()
								local assembly = cur.AssemblyRootPart or cur
								assembly.AssemblyLinearVelocity = Vector3.zero
								assembly.AssemblyAngularVelocity = Vector3.zero
								local offset = assembly.CFrame:ToObjectSpace(cur.CFrame)
								assembly.CFrame = lockCF * offset:Inverse()
							end)
						end
						task.wait(0.03)
					end
				end)
			else
				Anti.posLockActive = false
				if Anti.posLockCF then
					local cur = getHRP()
					if cur then
						pcall(function()
							cur.AssemblyLinearVelocity = Vector3.zero
							cur.AssemblyAngularVelocity = Vector3.zero
							cur.CFrame = Anti.posLockCF
						end)
					end
					Anti.posLockCF = nil
				end
			end
		end,
	})

	UI:AddToggle(loopSec, {
		Name = "Anti Freeze",
		Desc = "Karaktere uygulanan dondurma, anchor ve yabancı fizik kuvvetlerini temizler",
		Flag = "AntiFreeze",
		Default = false,
		Callback = function(v)
			if v then
				if Anti.antiFreezeTask then
					Anti.antiFreezeTask.active = false
				end
				local token = { active = true }
				Anti.antiFreezeTask = token
				task.spawn(function()
					while token.active and UI:GetFeatureValue("AntiFreeze") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						local hum = getHum(char)
						if char and hrp and hum and hum.Health > 0 then
							pcall(function()
								hrp.Anchored = false
							end)
							for _, obj in ipairs(char:GetDescendants()) do
								if obj:IsA("BodyPosition") or obj:IsA("BodyGyro") or obj:IsA("AlignPosition") or obj:IsA("AlignOrientation") or obj:IsA("BodyVelocity") or obj:IsA("BodyAngularVelocity") then
									if not string.find(obj.Name, "C11K", 1, true) then
										pcall(function()
											obj:Destroy()
										end)
									end
								end
							end
							pcall(function()
								hum.PlatformStand = false
								hum.AutoRotate = true
								local st = hum:GetState()
								if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown then
									hum:ChangeState(Enum.HumanoidStateType.Running)
								end
							end)
							if not UI:GetFeatureValue("WalkSpeed") and hum.WalkSpeed == 0 then
								pcall(function()
									hum.WalkSpeed = 16
								end)
							end
							if not UI:GetFeatureValue("JumpPower") and hum.JumpPower == 0 then
								pcall(function()
									hum.JumpPower = 50
								end)
							end
						end
						task.wait(0.08)
					end
				end)
			elseif Anti.antiFreezeTask then
				Anti.antiFreezeTask.active = false
				Anti.antiFreezeTask = nil
			end
		end,
	})

	UI:AddToggle(loopSec, {
		Name = "Anti-Sit",
		Desc = "Zorla oturtulmayı engeller; Blobman ve Gucci araçlarında oturmayı bozmaz",
		Flag = "AntiSit",
		Default = false,
		Callback = function(v)
			if v then
				if Anti.antiSitTask then
					Anti.antiSitTask.active = false
				end
				local token = { active = true }
				Anti.antiSitTask = token
				task.spawn(function()
					local allowed = { CreatureBlobman = true, TractorGreen = true, TractorRed = true, TractorOrange = true, SantaSleigh = true }
					while token.active and UI:GetFeatureValue("AntiSit") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						local hum = getHum(char)
						if char and hrp and hum and hum.Health > 0 then
							local seat = hum.SeatPart
							local seatParent = seat and seat.Parent
							local allowedSeat = seatParent and allowed[seatParent.Name]
							if hum.Sit and not allowedSeat then
								pcall(function()
									hum.Sit = false
									hum:ChangeState(Enum.HumanoidStateType.Running)
								end)
								local cam = workspace.CurrentCamera
								if cam then
									local look = cam.CFrame.LookVector
									local dir = Vector3.new(look.X, 0, look.Z)
									if dir.Magnitude > 0.01 then
										pcall(function()
											hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + dir.Unit)
										end)
									end
								end
							end
						end
						task.wait(0.05)
					end
				end)
			elseif Anti.antiSitTask then
				Anti.antiSitTask.active = false
				Anti.antiSitTask = nil
			end
		end,
	})

	UI:AddToggle(loopSec, {
		Name = "Anti-Ragdoll (On Blob)",
		Desc = "Blobman üzerinde ragdoll'a düşmeyi engeller ve oturmayı geri kazandırır",
		Flag = "AntiRagdollBlob",
		Default = false,
		Callback = function(v)
			if v then
				if Anti.antiRagdollBlobTask then
					Anti.antiRagdollBlobTask.active = false
				end
				local token = { active = true }
				Anti.antiRagdollBlobTask = token
				task.spawn(function()
					while token.active and UI:GetFeatureValue("AntiRagdollBlob") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						local hum = getHum(char)
						if char and hrp and hum and hum.Health > 0 then
							local seat = hum.SeatPart
							if seat and seat.Parent and seat.Parent.Name == "CreatureBlobman" then
								local st = hum:GetState()
								if hum.PlatformStand or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.Physics then
									fireRemote(Remotes.RagdollRemote, hrp, 0)
									pcall(function()
										hum.PlatformStand = false
										hum:ChangeState(Enum.HumanoidStateType.Running)
									end)
								end
								if not hum.Sit then
									pcall(function()
										seat:Sit(hum)
									end)
								end
							end
						end
						task.wait(0.08)
					end
				end)
			elseif Anti.antiRagdollBlobTask then
				Anti.antiRagdollBlobTask.active = false
				Anti.antiRagdollBlobTask = nil
			end
		end,
	})

	UI:AddToggle(loopSec, {
		Name = "Anti-Grab (TP)",
		Desc = "Tutulduğunda güvenli konumunun üstüne ışınlanarak grab'dan kaçar",
		Flag = "AntiGrabTP",
		Default = false,
		Callback = function(v)
			Anti.antiGrabTPActive = v
			if v then
				if Anti.antiGrabTPTask then
					Anti.antiGrabTPTask.active = false
				end
				local token = { active = true }
				Anti.antiGrabTPTask = token
				task.spawn(function()
					local safeCF = nil
					while token.active and Anti.antiGrabTPActive and UI:GetFeatureValue("AntiGrabTP") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						local hum = getHum(char)
						if hrp and hum and hum.Health > 0 then
							if getHeldOwner() then
								if safeCF then
									local goal = safeCF + Vector3.new(math.random(-15, 15), math.random(25, 50), math.random(-15, 15))
									pcall(function()
										hum.PlatformStand = false
										hum.Sit = false
										hrp.AssemblyLinearVelocity = Vector3.zero
										hrp.AssemblyAngularVelocity = Vector3.zero
										hrp.CFrame = goal
									end)
									fireRemote(Remotes.Struggle, LocalPlayer)
								end
							else
								local grounded = false
								pcall(function()
									grounded = hum.FloorMaterial ~= Enum.Material.Air
								end)
								if grounded then
									safeCF = hrp.CFrame
								end
							end
						end
						task.wait(0.12)
					end
				end)
			elseif Anti.antiGrabTPTask then
				Anti.antiGrabTPTask.active = false
				Anti.antiGrabTPTask = nil
			end
		end,
	})

	UI:AddToggle(loopSec, {
		Name = "Anti-Blobman",
		Desc = "Yakınındaki rakip Blobman detektörlerini etkisizleştirir",
		Flag = "AntiBlobman",
		Default = false,
		Callback = function(v)
			Anti.antiBlobmanActive = v
			if v then
				if Anti.antiBlobmanTask then
					Anti.antiBlobmanTask.active = false
				end
				local token = { active = true }
				Anti.antiBlobmanTask = token
				task.spawn(function()
					while token.active and Anti.antiBlobmanActive and UI:GetFeatureValue("AntiBlobman") and not State.unloaded do
						local myHRP = getHRP()
						if myHRP then
							for _, plr in ipairs(Players:GetPlayers()) do
								local folder = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
								if folder then
									for _, model in ipairs(folder:GetChildren()) do
										if model.Name == "CreatureBlobman" then
											local ok, near = pcall(function()
												local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
												return root and (root.Position - myHRP.Position).Magnitude <= 25
											end)
											if ok and near then
												for _, detName in ipairs({ "LeftDetector", "RightDetector" }) do
													local det = model:FindFirstChild(detName)
													if det and det:IsA("BasePart") then
														pcall(function()
															det.CanTouch = false
															det.CanQuery = false
															det.CanCollide = false
														end)
													end
												end
											end
										end
									end
								end
							end
						end
						task.wait(0.25)
					end
				end)
			elseif Anti.antiBlobmanTask then
				Anti.antiBlobmanTask.active = false
				Anti.antiBlobmanTask = nil
			end
		end,
	})

	local function refreshExplosionVisual()
		for _, c in ipairs(Anti.explosionVisualConns) do
			safeDisconnect(c)
		end
		Anti.explosionVisualConns = {}
		local enabled = UI:GetFeatureValue("AntiExplosionVisual")
		for _, scriptObj in ipairs(Anti.explosionVisualScripts) do
			if scriptObj and scriptObj.Parent then
				pcall(function()
					scriptObj.Enabled = (not enabled) and (Anti.explosionVisualSaved[scriptObj] ~= false)
				end)
			end
		end
		if not enabled then
			return
		end
		local ps = LocalPlayer:FindFirstChild("PlayerScripts")
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		for _, root in ipairs({ ps, pg }) do
			if root then
				for _, desc in ipairs(root:GetDescendants()) do
					if desc:IsA("LocalScript") and (desc.Name == "ClientExoplosionHandler" or desc.Name == "ClientExplosionHandler") then
						if Anti.explosionVisualSaved[desc] == nil then
							Anti.explosionVisualSaved[desc] = desc.Enabled
						end
						table.insert(Anti.explosionVisualScripts, desc)
						pcall(function()
							desc.Enabled = false
						end)
					end
				end
			end
		end
		table.insert(Anti.explosionVisualConns, workspace.DescendantAdded:Connect(function(obj)
			if not UI:GetFeatureValue("AntiExplosionVisual") then
				return
			end
			if obj:IsA("Explosion") then
				pcall(function()
					obj.BlastPressure = 0
					obj.BlastRadius = 0
					obj.Position = Vector3.new(0, -100000, 0)
					obj:Destroy()
				end)
			end
		end))
	end

	UI:AddToggle(loopSec, {
		Name = "Anti-Explosion (Visual)",
		Desc = "Explosion efektlerini ve ClientExplosionHandler scriptini kapatır",
		Flag = "AntiExplosionVisual",
		Default = false,
		Callback = function()
			refreshExplosionVisual()
		end,
	})

	UI:AddDropdown(loopSec, {
		Name = "Auto Anti-Lag Yöntemi",
		Flag = "AutoAntiLagMethod",
		Options = { "FPS + Spam", "Sadece FPS", "Sadece Spam" },
		Default = "FPS + Spam",
		Callback = function(v)
			Anti.autoAntiLagMethod = v
		end,
	})

	local inputSec2 = UI:CreateSection(Tabs.Anti, "Gelişmiş Anti-Kick ve Anti-Input", "Banjo anti-input, anti-kick temizleme, otomatik açma ve PCLD sıfırlama")

	UI:AddToggle(inputSec2, {
		Name = "Anti-Input (Banjo)",
		Desc = "InstrumentGuitarBanjo'yu sürekli tut/bırak ve kullanarak input-lag temizler",
		Flag = "AntiInputBanjo",
		Default = false,
		Callback = function(v)
			Anti.inputBanjoActive = v
			if v then
				if Anti.inputBanjoTask then
					Anti.inputBanjoTask.active = false
				end
				local token = { active = true }
				Anti.inputBanjoTask = token
				task.spawn(function()
					while token.active and Anti.inputBanjoActive and UI:GetFeatureValue("AntiInputBanjo") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						if char and isAlive(char) and hrp then
							local folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
							local item = folder and folder:FindFirstChild("InstrumentGuitarBanjo")
							if not item then
								invokeRemote(Remotes.SpawnToy, "InstrumentGuitarBanjo", hrp.CFrame * CFrame.new(0, 12, 10), Vector3.zero)
							else
								local holdPart = item:FindFirstChild("HoldPart") or item
								local holdFn = holdPart and holdPart:FindFirstChild("HoldItemRemoteFunction")
								local dropFn = holdPart and holdPart:FindFirstChild("DropItemRemoteFunction")
								if holdFn then
									pcall(function()
										holdFn:InvokeServer(item, char)
									end)
									task.wait(0.02)
									fireRemote(Remotes.Use, item)
									if dropFn then
										pcall(function()
											dropFn:InvokeServer(item, CFrame.new(0, 5000, 0), Vector3.zero)
										end)
									end
								end
							end
						end
						task.wait(0.12)
					end
				end)
			elseif Anti.inputBanjoTask then
				Anti.inputBanjoTask.active = false
				Anti.inputBanjoTask = nil
			end
		end,
	})

	UI:AddToggle(inputSec2, {
		Name = "Remove Anti-Input (Rakipler)",
		Desc = "Diğer oyuncuların elindeki yiyecek/toy'ları tut-bırak döngüsüne sokarak anti-input lag'lerini bozar",
		Flag = "RemoveAntiInput",
		Default = false,
		Callback = function(v)
			Anti.removeAntiInputActive = v
			if v then
				if Anti.removeAntiInputTask then
					Anti.removeAntiInputTask.active = false
				end
				local token = { active = true }
				Anti.removeAntiInputTask = token
				local allowed = {
					FoodHamburger = true,
					FoodBanana = true,
					FoodCoconut = true,
					InstrumentWoodwindOcarina = true,
					FoodPizzaCheese = true,
					FoodCakePink = true,
					FoodDonut = true,
					FoodBread = true,
					FoodHotdog = true,
				}
				task.spawn(function()
					while token.active and Anti.removeAntiInputActive and UI:GetFeatureValue("RemoveAntiInput") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						if char and hrp then
							for _, plr in ipairs(Players:GetPlayers()) do
								if plr ~= LocalPlayer then
									local folder = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
									if folder then
										for _, item in ipairs(folder:GetChildren()) do
											if allowed[item.Name] then
												local holdPart = item:FindFirstChild("HoldPart") or item:FindFirstChild("HoldItemRemoteFunction") and item
												local holdFn = holdPart and holdPart:FindFirstChild("HoldItemRemoteFunction")
												local dropFn = holdPart and holdPart:FindFirstChild("DropItemRemoteFunction")
												if holdFn then
													pcall(function()
														holdFn:InvokeServer(item, char)
													end)
													if dropFn then
														pcall(function()
															dropFn:InvokeServer(item, hrp.CFrame + Vector3.new(0, -2000, 0), Vector3.zero)
														end)
													end
												end
											end
										end
									end
								end
							end
						end
						task.wait(0.25)
					end
				end)
			elseif Anti.removeAntiInputTask then
				Anti.removeAntiInputTask.active = false
				Anti.removeAntiInputTask = nil
			end
		end,
	})

	UI:AddToggle(inputSec2, {
		Name = "Auto-Enable Anti-Kick",
		Desc = "'Flying' uyarısı gelince Anti-Kick [Item] otomatik açılır",
		Flag = "AutoEnableAntiKick",
		Default = false,
		Callback = function(v)
			if Anti.autoEnableConn then
				safeDisconnect(Anti.autoEnableConn)
				Anti.autoEnableConn = nil
			end
			if v and Remotes.GameCorrectionsNotify then
				Anti.autoEnableConn = Remotes.GameCorrectionsNotify.OnClientEvent:Connect(function(msg)
					if msg == "Flying" and UI:GetFeatureValue("AutoEnableAntiKick") then
						if not UI:GetFeatureValue("AntiKickItem") then
							task.defer(function()
								UI:SetFeature("AntiKickItem", true, false)
							end)
						end
					end
				end)
			end
		end,
	})

	UI:AddToggle(inputSec2, {
		Name = "Remove Anti-Kick [WD]",
		Desc = "Diğer oyuncuların StickyPart'lı anti-kick toylarını etkisizleştirir",
		Flag = "RemoveAntiKick",
		Default = false,
		Callback = function(v)
			Anti.removeAntiKickActive = v
			if v then
				if Anti.removeAntiKickTask then
					Anti.removeAntiKickTask.active = false
				end
				local token = { active = true }
				Anti.removeAntiKickTask = token
				task.spawn(function()
					while token.active and Anti.removeAntiKickActive and UI:GetFeatureValue("RemoveAntiKick") and not State.unloaded do
						for _, plr in ipairs(Players:GetPlayers()) do
							if plr ~= LocalPlayer then
								local folder = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
								if folder then
									for _, item in ipairs(folder:GetChildren()) do
										local sticky = item:FindFirstChild("StickyPart", true)
										if sticky and sticky:IsA("BasePart") then
											fireRemote(Remotes.SetNetworkOwner, sticky, sticky.CFrame)
											pcall(function()
												sticky.CanQuery = false
												sticky.CanTouch = false
												sticky.CanCollide = false
											end)
											for _, part in ipairs(item:GetDescendants()) do
												if part:IsA("BasePart") then
													pcall(function()
														part.CanTouch = false
														part.CanCollide = false
													end)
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
			elseif Anti.removeAntiKickTask then
				Anti.removeAntiKickTask.active = false
				Anti.removeAntiKickTask = nil
			end
		end,
	})

	UI:AddToggle(inputSec2, {
		Name = "Anti-AntiKick (Bypass)",
		Desc = "Seçili hedefin StickyPart'larını sahiplenip kendi FirePlayerPart'ına bağlar",
		Flag = "AntiAntiKickBypass",
		Default = false,
		Callback = function(v)
			Anti.antiAntiKickActive = v
			if v then
				if Anti.antiAntiKickTask then
					Anti.antiAntiKickTask.active = false
				end
				local token = { active = true }
				Anti.antiAntiKickTask = token
				task.spawn(function()
					while token.active and Anti.antiAntiKickActive and UI:GetFeatureValue("AntiAntiKickBypass") and not State.unloaded do
						local target = getSelectedTarget()
						if target and target.Character then
							local folder = workspace:FindFirstChild(target.Name .. "SpawnedInToys")
							local myChar = getChar()
							local myHRP = getHRP(myChar)
							local myFire = myHRP and (myHRP:FindFirstChild("FirePlayerPart") or myHRP)
							if folder and myFire then
								for _, item in ipairs(folder:GetChildren()) do
									local sticky = item:FindFirstChild("StickyPart", true)
									if sticky and sticky:IsA("BasePart") then
										fireRemote(Remotes.SetNetworkOwner, sticky, sticky.CFrame)
										pcall(function()
											sticky.CanQuery = false
											sticky.CanCollide = false
											sticky.CanTouch = false
										end)
										fireRemote(Remotes.StickyPartEvent, sticky, myFire, CFrame.new(0, -10, 5))
									end
								end
							end
						end
						task.wait(0.15)
					end
				end)
			elseif Anti.antiAntiKickTask then
				Anti.antiAntiKickTask.active = false
				Anti.antiAntiKickTask = nil
			end
		end,
	})

	UI:AddToggle(inputSec2, {
		Name = "Auto Break PCLD (Riskli)",
		Desc = "Karakteri sürekli sıfırlar (PCLD takibini bozmak için; ölüm/doğma döngüsü yaratır)",
		Flag = "AutoPcldBreak",
		Default = false,
		Callback = function(v)
			Anti.pcldBreakActive = v
			if v then
				if Anti.pcldBreakTask then
					Anti.pcldBreakTask.active = false
				end
				local token = { active = true }
				Anti.pcldBreakTask = token
				task.spawn(function()
					while token.active and Anti.pcldBreakActive and UI:GetFeatureValue("AutoPcldBreak") and not State.unloaded do
						local char = getChar()
						local hrp = getHRP(char)
						local hum = getHum(char)
						if char and hrp and hum and hum.Health > 0 then
							local saved = hrp.CFrame
							pcall(function()
								hrp.CFrame = CFrame.new(hrp.Position.X, 50000, hrp.Position.Z)
							end)
							task.wait(0.05)
							pcall(function()
								hum.Health = 0
							end)
							task.wait(1.2)
							local newHRP = getHRP()
							if newHRP then
								pcall(function()
									newHRP.CFrame = saved
								end)
							end
						end
						task.wait(0.5)
					end
				end)
			elseif Anti.pcldBreakTask then
				Anti.pcldBreakTask.active = false
				Anti.pcldBreakTask = nil
			end
		end,
	})
end
