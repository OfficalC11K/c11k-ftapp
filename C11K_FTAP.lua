local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ContextActionService = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer

local getgenvFn = (type(getgenv) == "function" and getgenv) or function()
	return _G
end
local executorEnv = getgenvFn()

local SCRIPT_NAME = "C11K_FTAP"
local SCRIPT_VERSION = "2.0.2"
local FTAP_PLACE_ID = 6961824067
local CONFIG_FOLDER = "C11K_FTAP/configs"

local function getGuiParent()
	local lp = Players.LocalPlayer
	if lp then
		local pg = lp:FindFirstChild("PlayerGui")
		if pg then
			return pg
		end
		local ok, res = pcall(function()
			return lp:WaitForChild("PlayerGui", 10)
		end)
		if ok and res then
			return res
		end
	end
	if gethui then
		local ok, res = pcall(gethui)
		if ok and res then
			return res
		end
	end
	local ok, res = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and res then
		return res
	end
	return lp and lp:FindFirstChild("PlayerGui")
end

local function waitChild(parent, name, timeout)
	if not parent then
		return nil
	end
	local found = parent:FindFirstChild(name)
	if found then
		return found
	end
	local ok, res = pcall(function()
		return parent:WaitForChild(name, timeout or 5)
	end)
	if ok then
		return res
	end
	return nil
end

local function getChar()
	return LocalPlayer and LocalPlayer.Character
end

local function getHum(char)
	char = char or getChar()
	return char and (char:FindFirstChildOfClass("Humanoid") or char:FindFirstChild("Humanoid"))
end

local function getHRP(char)
	char = char or getChar()
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

local function isAlive(char)
	char = char or getChar()
	if not char or not char.Parent then
		return false
	end
	local hum = getHum(char)
	return hum ~= nil and hum.Health > 0
end

local function findPCLD(hrp)
	if not hrp then
		return nil
	end
	for _, v in ipairs(workspace:GetChildren()) do
		if v:IsA("BasePart") and (v.Name == "PlayerCharacterLocationDetector" or v.Name == "partesp") then
			if (v.Position - hrp.Position).Magnitude <= 3 then
				return v
			end
		end
	end
	return nil
end

local function fmtPlayer(plr)
	if not plr then
		return "Hedef yok"
	end
	return tostring(plr.DisplayName) .. " (@" .. tostring(plr.Name) .. ")"
end

local Remotes = {}

local function initRemotes()
	local rs = ReplicatedStorage
	local grabEvents = waitChild(rs, "GrabEvents", 10)
	local menuToys = waitChild(rs, "MenuToys", 10)
	local charEvents = waitChild(rs, "CharacterEvents", 10)
	local playerEvents = rs:FindFirstChild("PlayerEvents")
	local gameCorrection = rs:FindFirstChild("GameCorrectionEvents")
	local holdEvents = rs:FindFirstChild("HoldEvents")
	local bombEvents = rs:FindFirstChild("BombEvents")
	local dataEvents = rs:FindFirstChild("DataEvents")
	local gamepassEvents = rs:FindFirstChild("GamepassEvents")
	local chatEvents = rs:FindFirstChild("DefaultChatSystemChatEvents")

	Remotes.GrabEvents = grabEvents
	Remotes.MenuToys = menuToys
	Remotes.CharacterEvents = charEvents
	Remotes.PlayerEvents = playerEvents
	Remotes.GameCorrectionEvents = gameCorrection
	Remotes.HoldEvents = holdEvents
	Remotes.BombEvents = bombEvents
	Remotes.DataEvents = dataEvents
	Remotes.GamepassEvents = gamepassEvents

	Remotes.SetNetworkOwner = waitChild(grabEvents, "SetNetworkOwner", 6)
	Remotes.CreateGrabLine = waitChild(grabEvents, "CreateGrabLine", 6)
	Remotes.DestroyGrabLine = waitChild(grabEvents, "DestroyGrabLine", 6)
	Remotes.ExtendGrabLine = waitChild(grabEvents, "ExtendGrabLine", 6)
	Remotes.EndGrabEarly = grabEvents and grabEvents:FindFirstChild("EndGrabEarly")

	Remotes.SpawnToy = waitChild(menuToys, "SpawnToyRemoteFunction", 6)
	Remotes.DestroyToy = waitChild(menuToys, "DestroyToy", 6)
	Remotes.BuyToy = waitChild(menuToys, "BuyToyRemoteFunction", 6)
	Remotes.LimitedTimeToyEvent = menuToys and menuToys:FindFirstChild("LimitedTimeToyEvent")

	Remotes.RagdollRemote = waitChild(charEvents, "RagdollRemote", 6)
	Remotes.Struggle = waitChild(charEvents, "Struggle", 6)
	Remotes.Look = charEvents and charEvents:FindFirstChild("Look")

	Remotes.StickyPartEvent = waitChild(playerEvents, "StickyPartEvent", 5)
	Remotes.Use = waitChild(holdEvents, "Use", 4)
	Remotes.BombExplode = waitChild(bombEvents, "BombExplode", 5)
	Remotes.GameCorrectionsNotify = gameCorrection and gameCorrection:FindFirstChild("GameCorrectionsNotify")
	Remotes.StopAllVelocity = gameCorrection and gameCorrection:FindFirstChild("StopAllVelocity")
	Remotes.UpdateLineColorsEvent = dataEvents and dataEvents:FindFirstChild("UpdateLineColorsEvent")
	Remotes.FurtherReachBoughtNotifier = gamepassEvents and gamepassEvents:FindFirstChild("FurtherReachBoughtNotifier")
	Remotes.SayMessageRequest = chatEvents and chatEvents:FindFirstChild("SayMessageRequest")
	return Remotes
end

initRemotes()

local Dispatcher = {
	limits = {
		SetNetworkOwner = 60,
		CreateGrabLine = 60,
		DestroyGrabLine = 60,
		ExtendGrabLine = 12,
		SpawnToyRemoteFunction = 8,
		DestroyToy = 12,
		Struggle = 30,
		RagdollRemote = 30,
		StickyPartEvent = 10,
		BombExplode = 10,
		StopAllVelocity = 12,
		HoldItemRemoteFunction = 20,
		DropItemRemoteFunction = 20,
		_default = 15,
	},
	lastFire = {},
	stats = { fires = 0, dropped = 0 },
	blocked = false,
}

local function canSend(remote)
	if not remote then
		return false
	end
	local name = remote.Name
	local limit = Dispatcher.limits[name] or Dispatcher.limits._default
	local now = os.clock()
	local last = Dispatcher.lastFire[name] or 0
	if now - last < (1 / limit) then
		Dispatcher.stats.dropped += 1
		return false
	end
	Dispatcher.lastFire[name] = now
	return true
end

local function isRemoteOk(remote, ...)
	if not remote then
		return false
	end
	if Dispatcher.blocked then
		return false
	end
	if remote.Name == "SetNetworkOwner" or remote.Name == "CreateGrabLine" or remote.Name == "DestroyGrabLine" then
		local first = select(1, ...)
		if typeof(first) == "Instance" then
			local char = getChar()
			if char then
				local ok, isSelf = pcall(function()
					return first == char or first:IsDescendantOf(char)
				end)
				if ok and isSelf then
					return false
				end
			end
		end
	end
	return canSend(remote)
end

local function fireRemote(remote, ...)
	if not isRemoteOk(remote, ...) then
		return false
	end
	local args = table.pack(...)
	Dispatcher.stats.fires += 1
	local ok, err = pcall(function()
		remote:FireServer(table.unpack(args, 1, args.n))
	end)
	if not ok then
		warn("[C11K_FTAP] FireServer hatası:", remote and remote.Name, err)
		return false
	end
	return true
end

local function invokeRemote(remote, ...)
	if not remote then
		return nil, false
	end
	local args = table.pack(...)
	local ok, res = pcall(function()
		return remote:InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok then
		warn("[C11K_FTAP] InvokeServer hatası:", remote and remote.Name, res)
		return nil, false
	end
	return res, true
end

local State = {
	unloaded = false,
	trackedConnections = {},
	featureCleanups = {},
}

local function trackConn(conn)
	if not conn then
		return conn
	end
	table.insert(State.trackedConnections, conn)
	return conn
end

local function safeDisconnect(conn)
	if conn and typeof(conn) == "RBXScriptConnection" and conn.Connected then
		pcall(function()
			conn:Disconnect()
		end)
	end
end

local function disconnectAll(list)
	if type(list) ~= "table" then
		return
	end
	for k, v in pairs(list) do
		if typeof(v) == "RBXScriptConnection" then
			safeDisconnect(v)
		end
		list[k] = nil
	end
end

local Theme = {
	Bg = Color3.fromRGB(11, 13, 18),
	Bg2 = Color3.fromRGB(17, 20, 27),
	Card = Color3.fromRGB(23, 27, 36),
	CardHover = Color3.fromRGB(30, 35, 46),
	Accent = Color3.fromRGB(200, 61, 80),
	Accent2 = Color3.fromRGB(143, 41, 57),
	AccentSoft = Color3.fromRGB(52, 27, 34),
	Text = Color3.fromRGB(242, 242, 245),
	SubText = Color3.fromRGB(146, 153, 168),
	Border = Color3.fromRGB(41, 46, 57),
	Success = Color3.fromRGB(74, 222, 128),
	Warning = Color3.fromRGB(250, 204, 21),
	Danger = Color3.fromRGB(248, 113, 113),
	Black = Color3.fromRGB(0, 0, 0),
}

local UI = {
	Features = {},
	FeatureOrder = {},
	ActionButtons = {},
	Tabs = {},
	TabByName = {},
	ActiveTab = nil,
	Activity = {},
	NotificationsEnabled = true,
	DpiScale = 1,
	Version = SCRIPT_VERSION,
	IsMinimized = false,
	MenuKey = Enum.KeyCode.RightShift,
	Window = nil,
}

local FONT = Enum.Font.Gotham
local FONT_BOLD = Enum.Font.GothamBold
local FONT_MED = Enum.Font.GothamMedium
local FONT_BLACK = Enum.Font.GothamBlack

local function new(className, props, children)
	local obj = Instance.new(className)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if children then
		for _, c in ipairs(children) do
			c.Parent = obj
		end
	end
	return obj
end

local function addCorner(obj, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, { obj })
end

local function addStroke(obj, color, thickness, transparency)
	return new("UIStroke", {
		Color = color or Theme.Border,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
	}, { obj })
end

local function tween(obj, time, props, style, dir)
	local info = TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local notifGui = nil
local notifHolder = nil

function UI:Notify(title, text, duration, color)
	if not self.NotificationsEnabled then
		return nil
	end
	local parent = getGuiParent()
	if not parent then
		return nil
	end
	if not notifGui or not notifGui.Parent then
		notifGui = new("ScreenGui", {
			Name = "C11K_Notifications",
			IgnoreGuiInset = true,
			ResetOnSpawn = false,
			DisplayOrder = 100000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = parent,
		})
		notifHolder = new("Frame", {
			Name = "Holder",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 14),
			Size = UDim2.new(0, 320, 1, -28),
			Parent = notifGui,
		})
		new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}, { notifHolder })
	end
	if not notifHolder or not notifHolder.Parent then
		return nil
	end

	local frame = new("Frame", {
		Name = "Toast",
		LayoutOrder = -os.clock(),
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundColor3 = Theme.Card,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = notifHolder,
	})
	addCorner(frame, 10)
	local stroke = addStroke(frame, Theme.Border, 1, 1)
	new("Frame", {
		Name = "Accent",
		BackgroundColor3 = color or Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 10, 0, 12),
		Size = UDim2.new(0, 3, 0, 40),
		Parent = frame,
	})
	local titleLabel = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 22, 0, 8),
		Size = UDim2.new(1, -34, 0, 18),
		Text = tostring(title or "C11K_FTAP"),
		Parent = frame,
	})
	local descLabel = new("TextLabel", {
		Name = "Desc",
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 11,
		TextColor3 = Theme.SubText,
		TextTransparency = 1,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.new(0, 22, 0, 27),
		Size = UDim2.new(1, -34, 0, 30),
		Text = tostring(text or ""),
		Parent = frame,
	})

	tween(frame, 0.22, { BackgroundTransparency = 0.06 })
	tween(stroke, 0.22, { Transparency = 0 })
	tween(titleLabel, 0.22, { TextTransparency = 0 })
	tween(descLabel, 0.22, { TextTransparency = 0 })

	task.delay(duration or 4.5, function()
		if not frame or not frame.Parent then
			return
		end
		tween(frame, 0.22, { BackgroundTransparency = 1 })
		tween(titleLabel, 0.22, { TextTransparency = 1 })
		tween(descLabel, 0.22, { TextTransparency = 1 })
		task.wait(0.24)
		if frame and frame.Parent then
			frame:Destroy()
		end
	end)
	return frame
end

function UI:LogActivity(text)
	table.insert(self.Activity, 1, { text = tostring(text), time = os.date("%H:%M:%S") })
	while #self.Activity > 8 do
		table.remove(self.Activity)
	end
	if self.RefreshDashboard then
		pcall(self.RefreshDashboard)
	end
end

