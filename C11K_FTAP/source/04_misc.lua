local Misc = {
	walkConn = nil,
	jumpConn = nil,
	infJumpConn = nil,
	noclipConn = nil,
	flyConn = nil,
	flyBV = nil,
	flyBG = nil,
	clickTPConn = nil,
	gravityOriginal = workspace.Gravity,
	packetLoopToken = nil,
	lineLagToken = nil,
	spinConn = nil,
	pushConn = nil,
	spamDanceConn = nil,
	spamPewConn = nil,
	autoSlotConn = nil,
}

local function sendChatCommand(cmd)
	local ok = pcall(function()
		local tcs = game:GetService("TextChatService")
		if tcs and tcs.ChatVersion == Enum.ChatVersion.TextChatService then
			local channels = tcs:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general then
				general:SendAsync(cmd)
				return
			end
		end
		if Remotes.SayMessageRequest then
			fireRemote(Remotes.SayMessageRequest, cmd, "All")
			return
		end
		game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", { Text = cmd })
	end)
	return ok
end

local function applyWalkSpeed()
	local hum = getHum()
	if hum then
		hum.WalkSpeed = tonumber(UI:GetFeatureValue("WalkSpeedValue")) or 16
	end
end

local function applyJumpPower()
	local hum = getHum()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = tonumber(UI:GetFeatureValue("JumpPowerValue")) or 50
	end
end

local function stopFly()
	if Misc.flyConn then
		Misc.flyConn:Disconnect()
		Misc.flyConn = nil
	end
	if Misc.flyBV then
		Misc.flyBV:Destroy()
		Misc.flyBV = nil
	end
	if Misc.flyBG then
		Misc.flyBG:Destroy()
		Misc.flyBG = nil
	end
	local hum = getHum()
	if hum then
		hum.PlatformStand = false
	end
end

local function startFly()
	stopFly()
	local hrp = getHRP()
	local hum = getHum()
	if not hrp or not hum then
		return
	end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "C11K_FlyVelocity"
	bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bv.Velocity = Vector3.zero
	bv.P = 10000
	bv.Parent = hrp
	local bg = Instance.new("BodyGyro")
	bg.Name = "C11K_FlyGyro"
	bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
	bg.P = 10000
	bg.CFrame = hrp.CFrame
	bg.Parent = hrp
	hum.PlatformStand = true
	Misc.flyBV = bv
	Misc.flyBG = bg
	Misc.flyConn = RunService.Heartbeat:Connect(function()
		if not UI:GetFeatureValue("Fly") then
			stopFly()
			return
		end
		local curHRP = getHRP()
		local curHum = getHum()
		if not curHRP or not curHum then
			return
		end
		if bv.Parent ~= curHRP then
			stopFly()
			startFly()
			return
		end
		local cam = workspace.CurrentCamera
		local dir = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end
		local speed = tonumber(UI:GetFeatureValue("FlySpeed")) or 80
		bv.Velocity = dir.Magnitude > 0 and dir.Unit * speed or Vector3.zero
		bg.CFrame = cam.CFrame
	end)
end

local function setAllPlotBarriers(canCollide)
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, plot in ipairs(plots:GetChildren()) do
		local barrier = plot:FindFirstChild("Barrier")
		if barrier then
			for _, part in ipairs(barrier:GetChildren()) do
				if part:IsA("BasePart") then
					part.CanCollide = canCollide
				end
			end
		end
	end
end

