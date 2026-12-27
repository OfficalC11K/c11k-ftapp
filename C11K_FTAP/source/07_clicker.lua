local Clicker = {
	conn = nil,
	targetChar = nil,
	frozen = false,
	frozenCFrames = {},
	smoothed = {},
	lastOwner = 0,
}

local CLICKER_LIMBS = { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local ClickerPoses = {
	["Default"] = {
		Torso = CFrame.new(0, 0, 0),
		Head = CFrame.new(0, 1.5, 0),
		["Left Arm"] = CFrame.new(-1.5, 0, 0),
		["Right Arm"] = CFrame.new(1.5, 0, 0),
		["Left Leg"] = CFrame.new(-0.5, -2, 0),
		["Right Leg"] = CFrame.new(0.5, -2, 0),
	},
	["T-Pose"] = {
		Torso = CFrame.new(0, 0, 0),
		Head = CFrame.new(0, 1.5, 0),
		["Left Arm"] = CFrame.new(-2.2, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-90)),
		["Right Arm"] = CFrame.new(2.2, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		["Left Leg"] = CFrame.new(-0.5, -2, 0),
		["Right Leg"] = CFrame.new(0.5, -2, 0),
	},
	["Wave"] = {
		Torso = CFrame.new(0, 0, 0),
		Head = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(-10)),
		["Left Arm"] = CFrame.new(-1.5, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-135)),
		["Right Arm"] = CFrame.new(1.5, 0.5, 0) * CFrame.Angles(0, 0, math.rad(135)),
		["Left Leg"] = CFrame.new(-0.5, -2, 0),
		["Right Leg"] = CFrame.new(0.5, -2, 0),
	},
	["JoJo Stand"] = {
		Torso = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(20), 0),
		Head = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, math.rad(-20), math.rad(15)),
		["Left Arm"] = CFrame.new(-1.5, 0.2, -0.5) * CFrame.Angles(math.rad(-60), 0, math.rad(-40)),
		["Right Arm"] = CFrame.new(1.5, 0.4, -0.3) * CFrame.Angles(math.rad(-90), 0, math.rad(30)),
		["Left Leg"] = CFrame.new(-0.7, -2, 0) * CFrame.Angles(math.rad(20), 0, 0),
		["Right Leg"] = CFrame.new(0.7, -2, 0) * CFrame.Angles(math.rad(-20), 0, 0),
	},
	["Dog"] = {
		Torso = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-90), 0, 0),
		Head = CFrame.new(0, 1.3, -0.2) * CFrame.Angles(math.rad(45), 0, 0),
		["Left Arm"] = CFrame.new(-0.8, 0.5, 0.5) * CFrame.Angles(math.rad(90), 0, math.rad(20)),
		["Right Arm"] = CFrame.new(0.8, 0.5, 0.5) * CFrame.Angles(math.rad(90), 0, math.rad(-20)),
		["Left Leg"] = CFrame.new(-0.6, -1.2, 0.5) * CFrame.Angles(math.rad(90), 0, math.rad(10)),
		["Right Leg"] = CFrame.new(0.6, -1.2, 0.5) * CFrame.Angles(math.rad(90), 0, math.rad(-10)),
	},
	["Star"] = {
		Torso = CFrame.new(0, 0, 0),
		Head = CFrame.new(0, 1.5, 0),
		["Left Arm"] = CFrame.new(-2.2, 1.0, 0) * CFrame.Angles(0, 0, math.rad(-55)),
		["Right Arm"] = CFrame.new(2.2, 1.0, 0) * CFrame.Angles(0, 0, math.rad(55)),
		["Left Leg"] = CFrame.new(-1.5, -2.2, 0) * CFrame.Angles(0, 0, math.rad(35)),
		["Right Leg"] = CFrame.new(1.5, -2.2, 0) * CFrame.Angles(0, 0, math.rad(-35)),
	},
	["Sit"] = {
		Torso = CFrame.new(0, -0.5, 0),
		Head = CFrame.new(0, 1.0, 0),
		["Left Arm"] = CFrame.new(-1.5, 0, 0),
		["Right Arm"] = CFrame.new(1.5, 0, 0),
		["Left Leg"] = CFrame.new(-0.5, -2.0, -1.2) * CFrame.Angles(math.rad(-90), 0, 0),
		["Right Leg"] = CFrame.new(0.5, -2.0, -1.2) * CFrame.Angles(math.rad(-90), 0, 0),
	},
	["Bow"] = {
		Torso = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-45), 0, 0),
		Head = CFrame.new(0, 1.2, -0.8) * CFrame.Angles(math.rad(20), 0, 0),
		["Left Arm"] = CFrame.new(-1.5, -0.5, -0.6) * CFrame.Angles(math.rad(-35), 0, 0),
		["Right Arm"] = CFrame.new(1.5, -0.5, -0.6) * CFrame.Angles(math.rad(-35), 0, 0),
		["Left Leg"] = CFrame.new(-0.5, -2.2, 0),
		["Right Leg"] = CFrame.new(0.5, -2.2, 0),
	},
}