function UI:RegisterFeature(tab, kind, opts, setter)
	local flag = opts.Flag or opts.Name
	if not flag or flag == "" then
		flag = tostring(tab.Name) .. "_" .. tostring(#self.FeatureOrder + 1)
	end
	local existing = self.Features[flag]
	if existing then

		return existing
	end
	local feature = {
		Flag = flag,
		Name = opts.Name or flag,
		Desc = opts.Desc or opts.Tooltip or "",
		Tab = tab and tab.Name or "",
		Kind = kind,
		Default = opts.Default,
		value = opts.Default,
		setter = setter,
		Row = nil,
	}
	self.Features[flag] = feature
	table.insert(self.FeatureOrder, feature)
	return feature
end

function UI:GetFeature(flag)
	return self.Features[flag]
end

function UI:SetFeature(flag, value, silent)
	local f = self.Features[flag]
	if not f then
		return false
	end
	f.setter(value, silent)
	return true
end

function UI:GetFeatureValue(flag)
	local f = self.Features[flag]
	return f and f.value or nil
end

function UI:UpdateStats()
	if self.RefreshDashboard then
		pcall(self.RefreshDashboard)
	end
end

local WINDOW_W = 940
local WINDOW_H = 600
local HEADER_H = 56
local SIDEBAR_W = 190
local FOOTER_H = 30

function UI:CreateWindow()
	local gui = new("ScreenGui", {
		Name = "C11K_FTAP_Gui",
		Enabled = true,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 99999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = getGuiParent(),
	})

	local main = new("Frame", {
		Name = "Main",
		Visible = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, WINDOW_W, 0, WINDOW_H),
		BackgroundColor3 = Theme.Bg,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
		Parent = gui,
	})
	addCorner(main, 14)
	addStroke(main, Theme.Border, 1, 0)

	local uiScale = new("UIScale", { Scale = 1 }, { main })

	self.Window = {
		Gui = gui,
		Main = main,
		UiScale = uiScale,
	}
	self.ScreenGui = gui
	self.UserHidden = false

	task.spawn(function()
		while not State.unloaded do
			task.wait(0.5)
			local g = self.ScreenGui
			if not g then
				break
			end
			if not g.Parent then
				local parent = getGuiParent()
				if parent then
					pcall(function()
						g.Parent = parent
					end)
				end
			end
			if not self.UserHidden and not g.Enabled then
				pcall(function()
					g.Enabled = true
				end)
			end
		end
	end)

	local function updateFit()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local fit = math.min(1, (vp.X - 16) / WINDOW_W, (vp.Y - 16) / WINDOW_H)
		fit = math.clamp(fit, 0.3, 1)
		self.CurrentFit = fit
		if not self.IsMinimized then
			uiScale.Scale = self.DpiScale * fit
		end
	end
	updateFit()
	trackConn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateFit))

	uiScale.Scale = self.DpiScale * (self.CurrentFit or 1)

	local header = new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundColor3 = Theme.Bg,
		BorderSizePixel = 0,
		Parent = main,
	})
	new("Frame", {
		Name = "HeaderLine",
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Border,
		BorderSizePixel = 0,
		Parent = header,
	})

	local logoC = new("Frame", {
		Name = "Logo",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 16, 0, 0),
		Size = UDim2.new(0, 190, 1, 0),
		Parent = header,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(0, 58, 1, 0),
		Font = FONT_BLACK,
		TextSize = 21,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "C11K",
		Parent = logoC,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 56, 0, 0),
		Size = UDim2.new(0, 60, 1, 0),
		Font = FONT_BLACK,
		TextSize = 21,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "FTAP",
		Parent = logoC,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 114, 0, 19),
		Size = UDim2.new(0, 80, 0, 16),
		Font = FONT_BOLD,
		TextSize = 9,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "REBORN",
		Parent = logoC,
	})

	local activeTabLabel = new("TextLabel", {
		Name = "ActiveTab",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 215, 0, 0),
		Size = UDim2.new(0, 220, 1, 0),
		Font = FONT_BOLD,
		TextSize = 13,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Main",
		Parent = header,
	})

	local dragArea = new("TextButton", {
		Name = "DragArea",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, -360, 1, 0),
		Parent = header,
	})

	local profileHeader = new("Frame", {
		Name = "ProfileHeader",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -150, 0.5, 0),
		Size = UDim2.new(0, 160, 0, 34),
		Parent = header,
	})
	local headerAvatar = new("ImageLabel", {
		Name = "Avatar",
		BackgroundColor3 = Theme.Accent2,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(0, 30, 0, 30),
		Image = "",
		Parent = profileHeader,
	})
	addCorner(headerAvatar, 15)
	new("TextLabel", {
		Name = "Initial",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Font = FONT_BOLD,
		TextSize = 13,
		TextColor3 = Theme.Text,
		Text = string.sub(LocalPlayer.DisplayName, 1, 1),
		Parent = headerAvatar,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 38, 0, 2),
		Size = UDim2.new(1, -38, 0, 16),
		Font = FONT_BOLD,
		TextSize = 12,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = LocalPlayer.DisplayName,
		Parent = profileHeader,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 38, 0, 17),
		Size = UDim2.new(1, -38, 0, 14),
		Font = FONT,
		TextSize = 10,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "@" .. LocalPlayer.Name,
		Parent = profileHeader,
	})
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size48x48)
		end)
		if ok and content and headerAvatar and headerAvatar.Parent then
			headerAvatar.Image = content
		end
	end)

	local function makeHeaderButton(offset, text, color)
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -offset, 0.5, 0),
			Size = UDim2.new(0, 30, 0, 30),
			BackgroundColor3 = Theme.Bg2,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = text,
			Font = FONT_BOLD,
			TextSize = 16,
			TextColor3 = color or Theme.SubText,
			Parent = header,
		})
		addCorner(btn, 8)
		addStroke(btn, Theme.Border, 1, 0.4)
		btn.MouseEnter:Connect(function()
			tween(btn, 0.12, { BackgroundColor3 = Theme.Card, TextColor3 = Theme.Text })
		end)
		btn.MouseLeave:Connect(function()
			tween(btn, 0.12, { BackgroundColor3 = Theme.Bg2, TextColor3 = color or Theme.SubText })
		end)
		return btn
	end

	local searchBtn = makeHeaderButton(48, "🔍")
	local minBtn = makeHeaderButton(14, "–")
	local closeBtn = makeHeaderButton(14 + 36, "×", Theme.Danger)

	minBtn.Position = UDim2.new(1, -48, 0.5, 0)
	searchBtn.Position = UDim2.new(1, -82, 0.5, 0)
	closeBtn.Position = UDim2.new(1, -14, 0.5, 0)

	local sidebar = new("Frame", {
		Name = "Sidebar",
		Position = UDim2.new(0, 0, 0, HEADER_H),
		Size = UDim2.new(0, SIDEBAR_W, 1, -HEADER_H - FOOTER_H),
		BackgroundColor3 = Theme.Bg2,
		BorderSizePixel = 0,
		Parent = main,
	})
	new("Frame", {
		Name = "SidebarLine",
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = Theme.Border,
		BorderSizePixel = 0,
		Parent = sidebar,
	})
	new("TextLabel", {
		Name = "NavCaption",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 16, 0, 12),
		Size = UDim2.new(1, -24, 0, 16),
		Font = FONT_BOLD,
		TextSize = 10,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "NAVIGASYON",
		Parent = sidebar,
	})
	local sidebarList = new("Frame", {
		Name = "List",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 34),
		Size = UDim2.new(1, -16, 1, -42),
		Parent = sidebar,
	})
	new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, { sidebarList })
	local sidebarPad = new("UIPadding", {
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 2),
	}, { sidebarList })

	local content = new("Frame", {
		Name = "Content",
		Position = UDim2.new(0, SIDEBAR_W, 0, HEADER_H),
		Size = UDim2.new(1, -SIDEBAR_W, 1, -HEADER_H - FOOTER_H),
		BackgroundColor3 = Theme.Bg,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = main,
	})

	local footer = new("Frame", {
		Name = "Footer",
		Position = UDim2.new(0, 0, 1, -FOOTER_H),
		Size = UDim2.new(1, 0, 0, FOOTER_H),
		BackgroundColor3 = Theme.Bg2,
		BorderSizePixel = 0,
		Parent = main,
	})
	new("Frame", {
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Border,
		BorderSizePixel = 0,
		Parent = footer,
	})
	local footerLeft = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 16, 0, 0),
		Size = UDim2.new(0, 260, 1, 0),
		Font = FONT_MED,
		TextSize = 11,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "C11K_FTAP  v" .. SCRIPT_VERSION .. "  |  FTAP",
		Parent = footer,
	})
	local footerStats = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 0),
		Size = UDim2.new(0, 260, 1, 0),
		Font = FONT_MED,
		TextSize = 11,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "FPS: -- | Ping: -- ms",
		Parent = footer,
	})

	do
		local frames = 0
		local last = os.clock()
		trackConn(RunService.RenderStepped:Connect(function()
			frames += 1
			local now = os.clock()
			if now - last >= 1 then
				local fps = math.floor(frames / (now - last) + 0.5)
				local ping = 0
				local ok = pcall(function()
					local stats = game:GetService("Stats")
					local net = stats:FindFirstChild("Network")
					local item = net and net:FindFirstChild("ServerStatsItem")
					local data = item and item:FindFirstChild("Data Ping")
					if data then
						ping = math.floor(data:GetValue() + 0.5)
					elseif LocalPlayer.GetNetworkPing then
						ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
					end
				end)
				if footerStats and footerStats.Parent then
					footerStats.Text = string.format("FPS: %d | Ping: %d ms", fps, ping)
				end
				frames = 0
				last = now
			end
		end))
	end

	do
		local dragging = false
		local dragStart = nil
		local startPos = nil
		local function updateDrag(input)
			if not dragging then
				return
			end
			local delta = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
		dragArea.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = main.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)
		trackConn(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateDrag(input)
			end
		end))
	end

	minBtn.MouseButton1Click:Connect(function()
		self.IsMinimized = not self.IsMinimized
		if self.IsMinimized then
			tween(main, 0.2, { Size = UDim2.new(0, WINDOW_W, 0, HEADER_H) })
			sidebar.Visible = false
			content.Visible = false
			footer.Visible = false
			minBtn.Text = "▢"
		else
			tween(main, 0.2, { Size = UDim2.new(0, WINDOW_W, 0, WINDOW_H) })
			sidebar.Visible = true
			content.Visible = true
			footer.Visible = true
			minBtn.Text = "–"
			updateFit()
		end
	end)

	closeBtn.MouseButton1Click:Connect(function()
		gui.Enabled = false
		self.UserHidden = true
		self:Notify("C11K_FTAP", "Arayüz gizlendi. Yeniden açmak için " .. self.MenuKey.Name .. " tuşuna bas.", 3)
	end)

	trackConn(UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == self.MenuKey then
			gui.Enabled = not gui.Enabled
			self.UserHidden = not gui.Enabled
			if gui.Enabled then
				updateFit()
			end
		end
	end))

	function self:AddTab(name, icon)
		local page = new("ScrollingFrame", {
			Name = "Page_" .. name,
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Accent,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			Visible = false,
			Parent = content,
		})
		new("UIPadding", {
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 18),
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
		}, { page })
		local list = new("Frame", {
			Name = "List",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = page,
		})
		new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}, { list })

		local order = #self.Tabs + 1
		local btn = new("TextButton", {
			Name = "Tab_" .. name,
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = Theme.Bg2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			Parent = sidebarList,
		})
		addCorner(btn, 8)
		local indicator = new("Frame", {
			Name = "Indicator",
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.new(0, 3, 0, 0),
			Visible = false,
			Parent = btn,
		})
		addCorner(indicator, 2)
		local iconLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 10, 0, 0),
			Size = UDim2.new(0, 24, 1, 0),
			Font = FONT_BOLD,
			TextSize = 16,
			TextColor3 = Theme.SubText,
			Text = icon or "•",
			Parent = btn,
		})
		local nameLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 38, 0, 0),
			Size = UDim2.new(1, -44, 1, 0),
			Font = FONT_MED,
			TextSize = 12,
			TextColor3 = Theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = name,
			Parent = btn,
		})

		local tab = {
			Name = name,
			Icon = icon,
			Page = page,
			List = list,
			Button = btn,
			Indicator = indicator,
			IconLabel = iconLabel,
			NameLabel = nameLabel,
			Order = order,
		}
		table.insert(self.Tabs, tab)
		self.TabByName[name] = tab

		btn.MouseEnter:Connect(function()
			if self.ActiveTab ~= tab then
				tween(btn, 0.12, { BackgroundColor3 = Theme.Card, BackgroundTransparency = 0.35 })
				tween(nameLabel, 0.12, { TextColor3 = Theme.Text })
			end
		end)
		btn.MouseLeave:Connect(function()
			if self.ActiveTab ~= tab then
				tween(btn, 0.12, { BackgroundColor3 = Theme.Bg2, BackgroundTransparency = 1 })
				tween(nameLabel, 0.12, { TextColor3 = Theme.SubText })
			end
		end)
		btn.MouseButton1Click:Connect(function()
			self:SelectTab(tab)
		end)
		return tab
	end

	function self:SelectTab(tab)
		if not tab then
			return
		end
		if self.ActiveTab == tab then
			return
		end
		self.ActiveTab = tab
		for _, t in ipairs(self.Tabs) do
			local active = (t == tab)
			t.Page.Visible = active
			if active then
				t.Page.Position = UDim2.new(0, 10, 0, 0)
				tween(t.Page, 0.16, { Position = UDim2.new(0, 0, 0, 0) })
			end
			t.Indicator.Visible = active
			t.Button.BackgroundColor3 = active and Theme.AccentSoft or Theme.Bg2
			t.Button.BackgroundTransparency = active and 0.15 or 1
			t.NameLabel.TextColor3 = active and Theme.Text or Theme.SubText
			t.IconLabel.TextColor3 = active and Theme.Accent or Theme.SubText
			if active then
				t.Indicator.Size = UDim2.new(0, 3, 0, 0)
				tween(t.Indicator, 0.18, { Size = UDim2.new(0, 3, 0, 18) })
			else
				t.Indicator.Size = UDim2.new(0, 3, 0, 0)
			end
		end
		activeTabLabel.Text = tab.Name
	end

	local sectionCounter = 0
	function self:CreateSection(tab, title, desc)
		sectionCounter += 1
		local card = new("Frame", {
			Name = "Section_" .. tostring(title),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			LayoutOrder = sectionCounter,
			Parent = tab.List,
		})
		addCorner(card, 10)
		local cardStroke = addStroke(card, Theme.Border, 1, 0)

		local sectionHeader = new("TextButton", {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 50),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = card,
		})
		new("Frame", {
			Name = "Accent",
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 14, 0, 16),
			Size = UDim2.new(0, 3, 0, 18),
			Parent = sectionHeader,
		})
		local titleLabel = new("TextLabel", {
			Name = "Title",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 25, 0, 8),
			Size = UDim2.new(1, -70, 0, 20),
			Font = FONT_BOLD,
			TextSize = 14,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = title or "Section",
			Parent = sectionHeader,
		})
		local descLabel = new("TextLabel", {
			Name = "Desc",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 25, 0, 27),
			Size = UDim2.new(1, -70, 0, 16),
			Font = FONT,
			TextSize = 11,
			TextColor3 = Theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = desc or "",
			Parent = sectionHeader,
		})
		local arrow = new("TextLabel", {
			Name = "Arrow",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0, 25),
			Size = UDim2.new(0, 18, 0, 18),
			Font = FONT_BOLD,
			TextSize = 13,
			TextColor3 = Theme.SubText,
			Text = "▾",
			Parent = sectionHeader,
		})

		local contentFrame = new("Frame", {
			Name = "Content",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 0, 48),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = card,
		})
		new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
		}, { contentFrame })
		new("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 10),
		}, { contentFrame })

		local section = {
			Tab = tab,
			Title = title,
			Desc = desc,
			Card = card,
			Stroke = cardStroke,
			Header = sectionHeader,
			Content = contentFrame,
			Order = 0,
		}

		sectionHeader.MouseButton1Click:Connect(function()
			contentFrame.Visible = not contentFrame.Visible
			arrow.Text = contentFrame.Visible and "▾" or "▸"
		end)
		sectionHeader.MouseEnter:Connect(function()
			tween(cardStroke, 0.12, { Color = Theme.Accent2 })
		end)
		sectionHeader.MouseLeave:Connect(function()
			tween(cardStroke, 0.12, { Color = Theme.Border })
		end)

		return section
	end

	function self:AddToggle(section, opts)
		local default = opts.Default == true
		local row = new("TextButton", {
			Name = "Toggle_" .. tostring(opts.Name),
			Size = UDim2.new(1, 0, 0, 48),
			BackgroundColor3 = Theme.Card,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = section.Content,
		})
		local nameLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 5),
			Size = UDim2.new(1, -64, 0, 18),
			Font = FONT_MED,
			TextSize = 13,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Name,
			Parent = row,
		})
		local descLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 24),
			Size = UDim2.new(1, -64, 0, 16),
			Font = FONT,
			TextSize = 11,
			TextColor3 = Theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Desc or opts.Tooltip or "",
			Parent = row,
		})
		local switch = new("Frame", {
			Name = "Switch",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.new(0, 40, 0, 22),
			BackgroundColor3 = Theme.Border,
			BorderSizePixel = 0,
			Parent = row,
		})
		addCorner(switch, 11)
		local knob = new("Frame", {
			Name = "Knob",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.new(0, 16, 0, 16),
			BackgroundColor3 = Theme.SubText,
			BorderSizePixel = 0,
			Parent = switch,
		})
		addCorner(knob, 8)

		local state = { value = default }
		local feature

		local function apply(v, animate, silent)
			v = v == true
			state.value = v
			if feature then
				feature.value = v
			end
			if animate then
				tween(switch, 0.16, { BackgroundColor3 = v and Theme.Accent or Theme.Border })
				tween(knob, 0.16, {
					Position = v and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
					BackgroundColor3 = v and Theme.Text or Theme.SubText,
				})
			else
				switch.BackgroundColor3 = v and Theme.Accent or Theme.Border
				knob.Position = v and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
				knob.BackgroundColor3 = v and Theme.Text or Theme.SubText
			end
			if not silent then
				self:LogActivity((v and "Açıldı: " or "Kapatıldı: ") .. opts.Name)
				if opts.Callback then
					local ok, err = pcall(opts.Callback, v)
					if not ok then
						warn("[C11K_FTAP] " .. tostring(opts.Name) .. " hatası:", err)
						UI:Notify("Hata", tostring(opts.Name) .. ": " .. tostring(err), 5, Theme.Danger)
					end
				end
			end
			self:UpdateStats()
		end

		row.MouseButton1Click:Connect(function()
			apply(not state.value, true, false)
		end)
		row.MouseEnter:Connect(function()
			tween(row, 0.12, { BackgroundColor3 = Theme.CardHover, BackgroundTransparency = 0.55 })
		end)
		row.MouseLeave:Connect(function()
			tween(row, 0.12, { BackgroundColor3 = Theme.Card, BackgroundTransparency = 1 })
		end)

		feature = self:RegisterFeature(section.Tab, "toggle", opts, function(v, silent)
			apply(v, false, silent == true)
		end)
		feature.Default = default
		feature.value = default
		feature.Row = row
		apply(default, false, true)
		return feature
	end

	function self:AddSlider(section, opts)
		local min = tonumber(opts.Min) or 0
		local max = tonumber(opts.Max) or 100
		if min > max then
			min, max = max, min
		end
		local step = tonumber(opts.Step) or 1
		local default = tonumber(opts.Default) or min
		default = math.clamp(default, min, max)
		local suffix = opts.Suffix or ""
		local decimals = opts.Decimals or (step < 1 and 2 or 0)

		local row = new("Frame", {
			Name = "Slider_" .. tostring(opts.Name),
			Size = UDim2.new(1, 0, 0, 58),
			BackgroundTransparency = 1,
			Parent = section.Content,
		})
		local nameLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 4),
			Size = UDim2.new(1, -80, 0, 18),
			Font = FONT_MED,
			TextSize = 13,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Name,
			Parent = row,
		})
		local valueLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.new(0, 90, 0, 18),
			Font = FONT_BOLD,
			TextSize = 12,
			TextColor3 = Theme.Accent,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = tostring(default) .. suffix,
			Parent = row,
		})
		local descLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 22),
			Size = UDim2.new(1, -8, 0, 14),
			Font = FONT,
			TextSize = 10,
			TextColor3 = Theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Desc or opts.Tooltip or "",
			Parent = row,
		})
		local track = new("Frame", {
			Name = "Track",
			BackgroundColor3 = Theme.Border,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 4, 0, 44),
			Size = UDim2.new(1, -8, 0, 6),
			Parent = row,
		})
		addCorner(track, 3)
		local fill = new("Frame", {
			Name = "Fill",
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 1, 0),
			Parent = track,
		})
		addCorner(fill, 3)
		local knob = new("Frame", {
			Name = "Knob",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.new(0, 14, 0, 14),
			BackgroundColor3 = Theme.Text,
			BorderSizePixel = 0,
			Parent = track,
		})
		addCorner(knob, 7)
		local hitbox = new("TextButton", {
			Name = "Hitbox",
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Position = UDim2.new(0, 0, 0, 36),
			Size = UDim2.new(1, 0, 0, 22),
			Parent = row,
		})

		local feature
		local state = { value = default }
		local function formatValue(v)
			if decimals > 0 then
				return string.format("%." .. tostring(decimals) .. "f", v) .. suffix
			end
			return tostring(math.floor(v + 0.5)) .. suffix
		end
		local function apply(v, animate, silent)
			v = tonumber(v) or default
			v = math.clamp(v, min, max)
			if step > 0 then
				v = math.floor((v - min) / step + 0.5) * step + min
				v = math.clamp(v, min, max)
			end
			state.value = v
			if feature then
				feature.value = v
			end
			local pct = (max > min) and ((v - min) / (max - min)) or 0
			if animate then
				tween(fill, 0.08, { Size = UDim2.new(pct, 0, 1, 0) })
				tween(knob, 0.08, { Position = UDim2.new(pct, 0, 0.5, 0) })
			else
				fill.Size = UDim2.new(pct, 0, 1, 0)
				knob.Position = UDim2.new(pct, 0, 0.5, 0)
			end
			valueLabel.Text = formatValue(v)
			if not silent then
				self:LogActivity(opts.Name .. " = " .. formatValue(v))
				if opts.Callback then
					local ok, err = pcall(opts.Callback, v)
					if not ok then
						warn("[C11K_FTAP] " .. tostring(opts.Name) .. " hatası:", err)
					end
				end
			end
			self:UpdateStats()
		end

		local function updateFromInput(input)
			local x
			if input and input.UserInputType == Enum.UserInputType.Touch then
				x = input.Position.X
			else
				x = UserInputService:GetMouseLocation().X
			end
			local absX = track.AbsolutePosition.X
			local absW = track.AbsoluteSize.X
			if absW <= 0 then
				return
			end
			local rel = math.clamp((x - absX) / absW, 0, 1)
			local val = min + (max - min) * rel
			apply(val, true, false)
		end

		local dragging = false
		hitbox.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				updateFromInput(input)
			end
		end)
		trackConn(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateFromInput(input)
			end
		end))
		trackConn(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))

		feature = self:RegisterFeature(section.Tab, "slider", {
			Name = opts.Name,
			Desc = opts.Desc or opts.Tooltip or "",
			Flag = opts.Flag,
			Default = default,
		}, function(v, silent)
			apply(v, false, silent == true)
		end)
		feature.Default = default
		feature.value = default
		feature.Row = row
		apply(default, false, true)
		return feature
	end

	function self:AddDropdown(section, opts)
		local options = {}
		for i, v in ipairs(opts.Options or opts.Values or opts.List or {}) do
			options[i] = tostring(v)
		end
		local default = opts.Default
		if default == nil and #options > 0 then
			default = options[1]
		end
		if type(default) ~= "string" and default ~= nil then
			default = tostring(default)
		end

		local row = new("Frame", {
			Name = "Dropdown_" .. tostring(opts.Name),
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundTransparency = 1,
			ClipsDescendants = false,
			Parent = section.Content,
		})
		local headerBtn = new("TextButton", {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = row,
		})
		new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 4),
			Size = UDim2.new(1, -8, 0, 18),
			Font = FONT_MED,
			TextSize = 13,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Name,
			Parent = headerBtn,
		})
		local descLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 22),
			Size = UDim2.new(1, -120, 0, 14),
			Font = FONT,
			TextSize = 10,
			TextColor3 = Theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Desc or opts.Tooltip or "",
			Parent = headerBtn,
		})
		local selectedLabel = new("TextLabel", {
			Name = "Selected",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -24, 0.5, 0),
			Size = UDim2.new(0, 190, 0, 18),
			Font = FONT_MED,
			TextSize = 12,
			TextColor3 = Theme.Accent,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = tostring(default or "-"),
			Parent = headerBtn,
		})
		local arrow = new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.new(0, 18, 0, 18),
			Font = FONT_BOLD,
			TextSize = 12,
			TextColor3 = Theme.SubText,
			Text = "▾",
			Parent = headerBtn,
		})

		local listFrame = new("ScrollingFrame", {
			Name = "Options",
			BackgroundColor3 = Theme.Bg2,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 2, 0, 46),
			Size = UDim2.new(1, -4, 0, 0),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Accent,
			Visible = false,
			ClipsDescendants = true,
			Parent = row,
		})
		addCorner(listFrame, 8)
		addStroke(listFrame, Theme.Border, 1, 0.2)
		local listLayout = new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
		}, { listFrame })

		local feature
		local state = { value = default, options = options }
		local optionButtons = {}

		local apply, setOpen
		local function rebuildOptions()
			for _, b in ipairs(optionButtons) do
				if b and b.Parent then
					b:Destroy()
				end
			end
			optionButtons = {}
			for i, opt in ipairs(state.options) do
				local optBtn = new("TextButton", {
					Size = UDim2.new(1, -8, 0, 28),
					BackgroundColor3 = Theme.Bg2,
					BackgroundTransparency = 0.2,
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Text = "  " .. tostring(opt),
					Font = FONT_MED,
					TextSize = 12,
					TextColor3 = (tostring(opt) == tostring(state.value)) and Theme.Accent or Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = i,
					Parent = listFrame,
				})
				addCorner(optBtn, 6)
				optBtn.MouseEnter:Connect(function()
					tween(optBtn, 0.1, { BackgroundColor3 = Theme.Card, BackgroundTransparency = 0 })
				end)
				optBtn.MouseLeave:Connect(function()
					tween(optBtn, 0.1, { BackgroundColor3 = Theme.Bg2, BackgroundTransparency = 0.2 })
				end)
				optBtn.MouseButton1Click:Connect(function()
					apply(opt, false, false)
					setOpen(false)
				end)
				table.insert(optionButtons, optBtn)
			end
			listFrame.CanvasSize = UDim2.new(0, 0, 0, #state.options * 30)
		end

		local isOpen = false
		setOpen = function(open)
			isOpen = open
			if open then
				rebuildOptions()
				local targetH = math.min(math.max(#state.options, 1) * 30 + 6, 216)
				listFrame.Visible = true
				listFrame.Size = UDim2.new(1, -4, 0, 0)
				tween(listFrame, 0.16, { Size = UDim2.new(1, -4, 0, targetH) })
				tween(row, 0.16, { Size = UDim2.new(1, 0, 0, 46 + targetH) })
				arrow.Text = "▴"
			else
				local curH = row.Size.Y.Offset - 46
				tween(listFrame, 0.14, { Size = UDim2.new(1, -4, 0, 0) })
				tween(row, 0.14, { Size = UDim2.new(1, 0, 0, 46) })
				arrow.Text = "▾"
				task.delay(0.15, function()
					if not isOpen then
						listFrame.Visible = false
					end
				end)
			end
		end

		headerBtn.MouseButton1Click:Connect(function()
			setOpen(not isOpen)
		end)

		apply = function(v, animate, silent)
			if v == nil then
				return
			end
			v = tostring(v)
			state.value = v
			if feature then
				feature.value = v
			end
			selectedLabel.Text = v
			for _, b in ipairs(optionButtons) do
				if b.Parent then
					b.TextColor3 = (b.Text == "  " .. v) and Theme.Accent or Theme.Text
				end
			end
			if not silent then
				self:LogActivity(opts.Name .. " = " .. v)
				if opts.Callback then
					local ok, err = pcall(opts.Callback, v)
					if not ok then
						warn("[C11K_FTAP] " .. tostring(opts.Name) .. " hatası:", err)
					end
				end
			end
			self:UpdateStats()
		end

		local function setOptions(newOptions, keepValue)
			local list = {}
			for i, v in ipairs(newOptions or {}) do
				list[i] = tostring(v)
			end
			state.options = list
			if not keepValue or not state.value or not table.find(list, tostring(state.value)) then
				state.value = list[1]
				selectedLabel.Text = tostring(state.value or "-")
				if feature then
					feature.value = state.value
				end
			end
			if isOpen then
				rebuildOptions()
			end
		end

		feature = self:RegisterFeature(section.Tab, "dropdown", {
			Name = opts.Name,
			Desc = opts.Desc or opts.Tooltip or "",
			Flag = opts.Flag,
			Default = default,
		}, function(v, silent)
			apply(v, false, silent == true)
		end)
		feature.Default = default
		feature.value = default
		feature.Row = row
		feature.Options = state.options
		feature.setOptions = setOptions
		if default ~= nil then
			apply(default, false, true)
		end
		return feature
	end

	function self:AddInput(section, opts)
		local row = new("Frame", {
			Name = "Input_" .. tostring(opts.Name),
			Size = UDim2.new(1, 0, 0, 62),
			BackgroundTransparency = 1,
			Parent = section.Content,
		})
		new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 4),
			Size = UDim2.new(1, -8, 0, 18),
			Font = FONT_MED,
			TextSize = 13,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = opts.Name,
			Parent = row,
		})
		local box = new("TextBox", {
			Name = "Box",
			BackgroundColor3 = Theme.Bg2,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 4, 0, 26),
			Size = UDim2.new(1, -8, 0, 32),
			Font = FONT_MED,
			TextSize = 12,
			TextColor3 = Theme.Text,
			PlaceholderColor3 = Theme.SubText,
			PlaceholderText = opts.Placeholder or ("..." .. tostring(opts.Name)),
			Text = tostring(opts.Default or ""),
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			Parent = row,
		})
		addCorner(box, 8)
		local stroke = addStroke(box, Theme.Border, 1, 0)
		new("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}, { box })

		local feature
		local state = { value = tostring(opts.Default or "") }
		local function apply(v, silent)
			v = tostring(v or "")
			state.value = v
			box.Text = v
			if feature then
				feature.value = v
			end
			if not silent then
				self:LogActivity(opts.Name .. " = " .. v)
				if opts.Callback then
					local ok, err = pcall(opts.Callback, v)
					if not ok then
						warn("[C11K_FTAP] " .. tostring(opts.Name) .. " hatası:", err)
					end
				end
			end
			self:UpdateStats()
		end

		box.Focused:Connect(function()
			tween(stroke, 0.12, { Color = Theme.Accent, Transparency = 0 })
		end)
		box.FocusLost:Connect(function(_enterPressed)
			tween(stroke, 0.12, { Color = Theme.Border, Transparency = 0 })
			apply(box.Text, false)
		end)

		feature = self:RegisterFeature(section.Tab, "input", {
			Name = opts.Name,
			Desc = opts.Desc or "",
			Flag = opts.Flag,
			Default = state.value,
		}, function(v, silent)
			apply(v, silent == true)
		end)
		feature.Default = state.value
		feature.value = state.value
		feature.Row = row
		return feature
	end

	function self:AddButton(section, opts)
		table.insert(self.ActionButtons, { Name = opts.Name, Callback = opts.Callback })
		local btn = new("TextButton", {
			Name = "Button_" .. tostring(opts.Name),
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = opts.Accent and Theme.Accent or Theme.Bg2,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = opts.Name or "Button",
			Font = FONT_BOLD,
			TextSize = 12,
			TextColor3 = opts.Accent and Theme.Text or (opts.Color or Theme.Text),
			Parent = section.Content,
		})
		addCorner(btn, 8)
		local stroke = addStroke(btn, opts.Accent and Theme.Accent or Theme.Border, 1, opts.Accent and 0 or 0.1)
		local baseBg = opts.Accent and Theme.Accent or Theme.Bg2
		local hoverBg = opts.Accent and Theme.Accent2 or Theme.Card
		btn.MouseEnter:Connect(function()
			tween(btn, 0.12, { BackgroundColor3 = hoverBg })
		end)
		btn.MouseLeave:Connect(function()
			tween(btn, 0.12, { BackgroundColor3 = baseBg })
		end)
		btn.MouseButton1Click:Connect(function()
			tween(btn, 0.06, { BackgroundColor3 = Theme.Accent2 })
			task.delay(0.08, function()
				if btn and btn.Parent then
					tween(btn, 0.16, { BackgroundColor3 = hoverBg })
				end
			end)
			if opts.Callback then
				local ok, err = pcall(opts.Callback)
				if not ok then
					warn("[C11K_FTAP] " .. tostring(opts.Name) .. " hatası:", err)
					UI:Notify("Hata", tostring(opts.Name) .. ": " .. tostring(err), 5, Theme.Danger)
				end
			end
		end)
		return btn
	end

	local searchOverlay = new("Frame", {
		Name = "SearchOverlay",
		Position = UDim2.new(0, 14, 0, 10),
		Size = UDim2.new(0, WINDOW_W - SIDEBAR_W - 28, 0, 360),
		BackgroundColor3 = Theme.Bg2,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 200,
		Parent = content,
	})
	addCorner(searchOverlay, 12)
	addStroke(searchOverlay, Theme.Accent2, 1, 0)
	local searchBox = new("TextBox", {
		Name = "SearchBox",
		BackgroundColor3 = Theme.Card,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 0, 12),
		Size = UDim2.new(1, -24, 0, 38),
		Font = FONT_MED,
		TextSize = 13,
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.SubText,
		PlaceholderText = "Özellik ara... (isim, açıklama, flag)",
		Text = "",
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = searchOverlay,
	})
	addCorner(searchBox, 8)
	addStroke(searchBox, Theme.Border, 1, 0)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, { searchBox })

	local searchResults = new("ScrollingFrame", {
		Name = "Results",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 58),
		Size = UDim2.new(1, -24, 1, -70),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = searchOverlay,
	})
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, { searchResults })

	local function clearResults()
		for _, c in ipairs(searchResults:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("TextLabel") then
				c:Destroy()
			end
		end
	end

	local function selectResult(f)
		if f and f.Tab and self.TabByName[f.Tab] then
			self:SelectTab(self.TabByName[f.Tab])
			if f.Row and f.Row.Parent then
				local page = self.TabByName[f.Tab].Page
				task.defer(function()
					local relY = f.Row.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y
					page.CanvasPosition = Vector2.new(0, math.max(0, relY - 100))
					local rowStroke = f.Row:FindFirstChildOfClass("UIStroke")
					if not rowStroke then
						rowStroke = addStroke(f.Row, Theme.Accent, 1, 0)
					end
					rowStroke.Color = Theme.Accent
					rowStroke.Transparency = 0
					tween(rowStroke, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end)
			end
		end
		searchOverlay.Visible = false
		searchBox.Text = ""
	end

	local searchResultFeatures = {}
	local function refreshResults()
		clearResults()
		searchResultFeatures = {}
		local q = string.lower(searchBox.Text or "")
		q = string.gsub(q, "^%s+", "")
		q = string.gsub(q, "%s+$", "")
		if q == "" then
			local hint = new("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 30),
				Font = FONT,
				TextSize = 12,
				TextColor3 = Theme.SubText,
				Text = "Aramak için yazın. Örnek: antigrab, gucci, fly, esp",
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = searchResults,
			})
			return
		end
		local count = 0
		for _, f in ipairs(self.FeatureOrder) do
			local hay = string.lower((f.Name or "") .. " " .. (f.Desc or "") .. " " .. (f.Tab or "") .. " " .. (f.Flag or ""))
			if string.find(hay, q, 1, true) then
				count += 1
				if count <= 40 then
					table.insert(searchResultFeatures, f)
					local resBtn = new("TextButton", {
						Size = UDim2.new(1, 0, 0, 34),
						BackgroundColor3 = Theme.Card,
						BackgroundTransparency = 0.25,
						BorderSizePixel = 0,
						AutoButtonColor = false,
						Text = "",
						Parent = searchResults,
					})
					addCorner(resBtn, 6)
					new("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 10, 0, 0),
						Size = UDim2.new(1, -100, 1, 0),
						Font = FONT_MED,
						TextSize = 12,
						TextColor3 = Theme.Text,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Text = f.Name,
						Parent = resBtn,
					})
					new("TextLabel", {
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -10, 0, 0),
						Size = UDim2.new(0, 80, 1, 0),
						Font = FONT,
						TextSize = 11,
						TextColor3 = Theme.Accent,
						TextXAlignment = Enum.TextXAlignment.Right,
						Text = f.Tab,
						Parent = resBtn,
					})
					resBtn.MouseEnter:Connect(function()
						tween(resBtn, 0.1, { BackgroundColor3 = Theme.CardHover, BackgroundTransparency = 0 })
					end)
					resBtn.MouseLeave:Connect(function()
						tween(resBtn, 0.1, { BackgroundColor3 = Theme.Card, BackgroundTransparency = 0.25 })
					end)
					resBtn.MouseButton1Click:Connect(function()
						selectResult(f)
					end)
				end
			end
		end
		if count == 0 then
			new("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 30),
				Font = FONT,
				TextSize = 12,
				TextColor3 = Theme.SubText,
				Text = "Sonuç bulunamadı.",
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = searchResults,
			})
		elseif count > 40 then
			new("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 26),
				Font = FONT,
				TextSize = 11,
				TextColor3 = Theme.SubText,
				Text = "Toplam " .. tostring(count) .. " sonuç; ilk 40 gösteriliyor.",
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = searchResults,
			})
		end
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(refreshResults)
	searchBtn.MouseButton1Click:Connect(function()
		searchOverlay.Visible = not searchOverlay.Visible
		if searchOverlay.Visible then
			searchBox.Text = ""
			refreshResults()
			task.defer(function()
				searchBox:CaptureFocus()
			end)
		end
	end)
	searchBox.FocusLost:Connect(function(enterPressed)
		if enterPressed and searchResultFeatures[1] then
			selectResult(searchResultFeatures[1])
		end
	end)

	function self:SetDpiScale(scale)
		self.DpiScale = math.clamp(tonumber(scale) or 1, 0.6, 1.4)
		if not self.IsMinimized then
			uiScale.Scale = self.DpiScale * (self.CurrentFit or 1)
		end
	end

	function self:CenterWindow()
		main.Position = UDim2.new(0.5, 0, 0.5, 0)
	end

	function self:Unload()
		for flag, f in pairs(self.Features) do
			if f.Kind == "toggle" and f.value == true then
				pcall(function()
					f.setter(false, false)
				end)
			end
		end
		State.unloaded = true
		disconnectAll(State.trackedConnections)
		if gui and gui.Parent then
			gui:Destroy()
		end
	end

	return self