local moveSec = UI:CreateSection(Tabs.Misc, "Hareket", "WalkSpeed, JumpPower, Infinite Jump, Noclip, Fly, Gravity, Click TP")
UI:AddToggle(moveSec, {
	Name = "Walk Speed",
	Flag = "WalkSpeed",
	Default = false,
	Callback = function(v)
		if v then
			applyWalkSpeed()
			if Misc.walkConn then
				Misc.walkConn:Disconnect()
			end
			local t = 0
			Misc.walkConn = RunService.Heartbeat:Connect(function()
				t += 1
				if t % 10 == 0 and UI:GetFeatureValue("WalkSpeed") then
					applyWalkSpeed()
				end
			end)
		elseif Misc.walkConn then
			Misc.walkConn:Disconnect()
			Misc.walkConn = nil
			local hum = getHum()
			if hum then
				hum.WalkSpeed = 16
			end
		end
	end,
})
UI:AddSlider(moveSec, {
	Name = "Walk Speed Değeri",
	Flag = "WalkSpeedValue",
	Min = 16,
	Max = 500,
	Default = 80,
	Callback = function(v)
		if UI:GetFeatureValue("WalkSpeed") then
			applyWalkSpeed()
		end
	end,
})
UI:AddToggle(moveSec, {
	Name = "Jump Power",
	Flag = "JumpPower",
	Default = false,
	Callback = function(v)
		if v then
			applyJumpPower()
			if Misc.jumpConn then
				Misc.jumpConn:Disconnect()
			end
			local t = 0
			Misc.jumpConn = RunService.Heartbeat:Connect(function()
				t += 1
				if t % 10 == 0 and UI:GetFeatureValue("JumpPower") then
					applyJumpPower()
				end
			end)
		elseif Misc.jumpConn then
			Misc.jumpConn:Disconnect()
			Misc.jumpConn = nil
			local hum = getHum()
			if hum then
				hum.JumpPower = 50
			end
		end
	end,
})
UI:AddSlider(moveSec, {
	Name = "Jump Power Değeri",
	Flag = "JumpPowerValue",
	Min = 50,
	Max = 500,
	Default = 120,
	Callback = function(v)
		if UI:GetFeatureValue("JumpPower") then
			applyJumpPower()
		end
	end,
})
UI:AddToggle(moveSec, {
	Name = "Infinite Jump",
	Flag = "InfiniteJump",
	Default = false,
	Callback = function(v)
		if not v and Misc.infJumpConn then
			Misc.infJumpConn:Disconnect()
			Misc.infJumpConn = nil
			return
		end
		if v then
			if Misc.infJumpConn then
				Misc.infJumpConn:Disconnect()
			end
			Misc.infJumpConn = UserInputService.JumpRequest:Connect(function()
				if not UI:GetFeatureValue("InfiniteJump") then
					return
				end
				local hum = getHum()
				if hum then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end)
		end
	end,
})
UI:AddToggle(moveSec, {
	Name = "Noclip",
	Flag = "Noclip",
	Default = false,
	Callback = function(v)
		if not v and Misc.noclipConn then
			Misc.noclipConn:Disconnect()
			Misc.noclipConn = nil
			return
		end
		if v then
			if Misc.noclipConn then
				Misc.noclipConn:Disconnect()
			end
			Misc.noclipConn = RunService.Stepped:Connect(function()
				if not UI:GetFeatureValue("Noclip") then
					return
				end
				local char = getChar()
				if char then
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") then
							part.CanCollide = false
						end
					end
				end
			end)
		end
	end,
})
UI:AddToggle(moveSec, {
	Name = "Fly",
	Desc = "WASD hareket, Space yukarı, LeftShift aşağı",
	Flag = "Fly",
	Default = false,
	Callback = function(v)
		if v then
			startFly()
		else
			stopFly()
		end
	end,
})
UI:AddSlider(moveSec, {
	Name = "Fly Hızı",
	Flag = "FlySpeed",
	Min = 20,
	Max = 400,
	Default = 80,
})
UI:AddToggle(moveSec, {
	Name = "Gravity",
	Flag = "Gravity",
	Default = false,
	Callback = function(v)
		if v then
			Misc.gravityOriginal = workspace.Gravity
			workspace.Gravity = tonumber(UI:GetFeatureValue("GravityValue")) or 196.2
		else
			workspace.Gravity = Misc.gravityOriginal
		end
	end,
})
UI:AddSlider(moveSec, {
	Name = "Gravity Değeri",
	Flag = "GravityValue",
	Min = 0,
	Max = 500,
	Default = 196,
	Callback = function(v)
		if UI:GetFeatureValue("Gravity") then
			workspace.Gravity = v
		end
	end,
})
UI:AddToggle(moveSec, {
	Name = "Click TP (Z)",
	Desc = "Z tuşuna basınca fareyle bakılan noktaya ışınlanır",
	Flag = "ClickTP",
	Default = false,
	Callback = function(v)
		if not v and Misc.clickTPConn then
			Misc.clickTPConn:Disconnect()
			Misc.clickTPConn = nil
			return
		end
		if v then
			if Misc.clickTPConn then
				Misc.clickTPConn:Disconnect()
			end
			Misc.clickTPConn = UserInputService.InputBegan:Connect(function(input, processed)
				if processed or not UI:GetFeatureValue("ClickTP") then
					return
				end
				if input.KeyCode == Enum.KeyCode.Z then
					local mouse = LocalPlayer:GetMouse()
					local target = mouse and mouse.Hit
					local hrp = getHRP()
					if target and hrp then
						hrp.CFrame = CFrame.new(target.Position + Vector3.new(0, 3, 0))
					end
				end
			end)
		end
	end,
})
UI:AddButton(moveSec, {
	Name = "Spawn'a Işınlan",
	Callback = function()
		local hrp = getHRP()
		local spawn = workspace:FindFirstChild("SpawnLocation") or workspace:FindFirstChild("Spawn")
		if hrp and spawn then
			hrp.CFrame = spawn.CFrame + Vector3.new(0, 4, 0)
		end
	end,
})
UI:AddToggle(moveSec, {
	Name = "Spinbot",
	Desc = "Karakteri sürekli döndürür",
	Flag = "Spinbot",
	Default = false,
	Callback = function(v)
		if not v and Misc.spinConn then
			Misc.spinConn:Disconnect()
			Misc.spinConn = nil
			return
		end
		if v then
			if Misc.spinConn then
				Misc.spinConn:Disconnect()
			end
			Misc.spinConn = RunService.Heartbeat:Connect(function()
				if not UI:GetFeatureValue("Spinbot") then
					return
				end
				local hrp = getHRP()
				if hrp then
					local speed = tonumber(UI:GetFeatureValue("SpinbotSpeed")) or 500
					hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(speed), 0)
				end
			end)
		end
	end,
})
UI:AddSlider(moveSec, {
	Name = "Spinbot Hızı",
	Flag = "SpinbotSpeed",
	Min = 1,
	Max = 1000,
	Default = 500,
})

