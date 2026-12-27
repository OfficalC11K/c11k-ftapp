local AimState = {
	aimbotConn = nil,
	triggerConn = nil,
	silentOrig = nil,
	silentActive = false,
	fovGui = nil,
	lastShot = 0,
}

local function getAimPartOf(char, partName)
	if not char then
		return nil
	end
	return char:FindFirstChild(partName)
		or char:FindFirstChild("Head")
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("Torso")
end

local function getBestTarget(maxFov, maxDist)
	local cam = workspace.CurrentCamera
	local myHRP = getHRP()
	if not cam or not myHRP then
		return nil, nil
	end
	local vp = cam.ViewportSize
	local center = Vector2.new(vp.X / 2, vp.Y / 2)
	local partName = UI:GetFeatureValue("AimPart") or "Head"
	local best, bestPart, bestScore = nil, nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local hum = getHum(plr.Character)
			local part = getAimPartOf(plr.Character, partName)
			if hum and hum.Health > 0 and part then
				local dist = (part.Position - myHRP.Position).Magnitude
				if dist <= maxDist then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen then
						local sd = (Vector2.new(sp.X, sp.Y) - center).Magnitude
						if sd <= maxFov and sd < bestScore then
							best = plr
							bestPart = part
							bestScore = sd
						end
					end
				end
			end
		end
	end
	return best, bestPart
end

local function doClick()
	if type(mouse1click) == "function" then
		pcall(mouse1click)
		return
	end
	local vu = game:GetService("VirtualUser")
	local ok = pcall(function()
		vu:CaptureController()
		vu:Button1Down(Vector2.new(0, 0))
		vu:Button1Up(Vector2.new(0, 0))
	end)
	if not ok then
		pcall(function()
			local vu2 = game:GetService("VirtualInputManager")
			vu2:SendMouseButtonEvent(0, 0, 0, true, game, 0)
			vu2:SendMouseButtonEvent(0, 0, 0, false, game, 0)
		end)
	end
end

local function updateFovCircle()
	local enabled = UI:GetFeatureValue("FovCircle")
	local fov = tonumber(UI:GetFeatureValue("AimFOV")) or 150
	if not enabled then
		if AimState.fovGui and AimState.fovGui.Parent then
			AimState.fovGui:Destroy()
		end
		AimState.fovGui = nil
		return
	end
	if not AimState.fovGui or not AimState.fovGui.Parent then
		local gui = Instance.new("ScreenGui")
		gui.Name = "C11K_AimFOV"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 99997
		gui.Parent = getGuiParent()
		local circle = Instance.new("Frame")
		circle.Name = "Circle"
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.new(0.5, 0, 0.5, 0)
		circle.BackgroundTransparency = 1
		circle.Size = UDim2.fromOffset(fov * 2, fov * 2)
		circle.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = circle
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.Accent
		stroke.Thickness = 1.5
		stroke.Transparency = 0.15
		stroke.Parent = circle
		AimState.fovGui = gui
		AimState.fovCircle = circle
	else
		AimState.fovCircle.Size = UDim2.fromOffset(fov * 2, fov * 2)
	end
end