end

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

local TkState = {
	conn = nil,
	parts = {},
	partSet = {},
	lastScan = 0,
	spawnedParts = {},
	frozen = {},
	frozenBase = {},
	freezeMainPart = nil,
	freezeAutoRecoverTask = nil,
	freezeRotateConn = nil,
	freezeAngle = 0,
	freezeBlobmanTask = nil,
	freezeBlobmanSaved = {},
	controlTask = nil,
	controlTarget = nil,
	controlBP = nil,
	controlBG = nil,
	highlightFrozen = false,
}

local function tkShapeOffset(style, index, total, elapsed, speed, radius, height, treeHeight)
	local frac = (total > 0) and (index / total) or 0
	local a = frac * math.pi * 2 + elapsed * speed
	if style == "Square" then
		local p = frac * 4
		local side = math.floor(p)
		local f = p - side
		local x, z
		if side == 0 then
			x, z = -1 + f * 2, -1
		elseif side == 1 then
			x, z = 1, -1 + f * 2
		elseif side == 2 then
			x, z = 1 - f * 2, 1
		else
			x, z = -1, 1 - f * 2
		end
		return Vector3.new(x * radius, height, z * radius)
	elseif style == "Heart" then
		local x = 16 * math.sin(a) ^ 3
		local y = 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)
		local sc = radius / 16
		return Vector3.new(x * sc, height + math.sin(elapsed * 2) * 0.5, -y * sc)
	elseif style == "Infinity" then
		local d = 1 + math.sin(a) ^ 2
		return Vector3.new(radius * math.cos(a) / d, height + math.sin(elapsed * 2 + index) * 0.3, radius * math.sin(a) * math.cos(a) / d)
	elseif style == "Tornado" then
		local y = (frac * 2 - 1) * height
		local rr = radius * (0.25 + 0.75 * (1 - math.abs(frac * 2 - 1)))
		return Vector3.new(math.cos(a * 2) * rr, y + height, math.sin(a * 2) * rr)
	elseif style == "Christmas Tree" then
		local th = treeHeight or height
		local y = frac * th
		local rr = radius * (1 - frac) * 0.8 + 0.5
		return Vector3.new(math.cos(a * 3) * rr, y, math.sin(a * 3) * rr)
	elseif style == "Wings" then
		local side = (index % 2 == 0) and 1 or -1
		local wing = math.abs(math.sin(a))
		return Vector3.new(side * (1 + wing) * radius * 0.6, height + math.sin(a * 2) * height * 0.25, math.cos(a) * radius * 0.5)
	elseif style == "Circle Up Down" then
		return Vector3.new(math.cos(a) * radius, height + math.sin(elapsed * 2 + frac * math.pi * 2) * height * 0.35, math.sin(a) * radius)
	end
	return Vector3.new(math.cos(a) * radius, height, math.sin(a) * radius)