local serverSec = UI:CreateSection(Tabs.Misc, "Sunucu", "Rejoin, Server Hop, Packet Lag, Line Lag")
UI:AddButton(serverSec, {
	Name = "Rejoin (Aynı Sunucu)",
	Callback = function()
		pcall(function()
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		end)
	end,
})
UI:AddButton(serverSec, {
	Name = "Server Hop",
	Accent = true,
	Callback = function()
		task.spawn(function()
			local ok, data = pcall(function()
				return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"))
			end)
			if ok and data and data.data then
				for _, srv in ipairs(data.data) do
					if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
						pcall(function()
							TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
						end)
						return
					end
				end
			end
			pcall(function()
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			end)
		end)
	end,
})
UI:AddSlider(serverSec, {
	Name = "Packet Boyutu (MB)",
	Desc = "ExtendGrabLine ile gönderilecek string boyutu",
	Flag = "PacketSizeMB",
	Min = 0.25,
	Max = 5,
	Default = 0.75,
	Step = 0.05,
})
UI:AddButton(serverSec, {
	Name = "Packet Lag (Tek)",
	Callback = function()
		local mb = tonumber(UI:GetFeatureValue("PacketSizeMB")) or 0.75
		local bytes = math.floor(math.clamp(mb, 0.25, 5) * 1024 * 1024)
		fireRemote(Remotes.ExtendGrabLine, string.rep("A", bytes))
		UI:Notify("C11K_FTAP", string.format("Paket gönderildi: %.2f MB", mb), 2)
	end,
})
UI:AddToggle(serverSec, {
	Name = "Packet Lag (Loop)",
	Desc = "Her 0.5 sn'de bir büyük paket gönderir (riskli)",
	Flag = "PacketLagLoop",
	Default = false,
	Callback = function(v)
		if v then
			if Misc.packetLoopToken then
				Misc.packetLoopToken = nil
			end
			local token = { active = true }
			Misc.packetLoopToken = token
			task.spawn(function()
				while token.active and not State.unloaded do
					local mb = tonumber(UI:GetFeatureValue("PacketSizeMB")) or 0.75
					local bytes = math.floor(math.clamp(mb, 0.25, 5) * 1024 * 1024)
					fireRemote(Remotes.ExtendGrabLine, string.rep("A", bytes))
					task.wait(0.5)
				end
			end)
		elseif Misc.packetLoopToken then
			Misc.packetLoopToken.active = false
			Misc.packetLoopToken = nil
		end
	end,
})
UI:AddToggle(serverSec, {
	Name = "Line Lag (Deneysel)",
	Desc = "SpawnLocation'dan CreateGrabLine ile sürekli çizgi oluşturur (riskli)",
	Flag = "LineLagLoop",
	Default = false,
	Callback = function(v)
		if v then
			if Misc.lineLagToken then
				Misc.lineLagToken = nil
			end
			local token = { active = true }
			Misc.lineLagToken = token
			task.spawn(function()
				while token.active and not State.unloaded do
					local spawn = workspace:FindFirstChild("SpawnLocation") or workspace:FindFirstChild("Spawn") or getHRP()
					if spawn then
						local x = math.random(-1000, 1000)
						local z = math.random(-1000, 1000)
						fireRemote(Remotes.CreateGrabLine, spawn, CFrame.new(x, 0, z))
						fireRemote(Remotes.CreateGrabLine, spawn, CFrame.new(-x, 0, -z))
					end
					task.wait(0.05)
				end
			end)
		elseif Misc.lineLagToken then
			Misc.lineLagToken.active = false
			Misc.lineLagToken = nil
		end
	end,
})

