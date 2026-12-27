do
	local MiscEx = {
		spiderConn = nil,
		waterSaved = nil,
		platformPart = nil,
		platformSaved = nil,
		desyncTask = nil,
		invisSaved = nil,
		invisConn = nil,
		tractorConn = nil,
		tractorGyro = nil,
		fakeDeath = false,
		plotBreakBusy = false,
	}

	local function getOceanParts()
		local parts = {}
		local map = workspace:FindFirstChild("Map")
		local always = map and map:FindFirstChild("AlwaysHereTweenedObjects")
		local ocean = always and always:FindFirstChild("Ocean")
		local obj = ocean and ocean:FindFirstChild("Object")
		local model = obj and obj:FindFirstChild("ObjectModel")
		if model then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(parts, d)
				end
			end
		end
		if #parts == 0 then
			for _, obj2 in ipairs(workspace:GetDescendants()) do
				if obj2:IsA("BasePart") and (obj2.Name == "Ocean" or obj2.Name == "Water") then
					table.insert(parts, obj2)
				end
			end
		end
		return parts
	end

	local function restoreWaterWalk()
		if not MiscEx.waterSaved then
			return
		end
		for part, props in pairs(MiscEx.waterSaved) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = props.CanCollide
					part.Transparency = props.Transparency
				end)
			end
		end
		MiscEx.waterSaved = nil
	end

	local function applyWaterWalk()
		restoreWaterWalk()
		MiscEx.waterSaved = {}
		for _, part in ipairs(getOceanParts()) do
			MiscEx.waterSaved[part] = { CanCollide = part.CanCollide, Transparency = part.Transparency }
			pcall(function()
				part.CanCollide = true
				if part.Transparency < 1 then
					part.Transparency = math.min(part.Transparency, 0.35)
				end
			end)
		end
	end

	local function getWaypointCF(label)
		if label == "Spawn" or label == "" or label == nil then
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
		local wp = workspace:FindFirstChild("Waypoints")
		local node = wp and wp:FindFirstChild(label, true)
		if not node then
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj.Name == label and (obj:IsA("BasePart") or obj:IsA("Model")) then
					node = obj
					break
				end
			end
		end
		if node then
			if node:IsA("BasePart") then
				return node.CFrame + Vector3.new(0, 5, 0)
			end
			if node:IsA("Model") then
				local ok, cf = pcall(function()
					return node:GetPivot()
				end)
				if ok and cf then
					return cf + Vector3.new(0, 5, 0)
				end
				local part = node:FindFirstChildWhichIsA("BasePart", true)
				if part then
					return part.CFrame + Vector3.new(0, 5, 0)
				end
			end
		end
		return nil
	end

	local function buildLocationOptions()
		local list = { "Spawn" }
		local seen = { Spawn = true }
		local wp = workspace:FindFirstChild("Waypoints")
		if wp then
			for _, child in ipairs(wp:GetChildren()) do
				if (child:IsA("BasePart") or child:IsA("Model")) and not seen[child.Name] then
					seen[child.Name] = true
					table.insert(list, child.Name)
				end
			end
		end
		if #list == 1 then
			table.insert(list, "BlueHouse")
			table.insert(list, "TudorHouse")
		end
		return list
	end

	local function serverHop(lowest)
		local ok, data = pcall(function()
			local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"
			local body = game:HttpGet(url)
			return HttpService:JSONDecode(body)
		end)
		if not (ok and type(data) == "table" and type(data.data) == "table") then
			return false
		end
		local chosen = nil
		local bestPlaying = math.huge
		for _, srv in ipairs(data.data) do
			if srv.id and srv.id ~= game.JobId and (tonumber(srv.playing) or 0) < (tonumber(srv.maxPlayers) or 25) then
				local playing = tonumber(srv.playing) or 0
				if lowest then
					if playing < bestPlaying then
						bestPlaying = playing
						chosen = srv
					end
				else
					chosen = srv
					break
				end
			end
		end
		if chosen then
			return pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, chosen.id, LocalPlayer)
			end)
		end
		return false
	end

	local function getSelectedPlot()
		local label = UI:GetFeatureValue("PlotBreakSelect") or "Plot1 (Green)"
		local num = tostring(label):match("Plot(%d+)") or "1"
		local plots = workspace:FindFirstChild("Plots")
		return plots and plots:FindFirstChild("Plot" .. num), num
	end

	local function findOrCreateShuriken()
		local folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
		if not folder then
			return nil
		end
		for _, obj in ipairs(folder:GetChildren()) do
			if (obj.Name == "NinjaShuriken" or obj.Name == "Noclipped") and obj:FindFirstChild("StickyPart") and obj:FindFirstChild("SoundPart") then
				return obj
			end
		end
		local hrp = getHRP()
		if not hrp then
			return nil
		end
		invokeRemote(Remotes.SpawnToy, "NinjaShuriken", hrp.CFrame * CFrame.new(5, 8, 20), Vector3.zero)
		local start = os.clock()
		repeat
			task.wait(0.05)
			folder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
			if folder then
				for _, obj in ipairs(folder:GetChildren()) do
					if obj.Name == "NinjaShuriken" and obj:FindFirstChild("StickyPart") and obj:FindFirstChild("SoundPart") then
						return obj
					end
				end
			end
		until os.clock() - start > 1.5
		return nil
	end

	local function attemptPlotBreak()
		if MiscEx.plotBreakBusy then
			return false
		end
		MiscEx.plotBreakBusy = true
		local ok, success, message = pcall(function()
			local plot, num = getSelectedPlot()
			local plotArea = plot and (plot:FindFirstChild("PlotArea") or plot)
			if not plotArea then
				return false, "Plot bulunamadı: Plot" .. tostring(num)
			end
			local shur = findOrCreateShuriken()
			if not shur then
				return false, "NinjaShuriken oluşturulamadı"
			end
			local soundPart = shur:FindFirstChild("SoundPart")
			local sticky = shur:FindFirstChild("StickyPart")
			if not sticky then
				return false, "StickyPart yok"
			end
			if soundPart then
				for _ = 1, 20 do
					fireRemote(Remotes.SetNetworkOwner, soundPart, soundPart.CFrame)
					local owner = soundPart:FindFirstChild("PartOwner")
					if owner and owner.Value == LocalPlayer.Name then
						break
					end
					task.wait(0.015)
				end
			end
			for _, obj in ipairs(shur:GetChildren()) do
				if obj:IsA("BasePart") then
					pcall(function()
						obj.CanTouch = false
						obj.CanCollide = false
						obj.CanQuery = false
						if obj.Transparency == 0 then
							obj.Transparency = 1
						end
					end)
				end
			end
			shur.Name = "Noclipped"
			local offset = CFrame.new(1099511627776, 1099511627776, 1099511627776, 1, 0, 0, 0, 1, 0, 0, 0, 1)
			fireRemote(Remotes.StickyPartEvent, sticky, plotArea, offset)
			return true, "Plot" .. tostring(num) .. " için shuriken gönderildi"
		end)
		MiscEx.plotBreakBusy = false
		if not ok then
			UI:Notify("C11K_FTAP", "Plot Break hatası: " .. tostring(success), 3, Theme.Warning)
			return false
		end
		if success then
			UI:Notify("C11K_FTAP", "Plot kırma denemesi gönderildi: " .. tostring(message), 2.5, Theme.Success)
			return true
		end
		UI:Notify("C11K_FTAP", tostring(message or "Plot kırılamadı."), 2.5, Theme.Warning)
		return false
	end

	local function claimPlot()
		local plots = workspace:FindFirstChild("Plots")
		if not plots then
			UI:Notify("C11K_FTAP", "Plots klasörü bulunamadı.", 2, Theme.Warning)
			return
		end
		for _, plot in ipairs(plots:GetChildren()) do
			local sign = plot:FindFirstChild("PlotSign")
			local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
			local owned = false
			if owners then
				for _, val in ipairs(owners:GetChildren()) do
					if val:IsA("StringValue") and val.Value ~= "" then
						owned = true
						break
					end
				end
			end
			if not owned then
				local signNode = sign and sign:FindFirstChild("Sign")
				local plus = signNode and signNode:FindFirstChild("Plus")
				local grabPart = plus and plus:FindFirstChild("PlusGrabPart")
				if grabPart and grabPart:IsA("BasePart") then
					local hrp = getHRP()
					if hrp then
						pcall(function()
							hrp.CFrame = grabPart.CFrame * CFrame.new(-5, 0, -5)
						end)
					end
					for _ = 1, 15 do
						fireRemote(Remotes.SetNetworkOwner, grabPart, grabPart.CFrame)
						task.wait(0.02)
					end
					UI:Notify("C11K_FTAP", "Sahipsiz plot için claim denemesi yapıldı: " .. tostring(plot.Name), 2.5, Theme.Success)
					return
				end
			end
		end
		UI:Notify("C11K_FTAP", "Sahipsiz plot veya PlusGrabPart bulunamadı.", 2.5, Theme.Warning)
	end

	local function bringTrain()
		task.spawn(function()
			local map = workspace:FindFirstChild("Map")
			local always = map and map:FindFirstChild("AlwaysHereTweenedObjects")
			local train = always and always:FindFirstChild("Train")
			local model = train and (train:FindFirstChild("ObjectModel", true) or train:FindFirstChildWhichIsA("Model", true))
			local root = model and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true))
			local myHRP = getHRP()
			if not root or not myHRP then
				UI:Notify("C11K_FTAP", "Tren veya karakter bulunamadı.", 2.5, Theme.Warning)
				return
			end
			local follow = root.Parent and root.Parent:FindFirstChild("FollowThisPart")
			if follow then
				for _, name in ipairs({ "AlignPosition", "AlignOrientation" }) do
					local mover = follow:FindFirstChild(name)
					if mover then
						pcall(function()
							mover.Enabled = false
						end)
					end
				end
			end
			for _ = 1, 20 do
				fireRemote(Remotes.SetNetworkOwner, root, myHRP.CFrame * CFrame.new(0, 4, 14))
				task.wait(0.03)
			end
			UI:Notify("C11K_FTAP", "Tren getirme denemesi tamamlandı.", 2.5)
		end)
	end

	local moveExtra = UI:CreateSection(Tabs.Misc, "Gelişmiş Hareket", "Spider, Water Walk, Platform TP, Desync, Invisibility ve Tractor hızı")
	UI:AddToggle(moveExtra, {
		Name = "Spider (Duvar Tırmanma)",
		Desc = "Duvara bakarak hareket ederken yukarı tırmanır",
		Flag = "Spider",
		Default = false,
		Callback = function(v)
			if MiscEx.spiderConn then
				MiscEx.spiderConn:Disconnect()
				MiscEx.spiderConn = nil
			end
			if v then
				MiscEx.spiderConn = RunService.Heartbeat:Connect(function()
					if not UI:GetFeatureValue("Spider") then
						return
					end
					pcall(function()
						local char = getChar()
						local hrp = getHRP(char)
						local hum = getHum(char)
						if not char or not hrp or not hum or hum.Health <= 0 then
							return
						end
						if hum.MoveDirection.Magnitude <= 0 then
							return
						end
						local params = RaycastParams.new()
						params.FilterDescendantsInstances = { char }
						params.FilterType = Enum.RaycastFilterType.Exclude
						local hit = workspace:Raycast(hrp.Position, hrp.CFrame.LookVector * 2.5, params)
						if hit then
							local climb = tonumber(UI:GetFeatureValue("SpiderClimbSpeed")) or 35
							local vel = hrp.AssemblyLinearVelocity
							hrp.AssemblyLinearVelocity = Vector3.new(vel.X, climb, vel.Z)
						end
					end)
				end)
			end
		end,
	})
	UI:AddSlider(moveExtra, {
		Name = "Tırmanma Hızı",
		Flag = "SpiderClimbSpeed",
		Min = 20,
		Max = 120,
		Default = 35,
	})
	UI:AddToggle(moveExtra, {
		Name = "Water Walk (Su Üstünde Yürüme)",
		Desc = "Okyanus parçalarını yerel olarak katılaştırır",
		Flag = "WaterWalk",
		Default = false,
		Callback = function(v)
			if v then
				applyWaterWalk()
			else
				restoreWaterWalk()
			end
		end,
	})
	UI:AddToggle(moveExtra, {
		Name = "Platform TP (Sky Platform)",
		Desc = "Gökyüzünde güvenli platform oluşturur ve oraya ışınlanır; kapatınca eski konuma döner",
		Flag = "PlatformTP",
		Default = false,
		Callback = function(v)
			if v then
				local hrp = getHRP()
				if not hrp then
					return
				end
				MiscEx.platformSaved = hrp.CFrame
				local part = workspace:FindFirstChild("C11K_SkyBase")
				if not part then
					part = Instance.new("Part")
					part.Name = "C11K_SkyBase"
					part.Anchored = true
					part.Size = Vector3.new(1500, 2, 1500)
					part.CFrame = CFrame.new(0, 1000000, 0)
					part.Transparency = 0.5
					part.Color = Theme.Accent
					part.CanCollide = true
					part.Parent = workspace
				end
				MiscEx.platformPart = part
				pcall(function()
					hrp.CFrame = part.CFrame + Vector3.new(0, 5, 0)
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
				end)
			else
				if MiscEx.platformSaved then
					local hrp = getHRP()
					if hrp then
						pcall(function()
							hrp.CFrame = MiscEx.platformSaved
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
						end)
					end
					MiscEx.platformSaved = nil
				end
				if MiscEx.platformPart and MiscEx.platformPart.Parent then
					MiscEx.platformPart:Destroy()
				end
				MiscEx.platformPart = nil
			end
		end,
	})
	UI:AddToggle(moveExtra, {
		Name = "Position Desync (Görünmezlik)",
		Desc = "S2PhysicsSenderRate ve PhysicsRepRootPart ile diğer oyunculara karşı pozisyon senkronunu bozar (executor desteği gerekir)",
		Flag = "PositionDesync",
		Default = false,
		Callback = function(v)
			if MiscEx.desyncTask then
				MiscEx.desyncTask.active = false
				MiscEx.desyncTask = nil
			end
			if not v then
				local root = getHRP()
				if root and type(sethiddenproperty) == "function" then
					pcall(sethiddenproperty, root, "PhysicsRepRootPart", nil)
				end
				return
			end
			if type(sethiddenproperty) ~= "function" or type(setfflag) ~= "function" or type(getfflag) ~= "function" then
				UI:Notify("C11K_FTAP", "Position Desync bu executor tarafından desteklenmiyor.", 3, Theme.Warning)
				return
			end
			pcall(setfflag, "S2PhysicsSenderRate", "1000")
			local token = { active = true }
			MiscEx.desyncTask = token
			task.spawn(function()
				while token.active and UI:GetFeatureValue("PositionDesync") and not State.unloaded do
					local root = getHRP()
					if root then
						pcall(sethiddenproperty, root, "PhysicsRepRootPart", nil)
						task.wait(0.1)
						if token.active and root.Parent then
							pcall(sethiddenproperty, root, "PhysicsRepRootPart", root)
						end
					else
						task.wait(0.1)
					end
					task.wait(0.05)
				end
				local root = getHRP()
				if root and type(sethiddenproperty) == "function" then
					pcall(sethiddenproperty, root, "PhysicsRepRootPart", nil)
				end
			end)
		end,
	})
	UI:AddToggle(moveExtra, {
		Name = "Invisibility (Noclip Gizlenme)",
		Desc = "Karakteri zemine gömüp kamerayı yukarı kaydırarak görünmezlik sağlar; kapatınca eski konuma döner",
		Flag = "Invisibility",
		Default = false,
		Callback = function(v)
			if MiscEx.invisConn then
				MiscEx.invisConn:Disconnect()
				MiscEx.invisConn = nil
			end
			if v then
				local char = getChar()
				local hrp = getHRP(char)
				local cam = workspace.CurrentCamera
				if not char or not hrp or not cam then
					return
				end
				MiscEx.invisSaved = {
					position = hrp.Position,
					camera = cam.CFrame,
					transparency = hrp.Transparency,
					char = char,
					hrp = hrp,
					cam = cam,
				}
				pcall(function()
					hrp.Transparency = 1
				end)
				local pos = hrp.Position
				local down = pos.Y - 20
				pcall(function()
					hrp.CFrame = CFrame.new(pos.X, down, pos.Z)
					hrp.AssemblyLinearVelocity = Vector3.zero
					cam.CFrame = CFrame.new(pos.X, pos.Y + 10, pos.Z) * cam.CFrame.Rotation
				end)
				MiscEx.invisConn = RunService.Stepped:Connect(function()
					if not UI:GetFeatureValue("Invisibility") then
						return
					end
					local c = getChar()
					if c then
						for _, part in ipairs(c:GetDescendants()) do
							if part:IsA("BasePart") then
								part.CanCollide = false
							end
						end
					end
				end)
			else
				local s = MiscEx.invisSaved
				MiscEx.invisSaved = nil
				if s then
					if s.hrp and s.hrp.Parent then
						pcall(function()
							s.hrp.CFrame = CFrame.new(s.hrp.Position.X, s.position.Y, s.hrp.Position.Z)
							s.hrp.Transparency = s.transparency or 0
							s.hrp.AssemblyLinearVelocity = Vector3.zero
						end)
					end
					if s.cam then
						pcall(function()
							s.cam.CFrame = s.camera
						end)
					end
				end
			end
		end,
	})
	UI:AddToggle(moveExtra, {
		Name = "Speed Tractor",
		Desc = "Tractor aracındayken gaz verince hızı 100'e, nitro açıksa 300'e çıkarır",
		Flag = "SpeedTractor",
		Default = false,
		Callback = function(v)
			if MiscEx.tractorConn then
				MiscEx.tractorConn:Disconnect()
				MiscEx.tractorConn = nil
			end
			if MiscEx.tractorGyro then
				MiscEx.tractorGyro:Destroy()
				MiscEx.tractorGyro = nil
			end
			if v then
				local names = { TractorGreen = true, TractorRed = true, TractorOrange = true }
				MiscEx.tractorConn = RunService.Heartbeat:Connect(function(dt)
					if not UI:GetFeatureValue("SpeedTractor") then
						return
					end
					local char = getChar()
					local hum = getHum(char)
					local seat = hum and hum.SeatPart
					local model = seat and seat.Parent
					if not (seat and model and names[model.Name]) then
						if MiscEx.tractorGyro then
							MiscEx.tractorGyro:Destroy()
							MiscEx.tractorGyro = nil
						end
						return
					end
					local root = model.PrimaryPart or seat
					if not root then
						return
					end
					pcall(function()
						if not MiscEx.tractorGyro or MiscEx.tractorGyro.Parent ~= root then
							if MiscEx.tractorGyro then
								MiscEx.tractorGyro:Destroy()
							end
							local bg = Instance.new("BodyGyro")
							bg.MaxTorque = Vector3.new(1000000, 0, 1000000)
							bg.P = 50000
							bg.D = 5000
							bg.CFrame = root.CFrame
							bg.Parent = root
							MiscEx.tractorGyro = bg
						end
						local look = root.CFrame.LookVector
						local flat = Vector3.new(look.X, 0, look.Z)
						if flat.Magnitude > 0.01 then
							flat = flat.Unit
							MiscEx.tractorGyro.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
						end
						local throttle = seat.Throttle or 0
						local vel = root.AssemblyLinearVelocity
						if math.abs(throttle) > 0.05 and flat.Magnitude > 0.01 then
							local speed = UI:GetFeatureValue("TractorNitro") and 300 or 100
							local dir = throttle > 0 and flat or -flat
							root.AssemblyLinearVelocity = dir * speed + Vector3.new(0, vel.Y, 0)
						end
						root.AssemblyAngularVelocity = Vector3.new(0, root.AssemblyAngularVelocity.Y, 0)
					end)
				end)
			end
		end,
	})
	UI:AddToggle(moveExtra, {
		Name = "Tractor Nitro",
		Desc = "Speed Tractor açıkken hızı 300'e çıkarır",
		Flag = "TractorNitro",
		Default = false,
	})
	UI:AddToggle(moveExtra, {
		Name = "Fake Death (Sahte Ölüm)",
		Desc = "Yerel olarak fizik/ragdoll durumuna geçer; kapatınca normale döner",
		Flag = "FakeDeath",
		Default = false,
		Callback = function(v)
			local hum = getHum()
			if not hum then
				return
			end
			MiscEx.fakeDeath = v
			if v then
				pcall(function()
					hum.PlatformStand = true
					hum:ChangeState(Enum.HumanoidStateType.Physics)
				end)
			else
				pcall(function()
					hum.PlatformStand = false
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end)
			end
		end,
	})
	UI:AddToggle(moveExtra, {
		Name = "FPS Cap (setfpscap)",
		Desc = "Executor destekliyorsa FPS üst sınırını ayarlar; kapatınca 240'a döner",
		Flag = "FpsCapEnabled",
		Default = false,
		Callback = function(v)
			if type(setfpscap) ~= "function" then
				if v then
					UI:Notify("C11K_FTAP", "Bu executor setfpscap desteklemiyor.", 3, Theme.Warning)
				end
				return
			end
			if v then
				pcall(setfpscap, tonumber(UI:GetFeatureValue("FpsCapValue")) or 120)
			else
				pcall(setfpscap, 240)
			end
		end,
	})
	UI:AddSlider(moveExtra, {
		Name = "FPS Limiti",
		Flag = "FpsCapValue",
		Min = 30,
		Max = 360,
		Default = 120,
		Step = 10,
		Callback = function(v)
			if UI:GetFeatureValue("FpsCapEnabled") and type(setfpscap) == "function" then
				pcall(setfpscap, v)
			end
		end,
	})

	local tpExtra = UI:CreateSection(Tabs.Misc, "Işınlanma ve Sunucu", "Konum ışınlama, hedef izleme, tren getirme, düşük oyunculu sunucu ve otomatik hop")
	local locList = buildLocationOptions()
	UI:AddDropdown(tpExtra, {
		Name = "Işınlanma Noktası",
		Flag = "TeleportLocation",
		Options = locList,
		Default = locList[1] or "Spawn",
	})
	UI:AddButton(tpExtra, {
		Name = "Seçili Noktaya Işınlan",
		Accent = true,
		Callback = function()
			local label = UI:GetFeatureValue("TeleportLocation") or "Spawn"
			local cf = getWaypointCF(label)
			local hrp = getHRP()
			if not cf then
				UI:Notify("C11K_FTAP", "Konum bulunamadı: " .. tostring(label), 2.5, Theme.Warning)
				return
			end
			if hrp then
				hrp.CFrame = cf
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				UI:Notify("C11K_FTAP", "Işınlanıldı: " .. tostring(label), 2)
			end
		end,
	})
	UI:AddToggle(tpExtra, {
		Name = "Loop Teleport Location",
		Desc = "Seçili noktaya sürekli ışınlanır (döngü)",
		Flag = "LoopTeleportLocation",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("ExtraLocTP", function()
					local label = UI:GetFeatureValue("TeleportLocation") or "Spawn"
					local cf = getWaypointCF(label)
					local hrp = getHRP()
					if cf and hrp then
						hrp.CFrame = cf
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.AssemblyAngularVelocity = Vector3.zero
					end
				end, 0.4)
			else
				stopLoop("ExtraLocTP")
			end
		end,
	})
	UI:AddToggle(tpExtra, {
		Name = "Spectate Target (Hedefi İzle)",
		Desc = "Kamerayı seçili hedef oyuncuya kilitler",
		Flag = "SpectateTarget",
		Default = false,
		Callback = function(v)
			local cam = workspace.CurrentCamera
			if not cam then
				return
			end
			if MiscEx.spectateConn then
				MiscEx.spectateConn:Disconnect()
				MiscEx.spectateConn = nil
			end
			if v then
				MiscEx.spectateConn = RunService.Heartbeat:Connect(function()
					if not UI:GetFeatureValue("SpectateTarget") then
						return
					end
					local target = getSelectedTarget()
					local hum = target and target.Character and getHum(target.Character)
					if hum then
						pcall(function()
							cam.CameraSubject = hum
						end)
					end
				end)
			else
				local hum = getHum()
				if hum then
					pcall(function()
						cam.CameraSubject = hum
					end)
				end
			end
		end,
	})
	UI:AddButton(tpExtra, {
		Name = "Bring Train (Deneysel)",
		Callback = function()
			bringTrain()
		end,
	})
	UI:AddButton(tpExtra, {
		Name = "En Az Oyuncuya Git (Low Player Hop)",
		Accent = true,
		Callback = function()
			task.spawn(function()
				local ok = serverHop(true)
				if not ok then
					UI:Notify("C11K_FTAP", "Uygun sunucu bulunamadı veya teleport başarısız.", 3, Theme.Warning)
				end
			end)
		end,
	})
	UI:AddToggle(tpExtra, {
		Name = "Auto Server Hop",
		Desc = "Belirlenen aralıkla en az oyunculu sunucuya geçmeye çalışır",
		Flag = "AutoServerHop",
		Default = false,
		Callback = function(v)
			if v then
				if MiscEx.autoHopTask then
					MiscEx.autoHopTask.active = false
				end
				local token = { active = true }
				MiscEx.autoHopTask = token
				task.spawn(function()
					while token.active and UI:GetFeatureValue("AutoServerHop") and not State.unloaded do
						local interval = tonumber(UI:GetFeatureValue("AutoServerHopInterval")) or 180
						local waited = 0
						while waited < interval and token.active and UI:GetFeatureValue("AutoServerHop") and not State.unloaded do
							task.wait(1)
							waited += 1
						end
						if token.active and UI:GetFeatureValue("AutoServerHop") and not State.unloaded then
							serverHop(true)
						end
					end
				end)
			elseif MiscEx.autoHopTask then
				MiscEx.autoHopTask.active = false
				MiscEx.autoHopTask = nil
			end
		end,
	})
	UI:AddSlider(tpExtra, {
		Name = "Auto Server Hop Aralığı (sn)",
		Flag = "AutoServerHopInterval",
		Min = 30,
		Max = 1800,
		Default = 180,
	})

	local plotExtra = UI:CreateSection(Tabs.Misc, "Plot ve Gamepass (Ekstra)", "Plot kırma, plot sahiplenme, Faster Escape ve Multi-Color Line")
	UI:AddDropdown(plotExtra, {
		Name = "Plot Break Seçimi",
		Flag = "PlotBreakSelect",
		Options = { "Plot1 (Green)", "Plot2 (Pink)", "Plot3 (Purple)", "Plot4 (Blue)", "Plot5 (Yellow)" },
		Default = "Plot1 (Green)",
	})
	UI:AddButton(plotExtra, {
		Name = "Break Plot [Shuriken]",
		Accent = true,
		Callback = function()
			task.spawn(function()
				attemptPlotBreak()
			end)
		end,
	})
	UI:AddToggle(plotExtra, {
		Name = "Plot Break Loop",
		Desc = "Seçili plot için sürekli shuriken kırma denemesi gönderir",
		Flag = "PlotBreakLoop",
		Default = false,
		Callback = function(v)
			if v then
				startLoop("PlotBreakLoop", function()
					attemptPlotBreak()
				end, 1.5)
			else
				stopLoop("PlotBreakLoop")
			end
		end,
	})
	UI:AddButton(plotExtra, {
		Name = "Claim Plot (Sahipsiz Plotu Al)",
		Callback = function()
			task.spawn(claimPlot)
		end,
	})
	UI:AddToggle(plotExtra, {
		Name = "Faster Escape (Free Gamepass)",
		Desc = "Tutulma süresini kısaltır; süre dolunca Space ile Struggle atar",
		Flag = "FasterEscape",
		Default = false,
		Callback = function(v)
			if MiscEx.escapeTask then
				MiscEx.escapeTask.active = false
				MiscEx.escapeTask = nil
			end
			if v then
				local token = { active = true }
				MiscEx.escapeTask = token
				task.spawn(function()
					local heldStart = nil
					while token.active and UI:GetFeatureValue("FasterEscape") and not State.unloaded do
						local isHeld = LocalPlayer:FindFirstChild("IsHeld")
						local held = isHeld and isHeld:IsA("BoolValue") and isHeld.Value
						if held then
							heldStart = heldStart or os.clock()
							local limit = tonumber(UI:GetFeatureValue("FasterEscapeTime")) or 3
							local remain = limit - (os.clock() - heldStart)
							local pg = LocalPlayer:FindFirstChild("PlayerGui")
							local controls = pg and pg:FindFirstChild("ControlsGui")
							local pcFrame = controls and controls:FindFirstChild("PCFrame")
							local heldTimer = LocalPlayer:FindFirstChild("HeldTimer") or (pcFrame and pcFrame:FindFirstChild("HeldTimer"))
							local escapeBtn = pcFrame and pcFrame:FindFirstChild("Escape")
							if remain <= 0 then
								pcall(function()
									if heldTimer then
										heldTimer.Value = 0
									end
									if escapeBtn then
										escapeBtn.Visible = true
									end
									if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
										fireRemote(Remotes.Struggle, LocalPlayer)
										ContextActionService:UnbindAction("Escape")
										ContextActionService:UnbindAction("JumpRemover")
									end
								end)
							else
								pcall(function()
									if heldTimer then
										heldTimer.Value = math.max(1, math.ceil(remain))
									end
									if escapeBtn then
										escapeBtn.Visible = false
									end
								end)
							end
						else
							heldStart = nil
						end
						task.wait(0.1)
					end
				end)
			end
		end,
	})
	UI:AddSlider(plotExtra, {
		Name = "Faster Escape Süresi (sn)",
		Flag = "FasterEscapeTime",
		Min = 0,
		Max = 12,
		Default = 3,
	})
	UI:AddToggle(plotExtra, {
		Name = "Multi-Color Line (Free Gamepass)",
		Desc = "Grab line renklerini gökkuşağı gradyanıyla günceller",
		Flag = "MultiColorLine",
		Default = false,
		Callback = function(v)
			if MiscEx.lineColorTask then
				MiscEx.lineColorTask.active = false
				MiscEx.lineColorTask = nil
			end
			if v then
				local token = { active = true }
				MiscEx.lineColorTask = token
				task.spawn(function()
					local phase = 0
					while token.active and UI:GetFeatureValue("MultiColorLine") and not State.unloaded do
						phase = (phase + 0.04) % 1
						local ok = pcall(function()
							local colors = {}
							local kps = {}
							for i = 1, 8 do
								local c = Color3.fromHSV((phase + i * 0.08) % 1, 0.8, 1)
								colors[i] = c
								kps[i] = ColorSequenceKeypoint.new((i - 1) / 8, c)
							end
							local dotColor = Color3.fromHSV((phase + 0.75) % 1, 0.85, 1)
							kps[9] = ColorSequenceKeypoint.new(1, dotColor)
							local seq = ColorSequence.new(kps)
							fireRemote(Remotes.UpdateLineColorsEvent, seq, colors[1], colors[2], colors[3], colors[4], colors[5], colors[6], colors[7], colors[8], dotColor)
						end)
						if not ok then
							break
						end
						task.wait(0.5)
					end
				end)
			end
		end,
	})
end
