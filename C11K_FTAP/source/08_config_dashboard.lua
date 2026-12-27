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