local plotSec = UI:CreateSection(Tabs.Misc, "Plot / Gamepass", "Ücretsiz Farther Reach, bariyer noclip ve bariyer kırma")
UI:AddToggle(plotSec, {
	Name = "Free Gamepass (Farther Reach)",
	Desc = "FartherReach BoolValue oluşturur ve FurtherReachBoughtNotifier OnClientEvent bağlantılarını çağırır",
	Flag = "FreeFartherReach",
	Default = false,
	Callback = function(v)
		local bv = LocalPlayer:FindFirstChild("FartherReach")
		if v then
			if not bv then
				bv = Instance.new("BoolValue")
				bv.Name = "FartherReach"
				bv.Parent = LocalPlayer
				Misc.createdFartherReach = true
			end
			bv.Value = true
			if getconnections and Remotes.FurtherReachBoughtNotifier then
				pcall(function()
					for _, conn in ipairs(getconnections(Remotes.FurtherReachBoughtNotifier.OnClientEvent)) do
						if conn.Function then
							pcall(conn.Function)
						end
					end
				end)
			end
			local char = getChar()
			local grabbing = char and char:FindFirstChild("GrabbingScript")
			if grabbing then
				pcall(function()
					grabbing.Enabled = false
					grabbing.Enabled = true
				end)
			end
		else
			if bv and Misc.createdFartherReach then
				bv:Destroy()
			end
			Misc.createdFartherReach = false
		end
	end,
})
UI:AddToggle(plotSec, {
	Name = "Barrier Noclip",
	Desc = "Tüm plot bariyerlerinin CanCollide değerini kapatır",
	Flag = "BarrierNoclip",
	Default = false,
	Callback = function(v)
		setAllPlotBarriers(not v)
	end,
})
UI:AddButton(plotSec, {
	Name = "Bariyerleri Kaldır (Yerel)",
	Callback = function()
		setAllPlotBarriers(false)

		local plots = workspace:FindFirstChild("Plots")
		if plots then
			for _, plot in ipairs(plots:GetChildren()) do
				local barrier = plot:FindFirstChild("Barrier")
				if barrier then
					for _, part in ipairs(barrier:GetChildren()) do
						if part:IsA("BasePart") then
							part.Transparency = 1
							part.CanCollide = false
						end
					end
				end
			end
		end
		UI:Notify("C11K_FTAP", "Plot bariyerleri yerel olarak kaldırıldı.", 2)
	end,
})

