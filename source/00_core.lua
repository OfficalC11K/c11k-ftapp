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
local SCRIPT_VERSION = "2.0.1"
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