local function getClickerTarget()
	local label = UI:GetFeatureValue("ClickerTarget")
	return findPlayerByLabel(label)
end

local function lerpCFrame(a, b, alpha)
	return a:Lerp(b, alpha)
end

local function stopClicker()
	if Clicker.conn then
		Clicker.conn:Disconnect()
		Clicker.conn = nil
	end
	local char = Clicker.targetChar
	if char and char.Parent and UI:GetFeatureValue("ClickerFlingOnRelease") then
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local myHRP = getHRP()
		if hrp and myHRP then
			pcall(function()
				fireRemote(Remotes.SetNetworkOwner, hrp, hrp.CFrame)
				local dir = hrp.Position - myHRP.Position
				dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 1, 0)
				hrp.AssemblyLinearVelocity = Vector3.new(dir.X * 450, 550, dir.Z * 450)
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
	end
	Clicker.targetChar = nil
	Clicker.frozen = false
	Clicker.frozenCFrames = {}
	Clicker.smoothed = {}
	Clicker.spinAngle = 0
	Clicker.floatTime = 0
end

local function runClicker()
	local plr = getClickerTarget()
	local char = plr and plr.Character
	local myHRP = getHRP()
	if not char or not myHRP then
		return
	end
	if Clicker.targetChar ~= char then
		Clicker.targetChar = char
		Clicker.smoothed = {}
		Clicker.frozenCFrames = {}
		Clicker.frozen = false
	end
	local targetHRP = char:FindFirstChild("HumanoidRootPart")
	if not targetHRP then
		return
	end
	local now = os.clock()
	if now - Clicker.lastOwner > 0.25 then
		Clicker.lastOwner = now
		fireRemote(Remotes.SetNetworkOwner, targetHRP, targetHRP.CFrame)
	end

	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if not torso then
		return
	end

	local basePos = myHRP.Position + myHRP.CFrame.LookVector * 3.5 + Vector3.new(0, 1, 0)
	local baseCF
	if UI:GetFeatureValue("ClickerAnchorCamera") then
		baseCF = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -4)
	elseif UI:GetFeatureValue("ClickerFaceMe") then
		baseCF = CFrame.lookAt(basePos, Vector3.new(myHRP.Position.X, basePos.Y, myHRP.Position.Z))
	else
		baseCF = CFrame.new(basePos)
	end
	if UI:GetFeatureValue("ClickerUpright") then
		local yaw = select(2, baseCF:ToEulerAnglesYXZ())
		baseCF = CFrame.new(baseCF.Position) * CFrame.Angles(0, yaw, 0)
	end
	if UI:GetFeatureValue("ClickerSpin") then
		local spinSpeed = tonumber(UI:GetFeatureValue("ClickerSpinSpeed")) or 180
		Clicker.spinAngle = ((Clicker.spinAngle or 0) + math.rad(spinSpeed) * 0.016) % (math.pi * 2)
		baseCF = baseCF * CFrame.Angles(0, Clicker.spinAngle, 0)
	end
	if UI:GetFeatureValue("ClickerFloat") then
		local floatSpeed = tonumber(UI:GetFeatureValue("ClickerFloatSpeed")) or 2
		local floatDistance = tonumber(UI:GetFeatureValue("ClickerFloatDistance")) or 1.5
		Clicker.floatTime = (Clicker.floatTime or 0) + 0.016
		local offset = math.sin(Clicker.floatTime * floatSpeed) * floatDistance
		baseCF = baseCF + Vector3.new(0, offset, 0)
	end

	local poseName = UI:GetFeatureValue("ClickerPose") or "Default"
	local pose = ClickerPoses[poseName] or ClickerPoses["Default"]
	local selLimb = UI:GetFeatureValue("ClickerLimb") or "Torso"
	local offX = tonumber(UI:GetFeatureValue("ClickerOffsetX")) or 0
	local offY = tonumber(UI:GetFeatureValue("ClickerOffsetY")) or 0
	local offZ = tonumber(UI:GetFeatureValue("ClickerOffsetZ")) or 0
	local rotX = tonumber(UI:GetFeatureValue("ClickerPitch")) or 0
	local rotY = tonumber(UI:GetFeatureValue("ClickerYaw")) or 0
	local rotZ = tonumber(UI:GetFeatureValue("ClickerRoll")) or 0
	local customCF = CFrame.new(offX, offY, offZ) * CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))

	local damping = tonumber(UI:GetFeatureValue("ClickerSmoothness")) or 12
	local dt = 1 / 60
	local alpha = math.clamp(damping * dt, 0.1, 1)

	for _, limbName in ipairs(CLICKER_LIMBS) do
		local part = char:FindFirstChild(limbName)
		if part and part:IsA("BasePart") then
			if Clicker.frozen and Clicker.frozenCFrames[limbName] then
				part.CFrame = Clicker.frozenCFrames[limbName]
			else
				local rel = pose[limbName] or ClickerPoses["Default"][limbName]
				if limbName == selLimb then
					rel = rel * customCF
				end
				local targetCF = baseCF * rel
				if limbName == "Torso" and UI:GetFeatureValue("ClickerLockTorsoRotation") then
					local yaw = select(2, baseCF:ToEulerAnglesYXZ())
					targetCF = CFrame.new(targetCF.Position) * CFrame.Angles(0, yaw, 0)
				end
				local prev = Clicker.smoothed[limbName] or part.CFrame
				local newCF = lerpCFrame(prev, targetCF, alpha)
				Clicker.smoothed[limbName] = newCF
				part.CFrame = newCF
				if UI:GetFeatureValue("ClickerNoVelocity") ~= false then
					part.AssemblyLinearVelocity = Vector3.zero
					part.AssemblyAngularVelocity = Vector3.zero
				end
			end
		end
	end