local aimSec = UI:CreateSection(Tabs.Target, "Aim Yardımcıları", "Aimbot, Triggerbot, Silent Aim ve FOV çemberi")
UI:AddDropdown(aimSec, {
	Name = "Aim Bölgesi",
	Flag = "AimPart",
	Options = { "Head", "HumanoidRootPart", "Torso" },
	Default = "Head",
})
UI:AddToggle(aimSec, {
	Name = "Aimbot",
	Desc = "Nişangaha en yakın oyuncuya kamerayı yumuşakça yönlendirir",
	Flag = "Aimbot",
	Default = false,
	Callback = function(v)
		if not v and AimState.aimbotConn then
			AimState.aimbotConn:Disconnect()
			AimState.aimbotConn = nil
			return
		end
		if v then
			if AimState.aimbotConn then
				AimState.aimbotConn:Disconnect()
			end
			AimState.aimbotConn = RunService.RenderStepped:Connect(function()
				if not UI:GetFeatureValue("Aimbot") then
					return
				end
				local cam = workspace.CurrentCamera
				local _, target = getBestTarget(tonumber(UI:GetFeatureValue("AimFOV")) or 150, 1000)
				if cam and target then
					local want = CFrame.lookAt(cam.CFrame.Position, target.Position)
					local smooth = tonumber(UI:GetFeatureValue("AimSmoothness")) or 0.35
					cam.CFrame = cam.CFrame:Lerp(want, smooth)
				end
			end)
		end
	end,
})
UI:AddSlider(aimSec, {
	Name = "Aim FOV (piksel)",
	Flag = "AimFOV",
	Min = 30,
	Max = 600,
	Default = 150,
	Callback = function()
		updateFovCircle()
	end,
})
UI:AddSlider(aimSec, {
	Name = "Aim Smoothness",
	Flag = "AimSmoothness",
	Min = 0.05,
	Max = 1,
	Default = 0.35,
	Step = 0.05,
})
UI:AddToggle(aimSec, {
	Name = "FOV Çemberi Göster",
	Flag = "FovCircle",
	Default = false,
	Callback = function()
		updateFovCircle()
	end,
})
UI:AddToggle(aimSec, {
	Name = "Triggerbot",
	Desc = "Nişangâh bir oyuncunun üzerindeyken otomatik tıklar",
	Flag = "Triggerbot",
	Default = false,
	Callback = function(v)
		if not v and AimState.triggerConn then
			AimState.triggerConn:Disconnect()
			AimState.triggerConn = nil
			return
		end
		if v then
			if AimState.triggerConn then
				AimState.triggerConn:Disconnect()
			end
			AimState.triggerConn = RunService.Heartbeat:Connect(function()
				if not UI:GetFeatureValue("Triggerbot") then
					return
				end
				local delay = tonumber(UI:GetFeatureValue("TriggerDelay")) or 0.05
				if os.clock() - AimState.lastShot < delay then
					return
				end
				local cam = workspace.CurrentCamera
				local myHRP = getHRP()
				if not cam or not myHRP then
					return
				end
				local vp = cam.ViewportSize
				local unitRay = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { LocalPlayer.Character }
				local result = workspace:Raycast(unitRay.Origin, unitRay.Direction * 1000, params)
				if result and result.Instance then
					local model = result.Instance:FindFirstAncestorOfClass("Model")
					local plr = model and Players:GetPlayerFromCharacter(model)
					if plr and plr ~= LocalPlayer then
						local hum = getHum(plr.Character)
						local maxDist = tonumber(UI:GetFeatureValue("TriggerDistance")) or 25
						if hum and hum.Health > 0 and (result.Position - myHRP.Position).Magnitude <= maxDist then
							AimState.lastShot = os.clock()
							doClick()
						end
					end
				end
			end)
		end
	end,
})
UI:AddSlider(aimSec, {
	Name = "Trigger Mesafesi",
	Flag = "TriggerDistance",
	Min = 1,
	Max = 100,
	Default = 25,
})
UI:AddSlider(aimSec, {
	Name = "Trigger Gecikmesi",
	Flag = "TriggerDelay",
	Min = 0.01,
	Max = 0.5,
	Default = 0.05,
	Step = 0.01,
})
UI:AddToggle(aimSec, {
	Name = "Silent Aim",
	Desc = "workspace.Raycast çağrılarını nişangaha en yakın oyuncuya yönlendirir (hookmetamethod)",
	Flag = "SilentAim",
	Default = false,
	Callback = function(v)
		if v then
			if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
				UI:Notify("C11K_FTAP", "Executor hookmetamethod desteklemiyor.", 4, Theme.Warning)
				UI:SetFeature("SilentAim", false, true)
				return
			end
			if AimState.silentOrig then
				AimState.silentActive = true
				return
			end
			AimState.silentActive = true
			local wrap = newcclosure or function(f) return f end
			local hookFn = wrap(function(self, ...)
				if not AimState.silentActive or self ~= workspace then
					return AimState.silentOrig(self, ...)
				end
				local method = getnamecallmethod()
				if method == "Raycast" then
					local _, target = getBestTarget(tonumber(UI:GetFeatureValue("SilentAimFOV")) or 150, 1000)
					if target then
						local args = table.pack(...)
						if typeof(args[1]) == "Vector3" then
							local dir = (target.Position - args[1])
							if dir.Magnitude > 0.01 then
								args[2] = dir.Unit * math.max((typeof(args[2]) == "Vector3" and args[2].Magnitude) or 1000, 100)
								return AimState.silentOrig(self, table.unpack(args, 1, args.n))
							end
						end
					end
				elseif method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRay" then
					local _, target = getBestTarget(tonumber(UI:GetFeatureValue("SilentAimFOV")) or 150, 1000)
					if target then
						local origin = workspace.CurrentCamera.CFrame.Position
						local dir = (target.Position - origin)
						if dir.Magnitude > 0.01 then
							return AimState.silentOrig(self, Ray.new(origin, dir.Unit * 1000), ...)
						end
					end
				end
				return AimState.silentOrig(self, ...)
			end)
			AimState.silentOrig = hookmetamethod(game, "__namecall", hookFn)
		else
			AimState.silentActive = false
			if AimState.silentOrig then
				pcall(hookmetamethod, game, "__namecall", AimState.silentOrig)
				AimState.silentOrig = nil
			end
		end
	end,
})
UI:AddSlider(aimSec, {
	Name = "Silent Aim FOV",
	Flag = "SilentAimFOV",
	Min = 10,
	Max = 400,
	Default = 150,
})

