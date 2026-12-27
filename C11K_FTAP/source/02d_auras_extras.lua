do
	local auraExtraSec = UI:CreateSection(Tabs.Target, "Gelişmiş Auralar", "Işınlama, dondurma, yakalama, oturtma, telekinesis ve ölüm auraları")

	local function getSpawnPoint()
		local spawn = workspace:FindFirstChild("SpawnLocation")
		if not spawn then
			local list = workspace:FindFirstChild("SpawnLocations")
			spawn = list and list:FindFirstChildWhichIsA("BasePart", true)
		end
		if spawn and spawn:IsA("BasePart") then
			return spawn.CFrame + Vector3.new(0, 5, 0)
		end
		return CFrame.new(0, 10, 0)
	end

	UI:AddToggle(auraExtraSec, {
		Name = "Teleport Aura (Spawn)",
		Desc = "Yarıçaptaki oyuncuları spawn noktasına ışınlar",
		Flag = "AuraTeleport",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("Aura_Teleport", function()
					local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
					local spawnCF = getSpawnPoint()
					forEachNearbyPlayer(radius, function(plr, hrp)
						local goal = spawnCF + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
						fireRemote(Remotes.SetNetworkOwner, hrp, goal)
					end)
				end, 0.25)
			else
				stopLoop("Aura_Teleport")
			end
		end,
	})

	UI:AddToggle(auraExtraSec, {
		Name = "Freeze Aura",
		Desc = "Yarıçaptaki oyuncuları kısa süreli dondurur",
		Flag = "AuraFreeze",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("Aura_Freeze", function()
					local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
					forEachNearbyPlayer(radius, function(plr, hrp, char)
						local hum = getHum(char)
						fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
						pcall(function()
							hrp.Anchored = true
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
						end)
						if hum then
							pcall(function()
								hum.WalkSpeed = 0
								hum.JumpPower = 0
							end)
						end
						task.delay(0.35, function()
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
					end)
				end, 0.45)
			else
				stopLoop("Aura_Freeze")
			end
		end,
	})

	UI:AddToggle(auraExtraSec, {
		Name = "Grab Aura",
		Desc = "Yarıçaptaki oyuncuları kameranın önüne çeker",
		Flag = "AuraGrab",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("Aura_Grab", function()
					local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
					local cam = workspace.CurrentCamera
					if not cam then
						return
					end
					local holdCF = cam.CFrame * CFrame.new(0, 2, -8)
					forEachNearbyPlayer(radius, function(plr, hrp)
						fireRemote(Remotes.SetNetworkOwner, hrp, holdCF)
					end)
				end, 0.15)
			else
				stopLoop("Aura_Grab")
			end
		end,
	})

	UI:AddToggle(auraExtraSec, {
		Name = "Sit Aura",
		Desc = "Yarıçaptaki oyuncuları oturtur ve fiziklerini kilitler",
		Flag = "AuraSit",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("Aura_Sit", function()
					local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
					forEachNearbyPlayer(radius, function(plr, hrp, char)
						local hum = getHum(char)
						if hum then
							fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
							pcall(function()
								hum.Sit = true
								hum.PlatformStand = true
								hrp.AssemblyLinearVelocity = Vector3.zero
							end)
						end
					end)
				end, 0.2)
			else
				stopLoop("Aura_Sit")
			end
		end,
	})

	local teleCleanup = {}
	local function clearTeleAura()
		for plr, data in pairs(teleCleanup) do
			for _, obj in pairs(data) do
				if obj and obj.Parent then
					pcall(function()
						obj:Destroy()
					end)
				end
			end
			teleCleanup[plr] = nil
		end
	end

	UI:AddToggle(auraExtraSec, {
		Name = "Telekinesis Aura",
		Desc = "Yakındaki oyuncuları kameranın 15 stud önünde BodyPosition/BodyGyro ile tutar",
		Flag = "AuraTelekinesis",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("Aura_Telekinesis", function()
					local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
					local myHRP = getHRP()
					local cam = workspace.CurrentCamera
					if not myHRP or not cam then
						return
					end
					local focus = myHRP.Position + cam.CFrame.LookVector * 15 + Vector3.new(0, 5, 0)
					forEachNearbyPlayer(radius, function(plr, hrp, char)
						for _, d in ipairs(char:GetDescendants()) do
							if d:IsA("BasePart") then
								d.CanCollide = false
							end
						end
						local bp = hrp:FindFirstChild("C11K_AuraTeleBP")
						if not bp then
							bp = Instance.new("BodyPosition")
							bp.Name = "C11K_AuraTeleBP"
							bp.MaxForce = Vector3.new(100000, 100000, 100000)
							bp.D = 500
							bp.P = 50000
							bp.Parent = hrp
						end
						local bg = hrp:FindFirstChild("C11K_AuraTeleBG")
						if not bg then
							bg = Instance.new("BodyGyro")
							bg.Name = "C11K_AuraTeleBG"
							bg.MaxTorque = Vector3.new(100000, 100000, 100000)
							bg.D = 500
							bg.P = 50000
							bg.Parent = hrp
						end
						bp.Position = focus
						bg.CFrame = CFrame.new(hrp.Position, myHRP.Position)
						teleCleanup[plr] = { bp, bg }
						fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
					end)
				end, 0.08)
			else
				stopLoop("Aura_Telekinesis")
				clearTeleAura()
			end
		end,
	})

	UI:AddToggle(auraExtraSec, {
		Name = "Death Aura",
		Desc = "Yarıçaptaki oyuncuları sahiplik alıp ölüm durumuna zorlar (riskli)",
		Flag = "AuraDeath",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("Aura_Death", function()
					local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
					forEachNearbyPlayer(radius, function(plr, hrp, char)
						local hum = getHum(char)
						if hum and hum.Health > 0 then
							fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
							task.wait(0.03)
							pcall(function()
								hum.BreakJointsOnDeath = false
								hum:ChangeState(Enum.HumanoidStateType.Dead)
								hum.Health = 0
							end)
						end
					end)
				end, 0.35)
			else
				stopLoop("Aura_Death")
			end
		end,
	})
end