local allSec = UI:CreateSection(Tabs.Misc, "Toplu İşlemler (Riskli)", "Tüm oyunculara aynı anda işlem uygular")
UI:AddDropdown(allSec, {
	Name = "Destroy Height",
	Flag = "DestroyHeight",
	Options = { "Spawn", "Heaven" },
	Default = "Spawn",
})
UI:AddButton(allSec, {
	Name = "Bring All",
	Accent = true,
	Callback = function()
		task.spawn(function()
			local old = TargetState.player
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					TargetState.player = plr
					pcall(Target.bringOnce)
					task.wait(0.05)
				end
			end
			TargetState.player = old
		end)
	end,
})
UI:AddToggle(allSec, {
	Name = "Kick All (Loop)",
	Desc = "Tüm diğer oyunculara sırayla kick döngüsü uygular (riskli)",
	Flag = "LoopKickAll",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("KickAll", function()
				local old = TargetState.player
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= LocalPlayer and plr.Character then
						TargetState.player = plr
						pcall(Target.kickOnce, 0.15)
					end
				end
				TargetState.player = old
			end, 0.4)
		else
			stopLoop("KickAll")
		end
	end,
})
UI:AddButton(allSec, {
	Name = "Destroy Server (Riskli)",
	Callback = function()
		task.spawn(function()
			local height = UI:GetFeatureValue("DestroyHeight") == "Heaven" and 1e9 or 35
			local list = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
					if hrp then
						table.insert(list, { player = plr, hrp = hrp })
					end
				end
			end
			if #list == 0 then
				return
			end
			for _, data in ipairs(list) do
				if data.hrp and data.hrp.Parent then
					for _ = 1, 8 do
						fireRemote(Remotes.SetNetworkOwner, data.hrp, data.hrp.CFrame)
						task.wait(0.01)
					end
				end
			end
			local radius = 40
			local angleStep = (math.pi * 2) / #list
			for idx, data in ipairs(list) do
				if data.hrp and data.hrp.Parent then
					local angle = (idx - 1) * angleStep
					local x = math.cos(angle) * radius
					local z = math.sin(angle) * radius
					pcall(function()
						data.hrp.CFrame = CFrame.new(x, height, z)
						data.hrp.AssemblyLinearVelocity = Vector3.zero
					end)
					local bp = Instance.new("BodyPosition")
					bp.MaxForce = Vector3.new(1e9, 1e9, 1e9)
					bp.P = 40000000
					bp.Position = Vector3.new(x, height, z)
					bp.Parent = data.hrp
					game:GetService("Debris"):AddItem(bp, 2)
					task.wait()
				end
			end
			for _ = 1, 8 do
				for _, data in ipairs(list) do
					if data.hrp and data.hrp.Parent then
						fireRemote(Remotes.CreateGrabLine, data.hrp, CFrame.new(0, 1e9, 0))
						fireRemote(Remotes.DestroyGrabLine, data.hrp)
					end
				end
				task.wait(0.3)
			end
		end)
	end,
})
UI:AddButton(allSec, {
	Name = "Stop Lag / Döngüleri Durdur",
	Callback = function()
		UI:SetFeature("PacketLagLoop", false, false)
		UI:SetFeature("LineLagLoop", false, false)
		UI:SetFeature("LoopKickAll", false, false)
		UI:SetFeature("LoopBlobKick", false, false)
		UI:SetFeature("LoopBring", false, false)
		UI:SetFeature("LoopKick", false, false)
		UI:SetFeature("LoopRagdollTarget", false, false)
		UI:SetFeature("LoopExplodeTarget", false, false)
		UI:Notify("C11K_FTAP", "Lag ve döngü özellikleri kapatıldı.", 2, Theme.Success)
	end,
})