end

local function tkDestroyMovers(part)
	if not part then
		return
	end
	local bp = part:FindFirstChild("C11K_TK_BP")
	if bp then
		bp:Destroy()
	end
	local bg = part:FindFirstChild("C11K_TK_BG")
	if bg then
		bg:Destroy()
	end
end

local function tkCleanup()
	if TkState.conn then
		TkState.conn:Disconnect()
		TkState.conn = nil
	end
	for part in pairs(TkState.parts) do
		if part and part.Parent then
			tkDestroyMovers(part)
		end
	end
	TkState.parts = {}
	TkState.partSet = {}
end

local function tkCollectParts(maxCount)
	local hrp = getHRP()
	if not hrp then
		return
	end
	local count = 0
	local newList = {}
	local toysFolder = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	if toysFolder then
		for _, model in ipairs(toysFolder:GetChildren()) do
			if count >= maxCount then
				break
			end
			if model:IsA("Model") or model:IsA("BasePart") then
				for _, part in ipairs(model:GetDescendants()) do
					if count >= maxCount then
						break
					end
					if part:IsA("BasePart") and part.Parent and not part.Anchored and part.Name ~= "HumanoidRootPart" then
						count += 1
						newList[count] = part
					end
				end
			end
		end
	end
	if count < maxCount then
		local grabParts = workspace:FindFirstChild("GrabParts")
		local grabPart = grabParts and grabParts:FindFirstChild("GrabPart")
		local weld = grabPart and (grabPart:FindFirstChild("WeldConstraint") or grabPart:FindFirstChild("Weld"))
		local target = weld and weld.Part1
		if target and target:IsA("BasePart") and not target:IsDescendantOf(LocalPlayer.Character) then
			count += 1
			newList[count] = target
		end
	end
	for _, part in ipairs(newList) do
		if not TkState.partSet[part] then
			fireRemote(Remotes.SetNetworkOwner, part, hrp.CFrame)
		end
	end
	for part in pairs(TkState.parts) do
		if not table.find(newList, part) then
			tkDestroyMovers(part)
		end
	end
	TkState.parts = {}
	TkState.partSet = {}
	for i, part in ipairs(newList) do
		TkState.parts[part] = i
		TkState.partSet[part] = true
	end
