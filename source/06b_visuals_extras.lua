do
	local VisEx = {
		rainbowConn = nil,
		fpsSaved = {},
		fpsOrigShadows = nil,
		nightCC = nil,
		nightOrigTime = nil,
		nightActive = false,
		weatherPart = nil,
		weatherEmitter = nil,
		weatherConn = nil,
		skyOriginal = nil,
		skyActive = false,
		traceBeam = nil,
		traceAtt0 = nil,
		traceAtt1 = nil,
		traceConn = nil,
		lsdGui = nil,
		lsdCC = nil,
		lsdBlur = nil,
		lsdConn = nil,
		lsdOverlays = {},
		lsdRainbow = nil,
		lsdTime = 0,
		lsdHue = 0,
		shaderCC = nil,
	}

	local espThemes = {
		["Kırmızı"] = { fill = Color3.fromRGB(200, 61, 80), outline = Color3.fromRGB(255, 255, 255) },
		["Mavi"] = { fill = Color3.fromRGB(45, 120, 255), outline = Color3.fromRGB(220, 240, 255) },
		["Yeşil"] = { fill = Color3.fromRGB(40, 200, 110), outline = Color3.fromRGB(235, 255, 240) },
		["Altın"] = { fill = Color3.fromRGB(255, 190, 40), outline = Color3.fromRGB(255, 250, 220) },
		["Mor"] = { fill = Color3.fromRGB(160, 70, 255), outline = Color3.fromRGB(245, 230, 255) },
		["Turkuaz"] = { fill = Color3.fromRGB(0, 210, 210), outline = Color3.fromRGB(235, 255, 255) },
		["Beyaz"] = { fill = Color3.fromRGB(242, 242, 245), outline = Color3.fromRGB(255, 255, 255) },
	}

	local function applyEspTheme(themeName)
		local t = espThemes[themeName] or espThemes["Kırmızı"]
		VisState.espColor = t.fill
		VisState.espOutline = t.outline
		for _, data in pairs(VisState.espObjects) do
			if data.highlight and data.highlight.Parent then
				data.highlight.FillColor = t.fill
				data.highlight.OutlineColor = t.outline
			end
			if data.label and data.label.Parent then
				data.label.TextColor3 = t.outline
			end
		end
		for _, box in pairs(VisState.pcldObjects) do
			if box and box.Parent then
				pcall(function()
					box.Color3 = t.fill
				end)
			end
		end
	end

	local function resetEspColors()
		local fill = VisState.espColor or Theme.Accent
		local outline = VisState.espOutline or Theme.Text
		for _, data in pairs(VisState.espObjects) do
			if data.highlight and data.highlight.Parent then
				data.highlight.FillColor = fill
				data.highlight.OutlineColor = outline
			end
			if data.label and data.label.Parent then
				data.label.TextColor3 = outline
			end
		end
		for _, box in pairs(VisState.pcldObjects) do
			if box and box.Parent then
				pcall(function()
					box.Color3 = fill
				end)
			end
		end
	end

	local visExtra = UI:CreateSection(Tabs.Visuals, "Gelişmiş Görseller", "ESP renkleri, FPS yükseltici, gece modu, hava durumu, skybox, hedef izleme ve LSD")

	UI:AddDropdown(visExtra, {
		Name = "ESP Renk Teması",
		Flag = "EspTheme",
		Options = { "Kırmızı", "Mavi", "Yeşil", "Altın", "Mor", "Turkuaz", "Beyaz" },
		Default = "Kırmızı",
		Callback = function(v)
			applyEspTheme(v)
		end,
	})
	UI:AddToggle(visExtra, {
		Name = "Rainbow ESP / PCLD",
		Desc = "ESP ve PCLD renklerini gökkuşağı döngüsüne sokar",
		Flag = "EspRainbow",
		Default = false,
		Callback = function(v)
			if not v and VisEx.rainbowConn then
				VisEx.rainbowConn:Disconnect()
				VisEx.rainbowConn = nil
				resetEspColors()
				return
			end
			if v then
				if VisEx.rainbowConn then
					VisEx.rainbowConn:Disconnect()
				end
				local hue = 0
				VisEx.rainbowConn = RunService.Heartbeat:Connect(function(dt)
					if not UI:GetFeatureValue("EspRainbow") then
						return
					end
					hue = (hue + dt * 0.25) % 1
					local fill = Color3.fromHSV(hue, 0.75, 1)
					local outline = Color3.fromHSV((hue + 0.15) % 1, 0.55, 1)
					for _, data in pairs(VisState.espObjects) do
						if data.highlight and data.highlight.Parent then
							data.highlight.FillColor = fill
							data.highlight.OutlineColor = outline
						end
						if data.label and data.label.Parent then
							data.label.TextColor3 = outline
						end
					end
					for _, box in pairs(VisState.pcldObjects) do
						if box and box.Parent then
							pcall(function()
								box.Color3 = fill
							end)
						end
					end
				end)
			end
		end,
	})

	local function restoreFpsBooster()
		for _, item in ipairs(VisEx.fpsSaved) do
			local obj = item.obj
			if obj and obj.Parent then
				pcall(function()
					obj.Enabled = item.value
				end)
			end
		end
		VisEx.fpsSaved = {}
		if VisEx.fpsOrigShadows ~= nil then
			pcall(function()
				Lighting.GlobalShadows = VisEx.fpsOrigShadows
			end)
			VisEx.fpsOrigShadows = nil
		end
	end

	local function applyFpsBooster()
		restoreFpsBooster()
		VisEx.fpsOrigShadows = Lighting.GlobalShadows
		pcall(function()
			Lighting.GlobalShadows = false
		end)
		for _, obj in ipairs(workspace:GetDescendants()) do
			local isFx = obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight")
			if isFx and obj.Enabled then
				table.insert(VisEx.fpsSaved, { obj = obj, value = true })
				pcall(function()
					obj.Enabled = false
				end)
			end
		end
	end

	UI:AddToggle(visExtra, {
		Name = "FPS Booster",
		Desc = "Parçacık, iz, ışık ve gölgeleri kapatarak FPS'yi artırır",
		Flag = "FpsBooster",
		Default = false,
		Callback = function(v)
			if v then
				applyFpsBooster()
			else
				restoreFpsBooster()
			end
		end,
	})

	UI:AddToggle(visExtra, {
		Name = "Night Mode (Gece Modu)",
		Desc = "Karanlık renk düzeltmesi ve gece saati uygular",
		Flag = "NightMode",
		Default = false,
		Callback = function(v)
			if v then
				if not VisEx.nightCC then
					VisEx.nightOrigTime = Lighting.ClockTime
					VisEx.nightCC = Instance.new("ColorCorrectionEffect")
					VisEx.nightCC.Name = "C11K_NightCC"
					VisEx.nightCC.Brightness = -0.25
					VisEx.nightCC.Contrast = 0.18
					VisEx.nightCC.Saturation = -0.12
					VisEx.nightCC.TintColor = Color3.fromRGB(150, 170, 255)
					VisEx.nightCC.Parent = Lighting
				end
				pcall(function()
					Lighting.ClockTime = 0
				end)
				VisEx.nightActive = true
			else
				VisEx.nightActive = false
				if VisEx.nightCC then
					VisEx.nightCC:Destroy()
					VisEx.nightCC = nil
				end
				if VisEx.nightOrigTime ~= nil then
					pcall(function()
						Lighting.ClockTime = VisEx.nightOrigTime
					end)
					VisEx.nightOrigTime = nil
				end
			end
		end,
	})

	local function destroyWeather()
		if VisEx.weatherConn then
			VisEx.weatherConn:Disconnect()
			VisEx.weatherConn = nil
		end
		if VisEx.weatherPart then
			VisEx.weatherPart:Destroy()
			VisEx.weatherPart = nil
		end
		if VisEx.weatherEmitter then
			VisEx.weatherEmitter:Destroy()
			VisEx.weatherEmitter = nil
		end
	end

	local function setupWeatherEmitter()
		if not VisEx.weatherPart or not VisEx.weatherPart.Parent then
			return
		end
		if VisEx.weatherEmitter then
			VisEx.weatherEmitter:Destroy()
			VisEx.weatherEmitter = nil
		end
		local kind = UI:GetFeatureValue("WeatherType") or "Kar"
		local intensity = tonumber(UI:GetFeatureValue("WeatherIntensity")) or 60
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "C11K_WeatherEmitter"
		pcall(function()
			emitter.Shape = Enum.ParticleEmitterShape.Box
			emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		end)
		emitter.Rate = intensity
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.LightEmission = 0.1
		emitter.Enabled = true
		if kind == "Yağmur" then
			emitter.Lifetime = NumberRange.new(1.2, 2.2)
			emitter.Speed = NumberRange.new(90, 140)
			emitter.Acceleration = Vector3.new(0, -90, 0)
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.08),
				NumberSequenceKeypoint.new(1, 0.08),
			})
			emitter.Transparency = NumberSequence.new(0.25)
			emitter.Color = ColorSequence.new(Color3.fromRGB(170, 210, 255))
			emitter.RotSpeed = NumberRange.new(0, 0)
			emitter.SpreadAngle = Vector2.new(5, 5)
		elseif kind == "Yapraklar" then
			emitter.Lifetime = NumberRange.new(5, 9)
			emitter.Speed = NumberRange.new(6, 14)
			emitter.Acceleration = Vector3.new(2, -4, 1)
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.45),
				NumberSequenceKeypoint.new(0.5, 0.65),
				NumberSequenceKeypoint.new(1, 0.4),
			})
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 0.6),
			})
			emitter.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 120, 40)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(190, 70, 40)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 180, 50)),
			})
			emitter.RotSpeed = NumberRange.new(-180, 180)
		elseif kind == "Sihirli Toz" then
			emitter.Lifetime = NumberRange.new(4, 7)
			emitter.Speed = NumberRange.new(2, 6)
			emitter.Acceleration = Vector3.new(0, 1, 0)
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.25),
				NumberSequenceKeypoint.new(0.5, 0.45),
				NumberSequenceKeypoint.new(1, 0.1),
			})
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(0.7, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			})
			emitter.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 200)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 120, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 230, 255)),
			})
			emitter.LightEmission = 0.9
			emitter.RotSpeed = NumberRange.new(-60, 60)
		else
			emitter.Lifetime = NumberRange.new(5, 9)
			emitter.Speed = NumberRange.new(8, 18)
			emitter.Acceleration = Vector3.new(0, -4, 0)
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.28),
				NumberSequenceKeypoint.new(0.5, 0.42),
				NumberSequenceKeypoint.new(1, 0.22),
			})
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.05),
				NumberSequenceKeypoint.new(0.8, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			})
			emitter.Color = ColorSequence.new(Color3.fromRGB(245, 248, 255))
			emitter.RotSpeed = NumberRange.new(-45, 45)
		end
		emitter.Parent = VisEx.weatherPart
		VisEx.weatherEmitter = emitter
	end

	UI:AddDropdown(visExtra, {
		Name = "Hava Durumu Türü",
		Flag = "WeatherType",
		Options = { "Kar", "Yağmur", "Yapraklar", "Sihirli Toz" },
		Default = "Kar",
		Callback = function()
			if UI:GetFeatureValue("WeatherEnabled") then
				setupWeatherEmitter()
			end
		end,
	})
	UI:AddSlider(visExtra, {
		Name = "Hava Yoğunluğu",
		Flag = "WeatherIntensity",
		Min = 10,
		Max = 200,
		Default = 60,
		Callback = function(v)
			if VisEx.weatherEmitter and VisEx.weatherEmitter.Parent then
				VisEx.weatherEmitter.Rate = v
			end
		end,
	})
	UI:AddToggle(visExtra, {
		Name = "Hava Durumu Efekti",
		Desc = "Kameranın etrafında kar, yağmur, yaprak veya sihirli toz oluşturur",
		Flag = "WeatherEnabled",
		Default = false,
		Callback = function(v)
			destroyWeather()
			if not v then
				return
			end
			local part = Instance.new("Part")
			part.Name = "C11K_WeatherVolume"
			part.Size = Vector3.new(120, 2, 120)
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Transparency = 1
			part.CFrame = CFrame.new(0, 100, 0)
			part.Parent = workspace
			VisEx.weatherPart = part
			setupWeatherEmitter()
			VisEx.weatherConn = RunService.Heartbeat:Connect(function()
				if not UI:GetFeatureValue("WeatherEnabled") or not VisEx.weatherPart or not VisEx.weatherPart.Parent then
					return
				end
				local cam = workspace.CurrentCamera
				if cam then
					pcall(function()
						VisEx.weatherPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 28, 0))
					end)
				end
			end)
		end,
	})

	local skyboxPresets = {
		HD = {
			Bk = "http://www.roblox.com/asset/?id=16553658937",
			Dn = "http://www.roblox.com/asset/?id=16553660713",
			Ft = "http://www.roblox.com/asset/?id=16553662144",
			Lf = "http://www.roblox.com/asset/?id=16553664042",
			Rt = "http://www.roblox.com/asset/?id=16553665766",
			Up = "http://www.roblox.com/asset/?id=16553667750",
		},
		Snow = {
			Bk = "http://www.roblox.com/asset/?id=155657655",
			Dn = "http://www.roblox.com/asset/?id=155674246",
			Ft = "http://www.roblox.com/asset/?id=155657609",
			Lf = "http://www.roblox.com/asset/?id=155657671",
			Rt = "http://www.roblox.com/asset/?id=155657619",
			Up = "http://www.roblox.com/asset/?id=155674931",
		},
		Realistic = {
			Bk = "rbxassetid://653719502",
			Dn = "rbxassetid://653718790",
			Ft = "rbxassetid://653719067",
			Lf = "rbxassetid://653719190",
			Rt = "rbxassetid://653718931",
			Up = "rbxassetid://653719321",
		},
		Pink = {
			Bk = "rbxassetid://12216109205",
			Dn = "rbxassetid://12216109875",
			Ft = "rbxassetid://12216109489",
			Lf = "rbxassetid://12216110170",
			Rt = "rbxassetid://12216110471",
			Up = "rbxassetid://12216108877",
		},
		Sunset = {
			Bk = "rbxassetid://600830446",
			Dn = "rbxassetid://600831635",
			Ft = "rbxassetid://600832720",
			Lf = "rbxassetid://600886090",
			Rt = "rbxassetid://600833862",
			Up = "rbxassetid://600835177",
		},
		Arctic = {
			Bk = "http://www.roblox.com/asset/?id=225469390",
			Dn = "http://www.roblox.com/asset/?id=225469395",
			Ft = "http://www.roblox.com/asset/?id=225469403",
			Lf = "http://www.roblox.com/asset/?id=225469450",
			Rt = "http://www.roblox.com/asset/?id=225469471",
			Up = "http://www.roblox.com/asset/?id=225469481",
		},
		Space = {
			Bk = "http://www.roblox.com/asset/?id=166509999",
			Dn = "http://www.roblox.com/asset/?id=166510057",
			Ft = "http://www.roblox.com/asset/?id=166510116",
			Lf = "http://www.roblox.com/asset/?id=166510092",
			Rt = "http://www.roblox.com/asset/?id=166510131",
			Up = "http://www.roblox.com/asset/?id=166510114",
		},
		Galaxy = {
			Bk = "rbxassetid://15983968922",
			Dn = "rbxassetid://15983966825",
			Ft = "rbxassetid://15983965025",
			Lf = "rbxassetid://15983967420",
			Rt = "rbxassetid://15983966246",
			Up = "rbxassetid://15983964246",
		},
		Stylized = {
			Bk = "rbxassetid://18351376859",
			Dn = "rbxassetid://18351374919",
			Ft = "rbxassetid://18351376800",
			Lf = "rbxassetid://18351376469",
			Rt = "rbxassetid://18351376457",
			Up = "rbxassetid://18351377189",
		},
		["Red Night"] = {
			Bk = "http://www.roblox.com/asset/?id=401664839",
			Dn = "http://www.roblox.com/asset/?id=401664862",
			Ft = "http://www.roblox.com/asset/?id=401664960",
			Lf = "http://www.roblox.com/asset/?id=401664881",
			Rt = "http://www.roblox.com/asset/?id=401664901",
			Up = "http://www.roblox.com/asset/?id=401664936",
		},
		["Black Storm"] = {
			Bk = "rbxassetid://15502511288",
			Dn = "rbxassetid://15502508460",
			Ft = "rbxassetid://15502510289",
			Lf = "rbxassetid://15502507918",
			Rt = "rbxassetid://15502509398",
			Up = "rbxassetid://15502511911",
		},
		["Roblox Default"] = {
			Bk = "rbxasset://textures/sky/sky512_bk.tex",
			Dn = "rbxasset://textures/sky/sky512_dn.tex",
			Ft = "rbxasset://textures/sky/sky512_ft.tex",
			Lf = "rbxasset://textures/sky/sky512_lf.tex",
			Rt = "rbxasset://textures/sky/sky512_rt.tex",
			Up = "rbxasset://textures/sky/sky512_up.tex",
		},
	}

	local function saveSkyOriginal()
		if VisEx.skyOriginal then
			return
		end
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			VisEx.skyOriginal = {
				sky = sky,
				Bk = sky.SkyboxBk,
				Dn = sky.SkyboxDn,
				Ft = sky.SkyboxFt,
				Lf = sky.SkyboxLf,
				Rt = sky.SkyboxRt,
				Up = sky.SkyboxUp,
			}
		else
			VisEx.skyOriginal = { sky = nil }
		end
	end

	local function restoreSkybox()
		local orig = VisEx.skyOriginal
		if not orig then
			VisEx.skyActive = false
			return
		end
		if orig.sky then
			if orig.sky.Parent then
				pcall(function()
					orig.sky.SkyboxBk = orig.Bk or ""
					orig.sky.SkyboxDn = orig.Dn or ""
					orig.sky.SkyboxFt = orig.Ft or ""
					orig.sky.SkyboxLf = orig.Lf or ""
					orig.sky.SkyboxRt = orig.Rt or ""
					orig.sky.SkyboxUp = orig.Up or ""
				end)
			end
		else
			for _, child in ipairs(Lighting:GetChildren()) do
				if child:IsA("Sky") then
					pcall(function()
						child:Destroy()
					end)
				end
			end
		end
		VisEx.skyOriginal = nil
		VisEx.skyActive = false
	end

	local function applySkybox()
		if not UI:GetFeatureValue("SkyboxEnabled") then
			restoreSkybox()
			return
		end
		saveSkyOriginal()
		local name = UI:GetFeatureValue("SkyboxPreset") or "HD"
		local preset = skyboxPresets[name] or skyboxPresets.HD
		local sky = VisEx.skyOriginal and VisEx.skyOriginal.sky
		if not sky or not sky.Parent then
			sky = Lighting:FindFirstChildOfClass("Sky")
			if not sky then
				sky = Instance.new("Sky")
				sky.Parent = Lighting
			end
		end
		pcall(function()
			sky.SkyboxBk = preset.Bk
			sky.SkyboxDn = preset.Dn
			sky.SkyboxFt = preset.Ft
			sky.SkyboxLf = preset.Lf
			sky.SkyboxRt = preset.Rt
			sky.SkyboxUp = preset.Up
		end)
		VisEx.skyActive = true
	end

	UI:AddDropdown(visExtra, {
		Name = "Skybox Seçimi",
		Flag = "SkyboxPreset",
		Options = { "HD", "Snow", "Realistic", "Pink", "Sunset", "Arctic", "Space", "Galaxy", "Stylized", "Red Night", "Black Storm", "Roblox Default" },
		Default = "HD",
		Callback = function()
			if UI:GetFeatureValue("SkyboxEnabled") then
				applySkybox()
			end
		end,
	})
	UI:AddToggle(visExtra, {
		Name = "Custom Skybox",
		Desc = "Seçili skybox paketini uygular; kapatınca orijinal gökyüzüne döner",
		Flag = "SkyboxEnabled",
		Default = false,
		Callback = function()
			applySkybox()
		end,
	})

	local function destroyTrace()
		if VisEx.traceConn then
			VisEx.traceConn:Disconnect()
			VisEx.traceConn = nil
		end
		if VisEx.traceBeam then
			VisEx.traceBeam:Destroy()
			VisEx.traceBeam = nil
		end
		if VisEx.traceAtt0 then
			VisEx.traceAtt0:Destroy()
			VisEx.traceAtt0 = nil
		end
		if VisEx.traceAtt1 then
			VisEx.traceAtt1:Destroy()
			VisEx.traceAtt1 = nil
		end
	end

	UI:AddToggle(visExtra, {
		Name = "Trace to Target (Hedefe Çizgi)",
		Desc = "Karakterinden seçili hedefe ışık çizgisi çizer",
		Flag = "TraceTarget",
		Default = false,
		Callback = function(v)
			destroyTrace()
			if not v then
				return
			end
			local hrp = getHRP()
			if not hrp then
				return
			end
			local a0 = Instance.new("Attachment")
			a0.Name = "C11K_TraceA0"
			a0.Parent = hrp
			local a1 = Instance.new("Attachment")
			a1.Name = "C11K_TraceA1"
			a1.Parent = hrp
			local beam = Instance.new("Beam")
			beam.Name = "C11K_TraceBeam"
			beam.Attachment0 = a0
			beam.Attachment1 = a1
			beam.FaceCamera = true
			beam.Width0 = 0.16
			beam.Width1 = 0.16
			beam.LightEmission = 1
			beam.Transparency = NumberSequence.new(0.1)
			beam.Color = ColorSequence.new(Theme.Accent, Theme.Text)
			beam.Enabled = false
			beam.Parent = hrp
			VisEx.traceAtt0 = a0
			VisEx.traceAtt1 = a1
			VisEx.traceBeam = beam
			VisEx.traceConn = RunService.Heartbeat:Connect(function()
				if not UI:GetFeatureValue("TraceTarget") then
					return
				end
				local target = getSelectedTarget()
				local th = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
				if th and a1.Parent ~= th then
					a1.Parent = th
				end
				if beam then
					beam.Enabled = th ~= nil
				end
			end)
		end,
	})

	local function stopLsd()
		if VisEx.lsdConn then
			VisEx.lsdConn:Disconnect()
			VisEx.lsdConn = nil
		end
		for _, overlay in ipairs(VisEx.lsdOverlays) do
			if overlay and overlay.Parent then
				overlay:Destroy()
			end
		end
		VisEx.lsdOverlays = {}
		if VisEx.lsdGui then
			VisEx.lsdGui:Destroy()
			VisEx.lsdGui = nil
		end
		if VisEx.lsdCC then
			VisEx.lsdCC:Destroy()
			VisEx.lsdCC = nil
		end
		if VisEx.lsdBlur then
			VisEx.lsdBlur:Destroy()
			VisEx.lsdBlur = nil
		end
		VisEx.lsdRainbow = nil
		VisEx.lsdTime = 0
		VisEx.lsdHue = 0
	end

	local function startLsd()
		stopLsd()
		local gui = Instance.new("ScreenGui")
		gui.Name = "C11K_LSD_Overlay"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 99998
		gui.Parent = getGuiParent()
		VisEx.lsdGui = gui

		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "C11K_LSD_CC"
		cc.Brightness = 0.05
		cc.Contrast = 0.15
		cc.Saturation = 0.4
		cc.Parent = Lighting
		VisEx.lsdCC = cc

		local blur = Instance.new("BlurEffect")
		blur.Name = "C11K_LSD_Blur"
		blur.Size = 0
		blur.Parent = Lighting
		VisEx.lsdBlur = blur

		local rainbow = Instance.new("Frame")
		rainbow.Name = "Rainbow"
		rainbow.Size = UDim2.new(1, 0, 1, 0)
		rainbow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		rainbow.BackgroundTransparency = 0.9
		rainbow.BorderSizePixel = 0
		rainbow.ZIndex = 1
		rainbow.Parent = gui
		local gradient = Instance.new("UIGradient")
		pcall(function()
			gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
				ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 165, 0)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 255, 0)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 0)),
				ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 200, 255)),
				ColorSequenceKeypoint.new(0.83, Color3.fromRGB(80, 0, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 200)),
			})
		end)
		gradient.Parent = rainbow
		VisEx.lsdRainbow = gradient
		table.insert(VisEx.lsdOverlays, rainbow)

		for i = 1, 5 do
			local wave = Instance.new("Frame")
			wave.Name = "Wave" .. i
			wave.Size = UDim2.new(1, 0, 0, 70 + i * 28)
			wave.Position = UDim2.new(0, 0, i * 0.18 - 0.25, 0)
			wave.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			wave.BackgroundTransparency = 0.93
			wave.BorderSizePixel = 0
			wave.ZIndex = 2
			wave.Parent = gui
			local wg = Instance.new("UIGradient")
			wg.Rotation = 90
			pcall(function()
				wg.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 200)),
					ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 200, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 255, 100)),
				})
			end)
			wg.Parent = wave
			table.insert(VisEx.lsdOverlays, wave)
		end

		VisEx.lsdConn = RunService.RenderStepped:Connect(function(dt)
			if not UI:GetFeatureValue("LSD") then
				return
			end
			VisEx.lsdTime += dt
			VisEx.lsdHue = (VisEx.lsdHue + dt * 0.15) % 1
			if VisEx.lsdCC then
				pcall(function()
					VisEx.lsdCC.TintColor = Color3.fromHSV(VisEx.lsdHue, 0.55, 1)
				end)
			end
			if VisEx.lsdRainbow then
				pcall(function()
					VisEx.lsdRainbow.Rotation = (VisEx.lsdRainbow.Rotation + dt * 40) % 360
				end)
			end
			for i, overlay in ipairs(VisEx.lsdOverlays) do
				if overlay.Name:sub(1, 4) == "Wave" then
					local y = ((VisEx.lsdTime * 0.35 + i * 0.17) % 1) * 1.5 - 0.25
					overlay.Position = UDim2.new(0, 0, y, 0)
				end
			end
		end)
	end

	UI:AddToggle(visExtra, {
		Name = "LSD (Ekran Efekti)",
		Desc = "Renkli dalga katmanları, gökkuşağı gradyanı ve renk düzeltmesi uygular",
		Flag = "LSD",
		Default = false,
		Callback = function(v)
			if v then
				startLsd()
			else
				stopLsd()
			end
		end,
	})

	local shaderPresets = {
		["Sıcak"] = { Brightness = 0.03, Contrast = 0.08, Saturation = 0.14, Tint = Color3.fromRGB(255, 225, 190) },
		["Soğuk"] = { Brightness = 0.02, Contrast = 0.08, Saturation = 0.05, Tint = Color3.fromRGB(190, 220, 255) },
		["Sinematik"] = { Brightness = -0.05, Contrast = 0.22, Saturation = -0.15, Tint = Color3.fromRGB(240, 240, 245) },
		["Anime"] = { Brightness = 0.06, Contrast = 0.16, Saturation = 0.28, Tint = Color3.fromRGB(255, 235, 245) },
		["Karanlık"] = { Brightness = -0.15, Contrast = 0.2, Saturation = -0.25, Tint = Color3.fromRGB(170, 180, 210) },
		["Berrak"] = { Brightness = 0.05, Contrast = 0.1, Saturation = 0.1, Tint = Color3.fromRGB(245, 250, 255) },
	}

	local function refreshShader()
		if not UI:GetFeatureValue("ShaderEnabled") then
			if VisEx.shaderCC then
				VisEx.shaderCC:Destroy()
				VisEx.shaderCC = nil
			end
			return
		end
		if not VisEx.shaderCC then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "C11K_ShaderCC"
			cc.Parent = Lighting
			VisEx.shaderCC = cc
		end
		local preset = shaderPresets[UI:GetFeatureValue("ShaderPreset") or "Sıcak"] or shaderPresets["Sıcak"]
		if preset then
			pcall(function()
				VisEx.shaderCC.Brightness = preset.Brightness
				VisEx.shaderCC.Contrast = preset.Contrast
				VisEx.shaderCC.Saturation = preset.Saturation
				VisEx.shaderCC.TintColor = preset.Tint
			end)
		end
	end

	UI:AddDropdown(visExtra, {
		Name = "Shader (Renk Filtresi)",
		Flag = "ShaderPreset",
		Options = { "Sıcak", "Soğuk", "Sinematik", "Anime", "Karanlık", "Berrak" },
		Default = "Sıcak",
		Callback = function()
			if UI:GetFeatureValue("ShaderEnabled") then
				refreshShader()
			end
		end,
	})
	UI:AddToggle(visExtra, {
		Name = "Shader Efekti",
		Desc = "Seçili renk filtresini ColorCorrectionEffect ile uygular",
		Flag = "ShaderEnabled",
		Default = false,
		Callback = function()
			refreshShader()
		end,
	})

	applyEspTheme(UI:GetFeatureValue("EspTheme") or "Kırmızı")
end