local farmSec = UI:CreateSection(Tabs.Misc, "Coin Farm", "Slot makinesi otomasyonu")
UI:AddToggle(farmSec, {
	Name = "Auto Spin Slots",
	Desc = "Slot süresi 0:00 olduğunda makine başına ışınlanıp SetNetworkOwner dener",
	Flag = "AutoSpinSlots",
	Default = false,
	Callback = function(v)
		if not v and Misc.autoSlotConn then
			Misc.autoSlotConn = nil
			return
		end
		if v then
			if Misc.autoSlotConn then
				Misc.autoSlotConn = nil
			end
			Misc.autoSlotConn = task.spawn(function()
				local slotPos = Vector3.new(-224.941177, 91.364975, 425.75116)
				while UI:GetFeatureValue("AutoSpinSlots") and not State.unloaded do
					local hrp = getHRP()
					local slots = workspace:FindFirstChild("Slots")
					local slotsFolder = slots and slots:FindFirstChild("Slots")
					local screen = slotsFolder and slotsFolder:FindFirstChild("Screen")
					local slotGui = screen and screen:FindFirstChild("SlotGui")
					local timeFrame = slotGui and slotGui:FindFirstChild("TimeLeftFrame")
					local timeText = timeFrame and timeFrame:FindFirstChild("TimeText")
					local handle = slotsFolder and slotsFolder:FindFirstChild("SlotHandle")
					local handlePart = handle and handle:FindFirstChild("Handle")
					if hrp and timeText and timeText.Text == "0:00" then
						local saved = hrp.CFrame
						hrp.CFrame = CFrame.new(slotPos)
						task.wait(0.25)
						if handlePart then
							fireRemote(Remotes.SetNetworkOwner, handlePart, CFrame.new(slotPos))
						end
						task.wait(0.5)
						if hrp and hrp.Parent then
							hrp.CFrame = saved
						end
					end
					task.wait(1)
				end
			end)
		end
	end,
})

local funSec = UI:CreateSection(Tabs.Misc, "Eğlence / Troll", "Push, spam emote ve küçük eğlenceler")
UI:AddToggle(funSec, {
	Name = "Push Local Player",
	Desc = "Kameranın baktığı yönün tersine sürekli hız uygular",
	Flag = "PushLocal",
	Default = false,
	Callback = function(v)
		if not v and Misc.pushConn then
			Misc.pushConn:Disconnect()
			Misc.pushConn = nil
			return
		end
		if v then
			if Misc.pushConn then
				Misc.pushConn:Disconnect()
			end
			Misc.pushConn = RunService.Heartbeat:Connect(function()
				if not UI:GetFeatureValue("PushLocal") then
					return
				end
				local char = getChar()
				local hrp = getHRP(char)
				local cam = workspace.CurrentCamera
				if char and hrp and cam then
					local force = tonumber(UI:GetFeatureValue("PushForce")) or 100
					local dir = cam.CFrame.LookVector
					hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + dir * force * 0.1
				end
			end)
		end
	end,
})
UI:AddSlider(funSec, {
	Name = "Push Force",
	Flag = "PushForce",
	Min = 20,
	Max = 500,
	Default = 100,
})
UI:AddToggle(funSec, {
	Name = "Spam Dance",
	Desc = "/e dance komutunu sürekli gönderir",
	Flag = "SpamDance",
	Default = false,
	Callback = function(v)
		if not v and Misc.spamDanceConn then
			Misc.spamDanceConn = nil
			return
		end
		if v then
			if Misc.spamDanceConn then
				Misc.spamDanceConn = nil
			end
			Misc.spamDanceConn = task.spawn(function()
				while UI:GetFeatureValue("SpamDance") and not State.unloaded do
					sendChatCommand("/e dance")
					task.wait(0.6)
				end
			end)
		end
	end,
})
UI:AddToggle(funSec, {
	Name = "Spam Pew",
	Desc = "/e pew komutunu sürekli gönderir",
	Flag = "SpamPew",
	Default = false,
	Callback = function(v)
		if not v and Misc.spamPewConn then
			Misc.spamPewConn = nil
			return
		end
		if v then
			if Misc.spamPewConn then
				Misc.spamPewConn = nil
			end
			Misc.spamPewConn = task.spawn(function()
				while UI:GetFeatureValue("SpamPew") and not State.unloaded do
					sendChatCommand("/e pew")
					task.wait(0.6)
				end
			end)
		end
	end,
})