end

local function tkTick()
	if State.unloaded then
		return
	end
	local hrp = getHRP()
	if not hrp then
		return
	end
	local now = os.clock()
	local maxObjects = tonumber(UI:GetFeatureValue("TkMaxObjects")) or 15
	if now - TkState.lastScan > 0.5 then
		TkState.lastScan = now
		tkCollectParts(maxObjects)
	end
	local style = UI:GetFeatureValue("TkStyle") or "Circle"
	local radius = tonumber(UI:GetFeatureValue("TkRadius")) or 20
	local height = tonumber(UI:GetFeatureValue("TkHeight")) or 5
	local speed = tonumber(UI:GetFeatureValue("TkSpeed")) or 2
	local treeHeight = tonumber(UI:GetFeatureValue("TkTreeHeight")) or 20
	local rotX = tonumber(UI:GetFeatureValue("TkRotX")) or 0
	local rotY = tonumber(UI:GetFeatureValue("TkRotY")) or 0
	local rotZ = tonumber(UI:GetFeatureValue("TkRotZ")) or 0
	local rotCF = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))
	local lookAtMe = UI:GetFeatureValue("TkLookAtMe") ~= false
	local crazy = UI:GetFeatureValue("TkCrazyRadius") == true
	local elapsed = os.clock()
	local total = 0
	for _ in pairs(TkState.partSet) do
		total += 1
	end
	local idx = 0
	for part in pairs(TkState.parts) do
		idx += 1
		if part.Parent and not part.Anchored then
			local offset = tkShapeOffset(style, idx, total, elapsed, speed, radius, height, treeHeight)
			if crazy then
				offset = Vector3.new(offset.X * (0.5 + math.random() * 1.2), offset.Y, offset.Z * (0.5 + math.random() * 1.2))
			end
			local worldPos = hrp.CFrame:PointToWorldSpace(offset)
			local bp = part:FindFirstChild("C11K_TK_BP")
			if not bp then
				bp = Instance.new("BodyPosition")
				bp.Name = "C11K_TK_BP"
				bp.MaxForce = Vector3.new(1e7, 1e7, 1e7)
				bp.P = 50000
				bp.D = 1500
				bp.Parent = part
			end
			bp.Position = worldPos
			local bg = part:FindFirstChild("C11K_TK_BG")
			if not bg then
				bg = Instance.new("BodyGyro")
				bg.Name = "C11K_TK_BG"
				bg.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
				bg.P = 50000
				bg.Parent = part
			end
			if lookAtMe then
				bg.CFrame = CFrame.lookAt(worldPos, hrp.Position) * rotCF
			else
				bg.CFrame = CFrame.new(worldPos) * rotCF
			end
			if idx % 8 == 0 then
				fireRemote(Remotes.SetNetworkOwner, part, hrp.CFrame)
			end
		else
			tkDestroyMovers(part)
		end
	end
end

local tkSec = UI:CreateSection(Tabs.Telekinesis, "Telekinesis", "Spawn edilmiş toy'ları ve tutulan nesneyi şekillerde döndürür")
UI:AddToggle(tkSec, {
	Name = "Telekinesis",
	Desc = "SpawnedInToys içindeki hareketli parçaları seçilen şekilde konumlandırır",
	Flag = "Telekinesis",
	Default = false,
	Callback = function(v)
		if v then
			TkState.lastScan = 0
			if TkState.conn then
				TkState.conn:Disconnect()
			end
			TkState.conn = RunService.Heartbeat:Connect(tkTick)
		else
			tkCleanup()
		end
	end,
})
UI:AddDropdown(tkSec, {
	Name = "Şekil",
	Flag = "TkStyle",
	Options = { "Circle", "Circle Up Down", "Square", "Heart", "Tornado", "Infinity", "Christmas Tree", "Wings" },
	Default = "Circle",
})
UI:AddSlider(tkSec, {
	Name = "Yarıçap",
	Flag = "TkRadius",
	Min = 5,
	Max = 60,
	Default = 20,
})
UI:AddSlider(tkSec, {
	Name = "Yükseklik",
	Flag = "TkHeight",
	Min = 0,
	Max = 40,
	Default = 5,
})
UI:AddSlider(tkSec, {
	Name = "Hız",
	Flag = "TkSpeed",
	Min = 0.5,
	Max = 10,
	Default = 2,
	Step = 0.5,
})
UI:AddSlider(tkSec, {
	Name = "Maksimum Nesne",
	Flag = "TkMaxObjects",
	Min = 1,
	Max = 50,
	Default = 15,
})
UI:AddSlider(tkSec, {
	Name = "Ağaç Yüksekliği (Christmas Tree)",
	Flag = "TkTreeHeight",
	Min = 1,
	Max = 100,
	Default = 20,
})
UI:AddSlider(tkSec, {
	Name = "Dönüş X (Derece)",
	Flag = "TkRotX",
	Min = -180,
	Max = 180,
	Default = 0,
})
UI:AddSlider(tkSec, {
	Name = "Dönüş Y (Derece)",
	Flag = "TkRotY",
	Min = -180,
	Max = 180,
	Default = 0,
})
UI:AddSlider(tkSec, {
	Name = "Dönüş Z (Derece)",
	Flag = "TkRotZ",
	Min = -180,
	Max = 180,
	Default = 0,
})
UI:AddToggle(tkSec, {
	Name = "Bana Bak (Look At Me)",
	Desc = "Nesneleri karakterine doğru döndürür",
	Flag = "TkLookAtMe",
	Default = true,
})
UI:AddToggle(tkSec, {
	Name = "Crazy Radius",
	Desc = "Nesnelerin yarıçapına sürekli rastgele sapma ekler",
	Flag = "TkCrazyRadius",
	Default = false,
})

local freezeSec = UI:CreateSection(Tabs.Telekinesis, "Freeze Objects", "Yakındaki nesneleri dondurma")
UI:AddButton(freezeSec, {
	Name = "En Yakın Nesneyi Dondur",
	Callback = function()
		local hrp = getHRP()
		if not hrp then
			return
		end
		local best, bestDist = nil, 30
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Parent and not obj.Anchored and not obj:IsDescendantOf(LocalPlayer.Character) then
				if obj.Name ~= "Baseplate" and obj.Name ~= "Terrain" then
					local d = (obj.Position - hrp.Position).Magnitude
					if d < bestDist then
						best, bestDist = obj, d
					end
				end
			end
		end
		if best then
			best.Anchored = true
			best.AssemblyLinearVelocity = Vector3.zero
			best.AssemblyAngularVelocity = Vector3.zero
			TkState.frozenBase[best] = best.CFrame
			if not table.find(TkState.frozen, best) then
				table.insert(TkState.frozen, best)
			end
			if UI:GetFeatureValue("FreezeHighlight") ~= false then
				local hl = best:FindFirstChild("C11K_FreezeHL") or Instance.new("Highlight")
				hl.Name = "C11K_FreezeHL"
				hl.Adornee = best
				hl.FillColor = Theme.Accent
				hl.FillTransparency = 0.6
				hl.OutlineColor = Theme.Text
				hl.Parent = best
			end
			UI:Notify("C11K_FTAP", "Donduruldu: " .. best.Name, 2)
		else
			UI:Notify("C11K_FTAP", "30 stud içinde dondurulabilir nesne bulunamadı.", 2, Theme.Warning)
		end
	end,
})
UI:AddButton(freezeSec, {
	Name = "Dondurulmuş Nesneleri Bırak",
	Callback = function()
		for _, part in ipairs(TkState.frozen) do
			if part and part.Parent then
				part.Anchored = false
				local hl = part:FindFirstChild("C11K_FreezeHL")
				if hl then
					hl:Destroy()
				end
			end
		end
		TkState.frozen = {}
		TkState.frozenBase = {}
		TkState.freezeMainPart = nil
		UI:Notify("C11K_FTAP", "Dondurulmuş nesneler serbest bırakıldı.", 2)
	end,
})
UI:AddToggle(freezeSec, {
	Name = "Dondurulanları Highlight'la",
	Desc = "Dondurulmuş nesneleri vurgular",
	Flag = "FreezeHighlight",
	Default = true,
})

