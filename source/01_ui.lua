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