end

local clickerSec = UI:CreateSection(Tabs.Clicker, "Figure Grab / Clicker", "Hedef oyuncuyu kendi tarafında tutma ve uzuv pozlama")
UI:AddDropdown(clickerSec, {
	Name = "Clicker Hedefi",
	Flag = "ClickerTarget",
	Options = getPlayerLabels(),
	Callback = function()
		Clicker.smoothed = {}
	end,
})
UI:AddToggle(clickerSec, {
	Name = "Figure Grab (Clicker)",
	Desc = "Seçili hedefi önünde tutar ve seçilen pozu uygular",
	Flag = "FigureGrab",
	Default = false,
	Callback = function(v)
		if v then
			stopClicker()
			Clicker.conn = RunService.Heartbeat:Connect(function()
				local ok, err = pcall(runClicker)
				if not ok then
					warn("[C11K_FTAP] FigureGrab hatası:", err)
				end
			end)
		else
			stopClicker()
		end
	end,
})
UI:AddDropdown(clickerSec, {
	Name = "Uzuv",
	Flag = "ClickerLimb",
	Options = CLICKER_LIMBS,
	Default = "Torso",
})
UI:AddSlider(clickerSec, {
	Name = "X (Sol / Sağ)",
	Flag = "ClickerOffsetX",
	Min = -10, Max = 10, Default = 0, Step = 0.5,
})
UI:AddSlider(clickerSec, {
	Name = "Y (Yukarı / Aşağı)",
	Flag = "ClickerOffsetY",
	Min = -10, Max = 10, Default = 0, Step = 0.5,
})
UI:AddSlider(clickerSec, {
	Name = "Z (Ön / Arka)",
	Flag = "ClickerOffsetZ",
	Min = -10, Max = 10, Default = 0, Step = 0.5,
})
UI:AddSlider(clickerSec, {
	Name = "Pitch",
	Flag = "ClickerPitch",
	Min = 0, Max = 360, Default = 0,
})
UI:AddSlider(clickerSec, {
	Name = "Yaw",
	Flag = "ClickerYaw",
	Min = 0, Max = 360, Default = 0,
})
UI:AddSlider(clickerSec, {
	Name = "Roll",
	Flag = "ClickerRoll",
	Min = 0, Max = 360, Default = 0,
})
UI:AddSlider(clickerSec, {
	Name = "Yumuşatma (Damping)",
	Flag = "ClickerSmoothness",
	Min = 1, Max = 60, Default = 12,
})
UI:AddToggle(clickerSec, {
	Name = "Kameraya Sabitle (Anchor to Camera)",
	Desc = "Hedefi kameranın 4 stud önünde tutar",
	Flag = "ClickerAnchorCamera",
	Default = false,
})
UI:AddToggle(clickerSec, {
	Name = "Hedefe Dön (Face Toward Me)",
	Desc = "Hedefin gövdesini sana doğru döndürür",
	Flag = "ClickerFaceMe",
	Default = true,
})
UI:AddToggle(clickerSec, {
	Name = "Dik Tut (Keep Upright)",
	Desc = "Hedefin eğilmesini engeller",
	Flag = "ClickerUpright",
	Default = false,
})
UI:AddToggle(clickerSec, {
	Name = "Hedefi Döndür (Spin Target)",
	Flag = "ClickerSpin",
	Default = false,
})
UI:AddSlider(clickerSec, {
	Name = "Dönüş Hızı",
	Flag = "ClickerSpinSpeed",
	Min = 10, Max = 720, Default = 180,
})
UI:AddDropdown(clickerSec, {
	Name = "Poz",
	Flag = "ClickerPose",
	Options = { "Default", "T-Pose", "Wave", "JoJo Stand", "Dog", "Star", "Sit", "Bow" },
	Default = "Default",
})
UI:AddToggle(clickerSec, {
	Name = "Zero All Velocities",
	Desc = "Hedefin tüm uzuv hızlarını sıfırlar",
	Flag = "ClickerNoVelocity",
	Default = true,
})
UI:AddToggle(clickerSec, {
	Name = "Lock Torso Rotation",
	Desc = "Hedefin gövde dönüşünü yalnızca yatay eksende tutar",
	Flag = "ClickerLockTorsoRotation",
	Default = false,
})
UI:AddToggle(clickerSec, {
	Name = "Float Oscillate (Süzülme)",
	Desc = "Hedefi yukarı-aşağı yumuşakça süzdürür",
	Flag = "ClickerFloat",
	Default = false,
})
UI:AddSlider(clickerSec, {
	Name = "Float Hızı",
	Flag = "ClickerFloatSpeed",
	Min = 0.5,
	Max = 8,
	Default = 2,
	Step = 0.1,
})
UI:AddSlider(clickerSec, {
	Name = "Float Mesafesi",
	Flag = "ClickerFloatDistance",
	Min = 0.25,
	Max = 8,
	Default = 1.5,
	Step = 0.25,
})
UI:AddToggle(clickerSec, {
	Name = "Fling On Release (Bırakınca Fırlat)",
	Desc = "Figure Grab kapatılırken hedefi fırlatır",
	Flag = "ClickerFlingOnRelease",
	Default = false,
})
UI:AddButton(clickerSec, {
	Name = "Pozu Uygula",
	Accent = true,
	Callback = function()
		Clicker.smoothed = {}
		UI:Notify("C11K_FTAP", "Poz uygulanıyor.", 1.5)
	end,
})
UI:AddButton(clickerSec, {
	Name = "Pozu Sıfırla",
	Callback = function()
		local f = UI:GetFeature("ClickerOffsetX")
		for _, flag in ipairs({ "ClickerOffsetX", "ClickerOffsetY", "ClickerOffsetZ", "ClickerPitch", "ClickerYaw", "ClickerRoll" }) do
			UI:SetFeature(flag, 0, true)
		end
		UI:SetFeature("ClickerPose", "Default", false)
		Clicker.smoothed = {}
	end,
})
UI:AddButton(clickerSec, {
	Name = "Uzuvları Dondur",
	Callback = function()
		local plr = getClickerTarget()
		local char = plr and plr.Character
		if not char then
			return
		end
		Clicker.frozenCFrames = {}
		for _, limbName in ipairs(CLICKER_LIMBS) do
			local part = char:FindFirstChild(limbName)
			if part and part:IsA("BasePart") then
				Clicker.frozenCFrames[limbName] = part.CFrame
			end
		end
		Clicker.frozen = true
		UI:Notify("C11K_FTAP", "Uzuvlar donduruldu.", 1.5)
	end,
})
UI:AddButton(clickerSec, {
	Name = "Dondurmayı Kaldır",
	Callback = function()
		Clicker.frozen = false
		Clicker.frozenCFrames = {}
		UI:Notify("C11K_FTAP", "Uzuv dondurma kaldırıldı.", 1.5)
	end,
})
UI:AddButton(clickerSec, {
	Name = "Hedefi Serbest Bırak",
	Callback = function()
		UI:SetFeature("FigureGrab", false, false)
		stopClicker()
	end,
})