do
	local function findGrabbedPart()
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

	local function freezePart(part, announce)
		if not part or not part:IsA("BasePart") or not part.Parent then
			return false
		end
		if not TkState.frozenBase[part] then
			TkState.frozenBase[part] = part.CFrame
		end
		pcall(function()
			part.Anchored = true
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end)
		if not table.find(TkState.frozen, part) then
			table.insert(TkState.frozen, part)
		end
		if UI:GetFeatureValue("FreezeHighlight") ~= false then
			local hl = part:FindFirstChild("C11K_FreezeHL")
			if not hl then
				hl = Instance.new("Highlight")
				hl.Name = "C11K_FreezeHL"
				hl.Adornee = part
				hl.FillColor = Theme.Accent
				hl.FillTransparency = 0.6
				hl.OutlineColor = Theme.Text
				hl.Parent = part
			end
		end
		if announce then
			UI:Notify("C11K_FTAP", "Donduruldu: " .. tostring(part.Name), 2)
		end
		return true
	end

	local function unfreezePart(part)
		if part and part.Parent then
			pcall(function()
				part.Anchored = false
			end)
			local hl = part:FindFirstChild("C11K_FreezeHL")
			if hl then
				hl:Destroy()
			end
		end
		TkState.frozenBase[part] = nil
	end

	local function clearAllFrozen()
		for _, part in ipairs(TkState.frozen) do
			unfreezePart(part)
		end
		for part in pairs(TkState.frozenBase) do
			unfreezePart(part)
		end
		TkState.frozen = {}
		TkState.frozenBase = {}
		TkState.freezeMainPart = nil
		TkState.freezeAngle = 0
	end

	UI:AddButton(freezeSec, {
		Name = "Tutulan Nesneyi Dondur (Freeze Hold Object)",
		Accent = true,
		Callback = function()
			local part = findGrabbedPart()
			if freezePart(part, true) then
				TkState.freezeMainPart = part
			else
				UI:Notify("C11K_FTAP", "Tutulan bir nesne bulunamadı.", 2, Theme.Warning)
			end
		end,
	})
	UI:AddButton(freezeSec, {
		Name = "Ana Parçayı Seç (Set Main Part)",
		Callback = function()
			local part = findGrabbedPart()
			if not part or not part.Parent then
				part = TkState.frozen[1]
			end
			if not part and TkState.frozen[1] then
				part = TkState.frozen[1]
			end
			if part and part.Parent then
				freezePart(part, false)
				TkState.freezeMainPart = part
				UI:Notify("C11K_FTAP", "Ana parça: " .. tostring(part.Name), 2, Theme.Success)
			else
				UI:Notify("C11K_FTAP", "Ana parça için tutulan/dondurulmuş nesne yok.", 2, Theme.Warning)
			end
		end,
	})
	UI:AddButton(freezeSec, {
		Name = "Ana Parçayı Sıfırla (Reset Main Part)",
		Callback = function()
			TkState.freezeMainPart = nil
			UI:Notify("C11K_FTAP", "Ana parça sıfırlandı.", 1.5)
		end,
	})
	UI:AddButton(freezeSec, {
		Name = "Tüm Dondurmaları Sıfırla (Reset Freeze Grabs)",
		Callback = function()
			clearAllFrozen()
			UI:Notify("C11K_FTAP", "Tüm dondurmalar sıfırlandı.", 2)
		end,
	})
	UI:AddToggle(freezeSec, {
		Name = "Auto Recover (Donmayı Koru)",
		Desc = "Dondurulmuş nesneler 6 stud'dan fazla sürüklenirse eski konumuna geri çeker",
		Flag = "FreezeAutoRecover",
		Default = false,
		Callback = function(v)
			if not v and TkState.freezeAutoRecoverTask then
				TkState.freezeAutoRecoverTask.active = false
				TkState.freezeAutoRecoverTask = nil
				return
			end
			if v then
				if TkState.freezeAutoRecoverTask then
					TkState.freezeAutoRecoverTask.active = false
				end
				local token = { active = true }
				TkState.freezeAutoRecoverTask = token
				task.spawn(function()
					while token.active and UI:GetFeatureValue("FreezeAutoRecover") and not State.unloaded do
						if not UI:GetFeatureValue("FreezeRotate") then
							local mainPart = TkState.freezeMainPart
							for part, base in pairs(TkState.frozenBase) do
								if part and part.Parent then
									local dist = (part.Position - base.Position).Magnitude
									if dist > 6 then
										pcall(function()
											if UI:GetFeatureValue("FreezeLookAtMain") ~= false and mainPart and mainPart.Parent and part ~= mainPart then
												part.CFrame = CFrame.lookAt(base.Position, mainPart.Position)
											else
												part.CFrame = base
											end
											part.AssemblyLinearVelocity = Vector3.zero
											part.AssemblyAngularVelocity = Vector3.zero
										end)
									end
								end
							end
						end
						task.wait(0.2)
					end
				end)
			end
		end,
	})
	UI:AddToggle(freezeSec, {
		Name = "Look At Main Part",
		Desc = "Auto Recover sırasında nesneleri ana parçaya döndürür",
		Flag = "FreezeLookAtMain",
		Default = true,
	})
	UI:AddToggle(freezeSec, {
		Name = "Rotate (Dondurulmuşları Döndür)",
		Desc = "Dondurulmuş nesneleri kendi eksenlerinde döndürür",
		Flag = "FreezeRotate",
		Default = false,
		Callback = function(v)
			if v then
				if TkState.freezeRotateConn then
					TkState.freezeRotateConn:Disconnect()
					TkState.freezeRotateConn = nil
				end
				TkState.freezeAngle = 0
				TkState.freezeRotateConn = RunService.Heartbeat:Connect(function(dt)
					if not UI:GetFeatureValue("FreezeRotate") then
						return
					end
					local speed = tonumber(UI:GetFeatureValue("FreezeRotateSpeed")) or 1
					TkState.freezeAngle += speed * dt * 0.5
					for part, base in pairs(TkState.frozenBase) do
						if part and part.Parent then
							pcall(function()
								part.CFrame = base * CFrame.Angles(0, TkState.freezeAngle, 0)
							end)
						end
					end
				end)
			else
				if TkState.freezeRotateConn then
					TkState.freezeRotateConn:Disconnect()
					TkState.freezeRotateConn = nil
				end
				for part, base in pairs(TkState.frozenBase) do
					if part and part.Parent then
						TkState.frozenBase[part] = part.CFrame
					end
				end
				TkState.freezeAngle = 0
			end
		end,
	})
	UI:AddSlider(freezeSec, {
		Name = "Rotate Speed",
		Flag = "FreezeRotateSpeed",
		Min = 0.1,
		Max = 10,
		Default = 1,
		Step = 0.1,
	})
	UI:AddToggle(freezeSec, {
		Name = "Freeze Blobman (Rakip)",
		Desc = "Yakındaki rakip Blobman araçlarını dondurur",
		Flag = "FreezeBlobman",
		Default = false,
		Callback = function(v)
			if not v then
				if TkState.freezeBlobmanTask then
					TkState.freezeBlobmanTask.active = false
					TkState.freezeBlobmanTask = nil
				end
				for part, anchored in pairs(TkState.freezeBlobmanSaved) do
					if part and part.Parent then
						pcall(function()
							part.Anchored = anchored
						end)
					end
				end
				TkState.freezeBlobmanSaved = {}
				return
			end
			if TkState.freezeBlobmanTask then
				TkState.freezeBlobmanTask.active = false
			end
			local token = { active = true }
			TkState.freezeBlobmanTask = token
			task.spawn(function()
				while token.active and UI:GetFeatureValue("FreezeBlobman") and not State.unloaded do
					local myHRP = getHRP()
					if myHRP then
						for _, plr in ipairs(Players:GetPlayers()) do
							if plr ~= LocalPlayer then
								local folder = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
								if folder then
									for _, model in ipairs(folder:GetChildren()) do
										if model.Name == "CreatureBlobman" then
											local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
											local ok, near = pcall(function()
												return root and (root.Position - myHRP.Position).Magnitude <= 45
											end)
											if ok and near then
												local parts = { root }
												local seat = model:FindFirstChild("VehicleSeat") or model:FindFirstChildWhichIsA("VehicleSeat", true)
												if seat then
													table.insert(parts, seat)
												end
												for _, part in ipairs(parts) do
													if part and part:IsA("BasePart") and not TkState.freezeBlobmanSaved[part] then
														TkState.freezeBlobmanSaved[part] = part.Anchored
														pcall(function()
															part.Anchored = true
														end)
													end
												end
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
		end,
	})

	local function stopControlObject()
		if TkState.controlTask then
			TkState.controlTask.active = false
			TkState.controlTask = nil
		end
		for _, key in ipairs({ "controlBP", "controlBG" }) do
			local obj = TkState[key]
			if obj and obj.Parent then
				pcall(function()
					obj:Destroy()
				end)
			end
			TkState[key] = nil
		end
		TkState.controlTarget = nil
	end

	local function findControlTarget()
		local grabbed = findGrabbedPart()
		if grabbed and grabbed:IsA("BasePart") then
			return grabbed
		end
		local mouse
		pcall(function()
			mouse = LocalPlayer:GetMouse()
		end)
		local target = mouse and mouse.Target
		local myChar = getChar()
		if target and target:IsA("BasePart") and target.Name ~= "Baseplate" and not (myChar and target:IsDescendantOf(myChar)) then
			return target
		end
		return nil
	end

	UI:AddToggle(freezeSec, {
		Name = "Control Object (Nesne Kontrolü)",
		Desc = "Tutulan nesneyi veya fareyle hedeflenen parçayı kameranın önünde hareket ettirir",
		Flag = "TkControlObject",
		Default = false,
		Callback = function(v)
			stopControlObject()
			if not v then
				return
			end
			local token = { active = true }
			TkState.controlTask = token
			task.spawn(function()
				while token.active and UI:GetFeatureValue("TkControlObject") and not State.unloaded do
					local cam = workspace.CurrentCamera
					if not cam then
						break
					end
					local target = TkState.controlTarget
					if not target or not target.Parent then
						target = findControlTarget()
						if TkState.controlTarget ~= target then
							for _, key in ipairs({ "controlBP", "controlBG" }) do
								local old = TkState[key]
								if old and old.Parent then
									old:Destroy()
								end
								TkState[key] = nil
							end
							TkState.controlTarget = target
						end
						if target then
							TkState.controlBP = Instance.new("BodyPosition")
							TkState.controlBP.Name = "C11K_TkControlBP"
							TkState.controlBP.MaxForce = Vector3.new(1e7, 1e7, 1e7)
							TkState.controlBP.P = 50000
							TkState.controlBP.D = 1500
							TkState.controlBP.Parent = target
							TkState.controlBG = Instance.new("BodyGyro")
							TkState.controlBG.Name = "C11K_TkControlBG"
							TkState.controlBG.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
							TkState.controlBG.P = 50000
							TkState.controlBG.D = 1500
							TkState.controlBG.Parent = target
						end
					end
					if target and target.Parent then
						local dist = tonumber(UI:GetFeatureValue("TkObjectDistance")) or 12
						local pos = cam.CFrame.Position + cam.CFrame.LookVector * dist
						local up = 0
						pcall(function()
							if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
								up += 1
							end
							if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
								up -= 1
							end
						end)
						if up ~= 0 then
							pos += Vector3.new(0, up * 4, 0)
						end
						fireRemote(Remotes.SetNetworkOwner, target, target.CFrame)
						if TkState.controlBP and TkState.controlBP.Parent == target then
							TkState.controlBP.Position = pos
						end
						if TkState.controlBG and TkState.controlBG.Parent == target then
							TkState.controlBG.CFrame = cam.CFrame.Rotation
						end
					end
					task.wait(0.03)
				end
				stopControlObject()
			end)
		end,
	})
	UI:AddSlider(freezeSec, {
		Name = "Kontrol Mesafesi",
		Flag = "TkObjectDistance",
		Min = 5,
		Max = 40,
		Default = 12,
	})
end

local VisState = {
	espConn = nil,
	espObjects = {},
	pcldConn = nil,
	pcldObjects = {},
	originalFov = nil,
	originalLighting = nil,
	crosshairGui = nil,
	stickyConn = nil,
	stickyObjects = {},
	blackholeConn = nil,
	blackholeObjects = {},
	timeConn = nil,
	originalTime = nil,
	espColor = Theme.Accent,
	espOutline = Theme.Text,
}

local function removeEspForPlayer(plr)
	local data = VisState.espObjects[plr]
	if data then
		if data.highlight and data.highlight.Parent then
			data.highlight:Destroy()
		end
		if data.billboard and data.billboard.Parent then
			data.billboard:Destroy()
		end
		VisState.espObjects[plr] = nil
	end
end

local function clearAllEsp()
	for plr in pairs(VisState.espObjects) do
		removeEspForPlayer(plr)
	end
	VisState.espObjects = {}
end

local function updateEsp()
	if not UI:GetFeatureValue("PlayerESP") then
		return
	end
	local localHRP = getHRP()
	local showNames = UI:GetFeatureValue("EspNames") ~= false
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == LocalPlayer then
			continue
		end
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if char and hrp then
			local data = VisState.espObjects[plr]
			if not data or (data.highlight and data.highlight.Parent ~= char) then
				removeEspForPlayer(plr)
				local hl = Instance.new("Highlight")
				hl.Name = "C11K_ESP_HL"
				hl.Adornee = char
				hl.FillColor = VisState.espColor or Theme.Accent
				hl.OutlineColor = VisState.espOutline or Theme.Text
				hl.FillTransparency = 0.72
				hl.OutlineTransparency = 0
				hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				hl.Parent = char

				local bb = Instance.new("BillboardGui")
				bb.Name = "C11K_ESP_Label"
				bb.Adornee = hrp
				bb.Size = UDim2.new(0, 220, 0, 40)
				bb.StudsOffset = Vector3.new(0, 3.2, 0)
				bb.AlwaysOnTop = true
				bb.Parent = hrp
				local label = Instance.new("TextLabel")
				label.Name = "Text"
				label.BackgroundTransparency = 1
				label.Size = UDim2.new(1, 0, 1, 0)
				label.Font = FONT_BOLD
				label.TextSize = 14
				label.TextColor3 = VisState.espOutline or Color3.fromRGB(255, 255, 255)
				label.TextStrokeTransparency = 0
				label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
				label.TextScaled = true
				label.Text = plr.DisplayName
				label.Parent = bb
				data = { highlight = hl, billboard = bb, label = label }
				VisState.espObjects[plr] = data
			end
			if data then
				data.highlight.Adornee = char
				if showNames then
					local dist = localHRP and math.floor((hrp.Position - localHRP.Position).Magnitude) or 0
					data.label.Text = string.format("%s  [%d studs]", plr.DisplayName, dist)
				else
					data.label.Text = ""
				end
			end
		else
			removeEspForPlayer(plr)
		end
	end
	for plr in pairs(VisState.espObjects) do
		if not plr.Parent then
			removeEspForPlayer(plr)
		end
	end
end

local function clearPcldEsp()
	for obj, box in pairs(VisState.pcldObjects) do
		if box and box.Parent then
			box:Destroy()
		end
	end
	VisState.pcldObjects = {}
end

local function addPcldBox(obj)
	if not obj or not obj.Parent or VisState.pcldObjects[obj] then
		return
	end
	if obj:IsA("BasePart") and (string.lower(obj.Name) == "playercharacterlocationdetector" or string.lower(obj.Name) == "partesp") then
		local box = Instance.new("BoxHandleAdornment")
		box.Name = "C11K_PCLD_Box"
		box.Adornee = obj
		box.Size = obj.Size
		box.Color3 = Theme.Accent
		box.Transparency = 0.45
		box.AlwaysOnTop = true
		box.ZIndex = 5
		box.Parent = game:GetService("CoreGui")
		VisState.pcldObjects[obj] = box
		obj.AncestryChanged:Connect(function(_, parent)
			if not parent and VisState.pcldObjects[obj] then
				if VisState.pcldObjects[obj] then
					VisState.pcldObjects[obj]:Destroy()
				end
				VisState.pcldObjects[obj] = nil
			end
		end)
	end
end

local visSec = UI:CreateSection(Tabs.Visuals, "ESP / Görsel", "Oyuncu ve PCLD kutuları, FOV, üçüncü şahıs, tam parlaklık, nişangâh")
UI:AddToggle(visSec, {
	Name = "Player ESP",
	Desc = "Oyuncuları Highlight ve isim/mesafe etiketiyle gösterir",
	Flag = "PlayerESP",
	Default = false,
	Callback = function(v)
		if v then
			if not VisState.espConn then
				local lastEsp = 0
				VisState.espConn = RunService.Heartbeat:Connect(function()
					local now = os.clock()
					if now - lastEsp < 0.1 then
						return
					end
					lastEsp = now
					updateEsp()
				end)
			end
			updateEsp()
		else
			if VisState.espConn then
				VisState.espConn:Disconnect()
				VisState.espConn = nil
			end
			clearAllEsp()
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "ESP İsimleri Göster",
	Flag = "EspNames",
	Default = true,
})
UI:AddToggle(visSec, {
	Name = "PCLD ESP",
	Desc = "PlayerCharacterLocationDetector / partesp parçalarını kutu ile gösterir",
	Flag = "PcldESP",
	Default = false,
	Callback = function(v)
		if not v and VisState.pcldConn then
			VisState.pcldConn:Disconnect()
			VisState.pcldConn = nil
			clearPcldEsp()
			return
		end
		if v then
			for _, obj in ipairs(workspace:GetDescendants()) do
				addPcldBox(obj)
			end
			if VisState.pcldConn then
				VisState.pcldConn:Disconnect()
			end
			VisState.pcldConn = workspace.DescendantAdded:Connect(function(obj)
				if UI:GetFeatureValue("PcldESP") then
					addPcldBox(obj)
				end
			end)
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "FOV Ayarı",
	Flag = "FovEnabled",
	Default = false,
	Callback = function(v)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if v then
			if not VisState.originalFov then
				VisState.originalFov = cam.FieldOfView
			end
			cam.FieldOfView = tonumber(UI:GetFeatureValue("FOVValue")) or 90
		else
			cam.FieldOfView = VisState.originalFov or 70
			VisState.originalFov = nil
		end
	end,
})
UI:AddSlider(visSec, {
	Name = "FOV Değeri",
	Flag = "FOVValue",
	Min = 40,
	Max = 120,
	Default = 90,
	Callback = function(v)
		if UI:GetFeatureValue("FovEnabled") then
			local cam = workspace.CurrentCamera
			if cam then
				cam.FieldOfView = v
			end
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Üçüncü Şahıs",
	Flag = "ThirdPerson",
	Default = false,
	Callback = function(v)
		if v then
			LocalPlayer.CameraMode = Enum.CameraMode.Classic
			LocalPlayer.CameraMaxZoomDistance = 16456456546
			LocalPlayer.CameraMinZoomDistance = 0.5
		else
			LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
			LocalPlayer.CameraMaxZoomDistance = 0
			LocalPlayer.CameraMinZoomDistance = 0
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Fullbright",
	Flag = "Fullbright",
	Default = false,
	Callback = function(v)
		if v then
			if not VisState.originalLighting then
				VisState.originalLighting = {
					Brightness = Lighting.Brightness,
					GlobalShadows = Lighting.GlobalShadows,
					OutdoorAmbient = Lighting.OutdoorAmbient,
					Ambient = Lighting.Ambient,
					ClockTime = Lighting.ClockTime,
				}
			end
			Lighting.Brightness = 3
			Lighting.GlobalShadows = false
			Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
			Lighting.Ambient = Color3.fromRGB(180, 180, 180)
			Lighting.ClockTime = 12
		elseif VisState.originalLighting then
			Lighting.Brightness = VisState.originalLighting.Brightness
			Lighting.GlobalShadows = VisState.originalLighting.GlobalShadows
			Lighting.OutdoorAmbient = VisState.originalLighting.OutdoorAmbient
			Lighting.Ambient = VisState.originalLighting.Ambient
			Lighting.ClockTime = VisState.originalLighting.ClockTime
			VisState.originalLighting = nil
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Özel Nişangâh",
	Flag = "CustomCrosshair",
	Default = false,
	Callback = function(v)
		if v then
			if VisState.crosshairGui then
				VisState.crosshairGui:Destroy()
			end
			local gui = Instance.new("ScreenGui")
			gui.Name = "C11K_Crosshair"
			gui.IgnoreGuiInset = true
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 99998
			gui.Parent = getGuiParent()
			local dot = Instance.new("Frame")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.new(0.5, 0, 0.5, 0)
			dot.Size = UDim2.new(0, 4, 0, 4)
			dot.BackgroundColor3 = Theme.Accent
			dot.BorderSizePixel = 0
			dot.Parent = gui
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
			local hL = Instance.new("Frame")
			hL.AnchorPoint = Vector2.new(1, 0.5)
			hL.Position = UDim2.new(0.5, -6, 0.5, 0)
			hL.Size = UDim2.new(0, 8, 0, 2)
			hL.BackgroundColor3 = Theme.Text
			hL.BorderSizePixel = 0
			hL.Parent = gui
			local hR = hL:Clone()
			hR.AnchorPoint = Vector2.new(0, 0.5)
			hR.Position = UDim2.new(0.5, 6, 0.5, 0)
			hR.Parent = gui
			local vT = Instance.new("Frame")
			vT.AnchorPoint = Vector2.new(0.5, 1)
			vT.Position = UDim2.new(0.5, 0, 0.5, -6)
			vT.Size = UDim2.new(0, 2, 0, 8)
			vT.BackgroundColor3 = Theme.Text
			vT.BorderSizePixel = 0
			vT.Parent = gui
			local vB = vT:Clone()
			vB.AnchorPoint = Vector2.new(0.5, 0)
			vB.Position = UDim2.new(0.5, 0, 0.5, 6)
			vB.Parent = gui
			VisState.crosshairGui = gui
		elseif VisState.crosshairGui then
			VisState.crosshairGui:Destroy()
			VisState.crosshairGui = nil
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Sticky ESP",
	Desc = "Envanterindeki StickyPart'lı toy'ları Highlight ile gösterir",
	Flag = "StickyESP",
	Default = false,
	Callback = function(v)
		if not v and VisState.stickyConn then
			VisState.stickyConn:Disconnect()
			VisState.stickyConn = nil
		end
		for model, hl in pairs(VisState.stickyObjects) do
			if hl and hl.Parent then
				hl:Destroy()
			end
		end
		VisState.stickyObjects = {}
		if v then
			local function refresh()
				local toys = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
				if toys then
					for _, model in ipairs(toys:GetChildren()) do
						local sticky = model:FindFirstChild("StickyPart", true)
						if sticky then
							if not VisState.stickyObjects[model] then
								local hl = Instance.new("Highlight")
								hl.Name = "C11K_StickyHL"
								hl.Adornee = model
								hl.OutlineColor = Theme.Text
								hl.FillTransparency = 0.5
								hl.Parent = model
								VisState.stickyObjects[model] = hl
							end
							local hl = VisState.stickyObjects[model]
							local weld = sticky:FindFirstChild("StickyWeld")
							local attached = weld and weld:FindFirstChild("Part1") ~= nil
							hl.FillColor = attached and Color3.fromRGB(192, 173, 0) or Color3.fromRGB(0, 194, 0)
						end
					end
				end
				for model, hl in pairs(VisState.stickyObjects) do
					if not model.Parent then
						hl:Destroy()
						VisState.stickyObjects[model] = nil
					end
				end
			end
			refresh()
			VisState.stickyConn = RunService.Heartbeat:Connect(function()
				refresh()
			end)
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Blackhole ESP",
	Desc = "BlackHoleKick nesnelerini Highlight ile gösterir",
	Flag = "BlackholeESP",
	Default = false,
	Callback = function(v)
		if not v and VisState.blackholeConn then
			VisState.blackholeConn:Disconnect()
			VisState.blackholeConn = nil
		end
		for obj, hl in pairs(VisState.blackholeObjects) do
			if hl and hl.Parent then
				hl:Destroy()
			end
		end
		VisState.blackholeObjects = {}
		if v then
			local function refresh()
				for _, obj in ipairs(workspace:GetChildren()) do
					if obj.Name == "BlackHoleKick" and not VisState.blackholeObjects[obj] then
						local hl = Instance.new("Highlight")
						hl.Name = "C11K_BHEsp"
						hl.Adornee = obj
						hl.FillColor = Theme.Accent
						hl.OutlineColor = Theme.Text
						hl.FillTransparency = 0.5
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Parent = obj
						VisState.blackholeObjects[obj] = hl
					end
				end
				for obj, hl in pairs(VisState.blackholeObjects) do
					if not obj.Parent then
						hl:Destroy()
						VisState.blackholeObjects[obj] = nil
					end
				end
			end
			refresh()
			VisState.blackholeConn = RunService.Heartbeat:Connect(function()
				refresh()
			end)
		end
	end,
})
UI:AddToggle(visSec, {
	Name = "Gün Saati Değiştir",
	Desc = "Lighting.ClockTime değerini ayarlar",
	Flag = "TimeChanger",
	Default = false,
	Callback = function(v)
		if v then
			if VisState.originalTime == nil then
				VisState.originalTime = Lighting.ClockTime
			end
			if VisState.timeConn then
				VisState.timeConn:Disconnect()
			end
			VisState.timeConn = RunService.Heartbeat:Connect(function()
				if UI:GetFeatureValue("TimeChanger") then
					Lighting.ClockTime = tonumber(UI:GetFeatureValue("TimeOfDay")) or 12
				end
			end)
		else
			if VisState.timeConn then
				VisState.timeConn:Disconnect()
				VisState.timeConn = nil
			end
			if VisState.originalTime then
				Lighting.ClockTime = VisState.originalTime
				VisState.originalTime = nil
			end
		end
	end,
})
UI:AddSlider(visSec, {
	Name = "Saat (0-24)",
	Flag = "TimeOfDay",
	Min = 0,
	Max = 24,
	Default = 12,
})

local VisExtra = {
	trail = nil,
	hat = nil,
	forceBackup = nil,
	charConn = nil,
}

local function applyExtraVisuals()
	local char = getChar()
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local head = char:FindFirstChild("Head")
	if UI:GetFeatureValue("PlayerTrail") and hrp and not VisExtra.trail then
		local a0 = Instance.new("Attachment")
		a0.Name = "C11K_TrailA0"
		a0.Position = Vector3.new(0, 1.2, 0)
		a0.Parent = hrp
		local a1 = Instance.new("Attachment")
		a1.Name = "C11K_TrailA1"
		a1.Position = Vector3.new(0, -1.2, 0)
		a1.Parent = hrp
		local trail = Instance.new("Trail")
		trail.Name = "C11K_Trail"
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.45
		trail.LightEmission = 0.4
		trail.Color = ColorSequence.new(Theme.Accent, Theme.Accent2)
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Parent = hrp
		VisExtra.trail = { a0 = a0, a1 = a1, trail = trail }
	end
	if not UI:GetFeatureValue("PlayerTrail") and VisExtra.trail then
		for _, o in pairs(VisExtra.trail) do
			if o and o.Parent then
				o:Destroy()
			end
		end
		VisExtra.trail = nil
	end
	if UI:GetFeatureValue("ChinaHat") and head and not VisExtra.hat then
		local hat = Instance.new("Part")
		hat.Name = "C11K_ChinaHat"
		hat.Anchored = false
		hat.CanCollide = false
		hat.CanTouch = false
		hat.CanQuery = false
		hat.Massless = true
		hat.Size = Vector3.new(1, 1, 1)
		hat.Color = Theme.Accent
		hat.Material = Enum.Material.Neon
		hat.CFrame = head.CFrame * CFrame.new(0, 1.1, 0)
		hat.Parent = char
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshId = "rbxassetid://1033714"
		mesh.Scale = Vector3.new(2.4, 1.6, 2.4)
		mesh.Parent = hat
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = hat
		weld.Parent = hat
		VisExtra.hat = hat
	end
	if not UI:GetFeatureValue("ChinaHat") and VisExtra.hat then
		if VisExtra.hat.Parent then
			VisExtra.hat:Destroy()
		end
		VisExtra.hat = nil
	end
	if UI:GetFeatureValue("ForcefieldSkin") and head and not VisExtra.forceBackup then
		VisExtra.forceBackup = {}
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				VisExtra.forceBackup[part] = { Color = part.Color, Material = part.Material }
				part.Material = Enum.Material.ForceField
				part.Color = Theme.Accent
			end
		end
	elseif not UI:GetFeatureValue("ForcefieldSkin") and VisExtra.forceBackup then
		for part, data in pairs(VisExtra.forceBackup) do
			if part and part.Parent then
				part.Color = data.Color
				part.Material = data.Material
			end
		end
		VisExtra.forceBackup = nil
	end
end

local function ensureExtraCharConn()
	if VisExtra.charConn then
		return
	end
	VisExtra.charConn = LocalPlayer.CharacterAdded:Connect(function()
		task.wait(1)
		applyExtraVisuals()
	end)
end

UI:AddToggle(visSec, {
	Name = "Player Trail",
	Desc = "HumanoidRootPart'e kırmızı tonlu iz ekler",
	Flag = "PlayerTrail",
	Default = false,
	Callback = function(v)
		if v then
			ensureExtraCharConn()
		end
		applyExtraVisuals()
	end,
})
UI:AddToggle(visSec, {
	Name = "China Hat",
	Desc = "Karakterin başına şapka ekler",
	Flag = "ChinaHat",
	Default = false,
	Callback = function(v)
		if v then
			ensureExtraCharConn()
		end
		applyExtraVisuals()
	end,
})
UI:AddToggle(visSec, {
	Name = "Forcefield Skin",
	Desc = "Karakterin tamamına ForceField görünümü uygular",
	Flag = "ForcefieldSkin",
	Default = false,
	Callback = function(v)
		if v then
			ensureExtraCharConn()
		end
		applyExtraVisuals()
	end,
})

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

local ConfigService = {
	cached = {},
}

local function hasFileSystem()
	return type(writefile) == "function" and type(readfile) == "function" and type(isfolder) == "function" and type(makefolder) == "function"
end

function ConfigService:ensureFolder()
	if not hasFileSystem() then
		return false
	end
	pcall(function()
		if not isfolder("C11K_FTAP") then
			makefolder("C11K_FTAP")
		end
		if not isfolder("C11K_FTAP/configs") then
			makefolder("C11K_FTAP/configs")
		end
	end)
	return true
end

function ConfigService:path(name)
	return CONFIG_FOLDER .. "/" .. tostring(name) .. ".json"
end

function ConfigService:listProfiles()
	local out = {}
	if not hasFileSystem() then
		return out
	end
	self:ensureFolder()
	local ok, files = pcall(function()
		return listfiles(CONFIG_FOLDER)
	end)
	if ok and type(files) == "table" then
		for _, path in ipairs(files) do
			local name = tostring(path):match("([^/\\]+)%.json$")
			if name then
				table.insert(out, name)
			end
		end
	end
	table.sort(out)
	return out
end

function ConfigService:collect()
	local data = {
		_script = SCRIPT_NAME,
		_version = SCRIPT_VERSION,
		_savedAt = os.date("%Y-%m-%d %H:%M:%S"),
		values = {},
	}
	for _, f in ipairs(UI.FeatureOrder) do
		if f.Kind == "toggle" or f.Kind == "slider" or f.Kind == "dropdown" or f.Kind == "input" then
			data.values[f.Flag] = f.value
		end
	end
	return data
end

function ConfigService:save(name)
	name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		UI:Notify("Config", "Profil adı boş olamaz.", 3, Theme.Warning)
		return false
	end
	if not hasFileSystem() then
		UI:Notify("Config", "Executor writefile/readfile desteklemiyor.", 4, Theme.Warning)
		return false
	end
	self:ensureFolder()
	local ok, err = pcall(function()
		writefile(self:path(name), HttpService:JSONEncode(self:collect()))
	end)
	if ok then
		self.cached[name] = true
		UI:LogActivity("Config kaydedildi: " .. name)
		UI:Notify("Config", "Profil kaydedildi: " .. name, 3, Theme.Success)
		return true
	end
	UI:Notify("Config", "Kaydetme hatası: " .. tostring(err), 4, Theme.Danger)
	return false
end

function ConfigService:load(name)
	name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		UI:Notify("Config", "Profil adı boş olamaz.", 3, Theme.Warning)
		return false
	end
	if not hasFileSystem() then
		UI:Notify("Config", "Executor writefile/readfile desteklemiyor.", 4, Theme.Warning)
		return false
	end
	local raw
	local ok, err = pcall(function()
		raw = readfile(self:path(name))
	end)
	if not ok or not raw or raw == "" then
		UI:Notify("Config", "Profil bulunamadı: " .. name, 4, Theme.Warning)
		return false
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok2 or type(data) ~= "table" then
		UI:Notify("Config", "Profil JSON hatası.", 4, Theme.Danger)
		return false
	end
	local values = data.values or data
	local count = 0
	for flag, value in pairs(values) do
		if type(flag) == "string" and not string.find(flag, "^_") then
			local f = UI:GetFeature(flag)
			if f and f.setter and type(value) ~= "table" then
				local ok3, err3 = pcall(f.setter, value, false)
				if ok3 then
					count += 1
				else
					warn("[C11K_FTAP] Config yükleme hatası " .. tostring(flag) .. ": " .. tostring(err3))
				end
			end
		end
	end
	UI:LogActivity("Config yüklendi: " .. name .. " (" .. tostring(count) .. " ayar)")
	UI:Notify("Config", "Profil yüklendi: " .. name .. " (" .. count .. " ayar)", 3, Theme.Success)
	return true
end

function ConfigService:delete(name)
	name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		return false
	end
	if not hasFileSystem() then
		UI:Notify("Config", "Executor writefile/readfile desteklemiyor.", 4, Theme.Warning)
		return false
	end
	if type(delfile) ~= "function" then
		UI:Notify("Config", "Executor delfile desteklemiyor.", 4, Theme.Warning)
		return false
	end
	local ok = pcall(function()
		delfile(self:path(name))
	end)
	if ok then
		UI:LogActivity("Config silindi: " .. name)
		UI:Notify("Config", "Profil silindi: " .. name, 3)
		return true
	end
	UI:Notify("Config", "Silme hatası.", 4, Theme.Danger)
	return false
end

local configSec = UI:CreateSection(Tabs.Config, "Profil Yönetimi", "Ayar profillerini oluştur, kaydet, yükle ve sil")
UI:AddInput(configSec, {
	Name = "Profil Adı",
	Desc = "Kaydedilecek / yüklenecek profilin adı",
	Flag = "ConfigName",
	Default = "default",
	Placeholder = "örnek: pvp, gucci, default",
})
local configProfileFeature = UI:AddDropdown(configSec, {
	Name = "Kayıtlı Profiller",
	Desc = "Klasör: C11K_FTAP/configs",
	Flag = "ConfigProfile",
	Options = ConfigService:listProfiles(),
	Default = nil,
})
UI:AddButton(configSec, {
	Name = "Profili Kaydet",
	Accent = true,
	Callback = function()
		local name = UI:GetFeatureValue("ConfigName")
		if name == nil or tostring(name) == "" then
			name = UI:GetFeatureValue("ConfigProfile")
		end
		if ConfigService:save(name) then
			local list = ConfigService:listProfiles()
			configProfileFeature:setOptions(list, false)
		end
	end,
})
UI:AddButton(configSec, {
	Name = "Profili Yükle",
	Callback = function()
		local name = UI:GetFeatureValue("ConfigProfile")
		if name == nil or tostring(name) == "" then
			name = UI:GetFeatureValue("ConfigName")
		end
		ConfigService:load(name)
	end,
})
UI:AddButton(configSec, {
	Name = "Profili Sil",
	Callback = function()
		local name = UI:GetFeatureValue("ConfigProfile")
		if name == nil or tostring(name) == "" then
			name = UI:GetFeatureValue("ConfigName")
		end
		if ConfigService:delete(name) then
			configProfileFeature:setOptions(ConfigService:listProfiles(), false)
		end
	end,
})
UI:AddButton(configSec, {
	Name = "Profilleri Yenile",
	Callback = function()
		local list = ConfigService:listProfiles()
		configProfileFeature:setOptions(list, true)
		UI:Notify("Config", tostring(#list) .. " profil bulundu.", 2)
	end,
})
UI:AddButton(configSec, {
	Name = "Tüm Toggle'ları Kapat (Acil Durum)",
	Callback = function()
		for _, f in ipairs(UI.FeatureOrder) do
			if f.Kind == "toggle" and f.value == true then
				pcall(f.setter, false, false)
			end
		end
		UI:Notify("C11K_FTAP", "Tüm toggle'lar kapatıldı.", 3)
	end,
})

local settingsSec = UI:CreateSection(Tabs.Settings, "Arayüz Ayarları", "Menü görünümü ve davranışı")
UI:AddSlider(settingsSec, {
	Name = "UI Ölçeği",
	Desc = "Menünün genel büyüklüğü (0.7 - 1.3)",
	Flag = "UiScale",
	Min = 0.7,
	Max = 1.3,
	Default = 1.0,
	Step = 0.05,
	Callback = function(v)
		UI:SetDpiScale(v)
	end,
})
UI:AddToggle(settingsSec, {
	Name = "Bildirimler",
	Desc = "Sağ üstte gösterilen bildirimleri açar/kapatır",
	Flag = "NotificationsEnabled",
	Default = true,
	Callback = function(v)
		UI.NotificationsEnabled = v
	end,
})
UI:AddButton(settingsSec, {
	Name = "Pencereyi Ortala",
	Callback = function()
		UI:CenterWindow()
	end,
})
local aboutSec = UI:CreateSection(Tabs.Settings, "Hakkında", "C11K_FTAP bilgileri")
local aboutRow = Instance.new("Frame")
aboutRow.Name = "AboutRow"
aboutRow.Size = UDim2.new(1, 0, 0, 96)
aboutRow.BackgroundTransparency = 1
aboutRow.Parent = aboutSec.Content
local function addAboutLabel(posY, text, color, bold)
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.new(0, 4, 0, posY)
	lbl.Size = UDim2.new(1, -8, 0, 18)
	lbl.Font = bold and FONT_BOLD or FONT
	lbl.TextSize = 12
	lbl.TextColor3 = color or Theme.SubText
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = text
	lbl.Parent = aboutRow
	return lbl
end
addAboutLabel(2, "C11K_FTAP  v" .. SCRIPT_VERSION, Theme.Text, true)
addAboutLabel(22, "Fling Things and People (FTAP) birleşik istemci scripti", Theme.SubText, false)
addAboutLabel(42, "Menü Göster / Gizle: RightShift", Theme.SubText, false)
addAboutLabel(62, "Yapımcı: deniz", Theme.SubText, false)

UI:AddButton(aboutSec, {
	Name = "Scripti Kaldır (Unload)",
	Accent = true,
	Callback = function()
		stopLoop("Bring")
		stopLoop("Kick")
		stopLoop("Ragdoll")
		stopLoop("Explode")
		stopLoop("AutoSitBlob")
		stopLoop("BlobKick")
		stopClicker()
		tkCleanup()
		UI:Unload()
	end,
})

local Dashboard = {
	labels = {},
	activityBox = nil,
}

local profileSec = UI:CreateSection(Tabs.Main, "Profil", "Roblox hesap ve oyun bilgileri")
local profileRow = Instance.new("Frame")
profileRow.Name = "ProfileRow"
profileRow.Size = UDim2.new(1, 0, 0, 78)
profileRow.BackgroundTransparency = 1
profileRow.Parent = profileSec.Content

local dashAvatar = Instance.new("ImageLabel")
dashAvatar.Name = "Avatar"
dashAvatar.BackgroundColor3 = Theme.Accent2
dashAvatar.BorderSizePixel = 0
dashAvatar.Position = UDim2.new(0, 4, 0, 8)
dashAvatar.Size = UDim2.new(0, 60, 0, 60)
dashAvatar.Image = ""
dashAvatar.Parent = profileRow
Instance.new("UICorner", dashAvatar).CornerRadius = UDim.new(1, 0)
local dashInitial = Instance.new("TextLabel")
dashInitial.BackgroundTransparency = 1
dashInitial.Size = UDim2.new(1, 0, 1, 0)
dashInitial.Font = FONT_BOLD
dashInitial.TextSize = 22
dashInitial.TextColor3 = Theme.Text
dashInitial.Text = string.sub(LocalPlayer.DisplayName, 1, 1)
dashInitial.Parent = dashAvatar

local function dashLabel(y, text, size, color, bold)
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.new(0, 78, 0, y)
	lbl.Size = UDim2.new(1, -82, 0, 18)
	lbl.Font = bold and FONT_BOLD or FONT
	lbl.TextSize = size or 12
	lbl.TextColor3 = color or Theme.SubText
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = text
	lbl.Parent = profileRow
	return lbl
end
dashLabel(6, LocalPlayer.DisplayName, 16, Theme.Text, true)
dashLabel(27, "@" .. LocalPlayer.Name .. "  ·  ID: " .. tostring(LocalPlayer.UserId), 12, Theme.SubText, false)
local gameInfoLabel = dashLabel(48, "Oyun: " .. tostring(game.PlaceId), 12, Theme.SubText, false)

task.spawn(function()
	local ok, content = pcall(function()
		return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size150x150)
	end)
	if ok and content and dashAvatar and dashAvatar.Parent then
		dashAvatar.Image = content
	end
end)
task.spawn(function()
	local ok, gameName = pcall(function()
		local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
		return info and info.Name
	end)
	if ok and gameName and gameInfoLabel and gameInfoLabel.Parent then
		gameInfoLabel.Text = "Oyun: " .. tostring(gameName) .. "  ·  PlaceId: " .. tostring(game.PlaceId)
	end
end)

local statsSec = UI:CreateSection(Tabs.Main, "İstatistikler", "Gerçek zamanlı script durumu")
local function addStatRow(key, label)
	local row = Instance.new("Frame")
	row.Name = "Stat_" .. key
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundTransparency = 1
	row.Parent = statsSec.Content
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 4, 0, 0)
	l.Size = UDim2.new(0.55, 0, 1, 0)
	l.Font = FONT_MED
	l.TextSize = 12
	l.TextColor3 = Theme.SubText
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = label
	l.Parent = row
	local v = Instance.new("TextLabel")
	v.BackgroundTransparency = 1
	v.AnchorPoint = Vector2.new(1, 0)
	v.Position = UDim2.new(1, -4, 0, 0)
	v.Size = UDim2.new(0.45, 0, 1, 0)
	v.Font = FONT_BOLD
	v.TextSize = 13
	v.TextColor3 = Theme.Accent
	v.TextXAlignment = Enum.TextXAlignment.Right
	v.Text = "-"
	v.Parent = row
	Dashboard.labels[key] = v
end
addStatRow("active", "Aktif Özellik")
addStatRow("modules", "Yüklü Modül")
addStatRow("version", "Script Sürümü")
addStatRow("status", "Oturum Durumu")

local quickSec = UI:CreateSection(Tabs.Main, "Hızlı Erişim", "Sık kullanılan işlemler")
UI:AddButton(quickSec, {
	Name = "Anti-Grab Aç / Kapat",
	Accent = true,
	Callback = function()
		local cur = UI:GetFeatureValue("AntiGrab")
		UI:SetFeature("AntiGrab", not cur, false)
		UI:Notify("C11K_FTAP", "Anti-Grab: " .. ((not cur) and "Açık" or "Kapalı"), 2)
	end,
})
UI:AddButton(quickSec, {
	Name = "Fly Aç / Kapat",
	Callback = function()
		local cur = UI:GetFeatureValue("Fly")
		UI:SetFeature("Fly", not cur, false)
		UI:Notify("C11K_FTAP", "Fly: " .. ((not cur) and "Açık" or "Kapalı"), 2)
	end,
})
UI:AddButton(quickSec, {
	Name = "Noclip Aç / Kapat",
	Callback = function()
		local cur = UI:GetFeatureValue("Noclip")
		UI:SetFeature("Noclip", not cur, false)
		UI:Notify("C11K_FTAP", "Noclip: " .. ((not cur) and "Açık" or "Kapalı"), 2)
	end,
})
UI:AddButton(quickSec, {
	Name = "Hedefe Bring",
	Callback = function()
		task.spawn(Target.bringOnce)
	end,
})
UI:AddButton(quickSec, {
	Name = "Son Profili Kaydet",
	Callback = function()
		local name = UI:GetFeatureValue("ConfigName")
		if name == nil or tostring(name) == "" then
			name = "default"
		end
		ConfigService:save(name)
	end,
})

local activitySec = UI:CreateSection(Tabs.Main, "Son Aktivite", "Son açılan özellikler ve değiştirilen ayarlar")
Dashboard.activityBox = Instance.new("Frame")
Dashboard.activityBox.Name = "ActivityList"
Dashboard.activityBox.Size = UDim2.new(1, 0, 0, 0)
Dashboard.activityBox.AutomaticSize = Enum.AutomaticSize.Y
Dashboard.activityBox.BackgroundTransparency = 1
Dashboard.activityBox.Parent = activitySec.Content
local activityLayout = Instance.new("UIListLayout")
activityLayout.SortOrder = Enum.SortOrder.LayoutOrder
activityLayout.Padding = UDim.new(0, 3)
activityLayout.Parent = Dashboard.activityBox

UI.RefreshDashboard = function()
	local active = 0
	for _, f in ipairs(UI.FeatureOrder) do
		if f.Kind == "toggle" and f.value == true then
			active += 1
		end
	end
	if Dashboard.labels.active then
		Dashboard.labels.active.Text = tostring(active)
	end
	if Dashboard.labels.modules then
		Dashboard.labels.modules.Text = tostring(#UI.Tabs)
	end
	if Dashboard.labels.version then
		Dashboard.labels.version.Text = "v" .. SCRIPT_VERSION
	end
	if Dashboard.labels.status then
		Dashboard.labels.status.Text = State.unloaded and "Kaldırıldı" or "Aktif"
		Dashboard.labels.status.TextColor3 = State.unloaded and Theme.Danger or Theme.Success
	end
	if Dashboard.activityBox and Dashboard.activityBox.Parent then
		for _, c in ipairs(Dashboard.activityBox:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		if #UI.Activity == 0 then
			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.Size = UDim2.new(1, 0, 0, 20)
			lbl.Font = FONT
			lbl.TextSize = 12
			lbl.TextColor3 = Theme.SubText
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = "Henüz işlem yok."
			lbl.Parent = Dashboard.activityBox
		else
			for i = 1, math.min(#UI.Activity, 8) do
				local item = UI.Activity[i]
				local lbl = Instance.new("TextLabel")
				lbl.Name = "Activity_" .. tostring(i)
				lbl.LayoutOrder = i
				lbl.BackgroundTransparency = 1
				lbl.Size = UDim2.new(1, 0, 0, 20)
				lbl.Font = FONT
				lbl.TextSize = 12
				lbl.TextColor3 = Theme.Text
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextTruncate = Enum.TextTruncate.AtEnd
				lbl.Text = "[" .. tostring(item.time) .. "]  " .. tostring(item.text)
				lbl.Parent = Dashboard.activityBox
			end
		end
	end
end

UI:RefreshDashboard()
UI:SelectTab(Tabs.Main)

if game.PlaceId ~= FTAP_PLACE_ID then
	UI:Notify("C11K_FTAP", "Uyarı: Bu script Fling Things and People (6961824067) için hazırlandı. Mevcut PlaceId: " .. tostring(game.PlaceId), 6, Theme.Warning)
end

UI:Notify("C11K_FTAP", "Yüklendi. Menü: " .. UI.MenuKey.Name .. "  |  Sürüm: " .. SCRIPT_VERSION, 5, Theme.Success)

if executorEnv then
	executorEnv.C11K_FTAP = {
		UI = UI,
		Features = UI.Features,
		Remotes = Remotes,
		Target = Target,
		Config = ConfigService,
		Version = SCRIPT_VERSION,
	}
end

local guiRef = UI.ScreenGui
local guiPath = guiRef and guiRef.Parent and guiRef.Parent:GetFullName() or "yok"
print("[C11K_FTAP] Yüklendi. Sürüm: " .. SCRIPT_VERSION .. " | GUI: " .. guiPath .. " | Enabled: " .. tostring(guiRef and guiRef.Enabled))