UI:AddToggle(aimSec, {
	Name = "Super Strength (Grab)",
	Desc = "Grab sırasında sağ tık basılıyken tutulan parçaya yön/speed uygular",
	Flag = "SuperStrength",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("SuperStrength", function()
				local grabParts = workspace:FindFirstChild("GrabParts")
				local grabPart = grabParts and grabParts:FindFirstChild("GrabPart")
				local weld = grabPart and (grabPart:FindFirstChildOfClass("WeldConstraint") or grabPart:FindFirstChildOfClass("Weld"))
				local part = weld and weld.Part1
				local cam = workspace.CurrentCamera
				local mouseDown = false
				pcall(function()
					mouseDown = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
				end)
				if part and part:IsA("BasePart") and cam and mouseDown then
					fireRemote(Remotes.SetNetworkOwner, part, part.CFrame)
					part.AssemblyLinearVelocity = cam.CFrame.LookVector * (tonumber(UI:GetFeatureValue("SuperStrengthPower")) or 750)
					part.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
				end
			end, 0.02)
		else
			stopLoop("SuperStrength")
		end
	end,
})
UI:AddSlider(aimSec, {
	Name = "Super Strength Gücü",
	Flag = "SuperStrengthPower",
	Min = 300,
	Max = 4000,
	Default = 750,
})

local GrabModeState = { running = false }
local GrabModeFlags = { "VoidGrab", "SkyGrab", "RagdollGrab", "NoclipGrab", "MasslessGrab", "FlingGrab" }
local function anyGrabMode()
	for _, flag in ipairs(GrabModeFlags) do
		if UI:GetFeatureValue(flag) then
			return true
		end
	end
	return false
end
local function getGrabbedPart()
	local grabParts = workspace:FindFirstChild("GrabParts")
	local gp = grabParts and grabParts:FindFirstChild("GrabPart")
	local weld = gp and (gp:FindFirstChildOfClass("WeldConstraint") or gp:FindFirstChildOfClass("Weld"))
	return weld and weld.Part1
