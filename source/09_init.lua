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
