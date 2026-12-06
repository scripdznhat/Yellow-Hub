--!optimize 1
if not game or not game.GetService or not game:GetService("RunService")
	or game.ClassName ~= "DataModel" or (typeof and typeof(game.Players) ~= "Instance")
	or not (type and pcall and rawget and rawset) then
	error("[Yellow Hub] Invalid Roblox environment (stop skidding - flazhy).", 0)
end
local Players = cloneref(game:GetService("Players"))
local Workspace = cloneref(game:GetService("Workspace"))
local workspace = Workspace
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local CollectionService = cloneref(game:GetService("CollectionService"))
local RunService = cloneref(game:GetService("RunService"))
local Lighting = cloneref(game:GetService("Lighting"))
local VirtualInputManager = cloneref(game:GetService("VirtualInputManager"))
local HttpService = cloneref(game:GetService("HttpService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local LogService = cloneref(game:GetService("LogService"))
local ScriptContext = cloneref(game:GetService("ScriptContext"))
local StarterGui = cloneref(game:GetService("StarterGui"))
local StatsService = cloneref(game:GetService("Stats"))
local TeleportService = cloneref(game:GetService("TeleportService"))
local GuiService = cloneref(game:GetService("GuiService"))
local VirtualUser = cloneref(game:GetService("VirtualUser"))
local TweenService = cloneref(game:GetService("TweenService"))
local lp = Players.LocalPlayer
while not lp do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	lp = Players.LocalPlayer
end
local localPlayer = lp

repeat task.wait() until game:IsLoaded() and lp:FindFirstChild("DataLoaded")
if lp.PlayerGui:FindFirstChild("Main (minimal)") then
	if not getgenv().Team or getgenv().Team == "" then
		getgenv().Team = "Pirates"
	end
	local TeamGui = lp.PlayerGui["Main (minimal)"]
	local Container = TeamGui:WaitForChild("ChooseTeam"):WaitForChild("Container")
	local TeamButton
	if getgenv().Team == "Pirates" then
		TeamButton = Container:WaitForChild("Pirates"):WaitForChild("Frame"):WaitForChild("TextButton")
	elseif getgenv().Team == "Marines" then
		TeamButton = Container:WaitForChild("Marines"):WaitForChild("Frame"):WaitForChild("TextButton")
	end
	if TeamButton then
		repeat
			task.wait()
			pcall(function() firesignal(TeamButton.Activated) end)
		until not lp.PlayerGui:FindFirstChild("Main (minimal)")
	end
end
repeat task.wait() until lp.PlayerGui:FindFirstChild("Main")
if getgenv().QuantumOnyxActive then return print("already running") end
getgenv().QuantumOnyxActive = true
local REAL_HTTP
if syn and syn.request then
	REAL_HTTP = syn.request
elseif http_request then
	REAL_HTTP = http_request
elseif http and http.request then
	REAL_HTTP = http.request
elseif request then
	REAL_HTTP = request
elseif httprequest then
	REAL_HTTP = httprequest
end
local function HTTPRequest(options)
	if not REAL_HTTP then
		return nil
	end
	return REAL_HTTP(options)
end
local _spawn = task.spawn

-- BEGIN PROMPT ADAPTER
local function ActivatePrompt(Prompt)
	local HoldDuration = Prompt.HoldDuration
	Prompt.HoldDuration = 0
	local Ok, Err = pcall(function()
		fireproximityprompt(Prompt)
	end)
	Prompt.HoldDuration = HoldDuration
	if not Ok then error(Err, 0) end
end
-- END PROMPT ADAPTER

local Settings = {}
local Webhook = {}
local StopAfkFarm = nil

local LastUsed = {}
local IsJoining = {}
local IslandSent = {}

local Character = lp.Character or lp.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild('Humanoid', 10)
local HumanoidRootPart = Character:WaitForChild('HumanoidRootPart', 10)
local humanoidRootPart = HumanoidRootPart
local PlrData = lp:WaitForChild("Data")
local PlrLevel = PlrData:WaitForChild("Level")
local PlrFragments = PlrData:WaitForChild("Fragments")
local PlrMoney = PlrData:WaitForChild("Beli")

lp.CharacterAdded:Connect(function(NewChar)
	if not NewChar then return end
	Character = NewChar
	Humanoid = NewChar:WaitForChild("Humanoid", 10)
	HumanoidRootPart = NewChar:WaitForChild("HumanoidRootPart", 10)
	humanoidRootPart = HumanoidRootPart
end)

local Enemies = Workspace:WaitForChild("Enemies")
local SeaBeasts = Workspace:WaitForChild("SeaBeasts")
local Boats = Workspace:WaitForChild("Boats")
local Map = Workspace:WaitForChild("Map")
local WorldOrigin = Workspace:WaitForChild("_WorldOrigin")
local MAPA = Workspace:GetAttribute("MAP")
local Sea_1 = (MAPA == "Sea1")
local Sea_2 = (MAPA == "Sea2")
local Sea_3 = (MAPA == "Sea3")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF_ = Remotes:WaitForChild("CommF_")
local CommF = CommF_
local CommE = ReplicatedStorage.Remotes.CommE
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Net = Modules:WaitForChild("Net")
local GuideModule = require(ReplicatedStorage:WaitForChild("GuideModule"))
local GetWaterHeight = require(ReplicatedStorage.Util.GetWaterHeightAtLocation)
local DangerDistance = require(ReplicatedStorage.DangerDistance)
local Net3 = require(ReplicatedStorage.Modules.Net)
local ItemConfig = require(ReplicatedStorage.ItemConfig)
local NPCManager = require(ReplicatedStorage.NPCManager)

function DetectNpc(f)
	local K = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not K then return end
	local BestDist, BestNpc = math.huge, nil
	for _, Folder in next, { Workspace.NPCs, ReplicatedStorage.NPCs } do
		for _,v in next, Folder:GetChildren() do
			if v:GetAttribute("NPCLoaded") and v:GetAttribute("NPCReady") and v.Name == f and v:FindFirstChild("HumanoidRootPart") then
				local Dist = (K.Position - v.HumanoidRootPart.Position).Magnitude
				if Dist < BestDist then
					BestDist, BestNpc = Dist, v
				end
			end
		end
	end
	if not BestNpc then
		local ok, result = pcall(function()
			return NPCManager.getNPCsByName(f)[1]._modelState._instance
		end)
		if ok and result then BestNpc = result end
	end
	return BestNpc, BestDist
end

local API_BASE = "https://api.quantumonyx.cc"
local ALPHA = "kQ9mZ2xW7nR4vB1jY6tF3hD8pL5cG0sA"
local KEY = "QnTmOnyX"

local function Unmix(index_val, index)
	local k = KEY:byte((index - 1) % #KEY + 1)
	return (index_val - k - index) % 32
end

local function Decode(encoded)
	local stripped = encoded:gsub("^%.", ""):gsub("%.$", "")
	local clean = {}
	local pos = 0
	for i = 1, #stripped do
		pos = pos + 1
		if pos % 5 ~= 0 then
			table.insert(clean, stripped:sub(i, i))
		end
	end
	local s = table.concat(clean)
	local out = {}
	local i = 1
	local charIndex = 1
	while i <= #s do
		local lo_char = s:sub(i, i)
		local hi_char = s:sub(i + 1, i + 1)
		local lo = ALPHA:find(lo_char, 1, true) - 1
		local hi = ALPHA:find(hi_char, 1, true) - 1
		local b = Unmix(lo, charIndex) + Unmix(hi, charIndex + 100) * 32
		table.insert(out, string.char(b))
		i = i + 2
		charIndex = charIndex + 1
	end
	return table.concat(out)
end
local BaseUrl = "https://raw.githubusercontent.com/scripdznhat/Yellow-Hub/refs/heads/main/"
local Directory = BaseUrl
local Module = {
	_MysteryCastHooked = false,
	_HoldTurtleDialogue = false,
	CurrentHalloweenDoor = nil :: Instance?,
}
-- Sea movement is opt-in for this session; never restore it from saved UI state.
Module.BoatControlsReady = false
Module.BoatDriveArmed = false
Module.BoatWorkers = {
    AutoSail = true, AutoFindMirageIsland = true, AutoFindKitsuneIsland = true,
    AutoFindPrehistoricIsland = true, AutoFindLeviatan = true, AutoBlueMoonFarm = true,
    AutoSharkAnchor = true, AutoShootHeart = true, AutoSailbacktoTiki = true,
    AutoRepairBoat = true, AutoKillLeviathan = true,
}
Module.BoatNoRestore = {
    AutoSail = true, AutoFarmSeaEvents = true, Auto_Fishing = true,
    AutoBuyNewBoatWhendies = true, ManualIncreaseBoatSpeed = true,
    AutoTeleportMirage = true, AutoTeleportKitsune = true, AutoTeleportPrehistoric = true,
    CollectAzure = true,
}
Module.WorkerThreads = setmetatable({}, {__mode = "k"})
function Module:CanAutoDrive()
    return self.BoatControlsReady == true and self.BoatDriveArmed == true and Settings.AutoSail == true
end
function Module:CanRunWorker(Name)
    if self.BoatWorkers[Name] then return self:CanAutoDrive() and Settings[Name] == true end
    return true
end

local function LoadDependency(Path, Loader: (() -> any)?)
	local Ok, Result = pcall(function()
		if Loader then return Loader() end
		local Source = game:HttpGet(BaseUrl .. Path)
		local Chunk, CompileError = loadstring(Source)
		if not Chunk then error(CompileError or "Compilation failed", 0) end
		return Chunk()
	end)
	if not Ok or type(Result) ~= "table" then
		getgenv().QuantumOnyxActive = false
		error("[Yellow Hub] Dependency " .. Path .. " failed: " .. tostring(Ok and "expected table" or Result), 0)
	end
	return Result
end
local PreData = LoadDependency("Data.lua")
local Library = LoadDependency("Library.lua")
function Module:SendNotify(title, desc, time, buttons, id)
	pcall(function()
		if Library and Library.Notification and Library.Notification.Notify then
			Library.Notification:Notify({ Title = title, Description = desc, Buttons = buttons, Id = id }, { Time = time or 5 })
		end
	end)
end
local MaterialEnemies = PreData.MaterialEnemies
local QUESTS = PreData.QUESTS
local BossList = PreData.BossList
local ItemsToBuy = PreData.ItemsToBuy
local TPIslands = PreData.Islands
local Melees = {
	["Black Leg"] = { Npc = "Dark Step Teacher", Remote = { "BuyBlackLeg" }},
	["Electro"] = { Npc = "Mad Scientist", Remote = { "BuyElectro" }},
	["Fishman Karate"] = { Npc = "Water Kung-fu Teacher", Remote = { "BuyFishmanKarate" }},
	["Dragon Claw"] = { Npc = "Sabi", Remote = { { "BlackbeardReward", "DragonClaw", "1" }, { "BlackbeardReward", "DragonClaw", "2"}}},
	["Superhuman"] = { Npc = "Martial Arts Master", Remote = { "BuySuperhuman" }},
	["Death Step"] = { Npc = "Phoeyu, the Reformed", Remote = { "BuyDeathStep" }},
	["Sharkman Karate"] = { Npc = "Sharkman Teacher", Remote = { "BuySharkmanKarate"}},
	["Electric Claw"] = { Npc = "Previous Hero", Remote = { "BuyElectricClaw"}},
	["Dragon Talon"] = { Npc = "Uzoth", Remote = { "BuyDragonTalon"}},
	["Godhuman"] = { Npc = "Ancient Monk", Remote = { "BuyGodhuman"}},
	["Sanguine Art"] = { Npc = "Shafi", Remote = { { "BuySanguineArt", true }, { "BuySanguineArt"}}},
}
local SwordData = PreData.SwordData
local State = {
	CurrentDracoStage = 1,
	DracoSequence = PreData.DracoSequence or { "Relic1", "EndRelic1", "Relic2", "EndRelic2", "Relic3", "EndRelic3" },
	SwordList = PreData.SwordList or { "Shizu", "Saishi", "Oroshi" },
	ActiveSword = nil,
	JoinTime = os.time(),
	CamLockConn = nil,
	BlueMoonState = "FIND_ISLAND"
}
function Module:IsReady(Mon)
	if not Mon or not Mon.Parent or not Mon:IsDescendantOf(Workspace) then return false end
	if Mon:FindFirstChild("Ignored") then return false end
	if Mon.Parent == Boats or Mon:GetAttribute("IsBoat") or Mon.Name:find("Brigade") or Mon.Name:find("Boat") or Mon.Name:find("Ship") then
		local HealthVal = Mon:FindFirstChild("Health")
		if HealthVal and ((HealthVal:IsA("ValueBase") and HealthVal.Value <= 0) or (type(HealthVal.Value) == "number" and HealthVal.Value <= 0)) then
			return false
		end
		local Hum = Mon:FindFirstChildOfClass("Humanoid") or Mon:FindFirstChild("Humanoid")
		if Hum and ((Hum:IsA("Humanoid") and Hum.Health <= 0) or (Hum:IsA("ValueBase") and Hum.Value <= 0)) then
			return false
		end
		if Mon:GetAttribute("Dead") == true or Mon:GetAttribute("Sunk") == true then return false end
		local Engine = Mon:FindFirstChild("Engine") or Mon.PrimaryPart or Mon:FindFirstChildWhichIsA("BasePart")
		if not Engine or Engine.Position.Y < -15 then return false end
		return true
	end
	if Mon.Parent == SeaBeasts then
		local HealthVal = Mon:FindFirstChild("Health")
		return HealthVal and HealthVal.Value > 0
	end
	local EHumanoid = Mon:FindFirstChildOfClass("Humanoid")
	local HRP = Mon:FindFirstChild("HumanoidRootPart") or Mon.PrimaryPart
	if EHumanoid and EHumanoid.Health > 0 and HRP then return true end
	return false
end

local Runtime = {
	StartTime = tick(),
	StartLevel = (PlrLevel and PlrLevel.Value) or 0,
	StartBeli = (PlrMoney and PlrMoney.Value) or 0,
	StartFragments = (PlrFragments and PlrFragments.Value) or 0,
	LastDataLogTick = 0,
	LastErrorTick = {},
	ErrorLogs = {},
	FarmsCompleted = 0,
	ChestsCollected = 0,
	MobsKilled = 0,
	BossesKilled = 0,
	LevelGained = 0,
	BeliGained = 0,
	FragmentsGained = 0,
	ActiveFarm = "None"
}
local function RunProtected(Name, Func)
    if not Module:CanRunWorker(Name) then return true end
    local Thread = coroutine.running()
    local PreviousWorker = Module.WorkerThreads[Thread]
    Module.WorkerThreads[Thread] = Name
    local Ok, Err = pcall(Func)
    Module.WorkerThreads[Thread] = PreviousWorker
	if not Ok then
		local Now = os.clock()
		local KeyName = tostring(Name)
		local Previous = Runtime.LastErrorTick[KeyName]
		if not Previous or Now - Previous >= 15 then
			Runtime.LastErrorTick[KeyName] = Now
			local Message = tostring(Err)
			Runtime.ErrorLogs[#Runtime.ErrorLogs + 1] = { Name = KeyName, Error = Message, Time = os.time() }
			if #Runtime.ErrorLogs > 100 then table.remove(Runtime.ErrorLogs, 1) end
			warn("[Yellow Hub][" .. KeyName .. "] " .. Message)
		end
	end
	return Ok, Err
end
local Performance
Performance = {
	CleanMemory = function()
		pcall(function()
			if collectgarbage then
				collectgarbage("step", 200)
			end
		end)
	end,
	FastMode = false,
	SetFastMode = function(StateVal, MaybeVal)
		if type(StateVal) == "table" and StateVal == Performance then
			StateVal = MaybeVal
		end
		if StateVal == nil then StateVal = true end
		Performance.FastMode = StateVal
		_spawn(function()
			pcall(function()
				local PGui = lp and lp:FindFirstChild("PlayerGui")
				local MainGui = PGui and PGui:FindFirstChild("Main")
				local SettingsMenu = MainGui and MainGui:FindFirstChild("SettingsMenu")
				local Content = SettingsMenu and SettingsMenu:FindFirstChild("Content")
				local ScrollingFrame = Content and Content:FindFirstChild("ScrollingFrame")
				local ModeSetting = ScrollingFrame and ScrollingFrame:FindFirstChild("FastMode")
				if ModeSetting then
					local TargetBtn = StateVal and ModeSetting:FindFirstChild("FirstButton") or ModeSetting:FindFirstChild("SecondButton")
					if TargetBtn and TargetBtn:IsA("GuiButton") then
						if firesignal then
							firesignal(TargetBtn.Activated)
						end
					end
				end
			end)
		end)
		return Performance.FastMode
	end
}
local HopState = {
	_CancelHop = false,
	_IsHopping = false,
	_IsJoiningActive = false,
}

local function StopHop()
	HopState._CancelHop = true
	HopState._IsHopping = false
	HopState._IsJoiningActive = false
	if IsJoining then
		for k in pairs(IsJoining) do IsJoining[k] = false end
	end
	for _, Key in ipairs({"AutoAfkJoinCastleRaid","AutoAfkJoinFactoryRaid","AutoAfkJoinBossRaid","AutoAfkJoinEliteHunter","AutoAfkJoinFruit"}) do
		if Settings then Settings[Key] = false end
		if Module and Module.Toggles and Module.Toggles[Key] and Module.Toggles[Key].Update then
			pcall(function() Module.Toggles[Key].Update(false) end)
		end
	end
	pcall(function() Module:SendNotify("AFK Farm", "AFK farm & server hop stopped.", 3) end)
end

local function DirectTeleport(JobId)
	if not JobId or JobId == "" or JobId == game.JobId then return false end
	pcall(function() ReplicatedStorage.__ServerBrowser:InvokeServer("teleport", JobId) end)
	return true
end

local function ServerHop(CustomDelay, IsAfkHop)
	if HopState._IsHopping then return end
	HopState._CancelHop = false
	_spawn(function()
		HopState._IsHopping = true
		local Delay = CustomDelay or (Settings and tonumber(Settings.HopDelay)) or 0

		if Delay > 0 then
			pcall(function()
				Module:SendNotify("Server Hop", string.format("Hopping server in %d seconds...", math.floor(Delay)), math.min(math.floor(Delay), 5))
			end)
			local Waited = 0
			while Waited < Delay do
				if HopState._CancelHop then HopState._IsHopping = false; return end
				task.wait(0.2)
				Waited = Waited + 0.2
			end
		end

		if HopState._CancelHop then HopState._IsHopping = false; return end

		pcall(function() Module:SendNotify("Hopping", "Teleporting to next server...", 5, nil, "ServerHop") end)

		local Ok, Job = pcall(function() return ReplicatedStorage.__ServerBrowser:InvokeServer("getjob") end)
		if Ok and Job and type(Job) == "string" and Job ~= "" and Job ~= game.JobId then
			DirectTeleport(Job)
		else
			local Ok2, Brows = pcall(function() return ReplicatedStorage.__ServerBrowser:InvokeServer(math.random(1, 5)) end)
			if Ok2 and type(Brows) == "table" then
				for JobId, Data in pairs(Brows) do
					local count = (type(Data) == "table" and (Data.Count or (Data.Players and #Data.Players))) or 0
					if JobId ~= game.JobId and (count == 0 or count < 12) then
						DirectTeleport(JobId)
						break
					end
				end
			end
		end
		HopState._IsHopping = false
	end)
end

local function Rejoin()
	pcall(function() Module:SendNotify("Rejoin", "Rejoining current server...", 3) end)
	pcall(function() ReplicatedStorage.__ServerBrowser:InvokeServer("teleport", game.JobId) end)
end

local function JoinAPI(Event, Cooldown)
	if not Event then return end
	local EventKey = tostring(Event):lower()
	if IsJoining[EventKey] or IsJoining[Event] then return end

	local Now = os.clock()
	if Cooldown and (Now - (LastUsed[EventKey] or 0) < Cooldown) then return end

	pcall(function() GuiService:ClearError() end)
	HopState._CancelHop = false
	HopState._IsJoiningActive = true
	IsJoining[EventKey] = true
	LastUsed[EventKey] = Now

	_spawn(function()
		local function Done()
			IsJoining[EventKey] = false
			HopState._IsJoiningActive = false
		end

		pcall(function() Module:SendNotify("Server Joiner", "Searching for "..tostring(Event).." server...", 4) end)

		local Ok, Res = pcall(HTTPRequest, {
			Url = API_BASE.."/api/logs/"..EventKey,
			Method = "GET",
			Headers = {["Content-Type"]="application/json"},
		})

		if not Ok or not Res or Res.StatusCode ~= 200 or HopState._CancelHop then
			Done(); ServerHop(0, true); return
		end

		local Body
		pcall(function() Body = HttpService:JSONDecode(Res.Body) end)

		local Entries = Body and (Body[EventKey] or Body.data or Body)
		if not Entries or type(Entries) ~= "table" or #Entries == 0 then
			Done(); ServerHop(0, true); return
		end

		local TargetJob
		for i=#Entries, 1, -1 do
			local E = Entries[i]
			if E and E.jobId then
				local Job = Decode and Decode(E.jobId) or E.jobId
				if Job and Job ~= "" and Job ~= game.JobId and (not E.placeId or tostring(E.placeId) == tostring(game.PlaceId)) then
					TargetJob = Job; break
				end
			end
		end

		if not TargetJob or HopState._CancelHop then
			Done(); ServerHop(0, true); return
		end

		pcall(function() Module:SendNotify("Server Joiner", "Found "..tostring(Event).."! Teleporting...", 5) end)
		DirectTeleport(TargetJob)
		Done()
	end)
end

Module.HopState = HopState
Module.StopHop = StopHop
Module.ServerHop = ServerHop
Module.JoinAPI = JoinAPI
Module.Rejoin = Rejoin

local StopAfkFarm = StopHop
Module.StopAfkFarm = StopHop
Module.TweenManager = (function()
	local TweenThread = 0
	local StopFlag = false
	local ActiveTween = false
	local NoclipBody = nil
	local CurrentTweenInstance = nil
	local ActiveCollConn = nil

	local PortalLocations = {
		Sea_1 = {Inside=Vector3.new(61170.05,-2.00,1952.83), Outside=Vector3.new(4050.31,-1.69,-1814.12)},
		Sea_2 = {Inside=Vector3.new(920.48,154.90,32838.96), Outside=Vector3.new(-6496.90,89.04,-116.51)},
		Sea_3 = {Inside=Vector3.new(11426,-2155,9732), Outside=Vector3.new(-16224,9,439)},
	}

	local Portals = {
		Sea1 = {
			{{Vector3.new(4050.31,-1.69,-1814.12), Vector3.new(61163.85,11.68,1819.78)}, Req="None"},
			{{Vector3.new(61170.05,-2.00,1952.83), Vector3.new(3864.69,6.74,-1926.21)}, Req="None"},
		},
		Sea2 = {
			{{Vector3.new(-6496.9,89.0,-116.5), Vector3.new(923.2,127.0,32852.8)}, Req="GhostShip"},
			{{Vector3.new(920.5,154.9,32838.9), Vector3.new(-6508.6,89.0,-132.8)}, Req="None"},
			{{Vector3.new(-287.0,306.1,592.9), Vector3.new(2284.9,15.5,902.5)}, Req="Flamingo"},
			{{Vector3.new(2284.9,15.5,910.5), Vector3.new(-287.0,306.1,600.9)}, Req="None"},
			{{Vector3.new(2284.9,15.5,910.5), Vector3.new(-287.0,306.1,600.9)}, {Vector3.new(-6496.9,89.0,-116.5), Vector3.new(923.2,127.0,32852.8)}, Req="GhostShip"},
			{{Vector3.new(920.5,154.9,32838.9), Vector3.new(-6508.6,89.0,-132.8)}, {Vector3.new(-287.0,306.1,592.9), Vector3.new(2284.9,15.5,902.5)}, Req="Flamingo"},
		},
		Sea3 = {
			{{Vector3.new(-5060.4,318.5,-3193.2), Vector3.new(-12463.6,378.3,-7566.1)}},
			{{Vector3.new(-5027.0,318.5,-3206.7), Vector3.new(5650.9,1017.3,-350.4)}},
			{{Vector3.new(-5097.1,318.5,-3178.4), Vector3.new(-16799.1,84.3,291.1)}},
			{{Vector3.new(-12463.6,378.3,-7566.1), Vector3.new(-5060.4,318.5,-3193.2)}},
			{{Vector3.new(5650.9,1017.3,-350.4), Vector3.new(-5027.0,318.5,-3206.7)}},
			{{Vector3.new(-16799.1,84.3,291.1), Vector3.new(-5097.1,318.5,-3178.4)}},
			{{Vector3.new(-12463.6,378.3,-7566.1), Vector3.new(-5060.4,318.5,-3193.2)}, {Vector3.new(-5027.0,318.5,-3206.7), Vector3.new(5650.9,1017.3,-350.4)}},
			{{Vector3.new(-12463.6,378.3,-7566.1), Vector3.new(-5060.4,318.5,-3193.2)}, {Vector3.new(-5097.1,318.5,-3178.4), Vector3.new(-16799.1,84.3,291.1)}},
			{{Vector3.new(5650.9,1017.3,-350.4), Vector3.new(-5027.0,318.5,-3206.7)}, {Vector3.new(-5060.4,318.5,-3193.2), Vector3.new(-12463.6,378.3,-7566.1)}},
			{{Vector3.new(5650.9,1017.3,-350.4), Vector3.new(-5027.0,318.5,-3206.7)}, {Vector3.new(-5097.1,318.5,-3178.4), Vector3.new(-16799.1,84.3,291.1)}},
			{{Vector3.new(-16799.1,84.3,291.1), Vector3.new(-5097.1,318.5,-3178.4)}, {Vector3.new(-5060.4,318.5,-3193.2), Vector3.new(-12463.6,378.3,-7566.1)}},
			{{Vector3.new(-16799.1,84.3,291.1), Vector3.new(-5097.1,318.5,-3178.4)}, {Vector3.new(-5027.0,318.5,-3206.7), Vector3.new(5650.9,1017.3,-350.4)}},
		},
	}

	local HasPortalAccess = nil
	local HasFlamingoAccess = nil
	local LastPortalUse = 0
	local LastPortalExit = nil
	local ExitBlockRadius = 80
	local PortalCooldown = 15

	local CharacterReady = false

	local function WaitForCharacter()
		if not lp.Character then
			lp.CharacterAdded:Wait()
		end
		local Char = lp.Character
		local Hum = Char:WaitForChild("Humanoid", 10)
		local Hrp = Char:WaitForChild("HumanoidRootPart", 10)
		if not Hum or not Hrp then return false end
		local T = tick()
		while Hum.Health <= 0 and tick()-T < 5 do task.wait(0.1) end
		if Hum.Health <= 0 then return false end
		Character = Char
		Humanoid = Hum
		HumanoidRootPart = Hrp
		CollectionService:RemoveTag(lp, "TweenDead")
		CharacterReady = true
		return true
	end

	lp.CharacterAdded:Connect(function(Char)
		CharacterReady = false
		CollectionService:AddTag(lp, "TweenDead")
		StopFlag = true
		Character = Char
		Humanoid = Char:WaitForChild("Humanoid", 10)
		HumanoidRootPart = Char:WaitForChild("HumanoidRootPart", 10)
		if Humanoid then
			Humanoid.Died:Connect(function()
				CharacterReady = false
				CollectionService:AddTag(lp, "TweenDead")
				StopFlag = true
			end)
		end
		local T = tick()
		while Humanoid and Humanoid.Health <= 0 and tick()-T < 5 do task.wait(0.1) end
		if Humanoid and Humanoid.Health > 0 then
			CollectionService:RemoveTag(lp, "TweenDead")
			CharacterReady = true
		end
	end)

	if lp.Character then
		Character = lp.Character
		Humanoid = Character:FindFirstChildOfClass("Humanoid")
		HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
		if Humanoid then
			Humanoid.Died:Connect(function()
				CharacterReady = false
				CollectionService:AddTag(lp, "TweenDead")
				StopFlag = true
			end)
			CharacterReady = Humanoid.Health > 0
		end
		if not CharacterReady then CollectionService:AddTag(lp, "TweenDead") end
	end

	local function IsAlive()
		return CharacterReady
			and HumanoidRootPart and HumanoidRootPart.Parent
			and Humanoid and Humanoid.Parent and Humanoid.Health > 0
	end

	local function DisableCollisions()
		if not lp.Character then return end
		for _, V in ipairs(lp.Character:GetDescendants()) do
			if V:IsA("BasePart") and V.CanCollide then V.CanCollide = false end
		end
	end

	local function InArea(POS)
		local Pos = typeof(POS) == "Vector3" and POS or (POS and POS.Position)
		if not Pos then return {Name=""} end
		for _, Location in next, Workspace._WorldOrigin.Locations:GetChildren() do
			local Radius = Location:FindFirstChild("Mesh") and Location.Mesh.Scale.X
				or (Location:IsA("BasePart") and Location.Size.X) or 0
			if Radius > 0 and (Pos - Location.Position).Magnitude <= Radius then return Location end
		end
		return {Name=""}
	end

	local function IsUnder(POS)
		local Pos = typeof(POS) == "Vector3" and POS or (POS and POS.Position)
		if not Pos then return false end
		local Name = InArea(Pos).Name:lower()
		return Name:find("under") or Name:find("submerged") or Name:find("sealed cavern") or Name:find("dimension")
			or Pos.X > 50000 or Pos.Z > 25000 or Pos.Y < -500
	end

	local function AdjustPosY()
		if not HumanoidRootPart then return end
		local PosY = tonumber(Settings and Settings.PosY) or 0
		if PosY == 0 then return end
		task.wait(0.6)
		if not HumanoidRootPart then return end
		HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position.X, HumanoidRootPart.Position.Y+PosY, HumanoidRootPart.Position.Z)
	end

	local function MarkPortalUsed()
		LastPortalExit = HumanoidRootPart and HumanoidRootPart.Position
		LastPortalUse = tick()
		task.delay(PortalCooldown, function() LastPortalExit = nil end)
		task.wait(0.8)
		LastPortalExit = HumanoidRootPart and HumanoidRootPart.Position
	end

	local function IsBoatSeat(SeatPart)
		return SeatPart and (
			SeatPart:IsA("VehicleSeat")
			or SeatPart.Name == "VehicleSeat"
			or (SeatPart.Parent and SeatPart.Parent:FindFirstChild("Owner"))
			or (SeatPart.Parent and SeatPart.Parent:GetAttribute("IsBoat"))
			or (Boats and SeatPart:IsDescendantOf(Boats))
			or (Workspace:FindFirstChild("Boats") and SeatPart:IsDescendantOf(Workspace.Boats))
		)
	end

	local function UnsitIfNeeded()
		if not (Humanoid and Humanoid.Sit) then return true end
		local Seat = Humanoid.SeatPart
		if IsBoatSeat(Seat) then return false end
		Humanoid.Sit = false
		Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		return true
	end

	local function SpawnNoclipBody()
		if not HumanoidRootPart or HumanoidRootPart:FindFirstChild("PartVelocuty") then return end
		if NoclipBody then pcall(function() NoclipBody:Destroy() end) end
		NoclipBody = Instance.new("BodyVelocity")
		NoclipBody.Name = "PartVelocuty"
		NoclipBody.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		NoclipBody.Velocity = Vector3.zero
		NoclipBody.P = 1000
		NoclipBody.Parent = HumanoidRootPart
	end

	local function RunTweenLoop(TargetCF, SpeedMultiplier, ThreadCheck)
		local TargetPos = TargetCF.Position
		local StartPos = HumanoidRootPart.Position
		local TotalDist = (TargetPos - StartPos).Magnitude
		if TotalDist <= 8 then return true end

		SpawnNoclipBody()

		local Traveled = 0
		local LastTime = os.clock()
		local ActiveInst = nil
		local LastMode, LastSpeed = nil, nil
		local LastKnownPos = StartPos

		while IsAlive() and not StopFlag and (not ThreadCheck or ThreadCheck()) do
			if CollectionService:HasTag(lp, "Teleporting") or (Humanoid and Humanoid.PlatformStand) then break end
			if not UnsitIfNeeded() then StopFlag = true; break end

			local CurrentPos = HumanoidRootPart.Position
			local PosDelta = (CurrentPos - LastKnownPos).Magnitude

			if PosDelta > 200 then
				StartPos = CurrentPos
				TotalDist = (TargetPos - StartPos).Magnitude
				Traveled = 0
				LastKnownPos = CurrentPos
				if ActiveInst then
					pcall(function() ActiveInst:Cancel() end)
					ActiveInst = nil
					CurrentTweenInstance = nil
				end
				LastMode = nil
				if TotalDist <= 8 then
					HumanoidRootPart.CFrame = TargetCF
					HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
					return true
				end
			end
			LastKnownPos = CurrentPos

			local Mode = (Settings.TweenMode or Settings.TweenOption) == "TweenService" and "TweenService" or "Lerp"
			local Speed = math.clamp((tonumber(Settings.TweenSpeed) or 250) * (SpeedMultiplier or 1), 0.1, 300)
			local Now = os.clock()
			local Delta = math.min(Now-LastTime, 0.05)
			LastTime = Now

			local RemDist = (TargetPos - CurrentPos).Magnitude
			if RemDist <= 6 then
				HumanoidRootPart.CFrame = TargetCF
				HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
				if ActiveInst then pcall(function() ActiveInst:Cancel() end) end
				return true
			end

			if Mode == "TweenService" then
				if LastMode ~= "TweenService" or LastSpeed ~= Speed or not ActiveInst then
					if ActiveInst then pcall(function() ActiveInst:Cancel() end) end
					local Info = TweenInfo.new(RemDist/Speed, Enum.EasingStyle.Linear)
					ActiveInst = TweenService:Create(HumanoidRootPart, Info, {CFrame=TargetCF})
					CurrentTweenInstance = ActiveInst
					ActiveInst:Play()
					LastSpeed, LastMode = Speed, "TweenService"
				end
			else
				if LastMode == "TweenService" and ActiveInst then
					pcall(function() ActiveInst:Cancel() end)
					ActiveInst = nil
					CurrentTweenInstance = nil
					StartPos = CurrentPos
					TotalDist = (TargetPos - StartPos).Magnitude
					Traveled = 0
				end
				LastMode = "Lerp"
				Traveled = Traveled + math.min(Speed*Delta, math.min(Speed/30, 18))
				local Progress = TotalDist > 0 and math.clamp(Traveled/TotalDist, 0, 1) or 1
				HumanoidRootPart.CFrame = CFrame.new(StartPos:Lerp(TargetPos, Progress)) * (TargetCF - TargetPos)
				if Traveled >= TotalDist then
					HumanoidRootPart.CFrame = TargetCF
					HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
					return true
				end
			end

			HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
			DisableCollisions()
			task.wait()
		end

		if ActiveInst then
			pcall(function() ActiveInst:Cancel() end)
			if CurrentTweenInstance == ActiveInst then CurrentTweenInstance = nil end
		end
		return false
	end

	local function TweenSync(TargetCF, SpeedMultiplier)
		if not IsAlive() or not HumanoidRootPart then return end
		TweenThread = TweenThread + 1
		ActiveTween = false
		if CurrentTweenInstance then
			pcall(function() CurrentTweenInstance:Cancel() end)
			CurrentTweenInstance = nil
		end
		RunTweenLoop(typeof(TargetCF) == "Vector3" and CFrame.new(TargetCF) or TargetCF, SpeedMultiplier)
	end

	local function WaitForPortal(Exit, Entry, Timeout, Sea2Style)
		local T = tick()
		repeat
			if Sea2Style then
				if lp.Character and lp.Character:FindFirstChild("Busy") then lp.Character.Busy.Value = false end
				pcall(function() CollectionService:RemoveTag(lp, "Teleporting") end)
				if Humanoid and Humanoid.Sit then
					local Seat = Humanoid.SeatPart
					if Seat and not IsBoatSeat(Seat) then Humanoid.Sit = false end
				end
			else
				if CollectionService:HasTag(lp, "Teleporting") or (Humanoid and Humanoid.PlatformStand) then
					local Suck = tick()
					while IsAlive() and HumanoidRootPart
						and (CollectionService:HasTag(lp, "Teleporting") or (Humanoid and Humanoid.PlatformStand))
						and tick()-Suck < 6 do
						if (HumanoidRootPart.Position - Exit).Magnitude < 150 then break end
						task.wait(0.1)
					end
					task.wait(0.5)
					break
				end
				if lp.Character and lp.Character:FindFirstChild("Busy") then lp.Character.Busy.Value = false end
			end
			task.wait(0.25)
		until not IsAlive() or not HumanoidRootPart
			or (HumanoidRootPart.Position - Exit).Magnitude < 150
			or (Entry and (HumanoidRootPart.Position - Entry).Magnitude > 500)
			or tick()-T > (Timeout or 6)
	end

	local function UsePortalHop(Hops, Sea2Style)
		for _, Hop in ipairs(Hops) do
			if not IsAlive() or not HumanoidRootPart or StopFlag then return false end
			local Entry, Exit = Hop[1], Hop[2]
			TweenSync(CFrame.new(Entry), 1)
			if not IsAlive() or not HumanoidRootPart or StopFlag then return false end
			WaitForPortal(Exit, Entry, Sea2Style and 4 or 6, Sea2Style)
			if not HumanoidRootPart or (HumanoidRootPart.Position - Entry).Magnitude <= 500 then return false end
			MarkPortalUsed()
			AdjustPosY()
			task.wait(0.2)
		end
		return true
	end

	local function BestPortalPath(PortalList, MyPos, TargetPos, MinSaving)
		local Direct = (TargetPos - MyPos).Magnitude
		local Best, BestDist = nil, Direct
		for _, Path in ipairs(PortalList) do
			local Dist = (Path[1][1] - MyPos).Magnitude
			for I = 1, #Path-1 do Dist = Dist + (Path[I+1][1] - Path[I][2]).Magnitude end
			Dist = Dist + (TargetPos - Path[#Path][2]).Magnitude
			if Dist < BestDist then BestDist = Dist; Best = Path end
		end
		return (Best and (Direct-BestDist) > (MinSaving or 2500)) and Best or nil
	end

	local Manager = {}

	function Manager:StopTween()
		StopFlag = true
		TweenThread = TweenThread + 1
		ActiveTween = false
		if CurrentTweenInstance then
			pcall(function() CurrentTweenInstance:Cancel() end)
			CurrentTweenInstance = nil
		end
		if ActiveCollConn then
			pcall(function() ActiveCollConn:Disconnect() end)
			ActiveCollConn = nil
		end
		if NoclipBody then
			pcall(function() if NoclipBody.Parent then NoclipBody:Destroy() end end)
			NoclipBody = nil
		end
		if HumanoidRootPart then
			for _, V in ipairs(HumanoidRootPart:GetChildren()) do
				if V:IsA("BodyVelocity") or V:IsA("BodyPosition") or V:IsA("BodyGyro") then
					pcall(function() V:Destroy() end)
				end
			end
			pcall(function()
				HumanoidRootPart.Anchored = false
				HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
				HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
			end)
		end
	end

	function Manager:topos(Arg1, KeepNoclip, SkipCleanup, Boost)
		local Worker = Module.WorkerThreads[coroutine.running()]
        if Worker and not Module:CanRunWorker(Worker) then return end
        if ActiveTween then return end

		if CollectionService:HasTag(lp, "TweenDead") then
			if not WaitForCharacter() then return end
		end

		if not IsAlive() then return end
		if not UnsitIfNeeded() then return end

		local FinishCF
		if typeof(Arg1) == "Vector3" then FinishCF = CFrame.new(Arg1)
		elseif typeof(Arg1) == "CFrame" then FinishCF = Arg1
		elseif typeof(Arg1) == "Instance" then
			if Arg1:IsA("BasePart") then FinishCF = Arg1.CFrame
			elseif Arg1:IsA("Model") then FinishCF = Arg1.PrimaryPart and Arg1.PrimaryPart.CFrame or Arg1:GetPivot() end
		end
		if not FinishCF then return end

		StopFlag = false

		local TargetPos = FinishCF.Position

		if IsAlive() and HumanoidRootPart and not (LastPortalExit and (HumanoidRootPart.Position - LastPortalExit).Magnitude < ExitBlockRadius) then
			if not (Sea_1 or Sea_2 or Sea_3) then
				local Lvl = (lp:FindFirstChild("Data") and lp.Data:FindFirstChild("Level") and lp.Data.Level.Value) or 1
				if Lvl >= 1500 then Sea_3 = true elseif Lvl >= 700 then Sea_2 = true else Sea_1 = true end
			end

			if Sea_1 then
				local MyPos = HumanoidRootPart.Position
				local InUW = MyPos.X > 50000 or InArea(MyPos).Name == "Underwater City"
				local TargetUW = TargetPos.X > 50000 or InArea(TargetPos).Name == "Underwater City"
				if InUW ~= TargetUW and tick()-LastPortalUse >= PortalCooldown then
					local Entry = InUW and Vector3.new(61170.05,-2.00,1952.83) or Vector3.new(4050.31,-1.69,-1814.12)
					local Exit = InUW and Vector3.new(3864.69,6.74,-1926.21) or Vector3.new(61163.85,11.68,1819.78)
					TweenSync(CFrame.new(Entry), 1)
					if IsAlive() and HumanoidRootPart and not StopFlag then
						WaitForPortal(Exit, Entry, 6, false)
						MarkPortalUsed()
						AdjustPosY()
						task.wait(0.2)
					end
				end
				if IsAlive() and HumanoidRootPart and not StopFlag then
					local Best = BestPortalPath(Portals.Sea1, HumanoidRootPart.Position, TargetPos)
					if Best and tick()-LastPortalUse >= PortalCooldown then UsePortalHop(Best, false) end
				end

			elseif Sea_2 then
				local MyLvl = (lp:FindFirstChild("Data") and lp.Data:FindFirstChild("Level") and lp.Data.Level.Value) or 0
				if HasFlamingoAccess == nil then
					pcall(function()
						local U = CommF_:InvokeServer("GetUnlockables")
						HasFlamingoAccess = typeof(U) == "table" and U.FlamingoAccess == true
					end)
				end
				local CurPos = HumanoidRootPart.Position
				local SwanCenter = Vector3.new(2284.9,15.5,905.5)
				local InShip = CurPos.Z > 25000 or InArea(CurPos).Name == "Cursed Ship"
				local TargetShip = TargetPos.Z > 25000 or InArea(TargetPos).Name == "Cursed Ship"
				local InSwan = (CurPos - SwanCenter).Magnitude <= 260
				local TargetSwan = (TargetPos - SwanCenter).Magnitude <= 260
				local PEntry, PExit
				if InShip and not TargetShip then
					PEntry, PExit = Vector3.new(920.48,154.90,32838.96), Vector3.new(-6508.56,89.04,-132.84)
				elseif InSwan and not TargetSwan then
					PEntry, PExit = Vector3.new(2284.91,15.54,910.48), Vector3.new(-286.99,306.14,600.88)
				elseif not InShip and TargetShip and MyLvl >= 1000 then
					PEntry, PExit = Vector3.new(-6496.90,89.04,-116.51), Vector3.new(923.21,126.98,32852.83)
				elseif not InSwan and TargetSwan and HasFlamingoAccess then
					PEntry, PExit = Vector3.new(-286.99,306.14,592.88), Vector3.new(2284.91,15.54,902.48)
				end
				if PEntry and tick()-LastPortalUse >= PortalCooldown then
					TweenSync(CFrame.new(PEntry), 1)
					if IsAlive() and HumanoidRootPart and not StopFlag then
						WaitForPortal(PExit, PEntry, 4, true)
						MarkPortalUsed()
						AdjustPosY()
						task.wait(0.2)
					end
				end
				if IsAlive() and HumanoidRootPart and not StopFlag then
					local Filtered = {}
					for _, Path in ipairs(Portals.Sea2) do
						if (Path.Req ~= "GhostShip" or MyLvl >= 1000) and (Path.Req ~= "Flamingo" or HasFlamingoAccess) then
							Filtered[#Filtered+1] = Path
						end
					end
					local Best = BestPortalPath(Filtered, HumanoidRootPart.Position, TargetPos)
					if Best and tick()-LastPortalUse >= PortalCooldown then UsePortalHop(Best, true) end
				end

			else
				if InArea(HumanoidRootPart).Name:find("Submerged") and not InArea(TargetPos).Name:find("Submerged") then
					local SubRemote = ReplicatedStorage:FindFirstChild("Modules")
						and ReplicatedStorage.Modules:FindFirstChild("Net")
						and ReplicatedStorage.Modules.Net:FindFirstChild("RF/SubmarineTransportation")
					if SubRemote then
						local SubStart = tick()
						repeat
							if not IsAlive() or not HumanoidRootPart or StopFlag then break end
							TweenSync(CFrame.new(11426,-2155,9732), 1)
							pcall(function() SubRemote:InvokeServer("InitiateTeleport","Tiki Outpost") end)
							task.wait(0.5)
						until not InArea(HumanoidRootPart).Name:find("Submerged") or not IsAlive() or tick()-SubStart > 8
						task.wait(0.3)
					end
				end
				if IsAlive() and HumanoidRootPart and not StopFlag then
					local MyPos = HumanoidRootPart.Position
					local InTemple = MyPos.Y > 10000 and MyPos.X > 20000
					local TargetTemple = TargetPos.Y > 10000 and TargetPos.X > 20000
					if InTemple and not TargetTemple then
						TweenSync(CFrame.new(28603,14897,103), 1)
						task.wait(0.2)
						pcall(function() CommF_:InvokeServer("RaceV4Progress","TeleportBack") end)
						local T = tick()
						repeat task.wait(0.2) until not IsAlive() or not HumanoidRootPart or HumanoidRootPart.Position.Y < 10000 or tick()-T > 6
						MarkPortalUsed()
						AdjustPosY()
						task.wait(0.3)
					end
					if IsAlive() and HumanoidRootPart and not StopFlag then
						MyPos = HumanoidRootPart.Position
						InTemple = MyPos.Y > 10000 and MyPos.X > 20000
						if not InTemple then
							local Effective = TargetTemple and Vector3.new(3031,2281,-7326) or TargetPos
							if HasPortalAccess == nil then
								pcall(function()
									local U = CommF_:InvokeServer("GetUnlockables")
									HasPortalAccess = typeof(U) == "table" and U.DefeatedIndraTrueForm == true
								end)
							end
							if HasPortalAccess ~= false then
								local Best = BestPortalPath(Portals.Sea3, MyPos, Effective)
								if Best and tick()-LastPortalUse >= PortalCooldown then UsePortalHop(Best, true) end
							end
						end
						if IsAlive() and HumanoidRootPart and not StopFlag then
							MyPos = HumanoidRootPart.Position
							InTemple = MyPos.Y > 10000 and MyPos.X > 20000
							if not InTemple and TargetTemple then
								TweenSync(CFrame.new(3031,2281,-7326), 1)
								task.wait(0.2)
								pcall(function()
									if ReplicatedStorage:FindFirstChild("MapStash") and ReplicatedStorage.MapStash:FindFirstChild("Temple of Time") then
										ReplicatedStorage.MapStash["Temple of Time"].Parent = Workspace:FindFirstChild("Map")
									end
								end)
								pcall(function() CommF_:InvokeServer("RaceV4Progress","Teleport") end)
								local T = tick()
								repeat task.wait(0.2) until not IsAlive() or not HumanoidRootPart or HumanoidRootPart.Position.Y > 10000 or tick()-T > 6
								MarkPortalUsed()
								AdjustPosY()
								task.wait(0.3)
							end
						end
					end
				end
			end
		end

		if not IsAlive() or StopFlag then self:StopTween(); return end

		if IsAlive() and HumanoidRootPart then
			local Lvl = (lp:FindFirstChild("Data") and lp.Data:FindFirstChild("Level") and lp.Data.Level.Value) or 1
			local SeaPortals = (Sea_1 and PortalLocations.Sea_1) or (Sea_2 and PortalLocations.Sea_2) or (Sea_3 and PortalLocations.Sea_3)
				or (Lvl >= 1500 and PortalLocations.Sea_3 or Lvl >= 700 and PortalLocations.Sea_2 or PortalLocations.Sea_1)
			if SeaPortals then
				local CurUnder = IsUnder(HumanoidRootPart.Position)
				local TgtUnder = IsUnder(TargetPos)
				if CurUnder ~= TgtUnder then
					local GotoPos = CurUnder and SeaPortals.Inside or SeaPortals.Outside
					TweenSync(CFrame.new(GotoPos), 1)
					task.wait(0.2)
					if HumanoidRootPart and (HumanoidRootPart.Position - GotoPos).Magnitude < 50 then
						HumanoidRootPart.CFrame = HumanoidRootPart.CFrame + Vector3.new(0, 10, 0)
					end
					task.wait(0.2)
				end
			end
		end

		if not IsAlive() or StopFlag then self:StopTween(); return end

		local T = tick()
		while IsAlive() and HumanoidRootPart
			and (CollectionService:HasTag(lp, "Teleporting") or (Humanoid and Humanoid.PlatformStand))
			and tick()-T < 6 do
			task.wait(0.1)
		end
		if not IsAlive() then return end

		TweenThread = TweenThread + 1
		ActiveTween = true
		local Thread = TweenThread

		DisableCollisions()

		_spawn(function()
			local CollConn = RunService.PreSimulation:Connect(DisableCollisions)
			ActiveCollConn = CollConn

			-- [Fix] if the loop errors, ActiveTween used to stay true forever and every later topos() was ignored
			local TweenOk, TweenErr = pcall(RunTweenLoop, FinishCF, Boost, function() return Thread == TweenThread end)
			if not TweenOk then warn("[Yellow Hub][Tween] " .. tostring(TweenErr)) end

			pcall(function() CollConn:Disconnect() end)
			if ActiveCollConn == CollConn then ActiveCollConn = nil end
			if Thread ~= TweenThread then return end

			if not StopFlag and KeepNoclip then
				SpawnNoclipBody()
			elseif not SkipCleanup and HumanoidRootPart then
				local Bv = HumanoidRootPart:FindFirstChild("PartVelocuty")
				if Bv then Bv:Destroy() end
				pcall(function()
					HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
					HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
				end)
			end

			ActiveTween = false
		end)
	end

	function GetAllBoats()
		local List = {"My Boat"}
		for _, V in next, Workspace.Boats:GetChildren() do
			local Owner = V:FindFirstChild("Owner")
			if Owner and tostring(Owner.Value) ~= lp.Name then
				List[#List+1] = V.Name.." ["..tostring(Owner.Value).."]"
			end
		end
		return List
	end

	function IsBoatAlive(Boat)
		if not Boat or not Boat.Parent then return false end
		local Hum = Boat:FindFirstChild("Humanoid")
		if Hum then
			if Hum:IsA("ValueBase") and tonumber(Hum.Value) and tonumber(Hum.Value) <= 0 then return false end
			if Hum:IsA("Humanoid") and Hum.Health <= 0 then return false end
		end
		local HP = Boat:FindFirstChild("Health")
		if HP and HP:IsA("ValueBase") and tonumber(HP.Value) and tonumber(HP.Value) <= 0 then return false end
		if Boat:GetAttribute("Dead") or Boat:GetAttribute("Sunk") then return false end
		return Boat:FindFirstChildWhichIsA("VehicleSeat", true) ~= nil
	end

	function GetSelectedBoat()
		local Selected = Settings.SailTargetBoat
		local MyPos = lp.Character and lp.Character:GetPivot().Position
		local Best, BestDist, AnyMatch = nil, math.huge, nil
		for _, V in next, Workspace.Boats:GetChildren() do
			local Owner = V:FindFirstChild("Owner")
			if Owner then
				local Match = (not Selected or Selected == "My Boat") and tostring(Owner.Value) == lp.Name
					or (V.Name.." ["..tostring(Owner.Value).."]") == Selected
				if Match then
					AnyMatch = AnyMatch or V
					if IsBoatAlive(V) and MyPos then
						local D = (V:GetPivot().Position - MyPos).Magnitude
						if D < BestDist then BestDist, Best = D, V end
					elseif IsBoatAlive(V) then
						return V
					end
				end
			end
		end
		return Best or AnyMatch
	end

	function Manager:StopBoatTween()
		local Session = self.BoatSession
		self.BoatSession = nil
		self.StopBoatFlag = true
		self.ActiveBoatTween = nil
		if Session then
			Session.Cancelled = true
			if Session.Body then pcall(function() Session.Body:Destroy() end) end
			if Session.Seat and Session.Seat.Parent then
				pcall(function()
					Session.Seat.AssemblyLinearVelocity = Vector3.zero
					Session.Seat.AssemblyAngularVelocity = Vector3.zero
				end)
			end
		end
	end

	function Manager:toposboat(Target)
		if not Module:CanAutoDrive() or self.BoatSession then return end
		local Boat = GetSelectedBoat()
		local Seat = Boat and (Boat:FindFirstChildWhichIsA("VehicleSeat", true) or Boat:FindFirstChildWhichIsA("Seat", true))
		local TargetCF = typeof(Target) == "Vector3" and CFrame.new(Target) or Target
		local Char = lp.Character
		local Hum = Char and Char:FindFirstChildOfClass("Humanoid")
		if not (Boat and Seat and Hum and Hum.Health > 0 and Hum.SeatPart == Seat and typeof(TargetCF) == "CFrame") then return end
		local Owner = Module.SeaDriveThread == coroutine.running() and "AutoSail" or Module.ActiveFunction
		if Owner and Settings[Owner] ~= true then return end
		local StartPos = Seat.Position
		local PosY = math.clamp(tonumber(Settings.BoatPosY) or 31, 0, 150)
		local EndPos = Vector3.new(TargetCF.X, PosY, TargetCF.Z)
		local HorizontalDist = (Vector3.new(EndPos.X, 0, EndPos.Z) - Vector3.new(StartPos.X, 0, StartPos.Z)).Magnitude
		if HorizontalDist <= 25 and math.abs(StartPos.Y - PosY) <= 3 then return end
		self:StopTween()
		local Session = {Seat = Seat, Owner = Owner, Cancelled = false}
		self.BoatSession = Session
		self.ActiveBoatTween = true
		self.StopBoatFlag = false
		local Bv = Instance.new("BodyVelocity")
		Bv.Name = "QuantumBoatDriveBV"
		Bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		Bv.Velocity = Vector3.zero
		Bv.P = 1000
		Bv.Parent = Seat
		Session.Body = Bv
		_spawn(function()
			local Ok, Err = pcall(function()
				local LastTick = os.clock()
				while self.BoatSession == Session and not Session.Cancelled and Boat.Parent and Seat.Parent
					and Hum.Parent and Hum.Health > 0 and Hum.SeatPart == Seat and Module:CanAutoDrive() and (not Owner or Settings[Owner] == true) do
					local Now = os.clock()
					local Delta = math.clamp(Now - LastTick, 0, 0.05)
					LastTick = Now
					local Pos = Seat.Position
					local Diff = Vector3.new(EndPos.X - Pos.X, 0, EndPos.Z - Pos.Z)
					local Speed = math.clamp(tonumber(Settings.SpeedBoat) or 399, 1, 399)
					local Step = Diff.Magnitude > 0.01 and Diff.Unit * math.min(Diff.Magnitude, Speed * Delta) or Vector3.zero
					local YStep = math.clamp(PosY - Pos.Y, -20 * Delta, 20 * Delta)
					Seat.CFrame = Seat.CFrame + Step + Vector3.new(0, YStep, 0)
					Seat.AssemblyLinearVelocity = Vector3.zero
					Seat.AssemblyAngularVelocity = Vector3.zero
					if Diff.Magnitude <= 25 and math.abs(Pos.Y - PosY) <= 3 then break end
					task.wait()
				end
			end)
			if self.BoatSession == Session then self:StopBoatTween() else pcall(function() Bv:Destroy() end) end
			if not Ok then warn("[Yellow Hub][BoatDrive] " .. tostring(Err)) end
		end)
	end

	return Manager
end)()
local Tween = Module.TweenManager
local function CheckPlayerAlly(PlayerName)
	if not PlayerName or PlayerName == lp then return false end
	return not (PlayerName.Team and lp.Team and PlayerName.Team == lp.Team and tostring(PlayerName.Team) == "Marines") and not (PlayerName:HasTag("Ally"..lp.Name) or lp:HasTag("Ally"..PlayerName.Name))
end

Module.FastAttack = (function()
	local ValidTools = {Melee=true, Sword=true, Gun=true, ["Blox Fruit"]=true}
	local NormalFruits = {["Light-Light"]=true, ["Ice-Ice"]=true}
	local RemoteFruits = {["Blade-Blade"]=true, ["Gas-Gas"]=true}
	local ShootStyles = {["Skull Guitar"]="TAP", ["Soul Guitar"]="TAP", Bazooka="Position", Cannon="Position", Dragonstorm="Overheat"}
	local CombatUtils = require(ReplicatedStorage.Modules.CombatUtil)
	local CombatController = require(ReplicatedStorage.Controllers.CombatController)
	local GunValidator = Remotes:WaitForChild("Validator2")
	local RegisterAttack = Net:WaitForChild("RE/RegisterAttack")
	local ShootGunRemote = Net:FindFirstChild("RE/ShootGunEvent") or require(ReplicatedStorage.Modules.Net):RemoteEvent("ShootGunEvent")
	local RegisterHit = require(ReplicatedStorage.Modules.Net):RemoteEvent("RegisterHit", true)

	local CurrentTarget = nil
	local Hits = {}
	local LastCombo = 0
	local ComboTime = 0
	local GunDebounce = 0
	local LastAttack = 0
	local MaxHits = 12
	local GunIndices = nil
	local ShootController = nil
	local CachedAnimTrack = nil
	local CachedAnimator = nil

	local function GetMyHRP()
		local c = lp.Character or Character
		return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart) or HumanoidRootPart
	end

	local function GetTargetHitPart(Target)
		if not Target then return nil end
		if Target:IsA("BasePart") then return Target end
		local RootPart = Target:FindFirstChild("RootPart")
		if RootPart and RootPart:IsA("BasePart") then return RootPart end
		local Head = Target:FindFirstChild("Head")
		if Head and Head:IsA("BasePart") then return Head end
		local Torso = Target:FindFirstChild("UpperTorso") or Target:FindFirstChild("Torso") or Target:FindFirstChild("LowerTorso")
		if Torso and Torso:IsA("BasePart") then return Torso end
		return Target.PrimaryPart or Target:FindFirstChild("HumanoidRootPart") or Target:FindFirstChildWhichIsA("BasePart")
	end

	local function GetValidator2()
		if not ShootController then
			pcall(function() ShootController = getupvalue(CombatController.Attack, 9) end)
		end
		if not ShootController then return 0, 0 end

		if not GunIndices then
			local Ups = getupvalues(ShootController)
			local I174, I173, I180
			for i=1, #Ups do
				local v = Ups[i]
				if v == 798405 then I174 = i
				elseif v == 727595 then I173 = i
				elseif v == 1099511627776 then I180 = i end
			end
			GunIndices = (I174 and I173 and I180)and {I174-1, I174, I174+1, I173, I173+1, I180, I180+1}or {12, 13, 14, 15, 16, 17, 18}
		end

		local Idx = GunIndices
		local U182, U174, U181, U173, U179, U180, U183 =
			getupvalue(ShootController, Idx[1]), getupvalue(ShootController, Idx[2]), getupvalue(ShootController, Idx[3]),
			getupvalue(ShootController, Idx[4]), getupvalue(ShootController, Idx[5]), getupvalue(ShootController, Idx[6]),
			getupvalue(ShootController, Idx[7])
		if type(U182)~="number" or type(U174)~="number" or type(U181)~="number"
		or type(U173)~="number" or type(U179)~="number" or type(U180)~="number" then return 0, 0 end

		local U369 = U182*U174
		local U378 = ((U181*U174 + U182*U173) % U179 * U179 + U369) % U180
		local V181 = math.floor(U378/U179)
		local V182 = U378 - V181*U179
		local V183 = (U183 or 0) + 1

		setupvalue(ShootController, Idx[1], V182)
		setupvalue(ShootController, Idx[3], V181)
		setupvalue(ShootController, Idx[7], V183)
		return math.floor(U378/U180*16777215), V183
	end

	local function FireValidator()
		if not GunValidator then return end
		pcall(function()
			local Val, Cnt = GetValidator2()
			if Val and Cnt and Val ~= 0 then GunValidator:FireServer(Val, Cnt) end
		end)
	end

	local function GetHits(Mastery, Distance)
		local Out = {}
		Distance = Distance or 80
		local Hrp = GetMyHRP()
		if not Hrp then return Out end
		local MyPos = Hrp.Position
		local MyChar = lp.Character or Character

		local function TryAdd(Entity)
			if #Out >= MaxHits then return end
			local Root = Entity:IsA("BasePart") and Entity
				or Entity:FindFirstChild("RootPart")
				or Entity:FindFirstChild("HumanoidRootPart")
				or Entity.PrimaryPart
				or (Entity:IsA("Model") and Entity:GetPivot())
				or Entity:FindFirstChildWhichIsA("BasePart")
			local RootPos = typeof(Root) == "CFrame" and Root.Position or (Root and Root.Position)
			if not RootPos or (RootPos - MyPos).Magnitude > Distance then return end
			if Entity ~= CurrentTarget and not Module:IsReady(Entity) then return end
			local Part = GetTargetHitPart(Entity) or (typeof(Root) == "Instance" and Root:IsA("BasePart") and Root)
			if Part then Out[#Out+1] = {Entity, Part} end
		end

		if CurrentTarget and CurrentTarget.Parent and not CurrentTarget:GetAttribute("IsBoat") then TryAdd(CurrentTarget) end

		if Settings.attackmobs and Enemies then
			for _, Enemy in ipairs(Enemies:GetChildren()) do
				if #Out >= MaxHits then break end
				if Enemy ~= CurrentTarget and not Enemy:GetAttribute("IsBoat") then
					if not Mastery and Settings.MasteryFarm then
						local Hum = Enemy:FindFirstChildOfClass("Humanoid")
						if not (Hum and Hum.Health/Hum.MaxHealth <= (Settings.HealthMob or 0)/100) then
							TryAdd(Enemy)
						end
					else
						TryAdd(Enemy)
					end
				end
			end
		end

		if Settings.attackplayers and not lp:GetAttribute("PvpDisabled") then
			local CharsFolder = Workspace:FindFirstChild("Characters")
			if CharsFolder then
				for _, V in ipairs(CharsFolder:GetChildren()) do
					if #Out >= MaxHits then break end
					if V ~= MyChar then
						local Root = V:FindFirstChild("HumanoidRootPart") or V.PrimaryPart
						if Root and (Root.Position - MyPos).Magnitude <= Distance then
							local Plr = Players:GetPlayerFromCharacter(V)
							if Plr and (Settings.AutoKillPlayerinTrial or CheckPlayerAlly(Plr)) then
								local Part = GetTargetHitPart(V)
								if Part then Out[#Out+1] = {V, Part} end
							end
						end
					end
				end
			end
		end

		return Out
	end

	local function UpdateGunHits(Distance, Anything, SeaEvents)
		Hits = {}
		Distance = Distance or 200
		local Hrp = GetMyHRP()
		if not Hrp then return end
		local MyPos = Hrp.Position
		local MyChar = lp and lp.Character

		if Anything or Settings.attackmobs then
			if Enemies then
				for _, Enemy in ipairs(Enemies:GetChildren()) do
					if Enemy ~= MyChar and not Enemy:GetAttribute("IsBoat") then
						local Root = Enemy.PrimaryPart or Enemy:FindFirstChild("HumanoidRootPart")
						if Root and (MyPos - Root.Position).Magnitude <= Distance and Module:IsReady(Enemy) then
							local Plr = Players:GetPlayerFromCharacter(Enemy)
							if Enemy.Parent ~= Workspace.Characters or (Plr and CheckPlayerAlly(Plr)) then
								Hits[#Hits+1] = {Enemy, Root}
							end
						end
					end
				end
			end
		end

		if Anything or (Settings.attackplayers and not lp:GetAttribute("PvpDisabled")) then
			local CharsFolder = Workspace:FindFirstChild("Characters")
			if CharsFolder then
				for _, V in ipairs(CharsFolder:GetChildren()) do
					if V ~= MyChar then
						local Root = V:FindFirstChild("HumanoidRootPart") or V.PrimaryPart
						if Root and (MyPos - Root.Position).Magnitude <= Distance then
							local Plr = Players:GetPlayerFromCharacter(V)
							if Plr and (Settings.AutoKillPlayerinTrial or CheckPlayerAlly(Plr)) then Hits[#Hits+1] = {V, Root} end
						end
					end
				end
			end
		end

		if SeaEvents then
			if SeaBeasts then
				for _, Sb in ipairs(SeaBeasts:GetChildren()) do
					local Part = Sb:FindFirstChildOfClass("MeshPart") or Sb:FindFirstChildWhichIsA("BasePart") or Sb.PrimaryPart
					if Part and (MyPos - Part.Position).Magnitude <= Distance and Module:IsReady(Sb) then Hits[#Hits+1] = {Sb, Part} end
				end
			end
			if Enemies then
				for _, B in ipairs(Enemies:GetChildren()) do
					if B:GetAttribute("IsBoat") then
						local Part = B:FindFirstChildOfClass("MeshPart") or B:FindFirstChildWhichIsA("BasePart") or B.PrimaryPart
						if Part and (MyPos - Part.Position).Magnitude <= Distance and Module:IsReady(B) then Hits[#Hits+1] = {B, Part} end
					end
				end
			end
		end
	end

	local function ConvertToGunTarget()
		local Hrp = GetMyHRP()
		local MyPos = Hrp and Hrp.Position

		if CurrentTarget and typeof(CurrentTarget) == "Instance" and CurrentTarget:IsDescendantOf(workspace) then
			local Root = CurrentTarget:IsA("BasePart") and CurrentTarget
				or CurrentTarget:FindFirstChild("HumanoidRootPart")
				or CurrentTarget:FindFirstChildWhichIsA("BasePart")
				or (CurrentTarget:IsA("Model") and CurrentTarget.PrimaryPart)
			if Root and Root:IsDescendantOf(workspace) then
				local Hum = CurrentTarget:FindFirstChildOfClass("Humanoid")
				if (not Hum or Hum.Health > 0) and (not MyPos or (MyPos - Root.Position).Magnitude <= 400) then
					Hits = {{CurrentTarget, Root}}
					return Root.Position, Root
				end
			end
		end

		local Target, Hitbox, ClosestDist = nil, nil, math.huge
		for _, H in ipairs(Hits) do
			local Enemy = type(H) == "table" and H[1] or H
			local Part = type(H) == "table" and H[2] or (typeof(H) == "Instance" and H:IsA("BasePart") and H)
			if Part and Part:IsDescendantOf(workspace) then
				local Dist = MyPos and (MyPos - Part.Position).Magnitude or 0
				local Priority = Enemy.Parent == SeaBeasts or Enemy:GetAttribute("IsBoat")
				local CurrPriority = Target and (Target.Parent == SeaBeasts or Target:GetAttribute("IsBoat"))
				if not Target or (Priority and not CurrPriority) or (not CurrPriority and Dist < ClosestDist) then
					Target, Hitbox, ClosestDist = Enemy, Part, Dist
				end
			end
		end

		if not Hitbox then return nil, nil end
		Hits = {{Target, Hitbox}}
		return Hitbox.Position, Hitbox
	end

	local function ExecuteGunShot(Tool, TargetPosition, TargetLimb)
		if not Tool then return end
		local Name = Tool.Name
		local WData; pcall(function() WData = CombatUtils:GetWeaponData(Name) end)
		local SType = (WData and WData.ShootType) or ShootStyles[Name] or "Normal"

		Tool:SetAttribute("LocalTotalShots", (Tool:GetAttribute("LocalTotalShots") or 0) + 1)
		FireValidator()

		local LimbTable = type(TargetLimb) == "table" and TargetLimb or (TargetLimb and {TargetLimb} or {})

		if SType == "Custom" or Name == "Skull Guitar" or Name == "Soul Guitar" then
			local Ev = ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events:FindFirstChild("ShootSoulGuitar")
			if Ev and Ev:IsA("BindableFunction") then
				if not pcall(function() Ev:Invoke(TargetPosition) end) and ShootGunRemote then ShootGunRemote:FireServer(TargetPosition) end
			elseif Tool:FindFirstChild("RemoteEvent") then
				Tool.RemoteEvent:FireServer("TAP", TargetPosition)
			elseif ShootGunRemote then
				ShootGunRemote:FireServer(TargetPosition)
			end
			return
		end

		if not ShootGunRemote then return end

		if SType == "Projectile" or Name == "Cannon" or Name == "Bazooka" then
			ShootGunRemote:FireServer(TargetPosition)
		elseif SType == "HitscanBurst" or Name == "Dual Flintlock" then
			ShootGunRemote:FireServer(TargetPosition, LimbTable, math.random(math.floor(workspace:GetServerTimeNow())))
		else
			ShootGunRemote:FireServer(TargetPosition, LimbTable)
		end
	end

	local function UseM1Fruit(Combo, Tool)
		if not Tool or not Tool:FindFirstChild("LeftClickRemote") then return end
		local Hrp = Character and Character:FindFirstChild("HumanoidRootPart")
		if not Hrp then return end
		local MyPos = Hrp.Position
		local Rem = Tool.LeftClickRemote

		if Enemies then
			for _, Enemy in ipairs(Enemies:GetChildren()) do
				if not Enemy:GetAttribute("IsBoat") then
					local Root = Enemy.PrimaryPart or Enemy:FindFirstChild("HumanoidRootPart")
					if Root and (Root.Position - MyPos).Magnitude <= 65 and Module:IsReady(Enemy) then
						Rem:FireServer((Root.Position - MyPos).Unit, Combo)
					end
				end
			end
		end

		if Settings.attackplayers and not lp:GetAttribute("PvpDisabled") then
			local CharsFolder = Workspace:FindFirstChild("Characters")
			local MyChar = lp.Character
			if CharsFolder then
				for _, V in ipairs(CharsFolder:GetChildren()) do
					if V ~= MyChar then
						local Root = V:FindFirstChild("HumanoidRootPart") or V.PrimaryPart
						if Root and (Root.Position - MyPos).Magnitude <= 65 then
							local Plr = Players:GetPlayerFromCharacter(V)
							if Plr and (Settings.AutoKillPlayerinTrial or CheckPlayerAlly(Plr)) then Rem:FireServer((Root.Position - MyPos).Unit, Combo) end
						end
					end
				end
			end
		end

		if SeaBeasts then
			for _, Sb in ipairs(SeaBeasts:GetChildren()) do
				local Root = Sb:FindFirstChildOfClass("MeshPart") or Sb.PrimaryPart
				if Root and (Root.Position - MyPos).Magnitude <= 70 and Module:IsReady(Sb) then
					Rem:FireServer(Vector3.new(0.01, -500, 0.01), 1, true)
				end
			end
		end
	end

	local function ShootGun()
		local MyChar = lp and lp.Character or Character
		if not MyChar then return end
		local Tool = MyChar:FindFirstChildOfClass("Tool")
		if not Tool or Tool.Parent ~= MyChar then return end
		Tool.Enabled = true

		local Name = Tool.Name
		local IsOverheat = Name == "Dragonstorm" or ShootStyles[Name] == "Overheat"
		if IsOverheat then
			Tool:SetAttribute("IsReloading_Client", false)
			Tool:SetAttribute("LocalShotsLeft", 100)
			Tool:SetAttribute("LocalOverheat", 0)
		end

		if GunDebounce > tick() then
			if not Tool.Enabled then GunDebounce = 0 else return end
		end

		local Hrp = GetMyHRP()
		if not Hrp then return end
		local MyPos = Hrp.Position

		local WData; pcall(function() WData = CombatUtils:GetWeaponData(Name) end)
		local SType = (WData and WData.ShootType) or ShootStyles[Name] or "Normal"
		local SStyle = (WData and WData.ShootStyle) or ""

		if IsOverheat or SStyle == "Gatling" then
			local IsSingle = tostring(Settings.DragonstormMode or ""):find("Single") ~= nil
			local Range = math.max(400, (WData and tonumber(WData.Range)) or 400)

			UpdateGunHits(Range, true, true)

			if CurrentTarget and typeof(CurrentTarget) == "Instance" and CurrentTarget:IsDescendantOf(workspace) then
				local Root = CurrentTarget:IsA("BasePart") and CurrentTarget or CurrentTarget:FindFirstChild("HumanoidRootPart") or CurrentTarget:FindFirstChildWhichIsA("BasePart") or (CurrentTarget:IsA("Model") and CurrentTarget.PrimaryPart)
				if Root and (MyPos - Root.Position).Magnitude <= Range then
					local InList = false
					for _, H in ipairs(Hits) do
						if (type(H) == "table" and H[2] or H) == Root then InList = true; break end
					end
					if not InList then table.insert(Hits, 1, {CurrentTarget, Root}) end
				end
			end

			if #Hits == 0 then return end
			GunDebounce = tick() + 0.05

			if IsSingle then
				local Pos, Primary = ConvertToGunTarget()
				if not Primary and Hits[1] then
					local H = Hits[1]
					Primary = type(H) == "table" and H[2] or (typeof(H) == "Instance" and H)
					Pos = Primary and Primary.Position
				end
				if not Primary then return end
				Tool:SetAttribute("LocalTotalShots", (Tool:GetAttribute("LocalTotalShots") or 0) + 1)
				FireValidator()
				if ShootGunRemote then ShootGunRemote:FireServer(Pos, {Primary}) end
			else
				local Targets, Seen = {}, {}
				if CurrentTarget and typeof(CurrentTarget) == "Instance" and CurrentTarget:IsDescendantOf(workspace) then
					local Root = CurrentTarget:IsA("BasePart") and CurrentTarget
						or CurrentTarget:FindFirstChild("HumanoidRootPart")
						or CurrentTarget:FindFirstChildWhichIsA("BasePart")
						or (CurrentTarget:IsA("Model") and CurrentTarget.PrimaryPart)
					if Root and (MyPos - Root.Position).Magnitude <= Range then
						Seen[Root] = true
						Targets[#Targets+1] = Root
					end
				end
				for _, H in ipairs(Hits) do
					if #Targets >= 8 then break end
					local Part = type(H) == "table" and H[2] or (typeof(H) == "Instance" and H:IsA("BasePart") and H)
					if Part and Part:IsDescendantOf(workspace) and not Seen[Part] then
						local Hum = Part.Parent and Part.Parent:FindFirstChildOfClass("Humanoid")
						if not Hum or Hum.Health > 0 then
							Seen[Part] = true
							Targets[#Targets+1] = Part
						end
					end
				end
				if #Targets == 0 then return end
				Tool:SetAttribute("LocalTotalShots", (Tool:GetAttribute("LocalTotalShots") or 0) + #Targets)
				FireValidator()
				if ShootGunRemote then
					for _, Tp in ipairs(Targets) do ShootGunRemote:FireServer(Tp.Position, {Tp}) end
				end
			end

		elseif SType == "Projectile" or Name == "Cannon" or Name == "Bazooka"
		    or SType == "Custom" or Name == "Skull Guitar"then
			UpdateGunHits(250, true, true)
			local Pos, Primary = ConvertToGunTarget()
			if not Primary then return end
			GunDebounce = tick() + ((WData and tonumber(WData.Cooldown)) or (SType == "Projectile" and 3.5 or 1.5))
			ExecuteGunShot(Tool, Pos, Primary)
		else
			UpdateGunHits(200, false, true)
			if #Hits == 0 then return end
			local Pos, Primary = ConvertToGunTarget()
			if not Primary then return end
			GunDebounce = tick() + ((WData and tonumber(WData.Cooldown)) or 0.4)
			ExecuteGunShot(Tool, Pos, Primary)
		end
	end

	local function CustomShoot(TargetPos, TargetPart)
		local Tool = Character and Character:FindFirstChildOfClass("Tool")
		if not Tool then return end
		if not TargetPart and Enemies then
			local Closest = 50
			for _, Enemy in ipairs(Enemies:GetChildren()) do
				if not Enemy:GetAttribute("IsBoat") then
					local Hrp2 = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
					if Hrp2 and Module:IsReady(Enemy) then
						local D = (Hrp2.Position - TargetPos).Magnitude
						if D < Closest then Closest = D; TargetPart = Hrp2 end
					end
				end
			end
		end
		ExecuteGunShot(Tool, TargetPos, TargetPart)
	end

	local function GetCombo(Now)
		local Combo = (Now - ComboTime) <= 0.5 and LastCombo or 0
		Combo = Combo >= 5 and 1 or (Combo + 1)
		ComboTime = Now
		LastCombo = Combo
		return Combo
	end

	local function GetFruitFromBackpack()
		local bp = lp and lp:FindFirstChild("Backpack")
		if not bp then return nil end
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and t.ToolTip == "Blox Fruit" and t:FindFirstChild("LeftClickRemote") then
				return t
			end
		end
		return nil
	end

	local function FastAttackFunc()
		local Now = tick()
		local MyChar = lp.Character or Character
		if not MyChar then return end

		local Tool = MyChar:FindFirstChildOfClass("Tool")
		local ToolType = Tool and Tool.ToolTip or nil

		if (Settings.DoubleAttack or Settings.FruitMagic) then
			local BackpackFruit = GetFruitFromBackpack()
			if BackpackFruit and BackpackFruit:FindFirstChild("LeftClickRemote") then
				if RemoteFruits and RemoteFruits[BackpackFruit.Name] then
					UseM1Fruit(LastCombo or 1, BackpackFruit)
				else
					pcall(function() BackpackFruit.LeftClickRemote:FireServer(Vector3.new(0.01, -500, 0.01), 1, true) end)
				end
			end
		end

		if not Tool then
			if (Settings.DoubleAttack or Settings.FruitMagic) then
				local BackpackFruit = GetFruitFromBackpack()
				if BackpackFruit then Tool = BackpackFruit; ToolType = "Blox Fruit" end
			end
			if not Tool then return end
		end

		if not ToolType or ToolType == "" or not ValidTools[ToolType] then
			pcall(function()
				local WName = CombatUtils:GetWeaponName(Tool)
				local WData = CombatUtils:GetWeaponData(WName)
				if WData and WData.WeaponType then ToolType = WData.WeaponType end
			end)
			if not ToolType or not ValidTools[ToolType] then ToolType = "Melee" end
		end

		if not ValidTools[ToolType] then return end

		local ToolCooldown = Tool:FindFirstChild("Cooldown") and Tool.Cooldown.Value or 0.3
		local Delay = tonumber(Settings.FastAttackDelay) or 0
		if Now - LastAttack < (Delay > 0 and Delay or ToolCooldown) then return end

		local Mode = Settings.FastSettings

		if Mode == "Fast Attack" then
			if ToolType == "Gun" then
				if Settings.AutoAttackGun ~= false then ShootGun() end
				return
			end

			local IsFruit = ToolType == "Blox Fruit"
			local HasRemote = Tool:FindFirstChild("LeftClickRemote") ~= nil

			if IsFruit and not NormalFruits[Tool.Name] then
				local Combo = GetCombo(Now)
				LastAttack = Now + (Combo >= 4 and ToolCooldown/2 or 0)
				if HasRemote then
					if RemoteFruits and RemoteFruits[Tool.Name] then
						UseM1Fruit(Combo, Tool)
					else
						if Settings.DoubleAttack or Settings.FruitMagic or MyChar:FindFirstChildOfClass("Tool") == Tool then
							pcall(function() Tool.LeftClickRemote:FireServer(Vector3.new(0.01, -500, 0.01), 1, true) end)
						end
					end
				end
			else
				LastAttack = Now
				local HitList = GetHits(IsFruit and HasRemote, 80)
				if #HitList > 0 then
					RegisterAttack:FireServer(0)
					if not Settings.RemoveAnimationFast then
						pcall(function()
							local Hum = MyChar:FindFirstChildOfClass("Humanoid")
							local Animator = Hum and Hum:FindFirstChildOfClass("Animator")
							local Anim = AttackAnimInstance
							if not (Animator and Anim) then return end
							if not CachedAnimTrack or CachedAnimator ~= Animator then
								CachedAnimTrack = Animator:LoadAnimation(Anim)
								CachedAnimator = Animator
							end
							CachedAnimTrack:Play(0.05, 1, 2.5)
							CachedAnimTrack.TimePosition = 0.01
						end)
					end
					local First = table.remove(HitList, 1)
					if First and First[2] and RegisterHit then RegisterHit:FireServer(First[2], HitList) end
				end
			end

			if (Settings.DoubleAttack or Settings.FruitMagic) and IsFruit then
				local BackpackFruit = GetFruitFromBackpack()
				if BackpackFruit and BackpackFruit ~= Tool and BackpackFruit:FindFirstChild("LeftClickRemote") then
					if RemoteFruits and RemoteFruits[BackpackFruit.Name] then
						UseM1Fruit(LastCombo or 1, BackpackFruit)
					else
						pcall(function() BackpackFruit.LeftClickRemote:FireServer(Vector3.new(0.01, -500, 0.01), 1, true) end)
					end
				end
			end

		elseif Mode == "Legit Attack" then
			LastAttack = Now
			if ToolType == "Gun" then
				if Settings.AutoAttackGun ~= false then ShootGun() end
				return
			end

			local IsFruit = ToolType == "Blox Fruit"
			local HasRemote = Tool:FindFirstChild("LeftClickRemote") ~= nil

			if IsFruit and HasRemote and not NormalFruits[Tool.Name] then
				local Combo = GetCombo(Now)
				UseM1Fruit(Combo, Tool)
			else
				local Eq = MyChar:FindFirstChild("EquippedWeapon")
				if Eq then
					for _, C in ipairs(Eq:GetDescendants()) do
						if C:IsA("BasePart") and C.Size.X ~= 60 then
							C.Size = Vector3.new(60, 60, 60)
							C.CanCollide = false
							C.Massless = true
						end
					end
				end

				local Hrp3 = GetMyHRP()
				local MyPos3 = Hrp3 and Hrp3.Position

				local function ProcessTarget(V)
					local Root = V.PrimaryPart or V:FindFirstChild("HumanoidRootPart")
					if not Root or not MyPos3 or (Root.Position - MyPos3).Magnitude > 65 then return end
					local Body = V:FindFirstChild("UpperTorso") or V:FindFirstChild("Torso") or V:FindFirstChild("Head") or Root
					if Body and Body.Size.X ~= 70 then
						Body.Size = Vector3.new(70, 70, 70)
						Body.Transparency = 1
						Body.CanCollide = false
						Body.Massless = true
					end
					if Tool and Tool.Parent == MyChar then pcall(function() Tool:Activate() end) end
					CombatController:Attack(Tool)
				end

				if Enemies then
					for _, V in ipairs(Enemies:GetChildren()) do
						if Module:IsReady(V) then ProcessTarget(V) end
					end
				end

				if Settings.attackplayers and not lp:GetAttribute("PvpDisabled") then
					local CharsFolder = Workspace:FindFirstChild("Characters")
					if CharsFolder then
						for _, V in ipairs(CharsFolder:GetChildren()) do
							if V ~= MyChar then
								local Plr = Players:GetPlayerFromCharacter(V)
								if Plr and (Settings.AutoKillPlayerinTrial or CheckPlayerAlly(Plr)) then ProcessTarget(V) end
							end
						end
					end
				end
			end
		end
	end

	return {
		Attack = FastAttackFunc,
		ShootGun = ShootGun,
		CustomShoot = CustomShoot,
		GetHits = GetHits,
		CurrentTarget = function(V) CurrentTarget = V end,
		MaxHits = function(V) MaxHits = V end,
	}
end)()

local FastAttack = Module.FastAttack
local ShootGun = FastAttack.ShootGun
local CustomShoot = FastAttack.CustomShoot

Module.ServerStatus = {
	GetFruitStock = function()
		local function Parse(isMirage)
			isMirage = (isMirage == true)
			local ok, data = pcall(function() return CommF_:InvokeServer("GetFruits", isMirage) end)
			if not ok then data = nil end
			local list = {}
			local t = type(data) == "table" and data.RestockIn or ((isMirage and 7200 or 14400) - os.time() % (isMirage and 7200 or 14400))
			if type(data) == "table" then
				for _, v in pairs(data) do
					if type(v) == "table" and (v.OnSale or v.InStock) then
						local name = tostring(v.Name or "Unknown"):gsub("%-.*", "")
						list[#list + 1] = string.format("[*] %s - $%s", name, (tostring(v.Price or 0):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")))
					end
				end
			end
			local h, m, s = math.floor(t / 3600), math.floor(t % 3600 / 60), t % 60
			local timeStr = h > 0 and string.format("%dh %dm %ds", h, m, s) or m > 0 and string.format("%dm %ds", m, s) or (s .. "s")
			return timeStr, #list > 0 and table.concat(list, "\n") or "No fruits in stock"
		end
		local nTime, nStock = Parse(false)
		local mTime, mStock = Parse(true)
		local D = string.rep("-", 18)
		return string.format("Normal Dealer\n%s\nRestock: %s\n\n%s\n\nMirage Dealer\n%s\nRestock: %s\n\n%s", D, nTime, nStock, D, mTime, mStock)
	end
}
local ST = Module.ServerStatus
Module.DataList = {
	BonesList = { ["Reborn Skeleton"] = true, ["Living Zombie"] = true, ["Demonic Soul"] = true, ["Posessed Mummy"] = true },
	CakesList = { ["Head Baker"] = true, ["Baking Staff"] = true, ["Cake Guard"] = true, ["Cookie Crafter"] = true },
	RaceList = { ["Fishman"] = CFrame.new(28224.057, 14889.427, -210.587), ["Human"] = CFrame.new(29237.295, 14889.427, -206.950), ["Cyborg"] = CFrame.new(28492.414, 14894.427, -422.110), ["Skypiea"] = CFrame.new(28967.408, 14918.075, 234.312), ["Ghoul"] = CFrame.new(28672.721, 14889.128, 454.596), ["Mink"] = CFrame.new(29020.660, 14889.427, -379.268) },
	HumanRace = { ["Orbitus"] = true, ["Diamond"] = true, ["Jeremy"] = true },
	TyrantList = { ["Serpent Hunter"] = true, ["Skull Slayer"] = true, ["Isle Champion"] = true, ["Sun-kissed Warrior"] = true }
}
Module.Utilities = (function()
	local Util = {
		ActiveTweens = {},
		SpawnCache = {},
		MobCycle = {},
		NextSpawnCooldown = {},
		OrbitAngle = 0,
		OrbitSpeed = 3,
		LastTick = tick()
	}
	function Util:GetFarmCFrame(eroot)
		if not eroot then return nil end
		local method = Settings.PosMethod or "Above"
		local pos = eroot.Position
		local equipped = Character and Character:FindFirstChildOfClass("Tool")
		local isFruit = equipped and equipped.ToolTip == "Blox Fruit"
		local dist = tonumber(Settings.PosY) or (isFruit and 18 or 18)
		dist = math.clamp(dist, 3, 30)

		if method == "Orbit" then
			local now = tick()
			local dt = now - self.LastTick
			self.LastTick = now
			self.OrbitAngle = self.OrbitAngle + self.OrbitSpeed * dt
			local radius = tonumber(Settings.CircleRadius) or (isFruit and 6 or dist)
			local x = math.cos(self.OrbitAngle) * radius
			local z = math.sin(self.OrbitAngle) * radius
			local targetPos = pos + Vector3.new(x, dist, z)
			return CFrame.new(targetPos)
		else
			local targetPos = pos + Vector3.new(0, dist, 0.5)
			return CFrame.new(targetPos)
		end
	end

	function Util:GetDistance(Pos)
		if typeof(Pos) == "CFrame" then
			return lp:DistanceFromCharacter(Pos["Position"])
		elseif typeof(Pos) == "Vector3" then
			return lp:DistanceFromCharacter(Pos)
		end
		return
	end

	function Util:AutoHaki()
		if not lp.Character:HasTag("Buso") and PlrMoney.Value >= 25000 then
			CommF_:InvokeServer("BuyHaki", "Buso")
		elseif lp.Character:HasTag("Buso") and not lp.Character:FindFirstChild("HasBuso") then
			CommF_:InvokeServer("Buso")
		end
	end

	function Util:CheckToolName(Tool)
		local Bag = lp and lp.Backpack
		if Character then return Character:FindFirstChild(Tool) or Bag:FindFirstChild(Tool) end
		return
	end

	local AllowedFruits = {
		["Rocket-Rocket"] = 1, ["Rocket"] = 1,
		["Spin-Spin"] = 2, ["Spin"] = 2,
		["Blade-Blade"] = 3, ["Blade"] = 3, ["Chop-Chop"] = 3, ["Chop"] = 3,
		["Spring-Spring"] = 4, ["Spring"] = 4,
		["Bomb-Bomb"] = 5, ["Bomb"] = 5,
		["Smoke-Smoke"] = 6, ["Smoke"] = 6,
		["Spike-Spike"] = 7, ["Spike"] = 7,
		["Flame-Flame"] = 8, ["Flame"] = 8,
		["Falcon-Falcon"] = 9, ["Falcon"] = 9,
		["Ice-Ice"] = 10, ["Ice"] = 10,
		["Sand-Sand"] = 11, ["Sand"] = 11,
		["Dark-Dark"] = 12, ["Dark"] = 12,
		["Diamond-Diamond"] = 13, ["Diamond"] = 13,
		["Light-Light"] = 14, ["Light"] = 14,
		["Ghost-Ghost"] = 15, ["Ghost"] = 15,
		["Rubber-Rubber"] = 16, ["Rubber"] = 16,
		["Barrier-Barrier"] = 17, ["Barrier"] = 17,
		["Magma-Magma"] = 18, ["Magma"] = 18,
		["Quake-Quake"] = 19, ["Quake"] = 19,
		["Human-Human: Buddha"] = 20, ["Buddha-Buddha"] = 20, ["Buddha"] = 20,
		["Love-Love"] = 21, ["Love"] = 21,
		["Spider-Spider"] = 22, ["Spider"] = 22,
		["Sound-Sound"] = 23, ["Sound"] = 23,
		["Phoenix-Phoenix"] = 24, ["Phoenix"] = 24,
		["Portal-Portal"] = 25, ["Portal"] = 25,
		["Rumble-Rumble"] = 26, ["Rumble"] = 26,
		["Pain-Pain"] = 27, ["Pain"] = 27,
		["Blizzard-Blizzard"] = 28, ["Blizzard"] = 28,
		["Gravity-Gravity"] = 29, ["Gravity"] = 29,
		["Mammoth-Mammoth"] = 30, ["Mammoth"] = 30,
		["T-Rex-T-Rex"] = 31, ["T-Rex"] = 31,
		["Dough-Dough"] = 32, ["Dough"] = 32,
		["Shadow-Shadow"] = 33, ["Shadow"] = 33,
		["Venom-Venom"] = 34, ["Venom"] = 34,
		["Control-Control"] = 35, ["Control"] = 35,
		["Gas-Gas"] = 36, ["Gas"] = 36,
		["Spirit-Spirit"] = 37, ["Spirit"] = 37,
		["Dragon-Dragon"] = 38, ["Dragon"] = 38,
		["Leopard-Leopard"] = 39, ["Leopard"] = 39,
		["Yeti-Yeti"] = 40, ["Yeti"] = 40,
		["Kitsune-Kitsune"] = 41, ["Kitsune"] = 41,
		["Dragon (East)-Dragon (East)"] = 42,
		["Dragon (West)-Dragon (West)"] = 43,
	}

	function Util:Checkfruit(only1M)
		local Bag = lp and lp.Backpack
		local char = lp and lp.Character
		local List = {}
		if Bag then table.insert(List, Bag:GetChildren()) end
		if char then table.insert(List, char:GetChildren()) end
		for _, v in ipairs(List) do
			for _, x in pairs(v) do
				if x:IsA("Tool") then
					if x:FindFirstChild("EatRemote") or x:FindFirstChild("DropRemote") or x:GetAttribute("IsPhysical") or x:GetAttribute("Fruit") or (x.ToolTip ~= "Blox Fruit" and string.find(x.Name, "Fruit")) then
						if only1M then
							local clean = x.Name:gsub(" Fruit$", "")
							local short = clean:match("^(.-)%-") or clean
							local suffix = clean:match("%-(.+)$") or clean
							local rank = AllowedFruits[clean] or AllowedFruits[x.Name] or AllowedFruits[short] or AllowedFruits[suffix]
							if not rank then
								for k, r in pairs(AllowedFruits) do
									if x.Name:find(k, 1, true) or k:find(clean, 1, true) then
										rank = r
										break
									end
								end
							end
							if rank and rank >= 19 then
								return x.Name, x
							end
						else
							return x.Name, x
						end
					end
				end
			end
		end
		return nil
	end

	function Util:EquipTool(Tool)
		local Bag = lp and lp.Backpack
		if Bag and Humanoid and Bag:FindFirstChild(Tool) then
			Humanoid:EquipTool(Bag[Tool])
		end
	end

	function Util:EquipWeapon(Name)
		local Weapon = Name or Settings.SelectWeapon
		local Bag = lp and lp.Backpack
		for _, v in ipairs(Bag:GetChildren()) do
			if v and v:IsA("Tool") and v.ToolTip == Weapon then
				self:EquipTool(v.Name)
				return true
			end
		end
		return
	end

	local function GetParsedInventory()
		local Success, Result = pcall(function()
			return Net3:RemoteFunction("GetAllItemValues"):InvokeServer()
		end)
		if not Success or not Result then return {} end
		local Grouped = {}
		for _, ItemData in next, Result do
			local Key = tostring(ItemData.ItemId) .. "_" .. tostring(ItemData.NetworkedUID)
			Grouped[Key] = Grouped[Key] or {
				ItemId = ItemData.ItemId,
				UID = ItemData.NetworkedUID,
				Attributes = {}
			}
			if ItemData.Value ~= nil then
				Grouped[Key].Attributes[ItemData.Key] = ItemData.Value
			end
		end
		local Parsed = {}
		for _, GroupItem in next, Grouped do
			local ItemName
			local MatchSuccess, Match = pcall(function()
				return ItemConfig.match(GroupItem.ItemId)
			end)
			if MatchSuccess and Match and Match:isOk() then
				local Data = Match:unwrap()
				if Data and Data.Index and Data.Index.DebugLabel then ItemName = tostring(Data.Index.DebugLabel) end
			end
			local CleanName = ItemName and (ItemName:match("^(.-)%s*%[") or ItemName)
			if CleanName then CleanName = CleanName:gsub("^%-%-%s*", "") end
			local Tag = ItemName and (ItemName:match("%[(.-)%]") or "") or ""
			table.insert(Parsed, {
				Name = CleanName or "",
				RawName = ItemName or "",
				Tag = Tag,
				ItemId = GroupItem.ItemId,
				UID = GroupItem.UID,
				Attributes = GroupItem.Attributes
			})
		end
		return Parsed
	end
	Util.GetParsedInventory = GetParsedInventory

	function Util:CheckInventory(Action, Name, Value)
		local items = GetParsedInventory()
		local lowerName = string.lower(Name or "")
		for _, item in ipairs(items) do
			if string.lower(item.Name) == lowerName then
				local Attr = item.Attributes
				if Action == "Material" then
					return Attr.Quantity or 0
				elseif Action == "Moveset" then
					return Attr.Mastery or 0
				elseif Action == "Mastery" then
					return (Attr.Mastery or 0) >= (Value or 0)
				end
			end
		end
		return (Action == "Material" or Action == "Sword") and 0 or false
	end

	function Module:CheckInventory(Name)
		local items = GetParsedInventory()
		for _, item in ipairs(items) do
			if item.Name == Name and item.Attributes.IsOwned == true then
				return {
					Name = item.Name,
					ItemId = item.ItemId,
					UID = item.UID,
					Quantity = item.Attributes.Quantity,
					Mastery = item.Attributes.Mastery,
					IsOwned = item.Attributes.IsOwned,
					IsEquipped = item.Attributes.IsEquipped,
					Attributes = item.Attributes
				}
			end
		end
		return nil
	end

	function Util:GetConnectMon(Single, List)
		local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local Nearest, Minimum = nil, math.huge
		local IsTable = type(Single) == "table"
		local IsString = type(Single) == "string"
		if List and not HRP then return nil end

		local EnemyFolders = {}
		if Enemies then table.insert(EnemyFolders, Enemies) end
		table.insert(EnemyFolders, ReplicatedStorage)

		for _, Folder in next, EnemyFolders do
			for _, Enemy in next, Folder:GetChildren() do
				local Match = false
				if IsString then
					Match = string.lower(Enemy.Name) == string.lower(Single)
				elseif IsTable then
					Match = Single[Enemy.Name] == true or table.find(Single, Enemy.Name) ~= nil
					if not Match then
						for _, TargetName in next, Single do
							if typeof(TargetName) == "string" and string.lower(TargetName) == string.lower(Enemy.Name) then
								Match = true
								break
							end
						end
					end
				end
				if Match then
					local IsInWorkspace = Enemy:IsDescendantOf(Workspace)
					local IsInRS = Enemy.Parent == ReplicatedStorage or Enemy:IsDescendantOf(ReplicatedStorage)
					local Ready = (IsInWorkspace and Module:IsReady(Enemy)) or
						(IsInRS and Enemy:FindFirstChild("HumanoidRootPart") ~= nil)
					if Ready then
						if not List then return Enemy end
						local RootPart = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
						if RootPart then
							local Distance = (HRP.Position - RootPart.Position).Magnitude
							if Distance < Minimum then
								Minimum, Nearest = Distance, Enemy
							end
						end
					end
				end
			end
		end
		return Nearest
	end

	function Util:CheckMon(Name) return self:GetConnectMon(Name) ~= nil end
	function Util:GetEnemies(Name) return self:GetConnectMon(Name, true) end

	local BRING_TAG = "QuantumBringTag"
	Util.BringCache = {}
	local ActiveBringMobs = {}
	local LastBringTime = 0
	local LastSimRadiusSet = 0

	function Util:BringEnemies(Mon)
		if not Settings.BringMonster then return end
		local MyHrp = Character and Character:FindFirstChild("HumanoidRootPart")
		local MonHrp = Mon and (Mon:FindFirstChild("HumanoidRootPart") or Mon.PrimaryPart)
		if not MyHrp or not MonHrp then return end

		local Now = tick()
		if Now - LastBringTime < 0.4 then return end
		LastBringTime = Now

		local Radius = tonumber(Settings.BringMonsterRadius) or 350
		local SimRad = math.clamp(Radius + 50, 100, 500)

		if Now - LastSimRadiusSet > 3 then
			LastSimRadiusSet = Now
			pcall(function()
				sethiddenproperty(lp, "SimulationRadius", SimRad)
			end)
		end

		Util.BringCache[Mon.Name] = MonHrp.CFrame

		local ActiveCount = 0
		for enemyInst in pairs(ActiveBringMobs) do
			local Hum = enemyInst.Parent and enemyInst:FindFirstChildOfClass("Humanoid")
			if not enemyInst.Parent or not Hum or Hum.Health <= 0 then
				ActiveBringMobs[enemyInst] = nil
				pcall(function() enemyInst:RemoveTag(BRING_TAG) end)
			else
				ActiveCount = ActiveCount + 1
			end
		end
		if ActiveCount >= 6 then return end

		local NearbyPlayerPositions = {}
		for _, Plr in ipairs(Players:GetPlayers()) do
			if Plr ~= lp then
				local PlrChar = Plr.Character
				local PlrHrp = PlrChar and (PlrChar:FindFirstChild("HumanoidRootPart") or PlrChar.PrimaryPart)
				if PlrHrp then
					table.insert(NearbyPlayerPositions, PlrHrp.Position)
				end
			end
		end

		local EnemyFolder = Enemies or Workspace:FindFirstChild("Enemies")
		if not EnemyFolder then return end

		local TaggedThisCycle = 0
		local MonHrpPos = MonHrp.Position
		local MyHrpPos = MyHrp.Position
		local EnemyChildren = EnemyFolder:GetChildren()

		for i = 1, #EnemyChildren do
			local Enemy = EnemyChildren[i]
			if Enemy ~= Mon and Enemy.Name == Mon.Name and not ActiveBringMobs[Enemy] and not Enemy:HasTag(BRING_TAG) and Module:IsReady(Enemy) then
				local RootPart = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
				if RootPart then
					local Pos = RootPart.Position
					if (Pos - MonHrpPos).Magnitude <= Radius and (Pos - MyHrpPos).Magnitude <= Radius then
						local IsNearPlayer = false
						for j = 1, #NearbyPlayerPositions do
							if (Pos - NearbyPlayerPositions[j]).Magnitude <= 55 then
								IsNearPlayer = true
								break
							end
						end
						if not IsNearPlayer then
							ActiveBringMobs[Enemy] = true
							Enemy:AddTag(BRING_TAG)
							TaggedThisCycle = TaggedThisCycle + 1
							if TaggedThisCycle >= 3 or (ActiveCount + TaggedThisCycle) >= 6 then break end
						end
					end
				end
			end
		end
	end

	CollectionService:GetInstanceAddedSignal(BRING_TAG):Connect(function(Enemy)
		_spawn(function()
			local RootPart = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
			local EnemyHum = Enemy:FindFirstChildOfClass("Humanoid")
			if not RootPart or not EnemyHum then
				ActiveBringMobs[Enemy] = nil
				pcall(function() Enemy:RemoveTag(BRING_TAG) end)
				return
			end

			local EnemyName = Enemy.Name
			local BodyPos = RootPart:FindFirstChild("BringBodyPos")
			if not BodyPos then
				BodyPos = Instance.new("BodyPosition")
				BodyPos.Name = "BringBodyPos"
				BodyPos.MaxForce = Vector3.new(1e6, 1e6, 1e6)
				BodyPos.P = 8000
				BodyPos.D = 600
				BodyPos.Position = RootPart.Position
				BodyPos.Parent = RootPart
			end

			local EnemyParts = {}
			for _, Part in ipairs(Enemy:GetChildren()) do
				if Part:IsA("BasePart") then
					Part.CanCollide = false
					table.insert(EnemyParts, Part)
				end
			end

			local MaxLifetime = tick() + 25
			local MissedTicks = 0
			local LastCollisionRefresh = 0

			while Settings.BringMonster and Enemy.Parent and RootPart.Parent and EnemyHum.Health > 0 and Enemy:HasTag(BRING_TAG) and tick() < MaxLifetime do
				local Now = tick()
				local PlayerChar = lp.Character
				local PlayerRootPart = PlayerChar and PlayerChar:FindFirstChild("HumanoidRootPart")
				local Target = Util.BringCache and Util.BringCache[EnemyName]
				local MaxRadius = tonumber(Settings.BringMonsterRadius) or 350

				if PlayerRootPart and Target then
					local TargetPos = typeof(Target) == "CFrame" and Target.Position or Target
					local DistToPlayer = (PlayerRootPart.Position - RootPart.Position).Magnitude
					if DistToPlayer <= MaxRadius + 50 then
						MissedTicks = 0
						if Now - LastCollisionRefresh > 1 then
							LastCollisionRefresh = Now
							for i = 1, #EnemyParts do
								local Part = EnemyParts[i]
								if Part.Parent and Part.CanCollide then
									Part.CanCollide = false
								end
							end
						end
						if (BodyPos.Position - TargetPos).Magnitude > 0.5 then
							BodyPos.Position = TargetPos
						end
					else
						MissedTicks = MissedTicks + 1
					end
				else
					MissedTicks = MissedTicks + 1
				end

				if MissedTicks > 15 then break end
				task.wait(0.1)
			end

			ActiveBringMobs[Enemy] = nil
			pcall(function()
				if BodyPos and BodyPos.Parent then BodyPos:Destroy() end
				if Enemy:HasTag(BRING_TAG) then Enemy:RemoveTag(BRING_TAG) end
				for i = 1, #EnemyParts do
					local Part = EnemyParts[i]
					if Part.Parent then Part.CanCollide = true end
				end
			end)
		end)
	end)
	function Util:BuildSpawnCache()
		if self.SpawnCacheBuilt then return end
		local Folder = ReplicatedStorage:FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")
		if not Folder then return end
		self.SpawnCacheBuilt = true
		for _, v in next, Folder:GetChildren() do
			if v:IsA("BasePart") then
				self.SpawnCache[v.Name] = self.SpawnCache[v.Name] or {}
				table.insert(self.SpawnCache[v.Name], v.CFrame)
			end
		end
	end
	function Util:GetSpawnList(MobName)
		if type(MobName) ~= "string" then return nil end
		self:BuildSpawnCache()
		local List = self.SpawnCache[MobName]
		if List and #List > 0 then return List end
		-- [Fix] fallback: live spawn parts in _WorldOrigin.EnemySpawns (matched by mob name)
		local WO = Workspace:FindFirstChild("_WorldOrigin")
		local Spawns = WO and WO:FindFirstChild("EnemySpawns")
		if Spawns then
			local Low, Found = string.lower(MobName), {}
			for _, v in next, Spawns:GetChildren() do
				if v:IsA("BasePart") and string.find(string.lower(v.Name), Low, 1, true) then
					table.insert(Found, v.CFrame)
				end
			end
			if #Found > 0 then
				self.SpawnCache[MobName] = Found
				return Found
			end
		end
		return nil
	end
	function Util:MobsNextSpawn(Mobs)
		if Util.NextSpawnCooldown[Mobs] then return task.wait() end
		Util.NextSpawnCooldown[Mobs] = true
		task.wait(1)
		local List = Util:GetSpawnList(type(Mobs) == "table" and Mobs[1] or Mobs)
		if not List or #List == 0 then
			Util.NextSpawnCooldown[Mobs] = nil
			return
		end
		Util.MobCycle[Mobs] = (Util.MobCycle[Mobs] or 0) % #List + 1
		local Pos = List[Util.MobCycle[Mobs]].Position
		Tween:topos(CFrame.new(Pos + Vector3.new(0, math.max(tonumber(Settings.PosY) or 15, 1), 0)))
		task.delay(1, function() Util.NextSpawnCooldown[Mobs] = nil end)
		return self:GetEnemies({ Mobs })
	end
	function Util:StartQuest(Title, String, Position)
		if Settings.BypassGetQuest then
			CommF_:InvokeServer("StartQuest", Title, String)
			task.wait(0.3)
			return
		end
		local PlayerChar = lp.Character
		local PlayerRP = PlayerChar and PlayerChar:FindFirstChild("HumanoidRootPart")
		if PlayerRP and self:GetDistance(Position) <= 25 then
			CommF_:InvokeServer("StartQuest", Title, String)
			task.wait(0.5)
		else
			Tween:topos(Position)
		end
	end

	function Util:ServerHop(customDelay)
		ServerHop(customDelay)
	end

	function Util:Rejoin()
		Rejoin()
	end

	function Util:GetLowestFruit(only1M)
		local IRS = ReplicatedStorage:FindFirstChild("ItemReplicationService")
		local IC = ReplicatedStorage:FindFirstChild("ItemConfig")
		if not (IRS and IC) then return nil end

		local ok1, ItemReplication = pcall(require, IRS)
		local ok2, ItemConfigMod = pcall(require, IC)
		if not (ok1 and ok2 and ItemReplication and ItemConfigMod) then return nil end

		local keys = ItemReplication.KEYS
		if not (keys and keys.QUANTITY) then return nil end

		local lowest, lowestRank = nil, math.huge
		for _, item in ipairs(ItemReplication:GetItems(keys.QUANTITY)) do
			if item.Value and item.Value > 0 then
				local matched = ItemConfigMod.match(item.ItemId)
				local ok, unwrapped = pcall(matched and matched.unwrap, matched)
				local data = (ok and unwrapped) or matched
				if data and data.Display and data.Display.Category == "Blox Fruit" then
					local storageKey = data.Index and data.Index.StorageKey
					local fruitName = storageKey or data.Display.Name or ""
					local clean = fruitName:gsub("%s*Fruit$", ""):gsub("^%-%-%s*", "")
					local short = clean:match("^(.-)%-") or clean
					local rank = AllowedFruits[fruitName] or AllowedFruits[clean] or AllowedFruits[short]
					if not rank then
						for k, r in pairs(AllowedFruits) do
							if clean:find(k, 1, true) or k:find(clean, 1, true) then
								rank = r
								break
							end
						end
					end
					if rank then
						local valid = (only1M and rank >= 19) or (not only1M and rank <= 18)
						if valid and rank < lowestRank then
							lowestRank = rank
							lowest = { Name = clean, StorageKey = fruitName, ItemId = item.ItemId, Rank = rank }
						end
					end
				end
			end
		end
		return lowest
	end
	return Util
end)()
local UtilQ = Module.Utilities
-- [Fix] Remember the quest we just accepted. Without this, a laggy / non-matching quest UI made
-- GetQuest() abandon and re-accept the same quest forever, so the character never left the NPC.
local LastQuestAccept = { Time = 0, Mob = nil, Quest = nil, Key = nil }

function HasActiveQuest()
	if GuideModule and GuideModule.Data and GuideModule.Data.QuestData then
		return true
	end
	local PG = lp and lp:FindFirstChild("PlayerGui")
	if not PG then return false end

	local Main = PG:FindFirstChild("Main")
	local QF = Main and Main:FindFirstChild("Quest")
	if QF and QF.Visible then return true end

	local Tracked = PG:FindFirstChild("TrackedQuestFrame")
	if Tracked and Tracked.Enabled then
		local Frame = Tracked:FindFirstChild("Frame")
		if Frame and Frame.Visible then
			local Desc = Frame:FindFirstChild("description")
			local Header = Frame:FindFirstChild("header")
			local TL = Header and Header:FindFirstChild("textLabel")
			if (Desc and Desc.Text and Desc.Text ~= "") or (TL and TL.Text and TL.Text ~= "") then
				return true
			end
		end
	end

	return false
end

local function ExtractMobFromText(Text)
	if not Text or Text == "" then return nil end
	local Clean = string.gsub(Text, "%s*%b()", "")
	Clean = string.gsub(Clean, "^.-:%s*", "")
	Clean = string.gsub(Clean, "^[Dd]efeat%s*", "")
	Clean = string.gsub(Clean, "^[Kk]ill%s*", "")
	Clean = string.gsub(Clean, "^%d+%s*", "")
	Clean = string.match(Clean, "^%s*(.-)%s*$")
	if Clean and Clean ~= "" then
		return (Clean:gsub("^%l", string.upper))
	end
	return nil
end

function GetActiveQuest()
	if GuideModule and GuideModule.Data and GuideModule.Data.QuestData then
		local QD = GuideModule.Data.QuestData
		if type(QD) ~= "table" then return nil end
		if type(QD.Task) == "table" then
			for K in next, QD.Task do
				return tostring(K)
			end
		end
		if QD.Name then
			return tostring(QD.Name)
		end
	end

	local PG = lp and lp:FindFirstChild("PlayerGui")
	if not PG then return nil end

	local Main = PG:FindFirstChild("Main")
	local QF = Main and Main:FindFirstChild("Quest")
	if QF and QF.Visible then
		local Container = QF:FindFirstChild("Container")
		local QT = Container and Container:FindFirstChild("QuestTitle")
		local T = QT and QT:FindFirstChild("Title")
		if T and T.Text and T.Text ~= "" then
			local C = ExtractMobFromText(T.Text)
			if C and C ~= "" then return C end
		end
	end

	local Tracked = PG:FindFirstChild("TrackedQuestFrame")
	if Tracked and Tracked.Enabled then
		local Frame = Tracked:FindFirstChild("Frame")
		if Frame and Frame.Visible then
			local Desc = Frame:FindFirstChild("description")
			if Desc and Desc.Text and Desc.Text ~= "" then
				local C = ExtractMobFromText(Desc.Text)
				if C and C ~= "" then return C end
			end
			local Header = Frame:FindFirstChild("header")
			local TL = Header and Header:FindFirstChild("textLabel")
			if TL and TL.Text and TL.Text ~= "" then
				local C = ExtractMobFromText(TL.Text)
				if C and C ~= "" then return C end
			end
		end
	end

	return nil
end

local function NormalizeMobName(Str)
	if not Str then return "" end
	local S = string.lower(tostring(Str)):gsub("%-", " "):gsub("^the%s+", ""):gsub("men$", "man"):gsub("ies$", "y")
	if S:sub(-1) == "s" and S:sub(-2) ~= "ss" then S = S:sub(1, -2) end
	return S:match("^%s*(.-)%s*$") or ""
end

local function MobMatches(A, B)
	if not A or not B then return false end
	local N1, N2 = NormalizeMobName(A), NormalizeMobName(B)
	if N1 == "" or N2 == "" then return false end
	return N1 == N2 or N1:find(N2, 1, true) ~= nil or N2:find(N1, 1, true) ~= nil
end

function VerifyQuest(TargetName)
	if not TargetName then return false end
	-- [Fix] right after StartQuest the UI / GuideModule needs a moment to update: trust the accept
	if LastQuestAccept.Mob and tick() - LastQuestAccept.Time < 2.5 then
		local Wanted = type(TargetName) == "table" and TargetName or { TargetName }
		for _, V in ipairs(Wanted) do
			if MobMatches(V, LastQuestAccept.Mob) then return true end
		end
	end
	if not HasActiveQuest() then return false end

	local Active = GetActiveQuest()
	if type(TargetName) == "table" then
		for _, V in ipairs(TargetName) do
			if Active and MobMatches(V, Active) then return true end
		end
	elseif Active and MobMatches(TargetName, Active) then
		return true
	end

	local targets = type(TargetName) == "table" and TargetName or { TargetName }
	local PG = lp and lp:FindFirstChild("PlayerGui")
	if PG then
		local Main = PG:FindFirstChild("Main")
		local QF = Main and Main:FindFirstChild("Quest")
		local T = QF and QF.Visible and QF:FindFirstChild("Container") and QF.Container:FindFirstChild("QuestTitle") and QF.Container.QuestTitle:FindFirstChild("Title")
		local TitleText = T and T.Text and string.lower(T.Text) or ""

		local Tracked = PG:FindFirstChild("TrackedQuestFrame")
		local Frame = Tracked and Tracked.Enabled and Tracked:FindFirstChild("Frame")
		local Header = Frame and Frame.Visible and Frame:FindFirstChild("header")
		local TL = Header and Header:FindFirstChild("textLabel")
		local HeaderText = TL and TL.Text and string.lower(TL.Text) or ""
		local Desc = Frame and Frame.Visible and Frame:FindFirstChild("description")
		local DescText = Desc and Desc.Text and string.lower(Desc.Text) or ""

		for _, Target in ipairs(targets) do
			local Low = string.lower(tostring(Target))
			if TitleText ~= "" and string.find(TitleText, Low, 1, true) then return true end
			if HeaderText ~= "" and string.find(HeaderText, Low, 1, true) then return true end
			if DescText ~= "" and string.find(DescText, Low, 1, true) then return true end
		end
	end

	return false
end

-- Home quest state: keep the exact quest ID/index/mob until completion or confirmed loss.
-- A transient GUI update, level-up, or boss spawn must not replace a running objective.
Module.HomeQuest = { Epoch = 0, NextAction = 0 }
function Module.HomeQuest:Reset()
    self.Epoch = self.Epoch + 1
    self.Data, self.Active, self.Pending, self.MissingSince = nil, nil, nil, nil
    self.OtherSince, self.Current, self.Maximum, self.NextAction = nil, nil, nil, 0
    self.NPC, self.Scan, self.Blocked = nil, nil, nil
    self.Provisional, self.RequestAt, self.Attempts = nil, nil, 0
    LastQuestAccept.Key, LastQuestAccept.Mob, LastQuestAccept.Time = nil, nil, 0
end

function Module.HomeQuest:Name(Text)
    if type(Text) ~= "string" then return "" end
    local S = Text:lower():gsub("<[^>]*>", " "):gsub("&nbsp;", " ")
    S = S:gsub("%(%s*%d+%s*/%s*%d+%s*%)", " "):gsub("%d+%s*/%s*%d+", " ")
    S = S:gsub("%[.-%]", " "):gsub("[%s%-]+", " "):match("^%s*(.-)%s*$")
    S = S:gsub("^.-:%s*", ""):gsub("^objective%s+", "")
    S = S:gsub("%s+lv%.?%s*%d+$", ""):gsub("%s+%d+$", "")
    S = S:gsub("^defeat%s+", ""):gsub("^kill%s+", ""):gsub("^%d+%s+", "")
    S = S:gsub("^the%s+", ""):gsub("%s+$", ""):gsub("men$", "man"):gsub("ies$", "y")
    if S:sub(-1) == "s" and S:sub(-2) ~= "ss" then S = S:sub(1, -2) end
    if S == "chief" then S = "chef" end
    return S
end

function Module.HomeQuest:Matches(A, B)
    local NA, NB = self:Name(A), self:Name(B)
    return NA ~= "" and NA == NB
end

function Module.HomeQuest:Visible(Obj, PG)
    while Obj and Obj ~= PG do
        if Obj:IsA("GuiObject") and not Obj.Visible then return false end
        if Obj:IsA("ScreenGui") and not Obj.Enabled then return false end
        Obj = Obj.Parent
    end
    return Obj == PG
end

-- Only progress belonging to the selected objective may complete that objective.
-- Unrelated counters (e.g. another quest or HUD label) are never used as its progress.
function Module.HomeQuest:Observe(Target)
    local PG = lp and lp:FindFirstChild("PlayerGui")
    local Known, Other, Unknown, Cur, Max = false, false, false, nil, nil
    local VisibleQuest, PanelCur, PanelMax = false, nil, nil
    local function Inspect(Text, InQuestPanel)
        if type(Text) ~= "string" or Text == "" then return end
        local Plain = Text:lower():gsub("<[^>]*>", " ")
        local A, B = Plain:match("(%d+)%s*/%s*(%d+)")
        A, B = tonumber(A), tonumber(B)
        local Objective = Plain:find("%f[%a]defeat%s+") or Plain:find("%f[%a]kill%s+")
        if InQuestPanel and A and B and B > 0 and A <= B then
            if not PanelCur or A < PanelCur then PanelCur, PanelMax = A, B end
        end
        if self:Matches(Text, Target) and (InQuestPanel or Objective or (A and B)) then
            Known = true
            if A and B and B > 0 and A <= B and (not Cur or A < Cur) then Cur, Max = A, B end
        elseif InQuestPanel and Objective then
            Other = true
        end
    end
    if PG then
        local Main = PG:FindFirstChild("Main")
        local QF = Main and Main:FindFirstChild("Quest")
        local Tracked = PG:FindFirstChild("TrackedQuestFrame")
        for _, Panel in pairs({MainQuest = QF, TrackedQuest = Tracked}) do
            if self:Visible(Panel, PG) then
                if Panel == QF then Unknown = true; VisibleQuest = true end
                for _, Obj in ipairs(Panel:GetDescendants()) do
                    if (Obj:IsA("TextLabel") or Obj:IsA("TextButton") or Obj:IsA("TextBox")) and self:Visible(Obj, PG) and Obj.Text ~= "" then
                        Unknown = true
                        VisibleQuest = true
                        Inspect(Obj.Text, true)
                    end
                end
            end
        end
        if not Known then
            local Now = tick()
            local Scan = self.Scan
            if not Scan or Scan.Target ~= Target or Now - Scan.Time >= 0.5 then
                local Texts = {}
                for _, Obj in ipairs(PG:GetDescendants()) do
                    if Obj:IsA("TextLabel") and Obj.Text ~= "" and Obj.Text:find("%d+%s*/%s*%d+") and self:Visible(Obj, PG) then
                        if self:Matches(Obj.Text, Target) then Texts[#Texts + 1] = Obj.Text end
                    end
                end
                Scan = { Target = Target, Time = Now, Texts = Texts }
                self.Scan = Scan
            end
            for _, Text in ipairs(Scan.Texts) do Inspect(Text, false) end
        end
    end
    -- GuideModule may still report the correct quest while the GUI is rebuilding.
    local QD = GuideModule and GuideModule.Data and GuideModule.Data.QuestData
    if type(QD) == "table" then
        local HasTask = false
        if type(QD.Task) == "table" then
            for Name in pairs(QD.Task) do
                if type(Name) == "string" then
                    HasTask = true
                    if self:Matches(Name, Target) then Known = true else Other = true end
                end
            end
        end
        if not HasTask then
            if self:Matches(QD.Name, Target) then Known = true elseif type(QD.Name) == "string" and QD.Name ~= "" then Unknown = true end
        end
    end
    -- Older GUI layouts separate the objective name from its numeric counter.
    if not Known and not Other and VisibleQuest and VerifyQuest(Target) then Known = true end
    if Known then
        if not Cur and not Other then Cur, Max = PanelCur, PanelMax end
        if Cur and Max and Cur >= Max then return "complete", Cur, Max end
        return "active", Cur, Max
    end
    if Other then return "other" end
    if Unknown or not PG then return "unknown", PanelCur, PanelMax, VisibleQuest end
    return "missing"
end

-- Reuse a still-running quest on script restart, even if the player's level has changed.
function Module.HomeQuest:LiveEnemy(Target)
    local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    if not HRP then return nil end
    local Best, Min = nil, math.huge
    for _, Enemy in ipairs(Enemies:GetChildren()) do
        if self:Matches(Enemy.Name, Target) and Module:IsReady(Enemy) then
            local Root = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
            if Root then
                local Dist = (HRP.Position - Root.Position).Magnitude
                if Dist < Min then Best, Min = Enemy, Dist end
            end
        end
    end
    return Best
end

function Module.HomeQuest:Existing()
    local Active = GetActiveQuest()
    if not Active then return nil end
    local Level = PlrLevel.Value
    if Sea_1 then
        if self:Matches(Active, "Bandit") then return {"Bandit", "BanditQuest1", 1, Level} end
        if self:Matches(Active, "Trainee") then return {"Trainee", "MarineQuest", 1, Level} end
    end
    local List = Sea_1 and QUESTS.Sea_1 or Sea_2 and QUESTS.Sea_2 or Sea_3 and QUESTS.Sea_3
    for _, Row in ipairs(List or {}) do
        if Row[1] <= Level and self:Matches(Active, Row[3]) and Row[3] ~= "Team-dependent" then
            return {Row[3], Row[4], Row[5], Level}
        end
    end
    local Bosses = Sea_1 and BossList.Sea_1 or Sea_2 and BossList.Sea_2 or Sea_3 and BossList.Sea_3
    for _, Row in ipairs(Bosses or {}) do
        if Row[1] <= Level and self:Matches(Active, Row[2]) then return {Row[2], Row[3], Row[4], Level} end
    end
end

function Module.HomeQuest:Log(Reason)
    local Now = tick()
    if self.LastLog and Now - self.LastLog < 5 then return end
    self.LastLog = Now
    warn(string.format("[Yellow Hub][Home Quest] %s | mob=%s progress=%s/%s", Reason,
        tostring(self.Data and self.Data[1]), tostring(self.Current), tostring(self.Maximum)))
end

function Module.HomeQuest:Finish(Reason)
    self:Log(Reason)
    self:Reset()
    self.NextAction = tick() + 1.5
end

function CheckBoss(SelectedBoss)
	local List = Sea_3 and BossList.Sea_3 or Sea_2 and BossList.Sea_2 or Sea_1 and BossList.Sea_1
	if not List then return nil end
	for _, V in next, List do
		if V[2] == SelectedBoss or (SelectedBoss == "Chief" and V[2] == "Chef") or (SelectedBoss == "Chef" and V[2] == "Chief") then
			return V
		end
	end
	return nil
end

function CheckQuest(LiveBossOnly)
	local MyLvl = PlrLevel.Value
    local function BossAvailable(Name)
        if LiveBossOnly then return Module.HomeQuest:LiveEnemy(Name) ~= nil end
        return UtilQ:CheckMon(Name)
    end
	if Sea_1 and MyLvl >= 1 and MyLvl <= 9 then
		local Team = tostring(lp.Team)
		if Team == "Marines" then return { "Trainee", "MarineQuest", 1, MyLvl }
		elseif Team == "Pirates" then return { "Bandit", "BanditQuest1", 1, MyLvl } end
	end
	local QuestList = Sea_1 and QUESTS.Sea_1 or Sea_2 and QUESTS.Sea_2 or Sea_3 and QUESTS.Sea_3
	if QuestList then
		for _, Data in ipairs(QuestList) do
			if MyLvl >= Data[1] and MyLvl <= Data[2] then
				if type(Data[6]) == "table" then
					for i = #Data, 6, -1 do
						local Boss = Data[i]
						if type(Boss) == "table" and (BossAvailable(Boss[1]) or (Boss[1] == "Chef" and BossAvailable("Chief"))) and MyLvl >= Boss[2] then
							return { Boss[1], Boss[3] or Data[4], Boss[4] or (Data[5] + 1), MyLvl }
						end
					end
				elseif Data[6] and (BossAvailable(Data[6]) or (Data[6] == "Chef" and BossAvailable("Chief")) or (Data[6] == "The Gorilla King" and BossAvailable("Gorilla King"))) and MyLvl >= (Data[7] or Data[1]) then
					return { Data[6], Data[4], Data[5] + 1, MyLvl }
				end
				return { Data[3], Data[4], Data[5], MyLvl }
			end
		end
	end
	return { "", "", 0, MyLvl }
end

function NPCPos(TargetMob, CurrentQuest)
	local PlayerLevelVal = PlrLevel and PlrLevel.Value or 1

	local function ExtractCFrame(Key, Info)
		if typeof(Key) == "Instance" and Key:IsDescendantOf(workspace) then
			if Key:IsA("BasePart") then return Key.CFrame end
			if Key:IsA("Model") then return Key:GetPivot() end
		elseif typeof(Key) == "CFrame" then
			return Key
		elseif typeof(Key) == "Vector3" then
			return CFrame.new(Key)
		end
		if Info and type(Info) == "table" then
			if Info.CFrame and typeof(Info.CFrame) == "CFrame" then return Info.CFrame end
			if Info.Position and typeof(Info.Position) == "Vector3" then return CFrame.new(Info.Position) end
			if Info.Position and typeof(Info.Position) == "CFrame" then return Info.Position end
		end
		return nil
	end

	if GuideModule and GuideModule.Data and GuideModule.Data.NPCList then
		pcall(function()
			if GuideModule.ChangeQuest and CurrentQuest then
				GuideModule.ChangeQuest(CurrentQuest)
			end
		end)

		if CurrentQuest then
			local QuestLow = CurrentQuest:lower()
			for k, v in next, GuideModule.Data.NPCList do
				if v and v.InternalQuestName and string.lower(v.InternalQuestName) == QuestLow then
					local TargetCFrame = ExtractCFrame(k, v)
					if TargetCFrame then return TargetCFrame end
				end
			end
		end

		for k, v in next, GuideModule.Data.NPCList do
			if v and v.Levels and table.find(v.Levels, PlayerLevelVal) then
				local TargetCFrame = ExtractCFrame(k, v)
				if TargetCFrame then return TargetCFrame end
			end
		end

		local QuestPrefix = CurrentQuest and CurrentQuest:gsub("Quest.*", ""):gsub("%d+", ""):lower() or ""
		local MobPrefix = TargetMob and TargetMob:match("^(%a+)") and TargetMob:match("^(%a+)"):lower() or ""
		for k, v in next, GuideModule.Data.NPCList do
			if v and type(v) == "table" then
				local NPCNameLower = tostring(v.NPCName or ""):lower()
				local InternalQuestLower = tostring(v.InternalQuestName or ""):lower()
				if (QuestPrefix ~= "" and (NPCNameLower:find(QuestPrefix, 1, true) or InternalQuestLower:find(QuestPrefix, 1, true))) or (MobPrefix ~= "" and #MobPrefix >= 4 and NPCNameLower:find(MobPrefix, 1, true)) then
					local TargetCFrame = ExtractCFrame(k, v)
					if TargetCFrame then return TargetCFrame end
				end
			end
		end

		local LastClosestNPC = GuideModule.Data.LastClosestNPC
		if LastClosestNPC then
			for k, v in next, GuideModule.Data.NPCList do
				if v and v.NPCName == LastClosestNPC then
					local TargetCFrame = ExtractCFrame(k, v)
					if TargetCFrame then return TargetCFrame end
				end
			end
		end
	end

	local function SearchNPCFolder(Folder)
		if not Folder then return nil end
		local QuestPrefix = CurrentQuest and CurrentQuest:gsub("Quest.*", ""):gsub("%d+", ""):lower() or ""
		local MobPrefix = TargetMob and TargetMob:match("^(%a+)") and TargetMob:match("^(%a+)"):lower() or ""
		for _, v in next, Folder:GetChildren() do
			local NPCNameLower = v.Name:lower()
			local IsMatch = false
			if QuestPrefix ~= "" and NPCNameLower:find(QuestPrefix, 1, true) and (NPCNameLower:find("quest") or NPCNameLower:find("giver")) then
				IsMatch = true
			elseif MobPrefix ~= "" and #MobPrefix >= 4 and NPCNameLower:find(MobPrefix, 1, true) then
				IsMatch = true
			elseif NPCNameLower:find("quest") and CurrentQuest and NPCNameLower:find(CurrentQuest:lower():gsub("quest.*", "")) then
				IsMatch = true
			end

			if IsMatch then
				local RootPart = v:FindFirstChild("HumanoidRootPart") or v.PrimaryPart
				if RootPart then return RootPart.CFrame end
				return v:GetPivot()
			end
		end
		return nil
	end

	local FoundCFrame = SearchNPCFolder(Workspace:FindFirstChild("NPCs")) or SearchNPCFolder(ReplicatedStorage:FindFirstChild("NPCs"))
	if FoundCFrame then return FoundCFrame end


	return nil
end

-- Returns true only for an observed active objective (or a short, bounded UI interruption).
function GetQuest(QuestData)
    local Q = Module.HomeQuest
    if not Settings.AutoFarm or (Settings.FarmMode or "Quest") ~= "Quest" then return false end
    local Now = tick()
    if not Q.Data then
        if Now < Q.NextAction then return false end
        Q.Data = QuestData or Q:Existing() or CheckQuest(true)
    end
    QuestData = Q.Data
    if not QuestData or not QuestData[2] or QuestData[2] == "" then Q:Reset(); return false end
    local TargetMob, CurrentQuest, QuestIndex = QuestData[1], QuestData[2], QuestData[3]
    local Status, Cur, Max, VisibleQuest = Q:Observe(TargetMob)
    if Status == "active" then
        Q.Active, Q.Pending, Q.MissingSince, Q.OtherSince = true, nil, nil, nil
        Q.Provisional = nil
        if Cur and Max then Q.Current, Q.Maximum = Cur, Max end
        return true
    end
    if Status == "complete" then
        -- Wait for the server/UI to clear the completed quest before another StartQuest.
        Q.Current, Q.Maximum = Cur, Max
        Q:Finish("objective completed")
        return false
    end
    if Q.Active then
        if Status == "unknown" then
            -- The quest UI exists but its text is not readable. Never abandon on this evidence.
            Q.MissingSince, Q.OtherSince = nil, nil
            if VisibleQuest then
                Q.Provisional = nil
                if Cur and Max then
                    Q.Current, Q.Maximum = Cur, Max
                    if Cur >= Max then Q:Finish("visible objective completed"); return false end
                end
            elseif Q.Provisional and Now >= Q.Provisional then
                Q:Finish("quest not confirmed after request"); return false
            end
            Q:Log("quest data temporarily unclear; keeping current objective")
            return true
        elseif Status == "other" then
            Q.MissingSince = nil
            Q.OtherSince = Q.OtherSince or Now
            if Now - Q.OtherSince < 4 then return true end
            Q:Finish("different objective confirmed")
            return false
        else
            Q.OtherSince = nil
            Q.MissingSince = Q.MissingSince or Now
            -- An incomplete recorded counter deserves a longer grace than the last kill.
            local Grace = (Q.Current and Q.Maximum and Q.Current < Q.Maximum - 1) and 20 or 6
            if Q.Provisional then
                if Now < Q.Provisional then return true end
            elseif Now - Q.MissingSince < Grace then return true end
            Q:Finish("objective no longer present in UI or GuideModule")
            return false
        end
    end
    if Q.Pending then
        if Now - Q.Pending < 1 then return false end
        if Status ~= "other" then
            -- A request may succeed without a recognizable GUI response. Let the
            -- existing farm worker proceed for a bounded interval, not wait forever.
            Q.Active, Q.Pending = true, nil
            Q.Provisional = nil
            if not VisibleQuest then Q.Provisional = Now + 15 end
            if Cur and Max then Q.Current, Q.Maximum = Cur, Max end
            Q:Log("quest request sent; continuing while checking objective")
            return true
        end
        if Now - Q.Pending < 4 then return false end
        Q.Pending = nil
    end
    -- Unknown data alone is not a reason to block the initial request forever.
    -- Never abandon an unrecognized objective solely because its GUI is unclear.
    if Now < Q.NextAction then return false end
    local Epoch = Q.Epoch
    local function StillEnabled()
        return Q.Epoch == Epoch and Settings.AutoFarm == true and (Settings.FarmMode or "Quest") == "Quest"
            and (Module.ActiveFunction == nil or Module.ActiveFunction == "AutoFarm")
    end
    if Status == "other" then
        Q.OtherSince = Q.OtherSince or Now
        if Now - Q.OtherSince < 4 then return false end
        -- Only a positively identified different objective may be abandoned.
        Q.NextAction = Now + 3
        if StillEnabled() then pcall(function() CommF_:InvokeServer("AbandonQuest") end) end
        Q.OtherSince = nil
        return false
    end
    Q.OtherSince = nil
    local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local Hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if not HRP or not Hum or Hum.Health <= 0 then return false end
    if not Settings.BypassGetQuest then
        Q.NPC = Q.NPC or NPCPos(TargetMob, CurrentQuest)
        if not Q.NPC then
            Q:Log("quest NPC not found; waiting instead of assuming accepted")
            Q.NextAction = Now + 2
            return false
        end
        local Dist = (HRP.Position - Q.NPC.Position).Magnitude
        if Dist > 25 then
            if StillEnabled() then
                local Delta = Q.NPC.Position - HRP.Position
                Tween:topos(CFrame.new(Q.NPC.Position - Delta.Unit * 5))
            end
            return false
        end
    end
    if not StillEnabled() then return false end
    Q.NextAction = Now + 3
    local Ok, Result = pcall(function() return CommF_:InvokeServer("StartQuest", CurrentQuest, QuestIndex) end)
    if not StillEnabled() then return false end
    if not Ok or Result == false then
        Q:Log("StartQuest rejected or failed: " .. tostring(Result))
        return false
    end
    Q.Pending = tick()
    Q.RequestAt = Q.Pending
    Q.Attempts = (Q.Attempts or 0) + 1
    -- Verify on the next tick; a bounded fallback handles unreadable layouts.
    if Settings.AutoSetSpawnPoint then pcall(function() CommF_:InvokeServer("SetSpawnPoint") end) end
    return false
end
local function GetHalloweenDoorPosition(door)
	if not (door and door.Parent) then return nil end
	local prox = door:FindFirstChild("Proximity")
	if prox then
		if prox:IsA("BasePart") then
			return prox.Position
		elseif prox:IsA("Attachment") then
			return prox.WorldPosition
		elseif prox:IsA("Model") then
			return prox:GetPivot().Position
		end
	end
	if door:IsA("BasePart") then
		return door.Position
	elseif door:IsA("Model") then
		return door:GetPivot().Position
	end
	return nil
end

function Module:IsHalloweenEventRunning()
	return workspace:GetAttribute("HalloweenEventActive") == true
end

local CachedHalloweenDoors = {}
local LastDoorDiscovery = 0

function Module:GetHalloweenDoors()
	local Now = workspace:GetServerTimeNow()
	Module.SkippedDoors = Module.SkippedDoors or {}

	local nowClock = os.clock()
	local hasValidCached = false
	for _, d in ipairs(CachedHalloweenDoors) do
		if d and d.Parent then
			hasValidCached = true
			break
		end
	end
	if (not hasValidCached and (nowClock - LastDoorDiscovery > 1.5)) or (nowClock - LastDoorDiscovery > 8) then
		LastDoorDiscovery = nowClock
		local Candidates = {}
		local seen = {}

		local function isHalloweenDoor(obj)
			if not (obj and obj.Parent and not seen[obj]) then return false end
			local n = obj.Name
			if n == "HalloweenDoor" or n == "Halloween_Door" or n == "EventDoor" then return true end
			if obj:GetAttribute("CooldownUntil") ~= nil
				or obj:GetAttribute("DoorOpen") ~= nil
				or obj:GetAttribute("DoorShut") ~= nil
				or obj:GetAttribute("DoorBusy") ~= nil then
				return true
			end
			local prox = obj:FindFirstChild("Proximity")
			if prox and (n:find("Door") or prox:FindFirstChildWhichIsA("ProximityPrompt", true)) then
				return true
			end
			return false
		end

		local function addDoor(door)
			if door and not seen[door] and isHalloweenDoor(door) then
				seen[door] = true
				table.insert(Candidates, door)
			end
		end

		for _, tag in ipairs({ "Halloween Event", "HalloweenDoor", "Halloween Doors", "Halloween", "HalloweenDoors" }) do
			for _, item in ipairs(CollectionService:GetTagged(tag)) do
				if isHalloweenDoor(item) then
					addDoor(item)
				elseif item and item:IsA("Instance") then
					for _, desc in ipairs(item:GetDescendants()) do
						if isHalloweenDoor(desc) then addDoor(desc) end
					end
				end
			end
		end

		local Map = workspace:FindFirstChild("Map")
		if Map then
			for _, desc in ipairs(Map:GetDescendants()) do
				if isHalloweenDoor(desc) then addDoor(desc) end
			end
		end

		if #Candidates == 0 then
			for _, child in ipairs(workspace:GetChildren()) do
				if child.Name:find("Halloween") or child.Name:find("Hotel") or child.Name:find("Town") or child.Name:find("Haunted") or child.Name == "Turtle" then
					for _, desc in ipairs(child:GetDescendants()) do
						if isHalloweenDoor(desc) then addDoor(desc) end
					end
				end
			end
		end

		CachedHalloweenDoors = Candidates
	end

	local ReadyDoors = {}
	local ValidCandidates = {}
	local OpenDoors = {}

	for _, Door in ipairs(CachedHalloweenDoors) do
		if Door and Door.Parent then
			table.insert(ValidCandidates, Door)
			local IsOpen = Door:GetAttribute("DoorOpen") == true
			if IsOpen then
				table.insert(OpenDoors, Door)
			end
			local CD = Door:GetAttribute("CooldownUntil")
			local OnCooldown = typeof(CD) == "number" and Now < CD
			local SkipUntil = Module.SkippedDoors[Door]
			local IsSkipped = typeof(SkipUntil) == "number" and Now < SkipUntil
			local IsBusy = Door:GetAttribute("DoorBusy") == true
				or Door:GetAttribute("Busy") == true
				or Door:GetAttribute("Interacting") == true
				or Door:GetAttribute("InUse") == true

			if not IsOpen and not OnCooldown and not IsSkipped and not IsBusy then
				table.insert(ReadyDoors, Door)
			end
		end
	end

	local MyPos = lp.Character
		and lp.Character:FindFirstChild("HumanoidRootPart")
		and lp.Character.HumanoidRootPart.Position

	if MyPos and #ReadyDoors > 1 then
		table.sort(ReadyDoors, function(A, B)
			local posA = GetHalloweenDoorPosition(A) or A:GetPivot().Position
			local posB = GetHalloweenDoorPosition(B) or B:GetPivot().Position
			return (posA - MyPos).Magnitude < (posB - MyPos).Magnitude
		end)
	end

	if MyPos and #OpenDoors > 1 then
		table.sort(OpenDoors, function(A, B)
			local posA = GetHalloweenDoorPosition(A) or A:GetPivot().Position
			local posB = GetHalloweenDoorPosition(B) or B:GetPivot().Position
			return (posA - MyPos).Magnitude < (posB - MyPos).Magnitude
		end)
	end

	return ReadyDoors, ValidCandidates, OpenDoors
end

function Module:GetPumpkins()
	local Pumpkins = {}
	local Folder = workspace:FindFirstChild("PumpkinHunt")
	if not Folder then return Pumpkins end

	local MyPos = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") and lp.Character.HumanoidRootPart.Position
	local Filter = Settings.PumpkinType
	if type(Filter) == "table" and #Filter == 0 then
		Filter = { "Normal", "Cursed" }
		Settings.PumpkinType = Filter
	end
	local AllowNormal, AllowCursed = true, true
	if type(Filter) == "table" then
		if #Filter > 0 then
			local HasNormal, HasCursed = false, false
			for _, v in pairs(Filter) do
				if v == "Normal" then HasNormal = true end
				if v == "Cursed" or v == "PumpkinPatch" then HasCursed = true end
			end
			if Filter["Normal"] then HasNormal = true end
			if Filter["Cursed"] or Filter["PumpkinPatch"] then HasCursed = true end
			AllowNormal, AllowCursed = HasNormal, HasCursed
		end
	elseif type(Filter) == "string" then
		if Filter == "Normal" then
			AllowNormal, AllowCursed = true, false
		elseif Filter == "Cursed" or Filter == "PumpkinPatch" then
			AllowNormal, AllowCursed = false, true
		end
	end
	for _, Part in ipairs(Folder:GetChildren()) do
		if Part and Part.Parent then
			local IsPatch = Part.Name == "PumpkinPatch" or Part.Name:find("PumpkinPatch") or Part.Name:find("Cursed") or Part:GetAttribute("Cursed") == true
			local IsPumpkin = not IsPatch and (Part.Name == "Pumpkin" or Part.Name:find("Pumpkin"))
			if (IsPatch and AllowCursed) or (IsPumpkin and AllowNormal) then
				local State = Part:GetAttribute("PumpkinState")
				if State == nil or State == "Idle" or State == "Hit" then
					Pumpkins[#Pumpkins+1] = {Part=Part, IsPatch=IsPatch}
				end
			end
		end
	end
	if MyPos and #Pumpkins > 1 then
		table.sort(Pumpkins, function(A, B)
			if A.IsPatch ~= B.IsPatch then return A.IsPatch end
			return (A.Part:GetPivot().Position - MyPos).Magnitude < (B.Part:GetPivot().Position - MyPos).Magnitude
		end)
	end

	local Out = {}
	for _, V in ipairs(Pumpkins) do Out[#Out+1] = V.Part end
	return Out
end
local function UseAllSkill(SeaCombat)
	if not SeaCombat and not Settings.AutoSkills then return end
	local function CanUse()
		return not SeaCombat or (Settings.AutoSail and Settings.AutoFarmSeaEvents and Module:GetSeaCombatTarget() ~= nil)
	end
	local function SelectedList(Value)
		if type(Value) ~= "table" then return {Value} end
		local List = {}
		for K, V in pairs(Value) do
			if V == true and type(K) == "string" then List[#List+1] = K
			elseif type(K) == "number" and (type(V) == "string" or typeof(V) == "EnumItem") then List[#List+1] = V end
		end
		return List
	end
	if not Humanoid then return end
	local selected = Settings.SelectSkills
	local toUse = SelectedList(selected)
	for _, v in next, toUse do
		if not CanUse() then return end
		local tooltip, keysField, delayField
		if v == "Blox Fruit" then
			tooltip, keysField, delayField = "Blox Fruit", "BloxFruitKeys", "BloxFruitDelay"
		elseif v == "Melee" then
			tooltip, keysField, delayField = "Melee", "MeleeKeys", "MeleeDelay"
		elseif v == "Sword" then
			tooltip, keysField, delayField = "Sword", "SwordKeys", "SwordDelay"
		elseif v == "Gun" then
			tooltip, keysField, delayField = "Gun", "GunKeys", "GunDelay"
		end
		if tooltip then
			local char = lp.Character
			local equipped = char and char:FindFirstChildWhichIsA("Tool")
			if not equipped or equipped.ToolTip ~= tooltip then
				for _, x in next, lp.Backpack:GetChildren() do
					if x:IsA("Tool") and x.ToolTip == tooltip then
						Humanoid:EquipTool(x)
						task.wait(0.5)
						break
					end
				end
			end
			local delayVal = (Settings[delayField] or 300) / 1000
			local keys = Settings[keysField]
			keys = SelectedList(keys)
			for _, k in next, keys do
				if not CanUse() then return end
				local kc = typeof(k) == "EnumItem" and k or Enum.KeyCode[k]
				if kc then
					local keyName = typeof(k) == "EnumItem" and k.Name or tostring(k)
					local holdVal = (Settings["HoldTime_" .. keyName] or 0) / 1000
					VirtualInputManager:SendKeyEvent(true, kc, false, game)
					if holdVal > 0 then
						task.wait(holdVal)
					else
						task.wait()
					end
					VirtualInputManager:SendKeyEvent(false, kc, false, game)
					task.wait(delayVal)
				end
			end
		end
	end
end
function checkv3boss() return UtilQ:CheckMon("Diamond") or UtilQ:CheckMon("Orbitus") or UtilQ:CheckMon("Jeremy") end

function PostWebhook(Url, message)
	if not Url or Url == "" or typeof(Url) ~= "string" or not Url:find("http") then return end
	_spawn(function()
		pcall(function()
			local jsonBody = typeof(message) == "table" and HttpService:JSONEncode(message) or tostring(message)
			HTTPRequest({
				Url = Url,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = jsonBody
			})
		end)
	end)
end

function WeeboLogs(EventName, Options)
	local Options = Options or {}
	local Value = ">>> **User:** " .. lp.Name .. "\n**Event:** " .. EventName
	if Options.Position then
		local Distance = math.floor(lp:DistanceFromCharacter(Options.Position))
		Value = Value .. "\n**Distance:** " .. Distance .. "m"
	end
	if Options.Extra then
		Value = Value .. "\n" .. Options.Extra
	end
	local Fields = { { ["name"] = "Event Details", ["value"] = Value, ["inline"] = true },
	}
	if Options.Field2 then
		table.insert(Fields,
			{
				["name"] = Options.Field2.name or "Info",
				["value"] = "```\n" .. tostring(Options.Field2.value) .. "\n```",
				["inline"] = false
			})
	end
	local content = nil
	if Settings and Settings.WebhookPingId and Settings.WebhookPingId ~= "" then
		if Settings.WebhookPingOnEvents and (EventName:find("Mirage") or EventName:find("Kitsune") or EventName:find("Prehistoric")) then
			content = "<@" .. Settings.WebhookPingId .. ">"
		elseif Settings.WebhookPingOnMythical and (tostring(Options.Extra):find("Dragon") or tostring(Options.Extra):find("Kitsune") or tostring(Options.Extra):find("Leopard") or tostring(Options.Extra):find("T-Rex") or tostring(Options.Extra):find("Mammoth") or tostring(Options.Extra):find("Dough")) then
			content = "<@" .. Settings.WebhookPingId .. ">"
		end
	end
	local Message = {
		["content"] = content,
		["embeds"] = { {
			["type"] = "rich",
			["color"] = 0x7d29f2,
			["fields"] = Fields,
			["thumbnail"] = {
				["url"] =
				"https://cdn.discordapp.com/attachments/1262751352791236620/1505931000948068513/Screenshot_2026-04-18_235959.png?ex=6a0c6b09&is=6a0b1989&hm=f43a97cbb0b52c83e79ef0247dac0e986d46d7455506a50e106993d36c1dea4b&"
			},
			["timestamp"] = DateTime.now():ToIsoDate()
		}
		}
	}
	return Message
end

local function FormatNumber(n)
	local str = tostring(n)
	local sign, digits, rest = str:match("^([+-]?)(%d+)(.*)$")
	if not digits or rest:match("^[eE]") then return str end
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. grouped .. rest
end
function Webhook:SendDataLog(customTitle, extraNotes)
	local url = (Settings.DataLogWebhookUrl and Settings.DataLogWebhookUrl ~= "") and Settings.DataLogWebhookUrl or
		Settings.Webhook
	if not url or url == "" or typeof(url) ~= "string" or not url:find("http") then return end
	local currentLevel = (PlrLevel and PlrLevel.Value) or 0
	local currentBeli = (PlrMoney and PlrMoney.Value) or 0
	local currentFrags = (PlrFragments and PlrFragments.Value) or 0
	local levelGain = math.max(0, currentLevel - Runtime.StartLevel)
	local beliGain = math.max(0, currentBeli - Runtime.StartBeli)
	local fragsGain = math.max(0, currentFrags - Runtime.StartFragments)
	local currentSea = Sea_1 and "Sea 1 (Old World)" or Sea_2 and "Sea 2 (Dressrosa)" or Sea_3 and "Sea 3 (Zou)" or
		"Unknown Sea"
	local bounty = (lp:FindFirstChild("leaderstats") and lp.leaderstats:FindFirstChild("Bounty/Honor") and lp.leaderstats["Bounty/Honor"].Value) or
		"N/A"
	local activeFarm = Module.ActiveFunction or "Idle"
	local _el = tick() - Runtime.StartTime
	local duration = string.format("%02d:%02d:%02d", math.floor(_el / 3600), math.floor((_el / 60) % 60), math.floor(_el % 60))
	local fps = math.floor(Workspace:GetRealPhysicsFPS())
	local ping = 0
	pcall(function()
		ping = math.floor(tonumber(StatsService.Network.ServerStatsItem["Data Ping"]:GetValueString():match("%d+")) or 0)
	end)
	local fields = { {
		["name"] = "Player Profile",
		["value"] = "**User:** " ..
			lp.Name ..
			" (`" .. lp.UserId .. "`)\n**Sea:** " .. currentSea .. "\n**Bounty/Honor:** " .. FormatNumber(bounty),
		["inline"] = true
	},
		{
			["name"] = "Statistics",
			["value"] = "**Level:** " ..
				FormatNumber(currentLevel) ..
				" *(+" ..
				FormatNumber(levelGain) ..
				")*\n**Beli:** $" ..
				FormatNumber(currentBeli) ..
				" *(+$" ..
				FormatNumber(beliGain) ..
				")*\n**Fragments:** Frags: " .. FormatNumber(currentFrags) .. " *(+" .. FormatNumber(fragsGain) .. ")*",
			["inline"] = true
		},
		{
			["name"] = "Equipment & Status",
			["value"] = "**Active Farm:** `" ..
				activeFarm ..
				"`\n**Equipped:** " ..
					(function() local t = lp.Character and lp.Character:FindFirstChildOfClass("Tool"); return t and (t.Name .. " (" .. (t.ToolTip ~= "" and t.ToolTip or "Weapon") .. ")") or "None" end)() ..
				"\n**Elapsed Time:** " .. duration .. "\n**Performance:** " .. fps .. " FPS | " .. ping .. " ms",
			["inline"] = false
		}
	}
	if Settings.SendWebhookInventory ~= false then
		local storedFruits = {}
		local ownedSwords = {}
		local ownedGuns = {}
		local ownedAccessories = {}
		local keyMaterials = {}

		pcall(function()
			local items = (UtilQ and UtilQ.GetParsedInventory and UtilQ:GetParsedInventory()) or {}
			for _, v in ipairs(items) do
				local attr = v.Attributes
				if attr.IsOwned == true or (attr.Quantity and attr.Quantity > 0) then
					local tag = v.Tag or ""
					local cleanName = v.Name or ""
					local count = attr.Quantity or 1

					if tag:find("PhysicalMoveset") or tag:find("Fruit") then
						local fName = cleanName:match("^(.-)%-") or cleanName
						table.insert(storedFruits, fName .. (count > 1 and " (x" .. count .. ")" or ""))
					elseif tag:find("Sword") then
						table.insert(ownedSwords, cleanName)
					elseif tag:find("Accessory") then
						table.insert(ownedAccessories, cleanName)
					elseif tag:find("Material") then
						table.insert(keyMaterials, cleanName .. " (" .. count .. ")")
					end
				end
			end
		end)
		table.sort(storedFruits)
		table.sort(ownedSwords)
		table.sort(keyMaterials)

		local fruitStr = #storedFruits > 0 and table.concat(storedFruits, ", ") or "None"
		if #fruitStr > 900 then fruitStr = fruitStr:sub(1, 897) .. "..." end
		table.insert(fields, {
			["name"] = "Fruit Storage (" .. #storedFruits .. " Fruits)",
			["value"] = "```\n" .. fruitStr .. "\n```",
			["inline"] = false
		})

		local swordStr = #ownedSwords > 0 and table.concat(ownedSwords, ", ") or "None"
		if #swordStr > 900 then swordStr = swordStr:sub(1, 897) .. "..." end
		table.insert(fields, {
			["name"] = "Owned Swords (" .. #ownedSwords .. ")",
			["value"] = "```\n" .. swordStr .. "\n```",
			["inline"] = false
		})

		if #keyMaterials > 0 then
			local matStr = table.concat(keyMaterials, ", ")
			if #matStr > 900 then matStr = matStr:sub(1, 897) .. "..." end
			table.insert(fields, {
				["name"] = "Materials (" .. #keyMaterials .. ")",
				["value"] = "```\n" .. matStr .. "\n```",
				["inline"] = false
			})
		end
	end
	if Settings.SendWebhookFarmsAll then
		table.insert(fields,
					{ ["name"] = "Farms All Status", ["value"] = "```\n" .. (function()
						local enabled = {}
						for _, v in ipairs({
							{ "AutoFarmLevel", "Level Farm" }, { "AutoBone", "Bone Farm" }, { "AutoCakePrince", "Cake Prince" },
							{ "AutoDoughKing", "Dough King" }, { "AutoTaskEliteHunter", "Elite Hunter" }, { "AutoChest", "Chest Farm" },
							{ "AutoMaterial", "Material Farm" }, { "AutoRaid", "Raid / Dungeon" }, { "AutoTrialDracoTP", "Draco Trial" },
							{ "AutoSeaEvents", "Sea Events" }, { "AutoFish", "Fish Farm" }, { "AutoTTK", "True Triple Katana" },
							{ "AutoSoulReaper", "Soul Reaper" }, { "AutoFactoryRaid", "Factory Raid" }, { "AutoFarmPirateRaid", "Pirate Raid" },
							{ "AutoKaitun", "Quantum Kaitun" }, { "AutoFindLeviatan", "Leviathan Hunt" }
						}) do
							if Settings[v[1]] then table.insert(enabled, "[ON] " .. v[2]) end
						end
						return #enabled > 0 and table.concat(enabled, "\n") or "None (Idle)"
					end)() .. "\n```", ["inline"] = false })
	end
	if extraNotes then
		table.insert(fields, { ["name"] = "Log Details", ["value"] = extraNotes, ["inline"] = false })
	end
	local payload = {
		["embeds"] = {
			{
				["title"] = customTitle or "Yellow Hub - Blox Fruit Data Log",
				["type"] = "rich",
				["color"] = 0x2ECC71,
				["fields"] = fields,
				["thumbnail"] = {
					["url"] = "https://www.roblox.com/headshot-thumbnail/image?userId=" ..lp.UserId .. "&width=420&height=420&format=png"
				},
				["footer"] = { ["text"] = "Yellow Hub | " .. os.date("%X") },
				["timestamp"] = DateTime.now():ToIsoDate()
			}
		}
	}
	PostWebhook(url, payload)
	Runtime.LastDataLogTick = tick()
end

local CDKData = { Evil = -2, Good = -2, Finished = false }

function Module:CDKProgress()
	local p = CommF_:InvokeServer("CDKQuest", "Progress")
	if type(p) ~= "table" then
		p = CommF_:InvokeServer("CDKQuest", "Progress", "Good")
	end
	if type(p) ~= "table" then return "None" end

	local Evil = p.Evil or -2
	local Good = p.Good or -2
	CDKData.Evil = Evil
	CDKData.Good = Good
	CDKData.Finished = p.Finished or false

	if p.Finished == true or (Evil == 4 and Good == 4) then
		return "Alucard Boss"
	end

	if Good == 0 or Good == -3 then
		return "Boat Quest"
	elseif Good == 1 or Good == -4 then
		return "Raid Quest"
	elseif Good == 2 or Good == -5 then
		return "Heavenly Quest"
	elseif Good == 3 then
		return "Burn Tushita Scroll"
	end
	if Evil == 0 or Evil == -3 then
		return "Pain Quest"
	elseif Evil == 1 or Evil == -4 then
		return "Haze Quest"
	elseif Evil == 2 or Evil == -5 then
		return "Hell Quest"
	elseif Evil == 3 then
		return "Burn Yama Scroll"
	end
	if Good == -2 and Evil == -2 then
		if UtilQ:CheckToolName("Tushita") or (UtilQ:CheckInventory("Moveset", "Tushita") or 0) >= 350 then
			return "Start Tushita"
		else
			return "Start Yama"
		end
	elseif Good == -2 then
		return "Start Tushita"
	elseif Evil == -2 then
		return "Start Yama"
	end

	return "None"
end

function RemoveEffects()
	return function()
		pcall(function()
			local Effect = ReplicatedStorage:FindFirstChild("Effect")
			local Container = Effect and Effect:FindFirstChild("Container")
			if Container and hookfunction then
				for _, name in ipairs({ "Death", "LevelUp", "Respawn" }) do
					pcall(function()
						local inst = Container:FindFirstChild(name)
						if inst then
							local mod = require(inst)
							if type(mod) == "function" then
								pcall(hookfunction, mod, function() end)
							elseif type(mod) == "table" then
								for _, v in pairs(mod) do
									if type(v) == "function" then
										pcall(hookfunction, v, function() end)
									end
								end
							end
						end
					end)
				end
			end

			pcall(function()
				local Util = ReplicatedStorage:FindFirstChild("Util")
				local CameraShakerMod = Util and Util:FindFirstChild("CameraShaker")
				if CameraShakerMod then
					local CameraShaker = require(CameraShakerMod)
					if CameraShaker and type(CameraShaker.Stop) == "function" then
						CameraShaker:Stop()
					end
				end
			end)
		end)
	end
end

Module._ActiveESPs = Module._ActiveESPs or {}

function ClearESP(Category)
	for K, V in next, Module._ActiveESPs do
		if not Category or V.Category == Category then
			if V.Folder and V.Folder.Parent then pcall(function() V.Folder:Destroy() end) end
			Module._ActiveESPs[K] = nil
		end
	end
end

function AddESP(Part, ESPColor, GetTextFunc, GetImageFunc, GetProgressFunc, Category)
	if not Part or not Part.Parent or Part:FindFirstChild("ESPquantumONYX") then return end

	local Folder = Instance.new("Folder", Part)
	Folder.Name = "ESPquantumONYX"
	Module._ActiveESPs[Part] = {Folder=Folder, Category=Category or "General"}

	local YOffset = Category == "Player" and 2.4 or math.clamp((Part.Size.Y/2)+2.2, 2.6, 40)

	local BBG = Instance.new("BillboardGui", Folder)
	BBG.Name = "ESP_Billboard"
	BBG.Adornee = Part
	BBG.Size = UDim2.new(0, 260, 0, GetProgressFunc and 42 or 26)
	BBG.StudsOffset = Vector3.new(0, YOffset, 0)
	BBG.AlwaysOnTop = true
	BBG.LightInfluence = 0
	BBG.MaxDistance = 100000
	BBG.ClipsDescendants = false

	local IconFrame = Instance.new("Frame", BBG)
	IconFrame.Name = "IconContainer"
	IconFrame.Size = UDim2.new(0, 28, 0, 28)
	IconFrame.Position = UDim2.new(0, 0, 0.5, -14)
	IconFrame.BackgroundTransparency = 0.25
	IconFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	IconFrame.Visible = false
	local _ic = Instance.new("UICorner", IconFrame); _ic.CornerRadius = UDim.new(1, 0)
	local _is = Instance.new("UIStroke", IconFrame); _is.Color = ESPColor or Color3.fromRGB(255,255,255); _is.Thickness = 1.2

	local Icon = Instance.new("ImageLabel", IconFrame)
	Icon.BackgroundTransparency = 1
	Icon.Size = UDim2.new(1, 0, 1, 0)
	Icon.Image = "rbxassetid://0"
	local _imgc = Instance.new("UICorner", Icon); _imgc.CornerRadius = UDim.new(1, 0)

	local InfoContainer = Instance.new("Frame", BBG)
	InfoContainer.BackgroundTransparency = 1
	InfoContainer.Position = UDim2.new(0, 0, 0, 0)
	InfoContainer.Size = UDim2.new(1, 0, 1, 0)
	InfoContainer.ClipsDescendants = false

	local NameLabel = Instance.new("TextLabel", InfoContainer)
	NameLabel.BackgroundTransparency = 1
	NameLabel.TextSize = 12
	NameLabel.Font = Enum.Font.GothamBold
	NameLabel.TextStrokeTransparency = 0.2
	NameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	NameLabel.RichText = true

	local BarFill, BarStroke, HealthTextLabel, HealthBarFrame
	local EnergyFill, EnergyStroke, EnergyTextLabel, EnergyBarFrame

	if GetProgressFunc then
		NameLabel.Size = UDim2.new(1, 0, 0, 16)
		NameLabel.Position = UDim2.new(0, 0, 0, 1)
		NameLabel.TextYAlignment = Enum.TextYAlignment.Center
		NameLabel.TextXAlignment = Enum.TextXAlignment.Left

		local BarsContainer = Instance.new("Frame", InfoContainer)
		BarsContainer.BackgroundTransparency = 1
		BarsContainer.Size = UDim2.new(0, 160, 0, 13)
		BarsContainer.Position = UDim2.new(0, 0, 0, 19)
		BarsContainer.ClipsDescendants = false

		HealthBarFrame = Instance.new("Frame", BarsContainer)
		HealthBarFrame.Size = UDim2.new(0, 76, 0, 13)
		HealthBarFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
		HealthBarFrame.BackgroundTransparency = 0.3
		HealthBarFrame.BorderSizePixel = 0
		HealthBarFrame.ClipsDescendants = true
		local _hc = Instance.new("UICorner", HealthBarFrame); _hc.CornerRadius = UDim.new(0, 3)
		BarStroke = Instance.new("UIStroke", HealthBarFrame); BarStroke.Color = Color3.fromRGB(50,255,100); BarStroke.Thickness = 0.8; BarStroke.Transparency = 0.4
		BarFill = Instance.new("Frame", HealthBarFrame)
		BarFill.Name = "Fill"
		BarFill.Size = UDim2.new(1, 0, 1, 0)
		BarFill.BackgroundColor3 = Color3.fromRGB(50, 255, 100)
		BarFill.BackgroundTransparency = 0.35
		BarFill.BorderSizePixel = 0
		local _bfc = Instance.new("UICorner", BarFill); _bfc.CornerRadius = UDim.new(0, 3)
		HealthTextLabel = Instance.new("TextLabel", HealthBarFrame)
		HealthTextLabel.BackgroundTransparency = 1
		HealthTextLabel.Size = UDim2.new(1, 0, 1, 0)
		HealthTextLabel.TextSize = 9
		HealthTextLabel.Font = Enum.Font.GothamBold
		HealthTextLabel.TextStrokeTransparency = 0.15
		HealthTextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		HealthTextLabel.RichText = true

		EnergyBarFrame = Instance.new("Frame", BarsContainer)
		EnergyBarFrame.Size = UDim2.new(0, 76, 0, 13)
		EnergyBarFrame.Position = UDim2.new(0, 80, 0, 0)
		EnergyBarFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
		EnergyBarFrame.BackgroundTransparency = 0.3
		EnergyBarFrame.BorderSizePixel = 0
		EnergyBarFrame.ClipsDescendants = true
		local _ec = Instance.new("UICorner", EnergyBarFrame); _ec.CornerRadius = UDim.new(0, 3)
		EnergyStroke = Instance.new("UIStroke", EnergyBarFrame); EnergyStroke.Color = Color3.fromRGB(70,180,255); EnergyStroke.Thickness = 0.8; EnergyStroke.Transparency = 0.4
		EnergyFill = Instance.new("Frame", EnergyBarFrame)
		EnergyFill.Name = "Fill"
		EnergyFill.Size = UDim2.new(1, 0, 1, 0)
		EnergyFill.BackgroundColor3 = Color3.fromRGB(70, 180, 255)
		EnergyFill.BackgroundTransparency = 0.35
		EnergyFill.BorderSizePixel = 0
		local _efc = Instance.new("UICorner", EnergyFill); _efc.CornerRadius = UDim.new(0, 3)
		EnergyTextLabel = Instance.new("TextLabel", EnergyBarFrame)
		EnergyTextLabel.BackgroundTransparency = 1
		EnergyTextLabel.Size = UDim2.new(1, 0, 1, 0)
		EnergyTextLabel.TextSize = 9
		EnergyTextLabel.Font = Enum.Font.GothamBold
		EnergyTextLabel.TextStrokeTransparency = 0.15
		EnergyTextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		EnergyTextLabel.RichText = true
	else
		NameLabel.Size = UDim2.new(1, 0, 1, 0)
		NameLabel.Position = UDim2.new(0, 0, 0, 0)
		NameLabel.TextYAlignment = Enum.TextYAlignment.Center
		NameLabel.TextXAlignment = Enum.TextXAlignment.Center
	end

	local LastText = ""
	local LastImg = ""
	local HasIcon = false

	if GetTextFunc then
		local Ok, Text = pcall(GetTextFunc)
		if Ok and Text and Text ~= "" then LastText = Text; NameLabel.Text = Text end
	end

	_spawn(function()
		while task.wait(0.12) do
			if not BBG or not BBG.Parent or not Part or not Part.Parent then
				Module._ActiveESPs[Part] = nil
				break
			end

			if GetTextFunc then
				local Ok, Text = pcall(GetTextFunc)
				if Ok and Text and Text ~= LastText then LastText = Text; NameLabel.Text = Text end
			end

			if GetImageFunc then
				local Ok, Img = pcall(GetImageFunc)
				if Ok and Img and Img ~= LastImg then
					LastImg = Img
					local Show = Img ~= "" and Img ~= "rbxassetid://0"
					if Show then Icon.Image = Img end
					if Show ~= HasIcon then
						HasIcon = Show
						IconFrame.Visible = Show
						InfoContainer.Position = Show and UDim2.new(0, 34, 0, 0) or UDim2.new(0, 0, 0, 0)
						InfoContainer.Size = Show and UDim2.new(1, -34, 1, 0) or UDim2.new(1, 0, 1, 0)
						if not GetProgressFunc then
							NameLabel.TextXAlignment = Show and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
						end
					end
				end
			end

			if GetProgressFunc and HealthBarFrame then
				local Ok, HpPct, HpCol, HpTxt, EnPct, EnCol, EnTxt = pcall(GetProgressFunc)
				if Ok and HpPct then
					HealthBarFrame.Visible = true
					BarFill.Size = UDim2.new(math.clamp(HpPct, 0, 1), 0, 1, 0)
					if HpCol then BarFill.BackgroundColor3 = HpCol; BarStroke.Color = HpCol end
					HealthTextLabel.Text = HpTxt or ""
					if EnergyBarFrame then
						EnergyBarFrame.Visible = EnPct ~= nil
						if EnPct then
							EnergyFill.Size = UDim2.new(math.clamp(EnPct, 0, 1), 0, 1, 0)
							if EnCol then EnergyFill.BackgroundColor3 = EnCol; EnergyStroke.Color = EnCol end
							EnergyTextLabel.Text = EnTxt or ""
						end
					end
				else
					HealthBarFrame.Visible = false
					if EnergyBarFrame then EnergyBarFrame.Visible = false end
				end
			end
		end
	end)
end

function PlayerESP()
	if not Settings.ESPPlayer then return end
	for _, Plr in ipairs(Players:GetPlayers()) do
		if Plr ~= lp then
			local Char = Plr.Character
			if Char and Char.Parent then
				local Head = Char:FindFirstChild("Head") or Char:FindFirstChild("HumanoidRootPart")
				local Hum = Char:FindFirstChildOfClass("Humanoid")
				if Head and Hum and Hum.Health > 0 and not Head:FindFirstChild("ESPquantumONYX") then
					local IsAlly = lp.Team ~= nil and Plr.Team ~= nil and Plr.Team == lp.Team
					local Color = IsAlly and Color3.fromRGB(0,255,140) or Color3.fromRGB(255,60,60)
					AddESP(Head, Color,
						function()
							if not Head or not Head.Parent then return "" end
							local MyPos do
								local C = lp.Character
								local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
								MyPos = R and R.Position
							end
							local Dist = MyPos and Head.Parent and math.floor((MyPos - Head.Position).Magnitude) or 0
							local Data = Plr:FindFirstChild("Data")
							local Lvl = Data and Data:FindFirstChild("Level") and tostring(Data.Level.Value) or "?"
							return string.format("<b>%s</b> <font color='rgb(255,215,0)'>[Lv. %s]</font> - <font color='rgb(210,210,210)'>%dm</font>", Plr.DisplayName or Plr.Name, Lvl, Dist)
						end,
						function() return GetHeadshotImage(Plr.UserId) end,
						function()
							local C = Plr.Character
							if not (C and C.Parent) then return nil end
							local H = C:FindFirstChildOfClass("Humanoid")
							if not H or H.Health <= 0 then return nil end
							local Hp = math.floor(H.Health)
							local MaxHp = math.max(math.floor(H.MaxHealth), 1)
							local HpCol = IsAlly and Color3.fromRGB(0,255,140) or Color3.fromRGB(50,255,100)
							local CurEn, MaxEn = 100, 100
							local EV = C:FindFirstChild("Energy")
							if EV and EV.Value ~= nil then
								CurEn = math.floor(tonumber(EV.Value) or 0)
								MaxEn = math.max(tonumber(EV.MaxValue) or 100, 1)
							else
								local D = Plr:FindFirstChild("Data")
								local ML = D and D:FindFirstChild("Stats") and D.Stats:FindFirstChild("Melee") and D.Stats.Melee:FindFirstChild("Level")
								if ML then MaxEn = 100+((tonumber(ML.Value) or 1)*5); CurEn = MaxEn end
							end
							return math.clamp(Hp/MaxHp,0,1), HpCol, string.format("%d/%d HP",Hp,MaxHp),
								math.clamp(CurEn/MaxEn,0,1), Color3.fromRGB(70,180,255), string.format("%d/%d EN",CurEn,MaxEn)
						end,
						"Player"
					)
				end
			end
		end
	end
end

local function SetupPlayerESPListeners(Plr)
	Plr.CharacterAdded:Connect(function()
		task.wait(0.4)
		if Plr == lp then
			if Settings.ESPPlayer then pcall(PlayerESP) end
			if Settings.ESPIsland then pcall(IslandESP) end
			if Settings.DevilFruitESP then pcall(FruitESP) end
			if Settings.ESPChest then pcall(ChestESP) end
			if Settings.ESP_Berries then pcall(BerryESP) end
			if Settings.ESP_RealFruits then pcall(RealFruitESP) end
			if Settings.ESPMyBoat then pcall(MyBoatESP) end
			if Settings.ESPHalloween then pcall(HalloweenESP) end
		elseif Settings.ESPPlayer then
			pcall(PlayerESP)
		end
	end)
end
for _, P in ipairs(Players:GetPlayers()) do SetupPlayerESPListeners(P) end
Players.PlayerAdded:Connect(SetupPlayerESPListeners)

function IslandESP()
	if not Settings.ESPIsland then return end
	local Locations = WorldOrigin and WorldOrigin:FindFirstChild("Locations")
	if not Locations then return end
	for _, V in ipairs(Locations:GetChildren()) do
		if V:IsA("BasePart") and V.Name ~= "Sea" and not V:FindFirstChild("ESPquantumONYX") then
			AddESP(V, Color3.fromRGB(100,200,255), function()
				local MyPos do
					local C = lp.Character
					local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
					MyPos = R and R.Position
				end
				local Dist = MyPos and V.Parent and math.floor((MyPos - V.Position).Magnitude) or 0
				return string.format("<b><font color='rgb(100,200,255)'>%s</font></b>\n<font color='rgb(200,200,200)'>%d studs</font>", V.Name, Dist)
			end, nil, nil, "Island")
		end
	end
end

function FruitESP()
	if not Settings.DevilFruitESP then return end
	for _, Obj in ipairs(Workspace:GetChildren()) do
		if Obj:IsA("Model") and Obj.Name:find("Fruit") and Obj.Name ~= "Fruit1" then
			local Handle = Obj:FindFirstChild("Handle") or Obj.PrimaryPart or Obj:FindFirstChildWhichIsA("BasePart")
			if Handle and not Handle:FindFirstChild("ESPquantumONYX") then
				local Name = Obj.Name == "Fruit" and "Spawned Fruit" or Obj.Name
				AddESP(Handle, Color3.fromRGB(255,170,0), function()
					local MyPos do
						local C = lp.Character
						local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
						MyPos = R and R.Position
					end
					local Dist = MyPos and Handle.Parent and math.floor((MyPos - Handle.Position).Magnitude) or 0
					return string.format("Fruit: <b><font color='rgb(255,170,0)'>%s</font></b>\n<font color='rgb(220,220,220)'>%d studs away</font>", Name, Dist)
				end, nil, nil, "Fruit")
			end
		end
	end
end

function ChestESP()
	if not Settings.ESPChest then return end
	local Folder = Workspace:FindFirstChild("ChestModels")
	if not Folder then return end
	for _, V in ipairs(Folder:GetChildren()) do
		local Root = V:FindFirstChild("RootPart") or V.PrimaryPart
		if Root and not Root:FindFirstChild("ESPquantumONYX") then
			local N = V.Name:lower()
			local Col, Img, Title
			if N:find("silver") then
				Col = Color3.fromRGB(210,210,220); Img = "rbxassetid://97335861533611"; Title = "Silver Chest"
			elseif N:find("gold") then
				Col = Color3.fromRGB(255,215,0); Img = "rbxassetid://103232045481498"; Title = "Gold Chest"
			elseif N:find("diamond") then
				Col = Color3.fromRGB(0,230,255); Img = "rbxassetid://103232045481498"; Title = "Diamond Chest"
			else
				Col = Color3.fromRGB(255,255,255); Img = "rbxassetid://0"; Title = "Chest"
			end
			AddESP(Root, Col, function()
				local MyPos do
					local C = lp.Character
					local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
					MyPos = R and R.Position
				end
				local Dist = MyPos and Root.Parent and math.floor((MyPos - Root.Position).Magnitude) or 0
				return string.format("<b><font color='rgb(%d,%d,%d)'>%s</font></b>\n<font color='rgb(200,200,200)'>%d studs</font>",
					math.floor(Col.R*255), math.floor(Col.G*255), math.floor(Col.B*255), Title, Dist)
			end, function() return Img end, nil, "Chest")
		end
	end
end

local BerryColorMap = {
	["Yellow Star Berry"]  = Color3.fromRGB(255,220,50),
	["Red Cherry Berry"]   = Color3.fromRGB(255,65,65),
	["Purple Jelly Berry"] = Color3.fromRGB(190,80,255),
	["Pink Pig Berry"]     = Color3.fromRGB(255,130,180),
	["Blue Icicle Berry"]  = Color3.fromRGB(80,210,255),
	["Green Toad Berry"]   = Color3.fromRGB(65,235,95),
	["Orange Berry"]       = Color3.fromRGB(255,145,35),
	["White Cloud Berry"]  = Color3.fromRGB(240,240,255),
}
local DefaultBerryColor = Color3.fromRGB(255,105,180)

local BerryAnchorFolder = Workspace:FindFirstChild("Quantum_Berry_Anchors") or Instance.new("Folder")
BerryAnchorFolder.Name = "Quantum_Berry_Anchors"
if not BerryAnchorFolder.Parent then BerryAnchorFolder.Parent = Workspace end

local ActiveBerryAnchors = {}

function BerryESP()
	if not Settings.ESP_Berries then ClearESP("Berry"); return end
	local CurrentSlots = {}
	for _, BushConf in ipairs(CollectionService:GetTagged("BerryBush")) do
		local ParentBush = BushConf.Parent
		if ParentBush then
			local BushCF = ParentBush:GetAttribute("CFrame") or (ParentBush:IsA("Model") and ParentBush:GetPivot())
			for SlotName, BerryName in pairs(BushConf:GetAttributes()) do
				if type(BerryName) == "string" and #BerryName > 0 and SlotName:sub(1,12) == "_BerryCFrame" then
					local RelCF = ParentBush:GetAttribute(SlotName)
					local WorldCF = BushCF and RelCF and BushCF:ToWorldSpace(RelCF)
					if WorldCF then
						local SlotKey = ParentBush.Name.."_"..SlotName
						CurrentSlots[SlotKey] = true
						local Anchor = ActiveBerryAnchors[SlotKey]
						if not Anchor or not Anchor.Parent then
							Anchor = Instance.new("Part")
							Anchor.Name = "BerryAnchor_"..BerryName
							Anchor.Size = Vector3.one*1.2
							Anchor.Transparency = 1
							Anchor.CanCollide = false
							Anchor.Anchored = true
							Anchor.CFrame = WorldCF
							Anchor.Parent = BerryAnchorFolder
							ActiveBerryAnchors[SlotKey] = Anchor
						else
							Anchor.CFrame = WorldCF
						end
						if not Anchor:FindFirstChild("ESPquantumONYX") then
							local Col = BerryColorMap[BerryName] or DefaultBerryColor
							AddESP(Anchor, Col, function()
								local MyPos do
									local C = lp.Character
									local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
									MyPos = R and R.Position
								end
								local Dist = MyPos and Anchor.Parent and math.floor((MyPos - Anchor.Position).Magnitude) or 0
								return string.format("Berry: <b><font color='rgb(%d,%d,%d)'>%s</font></b>\n<font color='rgb(220,220,220)'>%d studs</font>",
									math.floor(Col.R*255), math.floor(Col.G*255), math.floor(Col.B*255), BerryName, Dist)
							end, nil, nil, "Berry")
						end
					end
				end
			end
		end
	end
	for SlotKey, Anchor in pairs(ActiveBerryAnchors) do
		if not CurrentSlots[SlotKey] then
			if Anchor and Anchor.Parent then pcall(function() Anchor:Destroy() end) end
			ActiveBerryAnchors[SlotKey] = nil
		end
	end
end

function RealFruitESP()
	if not Settings.ESP_RealFruits then return end
	for _, SpawnerName in ipairs({"PineappleSpawner","AppleSpawner","BananaSpawner"}) do
		local Spawner = Workspace:FindFirstChild(SpawnerName)
		if Spawner and not Spawner:FindFirstChild("ESPquantumONYX") then
			local Name = SpawnerName:gsub("Spawner","")
			AddESP(Spawner, Color3.fromRGB(50,205,50), function()
				local MyPos do
					local C = lp.Character
					local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
					MyPos = R and R.Position
				end
				local Dist = MyPos and Spawner.Parent and math.floor((MyPos - Spawner.Position).Magnitude) or 0
				return string.format("Natural Fruit: <b><font color='rgb(50,205,50)'>%s</font></b>\n<font color='rgb(220,220,220)'>%d studs</font>", Name, Dist)
			end, nil, nil, "RealFruit")
		end
	end
	for _, Tool in ipairs(Workspace:GetChildren()) do
		if Tool:IsA("Tool") and (Tool.Name == "Pineapple" or Tool.Name == "Apple" or Tool.Name == "Banana") then
			local Handle = Tool:FindFirstChild("Handle") or (Tool:IsA("BasePart") and Tool)
			if Handle and Handle:IsA("BasePart") and not Handle:FindFirstChild("ESPquantumONYX") then
				AddESP(Handle, Color3.fromRGB(50,205,50), function()
					local MyPos do
						local C = lp.Character
						local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
						MyPos = R and R.Position
					end
					local Dist = MyPos and Handle.Parent and math.floor((MyPos - Handle.Position).Magnitude) or 0
					return string.format("Natural Fruit: <b><font color='rgb(50,205,50)'>%s</font></b>\n<font color='rgb(220,220,220)'>%d studs</font>", Tool.Name, Dist)
				end, nil, nil, "RealFruit")
			end
		end
	end
end

function MyBoatESP()
	if not Settings.ESPMyBoat then ClearESP("MyBoat"); return end
	local Folder = Workspace:FindFirstChild("Boats")
	if not Folder then return end
	for _, Boat in ipairs(Folder:GetChildren()) do
		local Owner = Boat:FindFirstChild("Owner")
		if Owner then
			local OwnerName = typeof(Owner.Value) == "Instance" and Owner.Value.Name or tostring(Owner.Value or "")
			if OwnerName == lp.Name or Owner.Value == lp then
				local Target = Boat.PrimaryPart or Boat:FindFirstChildWhichIsA("VehicleSeat") or Boat:FindFirstChildWhichIsA("BasePart")
				if Target and not Target:FindFirstChild("ESPquantumONYX") then
					AddESP(Target, Color3.fromRGB(0,255,180), function()
						local MyPos do
							local C = lp.Character
							local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
							MyPos = R and R.Position
						end
						local Dist = MyPos and Target.Parent and math.floor((MyPos - Target.Position).Magnitude) or 0
						local HP = Boat:FindFirstChild("Health")
						return string.format("My Boat (%s)%s\n%d studs away", Boat.Name, HP and string.format(" [%d HP]",HP.Value) or "", Dist)
					end, nil, nil, "MyBoat")
				end
			end
		end
	end
end

local function NoclipBoat(boat)
	if not boat then return end
	for _, v in ipairs(boat:GetDescendants()) do
		if v:IsA("BasePart") then
			v.CanCollide = false
		end
	end
end

function HalloweenCursedSnowmanESP()
	if not (Settings.ESPHalloween and Settings.ESP_CursedSnowman) then ClearESP("CursedSnowman"); return end

	local Seen = {}

	local function Add(Root, Label, Col, Hum)
		if not (Root and not Root:FindFirstChild("ESPquantumONYX")) then return end
		AddESP(Root, Col, function()
			local C = lp.Character
			local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
			local MyPos = R and R.Position
			local Dist = MyPos and Root.Parent and math.floor((MyPos - Root.Position).Magnitude) or 0
			local HpStr = ""
			if Hum and Hum.Health > 0 then
				HpStr = string.format("\n<font color='rgb(255,100,100)'>[%d/%d HP]</font>", math.floor(Hum.Health), math.max(math.floor(Hum.MaxHealth), 1))
			end
			return string.format("<b><font color='rgb(%d,%d,%d)'>%s</font></b>%s\n<font color='rgb(220,220,220)'>%d studs</font>",
				math.floor(Col.R*255), math.floor(Col.G*255), math.floor(Col.B*255), Label, HpStr, Dist)
		end, nil, nil, "CursedSnowman")
	end
	if Enemies then
		for _, E in ipairs(Enemies:GetChildren()) do
			if E and E.Parent and not Seen[E] and (E.Name == "Pumpkin Snowman") then
				Seen[E] = true
				local Root = E:FindFirstChild("HumanoidRootPart") or E.PrimaryPart or E:FindFirstChildWhichIsA("BasePart")
				Add(Root, "Pumpkin Snowman", Color3.fromRGB(120, 220, 255), E:FindFirstChildOfClass("Humanoid"))
			end
		end
	end
	local Folder = workspace:FindFirstChild("PumpkinHunt")
	if Folder then
		for _, Part in ipairs(Folder:GetChildren()) do
			if Part and Part.Parent and not Seen[Part] and (Part.Name == "PumpkinPatch" or Part.Name:find("PumpkinPatch")) then
				local State = Part:GetAttribute("PumpkinState")
				if State == nil or State == "Idle" or State == "Hit" then
					Seen[Part] = true
					local Root = Part.PrimaryPart or Part:FindFirstChild("RootPart") or Part:FindFirstChild("Hitbox") or Part:FindFirstChildWhichIsA("BasePart")
					Add(Root, "Cursed Seed", Color3.fromRGB(180, 80, 255), nil)
				end
			end
		end
	end
end

function HalloweenPumpkinsESP()
	if not (Settings.ESPHalloween and Settings.ESP_Pumpkins) then ClearESP("HalloweenPumpkin"); return end

	local Folder = workspace:FindFirstChild("PumpkinHunt")
	if not Folder then return end

	for _, Part in ipairs(Folder:GetChildren()) do
		if Part and Part.Parent then
			local IsPatch = Part.Name == "PumpkinPatch" or Part.Name:find("PumpkinPatch")
			local IsPumpkin = Part.Name == "Pumpkin" or Part.Name:find("Pumpkin")
			if IsPumpkin or IsPatch then
				local State = Part:GetAttribute("PumpkinState")
				if State == nil or State == "Idle" or State == "Hit" then
					local Root = Part.PrimaryPart or Part:FindFirstChild("RootPart") or Part:FindFirstChild("Hitbox") or Part:FindFirstChild("Handle") or Part:FindFirstChildWhichIsA("BasePart")
					if Root and not Root:FindFirstChild("ESPquantumONYX") then
						local Label = IsPatch and "Cursed Seed" or "Pumpkin"
						local Col = IsPatch and Color3.fromRGB(180, 80, 255) or Color3.fromRGB(255, 140, 0)
						AddESP(Root, Col, function()
							local C = lp.Character
							local R = C and (C:FindFirstChild("HumanoidRootPart") or C:FindFirstChild("Head") or C.PrimaryPart)
							local MyPos = R and R.Position
							local Dist = MyPos and Root.Parent and math.floor((MyPos - Root.Position).Magnitude) or 0
							return string.format("<b><font color='rgb(%d,%d,%d)'>%s</font></b>\n<font color='rgb(220,220,220)'>%d studs</font>", math.floor(Col.R*255), math.floor(Col.G*255), math.floor(Col.B*255), Label, Dist)
						end, nil, nil, "HalloweenPumpkin")
					end
				end
			end
		end
	end
end
function HalloweenBossPortalESP()
	if not (Settings.ESPHalloween and Settings.ESP_HalloweenBossesPortal) then ClearESP("HalloweenBossPortal"); return end
	local bossList = {}
	local seen = {}
	local function checkBoss(e)
		if not (e and e.Parent and not seen[e]) then return end
		local n = e.Name
		if n == "Dapper Jack" or n:find("Dapper Jack") or n == "Unbound Werewolf" or n:find("Werewolf") or n == "Hellfire Gas" or n:find("Hellfire Gas") then
			seen[e] = true
			table.insert(bossList, e)
		end
	end
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		for _, e in ipairs(enemies:GetChildren()) do checkBoss(e) end
	end
	local chars = workspace:FindFirstChild("Characters")
	if chars then
		for _, e in ipairs(chars:GetChildren()) do checkBoss(e) end
	end
	for _, e in ipairs(workspace:GetChildren()) do
		if e:IsA("Model") then checkBoss(e) end
	end
	for _, e in ipairs(bossList) do
		local n = e.Name
		local hum = e:FindFirstChildOfClass("Humanoid")
		local root = e:FindFirstChild("HumanoidRootPart") or e.PrimaryPart or e:FindFirstChildWhichIsA("BasePart")
		if root and not root:FindFirstChild("ESPquantumONYX") then
			local color = (n:find("Jack") and Color3.fromRGB(255, 50, 50))
				or (n:find("Werewolf") and Color3.fromRGB(160, 90, 230))
				or Color3.fromRGB(255, 80, 80)
			AddESP(root, color, function()
				local myPos
				local c = lp.Character
				local r = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Head") or c.PrimaryPart)
				myPos = r and r.Position
				local dist = myPos and root.Parent and math.floor((myPos - root.Position).Magnitude) or 0
				local hp = (hum and hum.Health > 0) and math.floor(hum.Health) or 0
				local maxHp = (hum and hum.MaxHealth > 0) and math.max(math.floor(hum.MaxHealth), 1) or 1
				local hpStr = (hp > 0) and string.format("\n<font color='rgb(255,80,80)'>[%d/%d HP]</font>", hp, maxHp) or ""
				return string.format("<b><font color='rgb(%d,%d,%d)'>[Boss] %s</font></b>%s\n<font color='rgb(220,220,220)'>%d studs</font>",
					math.floor(color.R*255), math.floor(color.G*255), math.floor(color.B*255), n, hpStr, dist)
			end, nil, nil, "HalloweenBossPortal")
		end
	end

	local dg = workspace:FindFirstChild("DapperJackGateway") or (workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("DapperJackGateway"))
	if dg then
		local part = dg:FindFirstChildWhichIsA("BasePart", true)
		local prompt = dg:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and prompt.Parent and prompt.Parent:IsA("BasePart") then part = prompt.Parent end
		if part and not part:FindFirstChild("ESPquantumONYX") then
			AddESP(part, Color3.fromRGB(190, 60, 255), function()
				local myPos
				local c = lp.Character
				local r = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Head") or c.PrimaryPart)
				myPos = r and r.Position
				local dist = myPos and part.Parent and math.floor((myPos - part.Position).Magnitude) or 0
				local status = (workspace:GetAttribute("DapperJackActive") == true) and "<font color='rgb(80,255,100)'>[Active]</font>" or "<font color='rgb(200,200,200)'>[Gateway]</font>"
				return string.format("<b><font color='rgb(190,60,255)'>Dapper Jack Portal</font></b> %s\n<font color='rgb(220,220,220)'>%d studs</font>", status, dist)
			end, nil, nil, "HalloweenBossPortal")
		end
	end

	local doors, allDoors = Module.GetHalloweenDoors and Module:GetHalloweenDoors() or {}
	for _, d in ipairs(allDoors or {}) do
		if d and d.Parent then
			local isJackDoor = d.Name:find("Jack") or d:GetAttribute("BossDoor") == true or d:GetAttribute("ArenaDoor") == true
			if isJackDoor then
				local proxPart = d:FindFirstChild("Proximity") or d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart")
				if proxPart and not proxPart:FindFirstChild("ESPquantumONYX") then
					AddESP(proxPart, Color3.fromRGB(220, 80, 255), function()
						local myPos
						local c = lp.Character
						local r = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Head") or c.PrimaryPart)
						myPos = r and r.Position
						local dist = myPos and proxPart.Parent and math.floor((myPos - proxPart.Position).Magnitude) or 0
						return string.format("<b><font color='rgb(220,80,255)'>Boss Door</font></b>\n<font color='rgb(220,220,220)'>%d studs</font>", dist)
					end, nil, nil, "HalloweenBossPortal")
				end
			end
		end
	end
end

function HalloweenESP()
	if not Settings.ESPHalloween then
		ClearESP("CursedSnowman")
		ClearESP("HalloweenPumpkin")
		ClearESP("HalloweenBossPortal")
		return
	end
	if Settings.ESP_CursedSnowman then pcall(HalloweenCursedSnowmanESP) else ClearESP("CursedSnowman") end
	if Settings.ESP_Pumpkins then pcall(HalloweenPumpkinsESP) else ClearESP("HalloweenPumpkin") end
	if Settings.ESP_HalloweenBossesPortal then pcall(HalloweenBossPortalESP) else ClearESP("HalloweenBossPortal") end
end

local function CheckSafeZone(p)
	if not (p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Humanoid")) then return false end
	local hrp = p.Character.HumanoidRootPart
	local isProtected = p.Character:FindFirstChild("ForceField") ~= nil
	if isProtected then return true end
	for _, zone in ipairs(Workspace:GetChildren()) do
		if zone:IsA("BasePart") and (zone.Name:find("SafeZone")) then
			local dist = (hrp.Position - zone.Position).Magnitude
			if dist < (zone.Size.Magnitude / 2 + 10) then return true end
		end
	end
	return false
end
Module.GameData = (function()
	local GameData = { CurrentQuest = nil, GetPvPTarget = GetPvPTarget }
	function GameData:GetNearest(Range)
		local Nearest = nil
		local Minimum = Range or math.huge
		local MyChar = lp.Character
		local MyHRP = MyChar and (MyChar:FindFirstChild("HumanoidRootPart") or MyChar.PrimaryPart)
		if not MyHRP then return nil end
		local MyPos = MyHRP.Position

		for _, Enemy in ipairs(Enemies:GetChildren()) do
			local RootPart = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
			local EnemyHum = Enemy:FindFirstChildOfClass("Humanoid")
			if RootPart and EnemyHum and EnemyHum.Health > 0 then
				local Distance = (MyPos - RootPart.Position).Magnitude
				if Distance <= (Settings.checknearestdist or 500) and Distance < Minimum then
					Minimum = Distance
					Nearest = Enemy
				end
			end
		end
		return Nearest
	end

	function GameData:GetNearestPlayer()
		local NearestPlayer, MinDistance = nil, math.huge
		local MyChar = lp.Character
		local MyHRP = MyChar and (MyChar:FindFirstChild("HumanoidRootPart") or MyChar.PrimaryPart)
		if not MyHRP then return nil end
		local MyPos = MyHRP.Position

		for _, TargetPlayer in ipairs(Players:GetPlayers()) do
			if TargetPlayer ~= lp and CheckPlayerAlly(TargetPlayer) and TargetPlayer.Character and TargetPlayer.Character.Parent then
				local TargetHum = TargetPlayer.Character:FindFirstChildOfClass("Humanoid")
				local TargetHRP = TargetPlayer.Character:FindFirstChild("HumanoidRootPart") or
					TargetPlayer.Character.PrimaryPart
				if TargetHum and TargetHum.Health > 0 and TargetHRP and not CheckSafeZone(TargetPlayer) then
					local Distance = (TargetHRP.Position - MyPos).Magnitude
					if Distance < MinDistance then
						MinDistance = Distance
						NearestPlayer = TargetPlayer
					end
				end
			end
		end
		return NearestPlayer
	end

	function GameData:PlatesBartilo()
		local Plates = Map.Dressrosa.BartiloPlates
		local SandYellow = BrickColor.new("Sand yellow")
		for i = 1, 8 do
			local p = Plates["Plate" .. i]
			if p.BrickColor == SandYellow then return "Plate" .. i end
		end
		return
	end

	local BlacklistedChests = {}
	GameData.VisitedChests = {}
	GameData.CurrentChest = nil
	GameData.ChestTargetTime = 0
	GameData.ChestNearTime = 0

	local VisitedChests = GameData.VisitedChests

	local function BlacklistChest(Chest, Duration)
		if not Chest then return end
		BlacklistedChests[Chest] = tick() + (Duration or 60)
	end
	GameData.BlacklistChest = BlacklistChest

	local function HookChest(Chest)
		if not Chest or not Chest:IsA("Instance") then return end
		Chest:GetAttributeChangedSignal("IsDisabled"):Connect(function()
			if not Chest:GetAttribute("IsDisabled") then
				BlacklistedChests[Chest] = nil
			end
		end)
	end
	for _, V in ipairs(CollectionService:GetTagged("_ChestTagged")) do
		HookChest(V)
	end
	CollectionService:GetInstanceAddedSignal("_ChestTagged"):Connect(HookChest)

	local function IsChestSpawned(Chest)
		if not Chest or not Chest.Parent then return false end
		if not CollectionService:HasTag(Chest, "_ChestTagged") then return false end
		if not Chest:IsA("BasePart") and not Chest:IsA("Model") then return false end

		if BlacklistedChests[Chest] and tick() < BlacklistedChests[Chest] then
			return false
		end

		if Chest:GetAttribute("IsDisabled") == true or Chest:GetAttribute("Collected") == true then
			return false
		end

		local TargetPart = Chest:IsA("BasePart") and Chest or (Chest.PrimaryPart or Chest:FindFirstChildWhichIsA("BasePart"))
		if not TargetPart then return false end

		local HasTouch = Chest:FindFirstChildWhichIsA("TouchTransmitter", true)
		if not HasTouch then return false end
		return true
	end

	local function GetChestType(Chest)
		local Name = Chest.Name
		if Name == "Chest3" or Name == "DiamondChest" or Name:lower():find("diamond") then
			return "Diamond"
		elseif Name == "Chest2" or Name == "GoldChest" or Name:lower():find("gold") then
			return "Gold"
		elseif Name == "Chest1" or Name == "SilverChest" or Name:lower():find("silver") or Name:lower():find("bronze") or Name:lower():find("wood") or Name:lower():find("normal") then
			return "Silver"
		end
		if Chest.Parent then
			local PName = Chest.Parent.Name:lower()
			if PName:find("diamond") then return "Diamond" end
			if PName:find("gold") then return "Gold" end
			if PName:find("silver") or PName:find("bronze") or PName:find("wood") or PName:find("normal") then
				return "Silver"
			end
		end
		return "Silver"
	end

	local function MatchesChestFilter(Chest)
		local Filter = Settings.ChestFilterType
		if not Filter or Filter == "All" then return true end
		local CType = GetChestType(Chest)

		if type(Filter) == "table" then
			if #Filter == 0 then return true end
			for _, V in pairs(Filter) do
				if V == CType or (type(V) == "string" and V:find(CType)) then
					return true
				end
			end
			if Filter[CType] == true then
				return true
			end
			return false
		elseif type(Filter) == "string" then
			if Filter == "Diamond" or Filter == "Diamond Only" then
				return CType == "Diamond"
			elseif Filter == "Gold" or Filter == "Gold Only" then
				return CType == "Gold"
			elseif Filter == "Silver" or Filter == "Silver Only" or Filter == "Normal" or Filter == "Normal Only" then
				return CType == "Silver"
			elseif Filter == "Diamond & Gold" then
				return CType == "Diamond" or CType == "Gold"
			elseif Filter == "Gold & Silver" then
				return CType == "Gold" or CType == "Silver"
			end
			return true
		end

		return true
	end

	function GameData:DetectChest()
		local HRP = lp.Character and (lp.Character:FindFirstChild("HumanoidRootPart") or lp.Character.PrimaryPart)
		if not HRP then return nil end

		local AllMode = false
		do
			local Filter = Settings.ChestFilterType
			if not Filter or (type(Filter) == "string" and (Filter == "All" or Filter == "")) then
				AllMode = true
			elseif type(Filter) == "table" then
				local d, g, s = false, false, false
				for _, v in pairs(Filter) do
					if v == "Diamond" then d = true elseif v == "Gold" then g = true elseif v == "Silver" then s = true end
				end
				if d and g and s then AllMode = true end
			end
		end

		local BestChest = nil
		local BestRank = -1
		local BestInWs = false
		local BestDist = math.huge

		local TaggedChests = CollectionService:GetTagged("_ChestTagged")

		if AllMode then
			for vc, _ in pairs(VisitedChests) do
				if not vc or not vc.Parent or not CollectionService:HasTag(vc, "_ChestTagged") then
					VisitedChests[vc] = nil
				end
			end

			local AvailableCount = 0
			local UnvisitedCount = 0

			for _, V in ipairs(TaggedChests) do
				if IsChestSpawned(V) and MatchesChestFilter(V) then
					AvailableCount = AvailableCount + 1
					if not VisitedChests[V] then
						UnvisitedCount = UnvisitedCount + 1
					end
				end
			end
			if AvailableCount > 0 and UnvisitedCount == 0 then
				table.clear(VisitedChests)
			end
			for _, V in ipairs(TaggedChests) do
				if IsChestSpawned(V) and MatchesChestFilter(V) and not VisitedChests[V] then
					local CF = V:IsA("BasePart") and V.CFrame or (V:IsA("Model") and (V.PrimaryPart and V.PrimaryPart.CFrame or V:GetPivot()))
					local CPos = CF and CF.Position or nil
					if CPos then
						local Distance = (HRP.Position - CPos).Magnitude
						local InWs = V:IsDescendantOf(workspace)

						local IsBetter = false
						if InWs and not BestInWs then
							IsBetter = true
						elseif InWs == BestInWs and Distance < BestDist then
							IsBetter = true
						end

						if IsBetter then
							BestChest = V
							BestInWs = InWs
							BestDist = Distance
						end
					end
				end
			end
		else
			for _, V in ipairs(TaggedChests) do
				if IsChestSpawned(V) and MatchesChestFilter(V) then
					local CF = V:IsA("BasePart") and V.CFrame or (V:IsA("Model") and (V.PrimaryPart and V.PrimaryPart.CFrame or V:GetPivot()))
					local CPos = CF and CF.Position or nil
					if CPos then
						local Distance = (HRP.Position - CPos).Magnitude
						local CType = GetChestType(V)
						local Rank = (CType == "Diamond" and 3) or (CType == "Gold" and 2) or (CType == "Silver" and 1) or 0
						local InWs = V:IsDescendantOf(workspace)

						local IsBetter = false
						if Rank > BestRank then
							IsBetter = true
						elseif Rank == BestRank then
							if InWs and not BestInWs then
								IsBetter = true
							elseif InWs == BestInWs and Distance < BestDist then
								IsBetter = true
							end
						end
						if IsBetter then
							BestChest = V
							BestRank = Rank
							BestInWs = InWs
							BestDist = Distance
						end
					end
				end
			end
		end

		return BestChest
	end

	function GameData:GetRaidIslands()
		local Islands = WorldOrigin:WaitForChild("Locations")
		for i = 5, 1, -1 do
			local Name = "Island " .. i
			for _, v in ipairs(Islands:GetChildren()) do
				if v.Name == Name and v:IsA("Part") and (lp.Character.PrimaryPart.Position - v.Position).Magnitude < 3500 then
					return v
				end
			end
		end
		return
	end

	function GameData:GetCurrentRaidIslandIndex()
		local Island = self:GetRaidIslands()
		if Island and Island.Name:match("Island (%d+)") then return tonumber(Island.Name:match("Island (%d+)")) end
		return nil
	end

	function GameData:GetDungeonProps(Island)
		if not Island then return nil end
		if not Island:FindFirstChild("Props") then return nil end
		for _, x in next, Island.Props:GetChildren() do
			if x:GetAttribute("KitsuneMarkActive") == true or x:GetAttribute("Speed") == 5 then return x end
		end
		return nil
	end

	function GameData:Checkelites()
		for _, v in pairs({ "Urban", "Deandre", "Diablo" }) do
			if UtilQ:CheckMon(v) then return v end
		end
		for _, v in pairs({ "Urban", "Deandre", "Diablo" }) do
			if VerifyQuest(v) then return v end
		end
		return nil
	end

	function GameData:DetectPirateRaid()
		local CastlePos = Vector3.new(-5542, 314, -2971)
		for _, v in ipairs(Workspace.Enemies:GetChildren()) do
			local hrp = v:FindFirstChild("HumanoidRootPart") or v.PrimaryPart
			local hum = v:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and (hrp.Position - CastlePos).Magnitude <= 1200 and not string.find(v.Name:lower(), "indra") and not string.find(v.Name, "Boss") and v.Name ~= "Blank Buddy" then
				return v
			end
		end
		return nil
	end

	function GameData:GetDungeonIslands()
		local Dungeon = Map:FindFirstChild("Dungeon")
		if not Dungeon then return nil end
		local CurrentIsland, CurrentDist, CurrentIndex = nil, math.huge, 0
		for i = 1, 100 do
			local Island = Dungeon:FindFirstChild(tostring(i))
			if Island then
				local Distance = (HumanoidRootPart.Position - Island:GetPivot().Position).Magnitude
				local Size = Island:GetExtentsSize()
				local Radius = math.max(Size.X, Size.Y, Size.Z) / 2 + 100
				if Distance < Radius and Distance < CurrentDist then
					CurrentDist = Distance
					CurrentIsland = Island
					CurrentIndex = i
				end
			end
		end
		if not CurrentIsland then return nil end
		local NextIsland = Dungeon:FindFirstChild(tostring(CurrentIndex + 1))
		if not NextIsland then return nil end
		if CurrentIsland:FindFirstChild("ExitTeleporter") and CurrentIsland.ExitTeleporter:FindFirstChild("Root") then
			return CurrentIsland.ExitTeleporter.Root
		end
		return nil
	end

	function GameData:HazePosition()
		local QuestHaze = lp:FindFirstChild("QuestHaze")
		if not QuestHaze then return nil end

		local Nearest, NearestDistance = nil, math.huge
		for _, Haze in ipairs(QuestHaze:GetChildren()) do
			if Haze.Value > 0 then
				for _, v in pairs(Enemies:GetChildren()) do
					if v:IsA("Model") and string.find(v.Name, Haze.Name) and v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("HazeESP") then
						local Distance = lp:DistanceFromCharacter(v.HumanoidRootPart.Position)
						if Distance < NearestDistance then
							NearestDistance = Distance
							Nearest = v.HumanoidRootPart.Position
						end
					end
				end
				if not Nearest then
					local NearestPart = nil
					for _, v in pairs(WorldOrigin.EnemySpawns:GetChildren()) do
						if string.find(v.Name, Haze.Name) and not v:FindFirstChild("Ignored") then
							local Distance = lp:DistanceFromCharacter(v.Position)
							if Distance < NearestDistance then
								NearestDistance = Distance
								Nearest = v.Position
								NearestPart = v
							end
						end
					end
					if NearestPart and NearestDistance <= 100 then
						local Q = NearestPart
						Instance.new("IntValue", Q).Name = "Ignored"
					elseif not NearestPart then
						for _, v in pairs(WorldOrigin.EnemySpawns:GetChildren()) do
							if string.find(v.Name, Haze.Name) and v:FindFirstChild("Ignored") then
								v.Ignored:Destroy()
							end
						end
					end
				end
			end
		end
		return Nearest
	end

	function GameData:HazeMobs()
		local QuestHaze = lp:FindFirstChild("QuestHaze")
		if not QuestHaze then return nil end

		local Nearest, NearestDistance = nil, math.huge
		for _, Haze in ipairs(QuestHaze:GetChildren()) do
			if Haze.Value > 0 then
				for _, v in pairs(Enemies:GetChildren()) do
					if v:IsA("Model") and string.find(v.Name, Haze.Name) and v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 and v:FindFirstChild("HazeESP") and Module:IsReady(v) then
						local Distance = lp:DistanceFromCharacter(v.HumanoidRootPart.Position)
						if Distance < NearestDistance then
							NearestDistance = Distance
							Nearest = v
						end
					end
				end
			end
		end
		return Nearest
	end

	function GameData:GetPathButton()
		for _, v in next, Map["Boat Castle"].Summoner:FindFirstChild("Circle"):GetChildren() do
			if v and v.Name == "Part" and v:FindFirstChild("Part") and v.Part.BrickColor ~= BrickColor.new("Lime green") then
				return
					v.Part
			end
		end
		return
	end

	function GameData:GetPathFruit()
		for _, v in next, Workspace:GetChildren() do
			if v:IsA("Tool") and v.Name:find("Fruit") then
				return v
			elseif v:IsA("Model") and v.Name:find("Fruit") and v.Name ~= "Fruit1" and not v.Name:find("Dealer") and not v.Name:find("Shop") then
				if v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart") then
					return v
				end
			end
		end
		return nil
	end

	function GameData:CheckQuestStatus()
		local Result
		pcall(function()
			Net:WaitForChild("RF/DragonHunter"):InvokeServer({ Context = "RequestQuest" })
		end)
		pcall(function()
			Result = Net:WaitForChild("RF/DragonHunter"):InvokeServer({ Context = "Check" })
		end)
		local Quest = false
		local Mobs, Progress, QuestType
		if Result and Result.Text then
			local QuestText = tostring(Result.Text)
			if QuestText:find("Destroy") or QuestText:find("Tree") then
				Quest = true
				QuestType = 2
				Progress = tonumber(QuestText:match("%d+")) or 10
				Mobs = "Tree"
			elseif QuestText:find("Defeat") or QuestText:find("Enforcer") or QuestText:find("Assailant") or QuestText:find("Venomous") then
				Quest = true
				QuestType = 1
				Progress = tonumber(QuestText:match("%d+")) or 0
				for _, MobName in ipairs({ "Hydra Enforcer", "Venomous Assailant" }) do
					if QuestText:find(MobName) or QuestText:find(MobName:gsub(" ", "")) then
						Mobs = MobName
						break
					end
				end
				if not Mobs then
					if QuestText:find("Venomous") or QuestText:find("Assailant") then
						Mobs = "Venomous Assailant"
					else
						Mobs = "Hydra Enforcer"
					end
				end
			end
		end
		return Quest, Mobs, Progress, QuestType
	end

	function GameData:TaskDone()
		local Notification = lp.PlayerGui:FindFirstChild("Notifications")
		if Notification then
			for _, v in ipairs(Notification:GetChildren()) do
				for _, x in ipairs(v:GetChildren()) do
					if x:IsA("TextLabel") then
						local active = x.Visible and (x.TextTransparency or 0) < 0.9 and (not x.Parent:IsA("GuiObject") or x.Parent.Visible)
						if active then
							if not x:GetAttribute("BlazeDone") and (string.find(x.Text, "Task completed!") or string.find(x.Text, "Head back to the Dojo")) then
								x:SetAttribute("BlazeDone", true)
								return true
							end
						else
							x:SetAttribute("BlazeDone", nil)
						end
					end
				end
			end
		end
		return false
	end
	local SeaDodgeState = {
		TerrorDodgeUntil = 0,
		SeabeastDodgeUntil = 0,
		ActiveSBConn = nil,
		ActiveSBMob = nil,
	}

	pcall(function()
		if WorldOrigin then
			WorldOrigin.ChildAdded:Connect(function(child)
				local name = child.Name:lower()
				if name:find("sharksplash") or name:find("chargeup") or name:find("sharkslam") or name:find("spin") or name:find("chargemodel") then
					SeaDodgeState.TerrorDodgeUntil = math.max(SeaDodgeState.TerrorDodgeUntil, tick() + 3.5)
				end
				if name:find("waterbeam") or name:find("lightbullet") or name:find("waterball") or name:find("seabeastattack") then
					SeaDodgeState.SeabeastDodgeUntil = math.max(SeaDodgeState.SeabeastDodgeUntil, tick() + 5.0)
				elseif child:IsA("BasePart") then
					if child.BrickColor == BrickColor.new("Toothpaste") or child.BrickColor == BrickColor.new("Institutional white") then
						SeaDodgeState.SeabeastDodgeUntil = math.max(SeaDodgeState.SeabeastDodgeUntil, tick() + 5.0)
					end
				end
			end)
		end
	end)

	function GameData:HookSeabeastAnimations(sb)
		if not sb or SeaDodgeState.ActiveSBMob == sb then return end
		if SeaDodgeState.ActiveSBConn then
			pcall(function() SeaDodgeState.ActiveSBConn:Disconnect() end)
			SeaDodgeState.ActiveSBConn = nil
		end
		local hum = sb:FindFirstChildOfClass("Humanoid") or sb:FindFirstChild("Humanoid")
		if not hum or not hum:IsA("Humanoid") then return end
		SeaDodgeState.ActiveSBMob = sb
		SeaDodgeState.ActiveSBConn = hum.AnimationPlayed:Connect(function(track)
			local animId = tostring(track.Animation and track.Animation.AnimationId or "")
			if animId:find("8708222556") then
				task.delay(0.7, function()
					SeaDodgeState.SeabeastDodgeUntil = math.max(SeaDodgeState.SeabeastDodgeUntil, tick() + 6)
				end)
			elseif animId:find("8708221792") then
				task.delay(1.9, function()
					SeaDodgeState.SeabeastDodgeUntil = math.max(SeaDodgeState.SeabeastDodgeUntil, tick() + 7)
				end)
			end
		end)
	end

	function GameData:DodgeSeabeast()
		if not (Settings and Settings.DodgefSeabeast ~= false) then return false end
		if tick() < SeaDodgeState.SeabeastDodgeUntil then
			return true
		end
		if WorldOrigin then
			for _, v in ipairs(WorldOrigin:GetChildren()) do
				local name = v.Name:lower()
				if name:find("waterbeam") or name:find("lightbullet") or name:find("waterball") then
					SeaDodgeState.SeabeastDodgeUntil = math.max(SeaDodgeState.SeabeastDodgeUntil, tick() + 3.0)
					return true
				elseif v:IsA("Part") then
					if v.BrickColor == BrickColor.new("Toothpaste") or v.BrickColor == BrickColor.new("Institutional white") then
						SeaDodgeState.SeabeastDodgeUntil = math.max(SeaDodgeState.SeabeastDodgeUntil, tick() + 3.0)
						return true
					end
				end
			end
		end
		return false
	end

	function GameData:TerrorDodge()
		if not (Settings and Settings.DodgeTerror ~= false) then return false end
		if tick() < SeaDodgeState.TerrorDodgeUntil then
			return true
		end
		if WorldOrigin then
			for _, v in ipairs(WorldOrigin:GetChildren()) do
				local name = v.Name:lower()
				if name:find("sharksplash") or name:find("chargeup") or name:find("sharkslam") or name:find("spin") or name:find("chargemodel") then
					SeaDodgeState.TerrorDodgeUntil = math.max(SeaDodgeState.TerrorDodgeUntil, tick() + 2.5)
					return true
				end
			end
		end
		return false
	end

	local ReusableSeaEventTargets = {}
	function GameData:GetSeaEventTargets()
		local selected = Settings.SeaEventTargets
		if type(selected) == "number" then selected = (PreData.SeaEventTargets or {})[selected] end
		local targets = ReusableSeaEventTargets
		table.clear(targets)
		if not selected then return targets end
		if type(selected) == "table" then
			for k, v in pairs(selected) do
				local raw = (v == true and k) or (type(k) == "number" and type(v) == "string" and v) or nil
				if raw then
					local mapped = (raw == "Sea Beast" and "SeaBeast")
						or (raw == "Terror Shark" and "Terrorshark")
						or (raw == "Pirate Brigade" and "PirateBrigade")
						or (raw == "Pirate Grand Brigade" and "PirateGrandBrigade")
						or (raw == "Ghost Ship" and "FishBoat")
						or raw
					table.insert(targets, mapped)
				end
			end
		elseif type(selected) == "string" then
			local mapped = (selected == "Sea Beast" and "SeaBeast")
				or (selected == "Terror Shark" and "Terrorshark")
				or (selected == "Pirate Brigade" and "PirateBrigade")
				or (selected == "Pirate Grand Brigade" and "PirateGrandBrigade")
				or (selected == "Ghost Ship" and "FishBoat")
				or selected
			table.insert(targets, mapped)
		end
		return targets
	end

	function GameData:TyrantEyes()
		local Model = Map:FindFirstChild("TikiOutpost") and Map.TikiOutpost:FindFirstChild("IslandModel")
		if not Model then return 0 end
		local ChucksE = Model:FindFirstChild("IslandChunks") and Model.IslandChunks:FindFirstChild("E")
		local Eyes = { Model:FindFirstChild("Eye1"), Model:FindFirstChild("Eye2"), ChucksE:FindFirstChild("Eye3"), ChucksE:FindFirstChild("Eye4"), }
		local Count = 0
		for _, v in ipairs(Eyes) do
			if v and v.Transparency == 0 then
				Count = Count + 1
			end
		end
		return Count
	end

	function GameData:CheckSeaLevel()
		local sel = Settings.SeaLevelSelected
		if sel == 1 or sel == "Level 1" then return CFrame.new(-21998.375, 30.0006, -682.309)
		elseif sel == 2 or sel == "Level 2" then return CFrame.new(-26779.5215, 30.0005, -822.858)
		elseif sel == 3 or sel == "Level 3" then return CFrame.new(-31171.957, 30.0001, -2256.9377)
		elseif sel == 4 or sel == "Level 4" then return CFrame.new(-34054.6875, 30.2187, -2560.1201)
		elseif sel == 5 or sel == "Level 5" then return CFrame.new(-38887.5547, 30.0004, -2162.9902)
		elseif sel == 7 or sel == "Infinite" then return CFrame.new(-10000000, 31, 37016.25)
		end
		return CFrame.new(-44541.7617, 30.0003, -1244.8584)
	end

	function GameData:CheckBerries()
		for _, v in next, CollectionService:GetTagged("BerryBush") do
			for i, val in pairs(v:GetAttributes()) do
				if i:sub(1, 12) == "_BerryCFrame" and type(val) == "string" and #val > 0 then
					return true
				end
			end
			for _, Child in ipairs(v:GetChildren()) do
				if (Child:IsA("Model") or Child:IsA("BasePart")) and (Child.Name:find("Berry") or Child.Name:find("Fruit")) then
					return true
				end
			end
		end
		return false
	end

	return GameData
end)()
local GameData = Module.GameData
function Module:GetSeaCombatTarget()
	if not Settings.AutoSail or not Settings.AutoFarmSeaEvents or (Settings.AutoFindLeviatan and Settings.AutoIgnoreSeaEventsLeviathan) then
		self.SeaCombatTarget, self.SeaCombatType = nil, nil
		return nil
	end
	local Char = lp.Character
	local Root = Char and Char:FindFirstChild("HumanoidRootPart")
	if not Root then return nil end
	local Types = GameData:GetSeaEventTargets()
	local function Match(Mob, Kind, Range)
		if not Mob or not Mob.Parent or not Module:IsReady(Mob) then return false end
		local Part = Mob:FindFirstChild("HumanoidRootPart") or Mob:FindFirstChild("Engine") or Mob:FindFirstChildWhichIsA("BasePart")
		if not Part or not Part:IsA("BasePart") then return false end
		local D = Part.Position - Root.Position
		return Vector3.new(D.X, 0, D.Z).Magnitude <= Range
	end
	if self.SeaCombatType and table.find(Types, self.SeaCombatType) and Match(self.SeaCombatTarget, self.SeaCombatType, 2200) then
		return self.SeaCombatTarget, self.SeaCombatType
	end
	self.SeaCombatTarget, self.SeaCombatType = nil, nil
	for _, Kind in ipairs(Types) do
		local Folder = Kind == "SeaBeast" and SeaBeasts or Enemies
		for _, Mob in ipairs(Folder:GetChildren()) do
			if (Kind == "SeaBeast" or Mob.Name:find(Kind, 1, true)) and Match(Mob, Kind, 1500) then
				self.SeaCombatTarget, self.SeaCombatType = Mob, Kind
				return Mob, Kind
			end
		end
	end
	return
end
function Module:ClearBoatProtection()
	for _, Boat in ipairs(Boats:GetChildren()) do
		for _, Obj in ipairs(Boat:GetDescendants()) do
			if Obj.Name == "BoatProtectBP" or Obj.Name == "BoatProtectBV" then
				if Obj:IsA("BodyPosition") or Obj:IsA("BodyVelocity") then Obj:Destroy() end
			end
		end
	end
end
Module.SubFunction = (function()
	local SubFunc = {}
	function SubFunc:Attack(Mob, Bring, skipTween)
		if not Mob then return end
		if not Character then return end
		local eHumanoid = Mob:FindFirstChildOfClass("Humanoid")
		local HRP = Mob:FindFirstChild("HumanoidRootPart") or Mob.PrimaryPart
		if not HRP then return end
		if Mob:IsDescendantOf(Workspace) and eHumanoid and eHumanoid.Health <= 0 then return end

		if not skipTween then
			Tween:topos(UtilQ:GetFarmCFrame(HRP), true)
		end
		if Mob:IsDescendantOf(Workspace) then
			if Settings.MasteryFarm then
				if eHumanoid and eHumanoid.Health / eHumanoid.MaxHealth > Settings.HealthMob / 100 then
					AimbotMob = nil
					UtilQ:EquipWeapon()
				else
					AimbotMob = HRP
					UseAllSkill()
					AimbotMob = nil
				end
			else
				AimbotMob = nil
				if Settings.AutoMasterySwords then
					UtilQ:EquipWeapon("Sword")
				else
					UtilQ:EquipWeapon()
				end
			end
			UtilQ:AutoHaki()
			if Bring ~= false and Settings.BringMonster then
				UtilQ:BringEnemies(Mob)
			end
		end
	end

	function SubFunc:AttackTarget(Target)
		if not Target or not Target.Parent then return end
		UtilQ:AutoHaki()
		UtilQ:EquipWeapon()

		local NetMod = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")

		if not self._RegisterAttack then
			self._RegisterAttack = NetMod and NetMod:FindFirstChild("RE/RegisterAttack")
		end

		if not self._RegisterHit and NetMod then
			pcall(function()
				self._RegisterHit = require(NetMod):RemoteEvent("RegisterHit", true)
			end)
			if not self._RegisterHit then
				self._RegisterHit = NetMod:FindFirstChild("RE/RegisterHit")
			end
		end

		local RootPart = (Target:IsA("BasePart") and Target) or Target.PrimaryPart or Target:FindFirstChild("RootPart") or Target:FindFirstChild("Hitbox") or Target:FindFirstChild("Handle") or Target:FindFirstChildWhichIsA("BasePart", true)

		if not RootPart then return end
		if FastAttack and FastAttack.CurrentTarget then
			FastAttack.CurrentTarget(Target)
		end
		if FastAttack and FastAttack.Attack then FastAttack.Attack() end
		local MyChar = lp and lp.Character
		local Tool = MyChar and MyChar:FindFirstChildOfClass("Tool")
		if Tool then pcall(function() Tool:Activate() end) end
		if self._RegisterAttack then pcall(function() self._RegisterAttack:FireServer(0) end) end
		if self._RegisterHit then
			pcall(function()
				self._RegisterHit:FireServer(RootPart, { { Target, RootPart } })
				self._RegisterHit:FireServer(RootPart)
			end)
		end
	end

	function GetNearestBoatDealerCF()
		local MyPos = lp.Character and lp.Character:GetPivot().Position or Vector3.zero
		local ClosestCF = nil
		local ClosestDist = math.huge

		local npcsFolder = Workspace:FindFirstChild("NPCs")
		if npcsFolder then
			for _, npc in ipairs(npcsFolder:GetChildren()) do
				if npc.Name:find("Boat Dealer") or npc.Name:find("Luxury Boat") then
					local pivot = npc:GetPivot()
					local dist = (pivot.Position - MyPos).Magnitude
					if dist < ClosestDist then
						ClosestDist = dist
						ClosestCF = pivot
					end
				end
			end
		end

		if not ClosestCF or ClosestDist > 15000 then
			local Docks = {}
			if Sea_3 then
				Docks = { Vector3.new(-16204.0810546875, 9.0863618850708, 479.2259521484375),
					Vector3.new(-5400, 15, -2900),
					Vector3.new(-6078, 15, -2207),
					Vector3.new(-13274, 15, -7814),
					Vector3.new(5200, 15, 1000),
					Vector3.new(2284, 15, 905),
				}
			elseif Sea_2 then
				Docks = { Vector3.new(-13.488054275512695, 10.311711311340332, 2927.692),
					Vector3.new(-5330, 5, -714),
					Vector3.new(-25, 15, 874),
					Vector3.new(-2200, 15, -3000),
					Vector3.new(600, 15, -5300),
					Vector3.new(-3000, 15, -10000),
				}
			else
				Docks = { Vector3.new(94, 5, 1374),
					Vector3.new(-2800, 5, 2100),
					Vector3.new(-1400, 15, 300),
					Vector3.new(-1100, 15, 3900),
					Vector3.new(1060, 16, 1428),
					Vector3.new(-650, 15, 1500),
					Vector3.new(1100, 15, -1200),
					Vector3.new(-4800, 15, 4200),
					Vector3.new(4800, 15, 700),
					Vector3.new(5100, 15, 4100),
				}
			end
			for _, pos in ipairs(Docks) do
				local dist = (pos - MyPos).Magnitude
				if dist < ClosestDist then
					ClosestDist = dist
					ClosestCF = CFrame.new(pos)
				end
			end
		end

		return ClosestCF or
			(Sea_3 and CFrame.new(-16204.0810546875, 9.0863618850708, 479.2259521484375) or Sea_2 and CFrame.new(-13.488054275512695, 10.311711311340332, 2927.692) or CFrame.new(94, 5, 1374))
	end

	function NormalizeBoatName(name)
		local raw = name or Settings.BoatSelected
		if typeof(raw) == "number" and Data and Data.BoatsList then
			raw = Data.BoatsList[raw]
		end
		if typeof(raw) ~= "string" or raw == "" then
			raw = "PirateBrigade"
		end

		local teamName = lp and lp.Team and tostring(lp.Team) or "Pirates"
		local isMarine = string.find(teamName, "Marine") ~= nil

		if raw == "Brigade" or raw == "PirateBrigade" or raw == "MarineBrigade" then
			return isMarine and "MarineBrigade" or "PirateBrigade"
		elseif raw == "Grand Brigade" or raw == "GrandBrigade" or raw == "PirateGrandBrigade" or raw == "MarineGrandBrigade" then
			return isMarine and "MarineGrandBrigade" or "PirateGrandBrigade"
		elseif raw == "Sloop" or raw == "PirateSloop" or raw == "MarineSloop" then
			return isMarine and "MarineSloop" or "PirateSloop"
		end

		return raw
	end
	Module.NormalizeBoatName = NormalizeBoatName
	function BuyBoatSafe(boatName, bypassCheck)
		if not Module:CanAutoDrive() then return false end
		local finalBoatName = NormalizeBoatName(boatName)
		local dockCF = GetNearestBoatDealerCF()
		if not bypassCheck and UtilQ and UtilQ:GetDistance(dockCF) > 30 then
			Tween:topos(dockCF)
			return false
		end
		if not Module:CanAutoDrive() then return false end
		CommF_:InvokeServer("BuyBoat", finalBoatName)
		task.wait(2)
		return true
	end

	local function IsOnSeaIsland()
		local curLoc = lp:GetAttribute("CurrentLocation")
		if curLoc then
			if curLoc:find("Prehistoric") or curLoc:find("Kitsune") or curLoc:find("Mirage") or curLoc:find("Frozen") then
				return true
			end
		end
		if lp:GetAttribute("PrehistoricIslandParticipant") then
			return true
		end
		local myPos = (HumanoidRootPart and HumanoidRootPart.Position) or (lp.Character and lp.Character:GetPivot().Position)
		if not myPos then return false end

		local seaIslands = {
			Map:FindFirstChild("PrehistoricIsland"),
			Map:FindFirstChild("KitsuneIsland"),
			Map:FindFirstChild("MysticIsland"),
			Map:FindFirstChild("FrozenHeart"),
			WorldOrigin and WorldOrigin:FindFirstChild("Locations") and WorldOrigin.Locations:FindFirstChild("Frozen Dimension"),
			WorldOrigin and WorldOrigin:FindFirstChild("Locations") and WorldOrigin.Locations:FindFirstChild("Prehistoric Island"),
			WorldOrigin and WorldOrigin:FindFirstChild("Locations") and WorldOrigin.Locations:FindFirstChild("Kitsune Island"),
			WorldOrigin and WorldOrigin:FindFirstChild("Locations") and WorldOrigin.Locations:FindFirstChild("Mirage Island"),
		}
		for _, island in ipairs(seaIslands) do
			if island then
				local islandPos = (island:IsA("Model") and island:GetPivot().Position) or (island:IsA("BasePart") and island.Position)
				if islandPos and (myPos - islandPos).Magnitude <= 3000 then
					return true
				end
			end
		end
		return false
	end
	SubFunc.IsOnSeaIsland = IsOnSeaIsland

	local function ShouldResetCharacterForBoat(myRoot)
		if not Settings.ResetPlayerdestroyboat then
			return false
		end
		if not Sea_3 then
			return false
		end
		local spawn = PlrData and PlrData:FindFirstChild("LastSpawnPoint") and PlrData.LastSpawnPoint.Value
		if spawn ~= "Tiki" and spawn ~= "Tiki2" then
			return false
		end
		if IsOnSeaIsland() then
			return false
		end
		local curLoc = lp:GetAttribute("CurrentLocation")
		if curLoc == "Tiki Outpost" then
			return false
		end

		local dockCF = GetNearestBoatDealerCF()
		local myPos = myRoot and myRoot.Position
		if myPos and dockCF and (myPos - dockCF.Position).Magnitude > 1000 then
			return true
		end
		return false
	end
	SubFunc.ShouldResetCharacterForBoat = ShouldResetCharacterForBoat

	function SubFunc:AutoBoatSail(target, BoardOnly)
		if not Module:CanAutoDrive() then return end
		local Owner = Module.SeaDriveThread == coroutine.running() and "AutoSail" or Module.ActiveFunction
		if Owner and Settings[Owner] ~= true then return end
		if Owner == "AutoSail" and (not Settings.AutoSail or (Settings.Auto_Fishing and not BoardOnly)) then return end
		local char = lp.Character
		local myHum = char and char:FindFirstChildOfClass("Humanoid")
		local myRoot = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
		if not char or not myHum or myHum.Health <= 0 or not myRoot then
			Tween:StopBoatTween()
			return
		end

		local Boat = GetSelectedBoat()
		local needsNewBoat = false

		if not Boat or not IsBoatAlive(Boat) then
			needsNewBoat = true
		else
			local boatPos = Boat:GetPivot().Position
			local distToBoat = (myRoot.Position - boatPos).Magnitude
			if distToBoat > 3000 then
				needsNewBoat = true
			end
		end

		if needsNewBoat then
			Tween:StopBoatTween()
			if BoardOnly or (Owner == "AutoSail" and (not Settings.AutoSail or not Settings.AutoBuyNewBoatWhendies)) then return end
			if ShouldResetCharacterForBoat(myRoot) then
				if myHum and myHum.Health > 0 then
					myHum.Health = 0
				end
				return
			end

			local dockCF = GetNearestBoatDealerCF()
			if dockCF then
				local distToDock = (myRoot.Position - dockCF.Position).Magnitude
				if distToDock <= 30 then
					BuyBoatSafe(Settings.BoatSelected)
				else
					Tween:topos(dockCF)
				end
			end
			return
		end

		if not BoardOnly then NoclipBoat(Boat) end

		local seat = Boat:FindFirstChildWhichIsA("VehicleSeat", true) or Boat:FindFirstChild("VehicleSeat", true) or Boat:FindFirstChildWhichIsA("Seat", true)
		if Settings.AutoRepairBoat and SubFunc:AutoRepairBoat(Boat) then
			Tween:StopBoatTween()
			return
		end

		if not myHum.Sit then
			Tween:StopBoatTween()
			if seat and seat:IsA("BasePart") then
				local distToSeat = (myRoot.Position - seat.Position).Magnitude
				if distToSeat <= 15 then
					Tween:StopTween()
					myRoot.CFrame = seat.CFrame * CFrame.new(0, 1.2, 0)
					myRoot.AssemblyLinearVelocity = Vector3.zero
					myRoot.AssemblyAngularVelocity = Vector3.zero
					pcall(function() seat:Sit(myHum) end)
					task.wait(0.2)
				else
					Tween:topos(seat.CFrame * CFrame.new(0, 1.5, 0))
					task.wait(0.2)
				end
			end
			return
		end

		if not seat then return end
		if myHum.SeatPart and myHum.SeatPart ~= seat and seat:IsA("VehicleSeat") then
			myHum.Sit = false
			task.wait(0.1)
			return
		end

		Tween:StopTween()
		if BoardOnly then Module.SeaReturnToBoat = false; return end
		Tween:toposboat(target or GameData:CheckSeaLevel())
	end

	function SubFunc:AutoRepairBoat(Boat)
		if not Module:CanAutoDrive() then return false end
		local char = lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (char and hum and hum.Health > 0) then return false end

		local playerGui = lp:FindFirstChild("PlayerGui")
		local mainGui = playerGui and playerGui:FindFirstChild("Main")
		local bottomList = mainGui and mainGui:FindFirstChild("BottomHUDList")
		local shipBar = bottomList and bottomList:FindFirstChild("ShipHealthBar")
		if not (shipBar and shipBar.Visible) then return false end

		local label = shipBar:FindFirstChild("TextLabel")
		if not (label and label.Text) then return false end

		local cleanText = string.gsub(label.Text, "Ship ", "")
		local parts = string.split(cleanText, "/")
		local curHp, maxHp = tonumber(parts[1]), tonumber(parts[2])
		if not (curHp and maxHp and curHp < maxHp) then return false end

		Boat = Boat or GetSelectedBoat()
		if not Boat then return false end

		local boatPart = Boat.PrimaryPart or Boat:FindFirstChild("VehicleSeat") or Boat:FindFirstChildWhichIsA("BasePart")
		if not boatPart then return false end

		if lp:DistanceFromCharacter(boatPart.Position) < 20 then
			if not hum.Sit then
				local hammer = char:FindFirstChild("_RepairHammer")
				if hammer then
					local m1up = hammer:FindFirstChild("M1UP")
					if m1up then
						m1up:Destroy()
					elseif not hammer:GetAttribute("Repairing") then
						local m1down = hammer:FindFirstChild("M1Down")
						if m1down then
							m1down:FireServer("Default")
							task.wait(0.5)
						end
					end
				else
					local tool = UtilQ:CheckToolName("_RepairHammer")
					if tool and tool.Parent == lp.Backpack then
						hum:EquipTool(tool)
						task.wait(0.2)
					else
						local subNet = Remotes:FindFirstChild("SubclassNetwork")
						local useSub = subNet and subNet:FindFirstChild("UseSubclass")
						if useSub then
							useSub:InvokeServer({ Action = "RequestHammer" })
							task.wait(3)
						end
					end
				end
			else
				hum.Sit = false
				Tween:topos(boatPart.CFrame * CFrame.new(0, 15, 0))
			end
		else
			Tween:topos(boatPart.CFrame * CFrame.new(0, 15, 0))
		end
		return true
	end

	function SubFunc:AttackTree()
		local Arena = Map:FindFirstChild("TikiOutpost") and Map.TikiOutpost:FindFirstChild("IslandModel") and Map.TikiOutpost.IslandModel:FindFirstChild("IslandChunks") and Map.TikiOutpost.IslandModel.IslandChunks:FindFirstChild("D") and Map.TikiOutpost.IslandModel.IslandChunks.D:FindFirstChild("EagleBossArena")
		if not Arena then return end
		for _, v in ipairs(Arena:GetChildren()) do
			if v.Name == "Tree" and v:IsA("Model") and v:FindFirstChild("Group") then
				local Meshes = v.Group:GetChildren()[1]
				if Meshes then
					local TargetPos = Meshes.CFrame.Position
					Tween:topos(Meshes.CFrame * CFrame.new(0, 15, 0))
					if lp:DistanceFromCharacter(TargetPos) <= 75 then
						if Settings.ShootGunTyrant then
							local Gun = Settings.SelectGunTyrant or "Skull Guitar"
							if not lp.Character:FindFirstChild(Gun) then
								local toolInBp = lp.Backpack:FindFirstChild(Gun) or
								lp.Backpack:FindFirstChild("Skull Guitar")
								if toolInBp and lp.Character:FindFirstChild("Humanoid") then
									lp.Character.Humanoid:EquipTool(toolInBp)
								else
									CommF_:InvokeServer("LoadItem", Gun)
								end
								task.wait(0.2)
							end
							UtilQ:EquipWeapon("Gun")
							task.wait(0.15)
							CustomShoot(TargetPos)
						else
							Aimbot = TargetPos
							UseAllSkill()
							Aimbot = nil
						end
						break
					end
				end
			end
		end
	end

	return SubFunc
end)()
local SubFunc = Module.SubFunction
Module.Functions = Module.Functions or {}
Module.Loops = Module.Loops or {}
Module.FunctionList = Module.FunctionList or {}
Module.ActiveFunction = Module.ActiveFunction or nil
Module.FunctionDisplayNames = Module.FunctionDisplayNames or {}

local MultiFunctions = { "AutoTrickOrTreat", "AutoFactoryRaid", "AutoFarmPirateRaid", "AutoSoulReaper", "AutoTaskEliteHunter", "AutoCollectPumpkin", "Tweenfruit", "AutoBerrySafe"}
function Module.IsMultiFunction(name)
	for _, v in ipairs(MultiFunctions) do
		if v == name then return true end
	end
	return false
end

local BossMap = PreData.BossMap or {}
local BossHopNames = PreData.BossHopNames or {}

-- BEGIN TAB NAVIGATION
function Module:InstallTabNavigation(Scroll, Layout)
	if Scroll:GetAttribute("QuantumTabNavigation") then return end
	Scroll:SetAttribute("QuantumTabNavigation", true)
	Scroll.Active = true
	Scroll.ScrollingEnabled = true
	Scroll.ScrollingDirection = Enum.ScrollingDirection.X
	Scroll.ScrollBarThickness = 4
	Scroll.ScrollBarImageTransparency = 0.25
	Scroll.ClipsDescendants = true
	Scroll.AutomaticCanvasSize = Enum.AutomaticSize.None

	local Connections, Buttons, DisabledButtons = {}, {}, {}
	local DragInput, DragStart, CanvasStart
	local Dragged = false
	local Destroyed = false
	local function Connect(Signal, Callback)
		Connections[#Connections + 1] = Signal:Connect(Callback)
	end
	local function MaxOffset()
		return math.max(0, Scroll.AbsoluteCanvasSize.X - Scroll.AbsoluteWindowSize.X)
	end
	local function SetOffset(X)
		Scroll.CanvasPosition = Vector2.new(math.clamp(X, 0, MaxOffset()), 0)
	end
	local function GetScale()
		local Scale, Parent = 1, Scroll.Parent
		while Parent do
			local UIScale = Parent:FindFirstChildOfClass("UIScale")
			if UIScale then Scale = Scale * UIScale.Scale end
			Parent = Parent.Parent
		end
		return math.max(Scale, 0.01)
	end
	local function RefreshCanvas()
		if Destroyed then return end
		Scroll.CanvasSize = UDim2.fromOffset(Layout.AbsoluteContentSize.X / GetScale() + 4, 0)
		SetOffset(Scroll.CanvasPosition.X)
	end
	local function StopDrag()
		DragInput, DragStart, CanvasStart = nil, nil, nil
		Dragged = false
		-- Restore after the release event, so dragging cannot also click a tab.
		local Restore = DisabledButtons
		DisabledButtons = {}
		task.defer(function()
			for Button, WasInteractable in pairs(Restore) do
				Button.Interactable = WasInteractable
			end
		end)
	end
	local function StartDrag(Input)
		-- Touch keeps Roblox's native scrolling, including inertia and tap detection.
		if DragInput or Input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local ScrollbarTop = Scroll.AbsolutePosition.Y + Scroll.AbsoluteSize.Y - Scroll.ScrollBarThickness * GetScale()
		if Input.Position.Y >= ScrollbarTop then return end
		DragInput, DragStart, CanvasStart = Input, Input.Position.X, Scroll.CanvasPosition.X
		Dragged = false
	end
	local function BindButton(Button)
		if not Button:IsA("GuiButton") or Buttons[Button] then return end
		Buttons[Button] = true
		Connect(Button.InputBegan, StartDrag)
	end
	Connect(Scroll.InputBegan, StartDrag)
	for _, Child in ipairs(Scroll:GetDescendants()) do BindButton(Child) end
	Connect(Scroll.DescendantAdded, BindButton)
	Connect(UserInputService.InputChanged, function(Input)
		if not DragInput or Input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local Delta = Input.Position.X - DragStart
		if not Dragged and math.abs(Delta) < 6 then return end
		if not Dragged then
			Dragged = true
			for Button in pairs(Buttons) do
				DisabledButtons[Button] = Button.Interactable
				Button.Interactable = false
			end
		end
		SetOffset(CanvasStart - Delta)
	end)
	Connect(UserInputService.InputEnded, function(Input)
		if DragInput and Input.UserInputType == Enum.UserInputType.MouseButton1 then StopDrag() end
	end)
	Connect(UserInputService.WindowFocusReleased, StopDrag)
	Connect(Layout:GetPropertyChangedSignal("AbsoluteContentSize"), RefreshCanvas)
	Connect(Scroll:GetPropertyChangedSignal("AbsoluteSize"), RefreshCanvas)
	Connect(Scroll.Destroying, function()
		Destroyed = true
		StopDrag()
		for _, Connection in ipairs(Connections) do Connection:Disconnect() end
	end)
	RefreshCanvas()
end
-- END TAB NAVIGATION

Module.LoadLibrary = function()
	local Window = Library:CreateWindow({
		Title = "Yellow Hub",
		Subtitle = "Blox Fruit",
		Version = "v.Premium",
		Theme = "Yellow",
		Credits = { { Name = "Vin ", Role = "ServerOwner" },
			{ Name = "Flazhy ", Role = "MainDeveloper" },
			{ Name = "Kiel ", Role = "WebDesigner" },
			{ Name = "CudalPH ", Role = "Tester" },
			{ Name = "Pierce ", Role = "Support" }
		},
		SaveFile = "BloxFruits"
	})
	local Tab = {
		Home = Window:AddTab('Home', 'home-quantum'),
		Sub = Window:AddTab('Sub Farm', 'swords-quantum'),
		Sevent = Window:AddTab('Sea Event', 'ship-quantum'),
		Player = Window:AddTab('Player', 'user-quantum'),
		Dragon = Window:AddTab('Dragon Update', 'visual-quantum'),
		Raid = Window:AddTab('Dungeon', 'raid-quantum'),
		Trial = Window:AddTab('Trials', 'rabbit-quantum'),
		Travel = Window:AddTab('Travel', 'map-quantum'),
		Shop = Window:AddTab('Tiktok Shop', 'cart-quantum'),
		Misc = Window:AddTab('Misc', 'misc-quantum'),
		Web = Window:AddTab('Webhook', 'cat-quantum')
	}
	Module:InstallTabNavigation(Window.TabScroll, Window.TabLayout)
	local Funcs = {}
	function Funcs:CreateToggle(Section, Label, Key, Default, Options)
		Options = Options or {}
		if Options.global then Settings[Key] = Default end

		Module.Toggles = Module.Toggles or {}

		local NoRestore = Module.BoatWorkers[Key] or Module.BoatNoRestore[Key]
        if NoRestore then Default = false; Settings[Key] = false end
        local SaveKey = (not NoRestore and Options.save ~= false) and Key or nil

        local function SetRunning(Registry, State)
			local Entry = Registry and Registry[Key]
			if not Entry then return end
			if State and Entry.Start then
				Entry.Start()
			elseif not State and Entry.Stop then
				Entry.Stop()
			elseif not State then
				Entry.Running = false
			end
		end

		local v = Section:addToggle(Label, Default, function(Value)
            if NoRestore then
                Value = Module.BoatControlsReady == true and Value == true
            end
            if Key == "AutoSail" then Module.BoatDriveArmed = Value == true end
            Settings[Key] = Value

			SetRunning(Module.Functions, Value)
			SetRunning(Module.Loops, Value)

			if not Value and Module.ActiveFunction == Key then
				Module.ActiveFunction = nil
			end

			if type(Options.callback) == "function" then
				Options.callback(Value)
			end
		end, Options.locked, Options.description, SaveKey, Options.condition, Options.subtoggles or Options.SubToggles)

		if Key then
			Module.Toggles[Key] = v
		end

		return v
	end
	function Funcs:CreateDropdown(Section, Name, Key, Default, Options, Config, MultiMode)
		Config = Config or {}
		if Config.global then Settings[Key] = Default end
		local SaveKey = (Config.save ~= false) and Key or nil
		local LastVal = Default
		local DropdownObj
		DropdownObj = Section:addDropdown(Name, Default, Options, function(Value)
			if (Config.atleastOne or Key == "PumpkinType") and MultiMode and type(Value) == "table" and #Value == 0 then
				Value = (type(LastVal) == "table" and #LastVal > 0) and LastVal or (type(Default) == "table" and Default or { Options[1] })
				task.defer(function()
					local Control = Library and Library.SaveSystem and Library.SaveSystem.RegisteredControls and Library.SaveSystem.RegisteredControls[SaveKey]
					if Control and Control.Set then
						Control.Set(Value, false)
					elseif DropdownObj and DropdownObj.Refresh then
						DropdownObj:Refresh(Options)
					end
				end)
			else
				LastVal = Value
			end
			if Config.global then Settings[Key] = Value end
			Settings[Key] = Value
			if type(Config.callback) == "function" then
				Config.callback(Value)
			end
		end, Config.locked, MultiMode, SaveKey)
		return DropdownObj
	end
	function Funcs:CreateSlider(Section, Label, Key, Min, Max, Default, Options)
		Options = Options or {}
		if Options.global then Settings[Key] = Default end
		local SaveKey = (Options.save ~= false) and Key or nil
		return Section:addSlider(Label, Min, Max, Default, function(Value)
			if Options.global then Settings[Key] = Value end
			Settings[Key] = Value
			if type(Options.callback) == "function" then
				Options.callback(Value)
			end
		end, Options.locked, Options.step, SaveKey)
	end
	function Funcs:CreateTextbox(Section, Label, Key, Options)
		Options = Options or {}
		if Options.global then Settings[Key] = Options.default or "" end
		local SaveKey = (Options.save ~= false) and Key or nil
		return Section:addTextbox(Label, function(Value)
			if Options.global then Settings[Key] = Value end
			Settings[Key] = Value
			if type(Options.callback) == "function" then
				Options.callback(Value)
			end
		end, Options.confirmText, SaveKey)
	end

	local CurrentSeaKey = Sea_1 and "Sea_1" or Sea_2 and "Sea_2" or Sea_3 and "Sea_3"
	local Data = {}
	Data.Materials = (PreData.Materials and CurrentSeaKey and PreData.Materials[CurrentSeaKey]) or {}
	Data.BossNames = (PreData.BossNames and CurrentSeaKey and PreData.BossNames[CurrentSeaKey]) or {}
	Data.BoatsList = PreData.BoatsList or {}
	Data.ZoneList = PreData.ZoneList or {}
	Data.SeaEventTargets = PreData.SeaEventTargets or {}
	Data.RodsList = PreData.RodsList or {}
	Data.BaitsList = PreData.BaitsList or {}

	local Raids_Chip = {}
	pcall(function()
		local Raids = require(ReplicatedStorage.Raids)
		for _, v in pairs(Raids.raids) do table.insert(Raids_Chip, v) end
		for _, v in pairs(Raids.advancedRaids) do table.insert(Raids_Chip, v) end
	end)
	Data.Raids_Chip = Raids_Chip
	Data.DungeonCards = PreData.DungeonCards or {}
	Data.TrainMethods = PreData.TrainMethods or {}

	local CurrentSea = Sea_1 and "Sea 1" or Sea_2 and "Sea 2" or Sea_3 and "Sea 3" or nil
	Data.ActiveIslands = CurrentSea and TPIslands and TPIslands[CurrentSea] or {}
	local IslandsList = {}
	for i, _ in next, Data.ActiveIslands do table.insert(IslandsList, i) end
	Data.IslandsList = IslandsList

	local NPCList = {}
	local IgnoreNPC = PreData.IgnoreNPC or { "Quest", "Boat", "Home" }
	for _, v in next, ReplicatedStorage.NPCs:GetChildren() do
		local ignored = false
		local npcName = v.Name:lower()
		for _, k in next, IgnoreNPC do
			if npcName:find(k:lower(), 1, true) then
				ignored = true
				break
			end
		end
		if not ignored then table.insert(NPCList, v.Name) end
	end
	Data.NPCList = NPCList
	Data.LegendarySwordNames = PreData.LegendarySwordNames or {}
	Data.BossHopNames = PreData.BossHopNames or BossHopNames or {}

	local AllMelees = {}
	for Name in pairs(Melees or {}) do table.insert(AllMelees, Name) end
	table.sort(AllMelees)
	Data.MeleeNames = AllMelees

	local function GetKeys(tbl)
		local keys = {}
		for k, _ in pairs(tbl or {}) do table.insert(keys, k) end
		return keys
	end
	Data.AbilityNames = GetKeys(ItemsToBuy and ItemsToBuy["Ability"])
	Data.GunNames = GetKeys(ItemsToBuy and ItemsToBuy["Gun"])
	Data.AccessoryNames = GetKeys(ItemsToBuy and ItemsToBuy["Accessory"])
	Data.DealerFruitList = PreData.DealerFruitList or {}
	Data.ScrollList = PreData.ScrollList or {}
	Data.ChestTiers = PreData.ChestTiers or { "Diamond", "Gold", "Silver" }

	local Actions = {}
	Actions.OnAutoLoadScript = function()
		if Settings.AutoLoadScriptonLoad then
			local SelectedTeam = Settings.TeamSelectLoad or "Pirates"
			local code = string.format(
				[[ task.wait(1) getgenv().Team = "%s" loadstring(game:HttpGet("https://raw.githubusercontent.com/flazhy/QuantumOnyx/refs/heads/main/QuantumOnyx.lua"))() ]],
				SelectedTeam)
			local data = pcall(function() syn.queue_on_teleport(code) end)
			if not data then pcall(function() queue_on_teleport(code) end) end
		end
	end
	Actions.ToggleDamageCounter = function(Value)
		pcall(function() ReplicatedStorage.Assets.GUI.DamageCounter.Enabled = not Value end)
	end
	Actions.ToggleNotifications = function(Value)
		pcall(function() lp.PlayerGui.Notifications.Enabled = not Value end)
	end
	local WaterThread = nil
	Actions.ToggleWalkInWater = function(Value)
		Settings.Water = Value
		if Value then
			if WaterThread then
				task.cancel(WaterThread); WaterThread = nil
			end
			WaterThread = _spawn(function()
				local MapObj = Workspace:FindFirstChild("Map") or Workspace:WaitForChild("Map", 5)
				local WaterPlane = MapObj and
					(MapObj:FindFirstChild("WaterBase-Plane") or MapObj:WaitForChild("WaterBase-Plane", 5))
				while Settings.Water do
					if WaterPlane then
						WaterPlane.Size = Vector3.new(1000, 113, 1000)
					end
					task.wait(0.5)
				end
				if WaterPlane then
					WaterPlane.Size = Vector3.new(1000, 80, 1000)
				end
			end)
		end
	end
	local JoinTime = os.time()
	Actions.OnAutoHop30Mins = function(StateVal)
		if not StateVal then return end
		if os.time() - JoinTime >= 1800 then
			if Module and Module.SendNotify then
				Module:SendNotify("Server Hop", "30 minutes elapsed. Hopping to a new server...", 4)
			end
			ServerHop()
		else
			local Left = 1800 - (os.time() - JoinTime)
			warn(("[AutoHop] Wait %dm %ds"):format(math.floor(Left / 60), Left % 60))
		end
	end
	local HopAdminThread = nil
	local AdminList = { "red_game43", "rip_indra", "Axiore", "Polkster", "wenlocktoad", "Daigrock", "toilamvidamme",
		"oofficialnoobie", "Uzoth", "Azarth", "arlthmetic", "Death_King", "Lunoven", "TheGreateAced", "rip_fud",
		"drip_mama", "layandikit12", "Hingoi" }
	Actions.ToggleHopAdmin = function(Value)
		Settings.HopWhenAdmin = Value
		if Value then
			if HopAdminThread then
				task.cancel(HopAdminThread); HopAdminThread = nil
			end
			HopAdminThread = _spawn(function()
				while Settings.HopWhenAdmin do
					task.wait(1.5)
					for _, v in ipairs(Players:GetPlayers()) do
						if table.find(AdminList, v.Name) then
							if Module and Module.SendNotify then
								Module:SendNotify("Server Hop", "Admin detected (" .. v.Name .. ")! Hopping...", 5)
							end
							ServerHop(0)
							break
						end
					end
				end
			end)
		end
	end
	local AntiAFKThread = nil
	Actions.ToggleAntiAFK = function(Value)
		Settings.AntiAFK = Value
		if Value then
			if AntiAFKThread then
				task.cancel(AntiAFKThread); AntiAFKThread = nil
			end
			AntiAFKThread = _spawn(function()
				while Settings.AntiAFK do
					if VirtualUser then
						pcall(function()
							VirtualUser:CaptureController(); VirtualUser:ClickButton1(Vector2.new(0, 0))
						end)
					end
					task.wait(300)
				end
			end)
		end
	end
	Actions.RemoveEffects = function() if RemoveEffects then RemoveEffects()() end end
	Actions.BribeLeviathan = function() CommF_:InvokeServer("InfoLeviathan", "2") end
	Actions.GetAllBoats = function()
		local Tbl = {"My Boat"}
		if Workspace:FindFirstChild("Boats") then
			for _, v in ipairs(Workspace.Boats:GetChildren()) do
				if v.Name ~= "Boat" and not table.find(Tbl, v.Name) then
					table.insert(Tbl, v.Name)
				end
			end
		end
		return Tbl
	end
	Actions.BuyNewBoat = function()
		local BoatName = (NormalizeBoatName and NormalizeBoatName(Settings.BoatSelected))
		CommF_:InvokeServer("BuyBoat", BoatName)
	end
	Actions.OpenFishIndex = function()
		pcall(function()
			lp:WaitForChild("PlayerGui"):SetAttribute("FishIndexVisible",true)
		end)
	end

	Actions.GetStatsInfo = function()
		if not lp:FindFirstChild("Data") or not PlrData then return "Loading..." end
		local Stats, Points = PlrData.Stats, PlrData.Points
		if not Stats or not Points then return "No Stats" end
		local StatInfo = { "Points Available: " .. tostring(Points.Value) }
		local StatNames = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }
		for _, v in ipairs(StatNames) do
			local Level = Stats:FindFirstChild(v) and Stats[v]:FindFirstChild("Level") and Stats[v].Level.Value or 0
			table.insert(StatInfo, v .. ": " .. Level)
		end
		return table.concat(StatInfo, "\n")
	end
	local AutoStatsThread = nil
	Actions.AutoStats = function()
		local function AddStats(StatName)
			if not PlrData or not PlrData.Points then return end
			local MaxPoints = PlrData.Points.Value
			if MaxPoints >= 1 and Settings.PointsSlider and Settings.PointsSlider > 0 then
				local PointsToAdd = math.clamp(Settings.PointsSlider, 1, MaxPoints)
				CommF_:InvokeServer("AddPoint", StatName, PointsToAdd)
			end
		end
		if AutoStatsThread then
			task.cancel(AutoStatsThread); AutoStatsThread = nil
		end
		AutoStatsThread = _spawn(function()
			while Settings.AutoStats do
				task.wait(0.3)
				if Settings.Melee then AddStats("Melee") end
				if Settings.Defense then AddStats("Defense") end
				if Settings.Sword then AddStats("Sword") end
				if Settings.Gun then AddStats("Gun") end
				if Settings.DemonFruit then AddStats("Demon Fruit") end
			end
		end)
	end
	Actions.GetPlayerList = function()
		local PList = { "Nearest" }
		for _,v in ipairs(Players:GetChildren()) do
			if v.Name ~= lp.Name then table.insert(PList, v.Name) end
		end
		return PList
	end

	local CamLockConn = nil
	Actions.OnCamLockToggle = function(Val)
		Settings.CamLock = Val
		if CamLockConn then
			CamLockConn:Disconnect(); CamLockConn = nil
		end
		if Val then
			CamLockConn = RunService.RenderStepped:Connect(function()
				if not Settings.CamLock then
					if CamLockConn then
						CamLockConn:Disconnect(); CamLockConn = nil
					end
					return
				end
				pcall(function()
					local TargetPlayer = (Settings.SelectPlayer == "Nearest" or not Settings.SelectPlayer) and
						GameData:GetNearestPlayer() or Players:FindFirstChild(Settings.SelectPlayer)
					local TargetChar = TargetPlayer and TargetPlayer.Character
					local TargetHum = TargetChar and TargetChar:FindFirstChildOfClass("Humanoid")
					local TargetPart = TargetChar and (TargetChar:FindFirstChild("Head") or TargetChar:FindFirstChild("HumanoidRootPart") or TargetChar.PrimaryPart)
					if TargetPart and TargetHum and TargetHum.Health > 0 then
						local Cam = Workspace.CurrentCamera or Workspace.Camera
						if Cam then Cam.CFrame = CFrame.new(Cam.CFrame.Position, TargetPart.Position) end
					end
				end)
			end)
		end
	end

	Actions.OnSpectateToggle = function(Val)
		Settings.SpectatePlayer = Val
		if not Val then
			if Module._SpectateConn then
				Module._SpectateConn:Disconnect()
				Module._SpectateConn = nil
			end
			local Cam = Workspace.CurrentCamera
			local MyHum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			if Cam and MyHum then Cam.CameraSubject = MyHum end
		else
			if Module._SpectateConn then
				Module._SpectateConn:Disconnect()
				Module._SpectateConn = nil
			end
			Module._SpectateConn = RunService.RenderStepped:Connect(function()
				if not Settings.SpectatePlayer then
					if Module._SpectateConn then
						Module._SpectateConn:Disconnect()
						Module._SpectateConn = nil
					end
					local Cam = Workspace.CurrentCamera
					local MyHum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
					if Cam and MyHum then Cam.CameraSubject = MyHum end
					return
				end
				local Cam = Workspace.CurrentCamera
				if not Cam then return end
				local TargetPlr = Settings.SelectPlayer and Players:FindFirstChild(Settings.SelectPlayer)
				local TargetHum = TargetPlr and TargetPlr.Character and TargetPlr.Character:FindFirstChildOfClass("Humanoid")
				if TargetHum then
					Cam.CameraSubject = TargetHum
				else
					local MyHum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
					if MyHum then Cam.CameraSubject = MyHum end
				end
			end)
		end
	end
	Actions.OnTPPlayerToggle = function(Val)
		Settings.TeleporttoPlayer = Val
		if not Val then Tween:StopTween() end
	end
	Actions.GetPlayerHunterQuest = function() if Sea_3 then pcall(function() CommF_:InvokeServer("PlayerHunter") end) end end
	local LastRaidHintFetch = 0
	local CachedRaidHint = nil
	local StatusServer = function()
		local lines = {}
		local Locations = WorldOrigin and WorldOrigin:FindFirstChild("Locations")
		local serverStart = nil
		if Locations then
			for _, v in ipairs(Locations:GetChildren()) do
				local TimeIn = v:GetAttribute("TimeIn")
				if TimeIn and TimeIn > 1700000000 and (serverStart == nil or TimeIn < serverStart) then
					serverStart = TimeIn
				end
			end
		end
		if serverStart then
			local sec = os.time() - serverStart
			local hrs = math.floor(sec / 3600); local mins = math.floor((sec % 3600) / 60); local secs = math.floor(sec % 60)
			table.insert(lines, "Server Uptime: " .. (hrs > 0 and string.format("%dh %02dm %02ds", hrs, mins, secs) or string.format("%dm %02ds", mins, secs)))
		else
			table.insert(lines, "Server Uptime: Unknown")
		end
		do
			local sec = os.time() - JoinTime
			local hrs = math.floor(sec / 3600); local mins = math.floor((sec % 3600) / 60); local secs = math.floor(sec % 60)
			table.insert(lines, "Time in Server: " .. (hrs > 0 and string.format("%dh %02dm %02ds", hrs, mins, secs) or string.format("%dm %02ds", mins, secs)))
		end
		do
			local dgt = Workspace.DistributedGameTime
			local isWeekend = (os.date("!*t").wday == 1 or os.date("!*t").wday == 7)
			local spawnInterval = isWeekend and 2700 or 3600
			local timeUntilNext = spawnInterval - (dgt % spawnInterval)
			local nextM = math.floor(timeUntilNext / 60); local nextS = math.floor(timeUntilNext % 60)
			local spawnedList = {}
			for _, v in next, Workspace:GetChildren() do
				if v:IsA("Model") and v.Name:find("Fruit") and v:FindFirstChild("Handle") then
					table.insert(spawnedList, v.Name == "Fruit" and "Spawned Fruit" or v.Name)
				end
			end
			if #spawnedList > 0 then
				table.insert(lines, string.format("Next Fruit Spawn: Spawned Now! (%s)", table.concat(spawnedList, ", ")))
			else
				table.insert(lines, string.format("Next Fruit Spawn: %02dm %02ds (%s)", nextM, nextS, isWeekend and "Weekend Boost" or "Weekday"))
			end
		end
		if Sea_3 or Sea_2 then
			local chaliceStr = "Unknown"
			if Enemies then
				for _, v in next, Enemies:GetChildren() do
					local hum = v:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then
						if v.Name:find("indra") then chaliceStr = "[Used - rip_indra Active!]"; break
						elseif v.Name:find("Dough King") then chaliceStr = "[Used - Dough King Active!]"; break
						elseif v.Name:find("Darkbeard") then chaliceStr = "[Used - Darkbeard Active!]"; break
						end
					end
				end
			end
			if chaliceStr == "Unknown" then
				for _, v in next, Players:GetPlayers() do
					local char = v.Character
					local bp = v:FindFirstChild("Backpack")
					if (char and char:FindFirstChild("God's Chalice")) or (bp and bp:FindFirstChild("God's Chalice")) then
						chaliceStr = "[Spawned - Held by " .. (v.DisplayName or v.Name) .. "]"; break
					elseif (char and char:FindFirstChild("Sweet Chalice")) or (bp and bp:FindFirstChild("Sweet Chalice")) then
						chaliceStr = "[Sweet Chalice - Held by " .. (v.DisplayName or v.Name) .. "]"; break
					elseif (char and char:FindFirstChild("Fist of Darkness")) or (bp and bp:FindFirstChild("Fist of Darkness")) then
						chaliceStr = "[Fist of Darkness - Held by " .. (v.DisplayName or v.Name) .. "]"; break
					end
				end
			end
			if chaliceStr == "Unknown" and serverStart then
				local uptime = os.time() - serverStart
				local cycle = 14400
				if uptime < cycle then
					local w = cycle - uptime
					chaliceStr = string.format("Not Spawned (Wait %dh %02dm %02ds)", math.floor(w / 3600), math.floor((w % 3600) / 60), math.floor(w % 60))
				else
					local nw = cycle - (uptime % cycle)
					chaliceStr = string.format("Available in Chests (Next: %dh %02dm)", math.floor(nw / 3600), math.floor((nw % 3600) / 60))
				end
			end
			table.insert(lines, (Sea_3 and "God's Chalice: " or "Fist of Darkness: ") .. chaliceStr)
		end
		if Sea_3 then
			local KilledCount = 0
			local okE, Prog = pcall(function() return CommF_:InvokeServer("EliteHunter", "Progress") end)
			if okE and tonumber(Prog) then KilledCount = tonumber(Prog) end
			local EliteName = GameData.Checkelites and GameData:Checkelites()
			table.insert(lines, string.format("Elite Hunter: %s | %s", EliteName and tostring(EliteName) or "None", tostring(KilledCount)))
		end
		if Sea_1 then
			local secretStr = "None"
			if tick() - LastRaidHintFetch >= 3 then
				LastRaidHintFetch = tick()
				local okR, resR = pcall(function()
					local rf = Net3 and Net3:RemoteFunction("RequestNextRaidHint")
					return rf and rf:InvokeServer()
				end)
				if okR and type(resR) == "table" and resR.Boss then
					CachedRaidHint = resR
					CachedRaidHint._fetchTick = tick()
				else
					CachedRaidHint = nil
				end
			end
			if CachedRaidHint then
				local boss = CachedRaidHint.Boss or "Boss"
				local island = CachedRaidHint.Island or "Unknown Island"
				local st = CachedRaidHint.State
				if st == "Armed" or st == "Triggered" then secretStr = string.format("[Spawned] %s (%s)", tostring(boss), tostring(island))
				elseif st == "Arming" then secretStr = string.format("[Arming] %s (%s)", tostring(boss), tostring(island))
				elseif st == "Deferred" then secretStr = string.format("[Deferred] %s (%s)", tostring(boss), tostring(island))
				else
					local elapsed = CachedRaidHint._fetchTick and (tick() - CachedRaidHint._fetchTick) or 0
					local secs = math.max(0, math.floor((tonumber(CachedRaidHint.Seconds) or 0) - elapsed))
					if secs > 0 then
						secretStr = string.format("%s (%s) in %dm %02ds", tostring(boss), tostring(island), math.floor(secs / 60), math.floor(secs % 60))
					else
						secretStr = string.format("%s (%s) [Stirring Soon]", tostring(boss), tostring(island))
					end
				end
			end
			table.insert(lines, "Next Secret Boss: " .. secretStr)
		end
		do
			local sky = Lighting:FindFirstChild("FantasySky") or Lighting:FindFirstChild("Sky")
			local texId = tostring(sky and sky.MoonTextureId or "")
			local phase = Lighting:GetAttribute("MoonPhase")
			local clock = Lighting.ClockTime
			local isNight = (clock >= 18.0 or clock <= 5.5)
			local isBlueMoon = Lighting:GetAttribute("IsBlueMoon") == true
			local moon
			if isBlueMoon then moon = "Blue Moon (Active)"
			elseif phase == 5 or texId:find("9709149431") then moon = isNight and "Full Moon (Active)" or "Full Moon (Tonight)"
			elseif phase == 4 then moon = "Phase 4 (Next Night Full Moon)"
			elseif phase then moon = string.format("Phase %d (%d nights left)", phase, (5 - phase) % 8)
			else moon = "Phase 1"
			end
			local cycle
			if isBlueMoon then cycle = "Kitsune Shrine Active"
			elseif isNight then
				local sec = math.max(0, math.floor(((clock <= 5.5) and (5.5 - clock) or (24.0 - clock + 5.5)) * 60))
				cycle = string.format("Night Ends in %dm %02ds", math.floor(sec / 60), sec % 60)
			else
				local sec = math.max(0, math.floor((18.0 - clock) * 60))
				if (phase or 1) == 5 or moon:find("Full Moon") then
					cycle = string.format("Rises in %dm %02ds", math.floor(sec / 60), sec % 60)
				else
					cycle = string.format("Next Night in %dm %02ds", math.floor(sec / 60), sec % 60)
				end
			end
			table.insert(lines, "Moon: " .. moon .. (cycle and " | " .. cycle or ""))
		end
		do
			local swordStr = "Not Sea 2"
			if Sea_2 then
				swordStr = "No Sword Found"
				for _, tag in ipairs({ "Sword1", "Sword2", "Sword3" }) do
					local okS, resS = pcall(function() return CommF_:InvokeServer("LegendarySwordDealer", tag) end)
					if okS and resS then swordStr = tostring(resS); break end
				end
			end
			table.insert(lines, "Sword: " .. swordStr)
		end
		do
			local okC, rawC = pcall(function() return CommF_:InvokeServer("CakePrinceSpawner", true) end)
			local dataC = okC and type(rawC) == "string" and tonumber(string.match(rawC, "%d+")) or nil
			local cakeStr = dataC and tostring(dataC) or (UtilQ:CheckMon("Cake Prince") and "Cake Prince") or (UtilQ:CheckMon("Dough King") and "Dough King") or "None"
			table.insert(lines, "Cake Stats: " .. cakeStr)
		end
		do
			local ancStr = "Not Ready"
			if lp.Character and lp.Character:FindFirstChild("RaceTransformed") then
				local g, status, extra, frags = pcall(function() return CommF_:InvokeServer("UpgradeRace", "Check") end)
				if not g then ancStr = "Unknown"
				elseif status == 0 then ancStr = "Ready For Trial"
				elseif status == 1 or status == 3 then ancStr = "Need More Training"
				elseif status == 2 or status == 4 or status == 7 then ancStr = "Can Buy Gear With " .. (frags or "?") .. " Fragments"
				elseif status == 5 then ancStr = "Race Complete"
				elseif status == 6 then ancStr = ((extra or 2) - 2) .. "/3 Upgrades Done"
				elseif status == 8 then ancStr = (10 - (extra or 10)) .. " Training Sessions Left"
				else ancStr = "Unknown"
				end
			end
			table.insert(lines, "Ancient One: " .. ancStr)
		end
		do
			local dracoStr = "N/A"
			if Sea_3 then
				if not lp.Character or not lp.Character:FindFirstChild("RaceTransformed") then
					local g, k = pcall(function() return Workspace.HydraIslandClient.RemoteFunction:InvokeServer("Interacted") end)
					dracoStr = (g and k and (k == 1 or k == 2 or k == 3 or k == 4)) and "Ready For Trial" or "Not Ready"
				else
					local g, s, e, f = pcall(function() return CommF_:InvokeServer("UpgradeRace", "Check", 2) end)
					if not g then dracoStr = "Unknown"
					elseif s == 0 then dracoStr = "Ready For Trial"
					elseif s == 1 or s == 3 then dracoStr = "Need More Training"
					elseif s == 2 or s == 4 or s == 7 then dracoStr = "Can Buy Gear With " .. tostring(f or "?") .. " Fragments"
					elseif s == 5 then dracoStr = "Race Complete"
					elseif s == 6 then dracoStr = ((e or 2) - 2) .. "/3 Upgrades Done"
					elseif s == 8 then dracoStr = (10 - (e or 10)) .. " Training Sessions Left"
					else dracoStr = "Unknown"
					end
				end
			end
			table.insert(lines, "Ancient One (Draco): " .. dracoStr)
		end
		do
			local bribeStr = "Not Sea 3"
			if Sea_3 then
				local u, v = pcall(function() return CommF_:InvokeServer("InfoLeviathan", "1") end)
				if not u then bribeStr = "Unknown"
				elseif v == 1 then bribeStr = "It's as quiet as a ghost ship out there."
				elseif v == 2 then bribeStr = "Some citizens claim they heard something strange, I doubt it though.."
				elseif v == 3 then bribeStr = "I heard it's been a bit chilly outside. That's a bit strange.."
				elseif v == 4 then bribeStr = "It's just downright freezing out! What's with these ominous clouds? Something's happening.."
				elseif v == 5 then bribeStr = "The Leviathan is out there! Go find it before it causes more destruction."
				else bribeStr = "Unknown"
				end
			end
			table.insert(lines, "Bribe: " .. bribeStr)
		end
		table.insert(lines, "Mirage: " .. ((Locations and Locations:FindFirstChild("Mirage Island")) and "[Spawned]" or "[None]"))
		table.insert(lines, "Kitsune: " .. ((Locations and Locations:FindFirstChild("Kitsune Island")) and "[Spawned]" or "[None]"))
		table.insert(lines, "Frozen Dimension: " .. ((Locations and Locations:FindFirstChild("Frozen Dimension")) and "[Spawned]" or "[None]"))
		table.insert(lines, "Prehistoric: " .. ((Locations and Locations:FindFirstChild("Prehistoric Island")) and "[Spawned]" or "[None]"))
		return table.concat(lines, "\n")
	end
	Actions.StatusServer = StatusServer
	Module._StatusServer = StatusServer

	Actions.PlayerStatus = function()
		local nextRollStr = "Unknown"
		do
			local ok, check = pcall(function()
				local GachaRF = Net3 and Net3:RemoteFunction("GachaNetworkRF")
				if GachaRF then
					return GachaRF:InvokeServer({ Context = "Check", BoxName = "ZiolesGacha", SpokeNPC = "Blox Fruit Gacha" })
				end
				return
			end)
			local resolved = false
			if ok and type(check) == "table" then
				if check.RequirementsMet == true then
					local cost = check.Price and check.Price.Value or 0
					nextRollStr = "Ready ($" .. (FormatNumber and FormatNumber(cost) or tostring(cost)) .. ")"
					resolved = true
				elseif check.Level and check.Level.RequirementMet == false then
					nextRollStr = "Need level 50"; resolved = true
				elseif check.Price and check.Price.RequirementMet == false then
					nextRollStr = "Need $" .. (FormatNumber and FormatNumber(check.Price.Value or 0) or tostring(check.Price.Value or 0)); resolved = true
				elseif check.Cooldown then
					local msg = check.Cooldown.ErrorMessage or check.ErrorMessage
					if msg and msg ~= "" then
						nextRollStr = tostring(msg):match("%d+:%d+") or tostring(msg):gsub("[%%%[%]]", ""); resolved = true
					elseif check.Cooldown.TimeEnds then
						local remain = math.max(0, math.floor(check.Cooldown.TimeEnds - os.time()))
						nextRollStr = string.format("%02d:%02d", math.floor(remain / 60), remain % 60); resolved = true
					end
				end
				if not resolved and check.ErrorMessage and check.ErrorMessage ~= "" then
					nextRollStr = tostring(check.ErrorMessage):match("%d+:%d+") or tostring(check.ErrorMessage):gsub("[%%%[%]]", ""); resolved = true
				end
			end
			if not resolved then
				local data1, _, level, cost = pcall(function() return CommF_:InvokeServer("Cousin", "Check", "DLCBoxData") end)
				if data1 and tonumber(level) and tonumber(level) < 50 then
					nextRollStr = "Need level 50"
				else
					local data2, result = pcall(function() return CommF_:InvokeServer("Cousin", "CheckTime", "DLCBoxData") end)
					if data2 and result == true then
						nextRollStr = "Ready ($" .. math.floor(tonumber(cost or 0)) .. ")"
					elseif data2 and type(result) == "string" then
						nextRollStr = result
					end
				end
			end
		end
		local boneRollStr = "Error"
		do
			local data1, data2, _, data4, data5 = pcall(function() return CommF_:InvokeServer("Bones", "Check") end)
			local Left, WaitMinutes
			if data1 then
				if type(data2) == "table" then
					Left = tonumber(data2[3] or data2.PurchasesLeft or data2.left)
					WaitMinutes = tonumber(data2[4] or data2.WaitMinutes or data2.wait)
				else
					Left = tonumber(data4); WaitMinutes = tonumber(data5)
				end
			end
			if data1 and Left then
				boneRollStr = Left <= 0 and ("No purchases left - wait " .. tostring(WaitMinutes or "?") .. " min") or (Left .. " purchase(s) left")
			end
		end
		local obsStr
		do
			local statusText = CommF_:InvokeServer("KenTalk", "Status")
			local exp = tonumber(statusText and string.match(tostring(statusText), "%d+")) or (lp:FindFirstChild("VisionRadius") and lp.VisionRadius.Value or 0)
			local maxDodges = lp:GetAttribute("KenMaxDodges") or 0
			local dodgesLeft = lp:GetAttribute("KenDodgesLeft") or 0
			local lvl = exp >= 5000 and "Max" or exp >= 4500 and "7" or exp >= 3000 and "6" or exp >= 1800 and "5" or exp >= 900 and "4" or exp >= 300 and "3" or exp >= 50 and "2" or "1"
			local totalDodges = maxDodges > 0 and maxDodges or (exp >= 4500 and 8 or exp >= 3000 and 7 or exp >= 1800 and 6 or exp >= 900 and 5 or exp >= 300 and 4 or exp >= 50 and 3 or 2)
			obsStr = string.format("%d/5000 (Lvl %s - %d/%d Dodges)", math.floor(exp), tostring(lvl), dodgesLeft, totalDodges)
		end
		return table.concat({
			"Next Roll: " .. nextRollStr .. "\n",
			"Bone Roll: " .. boneRollStr .. "\n",
			"Observation: " .. obsStr .. "\n",
			"Simulation Data: " .. tostring(lp:GetAttribute("SimulationData") or "N/A")
		}, "\n")
	end
	Actions.GetFruitStock = function() return ST and ST.GetFruitStock() or "No fruit stock data" end
	Actions.TPDojoTrainer = function() Tween:topos(CFrame.new(5867, 1208, 870)) end
	Actions.TPDragonHunter = function() Tween:topos(CFrame.new(5864, 1209, 808)) end
	Actions.TPDragonWizard = function() Tween:topos(CFrame.new(5775, 1209, 806)) end
	Actions.ToggleUpgradeDragonTalon = function(Value)
		Settings.AutoUpgradeDragonTalon = Value
		if not Value then return Tween:StopTween() end
		_spawn(function()
			while Settings.AutoUpgradeDragonTalon and task.wait(0.5) do
				local UzothNPC = CFrame.new(5661.89014, 1211.31909, 864.836731, 0.811413169, -1.36805838e-08,-0.584473014, 4.75227395e-08, 1, 4.25682458e-08, 0.584473014, -6.23161966e-08, 0.811413169)
				Tween:topos(UzothNPC)
				if lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") and (UzothNPC.Position - lp.Character.HumanoidRootPart.Position).Magnitude <= 5 then
					ReplicatedStorage.Modules.Net["RF/InteractDragonQuest"]:InvokeServer({ ["NPC"] = "Uzoth", ["Command"] ="Upgrade" })
				end
			end
		end)
		return
	end
	Actions.CraftPrehistoricItem = function(itemName) Net:WaitForChild("RF/Craft"):InvokeServer("Craft", itemName, 1, {}) end
	Actions.ChangeDracoRace = function()
		if lp:DistanceFromCharacter(Vector3.new(5773, 1210, 807)) <= 5 then
			Net("RF/InteractDragonQuest"):InvokeServer({ NPC = "Dragon Wizard", Command = "DragonRace" })
		else
			Tween:topos(CFrame.new(5773, 1210, 807))
		end
	end

	Actions.UnlockDungeonDifficulty = function()
		pcall(function()
			ReplicatedStorage.DungeonShared.DataRemote:InvokeServer("TryUnlockDifficulty", "Simulation", "Hard")
		end)
		pcall(function()
			ReplicatedStorage.DungeonShared.DataRemote:InvokeServer("TryUnlockDifficulty", "Simulation", "Challenge")
		end)
		pcall(function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("UnlockDifficulty") end)
		pcall(function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("UnlockNext") end)
		Module:SendNotify("Dungeon", "Attempted to unlock difficulty", 4)
	end
	Actions.TPDungeonHub = function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("TeleportToDungeonHub", false) end
	Actions.TPDungeonBack = function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("TeleportBack") end
	Actions.OpenNormalFruitShop = function() require(ReplicatedStorage.Controllers.UI.FruitShop):Open() end
	Actions.OpenAdvFruitShop = function() require(ReplicatedStorage.Controllers.UI.FruitShop):Open("AdvancedFruitDealer") end
	Actions.GetFruitSpawnStatus = function()
		local Count = 0
		local FruitDistance = math.huge
		local PlayerPosition = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") and lp.Character.HumanoidRootPart.Position
		if PlayerPosition then
			for _, v in next, Workspace:GetChildren() do
				if v:IsA("Model") and string.find(v.Name, "Fruit") then
					local Part = v:FindFirstChild("Handle")
					if Part and Part:IsA("BasePart") then
						Count = Count + 1
						local distance = lp:DistanceFromCharacter(Part.Position)
						if distance < FruitDistance then FruitDistance = distance end
					end
				end
			end
			return Count > 0 and string.format("Fruits Found: %d\nPosition: %.2f Studs Away", Count, FruitDistance) or "No fruits detected nearby."
		end
		return "Scanning for fruit..."
	end
	Actions.TPAdvFruitDealer = function()
		if Map:FindFirstChild("MysticIsland") then
			local NPCs = getnilinstances()
			for _,v in next, ReplicatedStorage.NPCs:GetChildren() do table.insert(NPCs, v) end
			for _,v in pairs(NPCs) do
				if v.Name == "Advanced Fruit Dealer" then Tween:topos(v.PrimaryPart.CFrame) end
			end
		end
	end
	local function GetPlayerTrinketUIDs()
		local UIDs = {}
		local Success, result = pcall(function() return Net3:RemoteFunction("GetAllItemValues"):InvokeServer() end)
		if Success and result then
			for _, v in next, result do
				if (v.Key == "AccessoryType" and v.Value == "Trinket") or (v.Key == "Type" and v.Value == "Trinket") then
					if v.NetworkedUID then table.insert(UIDs, v.NetworkedUID) end
				end
			end
		end
		return UIDs
	end
	Actions.BuyTrinket = function()
		local Success = pcall(function()
			return ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("d")
		end)
		Module:SendNotify("Trinkets", Success and "Purchased Trinket!" or "Failed to purchase trinket.", 4)
	end
	Actions.FuseTrinkets = function()
		local uids = GetPlayerTrinketUIDs()
		if #uids >= 3 then
			local Success = pcall(function()
				return ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("a", uids[1], uids[2], uids[3])
			end)
			Module:SendNotify("Trinkets", Success and "Fused 3 Trinkets successfully!" or "Failed to fuse trinkets.", 4)
		else
			Module:SendNotify("Trinkets", "Need at least 3 trinkets (Found: " .. tostring(#uids) .. ")", 4)
		end
	end
	Actions.RefineTrinket = function()
		local uids = GetPlayerTrinketUIDs()
		if #uids >= 1 then
			local Success = pcall(function()
				return ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("c", uids[1])
			end)
			Module:SendNotify("Trinket Refiner", Success and "Refined trinket!" or "Failed to refine trinket.", 4)
		else
			Module:SendNotify("Trinket Refiner", "No trinket available to refine.", 4)
		end
	end
	Actions.OpenTrinketMergeGUI = function()
		pcall(function()
			lp:WaitForChild("PlayerGui"):WaitForChild("AccessoryMerge").Open:Fire(false)
		end)
	end
	Actions.OpenTrinketRefineGUI = function()
		pcall(function()
			lp:WaitForChild("PlayerGui"):WaitForChild("AccessoryMerge").Open:Fire(true)
		end)
	end
	Actions.OpenTrinketScrapGUI = function()
		pcall(function()
			lp:WaitForChild("PlayerGui"):WaitForChild("AccessoryTrasher").Open:Fire()
		end)
	end

	Actions.InitTempleOfTime = function()
		pcall(function()
			ReplicatedStorage:FindFirstChild("MapStash"):FindFirstChild("Temple of Time").Parent = Workspace:FindFirstChild("Map")
		end)
	end
	Actions.TPRaceDoor = function()
		local r = PlrData and PlrData.Race and PlrData.Race.Value
		local rcf = (r == "Fishman" and CFrame.new(28224.057, 14889.427, -210.587))
			or (r == "Human" and CFrame.new(29237.295, 14889.427, -206.950))
			or (r == "Cyborg" and CFrame.new(28492, 14901, -426))
			or (r == "Skypiea" and CFrame.new(28967.408, 14918.075, 234.312))
			or (r == "Ghoul" and CFrame.new(28672.721, 14889.128, 454.596))
			or (r == "Mink" and CFrame.new(29020.660, 14889.427, -379.268))
		if rcf then Tween:topos(rcf) end
	end
	Actions.ResetCharHead = function()
		if lp.Character and lp.Character:FindFirstChild("Head") then
			lp.Character.Head:Destroy()
		end
	end
	Actions.TPTrialArea = function(name)
		local cf
		if name == "GreatTree" then cf = CFrame.new(2948, 2282, -7214)
		elseif name == "TempleOfTime" then cf = CFrame.new(28286, 14895, 103)
		elseif name == "AncientOne" then cf = CFrame.new(28982, 14888, -120)
		elseif name == "LeverPull" then cf = CFrame.new(28575, 14937, 72)
		elseif name == "SafeZone" then cf = CFrame.new(28273, 14897, 157)
		elseif name == "PvpZone" then cf = CFrame.new(28767, 14967, -164)
		elseif name == "Clock" then cf = CFrame.new(29552, 15069, -86)
		end
		if cf then Tween:topos(cf) end
	end

	Actions.TeleportJobID = function(Value)
		Value = tostring(Value):gsub("`", ""):gsub("lua", ""):gsub("%s+", "")
		ReplicatedStorage.__ServerBrowser:InvokeServer("teleport", Value)
	end
	Actions.TeleportQuantumPremium = function(Value)
		Value = tostring(Value):gsub("`", ""):gsub("lua", ""):gsub("QuantumOnyx%-", ""):gsub("%s+", "")
		if Decode then Value = Decode(Value) end
		ReplicatedStorage.__ServerBrowser:InvokeServer("teleport", Value)
	end
	Actions.RejoinServer = function()
		Rejoin()
	end
	Actions.ServerHop = function() ServerHop() end
	Actions.JoinAPI = JoinAPI
	Actions.JoinRaidBossServer = function()
		local bossKey = Settings.SelectBosstoHop
		if type(bossKey) == "number" or not bossKey or bossKey == "" then
			bossKey = BossHopNames[bossKey] or BossHopNames[1] or "rip_indra True Form"
		end
		local event = BossMap[bossKey] or bossKey or "Ripindra"
		if JoinAPI then JoinAPI(tostring(event)) end
	end

	local BuyItem = function(item, category)
		local args = ItemsToBuy and ItemsToBuy[category] and ItemsToBuy[category][item]
		if not args then return end
		if category == "Frags" or category == "Ability" or category == "Accessory" then
			CommF_:InvokeServer(unpack(args))
		elseif category == "Sword" then
			task.wait(0.1)
			CommF_:InvokeServer(item == "Pole v.2" and args or "BuyItem", args)
		elseif category == "Gun" then
			task.wait(0.5)
			if item == "Kabucha" then
				CommF_:InvokeServer(args[1], args[2], args[3])
				CommF_:InvokeServer(args[1], args[2], "2")
			else
				CommF_:InvokeServer(unpack(args))
			end
		end
	end
	Actions.BuyItem = BuyItem
	Actions.BuySelectedFruit = function()
		local TargetFruit = Settings.SelectFruitDealerFruit
		if not TargetFruit or TargetFruit == "" then
			Module:SendNotify("Fruit Dealer", "Please select a fruit first.", 4); return
		end
		local Success, FruitList = pcall(function() return CommF_:InvokeServer("GetFruits") end)
		if Success and typeof(FruitList) == "table" then
			for _, v in next, FruitList do
				if v and (v.Name == TargetFruit or v.Name:match("^(.-)%-") == TargetFruit:match("^(.-)%-")) then
					if v.OnSale then
						pcall(function()
							return CommF_:InvokeServer("PurchaseRawFruit", v.Name, false)
						end)
					else
						Module:SendNotify("Fruit Dealer", v.Name .. " is currently out of stock!", 4)
					end
					return
				end
			end
		end
		Module:SendNotify("Fruit Dealer", "Could not check fruit stock.", 4)
	end
	Actions.BuyCyborgRace = function() CommF_:InvokeServer("CyborgTrainer", "Buy") end
	Actions.BuyGhoulRace = function()
		CommF_:InvokeServer("Ectoplasm", "BuyCheck", 4); CommF_:InvokeServer("Ectoplasm", "Change", 4)
	end
	Actions.CraftScroll = function()
		local scrollType = Settings.SelectScrollType or "Common Scroll"
		local recipeKey = (scrollType == "Rare Scroll" and "RareScroll")
			or (scrollType == "Legendary Scroll" and "LegendaryScroll")
			or (scrollType == "Mythical Scroll" and "MythicalScroll")
			or "CommonScroll"
		local amount = tonumber(Settings.ScrollCraftAmount) or 1
		local Success = pcall(function() return Net3:RemoteFunction("Craft"):InvokeServer(recipeKey, amount) end)
		Module:SendNotify("Scroll Craft", Success and ("Crafted " .. tostring(amount) .. "x " .. scrollType .. "!") or "Failed to craft scroll (check materials)", 5)
	end

	Actions.OpenTitleNames = function()
		pcall(function()
			lp:WaitForChild("PlayerGui"):WaitForChild("TitlesMenu").Open:Fire()
		end)
	end
	Actions.OpenAwakenings = function() pcall(function() lp.PlayerGui.Main.AwakeningToggler.Visible = true end) end
	Actions.SetWalkSpeed = function(Value)
		Settings.WalkSpeed = Value
		if Settings.WalkSpeed and lp.Character and lp.Character:FindFirstChild("Humanoid") then
			lp.Character.Humanoid:GetPropertyChangedSignal 'WalkSpeed':Connect(function()
				lp.Character.Humanoid.WalkSpeed = Settings.WalkSpeed
			end)
			lp.Character.Humanoid.WalkSpeed = Settings.WalkSpeed
		end
	end
	Actions.SetJumpPower = function(Value)
		Settings.JumpPower = Value
		if Settings.JumpPower and lp.Character and lp.Character:FindFirstChild("Humanoid") then
			lp.Character.Humanoid.JumpPower = Settings.JumpPower
		end
	end
	Actions.ToggleXray = function(Enabled)
		for _, i in pairs(Workspace:GetDescendants()) do
			if i:IsA("BasePart") and not i.Parent:FindFirstChild("Humanoid") and not i.Parent.Parent:FindFirstChild("Humanoid") then
				i.LocalTransparencyModifier = Enabled and 0.7 or 0
			end
		end
	end
	local _DefaultMaxZoom = lp.CameraMaxZoomDistance
	Actions.ToggleInfiniteZoom = function(Value) lp.CameraMaxZoomDistance = Value and math.huge or _DefaultMaxZoom end
	Actions.ToggleWhiteScreen = function(Value)
		Settings.White_Screen = Value; RunService:Set3dRenderingEnabled(not Value)
	end
	Actions.ToggleBlackScreen = function(Value)
		Settings.BlackScreen = Value
		pcall(function()
			if lp.PlayerGui.Main:FindFirstChild("Blackscreen") then
				lp.PlayerGui.Main.Blackscreen.Size = Value and UDim2.new(1000, 0, 1000, 1000) or
				UDim2.new(1, 0, 1000, 1000)
			end
		end)
	end
	Actions.RedeemAllCodes = function()
		_spawn(function()
			local CodeList = {}
			local CodeMap = {}
			local Codes = {
				"SECRET_ADMIN", "ADMIN", "SUB2GAMERROBOT_EXP1", "SUB2GAMERROBOT_RESET1",
				"fudd10", "fudd10_v2", "BYAKUYAx10", "STAT_REFUND", "UPD17_TESTER",
				"ResetStatsSorry", "kittgaming", "chandler", "StrawHatMaine",
				"Enyu_is_Pro", "Magicbus", "JCWK", "Starcode_JCWK",
				"SUB2OFFICIALNOOBIE", "Sub2NoobMaster123", "TheGreatAce",
				"Axiore", "Starcode_Axiore", "TantaiGaming", "Starcode_TantaiGaming",
				"Sub2Fer999", "Starcode_Fer999", "SUB2TOKIOCODES",
				"SUBGOD", "StrawHat", "BLXFRUIT", "DRAGONBALL",
			}
			for _, CodeStr in ipairs(Codes) do
				if type(CodeStr) == "string" then
					local CleanCode = CodeStr:gsub("%s+", ""):gsub('"', ''):gsub("'", ""):gsub("&#39;", "")
					if CleanCode ~= "" and #CleanCode >= 3 and #CleanCode <= 40 and not CodeMap[CleanCode] then
						CodeMap[CleanCode] = true
						table.insert(CodeList, CleanCode)
					end
				end
			end
			local RedeemRemote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Redeem")
			local SuccessCount = 0

			if RedeemRemote then
				for _,v in ipairs(CodeList) do
					local Success, Res = pcall(function() return RedeemRemote:InvokeServer(v) end)
					if Success and Res then
						local ResStr = tostring(Res)
						if Res == true or Res == "SUCCESS" or ResStr:lower():find("success") then
							SuccessCount = SuccessCount + 1
						end
					end
					task.wait(0.08)
				end
			end
		end)
	end
	Actions.ForceFPSBoost = function()
		local Terrain = Workspace:FindFirstChildOfClass('Terrain')
		if Terrain then
			Terrain.WaterWaveSize = 0; Terrain.WaterWaveSpeed = 0; Terrain.WaterReflectance = 0; Terrain.WaterTransparency = 0
		end
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		settings().Rendering.QualityLevel = 1
		for _, v in pairs(game:GetDescendants()) do
			if v:IsA("Part") or v:IsA("UnionOperation") or v:IsA("MeshPart") or v:IsA("CornerWedgePart") or v:IsA("TrussPart") then
				v.Material = "Plastic"; v.Reflectance = 0
			elseif v:IsA("Decal") then
				v.Transparency = 1
			elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then
				v.Lifetime = NumberRange.new(0)
			elseif v:IsA("Explosion") then
				v.BlastPressure = 1; v.BlastRadius = 1
			end
		end
		for _, v in pairs(Lighting:GetDescendants()) do
			if v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") or v:IsA("DepthOfFieldEffect") then v.Enabled = false end
		end
		for _, v in next, Workspace:GetChildren() do
			if v:IsA('ForceField') or v:IsA('Sparkles') or v:IsA('Smoke') or v:IsA('Fire') then
				pcall(function()
					v
						:Destroy()
				end)
			end
		end
	end
	Actions.OpenDevConsole = function() pcall(function() StarterGui:SetCore("DevConsoleVisible", true) end) end
	Actions.CleanMemory = function()
		if Performance.CleanMemory then Performance.CleanMemory() end
		Module:SendNotify("Memory Cleaner", "Garbage collection completed & memory trimmed!", 4)
	end
	Actions.OnFastModeToggle = function(Value)
		_spawn(function()
			if Performance.SetFastMode then
				Performance.SetFastMode(Value)
			end
		end)
	end

	Actions.SendTestWebhook = function()
		if type(Settings.Webhook) == "string" and Settings.Webhook:match("^https?://") then
			if PostWebhook and WeeboLogs then
				PostWebhook(Settings.Webhook, WeeboLogs("Test Notification", {
					Extra = "**Status:** Webhook connection is active & working properly!",
					Field2 = { name = "User", value = lp.Name }
				}))
			end
			Module:SendNotify("Webhook", "Test webhook dispatched!", 4)
		else
			Module:SendNotify("Webhook", "Please enter a valid Webhook URL first.", 4)
		end
	end
	Actions.SendDataLogNow = function()
		if Webhook.SendDataLog then
			Webhook:SendDataLog("Yellow Hub - Manual Data Log Request", "Triggered manually via UI button.")
		end
		Module:SendNotify("Data Log", "Data Log requested; delivery not verified.", 5)
	end

	_spawn(function()
		while task.wait(3) do
			if Settings.AutoFastMode and not Performance.FastMode then
				Performance.SetFastMode(true)
			end
		end
	end)

local Home_Left = Tab.Home:addSection()

local Event_Menu = Home_Left:addMenu("Halloween Event")
Funcs:CreateToggle(Event_Menu, "Auto Trick or Treat", "AutoTrickOrTreat", false, {
	global = true,
	stop = true,
})
local PumpkinDropdown
PumpkinDropdown = Funcs:CreateDropdown(Event_Menu, "Pumpkin Type", "PumpkinType", { "Normal", "Cursed" }, { "Normal", "Cursed" }, {
	global = true,
	save = true,
	atleastOne = true,
	description = "Select pumpkin types to hunt",
	callback = function(Value)
		if type(Value) == "table" and #Value == 0 then
			local Fallback = (type(Settings.PumpkinType) == "table" and #Settings.PumpkinType > 0) and Settings.PumpkinType or { "Normal", "Cursed" }
			Settings.PumpkinType = Fallback
			task.defer(function()
				local Control = Library and Library.SaveSystem and Library.SaveSystem.RegisteredControls and Library.SaveSystem.RegisteredControls["PumpkinType"]
				if Control and Control.Set then
					Control.Set(Fallback, false)
				elseif PumpkinDropdown and PumpkinDropdown.Refresh then
					PumpkinDropdown:Refresh({ "Normal", "Cursed" })
				end
			end)
		end
	end
}, true)
Funcs:CreateToggle(Event_Menu, "Auto Hunt Pumpkin", "AutoCollectPumpkin", false, {
	global = true,
	stop = true
})
Funcs:CreateToggle(Event_Menu, "Auto Spooky Gacha", "AutoRollSpookyGacha", false, {
	global = true,
	save = true
})

Funcs:CreateToggle(Event_Menu, "ESP Halloween", "ESPHalloween", false, {
	global = true,
	save = true,
	subtoggles = {
		{ Title = "ESP Pumpkin Snowman", SaveKey = "ESP_CursedSnowman", Default = false, Callback = function(Value)
			Settings.ESP_CursedSnowman = Value
			if not Value then
				if ClearESP then ClearESP("CursedSnowman") end
			elseif Settings.ESPHalloween and HalloweenCursedSnowmanESP then
				HalloweenCursedSnowmanESP()
			end
		end },
		{ Title = "ESP Pumpkins", SaveKey = "ESP_Pumpkins", Default = false, Callback = function(Value)
			Settings.ESP_Pumpkins = Value
			if not Value then
				if ClearESP then ClearESP("HalloweenPumpkin") end
			elseif Settings.ESPHalloween and HalloweenPumpkinsESP then
				HalloweenPumpkinsESP()
			end
		end },
		{ Title = "ESP Bosses in Doors & Door Portal", SaveKey = "ESP_HalloweenBossesPortal", Default = false, Callback = function(Value)
			Settings.ESP_HalloweenBossesPortal = Value
			if not Value then
				if ClearESP then ClearESP("HalloweenBossPortal") end
			elseif Settings.ESPHalloween and HalloweenBossPortalESP then
				HalloweenBossPortalESP()
			end
		end }
	},
	callback = function(Value)
		Settings.ESPHalloween = Value
		if not Value then
			if ClearESP then
				ClearESP("CursedSnowman")
				ClearESP("HalloweenPumpkin")
				ClearESP("HalloweenBossPortal")
			end
		else
			if Settings.ESP_CursedSnowman == nil then Settings.ESP_CursedSnowman = true end
			if Settings.ESP_Pumpkins == nil then Settings.ESP_Pumpkins = true end
			if Settings.ESP_HalloweenBossesPortal == nil then Settings.ESP_HalloweenBossesPortal = true end
			if HalloweenESP then HalloweenESP() end
		end
	end
})

local SecretQuest_Menu = Home_Left:addMenu("Secret Quests [BETA VERSION]")
Funcs:CreateToggle(SecretQuest_Menu, "Auto Complete Secret Quests", "AutoCompleteSecretQuests", false, {
	global = true,
	stop = true,
	description = "Maintenance stop working wait for update",
	callback = function(Value)
		if Value then
			Module:SendNotify("Secret Quests", "Maintenance stop working wait for update", 5)
		end
		Settings["Auto Secret Quest"] = false
		Settings.AutoCompleteSecretQuests = false
	end
})

local Home_Menu = Home_Left:addMenu("Main Farm")
Funcs:CreateDropdown(Home_Menu, "Weapon", "SelectWeapon", "Melee", { "Melee", "Sword", "Blox Fruit", "Gun" },{ global = true })
Funcs:CreateDropdown(Home_Menu, "Farm Method", "FarmMode", "Quest", { "Quest", "No Quest", "Nearest" },{ global = true, callback = function() Module.HomeQuest:Reset() end })

Funcs:CreateSlider(Home_Menu, "Nearest (Distance)", "checknearestdist", 1000, 5000, 1500, { global = true })
Funcs:CreateToggle(Home_Menu, "Auto Farm", "AutoFarm", false, { global = true, save = true, stop = true, callback = function(Value) if not Value then Module.HomeQuest:Reset() end end })
Funcs:CreateToggle(Home_Menu, "Take Quest", "AcceptQuests", false,{ global = true, save = true, description = "Accept Quest for Bones/Cakes" })
Funcs:CreateToggle(Home_Menu, "Auto Bones", "AutoFarmBones", false, { global = true, save = true, stop = true })
Funcs:CreateToggle(Home_Menu, "Enable Mastery", "MasteryFarm", false, { global = true, save = true })
Funcs:CreateSlider(Home_Menu, "Health Mob%", "HealthMob", 15, 100, 25, { global = true })
Funcs:CreateToggle(Home_Menu, "Auto Random Surprise", "Auto_Random_Surprise", false,{ global = true, save = true })
Funcs:CreateToggle(Home_Menu, "Auto Pray", "AutoPray", false, { global = true })
Funcs:CreateToggle(Home_Menu, "Auto Try Luck", "AutoTryLuck", false, { global = true })
Funcs:CreateToggle(Home_Menu, "Auto Katakuri", "AutoFarmPrince", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Home_Menu, "Ignore Katakuri", "IgnoreCakePrince", false, { global = true })
Funcs:CreateToggle(Home_Menu, "Auto Dough King", "AutoDoughKing", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Home_Menu, "Ignore Farm Dough King Item", "IgnoreDoughChaliceFarm", false,{
	global = true,
	save = true,
	description = "this function will make the Auto Dough King only focus on boss and will not try to get chalice"
})
Funcs:CreateDropdown(Home_Menu, "Select Material", "SelectMaterial",(Data.Materials and Data.Materials[1]) or "Leather + Scrap Metal", Data.Materials or {}, { global = true })
Funcs:CreateToggle(Home_Menu, "Auto Farm Material", "AutoMaterial", false, { global = true, stop = true })

local Boss_Menu = Home_Left:addMenu("Boss Farm")
Funcs:CreateDropdown(Boss_Menu, "Select Boss", "SelectBoss", 1, Data.BossNames or {}, { global = true })
Funcs:CreateToggle(Boss_Menu, "Auto Farm Boss", "AutoFarmBoss", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Boss_Menu, "Auto Kill All Bosses", "AutoKillAllBosses", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Boss_Menu, "Get Boss Quest", "GetBossQuest", false,{ global = true, save = true, description = "Automatically takes the boss quest before attacking" })

local Tyrant_Menu = Home_Left:addMenu("Tyrant Farm")
Funcs:CreateToggle(Tyrant_Menu, "Auto Summon Kill Tyrant Of The Skies", "AutoTyrantOfTheSkies", false,{
	global = true,
	save = true,
	stop = true,
	description = "turn on auto skill or gun shooting for destroying vases"
})
Funcs:CreateToggle(Tyrant_Menu, "Use Skull Guitar for Vases", "ShootGunTyrant", true,{ global = true, save = true, description = "Uses Skull Guitar custom shoot to destroy Tyrant vases" })

local Chest_Menu = Home_Left:addMenu("Chest Farm")
Funcs:CreateToggle(Chest_Menu, "Start Farming Chest", "AutoChest", false,{ global = true, save = true, stop = true })
Funcs:CreateDropdown(Chest_Menu, "Chest Type", "ChestFilterType", { "Diamond", "Gold", "Silver" },{ "Diamond", "Gold", "Silver" },{ global = true, save = true, description = "Select which chest tiers to collect" }, true)
Funcs:CreateToggle(Chest_Menu, "Stop If Items", "StopChest", false, { global = true, save = true })
Funcs:CreateToggle(Chest_Menu, "Auto Hop Server On Chests", "AutoHopChest", false, { global = true, save = true })
Funcs:CreateSlider(Chest_Menu, "Chest Hop Target Count", "ChestHopCount", 1, 50, 10,{ global = true, save = true })
Funcs:CreateToggle(Chest_Menu, "Stop Hop If Chalice / Fist", "StopHopChestIfChalice", true,{ global = true, save = true })

local Home_Right = Tab.Home:addSection()
local Settings_Menu = Home_Right:addMenu("Farm Settings")
Funcs:CreateDropdown(Settings_Menu, "Tween Option", "TweenMode", "Lerp", { "TweenService", "Lerp" }, { global = true, save = true })
Funcs:CreateSlider(Settings_Menu, "Tweening Speed", "TweenSpeed", 10, 250, 200, { global = true, save = true })
Funcs:CreateSlider(Settings_Menu, "Farm Distance", "PosY", 0, 30, 18, { global = true })
Funcs:CreateSlider(Settings_Menu, "Bring Radius", "BringMonsterRadius", 150, 400, 350, { global = true })
Funcs:CreateDropdown(Settings_Menu, "Pos Method", "PosMethod", "Above", { "Above", "Orbit" }, { global = true })
Funcs:CreateToggle(Settings_Menu, "Start Bring", "BringMonster", true, { global = true, save = true })
Funcs:CreateDropdown(Settings_Menu, "Attack Method", "FastSettings", "Fast Attack",{ "Fast Attack", "Legit Attack" }, { global = true })
Funcs:CreateSlider(Settings_Menu, "Fast Attack Delay", "FastAttackDelay", 0, 1, 0, { global = true, step = 0.01 })
Funcs:CreateToggle(Settings_Menu, "Fast Attack", "AutoAttack", true, { global = true, save = true })
Funcs:CreateToggle(Settings_Menu, "Fruit Magic", "DoubleAttack", false, {
	global = true,
	save = true,
	callback = function(Value)
		Settings.FruitMagic = Value
	end
})
Funcs:CreateToggle(Settings_Menu, "Quantum Attack", "QuantumAttack", false, { global = true })
Funcs:CreateToggle(Settings_Menu, "Auto Attack Gun", "AutoAttackGun", true, { global = true, save = true })
Funcs:CreateDropdown(Settings_Menu, "Dragonstorm Mode", "DragonstormMode", "Spread Damage",{ "Spread Damage", "Single Damage" },{
	global = true,
	save = true,
	description = "Choose between Spread Damage or Single Damage for Dragonstorm gun"
})
Funcs:CreateSlider(Settings_Menu, "Gun Shoot Amount", "ShootAmount", 1, 10, 1,{ global = true, save = true, description = "Number of shots to fire per attack cycle" })
Funcs:CreateToggle(Settings_Menu, "Remove Fast Attack Animation", "RemoveAnimationFast", true,{ global = true, save = true })
Funcs:CreateToggle(Settings_Menu, "attack mobs", "attackmobs", true, { global = true, save = true })
Funcs:CreateToggle(Settings_Menu, "attack players", "attackplayers", true, { global = true, save = true })
Funcs:CreateToggle(Settings_Menu, "Auto Activate Observation Haki", "AutoActivateObservationHaki", false,{ global = true, save = true })
Funcs:CreateToggle(Settings_Menu, "Auto Set Spawn Point", "AutoSetSpawnPoint", false,{ global = true, save = true })
Funcs:CreateToggle(Settings_Menu, "Debounce Quests", "QuestDebounce", false, { global = true })
Funcs:CreateToggle(Settings_Menu, "Bypass Get Quest", "BypassGetQuest", false,{ global = true, save = true, description = "Gets the quest without teleporting to the quest NPC" })
Funcs:CreateDropdown(Settings_Menu, "Select Team", "TeamSelectLoad", 1, { "Pirates", "Marines" },{ global = true })
Funcs:CreateToggle(Settings_Menu, "Auto Load Script on Load", "AutoLoadScriptonLoad", false,{
	global = true,
	save = true,
	description = "Works on higher unc executors",
	callback = Actions.OnAutoLoadScript
})
Funcs:CreateToggle(Settings_Menu, "Disable Damage Counter", "DisableDamageCounter", false,{ callback = Actions.ToggleDamageCounter })
Funcs:CreateToggle(Settings_Menu, "Disable Notifications", "DisableNotifications", false,{ callback = Actions.ToggleNotifications })
Funcs:CreateToggle(Settings_Menu, "Walk in Water", "Water", true, { callback = Actions.ToggleWalkInWater })
Funcs:CreateToggle(Settings_Menu, "Auto Hop when 30mins", "AutoHopwhen30mins", false,{ locked = true, global = true, save = true, callback = Actions.OnAutoHop30Mins })
Funcs:CreateToggle(Settings_Menu, "Auto Hop When Admin Joined", "HopWhenAdmin", true,{ callback = Actions.ToggleHopAdmin })
Funcs:CreateToggle(Settings_Menu, "Anti Afk", "AntiAFK", true, { callback = Actions.ToggleAntiAFK })
if Actions.RemoveEffects then
	Settings_Menu:addButton("Remove Effects", Actions.RemoveEffects)
end

local Skills_Menu = Home_Right:addMenu("Farm Settings")
Funcs:CreateDropdown(Skills_Menu, "Select Skills", "SelectSkills", "Blox Fruit",{ "Blox Fruit", "Melee", "Sword", "Gun" }, { global = true }, true)
Funcs:CreateDropdown(Skills_Menu, "Blox Fruit Skills", "BloxFruitKeys", "Z", { "Z", "X", "C", "V", "F" },{ global = true }, true)
Funcs:CreateDropdown(Skills_Menu, "Melee Skills", "MeleeKeys", "Z", { "Z", "X", "C" }, { global = true }, true)
Funcs:CreateDropdown(Skills_Menu, "Sword Skills", "SwordKeys", "Z", { "Z", "X" }, { global = true }, true)
Funcs:CreateDropdown(Skills_Menu, "Gun Skills", "GunKeys", "Z", { "Z", "X" }, { global = true }, true)
Funcs:CreateToggle(Skills_Menu, "Auto Use Skills", "AutoSkills", false, { global = true, save = true })

local SkillsTime_Menu = Home_Right:addMenu("Skills Settings")
Funcs:CreateSlider(SkillsTime_Menu, "Z Hold Time (ms)", "HoldTime_Z", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "X Hold Time (ms)", "HoldTime_X", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "C Hold Time (ms)", "HoldTime_C", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "V Hold Time (ms)", "HoldTime_V", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "F Hold Time (ms)", "HoldTime_F", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "Blox Fruit Skill Delay (ms)", "BloxFruitDelay", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "Melee Skill Delay (ms)", "MeleeDelay", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "Sword Skill Delay (ms)", "SwordDelay", 0, 5, 0,{ global = true, save = true, step = 0.1 })
Funcs:CreateSlider(SkillsTime_Menu, "Gun Skill Delay (ms)", "GunDelay", 0, 5, 0,{ global = true, save = true, step = 0.1 })

local Sub_Left = Tab.Sub:addSection()
local WorldFarm_Menu = Sub_Left:addMenu("World Farm")
Funcs:CreateToggle(WorldFarm_Menu, "Auto Second Sea Quest", "AutoSecondSea", false,{ global = true, stop = true })
Funcs:CreateToggle(WorldFarm_Menu, "Auto Third Sea Quest", "AutoThirdSea", false, { global = true, stop = true })

local QuestFarm_Menu = Sub_Left:addMenu("Quest Farm")
Funcs:CreateToggle(QuestFarm_Menu, "Complete Saber Quest", "AutoUnlockSaber", false,{ global = true, stop = true })
Funcs:CreateToggle(QuestFarm_Menu, "Complete Bartilo Quest", "AutoBartiloQuest", false,{ global = true, stop = true })
Funcs:CreateToggle(QuestFarm_Menu, "Complete Citizen Quest", "CompleteCitizenQuest", false,{ global = true, stop = true })
Funcs:CreateToggle(QuestFarm_Menu, "Complete Rainbow Haki Quest", "GetRainbowHaki", false,{ global = true, stop = true })

local SubItem_Menu = Sub_Left:addMenu("Items Farm")
Funcs:CreateToggle(SubItem_Menu, "Auto Get Yama (Fully)", "AutoYama", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Auto Get Tushita (Fully)", "AutoTushita", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Auto Get CDK (Fully)", "AutoCDKQuest", false,
			{
				global = true,
				locked = true,
				stop = true,
				save = true,
				description = "don't turn on remove fog while using this function"
			})
Funcs:CreateToggle(SubItem_Menu, "Auto Get Rengoku (Fully)", "AutoRengoku", false, { global = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Auto Get TTK (Fully)", "AutoTTK", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Auto Evolve DarkBlade (V2)", "AutoGetDBV2", false,{ locked = true, global = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Auto Shark Anchor (Fully)", "AutoSharkAnchor", false,{ locked = true, global = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Auto Get Skull Guitar (Fully)", "AutoGetSkullGuitar", false,{ global = true, locked = true, save = true, stop = true })
Funcs:CreateToggle(SubItem_Menu, "Ignore Material Farm for Skull Guitar", "IgnoreMaterialFarmGuitar", false,{ global = true, locked = true, stop = true })
local SwordMastery_Menu = Sub_Left:addMenu("Sword Mastery")
Funcs:CreateSlider(SwordMastery_Menu, "Select Sword Mastery", "SelectSwordMastery", 100, 600, 600,{ locked = true, global = true })
Funcs:CreateToggle(SwordMastery_Menu, "Auto Mastery Swords (Fully)", "AutoMasterySwords", false,{ global = true, save = true })

local FightStyle_Menu = Sub_Left:addMenu("Fight Style Obtainment")
Funcs:CreateToggle(FightStyle_Menu, "Auto Death Step", "AutoDeathStep", false, { global = true, stop = true })
Funcs:CreateToggle(FightStyle_Menu, "Auto Sharkman Karate", "AutoSharkmanKarate", false,{ global = true, stop = true })
Funcs:CreateToggle(FightStyle_Menu, "Auto Electric Claw", "AutoElectricClaw", false,{ global = true, stop = true })
Funcs:CreateToggle(FightStyle_Menu, "Auto Dragon Talon", "AutoDragonTalon", false, { global = true, stop = true })

local Sub_Right = Tab.Sub:addSection()
local RaidFarm_Menu = Sub_Right:addMenu("Timely Farm")
Funcs:CreateToggle(RaidFarm_Menu, "Auto Elite Hunter", "AutoTaskEliteHunter", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Factory Raid", "AutoFactoryRaid", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Pirate Raid", "AutoFarmPirateRaid", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Soul Reaper", "AutoSoulReaper", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Darkbeard", "AutoDarkbeard", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Greybeard", "AutoGreybeard", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Cursed Captain", "AutoCursedCaptain", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto Open Colors Plate", "AutoOpenColorsTask", false,{ global = true, save = false, stop = true })
Funcs:CreateToggle(RaidFarm_Menu, "Auto True Form Rip Indra", "AutoRipIndra", false,{ global = true, save = true, stop = true })

local TasksFarm_Menu = Sub_Right:addMenu("Other Farm")
Funcs:CreateToggle(TasksFarm_Menu, "Start Farm Observation", "AutoFarmObservation", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(TasksFarm_Menu, "Auto Get Observation V2", "AutoKenV2", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(TasksFarm_Menu, "Farm Observation Hopping", "StartObsHop", false,{ global = true, save = true })
Funcs:CreateToggle(TasksFarm_Menu, "Auto Dummy Training", "DummyTraining", false,{ global = true, save = true, stop = true })

local SEvent_Left = Tab.Sevent:addSection()
local Mirage_Menu = SEvent_Left:addMenu("Mirage Event")
Funcs:CreateToggle(Mirage_Menu, "Auto Find Mirage Island", "AutoFindMirageIsland", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Mirage_Menu, "Teleport to Mirage", "AutoTeleportMirage", false,{ global = true, save = true, stop = true })

local Kitsune_Menu = SEvent_Left:addMenu("Kitsune Event")
Funcs:CreateToggle(Kitsune_Menu, "Auto Find Kitsune Island", "AutoFindKitsuneIsland", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Kitsune_Menu, "Teleport to Shrine", "AutoTeleportKitsune", false,{ global = true, save = true, stop = true })
Funcs:CreateToggle(Kitsune_Menu, "Auto Collect Azure Embers", "CollectAzure", false,{ global = true, save = true, stop = true })
Module._BlueMoonState = "FIND_ISLAND"
Funcs:CreateToggle(Kitsune_Menu, "Auto Kitsune Farm", "AutoBlueMoonFarm", false,{ global = true, lock = true, save = true, stop = true })
Funcs:CreateSlider(Kitsune_Menu, "Set Azure Ember", "SetAzureEmber", 1, 25, 1, { global = true })
Funcs:CreateToggle(Kitsune_Menu, "Auto Trade Azure Ember", "TradeAzureEmber", false,{ global = true, save = true })

local Leviatan_Menu = SEvent_Left:addMenu("Leviathan Hunt")
Leviatan_Menu:addButton("Bribe", Actions.BribeLeviathan or function() end)
local FindLeviathan = Funcs:CreateToggle(Leviatan_Menu, "Auto Find Leviathan", "AutoFindLeviatan", false,{ locked = true, global = true, stop = true })
Module._FindLeviathan = FindLeviathan
Funcs:CreateToggle(Leviatan_Menu, "Ignore Sea Events While Finding", "AutoIgnoreSeaEventsLeviathan", false,{
	global = true,
	save = true,
	description = "Ignores sea beasts, sharks, and ships so boat sails uninterrupted to Leviathan"
})
Funcs:CreateToggle(Leviatan_Menu, "Auto Kill Leviathan", "AutoKillLeviathan", false,{ locked = true, global = true, stop = true })
Funcs:CreateToggle(Leviatan_Menu, "Auto Shoot Heart", "AutoShootHeart", false,{ locked = true, global = true, stop = true })
Funcs:CreateToggle(Leviatan_Menu, "Auto Sail back to Tiki", "AutoSailbacktoTiki", false,{ locked = true, global = true, stop = true })

local SEvent_Right = Tab.Sevent:addSection()
local SeaFarm_Menu = SEvent_Right:addMenu("Sea Farm")
Funcs:CreateDropdown(SeaFarm_Menu, "Select Boat", "BoatSelected", "PirateBrigade", Data.BoatsList or {},{ global = true, save = true })
Funcs:CreateDropdown(SeaFarm_Menu, "Select Zone", "SeaLevelSelected", 6, Data.ZoneList or {}, { global = true })
Funcs:CreateSlider(SeaFarm_Menu, "Boat Height", "BoatPosY", 0, 150, 31, { locked = true, global = true })
Funcs:CreateSlider(SeaFarm_Menu, "Boat Speed", "SpeedBoat", 10, 399, 399, { global = true })
Funcs:CreateDropdown(SeaFarm_Menu, "Sea Event Targets", "SeaEventTargets", 1, Data.SeaEventTargets or {},{ global = true }, true)

local BoatTargetList = Actions.GetAllBoats and Actions.GetAllBoats() or { "My Boat" }
local BoatTargetDropdown = Funcs:CreateDropdown(SeaFarm_Menu, "Select Owned Boat", "SailTargetBoat", "My Boat",BoatTargetList, { global = true })
		SeaFarm_Menu:addButton("Refresh Boats", function()
			if Actions.GetAllBoats then
				BoatTargetList = Actions.GetAllBoats()
				BoatTargetDropdown:Refresh(BoatTargetList)
			end
		end)
		Funcs:CreateToggle(SeaFarm_Menu, "ESP My Boat", "ESPMyBoat", false, {
			global = true,
			callback = function(Value)
				Settings.ESPMyBoat = Value
				if not Value then
					if ClearESP then ClearESP("MyBoat") end
				else
					if MyBoatESP then MyBoatESP() end
				end
			end
		})
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Drive", "AutoSail", false, { global = true, stop = true, callback = function(Value)
			if not Value then
				Tween:StopBoatTween()
				Tween:StopTween()
				Module.SeaCombatTarget, Module.SeaCombatType = nil, nil
				Module.SeaReturnToBoat, Module.SeaWasInCombat = false, false
				Module:ClearBoatProtection()
				FastAttack.CurrentTarget(nil)
				Aimbot = nil
			end
		end })
		SeaFarm_Menu:addButton("Buy New Boat", Actions.BuyNewBoat or function() end)
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Farm Sea Events", "AutoFarmSeaEvents", false,{ global = true, description = "Requires Auto Drive. Pauses fishing while a selected sea enemy is nearby.", callback = function(Value)
			if not Value then
				Module.SeaCombatTarget, Module.SeaCombatType = nil, nil
				Module:ClearBoatProtection()
				FastAttack.CurrentTarget(nil)
				Aimbot = nil
				if Settings.AutoSail then Tween:StopTween() end
			end
		end })
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Repair Boat", "AutoRepairBoat", false, { global = true, save = true })
		Settings.ProtectBoat = false -- Floating protection removed: it conflicted with boat drive.
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Buy New Boat When dies", "AutoBuyNewBoatWhendies", false,{ global = true })
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Reset Charater if boat destroyed", "ResetPlayerdestroyboat", true,{ global = true })
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Dodge Terror Shark", "DodgeTerror", true, { global = true, save = true })
		Funcs:CreateToggle(SeaFarm_Menu, "Auto Dodge Seabeast", "DodgefSeabeast", true, { global = true, save = true })
		Funcs:CreateToggle(SeaFarm_Menu, "Use M1 DragonStorm for Seabeast/ships", "UseDragonSforSeabeasts", false,{ global = true })
		Funcs:CreateSlider(SeaFarm_Menu, "Manual Speed", "ManualBoatSpeed", 20, 399, 220, { global = true, save = true })
		Funcs:CreateToggle(SeaFarm_Menu, "Manual Increase Boat Speed", "ManualIncreaseBoatSpeed", false,{ global = true, save = true })

		local Fishing_Menu = SEvent_Right:addMenu("Fishing")
		Funcs:CreateDropdown(Fishing_Menu, "Fishing Rods", "SelectedRod", 1, Data.RodsList or {}, { global = true })
		Funcs:CreateDropdown(Fishing_Menu, "Baits", "SelectedBait", 1, Data.BaitsList or {}, { global = true })
		Fishing_Menu:addButton("Open Fish Index", Actions.OpenFishIndex or function() end)
		Funcs:CreateDropdown(Fishing_Menu, "Reel Method", "ReelMethod", "Legit", { "Bypass", "Legit" }, { global = true, save = true })
		Funcs:CreateToggle(Fishing_Menu, "Auto Fishing", "Auto_Fishing", false, { global = true, callback = function(Value)
			if not Value then
				pcall(function()
					local Point = Module.FishingInputPoint
					if Point then VirtualInputManager:SendMouseButtonEvent(Point.X, Point.Y, 0, false, game, 1) end
				end)
				Module.FishingInputPoint = nil
			elseif Settings.AutoSail then
				Tween:StopBoatTween()
			end
		end })
		Funcs:CreateToggle(Fishing_Menu, "Auto Catch Chest", "AutoGetChest", false, { global = true })
		Funcs:CreateToggle(Fishing_Menu, "Auto Open Chest", "AutoOpenChest", false, { global = true, save = true })
		Funcs:CreateToggle(Fishing_Menu, "Auto Craft Bait", "AutoCraftBait", false, { global = true })
		Funcs:CreateToggle(Fishing_Menu, "Auto Get / Complete Angler Quest", "AutoGetAnglerQuest", false,{ global = true, save = true })
		Funcs:CreateToggle(Fishing_Menu, "Auto Sell Fish", "AutoSellFish", false, { global = true })
		Funcs:CreateToggle(Fishing_Menu, "Auto Use Rod Skill", "AutoUseRodSkill", false, { global = true })

		local Slap_Menu = SEvent_Right:addMenu("FishSlap Minigame")
		Funcs:CreateToggle(Slap_Menu, "Auto Fish Slap", "AutoSlap", false, { global = true })

		local Player_Left = Tab.Player:addSection()
		local PlayerStats_Menu = Player_Left:addMenu("Player Stats")
		local PlayerStat = PlayerStats_Menu:addLabel("Player Status", "Scanning for Information...")
		_spawn(function()
			while task.wait(0.5) do
				if Actions.GetStatsInfo then
					PlayerStat:RefreshDesc(Actions.GetStatsInfo())
				end
			end
		end)

		Funcs:CreateSlider(PlayerStats_Menu, "Select Points", "PointsSlider", 0, 1000, 10, { global = true })
		Funcs:CreateToggle(PlayerStats_Menu, "Melee", "Melee", false, { global = true })
		Funcs:CreateToggle(PlayerStats_Menu, "Defense", "Defense", false, { global = true })
		Funcs:CreateToggle(PlayerStats_Menu, "Sword", "Sword", false, { global = true })
		Funcs:CreateToggle(PlayerStats_Menu, "Gun", "Gun", false, { global = true })
		Funcs:CreateToggle(PlayerStats_Menu, "Devil Fruit", "DemonFruit", false, { global = true })
		Funcs:CreateToggle(PlayerStats_Menu, "Start Adding Stats", "AutoStats", false,
			{
				global = true,
				callback = function(Value)
					if Value and Actions.AutoStats then Actions.AutoStats() end
				end
			})

		task.wait(0.02)
		local Player_Right = Tab.Player:addSection()
		local ESP_Menu = Player_Right:addMenu("ESP Menu")
		for _, V in next, {
			{ "Players ESP", "ESPPlayer", "Player", PlayerESP },
			{ "Islands ESP", "ESPIsland", "Island", IslandESP },
			{ "Fruits ESP", "DevilFruitESP", "Fruit", FruitESP },
			{ "Chests ESP", "ESPChest", "Chest", ChestESP },
			{ "Berries ESP", "ESP_Berries", "Berry", BerryESP },
			{ "Natural Fruits ESP (Pineapple, etc.)", "ESP_RealFruits", "RealFruit", RealFruitESP },
		} do
			Funcs:CreateToggle(ESP_Menu, V[1], V[2], false, {
				subtoggles = V[5],
				callback = function(Value)
					Settings[V[2]] = Value
					if not Value then
						if ClearESP then
							ClearESP(V[3])
						end
					else
						if V[4] then V[4]() end
					end
				end
			})
		end

		local PVP_Menu = Player_Right:addMenu("PVP Menu")
		local PlayerDropdown
		PlayerDropdown = Funcs:CreateDropdown(PVP_Menu, "Select Player", "SelectPlayer", 1, Actions.GetPlayerList and Actions.GetPlayerList() or { "Nearest" }, { global = true })
		PVP_Menu:addButton("Refresh Player List", function()
			if PlayerDropdown and PlayerDropdown.Refresh then
				PlayerDropdown:Refresh(Actions.GetPlayerList and Actions.GetPlayerList() or { "Nearest" })
			end
		end)

		Funcs:CreateToggle(PVP_Menu, "Cam Lock", "CamLock", false, { global = true, callback = Actions.OnCamLockToggle })
		Funcs:CreateToggle(PVP_Menu, "Spectate Player", "SpectatePlayer", false,{ global = true, callback = Actions.OnSpectateToggle })
		Funcs:CreateToggle(PVP_Menu, "Teleport to Player", "TeleporttoPlayer", false,{ global = true, stop = true, callback = Actions.OnTPPlayerToggle })
		Funcs:CreateToggle(PVP_Menu, "Enable Aimbot ", "EnableAimbot", false, { global = true })
		PVP_Menu:addButton("Get Player Quest", Actions.GetPlayerHunterQuest or function() end)

		local Server_Menu = Player_Right:addMenu("Server Menu")
		local ServerInfo = Server_Menu:addLabel("Server Status", "Loading..."); Module._ServerInfo = ServerInfo
		Server_Menu:addButton("Refresh Server Info", function()
			pcall(function()
				if Actions.StatusServer then ServerInfo:RefreshDesc(Actions.StatusServer()) end
			end)
		end)
		local PlayerInfo = Server_Menu:addLabel("Player Status", "Loading...")
		Server_Menu:addButton("Refresh Player Info", function()
			if Actions.PlayerStatus then PlayerInfo:RefreshDesc(Actions.PlayerStatus()) end
		end)
		local FruitStock = Server_Menu:addLabel("Fruit Stock", "Loading fruit stock...")
		Server_Menu:addButton("Refresh Fruit Stock", function()
			if Actions.GetFruitStock then FruitStock:RefreshDesc(Actions.GetFruitStock()) end
		end)
		_spawn(function()
			task.wait(0.5)
			pcall(function()
				if Actions.StatusServer and ServerInfo then
					ServerInfo:RefreshDesc(Actions.StatusServer())
				end
				if Actions.GetFruitStock and FruitStock then
					FruitStock:RefreshDesc(Actions.GetFruitStock())
				end
			end)
		end)

		local Dragon_Left = Tab.Dragon:addSection()
		local Berry_Menu = Dragon_Left:addMenu("Berry Farm")
		Funcs:CreateToggle(Berry_Menu, "Auto Collect Berries", "AutoBerrySafe", false, { global = true, stop = true })
		Funcs:CreateToggle(Berry_Menu, "Hop If No Berries", "HopIfNoBerries", false, { global = true, save = true })

		local Belt_Menu = Dragon_Left:addMenu("Belt Obtainment")
		Belt_Menu:addButton("Teleport to Dojo Trainer", Actions.TPDojoTrainer or function() end)
		Funcs:CreateToggle(Belt_Menu, "Auto White Belt", "AutoWhiteBelt", false, { global = true, stop = true })
		Funcs:CreateToggle(Belt_Menu, "Auto Purple Belt", "AutoPurpleBelt", false, { global = true, stop = true })

		local Dragon_Right = Tab.Dragon:addSection()
		local Prehistoric_Menu = Dragon_Right:addMenu("Prehistoric Event")
		local FindPrehistoricIsland = Funcs:CreateToggle(Prehistoric_Menu, "Auto Find Prehistoric Island","AutoFindPrehistoricIsland", false, { global = true, save = true, stop = true })
		Module._FindPrehistoricIsland = FindPrehistoricIsland
		Funcs:CreateToggle(Prehistoric_Menu, "Teleport to Prehistoric Island", "AutoTeleportPrehistoric", false,{ global = true, save = true, stop = true })
		Funcs:CreateToggle(Prehistoric_Menu, "Auto Complete Volcanic Event", "AutoVolcanicEvent", false,{ global = true, stop = true })
		Funcs:CreateToggle(Prehistoric_Menu, "Use Skull Guitar for Volcano", "ShootGunVolcano", true,{ global = true, save = true, description = "Uses Skull Guitar custom shoot to patch the volcano" })
		Funcs:CreateToggle(Prehistoric_Menu, "Auto Collect Bones", "AutoCollectBones", false,{ global = true, save = true, stop = true })
		Funcs:CreateToggle(Prehistoric_Menu, "Auto Collect Dragon Eggs", "AutoCollectEgg", false,{ global = true, save = true, stop = true })
		Funcs:CreateToggle(Prehistoric_Menu, "Auto Farm Blaze Ember", "AutoQuestBlaze", false,{ global = true, save = true, stop = true })
		Funcs:CreateDropdown(Prehistoric_Menu, "Select Gun", "SelectGunBlaze", 1, { "Skull Guitar", "Bazooka" },{ global = true })
		Funcs:CreateToggle(Prehistoric_Menu, "Use Shoot Gun for tree quest", "ShootGunBlaze", false,{ global = true, save = true })
		Prehistoric_Menu:addButton("Teleport to Dragon Hunter", Actions.TPDragonHunter or function() end)
		Prehistoric_Menu:addButton("Teleport to Dragon Wizard", Actions.TPDragonWizard or function() end)
		Funcs:CreateToggle(Prehistoric_Menu, "Auto Upgrade Dragon Talon", "AutoUpgradeDragonTalon", false,{ callback = Actions.ToggleUpgradeDragonTalon })
		Prehistoric_Menu:addButton("Craft Volcanic Magnet",function() Actions.CraftPrehistoricItem("Volcanic Magnet") end)
		Prehistoric_Menu:addButton("Craft Dragonheart", function() Actions.CraftPrehistoricItem("Dragonheart") end)
		Prehistoric_Menu:addButton("Craft Dragonstorm", function() Actions.CraftPrehistoricItem("Dragonstorm") end)
		Prehistoric_Menu:addButton("Craft Dino Hood", function() Actions.CraftPrehistoricItem("DinoHood") end)
		Prehistoric_Menu:addButton("Craft T-Rex Skull", function() Actions.CraftPrehistoricItem("TRexSkull") end)

		local Draco_Menu = Dragon_Right:addMenu("Draco Race")
		local AutoTrialDracoToggle = Funcs:CreateToggle(Draco_Menu, "Teleport to Draco Trial", "AutoTrialDracoTP", false,{ global = true, stop = true })
		Module._AutoTrialDracoToggle = AutoTrialDracoToggle
		Draco_Menu:addButton("Change to Draco Race", Actions.ChangeDracoRace or function() end)
		Funcs:CreateToggle(Draco_Menu, "Auto Draco Race V2 ", "AutoCollectFireFlowers", false,{ global = true, stop = true })
		Funcs:CreateToggle(Draco_Menu, "Auto Complete Draco Trial", "AutoCompleteDracoTrial", false,{ locked = true, global = true, stop = true })

		local Raid_Left = Tab.Raid:addSection()
		local Raid_Menu = Raid_Left:addMenu("Raid Menu")
		Funcs:CreateDropdown(Raid_Menu, "Raid Chip", "SelectRaid", 1, Data.Raids_Chip or {}, { global = true })
		Funcs:CreateToggle(Raid_Menu, "Auto Buy Chip", "AutoBuyChip", false, { global = true, save = true })
		local AutoRaidToggle = Funcs:CreateToggle(Raid_Menu, "Auto Complete Raid", "AutoRaidFull", false,{ global = true, stop = true })
		Module._AutoRaidToggle = AutoRaidToggle
		Funcs:CreateToggle(Raid_Menu, "Instant Kill Islands 4-5 ", "InstantKillLateIslands", false,{ locked = true, global = true })
		Funcs:CreateToggle(Raid_Menu, "Auto Unstore Below 1m Fruit", "AutoUnstoreBelowFruit", false,{ global = true, save = true, description = "this will ignore fruit skins" })
		Funcs:CreateToggle(Raid_Menu, "Auto Awaken", "AutoAwaken", false, { global = true, save = true })
		Funcs:CreateSlider(Raid_Menu, "Frags Cap", "FragsCap", 1000, 1000000, 1000, { global = true })
		Funcs:CreateToggle(Raid_Menu, "Auto stop raid when fragments reach cap", "Autostopraid", false,{ global = true, save = true })

		local Dungeon_Menu = Raid_Left:addMenu("Dungeon Menu")
		Funcs:CreateToggle(Dungeon_Menu, "Auto Unlock Difficulties", "AutoUnlockDifficulties", false,
			{
				global = true,
				save = true,
				description = "Automatically unlocks Hard and Challenge difficulties using Simulation Data"
			})
		Funcs:CreateToggle(Dungeon_Menu, "Auto Complete Dungeon", "AutoDungeonFull", false,{ global = true, stop = true })
		Funcs:CreateToggle(Dungeon_Menu, "Auto Destroy Shrines and Vents", "AutoDungeonShrine", false,{ global = true, stop = true })
		Funcs:CreateDropdown(Dungeon_Menu, "Select Cards", "CardsSelection", 1, Data.DungeonCards or {},{ global = true }, true)
		Funcs:CreateToggle(Dungeon_Menu, "Auto Select Cards", "AutoCardsDungeon", false, { global = true })
		Dungeon_Menu:addButton("Unlock Next Difficulty", Actions.UnlockDungeonDifficulty or function() end)
		Dungeon_Menu:addButton("Teleport to Dungeon Map", Actions.TPDungeonHub or function() end)
		Dungeon_Menu:addButton("Return to Previous Sea", Actions.TPDungeonBack or function() end)

		local Law_Menu = Raid_Left:addMenu("Law Menu")
		Funcs:CreateToggle(Law_Menu, "Start Law Raid Farm", "AutoLawRaid", false,{ global = true, stop = true, save = true })

		task.wait(0.02)
		local Raid_Right = Tab.Raid:addSection()
		local Fruit_Menu = Raid_Right:addMenu("Fruit Menu")
		Fruit_Menu:addButton("Open Normal Shop", Actions.OpenNormalFruitShop or function() end)
		Fruit_Menu:addButton("Open Advanced Shop", Actions.OpenAdvFruitShop or function() end)
		Funcs:CreateToggle(Fruit_Menu, "Auto Roll Fruit", "Random_Auto", false, { global = true, save = true })
		Funcs:CreateToggle(Fruit_Menu, "Auto Store Fruit", "AutoStoreFruit", false, { global = true, save = true })
		local FruitInfo = Fruit_Menu:addLabel("Fruit Spawn Status", "Scanning for fruit...")
		_spawn(function()
			while task.wait(1.5) do
				if Actions.GetFruitSpawnStatus then
					FruitInfo:RefreshDesc(Actions.GetFruitSpawnStatus())
				end
			end
		end)
		Funcs:CreateToggle(Fruit_Menu, "Teleport to Fruit", "Tweenfruit", false,{ global = true, save = true, stop = true })
		Funcs:CreateToggle(Fruit_Menu, "Bring Fruit", "BringFruit", false, { global = true, save = true })
		Funcs:CreateToggle(Fruit_Menu, "Hop If No Fruit In Server", "HopIfNoFruit", false, { global = true, save = true })
		Funcs:CreateToggle(Fruit_Menu, "Fruit Notification", "FruitCheck", false, { global = true, save = true })
		Fruit_Menu:addButton("Teleport To Advanced Fruit Dealer", Actions.TPAdvFruitDealer or function() end)

		local Trinket_Menu = Raid_Right:addMenu("Trinkets & Refiner")
		Trinket_Menu:addButton("Buy Trinket", Actions.BuyTrinket or function() end)
		Funcs:CreateToggle(Trinket_Menu, "Auto Buy Trinkets", "AutoBuyTrinkets", false,{ global = true, save = true, description = "Automatically buys trinkets when fragments/currency available" })
		Trinket_Menu:addButton("Fuse / Merge 3 Trinkets", Actions.FuseTrinkets or function() end)
		Funcs:CreateToggle(Trinket_Menu, "Auto Fuse / Merge Trinkets", "AutoFuseTrinkets", false,{ global = true, save = true, description = "Automatically merges 3 matching trinkets to upgrade grade" })
		Trinket_Menu:addButton("Reforge / Refine Trinket", Actions.RefineTrinket or function() end)
		Funcs:CreateToggle(Trinket_Menu, "Auto Refine Trinket", "AutoRefineTrinkets", false,{ global = true, save = true, description = "Automatically rerolls/refines trinket stats" })
		Trinket_Menu:addButton("Open Trinket Merge GUI", Actions.OpenTrinketMergeGUI or function() end)
		Trinket_Menu:addButton("Open Trinket Refiner GUI", Actions.OpenTrinketRefineGUI or function() end)
		Trinket_Menu:addButton("Open Trinket Scrap / Trash GUI", Actions.OpenTrinketScrapGUI or function() end)
		Funcs:CreateToggle(Trinket_Menu, "Auto Scrap Junk Trinkets", "AutoScrapTrinkets", false,{ global = true, save = true, description = "Automatically scraps surplus trinkets for simulation data" })
		local Trial_Left = Tab.Trial:addSection()
		local Trial = Trial_Left:addMenu("Trials")
		if Actions.InitTempleOfTime then Actions.InitTempleOfTime() end
		Trial:addButton("Go to Race Door", Actions.TPRaceDoor or function() end)

		local RACES = {
			"Last Resort", "Agility", "Water Body",
			"Heavenly Blood", "Heightened Senses",
			"Energy Core", "Primordial Reign"
		}

		Funcs:CreateToggle(Trial, "Auto (Activate) Race", "AutoActiveRacenear", false,{ global = true, description = "instantly activates the race the moment 2+ accounts are ready there" })

		_spawn(function()
			local lastActivate = 0
			while task.wait() do
				pcall(function()
					if Settings.AutoActiveRacenear and (tick() - lastActivate > 1) then
						local Count = 0
						local Temple = (Map and Map:FindFirstChild("Temple of Time")) or (Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Temple of Time"))
						if not Temple and Actions and Actions.InitTempleOfTime then
							Actions.InitTempleOfTime()
							Temple = (Map and Map:FindFirstChild("Temple of Time")) or (Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Temple of Time"))
						end
						if Temple then
							local Characters = Workspace.Characters:GetChildren()
							for _, plr in ipairs(Players:GetPlayers()) do
								if plr ~= lp and plr:FindFirstChild("Data") and plr.Data:FindFirstChild("Race") then
									local Corridor = Temple:FindFirstChild(plr.Data.Race.Value .. "Corridor")
									if Corridor then
										local Door = Corridor:FindFirstChild("Door") and Corridor.Door:FindFirstChild("Door") and Corridor.Door.Door:FindFirstChild("RightDoor") and (Corridor.Door.Door.RightDoor:FindFirstChild("Union") or Corridor.Door.Door.RightDoor:FindFirstChildWhichIsA("BasePart"))
										if not Door and Corridor:FindFirstChild("Door") then
											Door = Corridor.Door:FindFirstChildWhichIsA("BasePart", true)
										end
										if Door then
											for _, x in ipairs(Characters) do
												if x.Name == plr.Name then
													local RootPart = x:FindFirstChild("HumanoidRootPart")
													local HasAbility = false
													if RootPart then
														for _, race in ipairs(RACES) do
															if RootPart:FindFirstChild(race) or x:FindFirstChild(race) then
																HasAbility = true; break
															end
														end
													end
													if HasAbility and (RootPart.Position - Door.Position).Magnitude <= 50 then
														Count = Count + 1
													end
													break
												end
											end
										end
									end
								end
							end
						end
						if Count >= 2 then
							lastActivate = tick()
							ReplicatedStorage.Remotes.CommE:FireServer("ActivateAbility")
						end
					end
				end)
			end
		end)
		Funcs:CreateToggle(Trial, "Auto Complete Trials", "AutoFinishTrial", false, { global = true, stop = true })
		Funcs:CreateToggle(Trial, "Kill Players after Trial", "AutoKillPlayerinTrial", false,{ global = true, stop = true })
		Trial:addButton("Reset Character", Actions.ResetCharHead or function() end)
		Funcs:CreateToggle(Trial, "Auto Choose Gear", "AutoChooseGear", false,
			{
				global = true,
				stop = true,
				description = "Automatically selects and places your gear in the Ancient Clock upon winning the trial"
			})
		Funcs:CreateDropdown(Trial, "Train Method", "TrainMethod", "Bones", Data.TrainMethods or { "Bones", "Cakes" },{ global = true })
		Funcs:CreateToggle(Trial, "Start Auto Train", "AutoTrainGear", false, { global = true, stop = true })
		Funcs:CreateToggle(Trial, "Auto Pull Lever (Fully)", "AutoFullyPullLever", false,{ locked = true, global = true, save = true, stop = true })
		Funcs:CreateToggle(Trial, "Teleport To Blue Gear", "TweenMGear", false, { global = true })

		local Tp = Trial_Left:addMenu("Area")
		Tp:addButton("Teleport to Top of Great Tree", function() Actions.TPTrialArea("GreatTree") end)
		Tp:addButton("Teleport to Temple of Time", function() Actions.TPTrialArea("TempleOfTime") end)
		Tp:addButton("Teleport to Ancient One", function() Actions.TPTrialArea("AncientOne") end)
		Tp:addButton("Teleport to Lever Pull", function() Actions.TPTrialArea("LeverPull") end)
		Tp:addButton("Teleport to Safe Zone", function() Actions.TPTrialArea("SafeZone") end)
		Tp:addButton("Teleport back to Pvp Zone", function() Actions.TPTrialArea("PvpZone") end)
		Tp:addButton("Teleport to Clock", function() Actions.TPTrialArea("Clock") end)

		local Trial_Right = Tab.Trial:addSection()
		local MTrial = Trial_Right:addMenu("Misc Trial")
		Funcs:CreateToggle(MTrial, "Auto Upgrade Gear", "BuyGear", false, { global = true })
		Funcs:CreateToggle(MTrial, "Auto Activate V3", "AutoAgility", false, { global = true, save = true })
		Funcs:CreateToggle(MTrial, "Auto Activate V4", "AutoActiveRaceV4", false, { global = true, save = true })
		Funcs:CreateToggle(MTrial, "Auto Look Moon", "AutoLookMoon", false, { global = true })

		local Upgrades = Trial_Right:addMenu("Upgrades")
		Funcs:CreateToggle(Upgrades, "Auto Race Evolve V2", "AutoStartRaceV2", false, { global = true, stop = true })
		Funcs:CreateToggle(Upgrades, "Auto Race Evolve V3", "AutoStartRaceV3", false, { global = true, stop = true })

		local raceobt = Trial_Right:addMenu("Race Obtainment")
		Funcs:CreateToggle(raceobt, "Auto Get Ghoul Race [Fully]", "AutoGetGhoulRace", false,{ global = true, stop = true })
		Funcs:CreateToggle(raceobt, "Auto Get Cyborg Race [Fully]", "AutoGetCyborgRace", false,{ global = true, stop = true })

		local Travel_Left = Tab.Travel:addSection()
		local World = Travel_Left:addMenu("World Travel")
		World:addButton("Teleport to World 1", function() CommF_:InvokeServer("TravelMain") end)
		World:addButton("Teleport to World 2", function() CommF_:InvokeServer("TravelDressrosa") end)
		World:addButton("Teleport to World 3", function() CommF_:InvokeServer("TravelZou") end)

		local Island = Travel_Left:addMenu("Island Travel")
		Module._ActiveIslands = Data.ActiveIslands or {}
		Funcs:CreateDropdown(Island, "Select Island", "TeleportIslandSelect", "walang kayo sorry", Data.IslandsList or {},{ global = true })
		local TravelToggle = Funcs:CreateToggle(Island, "Start Traveling", "TeleportToIsland", false,{ global = true, stop = true })
		Module._TravelToggle = TravelToggle

		local NPCT = Travel_Left:addMenu("NPC Travel")
		Funcs:CreateDropdown(NPCT, "Select Npc", "NpcTween", 1, Data.NPCList or {}, { global = true })
		Funcs:CreateToggle(NPCT, "Start Traveling", "TPtoNPC", false, { global = true, stop = true })

		local Travel_Right = Tab.Travel:addSection()
		local Server = Travel_Right:addMenu("Server Travel")
		Funcs:CreateTextbox(Server, "JobID [" .. game.PlaceId .. "]", "JobID",{ save = false, callback = Actions.TeleportJobID })
		Funcs:CreateTextbox(Server, "Quantum Premium [" .. game.PlaceId .. "]", "QuantumPremium",{ save = false, callback = Actions.TeleportQuantumPremium })
		Server:addButton("Copy Current Job ID", function() setclipboard(tostring(game.JobId)) end)

		local MServer = Travel_Right:addMenu("Misc Travel")
		MServer:addButton("Rejoin Server", Actions.RejoinServer or function() end)
		MServer:addButton("Server Hop, Random Server", Actions.ServerHop or function() end)

		local QJoiner = Travel_Right:addMenu("Quantum Joiner")
		QJoiner:addButton("Join Full Moon Server", function() Actions.JoinAPI("FullMoon") end)
		QJoiner:addButton("Join Near Full Moon Server", function() Actions.JoinAPI("NearFullMoon") end)
		QJoiner:addButton("Join Mirage Island Server", function() Actions.JoinAPI("mirage") end)
		QJoiner:addButton("Join Elite Hunter Server", function() Actions.JoinAPI("elites") end)
		QJoiner:addButton("Join Kitsune Island Server", function() Actions.JoinAPI("kitsune") end)
		QJoiner:addButton("Join Prehistoric Island Server", function() Actions.JoinAPI("prehistoric") end)
		QJoiner:addButton("Join Factory Raid Server", function() Actions.JoinAPI("factory") end)
		QJoiner:addButton("Join 4 Hours Server", function() Actions.JoinAPI("fourhours") end)
		QJoiner:addButton("Join Castle Raid Server", function() Actions.JoinAPI("pirate") end)
		Funcs:CreateDropdown(QJoiner, "Select Legendary Sword", "SelectLegendarySword", 1,Data.LegendarySwordNames or { "Shizu", "Oroshi", "Saishi" }, { global = true })
		QJoiner:addButton("Join Legendary Sword Server", function() Actions.JoinAPI("legendarysword") end)
		QJoiner:addButton("Join Fruit Server", function() Actions.JoinAPI("fruit") end)
		Funcs:CreateDropdown(QJoiner, "Select Boss", "SelectBosstoHop", 1, Data.BossHopNames or {}, { global = true })
		QJoiner:addButton("Join Raid Boss Server", Actions.JoinRaidBossServer or function() end)

		local AFKQJoiner = Travel_Right:addMenu("AFK Quantum Joiner")
		Funcs:CreateSlider(AFKQJoiner, "Hop Delay (s)", "HopDelay", 1, 60, 10, { global = true, save = true })
		Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Castle Raid", "AutoAfkJoinCastleRaid", false,{ locked = true, save = true, global = true })
		Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Factory Raid", "AutoAfkJoinFactoryRaid", false,{ locked = true, global = true, save = true })
		Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Boss Raid", "AutoAfkJoinBossRaid", false,{ locked = true, global = true, save = true })
		Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Elite Hunter", "AutoAfkJoinEliteHunter", false,{ locked = true, global = true, save = true })
		Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Fruit", "AutoAfkJoinFruit", false,{ locked = true, global = true, save = true })
		Funcs:CreateToggle(AFKQJoiner, "Stop Hop If Chalice / Fist", "StopHopEliteIfChalice", true,{ global = true, save = true })

		local Shop_Left = Tab.Shop:addSection()
		local Selection = Shop_Left:addMenu("Selection Shop")
		Funcs:CreateDropdown(Selection, "Select Melee", "SelectMelee", 1, Data.MeleeNames or {}, { global = true })
		Funcs:CreateToggle(Selection, "Auto Buy Melee", "AutoBuyMelee", false, { global = true, stop = true })
		Funcs:CreateDropdown(Selection, "Abilities", "BuyAbility", "Geppo", Data.AbilityNames or {}, { global = true })
		Selection:addButton("Buy Ability",function() if Settings.BuyAbility and Actions.BuyItem then Actions.BuyItem(Settings.BuyAbility, "Ability") end end)
		Funcs:CreateDropdown(Selection, "Gun list", "GunSelect", "Slingshot", Data.GunNames or {}, { global = true })
		Selection:addButton("Buy Gun",function() if Settings.GunSelect and Actions.BuyItem then Actions.BuyItem(Settings.GunSelect, "Gun") end end)
		Funcs:CreateDropdown(Selection, "Accessories", "BuyAccessories", 1, Data.AccessoryNames or {}, { global = true })
		Selection:addButton("Buy Accessory",
			function()
				if Settings.BuyAccessories and Actions.BuyItem then
					Actions.BuyItem(Settings.BuyAccessories,"Accessory")
				end
			end)

local ItemShop = Shop_Left:addMenu("Item Shop")
Funcs:CreateToggle(ItemShop, "Buy Haki Color", "AutoBuyEnchancementColor", false, { global = true, save = true })
Funcs:CreateToggle(ItemShop, "Buy Legendary Sword", "BuyLegendSword", false, { global = true, save = true })
Funcs:CreateToggle(ItemShop, "Buy True Triple Katana", "BuyTTK", false, { global = true, save = true })

local Shop_Right = Tab.Shop:addSection()
local FruitDealerShop = Shop_Right:addMenu("Normal Fruit Dealer")
Funcs:CreateDropdown(FruitDealerShop, "Select Fruit to Buy", "SelectFruitDealerFruit", "Buddha-Buddha",Data.DealerFruitList or {}, { global = true, save = true })
Funcs:CreateToggle(FruitDealerShop, "Auto Buy Fruit (Normal Dealer)", "AutoBuyFruitDealer", false,{ global = true, save = true })
FruitDealerShop:addButton("Buy Selected Fruit", Actions.BuySelectedFruit or function() end)

local RaceShop = Shop_Right:addMenu("Race Shop")
RaceShop:addButton("Cyborg Race", Actions.BuyCyborgRace or function() end)
RaceShop:addButton("Ghoul Race", Actions.BuyGhoulRace or function() end)

local FragShop = Shop_Right:addMenu("Fragment Shop")
FragShop:addButton("Reroll Race",function() if Actions.BuyItem then Actions.BuyItem("Race Rerol", "Frags") end end)
FragShop:addButton("Reset Player Stats",function() if Actions.BuyItem then Actions.BuyItem("Reset Stats", "Frags") end end)

local ScrollShop = Shop_Right:addMenu("Scroll Crafting & Trade")
Funcs:CreateDropdown(ScrollShop, "Select Scroll", "SelectScrollType", "Common Scroll",{ "Common Scroll", "Rare Scroll", "Legendary Scroll", "Mythical Scroll" }, { global = true, save = true })
Funcs:CreateSlider(ScrollShop, "Craft Amount", "ScrollCraftAmount", 1, 10, 1, { global = true })
ScrollShop:addButton("Craft Selected Scroll", Actions.CraftScroll or function() end)
Funcs:CreateToggle(ScrollShop, "Auto Craft Selected Scroll", "AutoCraftScrolls", false,{ global = true, save = true, description = "Automatically crafts scrolls when you have sufficient materials" })

local Misc_Left = Tab.Misc:addSection()
local TeamSelection = Misc_Left:addMenu("Team Selection")
TeamSelection:addButton("Join Marines Team", function() CommF_:InvokeServer("SetTeam", "Marines") end)
TeamSelection:addButton("Join Pirates Team", function() CommF_:InvokeServer("SetTeam", "Pirates") end)

local OpenGuis = Misc_Left:addMenu("Menu Openings")
OpenGuis:addButton("Open Title Names", Actions.OpenTitleNames or function() end)
OpenGuis:addButton("Open Awakenings", Actions.OpenAwakenings or function() end)

local Misc_Right = Tab.Misc:addSection()
local Client_Menu = Misc_Right:addMenu("Players Clients")
Funcs:CreateToggle(Client_Menu, "Remove Observation Effect", "RemoveObservationEffect", false,{ global = true, save = true })
Funcs:CreateSlider(Client_Menu, "Walk Speed", "WalkSpeed", 50, 500, 50, { callback = Actions.SetWalkSpeed })
Funcs:CreateSlider(Client_Menu, "Jump Power", "JumpPower", 50, 500, 50, { callback = Actions.SetJumpPower })
Funcs:CreateToggle(Client_Menu, "X-ray Vision", "XrayVision", false, { callback = Actions.ToggleXray })
Funcs:CreateToggle(Client_Menu, "Infinite Zoom", "InfiniteZoom", false, { callback = Actions.ToggleInfiniteZoom })
Funcs:CreateToggle(Client_Menu, "White Screen", "White_Screen", false, { callback = Actions.ToggleWhiteScreen })
Funcs:CreateToggle(Client_Menu, "Black Screen", "BlackScreen", false, { callback = Actions.ToggleBlackScreen })
Client_Menu:addButton("Redeem all Codes", Actions.RedeemAllCodes or function() end)
Funcs:CreateToggle(Client_Menu, "Remove Fog", "NoFog", false, { global = true, save = true })
Client_Menu:addButton("Force FPS BOOST", Actions.ForceFPSBoost or function() end)
Client_Menu:addButton("Developer Console", Actions.OpenDevConsole or function() end)
Client_Menu:addButton("Clean Memory / Free RAM (GC)", Actions.CleanMemory or function() end)
Funcs:CreateToggle(Client_Menu, "Auto Memory Cleaner (60s)", "AutoCleanMemory", true,{ global = true, save = true })
Funcs:CreateToggle(Client_Menu, "Auto Turn On Fast Mode", "AutoFastMode", false,{
	global = true,
	save = true,
	description = "Automatically enables the game's built-in Fast Mode setting to maximize FPS",
	callback = Actions.OnFastModeToggle
})

local Web_Left = Tab.Web:addSection()
local Weboe = Web_Left:addMenu("General Webhook")
Funcs:CreateTextbox(Weboe, "Main Webhook Url", "Webhook", { save = true, global = true })
Funcs:CreateToggle(Weboe, "Enable Send Webhook", "AutoWebhook", false, { global = true, save = true })
Weboe:addButton("Send Test Webhook", Actions.SendTestWebhook or function() end)

local Web_Events = Web_Left:addMenu("World & Fruit Events")
Funcs:CreateToggle(Web_Events, "Send Webhook Prehistoric", "SendWebhookPrehistoric", false,{ global = true, save = true })
Funcs:CreateToggle(Web_Events, "Send Webhook Kitsune", "SendWebhookKitsune", false,{ global = true, save = true })
Funcs:CreateToggle(Web_Events, "Send Webhook Mirage", "SendWebhookMirage", false, { global = true, save = true })
Funcs:CreateToggle(Web_Events, "Send Webhook Rolled Fruit", "SendWebhookRolledFruit", false,{ global = true, save = true })
Funcs:CreateToggle(Web_Events, "Send Webhook Store Fruit", "SendWebhookStoreFruit", false,{ global = true, save = true })

local Web_Right = Tab.Web:addSection()
local Web_DataLog = Web_Right:addMenu("Data Log & Farm Tracker")
Funcs:CreateToggle(Web_DataLog, "Enable Data Log Webhook", "SendWebhookDataLog", false,{ global = true, save = true })
Funcs:CreateTextbox(Web_DataLog, "DataLog Webhook URL (Optional)", "DataLogWebhookUrl",{ save = true, global = true })
Funcs:CreateSlider(Web_DataLog, "Data Log Interval (Minutes)", "DataLogInterval", 1, 60, 5,{ global = true, save = true })
Funcs:CreateToggle(Web_DataLog, "Send on Level Up", "SendWebhookLevelUp", false, { global = true, save = true })
Funcs:CreateToggle(Web_DataLog, "Include Inventory in Data Log", "SendWebhookInventory", true,{ global = true, save = true })
Funcs:CreateToggle(Web_DataLog, "Include Farms All Summary", "SendWebhookFarmsAll", true,{ global = true, save = true })
Web_DataLog:addButton("Send Data Log Now", Actions.SendDataLogNow or function() end)

local Web_Settings = Web_Right:addMenu("Webhook Ping & Settings")
Funcs:CreateTextbox(Web_Settings, "Discord User ID (For Ping)", "WebhookPingId", { save = true, global = true })
Funcs:CreateToggle(Web_Settings, "Ping on Mirage / Kitsune", "WebhookPingOnEvents", false,{ global = true, save = true })
Funcs:CreateToggle(Web_Settings, "Ping on Mythical Fruit", "WebhookPingOnMythical", false,{ global = true, save = true })
end
Module.LoadLoops = function()
	Module.Loops = Module.Loops or {}
	local LoopRegistry = {}
	local function RegisterLoop(Name, Interval, Func: () -> ...any, NoCheck)
		if not Name or type(Func) ~= "function" then return end
		if LoopRegistry[Name] then
			LoopRegistry[Name].Active = false
			if LoopRegistry[Name].Thread then
				task.cancel(LoopRegistry[Name].Thread)
				LoopRegistry[Name].Thread = nil
			end
		end

		local LoopData = {
			Name = Name,
			Interval = Interval or 0,
			Func = Func,
			NoCheck = NoCheck or false,
			Running = false,
			Active = true,
			Stop = function()
				if Settings then Settings[Name] = false end
				if Module.Loops[Name] then Module.Loops[Name].Running = false end
			end
		}
		Module.Loops[Name] = LoopData
		LoopRegistry[Name] = LoopData

		LoopData.Thread = _spawn(function()
			local SleepTime = Interval and Interval > 0 and Interval or 0.03
			while LoopData.Active do
				if LoopData.NoCheck or (Settings and Settings[Name]) then
					LoopData.Running = true
					RunProtected(Name, Func)
					LoopData.Running = false
					task.wait(SleepTime)
				else
					task.wait(0.5)
				end
			end
		end)
	end

	RegisterLoop("ESPPlayer", 0.5, PlayerESP)
	RegisterLoop("ESPIsland", 2, IslandESP)
	RegisterLoop("DevilFruitESP", 1, FruitESP)
	RegisterLoop("ESPChest", 1.5, ChestESP)
	RegisterLoop("ESP_Berries", 1.5, BerryESP)
	RegisterLoop("ESP_RealFruits", 1.5, RealFruitESP)
	RegisterLoop("ESPMyBoat", 1.5, MyBoatESP)
	RegisterLoop("ESPHalloween", 1.5, HalloweenESP)
	RegisterLoop("ESP_CursedSnowman", 1.5, HalloweenCursedSnowmanESP)
	RegisterLoop("ESP_Pumpkins", 1.5, HalloweenPumpkinsESP)
	RegisterLoop("ESP_HalloweenBossesPortal", 1.5, HalloweenBossPortalESP)
	RegisterLoop("AutoFastMode", 3, function()
		if not Performance.FastMode then
			Performance.SetFastMode(true)
		end
	end)
	local chigga = nil
	RegisterLoop("QuantumAttack", 0.5, function()
		pcall(function()
			if not hookfunction then return end
			if Settings.QuantumAttack then
				if not chigga then
					local ok, original = pcall(hookfunction, task.delay, function(time, gg, ...)
						if chigga and type(time) == "number" and time > 0.1 then
							return chigga(0, gg, ...)
						end
						if chigga then
							return chigga(time, gg, ...)
						end
						return task.delay(time, gg, ...)
					end)
					if ok and original then
						chigga = original
					end
					pcall(function()
						local Util = ReplicatedStorage:FindFirstChild("Util")
						local CameraShakerMod = Util and Util:FindFirstChild("CameraShaker")
						if CameraShakerMod then
							local CameraShaker = require(CameraShakerMod)
							if CameraShaker and type(CameraShaker.Stop) == "function" then
								CameraShaker:Stop()
							end
						end
					end)
				end
			else
				if chigga then
					pcall(hookfunction, task.delay, chigga)
					chigga = nil
				end
			end
		end)
	end, true)
	local ServerJoinTick = tick()
	local CastleHopTime = tick()
	local FactoryHopTime = tick()
	local BossHopTime = tick()
	local EliteHopTime = tick()
	local EliteCheckCooldown = 0
	local function CheckNotification(text)
		local notifs = lp.PlayerGui:FindFirstChild("Notifications")
		if not notifs then return false end
		for _, v in ipairs(notifs:GetChildren()) do
			for _, x in ipairs(v:GetChildren()) do
				if x:IsA("TextLabel") and string.find(x.Text, text) then return true end
			end
		end
		return false
	end

	RegisterLoop("AutoAfkJoinBossRaid", 0.4, function()
		if tick() - ServerJoinTick < 2.5 then
			BossHopTime = tick()
		else
			local selectedBoss = Settings.SelectBosstoHop
			if type(selectedBoss) == "number" or not selectedBoss or selectedBoss == "" then
				selectedBoss = BossHopNames[selectedBoss] or BossHopNames[1] or "rip_indra True Form"
			end
			local event = BossMap[selectedBoss] or selectedBoss or "Ripindra"
			if selectedBoss and event then
				local BossAlive = UtilQ:GetConnectMon(selectedBoss)
				if not BossAlive and (selectedBoss == "rip_indra True Form" or selectedBoss == "Ripindra") then
					BossAlive = UtilQ:GetConnectMon("rip_indra") or UtilQ:GetConnectMon("rip_indra True Form")
				end
				if not BossAlive then
					if tick() - BossHopTime >= 3 then
						BossHopTime = tick()
						JoinAPI(event, 0)
					end
				else
					BossHopTime = tick()
				end
			end
		end
	end)

	RegisterLoop("AutoAfkJoinEliteHunter", 0.4, function()
		if not Sea_3 then return end
        if Settings.AutoFarm and (Settings.FarmMode or "Quest") == "Quest" then return end
		if tick() - ServerJoinTick < 2.5 then
			EliteHopTime = tick()
		elseif Settings.StopHopEliteIfChalice and (UtilQ:CheckToolName("God's Chalice") or UtilQ:CheckToolName("Sweet Chalice") or UtilQ:CheckToolName("Fist of Darkness")) then
			Settings.AutoAfkJoinEliteHunter = false
			if Module and Module.Toggles and Module.Toggles["AutoAfkJoinEliteHunter"] and Module.Toggles["AutoAfkJoinEliteHunter"].Update then
				pcall(function() Module.Toggles["AutoAfkJoinEliteHunter"].Update(false) end)
			end
			if Module and Module.SendNotify then
				Module:SendNotify("Elite Hunter", "Chalice / Fist detected! Stopped auto elite hop.", 5)
			end
		else
			local EliteName = GameData:Checkelites()

			if not EliteName and (tick() - EliteCheckCooldown >= 1.5) then
				EliteCheckCooldown = tick()
				pcall(function()
					CommF_:InvokeServer("EliteHunter")
				end)
				task.wait(0.2)
				EliteName = GameData:Checkelites()
			end

			if EliteName then
				EliteHopTime = tick()
				if not VerifyQuest(EliteName) then
					pcall(function() CommF_:InvokeServer("AbandonQuest") end)
					task.wait(0.1)
					pcall(function() CommF_:InvokeServer("EliteHunter") end)
				else
					local EliteMob = UtilQ:GetEnemies(EliteName)
					if EliteMob then
						SubFunc:Attack(EliteMob)
					end
				end
			else
				if tick() - EliteHopTime >= 3 then
					EliteHopTime = tick()
					JoinAPI("elites", 0)
				end
			end
		end
	end)

	RegisterLoop("AutoAfkJoinCastleRaid", 0.4, function()
		if not Sea_3 then return end
		if tick() - ServerJoinTick < 2.5 then
			CastleHopTime = tick()
		elseif GameData:DetectPirateRaid() then
			CastleHopTime = tick()
		elseif CheckNotification("Good job!") or tick() - CastleHopTime >= 10 then
			JoinAPI("pirate", 0)
			CastleHopTime = tick()
		end
	end)

	RegisterLoop("AutoAfkJoinFactoryRaid", 0.4, function()
		if not Sea_2 then return end
		if tick() - ServerJoinTick < 2.5 then
			FactoryHopTime = tick()
		elseif UtilQ:CheckMon("Core") then
			FactoryHopTime = tick()
		elseif CheckNotification("MALffffUNCtion. END") or tick() - FactoryHopTime >= 3 then
			JoinAPI("factory", 0)
			FactoryHopTime = tick()
		end
	end)

	local FruitHopTime = tick()
	RegisterLoop("AutoAfkJoinFruit", 0.4, function()
		if tick() - ServerJoinTick < 2.5 then
			FruitHopTime = tick()
			return
		end

		local FruitTool, FruitHandle
		for _, v in ipairs(Workspace:GetChildren()) do
			if v:IsA("Tool") and (v.ToolTip == "Blox Fruit" or v.Name:find("Fruit") or v:FindFirstChild("Handle")) then
				local handle = v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart")
				if handle then
					FruitTool, FruitHandle = v, handle
					break
				end
			end
		end
		if FruitTool and FruitHandle then
			FruitHopTime = tick()
			if HumanoidRootPart then
				Tween:topos(FruitHandle.CFrame)
				if (HumanoidRootPart.Position - FruitHandle.Position).Magnitude <= 30 then
					firetouchinterest(HumanoidRootPart, FruitHandle, 0);task.wait(0.1)
					firetouchinterest(HumanoidRootPart, FruitHandle, 1)
				end
			end
			local Backpack = lp.Backpack:FindFirstChild(FruitTool.Name) or (lp.Character and lp.Character:FindFirstChild(FruitTool.Name))
			if Backpack then
				local OriginalName = Backpack:GetAttribute("OriginalName") or Backpack.Name
				pcall(function()
					CommF_:InvokeServer("StoreFruit", OriginalName, Backpack)
				end)
			end
		else
			if tick() - FruitHopTime >= 3 then
				FruitHopTime = tick()
				JoinAPI("fruit", 0)
			end
		end
	end)
	local Connections = false
	local lastKnownLevel = PlrLevel and PlrLevel.Value or 0
	RegisterLoop("AutoDataLogWebhook", 5, function()
		if PlrLevel and PlrLevel.Value then
			if PlrLevel.Value > lastKnownLevel then
				local gained = PlrLevel.Value - lastKnownLevel
				lastKnownLevel = PlrLevel.Value
				if Settings.SendWebhookLevelUp and (Settings.AutoWebhook or Settings.SendWebhookDataLog) then
					Webhook:SendDataLog("Level Up Detected!","**New Level Reached:** " .. FormatNumber(PlrLevel.Value) .. " *(+" .. gained .. ")*")
				end
			elseif PlrLevel.Value < lastKnownLevel then
				lastKnownLevel = PlrLevel.Value
			end
		end
		if Settings.SendWebhookDataLog and (Settings.AutoWebhook or (Settings.DataLogWebhookUrl and Settings.DataLogWebhookUrl ~= "")) then
			local intervalSec = math.max(60, (tonumber(Settings.DataLogInterval) or 5) * 60)
			if (tick() - Runtime.LastDataLogTick) >= intervalSec then
				Webhook:SendDataLog("Yellow Hub - Periodic Farm Data Log")
			end
		end
	end, true)
	RegisterLoop("AutoMemoryCleaner", 60, function()
		if Settings.AutoCleanMemory ~= false then
			Performance.CleanMemory()
		end
	end, true)
	RegisterLoop("AutoDebrisLagCleaner", 15, function()
		if Settings.AutoClearDebris ~= false and type(Performance.ClearDebris) == "function" then
			Performance.ClearDebris()
		end
		if Settings.AutoAggressiveGC ~= false then
			Performance.CleanMemory()
		end
	end, true)
	RegisterLoop("RemoveObservationEffect", 0.2, function()
		if not Settings.RemoveObservationEffect then return end
		pcall(function()
			local KenActive = lp:GetAttribute("KenActive")
			if KenActive then
				for _,v in next, Lighting:GetChildren() do
					if v:IsA("BlurEffect") and v.Name == "Blur" then
						v.Enabled = false
					elseif v:IsA("ColorCorrectionEffect") and v.Name == "ColorCorrection" then
						v.Enabled = false
					end
				end
				local CurrentCamera = workspace.CurrentCamera
				if CurrentCamera then
					for _,v in next, CurrentCamera:GetChildren() do
						if v:IsA("BasePart") and v.Name:lower():find("ken") then v.Transparency = 1 end
					end
				end
			end
		end)
	end, true)
	RegisterLoop("AutoWebhook", 1, function()
		if Settings.SendWebhookPrehistoric or Settings.SendWebhookKitsune or Settings.SendWebhookMirage then
			local Islands = {
				["Prehistoric Island"] = Settings.SendWebhookPrehistoric,
				["Kitsune Island"] = Settings.SendWebhookKitsune,
				["Mirage Island"] = Settings.SendWebhookMirage,
			}
			for k, v in next, Islands do
				if v then
					local Island = WorldOrigin.Locations:FindFirstChild(k)
					if Island and not IslandSent[k] then
						IslandSent[k] = true
						PostWebhook(Settings.Webhook, WeeboLogs(k, { Position = Island:GetPivot().Position }))
					elseif not Island then
						IslandSent[k] = false
					end
				end
			end
		end
		if not Connections then
			Connections = true
			CommE.OnClientEvent:Connect(function(action, data, status)
				if action == "ItemChanged" and status == "stored" and data and data.Name then
					if Settings.SendWebhookStoreFruit then
						local Names = {}
						local IRS = ReplicatedStorage:FindFirstChild("ItemReplicationService")
						local IC = ReplicatedStorage:FindFirstChild("ItemConfig")
						if IRS and IC then
							local ok1, ItemReplication = pcall(require, IRS)
							local ok2, ItemConfigMod = pcall(require, IC)
							if ok1 and ok2 and ItemReplication and ItemConfigMod and ItemReplication.KEYS and ItemReplication.KEYS.QUANTITY then
								for _, item in ipairs(ItemReplication:GetItems(ItemReplication.KEYS.QUANTITY)) do
									if item.Value and item.Value > 0 then
										local matched = ItemConfigMod.match(item.ItemId)
										if matched then
											local ok, unwrapped = pcall(matched.unwrap, matched)
											local d = (ok and unwrapped) or matched
											if d and d.Display and d.Display.Category == "Blox Fruit" then
												table.insert(Names, d.Index and d.Index.StorageKey or d.Display.Name)
											end
										end
									end
								end
							end
						end
						PostWebhook(Settings.Webhook, WeeboLogs("Stored Fruit", {
							Extra = "**Fruit:** " .. data.Name,
							Field2 = {name = "Inventory", value = #Names > 0 and table.concat(Names, ", ") or "Empty"}
						}))
					end
				end
			end)
			local SpinGacha = ReplicatedStorage.Modules.Net["RE/SpinGacha"]
			SpinGacha.OnClientEvent:Connect(function(data)
				if data and data.Winners and data.Winners[1] then
					if Settings.SendWebhookRolledFruit then
						local winner = data.Winners[1]
						if winner.ItemType == "Fruit" and winner.DisplayName then
							PostWebhook(Settings.Webhook, WeeboLogs("Rolled Fruit", { Extra = "**Fruit:** " .. winner.DisplayName, }))
						end
					end
				end
			end)
		end
	end)
	local LastServerRefresh = 0
	RegisterLoop("AutoServerRefresh", 3, function()
		if tick() - LastServerRefresh < 3 then return end
		LastServerRefresh = tick()
		if Module._ServerInfo and type(Module._ServerInfo.RefreshDesc) == "function" and type(Module._StatusServer) == "function" then
			pcall(function()
				local Status = Module._StatusServer()
				if Status then
					Module._ServerInfo:RefreshDesc(Status)
				end
			end)
		end
	end, true)
	RegisterLoop("TradeAzureEmber", 0.5, function()
		local Count = UtilQ:CheckInventory("Material", "Azure Ember")
		if Count >= Settings.SetAzureEmber then
			Net:FindFirstChild("RF/KitsuneStatuePray"):InvokeServer()
			CommF_:InvokeServer("KitsuneStatuePray")
		end
	end)
	RegisterLoop("AutoGetAnglerQuest", 2, function()
		pcall(function()
			local JobsRep = ReplicatedStorage:FindFirstChild("JobsReplicated") and require(ReplicatedStorage.JobsReplicated)
			local JobsRF = (not JobsRep and Net3 and Net3:RemoteFunction("JobsRemoteFunction")) or Net:FindFirstChild("RF/JobsRemoteFunction")
			local function InvokeJobs(...)
				if JobsRep and JobsRep.InvokeServer then
					return JobsRep.InvokeServer(...)
				elseif JobsRF then
					return JobsRF:InvokeServer(...)
				end
				return
			end
			InvokeJobs("FishingNPC", "Angler", "CheckQuest")
			local SpeakData = InvokeJobs("FishingNPC", "Angler", "Speak")
			if SpeakData then
				if SpeakData.canAccept then
					InvokeJobs("FishingNPC", "Angler", "AskQuest")
				elseif SpeakData.FailedAnglerQuest then
					CommF_:InvokeServer("AbandonQuest")
				end
			end
		end)
	end)
	RegisterLoop("BringFruit", 0.2, function()
		local Char = lp.Character
		local HRP = Char and (Char:FindFirstChild("HumanoidRootPart") or Char.PrimaryPart)
		if not HRP then return end
		local FoundFruit = false
		for _, Obj in ipairs(Workspace:GetChildren()) do
			local IsFruit = (Obj:IsA("Tool") and (Obj.ToolTip == "Blox Fruit" or Obj.Name:find("Fruit")))
				or (Obj:IsA("Model") and Obj.Name:find("Fruit") and Obj.Name ~= "Fruit1" and not Obj.Name:find("Dealer") and not Obj.Name:find("Shop"))
			if IsFruit then
				local Handle = Obj:FindFirstChild("Handle") or Obj.PrimaryPart or Obj:FindFirstChildWhichIsA("BasePart")
				if Handle then
					FoundFruit = true
					pcall(function()
						Handle.CanCollide = false
						Handle.CFrame = HRP.CFrame
						if Obj:IsA("Model") then
							Obj:PivotTo(HRP.CFrame)
						end
						if firetouchinterest then
							firetouchinterest(HRP, Handle, 0)
							firetouchinterest(HRP, Handle, 1)
						end
					end)
				end
			end
		end
		if not FoundFruit and Settings.HopIfNoFruit then
			ServerHop()
		end
	end)
	RegisterLoop("AutoUseRodSkill", 0.5, function() Net:WaitForChild('RF/JobToolAbilities'):InvokeServer('Z', true) end)
	RegisterLoop("FruitCheck", 1, function()
		for _, v in next, Workspace:GetChildren() do
			if v:IsA("Model") and string.find(v.Name, "Fruit") and not string.find(v.Name, "Fruit1") then
				local FruitName = v.Name
				if FruitName == "Fruit" then
					FruitName = "Spawned Unknown Fruit"
				end
				Module:SendNotify("Blox Fruit Spawned", "" .. FruitName .. " has spawned in the map!", 15)
			end
		end
	end)
	RegisterLoop("AutoAwaken", 0.5, function()
		CommF_:InvokeServer("Awakener", "Check")
		CommF_:InvokeServer("Awakener", "Awaken")
	end)
	local LastDealerBuyAttempt = 0
	RegisterLoop("AutoBuyFruitDealer", 5, function()
		if not Settings.AutoBuyFruitDealer or not Settings.SelectFruitDealerFruit then return end
		if tick() - LastDealerBuyAttempt < 10 then return end
		local TargetFruit = Settings.SelectFruitDealerFruit
		if not TargetFruit or TargetFruit == "" then return end

		local Success, GetFruits = pcall(function() return CommF_:InvokeServer("GetFruits") end)
		if Success and typeof(GetFruits) == "table" then
			for _,v in next, GetFruits do
				if v and (v.Name == TargetFruit or v.Name:match("^(.-)%-") == TargetFruit:match("^(.-)%-")) then
					if v.OnSale == true then
						local PlayerMoneyVal = PlrMoney and PlrMoney.Value or 0
						local FruitPrice = tonumber(v.Price) or 0
						if PlayerMoneyVal >= FruitPrice then
							LastDealerBuyAttempt = tick()
							local PurchaseRawFruit = pcall(function() return CommF_:InvokeServer("PurchaseRawFruit", v.Name, false) end)
							if PurchaseRawFruit then
								Module:SendNotify("Fruit Dealer", "Auto-bought " .. v.Name .. " for $" .. FormatNumber(FruitPrice) .. "!", 6)
								if Settings.SendWebhookStoreFruit or Settings.AutoWebhook then
									local targetUrl = (Settings.DataLogWebhookUrl and Settings.DataLogWebhookUrl ~= "") and Settings.DataLogWebhookUrl or Settings.Webhook
									if targetUrl and targetUrl ~= "" then
										PostWebhook(targetUrl, WeeboLogs("Fruit Dealer Purchase", {
											Extra = "**Auto Purchased Fruit:** " .. v.Name .. " ($" .. FormatNumber(FruitPrice) .. ")",
											Field2 = {name = "Beli Remaining", value = "$" .. FormatNumber((PlrMoney and PlrMoney.Value or 0) - FruitPrice)}
										}))
									end
								end
							end
						end
					end
					break
				end
			end
		end
	end, true)
	local LastScrollCraftAttempt = 0
	RegisterLoop("AutoCraftScrolls", 5, function()
		if not Settings.AutoCraftScrolls then return end
		if tick() - LastScrollCraftAttempt < 5 then return end
		LastScrollCraftAttempt = tick()
		local scrollType = Settings.SelectScrollType or "Common Scroll"
		local recipes = {["Common Scroll"] = "CommonScroll",["Rare Scroll"] = "RareScroll",["Legendary Scroll"] = "LegendaryScroll",["Mythical Scroll"] = "MythicalScroll"}
		local RecipeKey = recipes[scrollType] or "CommonScroll"
		local amount = tonumber(Settings.ScrollCraftAmount) or 1
		pcall(function() Net3:RemoteFunction("Craft"):InvokeServer(RecipeKey, amount) end)
	end, true)
	RegisterLoop("AutoActivateObservationHaki", 0.5, function() Remotes.CommE:FireServer("Ken", true) end)
	RegisterLoop("AutoSellFish", 0.5, function()
		pcall(function()
			local JobsRep = ReplicatedStorage:FindFirstChild("JobsReplicated") and require(ReplicatedStorage.JobsReplicated)
			if JobsRep and JobsRep.InvokeServer then
				JobsRep.InvokeServer("FishingNPC", "SellFish")
			elseif Net3 then
				Net3:RemoteFunction("JobsRemoteFunction"):InvokeServer("FishingNPC", "SellFish")
			end
		end)
	end)
	RegisterLoop("AutoOpenChest", 0.3, function()
		local chest
		if lp.Backpack then
			for _, v in ipairs(lp.Backpack:GetChildren()) do
				if v:IsA("Tool") and string.find(v.Name, "Chest") and v:FindFirstChild("RemoteEvent") then
					chest = v
					break
				end
			end
		end
		if not chest and lp.Character then
			for _, v in ipairs(lp.Character:GetChildren()) do
				if v:IsA("Tool") and string.find(v.Name, "Chest") and v:FindFirstChild("RemoteEvent") then
					chest = v
					break
				end
			end
		end
		if chest and chest:FindFirstChild("RemoteEvent") then
			chest.RemoteEvent:FireServer("Visual")
			task.wait(0.1)
			chest.RemoteEvent:FireServer("Open")
		end
	end)
	RegisterLoop("AutoAgility", 0.5, function() ReplicatedStorage.Remotes.CommE:FireServer("ActivateAbility") end)
	RegisterLoop("AutoActiveRaceV4", 0.5, function()
		if lp.Character and lp.Character:FindFirstChild("RaceEnergy") and lp.Character:FindFirstChild("RaceTransformed") then
			if lp.Character.RaceEnergy.Value >= 1 and not lp.Character.RaceTransformed.Value then
				lp.Backpack.Awakening.RemoteFunction:InvokeServer({ [1] = true })
			end
		end
	end)
	RegisterLoop("AutoLookMoon", 0.2, function()
		Workspace.CurrentCamera.CFrame = CFrame.lookAt(Workspace.CurrentCamera.CFrame.p,
			Workspace.CurrentCamera.CFrame.p + Lighting:GetMoonDirection() * 100)
	end)
	RegisterLoop("ManualIncreaseBoatSpeed", 0.2, function()
		if lp.Character and lp.Character:FindFirstChild("Humanoid") and lp.Character.Humanoid.Sit then
			local Seat = lp.Character.Humanoid.SeatPart
			if Seat and Seat:IsA("VehicleSeat") then
				Seat.MaxSpeed = tonumber(Settings.ManualBoatSpeed) or 150
				Seat.Torque = 0.2
				Seat.TurnSpeed = 5
			else
				for _, Boat in next, Boats:GetChildren() do
					local BoatSeat = Boat:FindFirstChildWhichIsA("VehicleSeat") or Boat:FindFirstChild("VehicleSeat")
					if BoatSeat then
						BoatSeat.MaxSpeed = tonumber(Settings.ManualBoatSpeed) or 150
						BoatSeat.Torque = 0.2
						BoatSeat.TurnSpeed = 5
					end
				end
			end
		end
	end)
	RegisterLoop("BuyGear", 0.5, function() CommF_:InvokeServer("UpgradeRace", "Buy") end)
	RegisterLoop("AutoBuyEnchancementColor", 0.5, function()
		CommF_:InvokeServer("ColorsDealer", "1")
		CommF_:InvokeServer("ColorsDealer", "2")
	end)
	RegisterLoop("BuyTTK", 0.5, function() CommF_:InvokeServer("MysteriousMan", "2") end)
	RegisterLoop("BuyLegendSword", 0.5, function()
		CommF_:InvokeServer("LegendarySwordDealer", "1")
		CommF_:InvokeServer("LegendarySwordDealer", "2")
	end)
	RegisterLoop("Random_Auto", 2, function()
		local GachaNetworkRF = Net3:RemoteFunction("GachaNetworkRF")
		local Check = GachaNetworkRF:InvokeServer({ Context = "Check", BoxName = "ZiolesGacha" })
		if Check and Check.RequirementsMet then
			GachaNetworkRF:InvokeServer({ Context = "Purchase", BoxName = "ZiolesGacha" })
			if Module and Module.SendNotify then
				Module:SendNotify("Random Fruit", "Successfully purchased!", 5)
			end
			task.wait(0.5)
			pcall(function()
				require(ReplicatedStorage.Controllers.UI.Spinner).Close()
			end)
		end
	end)
	RegisterLoop("AutoRollSpookyGacha", 2, function()
		local rolled = false
		pcall(function()
			local GachaNetworkRF = Net3 and Net3:RemoteFunction("GachaNetworkRF")
			if GachaNetworkRF then
				for _, boxName in ipairs({ "Halloween26Gacha", "HalloweenGacha26", "HalloweenGacha25" }) do
					local Check = GachaNetworkRF:InvokeServer({ Context = "Check", BoxName = boxName })
					if Check and Check.RequirementsMet then
						GachaNetworkRF:InvokeServer({ Context = "Purchase", BoxName = boxName })
						rolled = true
						if Module and Module.SendNotify then
							Module:SendNotify("Spooky Gacha", "Rolled Spooky Gacha (" .. boxName .. ")!", 5)
						end
						task.wait(0.5)
						pcall(function()
							require(ReplicatedStorage.Controllers.UI.Spinner).Close()
						end)
						break
					end
				end
			end
		end)
		if not rolled then
			pcall(function()
				for _, gachaArg in ipairs({ "HalloweenGacha26", "HalloweenGacha25" }) do
					local res = CommF_:InvokeServer("Cousin", gachaArg)
					if res ~= nil then
						pcall(function()
							require(ReplicatedStorage.Controllers.UI.Spinner).Close()
						end)
						break
					end
				end
			end)
		end
	end)
	local FailedFruitStore = {}
	RegisterLoop("AutoStoreFruit", 1, function()
		local Paths = { lp.Backpack, lp.Character, Workspace.Characters:FindFirstChild(lp.Name) }
		for _, x in ipairs(Paths) do
			if x then
				for _, v in ipairs(x:GetChildren()) do
					if v:IsA("Tool") and string.find(v.Name, "Fruit") then
						local OriginalName = v:GetAttribute("OriginalName") or v.Name:match("^(.-)%-") or v.Name
						local lastFail = FailedFruitStore[OriginalName] or 0
						if (tick() - lastFail) > 45 then
							local res = CommF_:InvokeServer("StoreFruit", OriginalName, v);task.wait(0.3)
							if not v:IsDescendantOf(game) or v.Parent == nil or res == true then
								FailedFruitStore[OriginalName] = nil
								if Settings.SendWebhookStoreFruit then
									local targetUrl = Settings.Webhook
									if targetUrl and targetUrl ~= "" then
										local Names = {}
										pcall(function()
											local allItems = Net3:RemoteFunction("GetAllItemValues"):InvokeServer()
											if allItems and typeof(allItems) == "table" then
												for _, v in next, allItems do
													if v.Key == "IsOwned" and v.Value == true then
														local MatchSuccess, match = pcall(function()
															return ItemConfig.match(v.ItemId)
														end)
														if MatchSuccess and match and match.isOk and match:isOk() then
															local data = match:unwrap()
															if data and data.Index and data.Index.DebugLabel then
																local label = tostring(data.Index.DebugLabel)
																if label:find("PhysicalMoveset") or label:find("Fruit") then
																	local clean = label:match("^(.-)%s*%[") or label
																	local fName = clean:match("^(.-)%-") or clean
																	table.insert(Names, fName)
																end
															end
														end
													end
												end
											end
										end)
										PostWebhook(targetUrl, WeeboLogs("Stored Fruit", {
											Extra = "**Stored Fruit:** " .. OriginalName,
											Field2 = { name = "Storage Count", value = tostring(#Names) .. " Fruits Stored" }
										}))
									end
								end
							else
								FailedFruitStore[OriginalName] = tick()
							end
						end
					end
				end
			end
		end
	end)
	RegisterLoop("Auto_Random_Surprise", 2, function()
		local Bones = UtilQ:CheckInventory("Material", "Bones")
		if Bones >= 50 then
			CommF_:InvokeServer("Bones", "Buy", 1, 1)
			task.wait(1.5)
		end
	end)
	RegisterLoop("AutoPray", 1, function() CommF_:InvokeServer("gravestoneEvent", 1) end)
	RegisterLoop("AutoTryLuck", 1, function() CommF_:InvokeServer("gravestoneEvent", 2) end)
	RegisterLoop("AutoAttack", 0, function()
		if Settings.AutoAttack ~= false and FastAttack and FastAttack.Attack then
			FastAttack.Attack()
		end
	end, true)
	RegisterLoop("NoFog", 2.5, function()
		if Settings.NoFog then
			Lighting.FogEnd = math.huge
			if Lighting:FindFirstChild("FantasySky") then
				Lighting.FantasySky:Destroy()
			elseif Lighting:FindFirstChild("Sky") then
				Lighting.Sky:Destroy()
			elseif Lighting:FindFirstChild("SeaTerrorCC") then
				Lighting.SeaTerrorCC:Destroy()
			end
			local layers = Lighting:FindFirstChild("LightingLayers")
			if layers then
				for _, layer in ipairs(layers:GetChildren()) do
					if (layer:IsA("Atmosphere") or layer:IsA("Sky")) then
						layer:Destroy()
					end
				end
			end
		end
	end)
	RegisterLoop("AutoCardsDungeon", 0.3, function()
		local Selected = Settings.CardsSelection
		if not Selected then return end
		if type(Selected) == "string" then
			Selected = { Selected }
		end
		if #Selected == 0 then return end
		for _, X in ipairs(lp.PlayerGui:GetDescendants()) do
			if X:IsA("TextLabel") and X.Name == "DisplayName" and X.Text then
				local CleanText = string.lower(X.Text:gsub("<[^>]+>", ""))
				for _,V in ipairs(Selected) do
					if string.find(CleanText, string.lower(V)) then
						local Button = X.Parent
						if Button and Button.Activated then
							firesignal(Button.Activated)
							return true
						end
					end
				end
			end
		end
		return
	end)
end
Module.LoadFunctions = function()
	Module.Functions = Module.Functions or {}
	Module.FunctionList = Module.FunctionList or {}
	Module.ActiveFunction = Module.ActiveFunction or nil
	local Functions = Module.Functions
	local FunctionList = Module.FunctionList
	local TICK_RATE = 0.25
	local FunctionThreads = {}
	local MultiFunctions = { "AutoTrickOrTreat", "AutoFactoryRaid", "AutoFarmPirateRaid", "AutoSoulReaper", "AutoTaskEliteHunter",
		"AutoCollectPumpkin", "Tweenfruit", "AutoBerrySafe" }
	function Module.IsMultiFunction(name)
		for _, v in ipairs(MultiFunctions) do
			if v == name then return true end
		end
		return false
	end

	local delaytime = nil
	local MultiFunction = function()
		if Settings.AutoTrickOrTreat and workspace:GetAttribute("HalloweenEventActive") == true then
			Module.ActiveFunction = "AutoTrickOrTreat"
			return true
		end
		if Settings.AutoFarmPirateRaid and Sea_3 then
			if GameData:DetectPirateRaid() then
				delaytime = tick()
				Module.ActiveFunction = "AutoFarmPirateRaid"
				return true
			elseif delaytime and tick() - delaytime < 8 then
				Module.ActiveFunction = "AutoFarmPirateRaid"
				return true
			end
		end
		if Settings.AutoFactoryRaid and UtilQ:CheckMon("Core") and Sea_2 then
			Module.ActiveFunction = "AutoFactoryRaid"
			return true
		end
		if Settings.AutoSoulReaper and Sea_3 then
			if UtilQ:CheckMon("Soul Reaper") or UtilQ:CheckToolName("Hallow Essence") then
				Module.ActiveFunction = "AutoSoulReaper"
				return true
			end
		end
		if Settings.AutoTaskEliteHunter and Sea_3 and not (Settings.AutoFarm and (Settings.FarmMode or "Quest") == "Quest") then
			if GameData:Checkelites() then
				Module.ActiveFunction = "AutoTaskEliteHunter"
				return true
			end
		end
		if Settings.Tweenfruit then
			if GameData:GetPathFruit() or Settings.HopIfNoFruit then
				Module.ActiveFunction = "Tweenfruit"
				return true
			end
		end
		if Settings.AutoCollectPumpkin then
			local Jack = UtilQ:GetEnemies("Jack o' Lantern") or UtilQ:GetEnemies("Pumpkin Snowman")
			local pumpkins = Module.GetPumpkins and Module:GetPumpkins() or {}
			local farmActive = Settings.AutoFarm or Settings.AutoFarmLevel
			if Jack or #pumpkins > 0 or not farmActive then
				if Jack or #pumpkins > 0 then
					Module.ActiveFunction = "AutoCollectPumpkin"
					return true
				end
			end
		end
		if Settings.AutoBerrySafe then
			if GameData:CheckBerries() or Settings.HopIfNoBerries then
				Module.ActiveFunction = "AutoBerrySafe"
				return true
			end
		end
		if Module.IsMultiFunction(Module.ActiveFunction) then Module.ActiveFunction = nil end
		return false
	end
	local function RegisterFunction(Name, Func: () -> ...any, World, NoLock)
		if not Name or type(Func) ~= "function" or not World then return end
		if FunctionThreads[Name] then
			if Functions[Name] then Functions[Name]._StopFlag = true end
			task.cancel(FunctionThreads[Name])
			FunctionThreads[Name] = nil
		end
		Functions[Name] = {
			Enable = World,
			Running = false,
			Func = Func,
			NoLock = NoLock or false,
			_StopFlag = false,
			Stop = function()
				if Settings then Settings[Name] = false end
				if Name == "AutoSail" then
					Tween:StopBoatTween()
					Module:ClearBoatProtection()
					Module.SeaCombatTarget, Module.SeaCombatType = nil, nil
					Module.SeaReturnToBoat, Module.SeaWasInCombat = false, false
				end
				Functions[Name].Running = false
				if Module.ActiveFunction == Name then
					Module.ActiveFunction = nil
				end
				Tween:StopTween()
			end,
			Call = function()
				local Prev = Module.ActiveFunction
				Module.ActiveFunction = nil
				RunProtected(Name, Func)
				Module.ActiveFunction = Prev
			end,
		}
		local InList = false
		for _, v in ipairs(FunctionList) do
			if v.Name == Name then
				v.Func = Func
				InList = true
				break
			end
		end
		if not InList then
			table.insert(FunctionList, { Name = Name, Func = Func })
		end
		FunctionThreads[Name] = task.spawn(function()
			local Fn = Functions[Name]
			while Fn and not Fn._StopFlag do
				if Settings and Settings[Name] == true and Module:CanRunWorker(Name) then
					if Fn.NoLock then
						Fn.Running = true
						RunProtected(Name, Func)
						task.wait(TICK_RATE)
					elseif Module.IsMultiFunction(Name) then
						local MultiActive = MultiFunction()
						if MultiActive and Module.ActiveFunction == Name then
							Fn.Running = true
							RunProtected(Name, Func)
							task.wait(TICK_RATE)
						else
							if Fn.Running then
								Fn.Running = false
							end
							task.wait(TICK_RATE)
						end
					else
						if MultiFunction() then
							if Fn.Running then
								Fn.Running = false
							end
							task.wait(TICK_RATE)
						elseif Module.ActiveFunction == nil or Module.ActiveFunction == Name then
							Module.ActiveFunction = Name
							Fn.Running = true
							if Name == "AutoSail" then Module.SeaDriveThread = coroutine.running() end
							local Ok = RunProtected(Name, Func)
							if Name == "AutoSail" then Module.SeaDriveThread = nil; Aimbot = nil end
							if Name == "Auto_Fishing" and not Ok and Module.FishingInputPoint then
								local Point = Module.FishingInputPoint
								pcall(function() VirtualInputManager:SendMouseButtonEvent(Point.X, Point.Y, 0, false, game, 1) end)
								Module.FishingInputPoint = nil
							end
							task.wait(TICK_RATE)
							if Module.ActiveFunction == Name then Module.ActiveFunction = nil end
						else
							if Fn.Running then
								Fn.Running = false
							end
							task.wait(TICK_RATE)
						end
					end
				else
					if Module.ActiveFunction == Name then
						Module.ActiveFunction = nil
					end
					if Fn.Running then
						Fn.Running = false
					end
					task.wait(0.5)
				end
			end
			if Module.ActiveFunction == Name then
				Module.ActiveFunction = nil
			end
		end)
		if Settings and Settings[Name] then Functions[Name].Running = true end
	end

	RegisterFunction("AutoTaskEliteHunter", function()
		local elites = GameData:Checkelites()
		if elites then
			if not VerifyQuest(elites) then
				CommF_:InvokeServer("AbandonQuest")
				task.wait(0.1)
				CommF_:InvokeServer("EliteHunter")
			else
				local elite = UtilQ:GetEnemies(elites)
				if elite then return SubFunc:Attack(elite) end
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoFarmBones", function()
		if Settings.AcceptQuests and not VerifyQuest("Demonic Soul") then
			return UtilQ:StartQuest("HauntedQuest2", 1, CFrame.new(-9517, 172, 6078))
		end
		local mobs = UtilQ:GetEnemies(Module.DataList.BonesList)
		if mobs then return SubFunc:Attack(mobs, true) end
		UtilQ:MobsNextSpawn("Reborn Skeleton")
		return
	end, Sea_3)
	RegisterFunction("AutoFarmBoss", function()
		local BData = CheckBoss(Settings.SelectBoss)
		if not BData then return task.wait(1) end
		Settings.SelectBoss = BData[2]
		if Settings.GetBossQuest and not VerifyQuest(BData[2]) and UtilQ:CheckMon(BData[2]) and PlrLevel.Value >= (BData[1] or 0) then
			return UtilQ:StartQuest(BData[3], BData[4], BData[5])
		end
		local mobs = UtilQ:GetEnemies(BData[2])
		if mobs then
			SubFunc:Attack(mobs)
		else
			UtilQ:MobsNextSpawn(BData[2])
		end
		return
	end, true)
	RegisterFunction("AutoKillAllBosses", function()
		local List = Sea_3 and BossList.Sea_3 or Sea_2 and BossList.Sea_2 or Sea_1 and BossList.Sea_1
		if not List or #List == 0 then return task.wait(1) end

		for _, BossData in next, List do
			local ReqLevel = BossData[1] or 0
			local BossName = BossData[2]
			if PlrLevel.Value >= ReqLevel and UtilQ:CheckMon(BossName) then
				local BossMob = UtilQ:GetEnemies(BossName)
				if BossMob and Module:IsReady(BossMob) then
					if Settings.GetBossQuest and not VerifyQuest(BossName) then
						if lp.PlayerGui.Main:FindFirstChild("Quest") and lp.PlayerGui.Main.Quest.Visible then
							pcall(function() CommF_:InvokeServer("AbandonQuest") end)
							task.wait(0.2)
						end
						return UtilQ:StartQuest(BossData[3], BossData[4], BossData[5])
					end
					return SubFunc:Attack(BossMob)
				end
			end
		end

		for _,BossData in next, List do
			local ReqLevel = BossData[1] or 0
			local BossName = BossData[2]
			if PlrLevel.Value >= ReqLevel then
				local SpawnCF = BossData[5]
				if SpawnCF then
					return UtilQ:MobsNextSpawn(BossName)
				end
			end
		end
		return
	end, true)
	RegisterFunction("TeleportToIsland", function()
		for i, v in next, Module._ActiveIslands do
			if i == Settings.TeleportIslandSelect then
				local Distance = (Character.HumanoidRootPart.Position - Vector3.new(v.X, v.Y, v.Z)).Magnitude
				if Distance <= 10 then
					Module._TravelToggle.Update(false)
				else
					Tween:topos(v)
				end
			end
		end
	end, true)
	RegisterFunction("TPtoNPC", function()
		local NpcModel = DetectNpc(Settings.NpcTween)
		if NpcModel then
			Tween:topos(NpcModel:GetPivot())
		end
	end, true)
	RegisterFunction("TeleporttoPlayer", function()
		local TargetPlayer = (Settings.SelectPlayer == "Nearest" or not Settings.SelectPlayer) and GameData:GetNearestPlayer() or Players:FindFirstChild(Settings.SelectPlayer)
		if TargetPlayer and TargetPlayer ~= lp and TargetPlayer.Character then
			local TargetHRP = TargetPlayer.Character:FindFirstChild("HumanoidRootPart") or TargetPlayer.Character.PrimaryPart
			local TargetHum = TargetPlayer.Character:FindFirstChildOfClass("Humanoid")
			if TargetHRP and TargetHum and TargetHum.Health > 0 then
				Tween:topos(TargetHRP.CFrame)
			end
		end
	end, true)
	RegisterFunction("AutoFarm", function()
		local FarmMode = Settings.FarmMode or "Quest"
        local Q = Module.HomeQuest
        if FarmMode == "Nearest" then
            if Q.Data then Q:Reset() end
            local NearestTarget = GameData:GetNearest()
            if NearestTarget then return SubFunc:Attack(NearestTarget, true) end
            return
        end
        if FarmMode ~= "Quest" and Q.Data then Q:Reset() end
        if FarmMode == "Quest" and not Q.Data and tick() < Q.NextAction then return end
        local QuestData = FarmMode == "Quest" and (Q.Data or Q:Existing() or CheckQuest(true)) or CheckQuest()
        if not QuestData or not QuestData[1] or QuestData[1] == "" then return end
        if FarmMode == "Quest" then Q.Data = QuestData end
        local TargetMob, CurrentQuest = QuestData[1], QuestData[2]

		local IsTargetSubmerged = (CurrentQuest and CurrentQuest:lower():find("submerged"))
		if Sea_3 and IsTargetSubmerged and FarmMode ~= "Nearest" then
			local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			local PlayerY = HRP and HRP.Position.Y or 0
			if PlayerY > -500 then
				local DistanceToNPC = lp:DistanceFromCharacter(Vector3.new(-16269.1016, 29.5177539, 1372.3204))
				if DistanceToNPC > 15 then
					Tween:topos(CFrame.new(-16269.1016, 29.5177539, 1372.3204))
					return
				else
					for _ = 1, 2 do
						pcall(function()
							Net:WaitForChild("RF/SubmarineWorkerSpeak"):InvokeServer("TravelToSubmergedIsland")
						end)
					end
					task.wait(1)
					return
				end
			end
		end

		if FarmMode == "Quest" then
			if GetQuest(QuestData) ~= true then return end
            if not Settings.AutoFarm or (Settings.FarmMode or "Quest") ~= "Quest" then return end
            local TargetEnemies = Q:LiveEnemy(TargetMob)
			if TargetEnemies then
				return SubFunc:Attack(TargetEnemies, true)
			else
				local SpawnList = UtilQ:GetSpawnList(TargetMob)
                if not SpawnList or #SpawnList == 0 then
                    local Template = UtilQ:GetEnemies(TargetMob)
                    if Template then return SubFunc:Attack(Template, false) end
                end
                return UtilQ:MobsNextSpawn(TargetMob)
			end
		elseif FarmMode == "No Quest" then
            local TargetEnemies = UtilQ:GetEnemies(TargetMob)
			if TargetEnemies then
				return SubFunc:Attack(TargetEnemies, true)
			else
				return UtilQ:MobsNextSpawn(TargetMob)
			end
		end
		return
	end, true)
	local LastSpawnerCheck = 0
	local CachedSpawnerResult = ""
	RegisterFunction("AutoFarmPrince", function()
		if not Settings.IgnoreCakePrince and UtilQ:CheckMon("Cake Prince") then
			local Boss = UtilQ:GetEnemies("Cake Prince")
			if Boss then
				if lp:GetAttribute("CurrentLocation") ~= "Dimensional Shift" then
					Tween:topos(CFrame.new(-2168, 84, -12397))
					task.wait(1)
					return
				else
					return SubFunc:Attack(Boss)
				end
			end
		end
		local now = tick()
		if now - LastSpawnerCheck > 4 then
			LastSpawnerCheck = now
			local Success, res = pcall(function() return CommF_:InvokeServer("CakePrinceSpawner") end)
			if Success and type(res) == "string" then
				CachedSpawnerResult = res
			end
		end
		if string.find(CachedSpawnerResult, "open the portal now") then
			CommF_:InvokeServer("CakePrinceSpawner")
			task.wait(1)
			return
		end
		if Settings.AcceptQuests and not VerifyQuest("Cookie Crafter") then
			return UtilQ:StartQuest("CakeQuest1", 1,CFrame.new(-2021, 38, -12029))
		end
		local Mobs = UtilQ:GetEnemies(Module.DataList.CakesList)
		if Mobs then
			return SubFunc:Attack(Mobs, true)
		else
			Tween:topos(CFrame.new(-2304, 228, -12240))
		end
		return
	end, Sea_3)
	RegisterFunction("AutoTeleportMirage", function()
		if Settings["AutoTeleportMirage"] then
			for _, v in pairs(Workspace._WorldOrigin.Locations:GetChildren()) do
				if v.Name == "Mirage Island" then
					Tween:topos(v.CFrame * CFrame.new(0, 333, 0), true)
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoTeleportPrehistoric", function()
		if Settings["AutoTeleportPrehistoric"] then
			for _, v in pairs(Workspace._WorldOrigin.Locations:GetChildren()) do
				if v.Name == "Prehistoric Island" then
					Tween:topos(v.CFrame * CFrame.new(0, 333, 0), true)
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoTeleportKitsune", function()
		if Settings["AutoTeleportKitsune"] then
			for _, v in pairs(Workspace._WorldOrigin.Locations:GetChildren()) do
				if v.Name == "Kitsune Island" then
					Tween:topos(v.CFrame * CFrame.new(0, 300, 0), true)
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoBlueMoonFarm", function()
		if not Module:CanRunWorker("AutoBlueMoonFarm") then return end
		if not Settings["AutoBlueMoonFarm"] then
			Module._BlueMoonState = "FIND_ISLAND"
			Tween:StopBoatTween()
			return
		end
		if Lighting:GetAttribute("IsBlueMoon") == true then Module._BlueMoonState = "COLLECT_EMBERS" end

		local Island = (Map and Map:FindFirstChild("KitsuneIsland")) or (WorldOrigin and WorldOrigin:FindFirstChild("Locations") and WorldOrigin.Locations:FindFirstChild("Kitsune Island"))
		local Shrine = Island and (Island:FindFirstChild("ShrineActive", true) or Island:FindFirstChild("SelectionBox", true) or Island:FindFirstChild("Cylinder.008", true) or Island:FindFirstChild("optimizedcylinder", true) or Island:FindFirstChild("Shrine", true) or Island:FindFirstChild("Statue", true) or Island.PrimaryPart)

		if (Island or Shrine) and Module._BlueMoonState == "FIND_ISLAND" and Lighting:GetAttribute("IsBlueMoon") ~= true then
			Tween:StopBoatTween()
			if Humanoid and Humanoid.Sit then Humanoid.Sit = false end
			Module._BlueMoonState = "GO_TO_SHRINE"
		end

		if Module._BlueMoonState == "FIND_ISLAND" then
			if Lighting:GetAttribute("IsBlueMoon") == true then
				Module._BlueMoonState = "COLLECT_EMBERS"
				return
			end
			if Island then
				Tween:StopBoatTween()
				if Humanoid and Humanoid.Sit then Humanoid.Sit = false end
				Module._BlueMoonState = "GO_TO_SHRINE"
			else
				SubFunc:AutoBoatSail(CFrame.new(-10000000, 31, 37016.25))
			end
		elseif Module._BlueMoonState == "GO_TO_SHRINE" then
			if Shrine and HumanoidRootPart then
				local Dist = (Shrine.Position - HumanoidRootPart.Position).Magnitude
				if Dist > 30 then
					Tween:topos(Shrine.CFrame * CFrame.new(0, 5, 0), true)
				else
					pcall(function() CommF_:InvokeServer("TouchKitsuneStatue") end)
					task.wait(0.3)
					if Lighting:GetAttribute("IsBlueMoon") == true then Module._BlueMoonState = "COLLECT_EMBERS" end
				end
			else
				Module._BlueMoonState = "FIND_ISLAND"
			end
		elseif Module._BlueMoonState == "COLLECT_EMBERS" then
			if Lighting:GetAttribute("BlueMoonEnded") == true or Lighting:GetAttribute("IsBlueMoon") ~= true then
				Module._BlueMoonState = "FIND_ISLAND"
				return
			end
			local Ember = nil
			local MinDist = math.huge
			local CharPos = lp.Character and lp.Character:GetPivot().Position
			if CharPos then
				for _, Obj in ipairs(Workspace:GetChildren()) do
					if Obj:IsA("Model") and Obj.Name == "EmberTemplate" then
						local Part = Obj:FindFirstChildWhichIsA("BasePart") or Obj.PrimaryPart
						if Part and Part:GetAttribute("IsPlayerEmber") ~= true then
							local Dist = (Part.Position - CharPos).Magnitude
							if Dist < MinDist then
								MinDist = Dist
								Ember = Part
							end
						end
					end
				end
			end
			if Ember then
				Tween:topos(Ember.CFrame)
			end
		end
	end, Sea_3)
	RegisterFunction("AutoDoughKing", function()
		if UtilQ:CheckMon("Dough King") then
			local Boss = UtilQ:GetEnemies("Dough King")
			if Boss then
				if lp:GetAttribute("CurrentLocation") ~= "Dimensional Shift" then
					Tween:topos(CFrame.new(-2168, 84, -12397))
					task.wait(1)
					return
				else
					return SubFunc:Attack(Boss)
				end
			end
		else
			if not Settings.IgnoreDoughChaliceFarm then
				if not UtilQ:CheckToolName("Sweet Chalice") then
					local ItemProgress = CommF_:InvokeServer("SweetChaliceNpc")
					if ItemProgress == "Where are the items?" then
						if UtilQ:CheckInventory("Material", "Conjured Cocoa") < 10 then
							local v = UtilQ:GetEnemies({ "Chocolate Bar Battler", "Cocoa Warrior" })
							if v then
								SubFunc:Attack(v, true)
							else
								UtilQ:MobsNextSpawn("Chocolate Bar Battler")
							end
						elseif not UtilQ:CheckToolName("God's Chalice") then
							local e = GameData:Checkelites()
							if e then
								if not VerifyQuest(e) then
									CommF_:InvokeServer("AbandonQuest")
									task.wait(0.1)
									CommF_:InvokeServer("EliteHunter")
								else
									local b = UtilQ:GetEnemies(e)
									if b then
										SubFunc:Attack(b)
									end
								end
							else
								Functions["AutoChest"].Call()
							end
						end
					end
				else
					local now = tick()
					if now - LastSpawnerCheck > 4 then
						LastSpawnerCheck = now
						local Success, res = pcall(function() return CommF_:InvokeServer("CakePrinceSpawner") end)
						if Success and type(res) == "string" then
							CachedSpawnerResult = res
						end
					end
					if string.find(CachedSpawnerResult, "open the portal now") then
						CommF_:InvokeServer("CakePrinceSpawner")
						task.wait(1)
					else
						local k = UtilQ:GetEnemies(Module.DataList.CakesList)
						if k then
							return SubFunc:Attack(k, true)
						else
							UtilQ:MobsNextSpawn("Head Baker")
						end
					end
				end
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoTyrantOfTheSkies", function()
		local Boss = UtilQ:GetEnemies("Tyrant of the Skies")
		local Mobs = UtilQ:GetEnemies(Module.DataList.TyrantList)
		if UtilQ:CheckMon("Tyrant of the Skies") then
			return SubFunc:Attack(Boss)
		elseif GameData:TyrantEyes() >= 4 then
			SubFunc:AttackTree()
		else
			if Mobs then
				return SubFunc:Attack(Mobs, true)
			else
				Tween:topos(CFrame.new(-16257, 22, 1062))
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoMaterial", function()
		local Material = Settings.SelectMaterial
		local EnemiesList = nil
		if Sea_1 then
			EnemiesList = MaterialEnemies.Sea_1[Material]
		elseif Sea_2 then
			EnemiesList = MaterialEnemies.Sea_2[Material]
		elseif Sea_3 then
			EnemiesList = MaterialEnemies.Sea_3[Material]
		end
		if EnemiesList and #EnemiesList > 0 then
			local mon = UtilQ:GetEnemies(EnemiesList)
			if mon then
				return SubFunc:Attack(mon, true)
			else
				return UtilQ:MobsNextSpawn(EnemiesList[1])
			end
		end
		return
	end, true)
	RegisterFunction("AutoSecondSea", function()
		if not (Sea_1 and PlrLevel.Value >= 700) then return nil end
		local progress = CommF_:InvokeServer("DressrosaQuestProgress", "Dressrosa")
		if progress == 0 or (type(progress) == "table" and progress.KilledIceBoss) then
			CommF_:InvokeServer("TravelDressrosa")
			return
		end

		local IceDoor = Map:FindFirstChild("Ice") and Map.Ice:FindFirstChild("Door")
		local DoorCF = (IceDoor and IceDoor.CFrame) or CFrame.new(1347.71, 37.37, -1325.64)
		local DetectivePos = Vector3.new(4852.29, 5.65, 718.53)
		local HasKey = UtilQ:CheckToolName("Key")

		if HasKey then
			UtilQ:EquipTool("Key")
			Tween:topos(DoorCF)
		elseif IceDoor and not IceDoor.CanCollide then
			local boss = UtilQ:GetEnemies("Ice Admiral")
			if boss then
				return SubFunc:Attack(boss)
			else
				if lp:DistanceFromCharacter(DoorCF.Position) > 100 then
					Tween:topos(DoorCF)
				else
					CommF_:InvokeServer("DressrosaQuestProgress", "Detective")
					local check = CommF_:InvokeServer("DressrosaQuestProgress", "Dressrosa")
					if check == 0 then
						CommF_:InvokeServer("TravelDressrosa")
					else
						Tween:topos(DoorCF)
					end
				end
			end
		else
			if lp:DistanceFromCharacter(DetectivePos) < 10 then
				CommF_:InvokeServer("DressrosaQuestProgress", "Detective")
				task.wait(0.2)
				local check = CommF_:InvokeServer("DressrosaQuestProgress", "Dressrosa")
				if check == 0 then
					CommF_:InvokeServer("TravelDressrosa")
				elseif UtilQ:CheckToolName("Key") then
					UtilQ:EquipTool("Key")
				else
					Tween:topos(DoorCF)
				end
			else
				Tween:topos(CFrame.new(DetectivePos))
			end
		end
		return
	end, Sea_1)
	local TrevorPosition = CFrame.new(-339.798, 331.861, 643.832)

	RegisterFunction("AutoThirdSea", function()
		if not (Sea_2 and PlrLevel.Value >= 1500) then return nil end

		local zCheck = CommF_:InvokeServer("ZQuestProgress", "Check")
		if zCheck == 1 then
			CommF_:InvokeServer("TravelZou")
			return
		end

		local bartiloProgress = CommF_:InvokeServer("BartiloQuestProgress", "Bartilo")
		if bartiloProgress ~= 3 then
			if Functions["AutoBartiloQuest"] and Functions["AutoBartiloQuest"].Func then
				return Functions["AutoBartiloQuest"].Func()
			end
			if bartiloProgress == 0 then
				if VerifyQuest({ "Swan Pirate", "Swan Pirates" }) then
					local v = UtilQ:GetEnemies("Swan Pirate")
					if v then return SubFunc:Attack(v, true) end
					UtilQ:MobsNextSpawn("Swan Pirate")
				else
					if lp:DistanceFromCharacter(Vector3.new(-456.28952, 73.0200958, 299.895966)) > 8 then
						Tween:topos(CFrame.new(-456.28952, 73.0200958, 299.895966))
					else
						CommF_:InvokeServer("StartQuest", "BartiloQuest", 1)
					end
				end
			elseif bartiloProgress == 1 then
				local boss = UtilQ:GetEnemies("Jeremy")
				if boss then
					return SubFunc:Attack(boss)
				else
					Tween:topos(CFrame.new(2316, 449, 786))
				end
			elseif bartiloProgress == 2 then
				if lp:DistanceFromCharacter(Vector3.new(-1835.65, 10.4325, 1679.75)) > 100 then
					Tween:topos(CFrame.new(-1835.65, 10.4325, 1679.75))
				else
					local plateName = GameData:PlatesBartilo()
					local plate = plateName and Map:FindFirstChild("Dressrosa") and Map.Dressrosa:FindFirstChild("BartiloPlates") and Map.Dressrosa.BartiloPlates:FindFirstChild(plateName)
					if plate and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
						lp.Character.HumanoidRootPart.CFrame = plate.CFrame
						task.wait(0.1)
						firetouchinterest(plate, lp.Character.HumanoidRootPart, 0)
						firetouchinterest(plate, lp.Character.HumanoidRootPart, 1)
					end
				end
			end
			return
		end

		local TrevorTalk = CommF_:InvokeServer("TalkTrevor", "1")
		local Unlockables = CommF_:InvokeServer("GetUnlockables")
		local HasFlamingo = (typeof(Unlockables) == "table" and Unlockables.FlamingoAccess == true) or (TrevorTalk == 0)

		if not HasFlamingo then
			local fruitName, fruitTool = UtilQ:Checkfruit(true)
			if not fruitName then
				local storedFruit = UtilQ:GetLowestFruit(true)
				if storedFruit then
					CommF_:InvokeServer("LoadFruit", storedFruit.StorageKey or storedFruit.Name)
					local waitStart = tick()
					repeat
						task.wait(0.3)
						fruitName, fruitTool = UtilQ:Checkfruit(true)
					until fruitTool or tick() - waitStart > 4
				else
					Module:SendNotify("Auto Third Sea", "Need a 1M+ fruit in storage or inventory for Trevor!", 5)
					return
				end
			end

			local MyHRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			if not MyHRP then return end

			local TrevorNpc = DetectNpc("Trevor") or (Workspace:FindFirstChild("NPCs") and Workspace.NPCs:FindFirstChild("Trevor"))
			local TrevorHRP = TrevorNpc and (TrevorNpc:FindFirstChild("HumanoidRootPart") or TrevorNpc.PrimaryPart)
			local TrevorCF = TrevorHRP and TrevorHRP.CFrame or TrevorPosition
			local distToTrevor = (MyHRP.Position - TrevorCF.Position).Magnitude
			if distToTrevor > 8 then
				Tween:topos(TrevorCF)
				return
			end

			if fruitTool and fruitTool.Parent == lp.Backpack and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") then
				lp.Character.Humanoid:EquipTool(fruitTool)
				task.wait(0.3)
			end

			if CommF_:InvokeServer("TalkTrevor", "1") ~= 1 then
				CommF_:InvokeServer("TalkTrevor", "1")
				task.wait(0.2)
				CommF_:InvokeServer("TalkTrevor", "2")
				task.wait(0.2)
				CommF_:InvokeServer("TalkTrevor", "3")
			end
			return
		end

		if not zCheck or zCheck ~= 0 then
			local swan = UtilQ:GetEnemies("Don Swan")
			if swan then
				return SubFunc:Attack(swan)
			else
				local SwanRoomPos = Vector3.new(2284.91, 15.15, 905.48)
				local SwanEntrance = CFrame.new(-286.99, 306.14, 592.88)
				if lp:DistanceFromCharacter(SwanRoomPos) > 300 then
					if lp:DistanceFromCharacter(SwanEntrance.Position) > 10 then
						Tween:topos(SwanEntrance)
					else
						Tween:topos(CFrame.new(SwanRoomPos))
					end
				else
					Tween:topos(CFrame.new(SwanRoomPos))
				end
			end
			return
		end

		if zCheck == 0 then
			local indra = UtilQ:GetEnemies("rip_indra")
			if indra then
				return SubFunc:Attack(indra)
			end

			local IndraArenaPos = Vector3.new(-26880.933, 22.848, 473.189)
			if lp:DistanceFromCharacter(IndraArenaPos) < 1500 then
				Tween:topos(CFrame.new(IndraArenaPos))
				return
			end

			local KingRedHeadCF = CFrame.new(-1926.78772, 12.1678171, 1739.80884, 0.956294656, 0, -0.292404652, 0, 1, 0, 0.292404652, 0, 0.956294656)
			if lp:DistanceFromCharacter(KingRedHeadCF.Position) > 10 then
				Tween:topos(KingRedHeadCF)
			else
				CommF_:InvokeServer("ZQuestProgress", "Begin")
				task.wait(0.5)
			end
			return
		end
		return
	end, Sea_2)
	RegisterFunction("AutoTushita", function()
		if UtilQ:CheckInventory("Moveset", "Tushita") then return end
		local Progress = CommF_:InvokeServer("TushitaProgress")
		if typeof(Progress) ~= "table" then
			Progress = { Torches = { false, false, false, false, false } }
		end
		if Progress.OpenedDoor then
			local boss = UtilQ:GetEnemies("Longma")
			if boss then
				return SubFunc:Attack(boss)
			else
				Tween:topos(CFrame.new(-10237, 339, 8758))
			end
			return
		end
		if UtilQ:CheckMon("rip_indra True Form") or UtilQ:CheckToolName("Holy Torch") then
			if not UtilQ:CheckToolName("Holy Torch") then
				return Tween:topos(CFrame.new(5713, 19, 255))
			else
				UtilQ:EquipTool("Holy Torch")
				local torches = Progress.Torches or {}
				for i = 1, #torches do
					if not torches[i] then
						CommF_:InvokeServer("TushitaProgress", "Torch", i)
					end
				end
				return true
			end
		end
		if UtilQ:CheckToolName("God's Chalice") then
			UtilQ:EquipTool("God's Chalice")
			return Tween:topos(CFrame.new(-5561, 314, -2663))
		end
		local e = GameData:Checkelites()
		if e then
			if not VerifyQuest(e) then
				CommF_:InvokeServer("AbandonQuest")
				task.wait(0.1)
				CommF_:InvokeServer("EliteHunter")
			else
				local elite = UtilQ:GetEnemies(e)
				if elite then return SubFunc:Attack(elite) end
			end
		else
			Functions["AutoChest"].Call()
		end
		return
	end, Sea_3)
	RegisterFunction("AutoYama", function()
		if UtilQ:CheckInventory("Moveset", "Yama") then return nil end
		local Progress = tonumber(CommF_:InvokeServer("EliteHunter", "Progress")) or 0
		if Progress < 30 then
			local EliteBoss = GameData:Checkelites()
			if EliteBoss then
				if not VerifyQuest(EliteBoss) then
					CommF_:InvokeServer("AbandonQuest")
					task.wait(0.1)
					CommF_:InvokeServer("EliteHunter")
				else
					local EliteEnemy = UtilQ:GetEnemies(EliteBoss)
					if EliteEnemy then return SubFunc:Attack(EliteEnemy) end
				end
			else
				JoinAPI("elites", 1)
			end
		else
			local Katana = Map:FindFirstChild("Waterfall") and Map.Waterfall:FindFirstChild("SealedKatana")
			local Hitbox = Katana and Katana:FindFirstChild("Hitbox")
			if Hitbox then
				if lp:DistanceFromCharacter(Hitbox.Position) > 10 then
					Tween:topos(Hitbox.CFrame * CFrame.new(0, 3, 0))
				else
					local Detector = Hitbox:FindFirstChildOfClass("ClickDetector") or Hitbox:FindFirstChildWhichIsA("ClickDetector", true)
					if Detector then
						fireclickdetector(Detector)
					end
				end
			else
				Tween:topos(CFrame.new(5289, 1005, 393))
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoRengoku", function()
		if UtilQ:CheckMon("Awakened Ice Admiral") then
			local boss = UtilQ:GetEnemies({ "Awakened Ice Admiral" })
			if boss then return SubFunc:Attack(boss) end
		end
		if UtilQ:CheckToolName("Hidden Key") then
			if lp:DistanceFromCharacter(CFrame.new(6571, 299, -6968).Position) > 2 then
				Tween:topos(CFrame.new(6571, 299, -6968))
			else
				UtilQ:EquipTool("Hidden Key")
			end
		elseif UtilQ:CheckToolName("Library Key") then
			if lp:DistanceFromCharacter(CFrame.new(6373, 293, -6839).Position) > 2 then
				Tween:topos(CFrame.new(6571, 299, -6968))
			else
				UtilQ:EquipTool("Library Key")
			end
		else
			local mobs = UtilQ:GetEnemies({ "Arctic Warrior", "Snow Lurker" })
			if mobs then
				return SubFunc:Attack(mobs, true)
			else
				UtilQ:MobsNextSpawn("Arctic Warrior")
			end
		end
		return
	end, Sea_2)

	local isSea1 = Sea_1 or game.PlaceId == 2753915549 or game.PlaceId == 4442272183 or workspace:GetAttribute("MAP") == "Sea1" or (not Sea_2 and not Sea_3)
	RegisterFunction("AutoCompleteSecretQuests", function()
	end, isSea1 or true, true)

	RegisterFunction("AutoUnlockSaber", function()
		if PlrData.Level.Value >= 200 then
			if Workspace.Map.Jungle.Final.Part.CanCollide then
				if Workspace.Map.Jungle.QuestPlates.Door.CanCollide then
					for _, v in next, Workspace.Map.Jungle.QuestPlates:GetChildren() do
						if v:FindFirstChild("Button") and v.Button:FindFirstChild("TouchInterest") then
							Tween:topos(v.Button.CFrame)
						end
					end
				else
					if not Workspace.Map.Desert.Burn.Part.CanCollide then
						if CommF_:InvokeServer("ProQuestProgress", "RichSon") ~= 0 and CommF_:InvokeServer("ProQuestProgress", "RichSon") ~= 1 then
							if not UtilQ:CheckToolName("Cup") then
								if (lp.Character.HumanoidRootPart.Position - CFrame.new(1112, 5, 4365).Position).Magnitude < 5 then
									Tween:topos(CFrame.new(1114, 8, 4365))
									firetouchinterest(Workspace.Map.Desert.Cup, lp.Character.HumanoidRootPart, 0)
									firetouchinterest(Workspace.Map.Desert.Cup, lp.Character.HumanoidRootPart, 1)
									return
								end
								Tween:topos(CFrame.new(1112, 5, 4365))
							else
								UtilQ:EquipTool("Cup")
								if UtilQ:CheckToolName("Cup") and UtilQ:CheckToolName("Cup").Handle:FindFirstChild("TouchInterest") then
									CommF_:InvokeServer("ProQuestProgress", "FillCup",
										lp.Character:FindFirstChild("Cup"))
									CommF_:InvokeServer("ProQuestProgress", "SickMan")
								end
							end
						elseif CommF_:InvokeServer("ProQuestProgress", "RichSon") == 0 then
							local b = UtilQ:GetEnemies("Mob Leader")
							if b then return SubFunc:Attack(b) end
						elseif CommF_:InvokeServer("ProQuestProgress", "RichSon") == 1 then
							if not UtilQ:CheckToolName("Relic") then
								if (lp.Character.HumanoidRootPart.Position - CFrame.new(-1404, 30, 5)).Magnitude > 8 then
									Tween:topos(CFrame.new(-1404, 30, 5))
								else
									CommF_:InvokeServer("ProQuestProgress", "RichSon")
								end
							else
								UtilQ:EquipTool("Relic")
								Tween:topos(CFrame.new(-1405, 30, 5))
							end
						end
					else
						if not UtilQ:CheckToolName("Torch") and Workspace.Map.Desert.Burn.Part.CanCollide then
							Tween:topos(Workspace.Map.Jungle.Torch.CFrame)
						else
							UtilQ:EquipTool("Torch")
							if (lp.Character.HumanoidRootPart.Position - CFrame.new(1115, 5, 4349).Position).Magnitude < 5 then
								Tween:topos(CFrame.new(1115, 5, 4351))
								firetouchinterest(lp.Character.Torch.Handle, Workspace.Map.Desert.Burn.Fire, 0)
								firetouchinterest(lp.Character.Torch.Handle, Workspace.Map.Desert.Burn.Fire, 1)
								return
							end
							Tween:topos(CFrame.new(1115, 5, 4349))
						end
					end
				end
			else
				local saber = UtilQ:GetEnemies("Saber Expert")
				if saber then return SubFunc:Attack(saber) end
			end
		end
		return
	end, Sea_1)
	RegisterFunction("AutoBartiloQuest", function()
		if PlrLevel.Value >= 850 then
			local bartiloProgress = CommF_:InvokeServer("BartiloQuestProgress", "Bartilo")
			if bartiloProgress == 0 then
				if VerifyQuest({ "Swan Pirate", "Swan Pirates" }) then
					local v = UtilQ:GetEnemies("Swan Pirate")
					if v then return SubFunc:Attack(v, true) end
					UtilQ:MobsNextSpawn("Swan Pirate")
				else
					if lp:DistanceFromCharacter(Vector3.new(-456.28952, 73.0200958, 299.895966)) > 8 then
						Tween:topos(CFrame.new(-456.28952, 73.0200958, 299.895966))
					else
						CommF_:InvokeServer("StartQuest", "BartiloQuest", 1)
					end
				end
			elseif bartiloProgress == 1 then
				local boss = UtilQ:GetEnemies("Jeremy")
				if boss then
					return SubFunc:Attack(boss)
				else
					Tween:topos(CFrame.new(2316, 449, 786))
				end
			elseif bartiloProgress == 2 then
				if lp:DistanceFromCharacter(Vector3.new(-1835.65, 10.4325, 1679.75)) > 100 then
					Tween:topos(CFrame.new(-1835.65, 10.4325, 1679.75))
				else
					local plateName = GameData:PlatesBartilo()
					local plate = plateName and Map:FindFirstChild("Dressrosa") and Map.Dressrosa:FindFirstChild("BartiloPlates") and Map.Dressrosa.BartiloPlates:FindFirstChild(plateName)
					if plate and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
						lp.Character.HumanoidRootPart.CFrame = plate.CFrame
						task.wait(0.1)
						firetouchinterest(plate, lp.Character.HumanoidRootPart, 0)
						firetouchinterest(plate, lp.Character.HumanoidRootPart, 1)
					end
				end
			elseif bartiloProgress == 3 then
				Module:SendNotify("Bartilo Quest", "Quest Completed", 8)
			end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoGetDBV2", function()
		if PlrData.Value < 350 and lp:GetAttribute("YoruEvolution") then return nil end
		local indra = CommF_:InvokeServer("IndraTalk")
		local robot = CommF_:InvokeServer("RobotTalk")
		if robot == 3 or robot == 4 then
			local dist = lp:DistanceFromCharacter(Vector3.new(1421, 87, -1281))
			if dist > 5 then
				Tween:topos(CFrame.new(1421, 87, -1281))
			else
				CommF_:InvokeServer("IndraTalk")
				if indra == 0 then
					local cframes = { CFrame.new(1002, 6, -1354), CFrame.new(-4941, 719, -2650), CFrame.new(-5232, 26,
						4395) }
					for i = 1, 3 do
						Tween:topos(cframes[i])
						CommF_:InvokeServer("LoveLetter", i)
						task.wait(0.5)
					end
				else
					Tween:topos(CFrame.new(-1037, 10, 1800))
					CommF_:InvokeServer("RobotTalk")
				end
			end
		end
		return
	end, Sea_1)
	RegisterFunction("AutoGetSkullGuitar", function()
		local check = CommF_:InvokeServer("GuitarPuzzleProgress", "Check")
		if check and check.Pipes then
			if not Settings.IgnoreMaterialFarmGuitar then
				if UtilQ:CheckInventory("Material", "Ectoplasm") < 250 then
					if not Sea_2 then
						CommF_:InvokeServer("TravelDressrosa")
					else
						local mobs = UtilQ:GetEnemies({ "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer" })
						if mobs then
							return SubFunc:Attack(mobs, true)
						else
							return UtilQ:MobsNextSpawn("Ship Deckhand")
						end
					end
					return
				elseif UtilQ:CheckInventory("Material", "Dark Fragment") < 1 then
					if not Sea_2 then
						CommF_:InvokeServer("TravelDressrosa")
					else
						if UtilQ:CheckMon("Darkbeard") then
							local Boss = UtilQ:GetEnemies("Darkbeard")
							if Boss then
								return SubFunc:Attack(Boss)
							else
								return UtilQ:MobsNextSpawn("Darkbeard")
							end
						elseif UtilQ:CheckToolName("Fist of Darkness") then
							UtilQ:EquipTool("Fist of Darkness")
							return Tween:topos(CFrame.new(3777, 14, -3499))
						else
							JoinAPI("Darkbeard", 5)
						end
					end
					return
				end
			end
		end
		if PlrLevel.Value < 2300 or (Lighting:GetAttribute("MoonPhase") ~= 5) then
			return nil
		else
			if check then
				local pipes = check.Pipes
				local swamp = check.Swamp
				local trophy = check.Trophies
				local grave = check.Gravestones
				local ghost = check.Ghost
				if pipes then
					if lp:DistanceFromCharacter(Vector3.new(-9680, 6, 6346)) < 5 then
						CommF_:InvokeServer("soulGuitarBuy", true)
					else
						Tween:topos(CFrame.new(-9680, 6, 6346))
					end
					return true
				else
					if not swamp then
						local Zombie = UtilQ:GetEnemies("Living Zombie")
						if Zombie then
							return SubFunc:Attack(Zombie, true)
						else
							return UtilQ:MobsNextSpawn("Living Zombie")
						end
					elseif not grave then
						if lp:DistanceFromCharacter(Vector3.new(-8800.0, 178, 6033)) > 10 then
							Tween:topos(CFrame.new(-8800.0, 178, 6033))
						else
							local config = { Placard1 = "Right", Placard2 = "Right", Placard3 = "Left", Placard4 = "Right", Placard5 = "Left", Placard6 = "Left", Placard7 = "Left" }
							for i, v in pairs(config) do
								local cd = Map["Haunted Castle"][i][v]:FindFirstChild("ClickDetector")
								if cd then
									fireclickdetector(cd)
								end
							end
						end
					elseif not ghost then
						if lp:DistanceFromCharacter(Vector3.new(-9758, 270, 6291)) > 10 then
							Tween:topos(CFrame.new(-9758, 270, 6291))
						else
							CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost")
							CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost", true)
							task.wait(.1)
							CommF_:InvokeServer("GuitarPuzzleProgress", "Check")
						end
					elseif not trophy then
						if lp:DistanceFromCharacter(Vector3.new(-9529, 6, 6039)) > 10 then
							Tween:topos(CFrame.new(-9529, 6, 6039))
						else
							local tablets = { "Segment6", "Segment2", "Segment8", "Segment9", "Segment5" }
							local trophies = { ["Segment1"] = "Trophy1", ["Segment3"] = "Trophy2", ["Segment4"] = "Trophy3", ["Segment7"] = "Trophy4", ["Segment10"] = "Trophy5" }
							for _, v in pairs(tablets) do
								local tab = Map['Haunted Castle'].Tablet[v]
								if tab.Line.Rotation.Z ~= 0 then
									repeat
										task.wait()
										fireclickdetector(tab.ClickDetector)
									until tab.Line.Rotation.Z == 0
								end
							end
							for i, v in pairs(trophies) do
								local w = Map["Haunted Castle"].Trophies.Quest[v].Handle.CFrame
								w = tostring(w)
								w = w:split(", ")[4]
								local degree = "180"
								if w == "1" or w == "-1" then degree = "90" end
								if not string.find(tostring(Map['Haunted Castle'].Tablet[i].Line.Rotation.Z), degree) then
									repeat
										task.wait()
										fireclickdetector(Map['Haunted Castle'].Tablet[i].ClickDetector)
									until string.find(tostring(Map['Haunted Castle'].Tablet[i].Line.Rotation.Z), degree)
								end
							end
						end
					elseif not pipes then
						if lp:DistanceFromCharacter(Vector3.new(-9576, 6, 6230)) > 10 then
							Tween:topos(CFrame.new(-9576, 6, 6230))
						else
							for i, v in pairs({
								["Part1"] = "Really black",
								["Part2"] = "Really black",
								["Part3"] = "Dusty Rose",
								["Part4"] = "Storm blue",
								["Part5"] = "Really black",
								["Part6"] = "Parsley green",
								["Part7"] = "Really black",
								["Part8"] = "Dusty Rose",
								["Part9"] = "Really black",
								["Part10"] = "Storm blue", })
							do
								pcall(function()
									local puzzle = Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model[i]
									if puzzle.BrickColor.Name ~= v then
										repeat
											task.wait()
											fireclickdetector(puzzle.ClickDetector)
										until puzzle.BrickColor.Name == v
									end
								end)
							end
						end
					end
					return true
				end
			else
				if lp:DistanceFromCharacter(Vector3.new(-8654, 141, 6169)) < 10 then
					CommF_:InvokeServer("gravestoneEvent", 2, true)
				else
					Tween:topos(CFrame.new(-8654, 141, 6169))
				end
				return true
			end
		end
	end, Sea_3 or Sea_2)
	local ChestsCollectedInServer = 0
	RegisterFunction("AutoChest", function()
		local V = GameData:DetectChest()
		if not V then
			GameData.CurrentChest = nil
			if Settings.AutoHopChest then
				local TargetCount = tonumber(Settings.ChestHopCount) or 10
				if ChestsCollectedInServer >= TargetCount then
					ChestsCollectedInServer = 0
					local HopDelay = tonumber(Settings.HopDelay) or 10
					Module:SendNotify("Chest Farm", "Target reached. Hopping in " .. math.floor(HopDelay) .. "s...", math.min(math.floor(HopDelay), 5))
					ServerHop(HopDelay)
					task.wait(HopDelay + 5)
				end
			end
			return
		end

		local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not HRP then return end

		if GameData.CurrentChest ~= V then
			GameData.CurrentChest = V
			GameData.ChestTargetTime = tick()
			GameData.ChestNearTime = 0
		end

		local ChestCF = V:IsA("BasePart") and V.CFrame or (V:IsA("Model") and (V.PrimaryPart and V.PrimaryPart.CFrame or V:GetPivot()))
		if not ChestCF then return end
		local Dist = (HRP.Position - ChestCF.Position).Magnitude

		if Dist <= 15 then
			local IsCollected = V:GetAttribute("IsDisabled") == true or V:GetAttribute("Collected") == true or not V:FindFirstChildWhichIsA("TouchTransmitter", true) or not V:IsDescendantOf(workspace)

			if IsCollected then
				GameData.BlacklistChest(V, 90)
				GameData.VisitedChests[V] = true
				ChestsCollectedInServer = ChestsCollectedInServer + 1
				GameData.CurrentChest = nil
				GameData.ChestNearTime = 0
				GameData.ChestTargetTime = 0
				Tween:StopTween()
				task.wait(0.15)
				return
			end

			if GameData.ChestNearTime == 0 then
				GameData.ChestNearTime = tick()
			elseif tick() - GameData.ChestNearTime > 2 then
				GameData.BlacklistChest(V, 60)
				GameData.CurrentChest = nil
				GameData.ChestNearTime = 0
				GameData.ChestTargetTime = 0
				Tween:StopTween()
			end
			return
		end

		local Timeout = math.max(30, (Dist / 140) + 10)
		if tick() - GameData.ChestTargetTime > Timeout then
			GameData.BlacklistChest(V, 60)
			GameData.CurrentChest = nil
			GameData.ChestTargetTime = 0
			Tween:StopTween()
			return
		end

		Tween:topos(ChestCF * CFrame.new(0, 1.5, 0), true)
		task.wait(0.1)

		if Settings.StopChest or Settings.StopHopChestIfChalice then
			if UtilQ:CheckToolName("God's Chalice") or UtilQ:CheckToolName("Fist of Darkness") or UtilQ:CheckToolName("Sweet Chalice") then
				Settings.AutoChest = false
				Settings.AutoHopChest = false
			end
		end
	end, true)
	RegisterFunction("AutoFactoryRaid", function()
		if UtilQ:CheckMon("Core") then
			local core = UtilQ:GetEnemies("Core")
			if core then return SubFunc:Attack(core) end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoFarmPirateRaid", function()
		local mobs = nil
		for _, v in pairs(Workspace.Enemies:GetChildren()) do
			if v.Name ~= "rip_indra True Form" then
				local eHumanoid = v:FindFirstChild("Humanoid")
				if eHumanoid and eHumanoid.Health > 0 then
					if v and v.PrimaryPart and (v.PrimaryPart.Position - Vector3.new(-5556, 314, -2988)).Magnitude < 700 then
						mobs = v
					end
				end
			end
		end
		if mobs then return SubFunc:Attack(mobs, true) end
		return
	end, Sea_3)
	RegisterFunction("AutoSoulReaper", function()
		local Boss = UtilQ:GetEnemies("Soul Reaper")
		if Boss then return SubFunc:Attack(Boss) end
		if UtilQ:CheckToolName("Hallow Essence") then
			UtilQ:EquipTool("Hallow Essence")
			return Tween:topos(CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125))
		end
		return
	end, Sea_3)
	RegisterFunction("AutoGreybeard", function()
		if UtilQ:CheckMon("Greybeard") then
			local boss = UtilQ:GetEnemies("Greybeard")
			if boss then return SubFunc:Attack(boss) end
		end
		return
	end, Sea_1)
	RegisterFunction("AutoDarkbeard", function()
		if UtilQ:CheckMon("Darkbeard") then
			local boss = UtilQ:GetEnemies("Darkbeard")
			if boss then return SubFunc:Attack(boss) end
		end
		if UtilQ:CheckToolName("Fist of Darkness") then
			UtilQ:EquipTool("Fist of Darkness")
			return Tween:topos(CFrame.new(3777, 14, -3499))
		end
		return
	end, Sea_2)
	RegisterFunction("AutoCursedCaptain", function()
		if UtilQ:CheckMon("Cursed Captain") then
			local boss = UtilQ:GetEnemies("Cursed Captain")
			if boss then return SubFunc:Attack(boss) end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoRipIndra", function()
		if UtilQ:CheckMon("rip_indra True Form") then
			local Boss = UtilQ:GetEnemies("rip_indra True Form")
			if Boss then return SubFunc:Attack(Boss) end
		else
			return Tween:topos(CFrame.new(-5333, 424, -2673))
		end
		if UtilQ:CheckToolName("God's Chalice") then
			UtilQ:EquipTool("God's Chalice")
			return Tween:topos(CFrame.new(-5561, 314, -2663))
		end
		return
	end, Sea_3)
	RegisterFunction("AutoFarmObservation", function()
		if not CollectionService:HasTag(lp.Character, "Ken") then return nil end
		if lp:GetAttribute("KenDodgesLeft") > 1 then
			Remotes.CommE:FireServer("Ken", true)
		end
		local VisionRadius = lp:FindFirstChild("VisionRadius")
		local MaxDodges = lp:GetAttribute("KenMaxDodges") or 8
		local DodgesLeft = lp:GetAttribute("KenDodgesLeft") or 0
		local IsMaxed = DodgesLeft <= 0
		if VisionRadius and not IsMaxed then
			local args1, args2
			if Sea_1 then
				args1, args2 = UtilQ:GetEnemies({ "Galley Captain" }), CFrame.new(5533, 88, 4852)
			elseif Sea_2 then
				args1, args2 = UtilQ:GetEnemies({ "Lava Pirate" }), CFrame.new(-5478, 16, -5247)
			elseif Sea_3 then
				args1, args2 = UtilQ:GetEnemies({ "Venomous Assailant" }), CFrame.new(4731.2719, 1090.178, 1078.1713)
			end
			if args1 and args1:FindFirstChild("HumanoidRootPart") then
				if DodgesLeft >= 1 then
					Tween:topos(args1.HumanoidRootPart.CFrame * CFrame.new(3, 0, 0), true)
				else
					Tween:topos(args1.HumanoidRootPart.CFrame * CFrame.new(0, 50, 10), true)
					if DodgesLeft == 0.5 and Settings.StartObsHop then
						ReplicatedStorage.__ServerBrowser:InvokeServer("teleport",ReplicatedStorage.__ServerBrowser:InvokeServer("getjob"))
					end
				end
				if DodgesLeft <= 0.5 then
					Remotes.CommE:FireServer("Ken", true)
					Module:SendNotify("Observation", "Dodges low! (" .. DodgesLeft .. "/" .. MaxDodges .. ")", 10)
				end
			else
				Tween:topos(args2, true)
			end
		else
			Module:SendNotify("Observation", "Max Vision reached!", 10)
		end
		return
	end, true)
	RegisterFunction("DummyTraining", function()
		if not VerifyQuest("Training Dummy") then
			return CommF_:InvokeServer("ArenaTrainer")
		end
		local dummy = UtilQ:GetEnemies("Training Dummy")
		if dummy then return SubFunc:Attack(dummy) end
		UtilQ:MobsNextSpawn("Training Dummy")
		return
	end, Sea_3)
	RegisterFunction("AutoStartRaceV2", function()
		if not PlrData.Race:FindFirstChild("Evolved") then
			local Alchemist = CommF_:InvokeServer("Alchemist", "1")
			if Alchemist == 0 or Alchemist == 2 then
				if lp:DistanceFromCharacter(Vector3.new(-2777, 73, -3570)) <= 4 then
					CommF_:InvokeServer("Alchemist", Alchemist == 0 and "2" or "3")
				else
					Tween:topos(CFrame.new(-2777, 73, -3570))
				end
			elseif Alchemist == 1 then
				local Flowers = { "Flower 1", "Flower 2", "Flower 3" }
				for i, v in ipairs(Flowers) do
					if not UtilQ:CheckToolName(v) then
						if i == 3 then
							local Flower1 = Workspace:FindFirstChild("Flower1")
							local Flower2 = Workspace:FindFirstChild("Flower2")
							local Both = (not Flower1 or Flower1.Transparency == 1) and
								(not Flower2 or Flower2.Transparency == 1)
							if UtilQ:CheckToolName("Flower 1") and UtilQ:CheckToolName("Flower 2") or Both then
								local Swan = UtilQ:GetEnemies("Swan Pirate")
								if Swan then
									SubFunc:Attack(Swan, true)
								else
									UtilQ:MobsNextSpawn("Swan Pirate")
								end
								return
							end
						else
							local Object = Workspace:FindFirstChild("Flower" .. i)
							if Object and Object.Transparency ~= 1 then
								Tween:topos(Object.CFrame)
								task.wait(0.5)
								return
							else
								local Found = false
								for j = i + 1, 2 do
									if not UtilQ:CheckToolName(Flowers[j]) then
										local Other = Workspace:FindFirstChild("Flower" .. j)
										if Other and Other.Transparency ~= 1 then
											Found = true
											break
										end
									end
								end
								if not Found then
									Tween:topos(CFrame.new(-382, 73, 290))
									Module:SendNotify("Race V1-V2 Quest", "Waiting for night time", 8)
									return
								end
							end
						end
					end
				end
			end
		end
	end, Sea_2)
	RegisterFunction("AutoStartRaceV3", function()
		if not PlrData.Race:FindFirstChild("Evolved") then return nil end
		local wenlocktoad = CommF_:InvokeServer("Wenlocktoad", "1")
		if wenlocktoad == 0 or wenlocktoad == 2 then
			if lp:DistanceFromCharacter(Vector3.new(-1992, 125, -73)) <= 4 then
				CommF_:InvokeServer("Wenlocktoad", wenlocktoad == 0 and "2" or "3")
			else
				Tween:topos(Vector3.new(-1992, 125, -73))
			end
		elseif wenlocktoad == 1 then
			if PlrData.Race.Value == "Mink" then
				Functions["AutoChest"].Call()
			elseif PlrData.Race.Value == "Human" then
				if checkv3boss() then
					local boss = UtilQ:GetEnemies({ "Diamond", "Orbitus", "Jeremy" })
					if boss then return SubFunc:Attack(boss) end
				else
					Tween:topos(CFrame.new(-382, 73, 290))
					Module:SendNotify("Human V3 Quest", "Diamond, Orbitus, or Jeremy not currently spawned.", 8)
				end
			elseif PlrData.Race.Value == "Ghoul" then
				local Closest = nil
				local ClosetDistance = math.huge
				for _, v in pairs(Players:GetChildren()) do
					if v.Name ~= lp.Name and not v:GetAttribute("IslandRaiding") and not v:GetAttribute("PvpDisabled") then
						local Characters = Workspace.Characters:FindFirstChild(v.Name)
						if Characters then
							local hrp = Characters:FindFirstChild("HumanoidRootPart")
							local hum = Characters:FindFirstChildOfClass("Humanoid")
							if hrp and hum and hum.Health > 0 then
								local LevelCap = v.Data.Level.Value - lp.Data.Level.Value
								if LevelCap < 500 and LevelCap > -500 then
									if not CheckSafeZone(Characters) then
										local Distance = (hrp.Position - lp.Character.HumanoidRootPart.Position)
											.Magnitude
										if Distance < ClosetDistance then
											ClosetDistance = Distance
											Closest = hrp
										end
									end
								end
							end
						end
					end
				end
				if Closest then
					local targetChar = Closest.Parent
					local hum = targetChar:FindFirstChildOfClass("Humanoid")
					local targetHRP = Closest
					repeat
						task.wait()
						UtilQ:AutoHaki()
						UtilQ:EquipWeapon()
						Tween:topos(Closest.CFrame * CFrame.new(0, 8, 0) * CFrame.Angles(math.rad(-45), 0, 0), true)
						if targetHRP and targetHRP.Parent and hum and hum.Health > 0 then
							Aimbot = targetHRP.Position
						else
							Aimbot = nil
							break
						end
						UseAllSkill()
					until not Settings.AutoStartRaceV3 or not hum or hum.Health <= 0 or not Closest.Parent
					Aimbot = nil
				end
			elseif PlrData.Race.Value == "Skypiea" then
				local Closest = nil
				local closestDist = math.huge
				for _, v in pairs(Players:GetChildren()) do
					if v.Name ~= lp.Name and not v:GetAttribute("IslandRaiding") and not v:GetAttribute("PvpDisabled") and tostring(v.Data.Race.Value) == "Skypiea" then
						local char = Workspace.Characters:FindFirstChild(v.Name)
						if char then
							local hrp = char:FindFirstChild("HumanoidRootPart")
							local hum = char:FindFirstChildOfClass("Humanoid")
							if hrp and hum and hum.Health > 0 then
								local LevelCap = v.Data.Level.Value - lp.Data.Level.Value
								if LevelCap < 500 and LevelCap > -500 then
									if not CheckSafeZone(char) then
										local dist = (hrp.Position - lp.Character.HumanoidRootPart.Position).Magnitude
										if dist < closestDist then
											closestDist = dist
											Closest = hrp
										end
									end
								end
							end
						end
					end
				end
				if Closest then
					local targetChar = Closest.Parent
					local hum = targetChar:FindFirstChildOfClass("Humanoid")
					local targetHRP = Closest
					repeat
						task.wait()
						UtilQ:AutoHaki()
						UtilQ:EquipWeapon()
						Tween:topos(Closest.CFrame * CFrame.new(0, 8, 0) * CFrame.Angles(math.rad(-45), 0, 0), true)
						if targetHRP and targetHRP.Parent and hum and hum.Health > 0 then
							Aimbot = targetHRP.Position
						else
							Aimbot = nil
							break
						end
						UseAllSkill()
					until not Settings.AutoStartRaceV3 or not hum or hum.Health <= 0 or not Closest.Parent
					Aimbot = nil
				end
			else
				Module:SendNotify("Supports Rabbit/Human/Sky V3", "wait for me to update all v3, love from flazhy...", 8)
			end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoRaidFull", function()
		if Settings.Autostopraid then
			local FragsCap = tonumber(Settings.FragsCap) or 10000
			if PlrFragments.Value >= FragsCap then
				Module._AutoRaidToggle.Update(false)
				return
			end
		end
		if lp.PlayerGui.Main.TopHUDList.RaidTimer.Visible and lp:GetAttribute("IslandRaiding") then
			local Targets = {}
			for _, v in ipairs(Workspace.Enemies:GetChildren()) do
				if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 and lp:DistanceFromCharacter(v.HumanoidRootPart.Position) < 500 then
					table.insert(Targets, v)
				end
			end
			if #Targets > 0 then
				local IslandIndex = GameData:GetCurrentRaidIslandIndex()
				local CheckInstant = Settings.InstantKillLateIslands and IslandIndex and (IslandIndex == 4 or IslandIndex == 5)
				if CheckInstant then
					for _, v in ipairs(Targets) do v.Humanoid:ChangeState(Enum.HumanoidStateType.Dead) end
					task.wait(0.2)
				else
					local v = Targets[1]
					if v then
						SubFunc:Attack(v, true)
					end
				end
			else
				local island = GameData:GetRaidIslands()
				if island then
					Tween:topos(CFrame.new(island.Position + Vector3.new(0, 80, 0)), true)
				end
			end
		end
		if UtilQ:CheckToolName("Special Microchip") and not lp.PlayerGui.Main.TopHUDList.RaidTimer.Visible and not GameData:GetRaidIslands() and not lp:GetAttribute("IslandRaiding") then
			if Sea_2 then
				local Lab = Vector3.new(-6522, 308, -4658)
				Tween:topos(CFrame.new(Lab))
				if (HumanoidRootPart.Position - Lab).Magnitude <= 5 then
					fireclickdetector(Map["CircleIsland"].RaidSummon2.Button.Main.ClickDetector)
				end
			elseif Sea_3 then
				local Lab = Vector3.new(-5073, 315, -3153)
				Tween:topos(CFrame.new(Lab))
				if (HumanoidRootPart.Position - Lab).Magnitude <= 5 then
					fireclickdetector(Map["Boat Castle"].RaidSummon2.Button.Main.ClickDetector)
				end
			end
		elseif Settings.SelectRaid and Settings.AutoBuyChip and not UtilQ:CheckToolName("Special Microchip") and not lp:GetAttribute("IslandRaiding") then
			local _, fruitTool = UtilQ:Checkfruit()
			if Settings.AutoUnstoreBelowFruit and not fruitTool then
				local fruit = UtilQ:GetLowestFruit()
				if fruit then
					CommF_:InvokeServer("LoadFruit", fruit.StorageKey or fruit.Name)
					task.wait(0.5)
					_, fruitTool = UtilQ:Checkfruit()
				end
			end
			if fruitTool and fruitTool.Parent == lp.Backpack and lp.Character then
				local hum = lp.Character:FindFirstChildOfClass("Humanoid")
				if hum then hum:EquipTool(fruitTool) end
				task.wait(0.2)
			end
			CommF_:InvokeServer("RaidsNpc", "Check")
			CommF_:InvokeServer("RaidsNpc", "Select", Settings.SelectRaid)
			task.wait(1)
		end
	end, Sea_2 or Sea_3)
	local LastIslandIndex = 0
	RegisterFunction("AutoDungeonFull", function()
		local Dungeon = Map:FindFirstChild("Dungeon")
		if not Dungeon then return end
		local function GetCurrentIsland()
			local CurrentIsland, CurrentDist, CurrentIndex = nil, math.huge, 0
			local MyPos = HumanoidRootPart.Position
			for i = 1, 100 do
				local Island = Dungeon:FindFirstChild(tostring(i))
				if Island then
					local IslandPivot = Island:GetPivot().Position
					local HorizDist = math.sqrt((MyPos.X - IslandPivot.X) ^ 2 + (MyPos.Z - IslandPivot.Z) ^ 2)
					local Size = Island:GetExtentsSize()
					local Radius = math.max(Size.X, Size.Z) / 2 + 300
					if HorizDist < Radius and HorizDist < CurrentDist then
						CurrentDist = HorizDist
						CurrentIsland = Island
						CurrentIndex = i
					end
				end
			end
			return CurrentIsland, CurrentIndex
		end

		local function GetTargets(Island)
			local Targets = {}
			if not Island then return Targets end
			local Size = Island:GetExtentsSize()
			local Radius = math.max(Size.X, Size.Z) / 2 + 300
			local IslandCenter = Island:GetPivot().Position
			for _, v in ipairs(Workspace.Enemies:GetChildren()) do
				if v:IsDescendantOf(Workspace) and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 and v:FindFirstChild("HumanoidRootPart") and v.Name ~= "Blank Buddy" and not string.find(string.lower(v.Name), "shadow") then
					local HrpPos = v.HumanoidRootPart.Position
					local HorizDist = math.sqrt((IslandCenter.X - HrpPos.X) ^ 2 + (IslandCenter.Z - HrpPos.Z) ^ 2)
					if HorizDist < Radius then
						table.insert(Targets, v)
					end
				end
			end
			return Targets
		end

		local CurrentIsland, CurrentIndex = GetCurrentIsland()
		local Targets = GetTargets(CurrentIsland)
		if Settings.AutoDungeonShrine and CurrentIndex == LastIslandIndex then
			local Props = GameData:GetDungeonProps(CurrentIsland)
			if Props then
				local PropsPos = Props:GetPivot().Position
				if lp:DistanceFromCharacter(PropsPos) > 10 then
					Tween:topos(CFrame.new(PropsPos + Vector3.new(0, 5, 0)), true)
				else
					UseAllSkill()
				end
				return
			end
		end

		if #Targets == 0 then
			local SpawnWait = tick()
			repeat
				task.wait(0.5)
				CurrentIsland, CurrentIndex = GetCurrentIsland()
				Targets = GetTargets(CurrentIsland)
			until #Targets > 0 or (tick() - SpawnWait) > 2
		end

		if #Targets > 0 then
			LastIslandIndex = CurrentIndex
			local v = Targets[1]
			local Tool = lp.Character:FindFirstChildOfClass("Tool")
			local HrpPos = v and v:FindFirstChild("HumanoidRootPart") and v.HumanoidRootPart.Position
			local IslandCenter = CurrentIsland and CurrentIsland:GetPivot().Position or (HrpPos or Vector3.zero)
			local Offset = (v and HrpPos and HrpPos.Y > IslandCenter.Y + 100) and 0 or
				((Settings.DoubleAttack or Settings.FruitMagic) and 20 or (Tool and Tool.ToolTip == "Blox Fruit" and Tool.Name ~= "Ice-Ice" and Tool.Name ~= "Light-Light") and 20 or 30)
			if v and v.Parent and v:FindFirstChild("HumanoidRootPart") then
				Tween:topos(CFrame.new(v.HumanoidRootPart.Position + Vector3.new(0, Offset, 0)), true)
				UtilQ:EquipWeapon()
				UtilQ:AutoHaki()
				UtilQ:BringEnemies(v)
				SubFunc:Attack(v, true)
			end
		else
			if CurrentIndex <= LastIslandIndex then
				local Exit = GameData:GetDungeonIslands()
				if Exit and lp:DistanceFromCharacter(Exit.Position) > 20 then
					Tween:topos(CFrame.new(Exit.Position + Vector3.new(0, 10, 0)), true)
					task.wait(1)
				end
			end
		end
	end, true)
	RegisterFunction("AutoUnlockDifficulties", function()
		if Map:FindFirstChild("Dungeon") then return end
		pcall(function()
			ReplicatedStorage.DungeonShared.DataRemote:InvokeServer("TryUnlockDifficulty", "Simulation","Hard")
		end)
		pcall(function()
			ReplicatedStorage.DungeonShared.DataRemote:InvokeServer("TryUnlockDifficulty", "Simulation", "Challenge")
		end)
		pcall(function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("UnlockDifficulty") end)
		pcall(function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("UnlockNext") end)
		pcall(function() Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("Unlock") end)
		task.wait(5)
	end, true, true)
	RegisterFunction("AutoBuyTrinkets", function()
		pcall(function() ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("d") end)
		task.wait(1.5)
	end, true, true)
	RegisterFunction("AutoFuseTrinkets", function()
		local TrinketUIDs = {}
		local Success, Result = pcall(function()
			return Net3:RemoteFunction("GetAllItemValues"):InvokeServer()
		end)
		if Success and Result then
			for _, ItemData in next, Result do
				if (ItemData.Key == "AccessoryType" and ItemData.Value == "Trinket") or (ItemData.Key == "Type" and ItemData.Value == "Trinket") then
					if ItemData.NetworkedUID then
						table.insert(TrinketUIDs, ItemData.NetworkedUID)
					end
				end
			end
		end
		if #TrinketUIDs >= 3 then
			pcall(function()
				ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("a", TrinketUIDs[1], TrinketUIDs[2], TrinketUIDs[3])
			end)
		end
		task.wait(2)
	end, true, true)
	RegisterFunction("AutoRefineTrinkets", function()
		local TrinketUIDs = {}
		local Success, Result = pcall(function()
			return Net3:RemoteFunction("GetAllItemValues"):InvokeServer()
		end)
		if Success and Result then
			for _, ItemData in next, Result do
				if (ItemData.Key == "AccessoryType" and ItemData.Value == "Trinket") or (ItemData.Key == "Type" and ItemData.Value == "Trinket") then
					if ItemData.NetworkedUID then
						table.insert(TrinketUIDs, ItemData.NetworkedUID)
					end
				end
			end
		end
		if #TrinketUIDs >= 1 then
			pcall(function() ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("c", TrinketUIDs[1]) end)
		end
		task.wait(2)
	end, true, true)
	RegisterFunction("AutoScrapTrinkets", function()
		local TrinketUIDs = GetPlayerTrinketUIDs and GetPlayerTrinketUIDs() or {}
		if #TrinketUIDs > 3 then
			local ScrapBatch = {}
			for Index = 4, math.min(#TrinketUIDs, 10) do table.insert(ScrapBatch, TrinketUIDs[Index]) end
			if #ScrapBatch > 0 then
				pcall(function()
					ReplicatedStorage.Remotes.AccessoryInteract:InvokeServer("b",ScrapBatch)
				end)
			end
		end
		task.wait(3)
	end, true, true)
	RegisterFunction("AutoOpenColorsTask", function()
		local plrChar = lp.Character and lp.Character.PrimaryPart
		if plrChar then
			local positions = { { pos = Vector3.new(-5415, 314, -2212), color = "Pure Red" },
				{ pos = Vector3.new(-4972, 336, -3720),  color = "Snow White" },
				{ pos = Vector3.new(-5420, 1089, -2667), color = "Winter Sky" }
			}
			for _, v in next, positions do
				if lp:DistanceFromCharacter(v.pos) < 5 then
					ReplicatedStorage.Modules.Net["RF/FruitCustomizerRF"]:InvokeServer({
						["StorageName"] = v.color,
						["Type"] = "AuraSkin",
						["Context"] = "Equip"
					})
					break
				end
			end
		end
		if not Settings.AutoFarm and not Settings.AutoFarmBones and not Settings.AutoFarmPrince then
			local button = GameData:GetPathButton()
			if button then
				Tween:topos(button.CFrame)
			elseif not Settings.AutoRipIndra then
				Tween:topos(CFrame.new(-5119, 315, -2964))
			end
		end
	end, Sea_3)
	RegisterFunction("AutoVolcanicEvent", function()
		local PrehistoricIsland = Map:FindFirstChild("PrehistoricIsland")
		if not PrehistoricIsland then return end
		local Core = PrehistoricIsland:FindFirstChild("Core")
		if not Core then return end
		local LavaModel = Core:FindFirstChild("InteriorLava")
		if LavaModel then
			local Parent = LavaModel.Parent
			LavaModel:Destroy()
			if Parent and Parent ~= Core then
				Parent:Destroy()
			end
		end
		local VolcanoRocks = Core:FindFirstChild("VolcanoRocks")
		if VolcanoRocks and PrehistoricIsland then
			for _, v in ipairs(PrehistoricIsland:GetDescendants()) do
				local Name = string.lower(v.Name)
				if Name:find("lava") or Name:find("beam") then
					pcall(function() v:Destroy() end)
				end
			end
		end
		local ActivationPrompt = Core:FindFirstChild("ActivationPrompt")
		local Prompt = ActivationPrompt and ActivationPrompt:FindFirstChildOfClass("ProximityPrompt")
		if Prompt and Prompt.Enabled then
			if lp:DistanceFromCharacter(ActivationPrompt.CFrame.Position) <= 50 then
				ActivatePrompt(ActivationPrompt.ProximityPrompt)
			else
				Tween:topos(ActivationPrompt.CFrame)
			end
			return
		end
		if UtilQ:CheckMon("Lava Golem") then
			local v = UtilQ:GetEnemies("Lava Golem")
			if v then
				local GolemRoot = v:FindFirstChild("HumanoidRootPart")
				local GolemHumanoid = v:FindFirstChildOfClass("Humanoid")
				if GolemRoot then
					GolemRoot.Velocity = Vector3.zero
					GolemRoot.AssemblyLinearVelocity = Vector3.zero
				end
				if GolemHumanoid then
					GolemHumanoid.WalkSpeed = 0
					GolemHumanoid.JumpPower = 0
				end
				return SubFunc:Attack(v, true)
			end
		end
		local Rocks = false
		if VolcanoRocks then
			for _, v in pairs(VolcanoRocks:GetChildren()) do
				if v:FindFirstChild("VFXLayer") and v.VFXLayer.At0.Glow.Enabled == true then
					Rocks = true
					local VfxPos = v.VFXLayer.CFrame.Position
					local Mesh = PrehistoricIsland:FindFirstChild("Meshes/volcanoisland_Plane.005", true)
					local Direction = Mesh and (VfxPos - Mesh.Position).Unit
					local DirectPos = VfxPos + Direction * 30
					local Pos
					if Mesh and (DirectPos - Mesh.Position).Magnitude < 40 then
						local angle = math.atan2(Direction.Z, Direction.X) + tick() * 0.5
						Pos = VfxPos + Vector3.new(math.cos(angle) * 30, 5, math.sin(angle) * 30)
					else
						Pos = DirectPos
					end
					Tween:topos(CFrame.new(Pos), true)
					if lp:DistanceFromCharacter(VfxPos) <= 150 then
						if Settings.ShootGunVolcano then
							local Gun = Settings.SelectGunVolcano or "Skull Guitar"
							if not lp.Character:FindFirstChild(Gun) then
								local toolInBp = lp.Backpack:FindFirstChild(Gun) or
									lp.Backpack:FindFirstChild("Skull Guitar")
								if toolInBp and lp.Character:FindFirstChild("Humanoid") then
									lp.Character.Humanoid:EquipTool(toolInBp)
								else
									CommF_:InvokeServer("LoadItem", Gun)
								end
								task.wait(0.2)
							end
							UtilQ:EquipWeapon("Gun")
							task.wait(0.15)
							CustomShoot(VfxPos)
							local activeGun = lp.Character:FindFirstChildOfClass("Tool")
							if activeGun and activeGun:FindFirstChild("RemoteEvent") then
								pcall(function() activeGun.RemoteEvent:FireServer("TAP", VfxPos) end)
							end
						else
							Aimbot = VfxPos
							UseAllSkill()
							Aimbot = nil
						end
					end
					return
				end
			end
		end
		if not Rocks then
			local PrehistoricRelic = Core:FindFirstChild("PrehistoricRelic")
			if PrehistoricRelic and PrehistoricRelic:FindFirstChild("Shield") then
				Tween:topos(PrehistoricRelic.Shield.CFrame + Vector3.new(0, 3, 0), true)
				return
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoWhiteBelt", function()
		if lp:DistanceFromCharacter(Vector3.new(5867, 1208, 870)) <= 5 then
			Net["RF/InteractDragonQuest"]:InvokeServer({ ["NPC"] = "Dojo Trainer", ["Command"] = "ClaimQuest" }); task
				.wait(1)
			Net["RF/InteractDragonQuest"]:InvokeServer({ ["NPC"] = "Dojo Trainer", ["Command"] = "RequestQuest" }); task
				.wait(1)
		else
			Tween:topos(CFrame.new(5867, 1208, 870))
		end
		local MobName = CheckQuest()[1]
		if not MobName or MobName == "" then return end
		local mobs = UtilQ:GetEnemies(MobName)
		if mobs then
			return SubFunc:Attack(mobs)
		else
			UtilQ:MobsNextSpawn(MobName)
		end
		return
	end, Sea_3)
	RegisterFunction("AutoPurpleBelt", function()
		if lp:DistanceFromCharacter(Vector3.new(5867, 1208, 870)) <= 5 then
			Net["RF/InteractDragonQuest"]:InvokeServer({ ["NPC"] = "Dojo Trainer", ["Command"] = "ClaimQuest" }); task.wait(1)
			Net["RF/InteractDragonQuest"]:InvokeServer({ ["NPC"] = "Dojo Trainer", ["Command"] = "RequestQuest" }); task.wait(1)
		else
			Tween:topos(CFrame.new(5867, 1208, 870))
		end
		Functions["AutoTaskEliteHunter"].Call()
	end, Sea_3)
	RegisterFunction("AutoCollectBones", function()
		if lp:GetAttribute("PrehistoricIslandParticipant") then
			if Workspace:FindFirstChild("DinoBone") then
				for _, v in pairs(Workspace:GetChildren()) do
					if v.Name == "DinoBone" then
						Tween:topos(v.CFrame)
					end
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoCollectEgg", function()
		local Eggs = Map:FindFirstChild("PrehistoricIsland")
		if Eggs then
			local Core = Eggs:FindFirstChild("Core")
			if Core then Core = Core:FindFirstChild("SpawnedDragonEggs") end
			if Core and #Core:GetChildren() > 0 then
				for _, v in next, Core:GetChildren() do
					if v.Name == "DragonEgg" then
						local molten = v:FindFirstChild("Molten")
						if molten and molten:FindFirstChild("ProximityPrompt") then
							local prompt = molten.ProximityPrompt
							if prompt.Enabled then
								Tween:topos(molten.CFrame)
								ActivatePrompt(prompt)
							end
						end
					end
				end
			end
		end
	end, Sea_3)
	local BlazeTick = 1
	local BlazeLastSwitch = tick()
	RegisterFunction("AutoQuestBlaze", function()
		local Ember = Workspace:FindFirstChild("EmberTemplate")
		if Ember and Ember:FindFirstChild("Part") and Ember.Part.Position.Y > 10 then
			Tween:topos(Ember.Part.CFrame * CFrame.new(0, 3, 0), true)
			return
		end
		if not GameData.CurrentQuest or GameData:TaskDone() then
			local HasQuest, MobName, Progress, QuestType = GameData:CheckQuestStatus()
			if HasQuest then
				GameData.CurrentQuest = { HasQuest = HasQuest, Mobs = MobName, Progress = Progress, QuestType = QuestType }

			else
				GameData.CurrentQuest = nil
			end
		end
		if not GameData.CurrentQuest then
			Tween:topos(CFrame.new(5864, 1209, 808))
			return
		end
		if GameData.CurrentQuest.QuestType == 1 and (GameData.CurrentQuest.Mobs == "Hydra Enforcer" or GameData.CurrentQuest.Mobs == "Venomous Assailant") then
			local v = UtilQ:GetEnemies(GameData.CurrentQuest.Mobs)
			if v then
				return SubFunc:Attack(v, true)
			else
				UtilQ:MobsNextSpawn(GameData.CurrentQuest.Mobs)
			end
		elseif GameData.CurrentQuest.QuestType == 2 then
			local Ticks = {
				Vector3.new(5326.00, 1000.50, 441.52),
				Vector3.new(5344.88, 1000.50, 359.94),
				Vector3.new(5260.73, 1000.50, 345.50),
				Vector3.new(5237.99, 1000.50, 429.64)
			}
			if tick() - BlazeLastSwitch >= 2 then
				BlazeTick = (BlazeTick % #Ticks) + 1
				BlazeLastSwitch = tick()
			end
			local TargetPos = Ticks[BlazeTick]
			local PlayerPos = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			if not PlayerPos then return end
			local Distance = (PlayerPos.Position - TargetPos).Magnitude
			Tween:topos(CFrame.new(TargetPos + Vector3.new(0, 15, 0)), true)
			if Distance > 150 then return end
			local Gun = Settings.SelectGunBlaze or "Skull Guitar"
			if not lp.Character:FindFirstChild(Gun) and
			not (lp.Character:FindFirstChildOfClass("Tool") and
					lp.Character:FindFirstChildOfClass("Tool").ToolTip == "Gun") then
				local toolInBp = lp.Backpack:FindFirstChild(Gun) or lp.Backpack:FindFirstChild("Skull Guitar")
				if toolInBp and lp.Character:FindFirstChild("Humanoid") then
					lp.Character.Humanoid:EquipTool(toolInBp)
				else
					CommF_:InvokeServer("LoadItem", Gun)
				end
				task.wait(0.05)
			end
			UtilQ:EquipWeapon("Gun")
			CustomShoot(TargetPos)
			if not Settings.ShootGunBlaze then
				Aimbot = TargetPos
				UseAllSkill()
				Aimbot = nil
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoCollectFireFlowers", function()
		local flowers = Workspace:FindFirstChild("FireFlowers")
		if flowers then
			local fire = flowers:GetChildren()
			for i = 1, #fire do
				local part = fire[i]
				local model = part:IsA("Model")
				if model then model = part.PrimaryPart or part:FindFirstChildOfClass("MeshPart") end
				if model then
					if lp:DistanceFromCharacter(model.Position) > 3 then
						Tween:topos(model.CFrame)
					else
						ActivatePrompt(part.ProximityPrompt)
						task.wait(0.5)
					end
					return
				end
			end
		end
		local mobs = UtilQ:GetEnemies("Forest Pirate")
		if mobs then return SubFunc:Attack(mobs, true) end
		UtilQ:MobsNextSpawn("Forest Pirate")
		return
	end, Sea_3)
	RegisterFunction("AutoTrainGear", function()
		if lp.Character:FindFirstChild("RaceEnergy") and lp.Character:FindFirstChild("RaceTransformed") then
			if lp.Character.RaceEnergy.Value >= 1 and not lp.Character.RaceTransformed.Value then
				lp.Backpack.Awakening.RemoteFunction:InvokeServer({ [1] = true })
			end
		end
		if PlrData.Race.Value == "Draco" then
			CommF_:InvokeServer("UpgradeRace", "Buy", 2)
		else
			CommF_:InvokeServer("UpgradeRace", "Buy")
		end
		if Settings.TrainMethod == "Bones" then
			local bones = UtilQ:GetEnemies(Module.DataList.BonesList)
			if bones then return SubFunc:Attack(bones, true) end
			UtilQ:MobsNextSpawn("Reborn Skeleton")
		elseif Settings.TrainMethod == "Cakes" then
			local cakes = UtilQ:GetEnemies(Module.DataList.CakesList)
			if cakes then return SubFunc:Attack(cakes, true) end
			UtilQ:MobsNextSpawn("Baking Staff")
		end
		return
	end, Sea_3)
	RegisterFunction("TweenMGear", function()
		local MysticIsland = Map:FindFirstChild("MysticIsland")
		if MysticIsland then
			for _, v in next, MysticIsland:GetChildren() do
				if v.Name == "Part" and v:IsA("MeshPart") then
					Tween:topos(v.CFrame)
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoGetGhoulRace", function()
		if lp.Data.Race.Value == "Ghoul" then return nil end
		if UtilQ:CheckInventory("Material", "Ectoplasm") < 100 then
			local mobs = UtilQ:GetEnemies({ "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer" })
			if mobs then
				return SubFunc:Attack(mobs, true)
			else
				return UtilQ:MobsNextSpawn("Ship Deckhand")
			end
		else
			if UtilQ:CheckToolName("Hellfire Torch") then
				if lp:DistanceFromCharacter(Vector3.new(921, 125, 33453)) < 10 then
					CommF_:InvokeServer("Ectoplasm", "BuyCheck", 4)
					task.wait()
					CommF_:InvokeServer("Ectoplasm", "Buy", 4)
				else
					Tween:topos(CFrame.new(921, 125, 33453))
				end
			else
				if UtilQ:CheckMon("Cursed Captain") then
					local boss = UtilQ:GetEnemies("Cursed Captain")
					if boss then
						return SubFunc:Attack(boss)
					else
						return UtilQ:MobsNextSpawn("Cursed Captain")
					end
				else
					JoinAPI("CursedCaptain", 5)
				end
			end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoGetCyborgRace", function()
		if PlrData.Race.Value == "Cyborg" and CommF_:InvokeServer("CyborgTrainer", "Check") == 2 then return nil end

		local IsUnlocked = CommF_:InvokeServer("CyborgTrainer", "Check") == 1 or (Map.CircleIsland and Map.CircleIsland:FindFirstChild("RaidSummon") and Map.CircleIsland.RaidSummon:FindFirstChild("Button") and Map.CircleIsland.RaidSummon.Button:FindFirstChild("Main") and not Map.CircleIsland.RaidSummon.Button.Main.CanCollide)
		if IsUnlocked then
			if PlrFragments.Value >= 2500 then
				CommF_:InvokeServer("CyborgTrainer", "Buy")
			else
				Module:SendNotify("Auto Cyborg Race", "Not enough fragments to buy Cyborg", 10)
			end
			return
		end

		local FilePath = "Yellow Hub/" .. lp.Name .. "CyborgRace.json"
		if isfolder and makefolder and not isfolder("Yellow Hub") then
			makefolder("Yellow Hub")
		end

		local SavedState = nil
		local ReadPath = FilePath
		if isfile and not isfile(ReadPath) then ReadPath = "Quantum Onyx Hub/" .. lp.Name .. "CyborgRace.json" end
		if isfile and isfile(ReadPath) then
			local Success, Content = pcall(readfile, ReadPath)
			if Success and Content and Content ~= "" then
				SavedState = Content
			end
		end

		local function SaveState(State)
			if writefile then
				pcall(writefile, FilePath, tostring(State))
			end
		end

		local LabPos = Vector3.new(-5544, 229, -5938)

		if UtilQ:CheckToolName("Core Brain") then
			SaveState("Unlocked")
			local BrainTool = lp.Backpack:FindFirstChild("Core Brain") or
				(lp.Character and lp.Character:FindFirstChild("Core Brain"))
			if BrainTool and BrainTool.Parent == lp.Backpack and lp.Character:FindFirstChildOfClass("Humanoid") then
				lp.Character.Humanoid:EquipTool(BrainTool)
			end
			Tween:topos(CFrame.new(LabPos))
			if (HumanoidRootPart.Position - LabPos).Magnitude <= 8 then
				fireclickdetector(Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
				task.wait(0.5)
			end
			return
		end

		if SavedState == nil and not UtilQ:CheckToolName("Fist of Darkness") then
			Tween:topos(CFrame.new(LabPos))
			if (HumanoidRootPart.Position - LabPos).Magnitude <= 8 then
				fireclickdetector(Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
				task.wait(0.5)
				if lp.PlayerGui:FindFirstChild("Notifications") then
					for _, V in ipairs(lp.PlayerGui.Notifications:GetChildren()) do
						if V:IsA("TextLabel") and V.Text and V.Text ~= "" then
							local Txt = string.lower(V.Text)
							if Txt:find("core brain") or Txt:find("supply a <core brain>") or Txt:find("has been processed") then
								SaveState("Unlocked")
								SavedState = "Unlocked"
								break
							elseif Txt:find("microchip not found") then
								SaveState("Chest")
								SavedState = "Chest"
								break
							end
						end
					end
				end
			end
			return
		end

		if lp.PlayerGui:FindFirstChild("Notifications") then
			for _, V in ipairs(lp.PlayerGui.Notifications:GetChildren()) do
				if V:IsA("TextLabel") and V.Text and V.Text ~= "" then
					local Txt = string.lower(V.Text)
					if Txt:find("core brain") or Txt:find("supply a <core brain>") or Txt:find("has been processed") then
						SaveState("Unlocked")
						SavedState = "Unlocked"
					end
				end
			end
		end

		local SecretDoors = Map.CircleIsland and Map.CircleIsland:FindFirstChild("SecretLabDoors")
		local DoorsOpen = SavedState == "Unlocked" or (SecretDoors and SecretDoors:FindFirstChild("colormodel") and SecretDoors.colormodel.Color.G > SecretDoors.colormodel.Color.R)

		if not DoorsOpen then
			if not UtilQ:CheckToolName("Fist of Darkness") then
				Functions["AutoChest"].Call()
			else
				local FistTool = lp.Backpack:FindFirstChild("Fist of Darkness") or
					(lp.Character and lp.Character:FindFirstChild("Fist of Darkness"))
				if FistTool and FistTool.Parent == lp.Backpack and lp.Character:FindFirstChildOfClass("Humanoid") then
					lp.Character.Humanoid:EquipTool(FistTool)
				end
				Tween:topos(CFrame.new(LabPos))
				if (HumanoidRootPart.Position - LabPos).Magnitude <= 8 then
					fireclickdetector(Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
					SaveState("Unlocked")
					task.wait(0.5)
				end
			end
		else
			if UtilQ:CheckMon("Order") then
				local Boss = UtilQ:GetEnemies("Order")
				if Boss then
					return SubFunc:Attack(Boss)
				else
					Tween:topos(CFrame.new(-6300, 16, -4997))
				end
			elseif UtilQ:CheckToolName("Microchip") then
				local ChipTool = lp.Backpack:FindFirstChild("Microchip") or
					(lp.Character and lp.Character:FindFirstChild("Microchip"))
				if ChipTool and ChipTool.Parent == lp.Backpack and lp.Character:FindFirstChildOfClass("Humanoid") then
					lp.Character.Humanoid:EquipTool(ChipTool)
				end
				Tween:topos(CFrame.new(LabPos))
				if (HumanoidRootPart.Position - LabPos).Magnitude <= 8 then
					fireclickdetector(Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
					task.wait(1)
				end
			else
				if PlrFragments.Value >= 1000 then
					CommF_:InvokeServer("BlackbeardReward", "Microchip", "2")
					task.wait(1)
				else
					Module:SendNotify("Auto Cyborg Race", "Not enough fragments to buy Microchip", 10)
				end
			end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoLawRaid", function()
		if UtilQ:CheckMon("Order") then
			local boss = UtilQ:GetEnemies("Order")
			if boss then
				SubFunc:Attack(boss)
			else
				Tween:topos(CFrame.new(-6300, 16, -4997))
			end
			return
		end
		if not UtilQ:CheckMon("Order") and not UtilQ:CheckToolName("Microchip") then
			CommF_:InvokeServer("BlackbeardReward", "Microchip", "2")
		elseif not UtilQ:CheckMon("Order") and UtilQ:CheckToolName("Microchip") then
			local Lab = Vector3.new(-5544, 229, -5938)
			Tween:topos(CFrame.new(Lab))
			if (HumanoidRootPart.Position - Lab).Magnitude <= 5 then
				fireclickdetector(Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
			end
		elseif not CommF_:InvokeServer("BlackbeardReward", "Microchip", "1") then
			Module:SendNotify("Auto Law Raid", "Not Enough Frags", 8)
		end
	end, Sea_2)
	RegisterFunction("AutoBuyMelee", function()
		local MeleeData = Melees and Melees[Settings["SelectMelee"]]
		if not MeleeData then return end

		local CurrentSea = Sea_1 and 1 or Sea_2 and 2 or Sea_3 and 3 or 1
		if MeleeData.Sea and MeleeData.Sea ~= CurrentSea then return end

		local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not HRP then return end

		local NpcModel = DetectNpc(MeleeData.Npc)
		if not NpcModel then return end

		local Root = NpcModel:FindFirstChild("HumanoidRootPart") or NpcModel.PrimaryPart or NpcModel:FindFirstChildWhichIsA("BasePart")
		if not Root then return end

		if (HRP.Position - Root.Position).Magnitude > 15 then
			Tween:topos(Root.CFrame * CFrame.new(0, 0, -4), true)
		else
			local R = MeleeData.Remote
			if R then
				if typeof(R[1]) == "table" then
					for _, Args in next, R do
						CommF_:InvokeServer(unpack(Args))
						task.wait(0.15)
					end
				else
					CommF_:InvokeServer(unpack(R))
				end
			end
			task.wait(0.5)
		end
	end, true)
	RegisterFunction("Auto_Fishing", function()
		local function CanFish()
			return Settings.Auto_Fishing and not Module:GetSeaCombatTarget() and not (Settings.AutoSail and Module.SeaReturnToBoat)
		end
		if not CanFish() then return end
		local SelectedRod = Settings.SelectedRod
		if type(SelectedRod) == "number" then SelectedRod = (PreData.RodsList or {})[SelectedRod] end
		if type(SelectedRod) ~= "string" or SelectedRod == "" then return end
		local function Mouse(x, y, down)
			if down and not CanFish() then return end
			if down then Module.FishingInputPoint = Vector2.new(x, y) end
			VirtualInputManager:SendMouseButtonEvent(x, y, 0, down, game, 1)
			if not down then Module.FishingInputPoint = nil end
		end

		local okDC, DC = pcall(require, ReplicatedStorage:FindFirstChild("DialogueController"))
		if okDC and DC and DC.Active then
			local ok, state = pcall(DC.getActiveDialogue)
			if ok and state and state._pageStack then
				local page = state._pageStack[#state._pageStack]
				if page and page._options then
					for _, opt in ipairs(page._options) do
						local txt = string.lower(type(opt._text) == "table" and table.concat(opt._text, " ") or tostring(opt._text or ""))
						if txt:find("learn", 1, true) then
							pcall(DC.select, opt)
							task.wait(0.3)
							return
						end
					end
				end
			end
		end

		if not UtilQ:CheckToolName(SelectedRod) then
			pcall(function()
				local JobsRep = ReplicatedStorage:FindFirstChild("JobsReplicated") and require(ReplicatedStorage.JobsReplicated)
				if JobsRep and JobsRep.InvokeServer then
					JobsRep.InvokeServer("FishingNPC", "FirstTimeFreeRod")
				elseif Net3 then
					Net3:RemoteFunction("JobsRemoteFunction"):InvokeServer("FishingNPC", "FirstTimeFreeRod")
				end
			end)
			CommF_:InvokeServer("LoadItem", SelectedRod, { "Gear" })
		end

		if Settings.AutoCraftBait and Settings.SelectedBait then
			local BaitLoaded = false
			local Success, Result = pcall(function()
				return Net3:RemoteFunction("GetAllItemValues"):InvokeServer()
			end)
			if Success and Result then
				local Grouped = {}
				for _, Item in next, Result do
					local Key = tostring(Item.ItemId) .. "_" .. tostring(Item.NetworkedUID)
					Grouped[Key] = Grouped[Key] or { ItemId = Item.ItemId, Attributes = {} }
					if Item.Value ~= nil then
						Grouped[Key].Attributes[Item.Key] = Item.Value
					end
				end
				for _, Entry in next, Grouped do
					local ItemName = nil
					local MatchSuccess, Match = pcall(function()
						return ItemConfig.match(Entry.ItemId)
					end)
					if MatchSuccess and Match and Match:isOk() then
						local Data = Match:unwrap()
						if Data and Data.Index and Data.Index.DebugLabel then
							ItemName = tostring(Data.Index.DebugLabel)
						end
					end
					local CleanName = ItemName and (ItemName:match("^(.-)%s*%[") or ItemName)
					local Attr = Entry.Attributes
					if CleanName == Settings.SelectedBait and Attr.IsOwned == true and (Attr.Quantity or 0) > 0 then
						CommF_:InvokeServer("LoadItem", CleanName, { "Usables" })
						BaitLoaded = true
						task.wait(0.5)
						break
					end
				end
			end
			if not BaitLoaded then
				local CraftCheck = Net["RF/Craft"] and Net["RF/Craft"]:InvokeServer("Check", Settings.SelectedBait)
				if CraftCheck then
					Net["RF/Craft"]:InvokeServer("Craft", Settings.SelectedBait, 1, {})
					task.wait(1.5)
					CommF_:InvokeServer("LoadItem", Settings.SelectedBait, { "Usables" })
					task.wait(0.5)
				end
			end
		end

		if not CanFish() then return end
		UtilQ:EquipTool(SelectedRod)
		local Char = lp.Character or Character
		local Hrp = Char and Char:FindFirstChild("HumanoidRootPart")
		if not Hrp then return end

		local WaterLoc = GetWaterHeight(Hrp.Position)
		local Config = require(ReplicatedStorage.FishReplicated.FishingClient.Config)
		local MaxLaunch = (Config and Config.Rod and Config.Rod.MaxLaunchDistance) or 150
		local LookVec = Hrp.CFrame.LookVector
		local HeadPos = (Char:FindFirstChild("Head") and Char.Head.Position) or (Hrp.Position + Vector3.new(0, 2, 0))
		local _, HitX = Workspace:FindPartOnRayWithIgnoreList(Ray.new(HeadPos, LookVec * MaxLaunch * (0.5 + 100 / 201)),{ Char, Workspace.Characters, Workspace.Enemies })
		local _, HitZ = Workspace:FindPartOnRayWithIgnoreList(Ray.new((HitX or (Hrp.Position + LookVec * 40)) + Vector3.new(0, 3, 0), Vector3.new(0, -500, 0)),{ Char, Workspace.Characters, Workspace.Enemies })
		local CastLoc = Vector3.new(HitX and HitX.X or (Hrp.Position + LookVec * 40).X,math.max((HitZ and HitZ.Y) or WaterLoc, WaterLoc),HitX and HitX.Z or (Hrp.Position + LookVec * 40).Z)
		Settings.LastCastLocation = CastLoc

		local Rod = Char:FindFirstChild(SelectedRod)
		if not Rod then return end

		local ServerState = Rod:GetAttribute("ServerState")
		local ClientState = Rod:GetAttribute("State")
		local ReelingGui = lp.PlayerGui:FindFirstChild("Fishing_Reeling")
		local IsBiting = ServerState == "Biting" or ClientState == "Biting"

		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(800, 600)
		local defaultX = math.floor(vp.X * 0.5)
		local defaultY = math.floor(vp.Y * 0.5)

		if not CanFish() then return end
		local reelMethod = Settings.ReelMethod or "Legit"
		if ReelingGui and ReelingGui.Enabled then
			local Minigame = ReelingGui:FindFirstChild("Minigame")
			local Container = Minigame and Minigame:FindFirstChild("Container")
			local ReelZone = Container and Container:FindFirstChild("ReelZone")
			local Fish = Container and Container:FindFirstChild("Fish")
			local Treasure = Container and Container:FindFirstChild("Treasure")
			local Target = (Settings.AutoGetChest and Treasure and Treasure.Visible) and Treasure or Fish

			if reelMethod == "Bypass" then
				if ReelZone and Target and Target.Visible then
					local targetX = Target.Position.X.Scale + (Target.Size.X.Scale * 0.5)
					local reelX = ReelZone.Position.X.Scale + (ReelZone.Size.X.Scale * 0.5)
					local diff = targetX - reelX

					if diff > 0.03 then
						Mouse(0, 0, true)
					elseif diff < -0.03 then
						Mouse(0, 0, false)
					else
						Mouse(0, 0, true)
						task.wait(0.02)
						Mouse(0, 0, false)
					end
				else
					Mouse(0, 0, true)
					task.wait(0.05)
					Mouse(0, 0, false)
				end

				local FishingRequest = ReplicatedStorage:FindFirstChild("FishReplicated") and
					ReplicatedStorage.FishReplicated:FindFirstChild("FishingRequest")
				if FishingRequest then
					if Settings.AutoGetChest then
						pcall(function() FishingRequest:InvokeServer("Catch", 1, 1) end)
					else
						pcall(function() FishingRequest:InvokeServer("Catch", 1) end)
					end
				end
			else
				local clickX = defaultX
				local clickY = defaultY
				if Container and Container.AbsoluteSize.X > 0 and Container.AbsoluteSize.Y > 0 then
					local cPos = Container.AbsolutePosition
					local cSize = Container.AbsoluteSize
					clickX = math.floor(cPos.X + (cSize.X * 0.5))
					clickY = math.floor(cPos.Y + (cSize.Y * 0.5))
				end

				while ReelingGui and ReelingGui.Parent and ReelingGui.Enabled and CanFish() do
					Target = (Settings.AutoGetChest and Treasure and Treasure.Visible) and Treasure or Fish
					if ReelZone and Target and Target.Visible then
						local targetCenter = Target.AbsolutePosition.X + (Target.AbsoluteSize.X * 0.5)
						local reelCenter = ReelZone.AbsolutePosition.X + (ReelZone.AbsoluteSize.X * 0.5)
						local cWidth = (Container and Container.AbsoluteSize.X > 0) and Container.AbsoluteSize.X or 1
						local diff = (targetCenter - reelCenter) / cWidth

						if diff > 0.025 then
							Mouse(clickX, clickY, true)
						elseif diff < -0.025 then
							Mouse(clickX, clickY, false)
						else
							Mouse(clickX, clickY, true)
							task.wait(0.015)
							Mouse(clickX, clickY, false)
						end
					else
						Mouse(clickX, clickY, true)
						task.wait(0.03)
						Mouse(clickX, clickY, false)
					end
					task.wait(0.015)
				end
				Mouse(clickX, clickY, false)
			end
		elseif IsBiting then
			local clickX = (reelMethod == "Bypass") and 0 or defaultX
			local clickY = (reelMethod == "Bypass") and 0 or defaultY
			Mouse(clickX, clickY, true)
			task.wait(0.08)
			Mouse(clickX, clickY, false)
			task.wait(0.12)
		elseif ClientState == "ReeledIn" or ServerState == "ReeledIn" or not ServerState or ServerState == "Waiting" then
			local clickX = (reelMethod == "Bypass") and 0 or defaultX
			local clickY = (reelMethod == "Bypass") and 0 or defaultY
			Mouse(clickX, clickY, true)
			local startCast = tick()
			repeat
				task.wait(0.015)
				local CastMeter = (lp.Character and lp.Character:FindFirstChild("Fishing_Cast Meter")) or Workspace:FindFirstChild("Fishing_Cast Meter")
				local Bar = CastMeter and CastMeter:FindFirstChild("CastMeter") and CastMeter.CastMeter:FindFirstChild("Bar")
				local BarFill = Bar and Bar:FindFirstChild("Frame")
				if BarFill and BarFill.Size.Y.Scale >= 0.95 then
					break
				end
			until not CanFish() or tick() - startCast >= 1.2
			Mouse(clickX, clickY, false)
			task.wait(0.3)
		end
	end, true)
	local LastSlapTime = 0
	RegisterFunction("AutoSlap", function()
		local Gui = lp.PlayerGui:FindFirstChild("FishSlapMinigame")
		if Gui and Gui.Enabled then
			local Bar = Gui:FindFirstChild("Bar")
			local GreenZone = Bar and Bar:FindFirstChild("GreenZone")
			local Tick = Bar and Bar:FindFirstChild("Tick")
			local SlapButton = Gui:FindFirstChild("SlapButton")

			if GreenZone and Tick and SlapButton and (tick() - LastSlapTime >= 0.1) then
				local tickY = Tick.AbsolutePosition.Y + (Tick.AbsoluteSize.Y * 0.5)
				local greenY = GreenZone.AbsolutePosition.Y + (GreenZone.AbsoluteSize.Y * 0.5)
				local greenRange = GreenZone.AbsoluteSize.Y * 0.45

				if math.abs(tickY - greenY) <= greenRange then
					LastSlapTime = tick()
					if firesignal then
						firesignal(SlapButton.Activated)
					end
				end
			end
		end
	end, true)
	RegisterFunction("AutoMasterySwords", function()
		local Success, result = pcall(function()
			return Net3:RemoteFunction("GetAllItemValues"):InvokeServer()
		end)
		if not Success or not result then return end
		local grouped = {}
		for _, v in next, result do
			local key = tostring(v.ItemId) .. "_" .. tostring(v.NetworkedUID)
			grouped[key] = grouped[key] or {
				ItemId = v.ItemId,
				Attributes = {}
			}
			if v.Value ~= nil then
				grouped[key].Attributes[v.Key] = v.Value
			end
		end
		local swords = {}
		for _, v in next, grouped do
			local attr = v.Attributes
			if attr.IsOwned == true and attr.Mastery ~= nil then
				local MatchSuccess, match = pcall(function()
					return ItemConfig.match(v.ItemId)
				end)
				if MatchSuccess and match and match:isOk() then
					local data = match:unwrap()
					local label = tostring(data.Index.DebugLabel)
					local name = label:match("^(.-)%s*%[") or label
					local rarity = SwordData[name]
					if rarity then
						table.insert(swords, { Name = name, Mastery = attr.Mastery, Order = rarity.Order })
					end
				end
			end
		end
		table.sort(swords, function(a, b)
			if a.Order == b.Order then return a.Mastery < b.Mastery end
			return a.Order < b.Order
		end)
		for _, v in next, swords do
			if UtilQ:CheckToolName(v.Name) then
				if v.Mastery < Settings.SelectSwordMastery then return end
			end
		end
		for _, v in next, swords do
			if v.Mastery < Settings.SelectSwordMastery then
				if not UtilQ:CheckToolName(v.Name) then
					CommF_:InvokeServer("LoadItem", v.Name)
					task.wait(0.5)
				end
				return
			end
		end
	end, true, true)
	local LastTrialStart = 0
	local BoatIndex = 1
	local LastRaidMobSeen = 0
	local LastCDKNoti = 0
	local BoatPositions = { CFrame.new(-4602, 16, -2881),
		CFrame.new(-6126, 16, -2250),
		CFrame.new(3911, 7, -2582),
		CFrame.new(-426, 11, 5301)
	}

	local function CloseDialogueSafe()
		pcall(function()
			local dcMod = ReplicatedStorage:FindFirstChild("DialogueController")
			if dcMod then
				local req = require(dcMod)
				if req and type(req.close) == "function" then
					req.close()
				elseif req and req._Close and type(req._Close.Fire) == "function" then
					req._Close:Fire()
				end
			end
			if lp and lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("Main") and lp.PlayerGui.Main:FindFirstChild("Dialogue") then
				lp.PlayerGui.Main.Dialogue.Visible = false
			end
		end)
	end

	local function CheckCDKSword(name)
		if UtilQ:CheckToolName(name) then return true end
		if lp and lp.Backpack and lp.Backpack:FindFirstChild(name) then return true end
		if lp and lp.Character and lp.Character:FindFirstChild(name) then return true end
		local inv = Module:CheckInventory(name)
		if inv and (inv.IsOwned == true or (inv.Quantity and inv.Quantity > 0)) then return true end
		local moveset = UtilQ:CheckInventory("Moveset", name)
		if moveset ~= nil and moveset > 0 then return true end
		return false
	end

	local function GetCDKMastery(name)
		local moveset = UtilQ:CheckInventory("Moveset", name)
		if moveset and moveset > 0 then return moveset end
		local inv = Module:CheckInventory(name)
		if inv and inv.Mastery then return inv.Mastery end
		return 0
	end

	local function EquipCDKSword(name)
		if not UtilQ:CheckToolName(name) then
			CommF_:InvokeServer("LoadItem", name)
			task.wait(0.2)
		end
		if lp and lp.Backpack and lp.Backpack:FindFirstChild(name) then
			UtilQ:EquipTool(name)
		end
	end

	local function LightTorchDimension(dimensionFolder)
		if not dimensionFolder then return false end
		for _, idx in ipairs({ "1", "2", "3" }) do
			local torch = dimensionFolder:FindFirstChild("Torch" .. idx)
			if torch then
				local prompt = torch:FindFirstChildWhichIsA("ProximityPrompt", true)
				if prompt and prompt.Enabled then
					local tPos = torch:GetPivot().Position
					if lp:DistanceFromCharacter(tPos) > 12 then
						Tween:topos(torch:GetPivot() * CFrame.new(0, 0, 3), true)
						task.wait(0.15)
					end
					ActivatePrompt(prompt)
					task.wait(0.1)
					Tween:topos(torch:GetPivot() * CFrame.new(0, 25, 0), true)
					task.wait(0.25)
					return true
				end
			end
		end
		for _, x in ipairs(dimensionFolder:GetChildren()) do
			if x.Name:find("Torch") then
				local prompt = x:FindFirstChildWhichIsA("ProximityPrompt", true)
				if prompt and prompt.Enabled then
					local xPos = x:GetPivot().Position
					if lp:DistanceFromCharacter(xPos) > 12 then
						Tween:topos(x:GetPivot() * CFrame.new(0, 0, 3), true)
						task.wait(0.15)
					end
					ActivatePrompt(prompt)
					task.wait(0.1)
					Tween:topos(x:GetPivot() * CFrame.new(0, 25, 0), true)
					task.wait(0.25)
					return true
				end
			end
		end
		return false
	end

	RegisterFunction("AutoCDKQuest", function()
		if CheckCDKSword("Cursed Dual Katana") then
			if tick() - LastCDKNoti > 10 then
				LastCDKNoti = tick()
				Module:SendNotify("Auto CDK", "Cursed Dual Katana already obtained!", 5)
			end
			return
		end

		local hasTushita = CheckCDKSword("Tushita")
		local hasYama = CheckCDKSword("Yama")
		if not hasTushita or not hasYama then
			if tick() - LastCDKNoti > 6 then
				LastCDKNoti = tick()
				local missing = {}
				if not hasTushita then table.insert(missing, "Tushita") end
				if not hasYama then table.insert(missing, "Yama") end
				Module:SendNotify("Auto CDK", "Missing: " .. table.concat(missing, ", ") .. ". Obtain both swords first!", 5)
			end
			task.wait(1)
			return
		end

		local tushitaMastery = GetCDKMastery("Tushita")
		local yamaMastery = GetCDKMastery("Yama")
		if tushitaMastery < 350 or yamaMastery < 350 then
			if tick() - LastCDKNoti > 6 then
				LastCDKNoti = tick()
				local low = {}
				if tushitaMastery < 350 then table.insert(low, "Tushita (" .. tostring(tushitaMastery) .. "/350)") end
				if yamaMastery < 350 then table.insert(low, "Yama (" .. tostring(yamaMastery) .. "/350)") end
				Module:SendNotify("Auto CDK", "Mastery 350+ required: " .. table.concat(low, ", "), 5)
			end
			task.wait(1)
			return
		end

		local Progress = Module:CDKProgress()

		if Progress == "Start Yama" then
			EquipCDKSword("Yama")
			local Cursed = Map:FindFirstChild("Turtle") and Map.Turtle:FindFirstChild("Cursed")
			local Ped = Cursed and Cursed:FindFirstChild("Pedestal2")
			if Ped then
				if lp:DistanceFromCharacter(Ped.Position) <= 12 then
					local Prompt = Ped:FindFirstChildWhichIsA("ProximityPrompt", true)
					if Prompt and Prompt.Enabled then
						ActivatePrompt(Prompt)
					end
					CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
					CloseDialogueSafe()
					task.wait(0.5)
				else
					Tween:topos(Ped.CFrame)
				end
			else
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
				Tween:topos(CFrame.new(-12391.56, 600.24, -6500.53))
			end
		elseif Progress == "Pain Quest" then
			EquipCDKSword("Yama")
			if tick() - LastTrialStart > 10 then
				LastTrialStart = tick()
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
			end
			local Mob = UtilQ:GetEnemies("Forest Pirate") or UtilQ:GetEnemies("Jungle Pirate") or
				UtilQ:GetEnemies("Pirate Millionaire")
			if Mob and Mob:FindFirstChild("HumanoidRootPart") then
				Tween:topos(Mob.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3))
			else
				Tween:topos(CFrame.new(-13234, 520, -6800))
			end
		elseif Progress == "Haze Quest" then
			EquipCDKSword("Yama")
			local QuestHaze = lp:FindFirstChild("QuestHaze")
			if not QuestHaze then
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
				local Timeout = tick()
				repeat
					task.wait(0.3)
					QuestHaze = lp:FindFirstChild("QuestHaze")
				until QuestHaze or (tick() - Timeout) > 4 or not Settings.AutoCDKQuest
			end
			if QuestHaze then
				local Mob = GameData:HazeMobs()
				if Mob then
					SubFunc:Attack(Mob, true)
				else
					local Pos = GameData:HazePosition()
					if Pos then
						Tween:topos(CFrame.new(Pos + Vector3.new(0, 20, 0)))
					else
						Tween:topos(CFrame.new(-12391.56, 600.24, -6500.53))
					end
				end
			end
		elseif Progress == "Hell Quest" then
			EquipCDKSword("Yama")
			if tick() - LastTrialStart > 10 then
				LastTrialStart = tick()
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
			end
			local Hell = Workspace._WorldOrigin.Locations:FindFirstChild("Hell Dimension")
			local HellDimension = Map:FindFirstChild("HellDimension")
			local InHell = (Hell and lp:DistanceFromCharacter(Hell.Position) <= 1000) or (HellDimension and HellDimension:FindFirstChild("Exit") and lp:DistanceFromCharacter(HellDimension.Exit.Position) <= 1000)

			if InHell then
				if HellDimension and HellDimension:FindFirstChild("Exit") and HellDimension.Exit.BrickColor == BrickColor.new("Olivine") then
					if lp:DistanceFromCharacter(HellDimension.Exit.Position) <= 25 then
						pcall(function()
							firetouchinterest(HumanoidRootPart, HellDimension.Exit, 0)
							firetouchinterest(HumanoidRootPart, HellDimension.Exit, 1)
						end)
					end
					Tween:topos(HellDimension.Exit.CFrame)
					return
				end
				local Mob = GameData:GetNearest(200)
				if Mob and Mob:FindFirstChild("HumanoidRootPart") and Mob:FindFirstChildOfClass("Humanoid") and Mob:FindFirstChildOfClass("Humanoid").Health > 0 then
					SubFunc:Attack(Mob, false)
					SubFunc:AttackTarget(Mob)
				else
					local lit = LightTorchDimension(HellDimension)
					if not lit then
						local centerPos = (HellDimension and HellDimension:FindFirstChild("Exit") and HellDimension.Exit.Position) or (Hell and Hell.Position)
						if centerPos then
							Tween:topos(CFrame.new(centerPos + Vector3.new(0, 30, 0)), true)
						end
					end
				end
			else
				if UtilQ:CheckMon("Soul Reaper") then
					local Boss = UtilQ:GetEnemies("Soul Reaper")
					if Boss and Boss:FindFirstChild("HumanoidRootPart") then
						Tween:topos(Boss.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3))
						task.wait(0.2)
					end
				else
					local Value, _, Count = CommF_:InvokeServer("Bones", "Check")
					if Count and Count > 0 and Value and Value >= 50 then
						if UtilQ:CheckToolName("Hallow Essence") then
							UtilQ:EquipTool("Hallow Essence")
							Tween:topos(CFrame.new(-8932, 142, 6063))
						else
							if lp:DistanceFromCharacter(Vector3.new(-8934, 142, 6036)) <= 50 then
								CommF_:InvokeServer("Bones", "Buy", 1, 1)
							else
								Tween:topos(CFrame.new(-8934, 142, 6036))
							end
						end
					else
						local Essence = UtilQ:CheckToolName("Hallow Essence")
						if Essence then
							UtilQ:EquipTool("Hallow Essence")
							Tween:topos(CFrame.new(-8932, 142, 6063))
						else
							JoinAPI("SoulReaper", 2)
						end
					end
				end
			end
		elseif Progress == "Burn Yama Scroll" then
			local Cursed = Map:FindFirstChild("Turtle") and Map.Turtle:FindFirstChild("Cursed")
			local Ped = Cursed and Cursed:FindFirstChild("Pedestal2")
			if Ped then
				if lp:DistanceFromCharacter(Ped.Position) <= 12 then
					local Prompt = Ped:FindFirstChildWhichIsA("ProximityPrompt", true)
					if Prompt and Prompt.Enabled then
						ActivatePrompt(Prompt)
						CloseDialogueSafe()
					end
					CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
					task.wait(0.5)
				else
					Tween:topos(Ped.CFrame)
				end
			else
				Tween:topos(CFrame.new(-12391.56, 600.24, -6500.53))
			end
		elseif Progress == "Start Tushita" then
			EquipCDKSword("Tushita")
			local Cursed = Map:FindFirstChild("Turtle") and Map.Turtle:FindFirstChild("Cursed")
			local Ped = Cursed and Cursed:FindFirstChild("Pedestal1")
			if Ped then
				if lp:DistanceFromCharacter(Ped.Position) <= 12 then
					local Prompt = Ped:FindFirstChildWhichIsA("ProximityPrompt", true)
					if Prompt and Prompt.Enabled then
						ActivatePrompt(Prompt)
					end
					CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
					CloseDialogueSafe()
					task.wait(0.5)
				else
					Tween:topos(Ped.CFrame)
				end
			else
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
				Tween:topos(CFrame.new(-12391.07, 600.24, -6599.23))
			end
		elseif Progress == "Boat Quest" then
			EquipCDKSword("Tushita")
			if tick() - LastTrialStart > 10 then
				LastTrialStart = tick()
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
			end
			local TargetCF = BoatPositions[BoatIndex] or BoatPositions[1]
			if lp:DistanceFromCharacter(TargetCF.Position) > 15 then
				Tween:topos(TargetCF)
				local Dealer = Workspace.NPCs:FindFirstChild("Luxury Boat Dealer") or (ReplicatedStorage:FindFirstChild("NPCs") and ReplicatedStorage.NPCs:FindFirstChild("Luxury Boat Dealer"))
				if Dealer and lp:DistanceFromCharacter(Dealer:GetPivot().Position) <= 25 then
					pcall(function()
						CommF_:InvokeServer("CDKQuest", "BoatQuest", Dealer, "Check")
						CommF_:InvokeServer("CDKQuest", "BoatQuest", Dealer)
						CommF_:InvokeServer("CDKQuest", "BoatQuest", Dealer, "Pardon me...")
						CloseDialogueSafe()
					end)
				end
			else
				local Dealer = Workspace.NPCs:FindFirstChild("Luxury Boat Dealer") or (ReplicatedStorage:FindFirstChild("NPCs") and ReplicatedStorage.NPCs:FindFirstChild("Luxury Boat Dealer"))
				if Dealer then
					pcall(function()
						CommF_:InvokeServer("CDKQuest", "BoatQuest", Dealer, "Check")
						CommF_:InvokeServer("CDKQuest", "BoatQuest", Dealer)
						CommF_:InvokeServer("CDKQuest", "BoatQuest", Dealer, "Pardon me...")
						CloseDialogueSafe()
					end)
				end
				task.wait(1.5)
				BoatIndex = (BoatIndex % #BoatPositions) + 1
			end
		elseif Progress == "Raid Quest" then
			EquipCDKSword("Tushita")
			if tick() - LastTrialStart > 10 then
				LastTrialStart = tick()
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
			end
			local RaidMob = GameData:DetectPirateRaid()
			if RaidMob then
				LastRaidMobSeen = tick()
				SubFunc:Attack(RaidMob, true)
			else
				Tween:topos(CFrame.new(-5542, 330, -2971))
				if LastRaidMobSeen == 0 then
					LastRaidMobSeen = tick()
				end
			if tick() - LastRaidMobSeen > 35 then
					JoinAPI("pirate", 2)
					LastRaidMobSeen = tick()
				end
			end
		elseif Progress == "Heavenly Quest" then
			EquipCDKSword("Tushita")
			if tick() - LastTrialStart > 10 then
				LastTrialStart = tick()
				CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
			end
			local Heavenly = WorldOrigin.Locations:FindFirstChild("Heavenly Dimension")
			local HeavenlyDimension = Map:FindFirstChild("HeavenlyDimension")
			local InHeavenly = (Heavenly and lp:DistanceFromCharacter(Heavenly.Position) <= 1000) or (HeavenlyDimension and HeavenlyDimension:FindFirstChild("Exit") and lp:DistanceFromCharacter(HeavenlyDimension.Exit.Position) <= 1000)
			if InHeavenly then
				if HeavenlyDimension and HeavenlyDimension:FindFirstChild("Exit") and HeavenlyDimension.Exit.BrickColor == BrickColor.new("Cloudy grey") then
					if lp:DistanceFromCharacter(HeavenlyDimension.Exit.Position) <= 25 then
						pcall(function()
							firetouchinterest(HumanoidRootPart, HeavenlyDimension.Exit, 0)
							firetouchinterest(HumanoidRootPart, HeavenlyDimension.Exit, 1)
						end)
					end
					Tween:topos(HeavenlyDimension.Exit.CFrame)
					return
				end
				local Mob = GameData:GetNearest(200)
				if Mob and Mob:FindFirstChild("HumanoidRootPart") and Mob:FindFirstChildOfClass("Humanoid") and Mob:FindFirstChildOfClass("Humanoid").Health > 0 then
					SubFunc:Attack(Mob, false)
					SubFunc:AttackTarget(Mob)
				else
					local lit = LightTorchDimension(HeavenlyDimension)
					if not lit then
						local centerPos = (HeavenlyDimension and HeavenlyDimension:FindFirstChild("Exit") and HeavenlyDimension.Exit.Position) or (Heavenly and Heavenly.Position)
						if centerPos then
							Tween:topos(CFrame.new(centerPos + Vector3.new(0, 30, 0)), true)
						end
					end
				end
			else
				if UtilQ:CheckMon("Cake Queen") then
					local Boss = UtilQ:GetEnemies("Cake Queen")
					if Boss then SubFunc:Attack(Boss, true) end
				else
					UtilQ:MobsNextSpawn("Cake Queen")
				end
			end
		elseif Progress == "Burn Tushita Scroll" then
			local Cursed = Map:FindFirstChild("Turtle") and Map.Turtle:FindFirstChild("Cursed")
			local Ped = Cursed and Cursed:FindFirstChild("Pedestal1")
			if Ped then
				if lp:DistanceFromCharacter(Ped.Position) <= 12 then
					local Prompt = Ped:FindFirstChildWhichIsA("ProximityPrompt", true)
					if Prompt and Prompt.Enabled then
						ActivatePrompt(Prompt)
						CloseDialogueSafe()
					end
					CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
					task.wait(0.5)
				else
					Tween:topos(Ped.CFrame)
				end
			else
				Tween:topos(CFrame.new(-12391.07, 600.24, -6599.23))
			end
		elseif Progress == "Alucard Boss" then
			local Cursed = Map:FindFirstChild("Turtle") and Map.Turtle:FindFirstChild("Cursed")
			if not Cursed then
				Tween:topos(CFrame.new(-12389, 601, -6548))
			else
				local Gem = Cursed:FindFirstChild("PlacedGem")
				if Gem and Gem.Transparency == 0 then
					if not UtilQ:CheckMon("Cursed Skeleton Boss") then
						Tween:topos(CFrame.new(-12341.67, 603.35, -6550.61))
					else
						local Boss = UtilQ:GetEnemies("Cursed Skeleton Boss")
						if Boss then
							SubFunc:Attack(Boss, true)
						end
					end
				else
					local Pedestal3 = Cursed:FindFirstChild("Pedestal3")
					local Prompt = Pedestal3 and Pedestal3:FindFirstChildWhichIsA("ProximityPrompt", true)
					if Pedestal3 and Prompt then
						if lp:DistanceFromCharacter(Pedestal3.Position) <= 12 then
							if Prompt.Enabled then
								ActivatePrompt(Prompt)
							end
							CloseDialogueSafe()
						else
							Tween:topos(Pedestal3.CFrame)
						end
					else
						CommF_:InvokeServer("CDKQuest", "Alucard")
						CloseDialogueSafe()
						Tween:topos(CFrame.new(-12356.77, 600.24, -6551.03))
					end
				end
			end
		end
	end, Sea_3)
	local HornedQuest = CFrame.new(-11892, 931, -8761)
	RegisterFunction("GetRainbowHaki", function()
		for _, v in ipairs({ "Stone", "Hydra Leader", "Kilo Admiral", "Captain Elephant", "Beautiful Pirate" }) do
			if VerifyQuest(v) then
				local Boss = UtilQ:GetEnemies(v)
				if Boss then
					return SubFunc:Attack(Boss)
				else
					UtilQ:MobsNextSpawn(v)
					return
				end
			end
		end
		if lp:DistanceFromCharacter(HornedQuest.Position) <= 10 then
			CommF_:InvokeServer("HornedMan", "Bet")
		else
			Tween:topos(HornedQuest)
		end
		return
	end, Sea_3)
	RegisterFunction("CompleteCitizenQuest", function()
		local progress = CommF_:InvokeServer("CitizenQuestProgress")
		if progress then
			local treasure = progress["FoundTreasure"]
			local bandits = progress["KilledBandits"]
			local boss = progress["KilledBoss"]
			if treasure then return nil end
			if boss then
				Tween:topos(CFrame.new(-12512, 340, -9872))
				return true
			end
			if not bandits then
				if VerifyQuest({ "Forest Pirate", "Forest Pirates" }) then
					local mobs = UtilQ:GetEnemies("Forest Pirate")
					if mobs then
						return SubFunc:Attack(mobs, true)
					else
						Tween:topos(CFrame.new(-13497, 391, -7909))
					end
				else
					if lp:DistanceFromCharacter(Vector3.new(-12445, 332, -7676)) <= 8 then
						CommF_:InvokeServer("StartQuest", "CitizenQuest", 1)
					else
						Tween:topos(CFrame.new(-12445, 332, -7676))
					end
				end
			else
				local Captain = UtilQ:GetEnemies("Captain Elephant")
				if VerifyQuest("Captain Elephant") then
					if Captain then
						return SubFunc:Attack(Captain)
					else
						Tween:topos(CFrame.new(-13382, 367, -8539))
					end
				else
					if lp:DistanceFromCharacter(Vector3.new(-12445, 332, -7676)) <= 8 then
						CommF_:InvokeServer("CitizenQuestProgress", "Citizen")
					else
						Tween:topos(CFrame.new(-12445, 332, -7676))
					end
				end
			end
		end
		return
	end, Sea_3)
	RegisterFunction("AutoFullyPullLever", function()
		local Check = CommF_:InvokeServer("RaceV4Progress", "Check")
		if Check == 1 then
			CommF_:InvokeServer("RaceV4Progress", "Begin")
		elseif Check == 2 then
			if UtilQ:GetDistance(CFrame.new(28610, 14897, 106)) > 500 then
				Tween:topos(CFrame.new(28610, 14897, 106))
				return
			else
				if UtilQ:GetDistance(CFrame.new(28610, 14897, 107)) < 20 then
					task.wait(1)
					CommF_:InvokeServer("RaceV4Progress", "TeleportBack")
					task.wait(0.5)
					Tween:topos(CFrame.new(2956, 2282, -7216))
					CommF_:InvokeServer("RaceV4Progress", "Teleport")
				end
				return
			end
		elseif Check == 3 then
			CommF_:InvokeServer("RaceV4Progress", "Continue")
		elseif Map:FindFirstChild("MysticIsland") and not CommF_:InvokeServer("CheckTempleDoor") then
			if (Lighting.ClockTime > 16 or Lighting.ClockTime < 5) then
				local MiragePoint = CFrame.new(Map.MysticIsland.Center.Position.X, 500,Map.MysticIsland.Center.Position.Z)
				Tween:topos(MiragePoint, true)
				local Bluegear = false
				for _, v in pairs(Map.MysticIsland:GetChildren()) do
					if v.Name == "Part" and v:IsA("MeshPart") and v.Transparency == 0 then
						Bluegear = v
					end
				end
				if not Bluegear then
					if UtilQ:GetDistance(MiragePoint) < 200 then
						Workspace.CurrentCamera.CFrame = CFrame.lookAt(Workspace.CurrentCamera.CFrame.p,Workspace.CurrentCamera.CFrame.p + Lighting:GetMoonDirection() * 100)
						task.wait(0.5)
						ReplicatedStorage.Remotes.CommE:FireServer("ActivateAbility")
					end
				else
					Tween:topos(Bluegear.CFrame)
				end
			end
		elseif CommF_:InvokeServer("CheckTempleDoor") then
			if UtilQ:GetDistance(CFrame.new(28575, 14937, 72)) > 10 then
				Tween:topos(CFrame.new(28575, 14937, 72))
			else
				ActivatePrompt(Map["Temple of Time"].Lever.Prompt.ProximityPrompt)
			end
		end
	end, Sea_3)
	RegisterFunction("AutoKenV2", function()
		local progress = CommF_:InvokeServer("CitizenQuestProgress")
		if not progress["FoundTreasure"] then
			Functions["CompleteCitizenQuest"].Call()
		end
		if not UtilQ:CheckToolName("Fruit Bowl") then
			if not UtilQ:CheckToolName("Apple") then
				for _, v in pairs(Workspace:GetChildren()) do
					if v.Name == "Apple" then
						Tween:topos(CFrame.new(v.Handle.Position))
						task.wait()
					end
				end
			elseif not UtilQ:CheckToolName("Banana") then
				for _, v in pairs(Workspace:GetChildren()) do
					if v.Name == "Banana" then
						Tween:topos(CFrame.new(v.Handle.Position))
						task.wait()
					end
				end
			elseif not UtilQ:CheckToolName("Pineapple") then
				for _, v in pairs(Workspace:GetChildren()) do
					if v.Name == "Pineapple" then
						Tween:topos(CFrame.new(v.Handle.Position))
					end
				end
			end
			if UtilQ:CheckToolName("Banana") and UtilQ:CheckToolName("Apple") and UtilQ:CheckToolName("Pineapple") then
				Tween:topos(CFrame.new(-12445, 332, -7673))
				CommF_:InvokeServer("CitizenQuestProgress", "Citizen")
			end
		end
		if UtilQ:CheckToolName("Fruit Bowl") then
			Tween:topos(CFrame.new(-10920, 624, -10267))
			task.wait(0.5)
			CommF_:InvokeServer("KenTalk2", "Start")
			task.wait(0.1)
			CommF_:InvokeServer("KenTalk2", "Buy")
		end
	end, Sea_3)
	RegisterFunction("AutoDeathStep", function()
		if UtilQ:CheckToolName("Death Step") then return end
		local BlackLeg = UtilQ:CheckToolName("Black Leg")
		if not BlackLeg or BlackLeg.Level.Value < 400 then
			Settings["SelectMelee"] = "Black Leg"
			Functions["AutoBuyMelee"].Call()
			if BlackLeg and BlackLeg.Level.Value < 400 then
				local v = UtilQ:GetEnemies({ "Arctic Warrior", "Snow Lurker" })
				if v then
					return SubFunc:Attack(v)
				else
					UtilQ:MobsNextSpawn("Arctic Warrior")
				end
			end
			return
		end
		Settings["SelectMelee"] = "Death Step"
		Functions["AutoBuyMelee"].Call()
		if Workspace.Map.IceCastle.Hall.LibraryDoor.PhoeyuDoor.Transparency == 0 then
			if UtilQ:CheckToolName("Library Key") then
				Tween:topos(CFrame.new(6371, 297, -6841))
				task.wait(0.3)
				CommF_:InvokeServer("BuyDeathStep")
			else
				local Admiral = UtilQ:GetEnemies("Awakened Ice Admiral")
				if Admiral then
					return SubFunc:Attack(Admiral)
				else
					Tween:topos(CFrame.new(5669, 29, -6483))
				end
			end
		end
		return
	end, Sea_2)
	RegisterFunction("AutoSharkmanKarate", function()
		if UtilQ:CheckToolName("Sharkman Karate") then return end
		local FishmanKarate = UtilQ:CheckToolName("Fishman Karate")
		if not FishmanKarate or FishmanKarate.Level.Value < 400 then
			Settings["SelectMelee"] = "Fishman Karate"
			Functions["AutoBuyMelee"].Call()
			if FishmanKarate and FishmanKarate.Level.Value < 400 then
				local v = UtilQ:GetEnemies("Water Fighter")
				if v then
					return SubFunc:Attack(v)
				else
					UtilQ:MobsNextSpawn("Water Fighter")
				end
			end
			return
		end
		local BuyResult = CommF_:InvokeServer("BuySharkmanKarate")
		if type(BuyResult) == "string" and BuyResult:find("keys") then
			if UtilQ:CheckToolName("Water Key") then
				Tween:topos(CFrame.new(-2605, 239, -10315))
				task.wait(0.3)
				CommF_:InvokeServer("BuySharkmanKarate")
			else
				local v = UtilQ:GetEnemies("Tide Keeper")
				if v then
					return SubFunc:Attack(v)
				else
					Tween:topos(CFrame.new(-3054, 237, -10145))
				end
			end
		else
			Settings["SelectMelee"] = "Sharkman Karate"
			Functions["AutoBuyMelee"].Call()
		end
		return
	end, Sea_2)
	RegisterFunction("AutoElectricClaw", function()
		if UtilQ:CheckToolName("Electric Claw") then return end
		local Electro = UtilQ:CheckToolName("Electro")
		if not Electro or Electro.Level.Value < 400 then
			Settings["SelectMelee"] = "Electro"
			Functions["AutoBuyMelee"].Call()
			if Electro and Electro.Level.Value < 400 then
				local v = UtilQ:GetEnemies("Fishman Raider")
				if v then
					return SubFunc:Attack(v)
				else
					UtilQ:MobsNextSpawn("Fishman Raider")
				end
			end
			return
		end
		local StartResult = CommF_:InvokeServer("BuyElectricClaw", "Start")
		if StartResult == nil then
			Tween:topos(CFrame.new(-12548, 337, -7481))
			task.wait(0.3)
		else
			Settings["SelectMelee"] = "Electric Claw"
			Functions["AutoBuyMelee"].Call()
		end
		return
	end, Sea_3)
	RegisterFunction("AutoDragonTalon", function()
		if UtilQ:CheckToolName("Dragon Talon") then return end
		local DragonClaw = UtilQ:CheckToolName("Dragon Claw")
		if not DragonClaw or DragonClaw.Level.Value < 400 then
			Settings["SelectMelee"] = "Dragon Claw"
			Functions["AutoBuyMelee"].Call()
			if DragonClaw and DragonClaw.Level.Value < 400 then
				local v = UtilQ:GetEnemies("Reborn Skeleton")
				if v then
					return SubFunc:Attack(v, true)
				else
					UtilQ:MobsNextSpawn("Reborn Skeleton")
				end
			end
			return
		end
		if not UtilQ:CheckToolName("Fire Essence") then
			CommF_:InvokeServer("Bones", "Buy", 1, 1)
			task.wait(0.1)
		else
			Settings["SelectMelee"] = "Dragon Talon"
			Functions["AutoBuyMelee"].Call()
		end
		return
	end, Sea_3)
	RegisterFunction("AutoSharkAnchor", function()
		if not Module:CanRunWorker("AutoSharkAnchor") then return end
		if Enemies:FindFirstChild("Terrorshark") then
			for _, v in pairs(Enemies:GetChildren()) do
				if v.Name == "Terrorshark" then
					if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
						repeat
							task.wait()
							local Tool = lp.Character and lp.Character:FindFirstChildOfClass("Tool")
							local Offset = (Tool and Tool.ToolTip == "Blox Fruit" and Tool.Name ~= "Ice-Ice" and Tool.Name ~= "Light-Light") and 16 or 40
							task.wait()
							UtilQ:AutoHaki()
							UtilQ:EquipWeapon()
							local DodgeOffset
							if v.HumanoidRootPart.CFrame.Y > -3 then
								DodgeOffset = CFrame.new(0, 260, 0)
							elseif GameData:TerrorDodge() then
								DodgeOffset = CFrame.new(0, 250, 40)
							else
								DodgeOffset = CFrame.new(0, Offset, 0)
							end
							Tween:topos(v.HumanoidRootPart.CFrame * DodgeOffset, true)
							Aimbot = v.HumanoidRootPart.Position
							UseAllSkill()
							Aimbot = nil
							SubFunc:Attack(v, false, true)
						until not Settings.AutoSharkAnchor or not v.Parent or v.Humanoid.Health <= 0
					end
				end
			end
		else
			SubFunc:AutoBoatSail(CFrame.new(-10000000, 31, 37016.25))
		end
	end, Sea_3)
	RegisterFunction("Tweenfruit", function()
		local ClosestFruit = nil
		local MinDist = math.huge

		for _, Obj in ipairs(Workspace:GetChildren()) do
			if Obj:IsA("Model") and Obj.Name:find("Fruit") and Obj.Name ~= "Fruit1" then
				local Handle = Obj:FindFirstChild("Handle") or Obj:FindFirstChildWhichIsA("BasePart")
				if Handle then
					local Dist = HumanoidRootPart and (Handle.Position - HumanoidRootPart.Position).Magnitude or 0
					if Dist < MinDist then
						MinDist = Dist
						ClosestFruit = Handle
					end
				end
			end
		end

		if ClosestFruit then
			Tween:topos(ClosestFruit.CFrame)
		elseif Settings.HopIfNoFruit then
			ServerHop()
		end
	end, true)
	local LastNoBerryTick = nil
	RegisterFunction("AutoBerrySafe", function()
		local TargetBush, TargetSlot, TargetCF = nil, nil, nil
		local ClosestDist = math.huge

		for _, BushConf in ipairs(CollectionService:GetTagged("BerryBush")) do
			local ParentBush = BushConf.Parent
			if ParentBush and ParentBush:IsDescendantOf(Workspace) then
				local BushCF = ParentBush:GetAttribute("CFrame") or (ParentBush:IsA("Model") and ParentBush:GetPivot())
				for SlotName, BerryName in pairs(BushConf:GetAttributes()) do
					if type(BerryName) == "string" and #BerryName > 0 and SlotName:sub(1, 12) == "_BerryCFrame" then
						local RelCF = ParentBush:GetAttribute(SlotName)
						local WorldCF = BushCF and RelCF and BushCF:ToWorldSpace(RelCF)
						if WorldCF then
							local Dist = HumanoidRootPart and (WorldCF.Position - HumanoidRootPart.Position).Magnitude or 0
							if Dist < ClosestDist then
								ClosestDist = Dist
								TargetBush = ParentBush
								TargetSlot = SlotName
								TargetCF = WorldCF
							end
						end
					end
				end
			end
		end

		if TargetBush and TargetSlot and TargetCF then
			LastNoBerryTick = nil
			Tween:topos(TargetCF)
			if HumanoidRootPart and (TargetCF.Position - HumanoidRootPart.Position).Magnitude <= 60 then
				_spawn(function()
					local ClaimRemote = Net:FindFirstChild("RF/ClaimBerry")
					if ClaimRemote then
						ClaimRemote:InvokeServer(TargetBush.Name, TargetSlot)
					end
				end)
			end
		elseif Settings.HopIfNoBerries then
			if not LastNoBerryTick then
				LastNoBerryTick = tick()
			elseif tick() - LastNoBerryTick >= 5 then
				local HopDelay = (Settings and tonumber(Settings.HopDelay)) or 10
				if Module and Module.SendNotify then
					Module:SendNotify("Berry Farm","No Berries found in server. Hopping in " .. tostring(math.floor(HopDelay)) .. "s...",math.min(math.floor(HopDelay), 5))
				end
				ServerHop(HopDelay)
				task.wait(HopDelay + 5)
			end
		else
			LastNoBerryTick = nil
		end
	end, true)
	RegisterFunction("AutoKillLeviathan", function()
		if not Module:CanRunWorker("AutoKillLeviathan") then return end
		for _, v in ipairs(SeaBeasts:GetChildren()) do
			if v.Name == "Leviathan Segment" and v:FindFirstChild("HumanoidRootPart") then
				local Teset = v.HumanoidRootPart.CFrame * CFrame.new(0, 21, 0)
				Tween:topos(Teset, true)
				UtilQ:AutoHaki()
				if (lp.Character.HumanoidRootPart.Position - v.HumanoidRootPart.Position).Magnitude < 150 then
					AimbotMob = v.HumanoidRootPart
					UseAllSkill()
					AimbotMob = nil
				end
				return
			end
		end
		for _, v in ipairs(SeaBeasts:GetChildren()) do
			if v.Name == "Leviathan" and v:FindFirstChild("Head") then
				local Teset = CFrame.new(v.Head.Position.X, 60, v.Head.Position.Z)
				Tween:topos(Teset, true)
				UtilQ:AutoHaki()
				if (lp.Character.HumanoidRootPart.Position - v.Head.Position).Magnitude < 150 then
					AimbotMob = v.Head
					UseAllSkill()
					AimbotMob = nil
				end
				return
			end
		end
	end, Sea_3)
	RegisterFunction("AutoShootHeart", function()
		if not Module:CanRunWorker("AutoShootHeart") then return end
		local char = lp.Character
		local myHum = char and char:FindFirstChildOfClass("Humanoid")
		local myRoot = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
		if not char or not myHum or myHum.Health <= 0 or not myRoot then return end

		local FrozenHeart = Workspace.Map and Workspace.Map:FindFirstChild("FrozenHeart")
		if not FrozenHeart then return end

		local Inside = FrozenHeart:FindFirstChild("Inside")
		if Inside and Inside:GetAttribute("Harpooned") then
			if Module and Module.SendNotify then
				Module:SendNotify("Heart Leviathan", "Successfully fired harpoon at Heart Leviathan!", 5)
			end
			task.wait(3)
			return
		end

		local Boat = GetSelectedBoat()
		if not Boat or not IsBoatAlive(Boat) then
			local dockCF = GetNearestBoatDealerCF()
			if dockCF and myRoot and (myRoot.Position - dockCF.Position).Magnitude <= 25 then
				BuyBoatSafe(Settings.BoatSelected or "Beast Hunter")
			elseif dockCF then
				Tween:topos(dockCF)
			end
			return
		end

		NoclipBoat(Boat)

		local Seat = Boat:FindFirstChildWhichIsA("VehicleSeat", true) or Boat:FindFirstChild("VehicleSeat", true) or Boat:FindFirstChildWhichIsA("Seat", true)
		local Cube = FrozenHeart:FindFirstChild("Cube")
		if not Cube then return end

		local TargetCF = CFrame.new(Cube.Position.X, Boat:GetPivot().Position.Y, Cube.Position.Z) * CFrame.new(0, 0, 300)
		local FacingCF = TargetCF * CFrame.Angles(0, math.rad(360), 0)

		if not myHum.Sit then
			Tween:StopBoatTween()
			if Seat and Seat:IsA("BasePart") then
				local distToSeat = (myRoot.Position - Seat.Position).Magnitude
				if distToSeat <= 15 then
					Tween:StopTween()
					myRoot.CFrame = Seat.CFrame * CFrame.new(0, 1.2, 0)
					myRoot.AssemblyLinearVelocity = Vector3.zero
					myRoot.AssemblyAngularVelocity = Vector3.zero
					pcall(function() Seat:Sit(myHum) end)
					task.wait(0.2)
				else
					Tween:topos(Seat.CFrame * CFrame.new(0, 1.5, 0))
					task.wait(0.2)
				end
			end
			return
		end

		Tween:StopTween()

		if Seat and (FacingCF.Position - Seat.Position).Magnitude > 5 then
			local StartSeatCF = Seat.CFrame
			local Steps = 15
			for i = 1, Steps do
				if not Module:CanAutoDrive() or not Seat or not Seat.Parent then break end
				Seat.CFrame = StartSeatCF:Lerp(FacingCF, i / Steps)
				task.wait(0.02)
			end
			if Module:CanAutoDrive() and Seat and Seat.Parent then Seat.CFrame = FacingCF end
			task.wait(0.5)
		else
			local Harpoon = Boat:FindFirstChild("Harpoon")
			if Harpoon then
				local HarpoonSeat = Harpoon:FindFirstChild("Seat")
				if myHum.SeatPart and myHum.SeatPart.Parent and myHum.SeatPart.Parent.Name == "Harpoon" then
					if CommF_ then
						CommF_:InvokeServer("FireHarpoon",0.7853981633974483,4.4342573293783646E-4,Harpoon,Workspace:GetServerTimeNow())
					end
				elseif HarpoonSeat and HarpoonSeat:IsA("BasePart") then
					Tween:topos(HarpoonSeat.CFrame * CFrame.new(0, 1.5, 0))
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoSail", function()
		if not Module:CanRunWorker("AutoSail") then return end
		local char = lp.Character
		local myHum = char and char:FindFirstChildOfClass("Humanoid")
		local myRoot = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
		if not char or not myHum or myHum.Health <= 0 or not myRoot then
			return
		end

		if not Settings.AutoSail then return end
		local ActiveTarget, ActiveType = Module:GetSeaCombatTarget()
		if ActiveTarget then
			Module.SeaReturnToBoat = true
			Tween:StopBoatTween()
			if not Module.SeaWasInCombat then Module:ClearBoatProtection() end
			Module.SeaWasInCombat = true
			local Point = Module.FishingInputPoint
			if Point then
				pcall(function() VirtualInputManager:SendMouseButtonEvent(Point.X, Point.Y, 0, false, game, 1) end)
				Module.FishingInputPoint = nil
			end
			if Humanoid and Humanoid.Sit then
				Humanoid.Sit = false
				task.wait(0.05)
			end

			if not Settings.AutoSail or not Settings.AutoFarmSeaEvents then return end
			UtilQ:AutoHaki()

			if ActiveType == "SeaBeast" then
				if Settings.UseDragonSforSeabeasts then
					UtilQ:EquipWeapon("Gun")
				else
					UtilQ:EquipWeapon()
				end

				local Root = ActiveTarget:FindFirstChild("HumanoidRootPart") or ActiveTarget:FindFirstChildWhichIsA("BasePart")
				if Root then
					GameData:HookSeabeastAnimations(ActiveTarget)
					local map = workspace:FindFirstChild("Map")
					local WaterPlane = map and map:FindFirstChild("WaterBase-Plane")
					local WaterY = WaterPlane and WaterPlane:IsA("BasePart") and WaterPlane.Position.Y or 0
					local IsDodge = Settings.DodgefSeabeast and GameData:DodgeSeabeast()
					local SafeHeight = IsDodge and 650 or 220
					local SafeZ = IsDodge and 50 or 25

					if (Vector3.new(0, Root.Position.Y, 0) - Vector3.new(0, WaterY, 0)).Magnitude <= 175 then
						Tween:topos(Root.CFrame * CFrame.new(0, SafeHeight, SafeZ), true)
					else
						Tween:topos(CFrame.new(Root.Position.X, WaterY + SafeHeight, Root.Position.Z), true)
					end

					if Settings.UseDragonSforSeabeasts then
						FastAttack.CurrentTarget(ActiveTarget)
						ShootGun()
					else
						Aimbot = Root.Position
						UseAllSkill(true)
						Aimbot = nil
					end
				end
			elseif ActiveType == "PirateBrigade" or ActiveType == "PirateGrandBrigade" or ActiveType == "Pirate Grand Brigade" or ActiveType == "Ghost Ship" or ActiveType == "FishBoat" or ActiveTarget:FindFirstChild("Engine") then
				local BoatHealth = ActiveTarget:FindFirstChild("Health")
				local BoatHum = ActiveTarget:FindFirstChildOfClass("Humanoid") or ActiveTarget:FindFirstChild("Humanoid")
				local IsDead = (BoatHealth and ((BoatHealth:IsA("ValueBase") and BoatHealth.Value <= 0) or (type(BoatHealth.Value) == "number" and BoatHealth.Value <= 0))) or (BoatHum and ((BoatHum:IsA("Humanoid") and BoatHum.Health <= 0) or (BoatHum:IsA("ValueBase") and BoatHum.Value <= 0))) or ActiveTarget:GetAttribute("Dead") == true or ActiveTarget:GetAttribute("Sunk") == true
				local TargetPart = ActiveTarget:FindFirstChild("Engine") or ActiveTarget.PrimaryPart or ActiveTarget:FindFirstChildWhichIsA("BasePart")
				if TargetPart and TargetPart.Position.Y < -15 then
					IsDead = true
				end
				if not IsDead and TargetPart then
					if Settings.UseDragonSforSeabeasts then
						UtilQ:EquipWeapon("Gun")
						FastAttack.CurrentTarget(ActiveTarget)
						ShootGun()
					else
						UtilQ:EquipWeapon()
					end
					Tween:topos(TargetPart.CFrame * CFrame.new(0, 40, 0), true)
					Aimbot = TargetPart.Position
					UseAllSkill(true)
					Aimbot = nil
				end
			else
				local Root = ActiveTarget:FindFirstChild("HumanoidRootPart") or ActiveTarget.PrimaryPart
				if Root then
					local IsTerror = (ActiveType == "Terror Shark" or ActiveType == "Terrorshark" or ActiveTarget.Name:find("Terror"))
					if IsTerror then
						task.wait()
						UtilQ:AutoHaki()
						UtilQ:EquipWeapon()
						local DodgeOffset
						if Settings.DodgeTerror and Root.CFrame.Y > -3 then
							DodgeOffset = CFrame.new(0, 260, 0)
						elseif Settings.DodgeTerror and GameData:TerrorDodge() then
							DodgeOffset = CFrame.new(0, 250, 40)
						else
							DodgeOffset = CFrame.new(0, 40, 0)
						end
						Tween:topos(Root.CFrame * DodgeOffset, true)
						Aimbot = Root.Position
						UseAllSkill(true)
						Aimbot = nil
						SubFunc:Attack(ActiveTarget, false, true)
					else
						UtilQ:EquipWeapon()
						Tween:topos(Root.CFrame * CFrame.new(0, 20, 0), true)
						SubFunc:Attack(ActiveTarget, false, true)
					end
				end
			end
		else
			if Module.SeaWasInCombat then
				Module:ClearBoatProtection()
				Tween:StopTween()
				Module.SeaWasInCombat = false
			end
			FastAttack.CurrentTarget(nil)
			Aimbot = nil
			if not Settings.AutoSail then return end
			if Settings.Auto_Fishing then
				Tween:StopBoatTween()
				if Module.SeaReturnToBoat then
					local Boat = GetSelectedBoat()
					if Boat and IsBoatAlive(Boat) and (Boat:GetPivot().Position - myRoot.Position).Magnitude <= 3000 then
						SubFunc:AutoBoatSail(nil, true)
					else
						Module.SeaReturnToBoat = false
					end
				end
				return
			end
			Module.SeaReturnToBoat = false
			SubFunc:AutoBoatSail()
			task.wait(0.4)
		end
	end, Sea_2 or Sea_3)
	RegisterFunction("AutoFindMirageIsland", function()
		if not Module:CanRunWorker("AutoFindMirageIsland") then return end
		if Map:FindFirstChild("MysticIsland") or WorldOrigin.Locations:FindFirstChild("Mirage Island") then
			Tween:StopBoatTween()
		else
			SubFunc:AutoBoatSail(CFrame.new(-10000000, 31, 37016.25))
		end
	end, Sea_3)
	RegisterFunction("AutoFindKitsuneIsland", function()
		if not Module:CanRunWorker("AutoFindKitsuneIsland") then return end
		if Map:FindFirstChild("KitsuneIsland") or WorldOrigin.Locations:FindFirstChild("Kitsune Island") then
			Tween:StopBoatTween()
			if Humanoid.Sit then Humanoid.Sit = false end
		else
			SubFunc:AutoBoatSail(CFrame.new(-10000000, 31, 37016.25))
		end
	end, Sea_3)
	RegisterFunction("AutoFindPrehistoricIsland", function()
		if not Module:CanRunWorker("AutoFindPrehistoricIsland") then return end
		if Map:FindFirstChild("PrehistoricIsland") or WorldOrigin.Locations:FindFirstChild("Prehistoric Island") then
			Tween:StopBoatTween()
			if Humanoid.Sit then Humanoid.Sit = false end
			Module._FindPrehistoricIsland.Update(false)
		else
			SubFunc:AutoBoatSail(CFrame.new(-10000000, 31, 37016.25))
		end
	end, Sea_3)
	RegisterFunction("CollectAzure", function()
		local EmberTemplate = Workspace:FindFirstChild("EmberTemplate")
		if EmberTemplate and EmberTemplate:FindFirstChild("Part") then
			Tween:topos(EmberTemplate.Part.CFrame)
		end
	end, Sea_3)
	RegisterFunction("AutoFinishTrial", function()
		if Settings and Settings.AutoCompleteDracoTrial then return end
		local Races = PlrData.Race.Value
		local rcf = (Races == "Fishman" and CFrame.new(28224.057, 14889.427, -210.587))
			or (Races == "Human" and CFrame.new(29237.295, 14889.427, -206.950))
			or (Races == "Cyborg" and CFrame.new(28492, 14901, -426))
			or (Races == "Skypiea" and CFrame.new(28967.408, 14918.075, 234.312))
			or (Races == "Ghoul" and CFrame.new(28672.721, 14889.128, 454.596))
			or (Races == "Mink" and CFrame.new(29020.660, 14889.427, -379.268))
		if Races == "Draco" or not rcf then return end
		local MyRoot = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not MyRoot then return end

		-- [Fix] fight inside the Human / Ghoul arena. Old code only did anything when we were already within
		-- 250 studs of BossSpawn and only looked at mobs within 200 of it, so it often just stood there.
		local function FightArena(Arena)
			local Center = Arena.Position
			local Best, BestDist
			for _, v in ipairs(Enemies:GetChildren()) do
				local Hum = v:FindFirstChildOfClass("Humanoid")
				local Root = v:FindFirstChild("HumanoidRootPart")
				if Hum and Root and Hum.Health > 0 and (Root.Position - Center).Magnitude <= 400 then
					local D = (Root.Position - MyRoot.Position).Magnitude
					if not BestDist or D < BestDist then Best, BestDist = v, D end
				end
			end
			if Best then return SubFunc:Attack(Best, true) end
			if (MyRoot.Position - Center).Magnitude > 60 then
				Tween:topos(CFrame.new(Center + Vector3.new(0, 15, 0)), true)
			end
		end

		local TimerOk, TimerVisible = pcall(function() return lp.PlayerGui.Main.TopHUDList.RaidTimer.Visible end)
		local TrialActive = TimerOk and TimerVisible == true
		if not TrialActive then
			-- timer UI not found / hidden: still treat it as a trial if we are standing inside the arena
			local Arena = (Races == "Human" and Map:FindFirstChild("HumanTrial") and Map.HumanTrial:FindFirstChild("BossSpawn"))
				or (Races == "Ghoul" and Map:FindFirstChild("GhoulTrial") and Map.GhoulTrial:FindFirstChild("BossSpawn"))
			if Arena and (MyRoot.Position - Arena.Position).Magnitude <= 400 then TrialActive = true end
		end

		if TrialActive then
			if Races == "Mink" and Map:FindFirstChild("MinkTrial") then
				local v = Map.MinkTrial.Ceiling
				if (v.Position - MyRoot.Position).Magnitude <= 500 then
					Tween:topos(v.CFrame * CFrame.new(0, -5, 0))
				end
			elseif Races == "Human" and Map:FindFirstChild("HumanTrial") then
				local Arena = Map.HumanTrial:FindFirstChild("BossSpawn")
				if Arena then return FightArena(Arena) end
			elseif Races == "Ghoul" and Map:FindFirstChild("GhoulTrial") then
				local Arena = Map.GhoulTrial:FindFirstChild("BossSpawn")
				if Arena then return FightArena(Arena) end
			elseif Races == "Cyborg" and Map:FindFirstChild("CyborgTrial") then
				if (MyRoot.Position - Map.CyborgTrial.Floor.Position).Magnitude <= 250 then
					Tween:topos(Map.CyborgTrial.Floor.CFrame * CFrame.new(0, -70, 0), true)
				end
			elseif Races == "Skypiea" and Map:FindFirstChild("SkyTrial") then
				local v = Map.SkyTrial.Model.FinishPart
				if (v.Position - MyRoot.Position).Magnitude <= 1000 then
					Tween:topos(v.CFrame, true)
				end
			elseif Races == "Fishman" and Map:FindFirstChild("FishmanTrial") then
				if (MyRoot.Position - Map.FishmanTrial:GetPivot().Position).Magnitude < 1000 then
					local Area = WorldOrigin.Locations:FindFirstChild("Trial of Water")
					if Area then
						for _, v in next, Workspace.SeaBeasts:GetChildren() do
							if string.find(v.Name, "SeaBeast") and v:FindFirstChild("HumanoidRootPart") then
								if (v.HumanoidRootPart.Position - Area.Position).Magnitude <= 1500 then
									if v.Health.Value > 0 then
										UtilQ:AutoHaki()
										UtilQ:EquipWeapon()
										GameData:HookSeabeastAnimations(v)
										local randomY = 220
										local randomZ = 25
										if Settings.DodgefSeabeast and GameData:DodgeSeabeast() then
											randomY = 650
											randomZ = 50
										end
										Tween:topos(v.HumanoidRootPart.CFrame * CFrame.new(0, randomY, randomZ), true)
										Aimbot = v.HumanoidRootPart.CFrame.Position
										UseAllSkill()
										Aimbot = nil
										break
									end
								end
							end
						end
					end
				end
			end
		else
			Tween:topos(rcf, true)
		end
	end, Sea_3)
	RegisterFunction("AutoKillPlayerinTrial", function()
		if lp.PlayerGui.Main.TopHUDList.RaidTimer.Visible then
			for _, v in pairs(workspace.Characters:GetChildren()) do
				if v.Name ~= lp.Name and v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
					if (v.HumanoidRootPart.Position - lp.Character.HumanoidRootPart.Position).Magnitude < 300 then
						Tween:topos(v.HumanoidRootPart.CFrame * CFrame.new(0, 20, 10), true)
						UtilQ:EquipWeapon()
						UtilQ:AutoHaki()
						break
					end
				end
			end
		end
	end, Sea_3)
	RegisterFunction("AutoChooseGear", function()
		local Success, CheckData = pcall(function()
			return CommF_:InvokeServer("TempleClock", "Check")
		end)
		if (Success and CheckData and CheckData.HadPoint == true) or not CheckData then
			local Gear4Branch = (CheckData and CheckData.RaceDetails and CheckData.RaceDetails.B == 2) and "Omega" or "Alpha"
			local SpendList = { {},
				{ "Gear1" },
				{ "Gear2", "Omega" },
				{ "Gear2", "Alpha" },
				{ "Gear2", true },
				{ "Gear2", false },
				{ "Gear3", "Alpha" },
				{ "Gear3", "Omega" },
				{ "Gear3", true },
				{ "Gear3", false },
				{ "Gear4", Gear4Branch },
				{ "Gear4", true },
				{ "Gear4", false },
				{ "Gear5", "Default" },
				{ "Gear5", true },
				{ "Gear5", false }
			}
			for _, Args in ipairs(SpendList) do
				pcall(function() CommF_:InvokeServer("TempleClock", "SpendPoint", table.unpack(Args)) end)
			end
		end
	end, Sea_3)
	RegisterFunction("AutoFindLeviatan", function()
		if not Module:CanRunWorker("AutoFindLeviatan") then return end
		local Boat = GetSelectedBoat()
		local char = lp.Character
		local myRoot = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
		local boatPos = Boat and Boat:GetPivot().Position
		local distToBoat = (myRoot and boatPos) and (myRoot.Position - boatPos).Magnitude or 0
		if not Boat or not IsBoatAlive(Boat) or distToBoat > 3000 then
			Tween:StopBoatTween()
			if SubFunc.ShouldResetCharacterForBoat and SubFunc.ShouldResetCharacterForBoat(myRoot) then
				if char and char:FindFirstChildOfClass("Humanoid") then
					char:FindFirstChildOfClass("Humanoid").Health = 0
				end
				return
			end
			local dockCF = GetNearestBoatDealerCF()
			if dockCF then
				if UtilQ:GetDistance(dockCF) <= 30 then
					BuyBoatSafe(Settings.BoatSelected)
				else
					Tween:topos(dockCF)
				end
			end
			return
		elseif not Settings.AutoIgnoreSeaEventsLeviathan and Settings.AutoFarmSeaEvents and not Humanoid.Sit then
			local hasSeaTarget = false
			local targets = GameData:GetSeaEventTargets() or {}
			for _, v in next, targets do
				local Folder = (v == "SeaBeast") and SeaBeasts or Enemies
				for _, x in next, Folder:GetChildren() do
					if x and x.Parent and string.find(x.Name, v) then
						local r = x:FindFirstChild("HumanoidRootPart") or x:FindFirstChildWhichIsA("BasePart")
						if r and lp:DistanceFromCharacter(r.Position) <= 1500 then
							hasSeaTarget = true
							break
						end
					end
				end
				if hasSeaTarget then break end
			end
			if hasSeaTarget then return end
		elseif Settings.AutoRepairBoat and SubFunc:AutoRepairBoat(Boat) then
			Tween:StopBoatTween()
			return
		elseif not Humanoid.Sit then
			Tween:StopBoatTween()
			local Seat = Boat:FindFirstChildWhichIsA("VehicleSeat", true) or Boat:FindFirstChild("VehicleSeat", true) or Boat:FindFirstChildWhichIsA("Seat", true)
			if Seat and Seat:IsA("BasePart") then
				local distToSeat = myRoot and (myRoot.Position - Seat.Position).Magnitude or 100
				if distToSeat <= 15 then
					Tween:StopTween()
					if myRoot then
						myRoot.CFrame = Seat.CFrame * CFrame.new(0, 1.2, 0)
						myRoot.AssemblyLinearVelocity = Vector3.zero
						myRoot.AssemblyAngularVelocity = Vector3.zero
					end
					pcall(function() Seat:Sit(Humanoid) end)
					task.wait(0.2)
				else
					Tween:topos(Seat.CFrame * CFrame.new(0, 1.5, 0))
					task.wait(0.2)
				end
			end
		else
			Tween:StopTween()
			if Map:FindFirstChild("LeviathanGate") or WorldOrigin.Locations:FindFirstChild("Frozen Dimension") then
				Tween:StopBoatTween()
				if Humanoid.Sit then Humanoid.Sit = false end
				Module._FindLeviathan.Update(false)
			else
				Tween:toposboat(CFrame.new(-10000000, 30.0003, -1244.8584), true)
			end
		end
	end, Sea_3)
	RegisterFunction("AutoRepairBoat", function()
		if not Module:CanRunWorker("AutoRepairBoat") then return end
		SubFunc:AutoRepairBoat()
	end, true)
	RegisterFunction("AutoSailbacktoTiki", function()
		if not Module:CanRunWorker("AutoSailbacktoTiki") then return end
		local Root = lp.Character and (lp.Character:FindFirstChild("HumanoidRootPart") or lp.Character.PrimaryPart)
		local Boat = GetSelectedBoat()
		local hum = (lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")) or Humanoid
		if Boat and (not hum or not hum.Sit) then
			Tween:StopBoatTween()
			local Seat = Boat:FindFirstChildWhichIsA("VehicleSeat", true) or Boat:FindFirstChild("VehicleSeat", true) or Boat:FindFirstChildWhichIsA("Seat", true)
			if Seat and Seat:IsA("BasePart") and Root then
				local distToSeat = (Root.Position - Seat.Position).Magnitude
				if distToSeat <= 15 then
					Tween:StopTween()
					Root.CFrame = Seat.CFrame * CFrame.new(0, 1.2, 0)
					Root.AssemblyLinearVelocity = Vector3.zero
					Root.AssemblyAngularVelocity = Vector3.zero
					pcall(function() Seat:Sit(hum) end)
					task.wait(0.2)
				else
					Tween:topos(Seat.CFrame * CFrame.new(0, 1.5, 0))
					task.wait(0.2)
				end
			end
		else
			Tween:StopTween()
			Tween:toposboat(CFrame.new(-16892, 37, 384))
		end
	end, Sea_3)
	RegisterFunction("AutoCompleteDracoTrial", function()
		local TopHUD = lp.PlayerGui:FindFirstChild("Main") and lp.PlayerGui.Main:FindFirstChild("TopHUDList")
		local RaidTimer = TopHUD and TopHUD:FindFirstChild("RaidTimer")

		if RaidTimer and RaidTimer.Visible then
			local DracoTrial = Map:FindFirstChild("DracoTrial") or Workspace:FindFirstChild("DracoTrial", true)
			if not DracoTrial then return end

			for i = State.CurrentDracoStage, 6 do
				local v = DracoTrial:FindFirstChild(State.DracoSequence[i], true)
				local prompt = v and
					(v:FindFirstChildOfClass("ProximityPrompt") or v:FindFirstChildWhichIsA("ProximityPrompt", true))
				if prompt and prompt.Enabled then
					State.CurrentDracoStage = i
					local part = prompt.Parent:IsA("BasePart") and prompt.Parent or (v:IsA("BasePart") and v) or v.PrimaryPart
					if part then
						Tween:topos(part.CFrame, true)
						if HumanoidRootPart and (part.Position - HumanoidRootPart.Position).Magnitude <= 20 then
							ActivatePrompt(prompt)
							task.wait(0.3)
							if not prompt.Enabled then
								State.CurrentDracoStage = i + 1
							end
						end
					end
					return
				end
			end
			local DoorTouch = DracoTrial:FindFirstChild("TrialDoor", true)
			local TouchPart = DoorTouch and
				(DoorTouch:FindFirstChild("DoorTouch", true) or DoorTouch:FindFirstChildWhichIsA("BasePart", true))
			if TouchPart then
				Tween:topos(TouchPart.CFrame, true)
			end
		else
			State.CurrentDracoStage = 1
			pcall(function()
				Remotes.DracoTrial:InvokeServer()
			end)
		end
	end, Sea_3)
	RegisterFunction("AutoTrialDracoTP", function()
		local TrialPart = Map.PrehistoricIsland:FindFirstChild("TrialTeleport")
		if TrialPart and TrialPart:IsA("Part") and (HumanoidRootPart.Position - TrialPart.Position).Magnitude <= 10 then
			Module._AutoTrialDracoToggle.Update(false)
			return
		end
		if TrialPart and TrialPart:IsA("Part") then
			Tween:topos(CFrame.new(TrialPart:GetPivot().Position + Vector3.new(0, 0, 0)), true)
		end
	end, Sea_3)
	RegisterFunction("AutoCollectPumpkin", function()
		local HRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not HRP then return end
		UtilQ:AutoHaki()
		UtilQ:EquipWeapon()
		local Jack = UtilQ:GetEnemies({"Pumpkin Snowman", "Jack o' Lantern"})
		local JackRoot = Jack and Jack:FindFirstChild("HumanoidRootPart")
		if JackRoot and (HRP.Position - JackRoot.Position).Magnitude <= 500 then
			SubFunc:Attack(Jack)
			return task.wait(0.05)
		end
		local Pumpkins = Module:GetPumpkins()
		if #Pumpkins == 0 then return task.wait(0.5) end

		for _, Target in ipairs(Pumpkins) do
			if not Settings.AutoCollectPumpkin then break end
			if Target and Target.Parent then
				local Spawn = UtilQ:GetEnemies({"Pumpkin Snowman", "Jack o' Lantern"})
				local SpawnRoot = Spawn and Spawn:FindFirstChild("HumanoidRootPart")
				if SpawnRoot and (HRP.Position - SpawnRoot.Position).Magnitude <= 500 then
					SubFunc:Attack(Spawn)
					return task.wait(0.05)
				end

				local TargetPos = Target:GetPivot().Position
				Tween:topos(CFrame.new(TargetPos + Vector3.new(0, 3, 0)), true)

				while Settings.AutoCollectPumpkin and Target and Target.Parent and (HRP.Position - Target:GetPivot().Position).Magnitude > 25 do
					Tween:topos(CFrame.new(Target:GetPivot().Position + Vector3.new(0, 3, 0)), true)
					task.wait()
				end

				if Settings.AutoCollectPumpkin and Target and Target.Parent then
					local HitTimeout = tick() + 3
					while Settings.AutoCollectPumpkin and Target and Target.Parent and tick() < HitTimeout do
						local State = Target:GetAttribute("PumpkinState")
						if State == "Burst" then
							break
						end
						if State == "Awakening" then
							local AwakeDeadline = tick() + 6
							while tick() < AwakeDeadline and Settings.AutoCollectPumpkin do
								local Mobs = UtilQ:GetEnemies({"Pumpkin Snowman", "Jack o' Lantern"})
								local MobRoot = Mobs and Mobs:FindFirstChild("HumanoidRootPart")
								if MobRoot and (HRP.Position - MobRoot.Position).Magnitude <= 500 then
									SubFunc:Attack(Mobs)
								end
								if not Mobs or not Mobs.Parent then
									task.wait(0.05)
								else
									task.wait()
								end
							end
							break
						end

						SubFunc:AttackTarget(Target)
						task.wait()
					end
				end
			end
		end
		return
	end, true)
	RegisterFunction("AutoTTK", function()
		State.ActiveSword = nil
		for _, v in ipairs(State.SwordList) do
			local Mastery = UtilQ:CheckInventory("Moveset", v)
			if Mastery ~= nil and Mastery > 0 and Mastery < 300 then
				State.ActiveSword = v
				break
			end
		end
		if State.ActiveSword then
			if not lp.Character:FindFirstChild(State.ActiveSword) then
				CommF_:InvokeServer("LoadItem", State.ActiveSword)
			end
			UtilQ:EquipWeapon("Sword")
			local mobs = UtilQ:GetEnemies({ "Water Fighter", "Sea Soldier" })
			if mobs then
				return SubFunc:Attack(mobs, true)
			else
				return UtilQ:MobsNextSpawn("Water Fighter")
			end
		else
			local Shizu = UtilQ:CheckInventory("Moveset", "Shizu")
			local Saishi = UtilQ:CheckInventory("Moveset", "Saishi")
			local Oroshi = UtilQ:CheckInventory("Moveset", "Oroshi")
			local ShizuDone = Shizu and Shizu >= 300
			local SaishiDone = Saishi and Saishi >= 300
			local OroshiDone = Oroshi and Oroshi >= 300
			if ShizuDone and SaishiDone and OroshiDone then
				CommF_:InvokeServer("MysteriousMan", "2")
			else
				local Dealer = CommF_:InvokeServer("LegendarySwordDealer", "1")
				if Dealer then
					print("Buy")
					CommF_:InvokeServer("LegendarySwordDealer", "2")
				else
					print("Hop")
					JoinAPI("legendarysword", 2)
				end
			end
		end
		return
	end, Sea_2)

	RegisterFunction("AutoTrickOrTreat", function()
		Module.SkippedDoors = Module.SkippedDoors or {}
		Module._HandledTrickEvents = Module._HandledTrickEvents or {}
		Module._GreedyDialogState = Module._GreedyDialogState or { Count = 0, LastGrab = 0 }
		Module._EnemySurfaceState = Module._EnemySurfaceState or setmetatable({}, { __mode = "k" })
		if not Module:IsHalloweenEventRunning() then
			if Tween and Tween.StopTween then Tween:StopTween() end
			return task.wait(1)
		end

		local HalloweenEvent = Remotes:FindFirstChild("HalloweenEvent")
		local HalloweenFunction = Remotes:FindFirstChild("HalloweenFunction") or Remotes:FindFirstChild("Func")
		local EnemiesFolder = workspace:FindFirstChild("Enemies")

		local DialoguePriority = {
			"play matching", "i'm in", "help fix the car", "spare any", "wow, you're rich",
			"just the candy", "one free roll", "focus more power",
			"grave i", "trick or treat", "give to death", "give to suizei",
			"hand over the candy", "play", "trick", "treat", "candy", "oni",
			"yes", "confirm", "accept", "enter", "okay", "just a candy",
			"next", "continue", "reward"
		}

		local okDC, DC = pcall(require, ReplicatedStorage:FindFirstChild("DialogueController"))
		if not okDC then DC = nil end

		local okCG, CG = pcall(function()
			local ctrl = ReplicatedStorage:FindFirstChild("Controllers")
			local ui = ctrl and ctrl:FindFirstChild("UI")
			local cg = ui and ui:FindFirstChild("ConcentrationGame")
			return require(cg)
		end)
		if not okCG or not CG or not CG.IsInitialized then CG = nil end

		local GhostChase
		pcall(function()
			local HLocal = lp and lp:FindFirstChild("PlayerScripts") and lp.PlayerScripts:FindFirstChild("HalloweenLocal")
			GhostChase = HLocal and require(HLocal:FindFirstChild("GhostChase"))
			local MCastMod = HLocal and HLocal:FindFirstChild("MysteryCast")
			if MCastMod and not Module._MysteryCastHooked then
				local okMC, MCast = pcall(require, MCastMod)
				if okMC and type(MCast) == "table" and type(MCast.play) == "function" then
					local origPlay = MCast.play
					MCast.play = function(stage, roundData, ...)
						if type(roundData) == "table" then
							Module._LastMysteryRound = roundData
						end
						return origPlay(stage, roundData, ...)
					end
					Module._MysteryCastHooked = true
				end
			end
		end)

		local function ClickButton(btn)
			if not btn then return false end
			if firesignal then
				pcall(firesignal, btn.Activated)
				pcall(firesignal, btn.MouseButton1Click)
				pcall(firesignal, btn.MouseButton1Down)
				pcall(firesignal, btn.MouseButton1Up)
			end
			local absPos = btn.AbsolutePosition
			local absSize = btn.AbsoluteSize
			if absPos and absSize and absSize.X > 0 and absSize.Y > 0 then
				local inset = GuiService:GetGuiInset()
				local cx = absPos.X + (absSize.X / 2)
				local cy = absPos.Y + (absSize.Y / 2) + inset.Y
				pcall(function()
					VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
					task.wait(0.02)
					VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
				end)
			end
			return true
		end

		local function SolveMysteryQuestion(RoundData, QuestionText, Choices)
			if type(RoundData) ~= "table" or type(Choices) ~= "table" or #Choices == 0 then return 1 end
			local qLow = string.lower(tostring(QuestionText or ""))
			local Cast = RoundData.Cast or {}
			local Hops = {}
			for _, h in ipairs(RoundData.Hops or {}) do Hops[#Hops + 1] = h end
			table.sort(Hops, function(a, b) return (tonumber(a.At) or 0) < (tonumber(b.At) or 0) end)

			local function MatchMonsterChoice(monsterKey)
				if not monsterKey then return nil end
				local mLow = string.lower(tostring(monsterKey))
				for i, c in ipairs(Choices) do
					if string.lower(tostring(c)):find(mLow, 1, true) then return i end
				end
				return nil
			end

			if qLow:find("wasn't here", 1, true) or qLow:find("impostor", 1, true) or RoundData.Lineup then
				local inLineup = {}
				for _, entry in ipairs(RoundData.Lineup or {}) do
					if entry.Runner then inLineup[entry.Runner] = true end
				end
				for _, h in ipairs(Hops) do
					if h.Runner and not inLineup[h.Runner] then
						local idx = MatchMonsterChoice(Cast[h.Runner])
						if idx then return idx end
					end
				end
			end

			if qLow:find("who was the last", 1, true) or qLow:find("enter room", 1, true) then
				local roomNum = tonumber(tostring(QuestionText or ""):match("(%d+)"))
				if roomNum then
					for i = #Hops, 1, -1 do
						if Hops[i].To == roomNum then
							local idx = MatchMonsterChoice(Cast[Hops[i].Runner])
							if idx then return idx end
						end
					end
				end
			end

			local targetRunner = nil
			for rIdx, mKey in ipairs(Cast) do
				if qLow:find(string.lower(tostring(mKey)), 1, true) then
					targetRunner = rIdx
					break
				end
			end

			if qLow:find("in order", 1, true) or qLow:find("which doors", 1, true) then
				if not targetRunner and Hops[1] then targetRunner = Hops[1].Runner end
				if targetRunner then
					local toList, fromToList, pairList = {}, {}, {}
					for _, h in ipairs(Hops) do
						if h.Runner == targetRunner then
							if #fromToList == 0 and h.From then fromToList[#fromToList + 1] = tostring(h.From) end
							if h.To then
								toList[#toList + 1] = tostring(h.To)
								fromToList[#fromToList + 1] = tostring(h.To)
							end
							if h.From then pairList[#pairList + 1] = tostring(h.From) end
							if h.To then pairList[#pairList + 1] = tostring(h.To) end
						end
					end
					local sTo = table.concat(toList, ",")
					local sFromTo = table.concat(fromToList, ",")
					local sPair = table.concat(pairList, ",")
					for i, c in ipairs(Choices) do
						local nums = {}
						for d in tostring(c):gmatch("%d+") do nums[#nums + 1] = d end
						local sNums = table.concat(nums, ",")
						if sNums ~= "" and (sNums == sTo or sNums == sFromTo or sNums == sPair) then
							return i
						end
					end
				end
			end

			if qLow:find("which room", 1, true) or qLow:find("enter last", 1, true) then
				if not targetRunner and Hops[#Hops] then targetRunner = Hops[#Hops].Runner end
				if targetRunner then
					for i = #Hops, 1, -1 do
						if Hops[i].Runner == targetRunner and Hops[i].To then
							local doorStr = tostring(Hops[i].To)
							for cIdx, c in ipairs(Choices) do
								if tostring(c):find(doorStr, 1, true) then return cIdx end
							end
						end
					end
				end
			end

			return 1
		end

		local function IsDCActive()
			return DC and DC.Active
		end

		local function ExtractText(val)
			if type(val) == "string" then return val end
			if type(val) == "table" then
				if type(val._text) == "string" then return val._text end
				local out = {}
				for _, v in ipairs(val) do
					local s = ExtractText(v)
					if s ~= "" then out[#out + 1] = s end
				end
				return table.concat(out, " ")
			end
			return tostring(val or "")
		end

		local function PickDialogue()
			if not IsDCActive() then return false end
			local Ok, State = pcall(DC.getActiveDialogue)
			if not Ok or not State then return false end
			local Page = (State.getCurrent and State:getCurrent()) or (State._pageStack and State._pageStack[#State._pageStack])
			if not Page then return false end

			if Page._isWriting and Page.finishWriting then
				pcall(function() Page:finishWriting() end)
			end

			if Page._textGroups and Page._textIndex and Page._textIndex < #Page._textGroups then
				pcall(DC.advance)
				return true
			end

			local Options = Page._options or {}
			if #Options == 0 then
				pcall(DC.advance)
				if not Module._HoldTurtleDialogue and not Page._advancePage and (not Page._textGroups or (Page._textIndex or 1) >= #Page._textGroups) then
					pcall(DC.close)
				end
				return true
			end

			local OptionTexts = {}
			local GrabOpt, LeaveOpt
			for i, Opt in ipairs(Options) do
				local Raw = ExtractText(Opt._text)
				local Low = string.lower(Raw)
				OptionTexts[i] = Raw
				if Low:find("grab a handful", 1, true) then GrabOpt = Opt end
				if Low:find("leave with what", 1, true) then LeaveOpt = Opt end
			end

			if GrabOpt and LeaveOpt then
				local gs = Module._GreedyDialogState
				if os.clock() - (gs.LastGrab or 0) > 15 then gs.Count = 0 end
				if gs.Count < 2 then
					local waitNeed = 1.35 - (os.clock() - (gs.LastGrab or 0))
					if gs.Count > 0 and waitNeed > 0 then task.wait(waitNeed) end
					gs.Count = gs.Count + 1
					gs.LastGrab = os.clock()
					pcall(DC.select, GrabOpt)
				else
					gs.Count = 0
					pcall(DC.select, LeaveOpt)
				end
				return true
			end

			local PageText = ExtractText(Page._textSources or Page._textGroups)

			if Module._LastMysteryRound and (PageText:find("?", 1, true) or #Options >= 3) then
				local bestIdx = SolveMysteryQuestion(Module._LastMysteryRound, PageText, OptionTexts)
				if bestIdx and Options[bestIdx] then
					pcall(DC.select, Options[bestIdx])
					return true
				end
			end

			local Chosen
			for _, Prio in ipairs(DialoguePriority) do
				for i, Opt in ipairs(Options) do
					local Low = string.lower(OptionTexts[i] or "")
					if Low:find(Prio, 1, true) then Chosen = Opt; break end
				end
				if Chosen then break end
			end
			pcall(DC.select, Chosen or Options[1])
			return true
		end

		local function SolveConcentrationGame(Door, Timeout)
			if not CG then return false end
			local T = tick()
			while not CG:IsOpen() and tick() - T < (Timeout and math.min(Timeout, 2.5) or 2.5) do
				task.wait(0.08)
			end
			if not CG:IsOpen() then return false end

			local CGNetRF
			pcall(function()
				local NetMod = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
				if NetMod then CGNetRF = require(NetMod):RemoteFunction("ConcentrationGame") end
			end)

			local function FindCardButton(cellIndex)
				local PG = lp and lp:FindFirstChild("PlayerGui")
				if not PG then return nil end
				local RootGui = PG:FindFirstChild("ConcentrationGameRoot")
				if not RootGui then
					for _, G in ipairs(PG:GetChildren()) do
						if G:IsA("ScreenGui") and G.Enabled and G.Name:lower():find("concentration") then
							RootGui = G
							break
						end
					end
				end
				if not RootGui then return nil end
				local TargetName = "Card" .. tostring(cellIndex)
				for _, D in ipairs(RootGui:GetDescendants()) do
					if D.Name == TargetName then
						if D:IsA("GuiButton") then return D end
						local Inner = D:FindFirstChild("Card", true) or D:FindFirstChildWhichIsA("GuiButton", true)
						if Inner then return Inner end
					end
				end
				for _, D in ipairs(RootGui:GetDescendants()) do
					if D:IsA("Frame") and D.LayoutOrder == cellIndex then
						local Inner = D:FindFirstChildWhichIsA("GuiButton", true)
						if Inner then return Inner end
					end
				end
				return nil
			end

			local function FlipCellIndex(cellIndex)
				local waitStart = tick()
				while CG._IsBusy and tick() - waitStart < 2.5 do
					task.wait(0.04)
				end
				if not CG:IsOpen() then return false end
				local btn = FindCardButton(cellIndex)
				if btn then
					ClickButton(btn)
					task.wait(0.08)
				elseif CGNetRF and CG._GameId then
					pcall(function()
						CGNetRF:InvokeServer({ Type = "Flip", GameId = CG._GameId, CellIndex = cellIndex })
					end)
					task.wait(0.08)
				else
					return false
				end
				local busyWait = tick()
				while CG._IsBusy and tick() - busyWait < 2.5 do
					task.wait(0.04)
				end
				return true
			end

			local Done = false
			local Conn = CG.OnComplete:Connect(function() Done = true end)
			local KnownById = {}
			local SeenCell = {}
			local Deadline = tick() + (Timeout or 22)

			while not Done and CG:IsOpen() and tick() < Deadline do
				if IsDCActive() then pcall(DC.close) end
				local Board = CG._ServerBoard or (CG.GetBoard and CG:GetBoard())
				local Cells = Board and Board.Cells
				if Cells and #Cells > 0 then
					local AllMatched = true
					local CurrentlyRevealedIdx, CurrentlyRevealedId = nil, nil
					local UnknownIndices = {}

					for idx, cell in ipairs(Cells) do
						if cell.State ~= "Matched" then
							AllMatched = false
							if cell.Id ~= nil then
								SeenCell[idx] = cell.Id
								KnownById[cell.Id] = KnownById[cell.Id] or {}
								local list = KnownById[cell.Id]
								if not table.find(list, idx) then list[#list + 1] = idx end
							end
							if cell.State == "Revealed" and not CG._HiddenCells[idx] then
								CurrentlyRevealedIdx = idx
								CurrentlyRevealedId = cell.Id or SeenCell[idx]
							elseif not SeenCell[idx] then
								UnknownIndices[#UnknownIndices + 1] = idx
							end
						end
					end

					if AllMatched then
						Done = true
						break
					end

					if CurrentlyRevealedIdx then
						local MateIdx = nil
						if CurrentlyRevealedId and KnownById[CurrentlyRevealedId] then
							for _, kIdx in ipairs(KnownById[CurrentlyRevealedId]) do
								if kIdx ~= CurrentlyRevealedIdx and Cells[kIdx] and Cells[kIdx].State ~= "Matched" then
									MateIdx = kIdx
									break
								end
							end
						end
						local NextFlip = MateIdx or UnknownIndices[1]
						if not NextFlip then
							for idx, cell in ipairs(Cells) do
								if idx ~= CurrentlyRevealedIdx and cell.State ~= "Matched" then
									NextFlip = idx
									break
								end
							end
						end
						if NextFlip then
							FlipCellIndex(NextFlip)
							task.wait(0.12)
						end
					else
						local PairA, PairB = nil, nil
						for _, list in pairs(KnownById) do
							local valid = {}
							for _, kIdx in ipairs(list) do
								if Cells[kIdx] and Cells[kIdx].State ~= "Matched" then
									valid[#valid + 1] = kIdx
								end
							end
							if #valid >= 2 then
								PairA, PairB = valid[1], valid[2]
								break
							end
						end

						if PairA and PairB then
							FlipCellIndex(PairA)
							FlipCellIndex(PairB)
							task.wait(0.12)
						elseif #UnknownIndices > 0 then
							local FirstIdx = UnknownIndices[1]
							FlipCellIndex(FirstIdx)
							local NewBoard = CG._ServerBoard or (CG.GetBoard and CG:GetBoard())
							local NewCells = NewBoard and NewBoard.Cells
							local FlippedId = NewCells and NewCells[FirstIdx] and NewCells[FirstIdx].Id
							if FlippedId then
								SeenCell[FirstIdx] = FlippedId
								KnownById[FlippedId] = KnownById[FlippedId] or {}
								if not table.find(KnownById[FlippedId], FirstIdx) then
									table.insert(KnownById[FlippedId], FirstIdx)
								end
								local MateIdx = nil
								for _, kIdx in ipairs(KnownById[FlippedId]) do
									if kIdx ~= FirstIdx and NewCells[kIdx] and NewCells[kIdx].State ~= "Matched" then
										MateIdx = kIdx
										break
									end
								end
								if MateIdx then
									FlipCellIndex(MateIdx)
								elseif UnknownIndices[2] then
									FlipCellIndex(UnknownIndices[2])
									local B2 = CG._ServerBoard or (CG.GetBoard and CG:GetBoard())
									local C2 = B2 and B2.Cells and B2.Cells[UnknownIndices[2]]
									if C2 and C2.Id then
										SeenCell[UnknownIndices[2]] = C2.Id
										KnownById[C2.Id] = KnownById[C2.Id] or {}
										if not table.find(KnownById[C2.Id], UnknownIndices[2]) then
											table.insert(KnownById[C2.Id], UnknownIndices[2])
										end
									end
								end
							elseif UnknownIndices[2] then
								FlipCellIndex(UnknownIndices[2])
							end
							task.wait(0.15)
						else
							for idx, cell in ipairs(Cells) do
								if cell.State ~= "Matched" then
									FlipCellIndex(idx)
									task.wait(0.1)
									break
								end
							end
						end
					end
				else
					task.wait(0.1)
				end
				task.wait(0.05)
			end

			pcall(function() Conn:Disconnect() end)
			if Door and Door.Parent then
				local EvId = Door:GetAttribute("EventId")
				local EvFolder = EvId and ReplicatedStorage:FindFirstChild(tostring(EvId))
				local TarotRem = EvFolder and EvFolder:FindFirstChild("TarotReading")
				if TarotRem and TarotRem:IsA("RemoteEvent") then
					pcall(function() TarotRem:FireServer("Done") end)
				end
			end
			return Done
		end

		local function AssistOpenDoorTrick(Door)
			Module._HoldTurtleDialogue = false
			if not (Door and Door.Parent and Door:GetAttribute("DoorOpen") == true) then return false end
			local EventId = Door:GetAttribute("EventId")
			if not EventId then return false end
			local Key = tostring(EventId)
			local State = Module._HandledTrickEvents[Key]
			if not State then
				State = { StartedAt = os.clock() }
				Module._HandledTrickEvents[Key] = State
			end

			local EvFolder = ReplicatedStorage:FindFirstChild(Key)
			if EvFolder then
				local TarotRem = EvFolder:FindFirstChild("TarotReading")
				if TarotRem and TarotRem:IsA("RemoteEvent") and CG and CG:IsOpen() then
					SolveConcentrationGame(Door, 22)
					pcall(function() TarotRem:FireServer("Done") end)
				end

				local TurtleRem = EvFolder:FindFirstChild("TurtleTale")
				if TurtleRem and TurtleRem:IsA("RemoteEvent") then
					local elapsed = os.clock() - State.StartedAt
					if elapsed < 8.3 then
						Module._HoldTurtleDialogue = true
					elseif not State.TurtleDone then
						State.TurtleDone = true
						pcall(function() TurtleRem:FireServer("Listened") end)
						pcall(function() TurtleRem:FireServer("Done") end)
						if IsDCActive() then pcall(DC.close) end
					end
				end

				local SweetRideRem = EvFolder:FindFirstChild("SweetRide")
				if SweetRideRem and SweetRideRem:IsA("RemoteEvent") then
					local DoorPart = Door:FindFirstChild("Part")
					local SRFolder = workspace:FindFirstChild("SweetRide")
					if DoorPart and SRFolder then
						for _, desc in ipairs(SRFolder:GetDescendants()) do
							if desc:IsA("BasePart") and (desc.Name:lower():find("wheel") or desc.Name:lower():find("tire")) then
								pcall(function() desc.CFrame = DoorPart.CFrame end)
							end
						end
						if not State.SweetRideWheelAt then
							State.SweetRideWheelAt = os.clock()
						elseif os.clock() - State.SweetRideWheelAt >= 2.2 then
							pcall(function() SweetRideRem:FireServer("Returned") end)
						end
					end
				end
			end

			local WorldOriginFolder = workspace:FindFirstChild("_WorldOrigin")
			local OriginEvent = WorldOriginFolder and WorldOriginFolder:FindFirstChild(Key)
			if OriginEvent and os.clock() - State.StartedAt >= 1.6 then
				local Ptr = OriginEvent:FindFirstChild("_storagePtr")
				local TargetStorage = Ptr and Ptr:IsA("ObjectValue") and Ptr.Value
				local SlapRF = TargetStorage and TargetStorage:FindFirstChild("RemoteFunction")
				if SlapRF and SlapRF:IsA("RemoteFunction") and not State.ZeroSlapDone then
					State.ZeroSlapDone = true
					_spawn(function()
						pcall(function() SlapRF:InvokeServer("activate", "candy") end)
					end)
				end
			end

			return true
		end

		local function IsBossEnemy(E)
			if not E then return false end
			local N = E.Name or ""
			return N == "Hellfire Gas"
				or N == "Unbound Werewolf"
				or N == "Dapper Jack"
				or string.find(N, "Hellfire Gas", 1, true) ~= nil
				or string.find(N, "Werewolf", 1, true) ~= nil
				or string.find(N, "Dapper Jack", 1, true) ~= nil
				or E:GetAttribute("IsBoss") == true
		end

		local function GetSurfaceReferenceY(Pos)
			local DoorY = nil
			if Module.CurrentHalloweenDoor and Module.CurrentHalloweenDoor.Parent then
				local dp = GetHalloweenDoorPosition(Module.CurrentHalloweenDoor)
				if dp then DoorY = dp.Y end
			end
			local GroundY = nil
			if Pos then
				pcall(function()
					local Params = RaycastParams.new()
					Params.FilterType = Enum.RaycastFilterType.Exclude
					local Filter = { lp and lp.Character, EnemiesFolder, workspace:FindFirstChild("Characters"), workspace:FindFirstChild("GhostChase") }
					Params.FilterDescendantsInstances = Filter
					Params.IgnoreWater = true
					local OriginY = math.max(Pos.Y, DoorY or Pos.Y) + 35
					local Hit = workspace:Raycast(Vector3.new(Pos.X, OriginY, Pos.Z), Vector3.new(0, -140, 0), Params)
					if Hit and Hit.Position then
						GroundY = Hit.Position.Y
					end
				end)
			end
			return GroundY or DoorY, DoorY
		end

		local function IsEnemySurfacedAndReady(E, RefDoorY)
			if not (E and E.Parent and Module:IsReady(E)) then return false, false end
			local HRP = E:FindFirstChild("HumanoidRootPart") or E.PrimaryPart
			local Hum = E:FindFirstChild("Humanoid")
			if not (HRP and Hum and Hum.Health > 0) then return false, false end

			local FloorY, DoorY = GetSurfaceReferenceY(HRP.Position)
			local BaseY = RefDoorY or DoorY or FloorY
			local CurY = HRP.Position.Y
			local Now = os.clock()
			local St = Module._EnemySurfaceState[E]
			if not St then
				Module._EnemySurfaceState[E] = {
					FirstSeen = Now,
					StartY = CurY,
					LastY = CurY,
					LastTick = Now,
					StableSince = nil,
				}
				return false, true
			end

			local BelowSurface = (CurY < 0)
				or (FloorY and CurY < FloorY - 3.5)
				or (BaseY and CurY < BaseY - 5.5)

			local Dt = Now - St.LastTick
			local Rising = false
			if Dt >= 0.06 then
				local Dy = CurY - St.LastY
				St.LastY = CurY
				St.LastTick = Now
				if Dy > 0.2 then Rising = true end
			end
			if HRP.Anchored or math.abs(HRP.AssemblyLinearVelocity.Y) > 3.5 then
				Rising = true
			end

			if BelowSurface or Rising then
				St.StableSince = nil
				return false, true
			end

			St.StableSince = St.StableSince or Now
			if (Now - St.StableSince) < 0.45 or (Now - St.FirstSeen) < 0.65 then
				return false, true
			end

			return true, false
		end

		local function GetNearbyEnemy(Pos, Radius)
			if not EnemiesFolder then return nil, false end
			local MaxR = Radius or 50
			local RefDoorY = nil
			if Module.CurrentHalloweenDoor and Module.CurrentHalloweenDoor.Parent then
				local dp = GetHalloweenDoorPosition(Module.CurrentHalloweenDoor)
				if dp then RefDoorY = dp.Y end
			end
			local ClosestPrio, ClosestPrioDist = nil, math.huge
			local ClosestReg, ClosestRegDist = nil, MaxR
			local HasSpawning = false
			for _, E in ipairs(EnemiesFolder:GetChildren()) do
				local HRP = E:FindFirstChild("HumanoidRootPart") or E.PrimaryPart
				local Hum = E:FindFirstChild("Humanoid")
				if HRP and Hum and Hum.Health > 0 then
					local FullD = Pos and (HRP.Position - Pos).Magnitude or 0
					if IsBossEnemy(E) then
						if FullD < ClosestPrioDist then
							ClosestPrio, ClosestPrioDist = E, FullD
						end
					else
						local D = Pos and Vector3.new(HRP.Position.X - Pos.X, 0, HRP.Position.Z - Pos.Z).Magnitude or 0
						local IsLocal = E:GetAttribute("LocalEnemy") == lp.Name
						if D <= MaxR or (IsLocal and D <= MaxR + 40) then
							local Ready, Spawning = IsEnemySurfacedAndReady(E, RefDoorY)
							if Spawning then
								HasSpawning = true
							elseif Ready then
								if IsLocal then
									if FullD < ClosestPrioDist then
										ClosestPrio, ClosestPrioDist = E, FullD
									end
								elseif FullD <= ClosestRegDist then
									ClosestReg, ClosestRegDist = E, FullD
								end
							end
						end
					end
				end
			end
			return ClosestPrio or ClosestReg, HasSpawning
		end

		local function KillNearby(Radius)
			local MyChar = lp and lp.Character
			local MyHRP = MyChar and (MyChar:FindFirstChild("HumanoidRootPart") or MyChar.PrimaryPart)
			if not MyHRP then return false end
			local MaxR = Radius or 50
			local Target, HasSpawning = GetNearbyEnemy(MyHRP.Position, MaxR)
			if not Target and HasSpawning then
				local WaitStart = os.clock()
				local HoldPos = MyHRP.Position
				if Module.CurrentHalloweenDoor and Module.CurrentHalloweenDoor.Parent then
					local dp = GetHalloweenDoorPosition(Module.CurrentHalloweenDoor)
					if dp then HoldPos = dp + Vector3.new(0, 6, 0) end
				end
				UtilQ:AutoHaki()
				UtilQ:EquipWeapon()
				while not Target and HasSpawning and Settings.AutoTrickOrTreat and os.clock() - WaitStart < 2.2 do
					if IsDCActive() then pcall(PickDialogue) end
					Tween:topos(CFrame.new(HoldPos), true)
					task.wait(0.08)
					MyChar = lp and lp.Character
					MyHRP = MyChar and (MyChar:FindFirstChild("HumanoidRootPart") or MyChar.PrimaryPart)
					if not MyHRP then break end
					Target, HasSpawning = GetNearbyEnemy(MyHRP.Position, MaxR)
				end
			end
			if not (Target and Target.Parent) then return false end
			local KilledAny = false
			local CombatStart = os.clock()
			while Target and Target.Parent and Settings.AutoTrickOrTreat and os.clock() - CombatStart < 15 do
				local Hum = Target:FindFirstChild("Humanoid")
				local ERoot = Target:FindFirstChild("HumanoidRootPart") or Target.PrimaryPart
				if not (Hum and Hum.Health > 0 and ERoot) then break end
				if IsBossEnemy(Target) then
					KilledAny = true
					if IsDCActive() then pcall(PickDialogue) end
					UtilQ:AutoHaki()
					UtilQ:EquipWeapon()
					SubFunc:Attack(Target)
					SubFunc:AttackTarget(Target)
					if FastAttack and FastAttack.Attack then pcall(FastAttack.Attack) end
				else
					local FloorY, DoorY = GetSurfaceReferenceY(ERoot.Position)
					if (FloorY and ERoot.Position.Y < FloorY - 4) or (DoorY and ERoot.Position.Y < DoorY - 6) or ERoot.Position.Y < 0 then
						break
					end
					KilledAny = true
					if IsDCActive() then pcall(PickDialogue) end
					UtilQ:AutoHaki()
					UtilQ:EquipWeapon()
					local FarmCF = UtilQ:GetFarmCFrame(ERoot)
					if FarmCF then
						local MinY = math.max((FloorY or ERoot.Position.Y) + 10, (DoorY or ERoot.Position.Y) + 6, 4)
						if FarmCF.Position.Y < MinY then
							local P = FarmCF.Position
							FarmCF = CFrame.new(P.X, MinY, P.Z) * (FarmCF - P)
						end
						Tween:topos(FarmCF, true)
					end
					SubFunc:Attack(Target, nil, true)
					SubFunc:AttackTarget(Target)
					if FastAttack and FastAttack.Attack then pcall(FastAttack.Attack) end
				end
				task.wait(0.06)
				MyChar = lp and lp.Character
				MyHRP = MyChar and (MyChar:FindFirstChild("HumanoidRootPart") or MyChar.PrimaryPart)
				if not MyHRP then break end
				Target = GetNearbyEnemy(MyHRP.Position, MaxR)
			end
			return KilledAny
		end

		local function CollectGhostCandies(AllDoorsList, PassiveOnly)
			if not HalloweenEvent then return false end
			local MyChar = lp and lp.Character
			local MyHRP = MyChar and MyChar:FindFirstChild("HumanoidRootPart")
			if not MyHRP then return false end
			local Reach = (GhostChase and GhostChase.REACH and GhostChase.REACH.Pickup) or 6
			local MaxHeight = (GhostChase and GhostChase.REACH and GhostChase.REACH.Height) or 12
			local ClosestCandyPos, ClosestCandyId, ClosestDist = nil, nil, math.huge

			for _, Door in ipairs(AllDoorsList or {}) do
				if Door and Door.Parent then
					for AttrName, AttrVal in pairs(Door:GetAttributes()) do
						if typeof(AttrVal) == "Vector3" and string.sub(AttrName, 1, 11) == "GhostCandy_" then
							local CandyId = tonumber(string.sub(AttrName, 12))
							if CandyId then
								local Diff = AttrVal - MyHRP.Position
								local HorizDist = Vector3.new(Diff.X, 0, Diff.Z).Magnitude
								if HorizDist <= Reach and math.abs(Diff.Y) <= MaxHeight then
									pcall(function() HalloweenEvent:FireServer("GhostCandy", CandyId) end)
								else
									local FullDist = Diff.Magnitude
									if FullDist < ClosestDist then
										ClosestCandyPos = AttrVal
										ClosestCandyId = CandyId
										ClosestDist = FullDist
									end
								end
							end
						end
					end
				end
			end

			if PassiveOnly then return false end

			if ClosestCandyPos then
				local GoalCF = CFrame.new(ClosestCandyPos + Vector3.new(0, 1.5, 0))
				if ClosestDist <= 18 then
					if Tween and Tween.StopTween then Tween:StopTween() end
					pcall(function()
						MyHRP.CFrame = GoalCF
						MyHRP.AssemblyLinearVelocity = Vector3.zero
					end)
					if ClosestCandyId then
						pcall(function() HalloweenEvent:FireServer("GhostCandy", ClosestCandyId) end)
					end
				else
					Tween:topos(GoalCF, true)
				end
				return true
			end
			return false
		end

		local function ChaseActiveGhost(AllDoorsList)
			local function FindGhostState()
				local GhostFolder = workspace:FindFirstChild("GhostChase")
				local GhostModel = nil
				if GhostFolder then
					for _, c in ipairs(GhostFolder:GetChildren()) do
						if c:IsA("Model") then
							GhostModel = c
							break
						end
					end
				end
				local FleeDoor = nil
				for _, Door in ipairs(AllDoorsList or {}) do
					if Door and Door.Parent and Door:GetAttribute("GhostState") == "Fleeing" then
						FleeDoor = Door
						break
					end
				end
				return GhostModel, FleeDoor
			end

			local Ghost, FleeingDoor = FindGhostState()
			if not (Ghost and Ghost.Parent) and not FleeingDoor then return false end

			local CombatCtrl
			pcall(function()
				CombatCtrl = require(ReplicatedStorage.Controllers.CombatController)
			end)

			local StartChase = os.clock()
			local LastTweenPos = nil
			local LastClickAt = 0
			local StepCount = 0

			while Settings.AutoTrickOrTreat and Module:IsHalloweenEventRunning() and os.clock() - StartChase < 30 do
				Ghost, FleeingDoor = FindGhostState()
				if not (Ghost and Ghost.Parent) and not FleeingDoor then
					break
				end

				if IsDCActive() then
					pcall(PickDialogue)
					if IsDCActive() then pcall(DC.close) end
				end

				CollectGhostCandies(AllDoorsList, true)

				if Ghost and Ghost.Parent then
					for _, desc in ipairs(Ghost:GetDescendants()) do
						if desc:IsA("BasePart") then
							desc.CanQuery = true
						end
					end
				end

				local ServerPos = nil
				if FleeingDoor and GhostChase and GhostChase.readLeg and GhostChase.positionAt then
					local okLeg, leg = pcall(GhostChase.readLeg, FleeingDoor)
					if okLeg and leg then
						local tNow = workspace:GetServerTimeNow()
						local okPos, pos = pcall(GhostChase.positionAt, leg, tNow)
						if okPos and typeof(pos) == "Vector3" then
							ServerPos = pos
						end
					end
				end
				local VisualPos = (Ghost and Ghost.Parent) and Ghost:GetPivot().Position or nil
				StepCount = StepCount + 1
				local GhostPos = (StepCount % 2 == 0 and VisualPos) or ServerPos or VisualPos
				if not GhostPos then break end

				local MyChar = lp and lp.Character
				local MyHRP = MyChar and (MyChar:FindFirstChild("HumanoidRootPart") or MyChar.PrimaryPart)
				if not MyHRP then break end

				local GoalCF = CFrame.new(GhostPos + Vector3.new(0, 1, 0))
				local Dist = (GhostPos - MyHRP.Position).Magnitude

				if Dist <= 22 then
					if Tween and Tween.StopTween then Tween:StopTween() end
					LastTweenPos = nil
					pcall(function()
						MyHRP.CFrame = GoalCF
						MyHRP.AssemblyLinearVelocity = Vector3.zero
					end)
				else
					if not LastTweenPos or (GhostPos - LastTweenPos).Magnitude > 6 then
						if Tween and Tween.StopTween then Tween:StopTween() end
						LastTweenPos = GhostPos
					end
					Tween:topos(GoalCF, true)
				end

				if Dist <= 28 then
					UtilQ:AutoHaki()
					UtilQ:EquipWeapon("Melee")
					local Tool = MyChar:FindFirstChildOfClass("Tool")
					if not Tool then
						UtilQ:EquipWeapon()
						Tool = MyChar:FindFirstChildOfClass("Tool")
					end
					if Tool then
						pcall(function() Tool:Activate() end)
						if CombatCtrl and CombatCtrl.Attack then
							pcall(function() CombatCtrl:Attack(Tool) end)
						end
					end
					if Ghost and Ghost.Parent then
						SubFunc:AttackTarget(Ghost)
					end
					if FleeingDoor then
						SubFunc:AttackTarget(FleeingDoor)
					end
					if FastAttack and FastAttack.Attack then
						pcall(FastAttack.Attack)
					end
					if os.clock() - LastClickAt >= 0.14 then
						LastClickAt = os.clock()
						local Cam = workspace.CurrentCamera
						local Vp = Cam and Cam.ViewportSize or Vector2.new(800, 600)
						local Cx, Cy = Vp.X * 0.5, Vp.Y * 0.5
						pcall(function()
							VirtualInputManager:SendMouseButtonEvent(Cx, Cy, 0, true, game, 1)
							task.wait(0.02)
							VirtualInputManager:SendMouseButtonEvent(Cx, Cy, 0, false, game, 1)
						end)
					end
				end

				task.wait(0.04)
			end

			CollectGhostCandies(AllDoorsList)
			return true
		end

		local function RunDialogue(Door, Timeout)
			local Now = tick()
			local HadDialogue = false
			task.wait(0.12)
			while tick() - Now < (Timeout or 4.5) and Settings.AutoTrickOrTreat do
				task.wait(0.12)
				KillNearby(125)
				if Door then AssistOpenDoorTrick(Door) end
				if CG and CG:IsOpen() then
					SolveConcentrationGame(Door, 22)
					HadDialogue = true
				end
				if IsDCActive() then
					pcall(PickDialogue)
					HadDialogue = true
				elseif HadDialogue and not (Door and Door.Parent and Door:GetAttribute("DoorOpen") == true) then
					break
				end
				if Door and Door.Parent and Door:GetAttribute("DoorOpen") == true then
					HadDialogue = true
					break
				end
			end
			if IsDCActive() and not (Door and Door.Parent and Door:GetAttribute("DoorOpen") == true) then
				pcall(DC.close)
			end
			return HadDialogue
		end

		local function WaitForDoorClose(Door, AllDoorsList)
			if not (Door and Door.Parent) then return end
			Module.CurrentHalloweenDoor = Door
			while Settings.AutoTrickOrTreat and Module:IsHalloweenEventRunning() and Door and Door.Parent and Door:GetAttribute("DoorOpen") == true do
				task.wait(0.12)
				KillNearby(125)
				AssistOpenDoorTrick(Door)
				if IsDCActive() then pcall(PickDialogue) end
				if CG and CG:IsOpen() then SolveConcentrationGame(Door, 22) end
				local DidGhost = ChaseActiveGhost(AllDoorsList)
				local DidCandy = CollectGhostCandies(AllDoorsList)
				if not DidGhost and not DidCandy then
					local DoorPos = GetHalloweenDoorPosition(Door)
					if DoorPos then
						local D = UtilQ:GetDistance(DoorPos)
						if not D or D > 18 then
							Tween:topos(CFrame.new(DoorPos + Vector3.new(0, 1.5, 0)), true)
						end
					end
				end
			end
			if Module.CurrentHalloweenDoor == Door then
				Module.CurrentHalloweenDoor = nil
			end
			Module._HoldTurtleDialogue = false
			if IsDCActive() then pcall(DC.close) end
		end

		local function DapperJackGateway()
			local Gateway = workspace:FindFirstChild("DapperJackGateway") or (workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("DapperJackGateway"))
			if Gateway then
				local Prompt = Gateway:FindFirstChildWhichIsA("ProximityPrompt", true)
				local Part = (Prompt and Prompt.Parent and Prompt.Parent:IsA("BasePart") and Prompt.Parent) or Gateway:FindFirstChildWhichIsA("BasePart", true) or Gateway
				if Part then return Part, Prompt end
			end
			local GatePosition = workspace:GetAttribute("DapperJackGateway")
			if typeof(GatePosition) == "Vector3" and workspace:GetAttribute("DapperJackActive") == true then return GatePosition, nil end
			return nil, nil
		end

		local Doors, AllDoors, OpenDoors = Module:GetHalloweenDoors()

		if Module.CurrentHalloweenDoor and Module.CurrentHalloweenDoor.Parent and Module.CurrentHalloweenDoor:GetAttribute("DoorOpen") == true then
			WaitForDoorClose(Module.CurrentHalloweenDoor, AllDoors)
			CollectGhostCandies(AllDoors)
			return task.wait(0.15)
		end

		if KillNearby(80) then
			return task.wait(0.06)
		end

		local GatewayTarget, GatewayPrompt = DapperJackGateway()
		if GatewayTarget then
			local TargetPos = typeof(GatewayTarget) == "Vector3" and GatewayTarget or GatewayTarget.Position
			local Dist = UtilQ:GetDistance(TargetPos)
			if not Dist or Dist > 12 then
				Tween:topos(CFrame.new(TargetPos + Vector3.new(0, 3, 0)), true); return task.wait(0.2)
			end
			if GatewayPrompt then
				pcall(function() GatewayPrompt.Enabled = true; GatewayPrompt.HoldDuration = 0 end)
				if fireproximityprompt then
					local PromptOk, PromptError = pcall(function() ActivatePrompt(GatewayPrompt) end)
					if not PromptOk then warn("[Yellow Hub][Prompt] " .. tostring(PromptError)) end
				end
			end
			if HalloweenEvent then pcall(function() HalloweenEvent:FireServer("DapperJackArenaEnter") end) end
			return task.wait(0.5)
		end

		if ChaseActiveGhost(AllDoors) then
			return task.wait(0.08)
		end

		if CollectGhostCandies(AllDoors) then
			return task.wait(0.1)
		end

		if CG and CG:IsOpen() then
			SolveConcentrationGame((Module.CurrentHalloweenDoor and Module.CurrentHalloweenDoor.Parent and Module.CurrentHalloweenDoor) or (OpenDoors and OpenDoors[1]), 22)
			return task.wait(0.1)
		end

		if IsDCActive() then
			pcall(PickDialogue)
		end

		if #Doors > 0 then
			local TargetDoor = Doors[1]
			if not (TargetDoor and TargetDoor.Parent) then return task.wait(0.1) end

			local StandPos = GetHalloweenDoorPosition(TargetDoor)
			if not StandPos then
				Module.SkippedDoors[TargetDoor] = workspace:GetServerTimeNow() + 8
				return task.wait(0.1)
			end

			if TargetDoor:GetAttribute("DoorOpen") == true then
				WaitForDoorClose(TargetDoor, AllDoors)
				CollectGhostCandies(AllDoors)
				Module.SkippedDoors[TargetDoor] = workspace:GetServerTimeNow() + 10
				return task.wait(0.2)
			end

			local Proximity = TargetDoor:FindFirstChild("Proximity")
			local Prompt = (Proximity and Proximity:FindFirstChildWhichIsA("ProximityPrompt")) or TargetDoor:FindFirstChildWhichIsA("ProximityPrompt", true)

			local Dist = UtilQ:GetDistance(StandPos)
			if not Dist or Dist > 12 then
				Tween:topos(CFrame.new(StandPos + Vector3.new(0, 1.5, 0)), true)
				return task.wait(0.2)
			end

			KillNearby(125)

			Module.CurrentHalloweenDoor = TargetDoor

			if Prompt then
				if fireproximityprompt then
					local PromptOk, PromptError = pcall(function() ActivatePrompt(Prompt) end)
					if not PromptOk then warn("[Yellow Hub][Prompt] " .. tostring(PromptError)) end
				end
			end

			local FuncOk = false
			if HalloweenFunction then
				local Ok, Res = pcall(function() return HalloweenFunction:InvokeServer(TargetDoor) end)
				if Ok and Res ~= false then FuncOk = true end
			end
			local Func2 = Remotes:FindFirstChild("Func")
			if Func2 and Func2 ~= HalloweenFunction then
				local Ok, Res = pcall(function() return Func2:InvokeServer(TargetDoor) end)
				if Ok and Res ~= false then FuncOk = true end
			end
			pcall(function() CommF_:InvokeServer("HalloweenDoor", TargetDoor) end)

			local HadDialogue = RunDialogue(TargetDoor, 4.5)
			if CG and CG:IsOpen() then SolveConcentrationGame(TargetDoor, 22) end

			if TargetDoor:GetAttribute("DoorOpen") == true then
				WaitForDoorClose(TargetDoor, AllDoors)
			elseif Module.CurrentHalloweenDoor == TargetDoor then
				Module.CurrentHalloweenDoor = nil
			end

			if IsDCActive() then pcall(DC.close) end

			if HalloweenEvent then
				pcall(function() HalloweenEvent:FireServer("AcceptReward") end)
				task.wait(0.12)
				pcall(function() HalloweenEvent:FireServer("TreatDialogueClosed") end)
			end
			if Settings.AutoRecallDoorMobs ~= false and HalloweenEvent then
				task.wait(0.15)
				pcall(function() HalloweenEvent:FireServer("RecallDoorMobs", TargetDoor) end)
			end

			KillNearby(125)
			CollectGhostCandies(AllDoors)

			local WasOpened = TargetDoor:GetAttribute("DoorOpen") == true or TargetDoor:GetAttribute("CooldownUntil")
			Module.SkippedDoors[TargetDoor] = workspace:GetServerTimeNow() + ((WasOpened or HadDialogue or FuncOk) and 10 or 8)
			return task.wait(0.25)
		end

		if not AllDoors or #AllDoors == 0 then
			local EventAreaCF = (Sea_1 and ((TPIslands and TPIslands["Sea 1"] and TPIslands["Sea 1"]["Middle Town"]) or CFrame.new(-703.16748, 9.55188751, 1575.1864)))
				or (Sea_2 and ((TPIslands and TPIslands["Sea 2"] and TPIslands["Sea 2"]["Cafe"]) or CFrame.new(-385.250916, 73.0458984, 297.388397)))
				or (Sea_3 and ((TPIslands and TPIslands["Sea 3"] and TPIslands["Sea 3"]["Mansion"]) or CFrame.new(-12548, 337, -7481)))
			if EventAreaCF then
				if typeof(EventAreaCF) == "Vector3" then EventAreaCF = CFrame.new(EventAreaCF) end
				Tween:topos(EventAreaCF, true)
				return task.wait(0.2)
			end
		end

		if Tween and Tween.StopTween then Tween:StopTween() end
		task.wait(0.5)
		return
	end, true)
end
function Module:CoreSetup()
	if self.SetupData then self:SetupData() end
end

function Module:CombatHooks()
	if self.LoadFunctions then self:LoadFunctions() end
end

function Module:RuntimeServices()
	if self.LoadLoops then self:LoadLoops() end
end

local function ExecuteStage(StageName, ...)
	local StartTime = tick()
	local StageFunction = Module[StageName]
	if type(StageFunction) ~= "function" then
		warn("[Yellow Hub] Missing stage: " .. tostring(StageName))
		return false
	end
	local Ok, Err = pcall(StageFunction, Module, ...)
	if not Ok then
		warn("[Yellow Hub] Stage " .. StageName .. " failed: " .. tostring(Err))
		return false
	end
	local Elapsed = tick() - StartTime
	print(string.format("[Yellow Hub] %s initialized in %.4fs", StageName, Elapsed))
	return true
end

if not ExecuteStage("CoreSetup") then return end
if not ExecuteStage("CombatHooks") then return end
if not ExecuteStage("RuntimeServices") then return end

_spawn(function()
	if not ExecuteStage("LoadLibrary") then return end
    -- Startup callbacks may run during control construction. Clear all boat state before arming.
    for Key in pairs(Module.BoatWorkers) do Settings[Key] = false end
    for Key in pairs(Module.BoatNoRestore) do Settings[Key] = false end
    Module.BoatDriveArmed = false
    Module.SeaCombatTarget, Module.SeaCombatType = nil, nil
    Module.SeaReturnToBoat, Module.SeaWasInCombat = false, false
    Tween:StopBoatTween()
    Module.BoatControlsReady = true
    task.wait(1.5)
	Module:SendNotify("Yellow Hub Fully Loaded", "All Functions, Modules, Dependencies, Successfully loaded.", 8)
	task.wait(1)
	Module:SendNotify("Yellow Hub (INFO)", "Yellow Hub Script is 100% Free and Keyless", 8)
    -- Diagnostic build: do not auto-execute the additional remote Weebo.lua payload.
end)