end
local function ensureGrabModeLoop()
	if GrabModeState.running then
		return
	end
	GrabModeState.running = true
	task.spawn(function()
		while anyGrabMode() and not State.unloaded do
			local part = getGrabbedPart()
			local cam = workspace.CurrentCamera
			if part and part:IsA("BasePart") and cam then
				fireRemote(Remotes.SetNetworkOwner, part, part.CFrame)
				local model = part:FindFirstAncestorOfClass("Model")
				if UI:GetFeatureValue("VoidGrab") then
					part.AssemblyLinearVelocity = Vector3.new(0, -250, 0)
				end
				if UI:GetFeatureValue("SkyGrab") then
					part.AssemblyLinearVelocity = Vector3.new(0, 800, 0)
				end
				if UI:GetFeatureValue("FlingGrab") then
					part.AssemblyLinearVelocity = cam.CFrame.LookVector * 600
				end
				if UI:GetFeatureValue("RagdollGrab") then
					fireRemote(Remotes.RagdollRemote, part, 0.5)
					if model then
						local hum = getHum(model)
						if hum and hum.Parent then
							fireRemote(Remotes.RagdollRemote, hum.Parent:FindFirstChild("HumanoidRootPart") or part, 0.5)
						end
					end
				end
				if model then
					for _, d in ipairs(model:GetDescendants()) do
						if d:IsA("BasePart") then
							if UI:GetFeatureValue("NoclipGrab") then
								d.CanCollide = false
							end
							if UI:GetFeatureValue("MasslessGrab") then
								d.Massless = true
							end
						end
					end
				end
			end
			task.wait(0.02)
		end
		GrabModeState.running = false
	end)
end
local grabModeSec = UI:CreateSection(Tabs.Target, "Grab Modları", "Tutulan nesneye uygulanan ek fizik modları")
UI:AddToggle(grabModeSec, {
	Name = "Void Grab",
	Desc = "Tutulan nesneye aşağı yönlü hız uygular",
	Flag = "VoidGrab",
	Default = false,
	Callback = function(v)
		if v then ensureGrabModeLoop() end
	end,
})
UI:AddToggle(grabModeSec, {
	Name = "Sky Grab",
	Desc = "Tutulan nesneye yukarı yönlü hız uygular",
	Flag = "SkyGrab",
	Default = false,
	Callback = function(v)
		if v then ensureGrabModeLoop() end
	end,
})
UI:AddToggle(grabModeSec, {
	Name = "Fling Grab",
	Desc = "Tutulan nesneyi kameranın baktığı yöne fırlatır",
	Flag = "FlingGrab",
	Default = false,
	Callback = function(v)
		if v then ensureGrabModeLoop() end
	end,
})
UI:AddToggle(grabModeSec, {
	Name = "Ragdoll Grab",
	Desc = "Tutulan parçaya RagdollRemote uygular",
	Flag = "RagdollGrab",
	Default = false,
	Callback = function(v)
		if v then ensureGrabModeLoop() end
	end,
})
UI:AddToggle(grabModeSec, {
	Name = "Noclip Grab",
	Desc = "Tutulan modelin tüm parçalarında CanCollide=false yapar",
	Flag = "NoclipGrab",
	Default = false,
	Callback = function(v)
		if v then ensureGrabModeLoop() end
	end,
})
UI:AddToggle(grabModeSec, {
	Name = "Massless Grab",
	Desc = "Tutulan modelin tüm parçalarını Massless yapar",
	Flag = "MasslessGrab",
	Default = false,
	Callback = function(v)
		if v then ensureGrabModeLoop() end
	end,
})

local function forEachNearbyPlayer(radius, callback)
	local myHRP = getHRP()
	if not myHRP then
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local hrp = getHRP(plr.Character)
			if hrp and (hrp.Position - myHRP.Position).Magnitude <= radius then
				local ok, err = pcall(callback, plr, hrp, plr.Character)
				if not ok then
					warn("[C11K_FTAP] Aura hatası:", err)
				end
			end
		end
	end
end

local auraSec = UI:CreateSection(Tabs.Target, "Auralar", "Belirtilen yarıçaptaki oyunculara sürekli etki uygular")
UI:AddSlider(auraSec, {
	Name = "Aura Yarıçapı",
	Flag = "AuraRadius",
	Min = 5,
	Max = 80,
	Default = 25,
})
UI:AddToggle(auraSec, {
	Name = "Ragdoll Aura",
	Flag = "AuraRagdoll",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Aura_Ragdoll", function()
				local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
				forEachNearbyPlayer(radius, function(plr, hrp)
					fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
					fireRemote(Remotes.RagdollRemote, hrp, 0.5)
				end)
			end, 0.35)
		else
			stopLoop("Aura_Ragdoll")
		end
	end,
})
UI:AddToggle(auraSec, {
	Name = "Fling Aura",
	Flag = "AuraFling",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Aura_Fling", function()
				local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
				local myHRP = getHRP()
				forEachNearbyPlayer(radius, function(plr, hrp)
					if myHRP then
						fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
						local dir = hrp.Position - myHRP.Position
						dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)
						local bv = hrp:FindFirstChild("C11K_AuraFling")
						if not bv then
							bv = Instance.new("BodyVelocity")
							bv.Name = "C11K_AuraFling"
							bv.Parent = hrp
						end
						bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
						bv.P = 10000
						bv.Velocity = dir * 500 + Vector3.new(0, 200, 0)
						game:GetService("Debris"):AddItem(bv, 0.15)
					end
				end)
			end, 0.12)
		else
			stopLoop("Aura_Fling")
		end
	end,
})
UI:AddToggle(auraSec, {
	Name = "Bring Aura",
	Flag = "AuraBring",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Aura_Bring", function()
				local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
				local myHRP = getHRP()
				if myHRP then
					forEachNearbyPlayer(radius, function(plr, hrp)
						fireRemote(Remotes.SetNetworkOwner, hrp, myHRP.CFrame * CFrame.new(0, 0, -3))
					end)
				end
			end, 0.12)
		else
			stopLoop("Aura_Bring")
		end
	end,
})
UI:AddToggle(auraSec, {
	Name = "Spin Aura",
	Flag = "AuraSpin",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Aura_Spin", function()
				local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
				forEachNearbyPlayer(radius, function(plr, hrp)
					fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
					local bav = hrp:FindFirstChild("C11K_AuraSpin")
					if not bav then
						bav = Instance.new("BodyAngularVelocity")
						bav.Name = "C11K_AuraSpin"
						bav.Parent = hrp
					end
					bav.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
					bav.P = 10000
					bav.AngularVelocity = Vector3.new(0, 400, 0)
					game:GetService("Debris"):AddItem(bav, 0.2)
				end)
			end, 0.1)
		else
			stopLoop("Aura_Spin")
		end
	end,
})
UI:AddToggle(auraSec, {
	Name = "Void Aura",
	Flag = "AuraVoid",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Aura_Void", function()
				local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
				forEachNearbyPlayer(radius, function(plr, hrp)
					fireRemote(Remotes.SetNetworkOwner, hrp, CFrame.new(0, -5000, 0))
				end)
			end, 0.2)
		else
			stopLoop("Aura_Void")
		end
	end,
})
UI:AddToggle(auraSec, {
	Name = "Kick Aura",
	Desc = "Yarıçaptaki en yakın oyuncuya kick döngüsü uygular (riskli)",
	Flag = "AuraKick",
	Default = false,
	Callback = function(v)
		if v then
			startLoop("Aura_Kick", function()
				local radius = tonumber(UI:GetFeatureValue("AuraRadius")) or 25
				local myHRP = getHRP()
				if not myHRP then
					return
				end
				local best, bestDist = nil, radius
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= LocalPlayer and plr.Character then
						local hrp = getHRP(plr.Character)
						if hrp then
							local d = (hrp.Position - myHRP.Position).Magnitude
							if d <= bestDist then
								best, bestDist = plr, d
							end
						end
					end
				end
				if best then
					local old = TargetState.player
					TargetState.player = best
					pcall(Target.kickOnce, 0.35)
					TargetState.player = old
				end
			end, 0.25)
		else
			stopLoop("Aura_Kick")
		end
	end,
})
