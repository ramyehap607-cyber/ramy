
local Config = {
	FPSCap       = 60,        -- 0 = uncapped (if supported by the executor)
	FlySpeed     = 60,        -- manual flight speed
	BuyRods      = true,       -- special rods first; general rod purchases start at RodPurchaseStartLevel
	RodPurchaseStartLevel = 950, -- do not buy ordinary rods before this level
	FortuneRodLevelLimit = 250, -- buy Fortune Rod before reaching this level, as soon as affordable
	OscarRodLevel = 250, -- begin Great Rod of Oscar progression at this level
	CleverPriorityRods = { ["Fortune Rod"] = true, ["Great Rod of Oscar"] = true },
	ExploreShops = true,       -- visit islands to find rod shops whose spot is not known yet
	KeepCash     = 0,          -- never spend below this many C$
	SkipRods     = {},         -- rods never to buy, e.g. { ["Training Rod"] = true }
	Travel       = "teleport", -- "teleport" (instant, free) or "respawn" (server moves you, costs 10% of your C$ per hop)
	EverturnForestOnly = true, -- stay at the custom Everturn Forest fishing position
	EverturnForestPosition = { 2540, 138, -2568 },
	UnlockShadyBazaar = false, -- automatically complete the Shady Bazaar quest chain when enabled
	SpearHunter = false, -- track and approach Secret / Exotic / Mythical / Legendary roaming fish (tracking stage)
	SpearName = "Flimsy Spear",
	SpearApproachHeight = 5, -- studs above the roaming fish center while approaching
	SpearRetargetSeconds = 1.25,
	SellEvery    = 20,         -- sell after this many catches (it also sells before every purchase)
	SellAllFish  = true,       -- the merchant only sells the rarities ticked in the game's "Auto-sell Preferences";
	                           -- true ticks every fish rarity (Legendary, Mythical, Exotic, Secret...) and keeps KeepUnsold
	KeepUnsold   = { Gemstone = true, Fragment = true, Relic = true, Seed = true }, -- crafting stuff + relics
	OpenCrates   = { ["Bait Crate"] = true, ["Quality Bait Crate"] = true, ["Tropical Bait Crate"] = true, ["Coral Geode"] = true },
	                           -- opened before every sale (worth more opened); other crates sell for more than they give
	AutoEnchant  = true,       -- at night, roll Enchant / Cosmic relics on the farming rod until its enchant is good
	EnchantMin   = 50,         -- keep a primary enchant scoring at least this (Clever 100, Insight 90, Hasty 75, Divine 55...)
	UsePotions   = true,       -- drink the luck / lure / XP potions you own (none can be bought with C$)
	UseTotems    = true,       -- buy Sundial Totems (2k) and use one when a night farms 10%+ worse than day at your spot
	AuroraTotem  = true,       -- once every rod is bought and you hold 650k+: buy an Aurora Totem (500k) and use it at night (7x luck)
	Craft        = true,       -- craft rods once you hold their materials, and never sell those materials	
	BestiaryRods = true,       -- when you can afford a bestiary-locked rod (Firefly, Frog), fish that island until it unlocks
	Merchant     = true,       -- check the travelling merchant's docks for rods it sells (Midas, Mythical)
	AllowRiskyAreas = false,   -- also buy rods in hazardous / never-visited areas (Mariana's Veil, Cryogenic Canal)
	UseBait      = true,       -- keep your best bait equipped
	HuntEvents   = false,      -- event/hunt fish zones (Monstrous Cusk, Sei Whale, sharks...): fish them from a boat
	HuntAll      = true,       -- true = every event (rare fish); false = only when the event out-earns your current spot in XP
	HuntSkip     = { ["Sei Whale Pool"] = true }, -- events never to go to (zone names)
	BuyBait      = true,       -- buy Bait Crates (120 C$ at Roslit) 100 at a time and fish with their best baits (~+30% XP/h)
	DoMastery    = true,       -- rod mastery quests (uses the Flimsy Rod for its first 20 catches)
	ClaimRewards = true,       -- daily reward, rod journal XP, bestiary rewards
	SkipTutorial = false, -- complete the tutorial steps instead of skipping them
	ShakeEvery   = 0.26,       -- seconds between shakes (game limit 0.25; 0.2 gets the cast reset by the server)
	ReelDelay    = 0,          -- extra seconds before landing a fish (0 = instant perfect catch)
	LowGraphics  = true,       -- local-only settings: no rain, clouds, camera/wind shake, cutscenes
	AntiAFK      = true,
	Status       = true,       -- one line of status text in the top-left corner (no buttons)
	Prints       = false,      -- console log (the game can upload your console, so it is off)
	ScriptFile   = "fisch_farm.lua", -- if this file is in your executor workspace, the farm restarts after a place teleport
}

local env = getgenv()
if type(env.FischConfig) == "table" then
	for k, v in pairs(env.FischConfig) do Config[k] = v end
end
env.FischConfig = Config -- UI changes remain available to the teleport-restarted script

-- Named configuration profiles. Each profile owns a deep copy of every Config value.
local HttpService = game:GetService("HttpService")
local CONFIG_FILE = "ryno_fisch_configs.json"
local CONFIG_PROFILES = { active = "Default", profiles = {} }
local function deepCopy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for k, v in pairs(value) do out[deepCopy(k)] = deepCopy(v) end
	return out
end
local function configSnapshot()
	local out = {}
	for k, v in pairs(Config) do out[k] = deepCopy(v) end
	return out
end
local DEFAULT_CONFIG = configSnapshot()
local function applyConfigSnapshot(snapshot)
	for k in pairs(Config) do Config[k] = nil end
	for k, v in pairs(DEFAULT_CONFIG) do Config[k] = deepCopy(v) end
	for k, v in pairs(snapshot or {}) do Config[k] = deepCopy(v) end
	env.FischConfig = Config
end
local function persistProfiles()
	if not writefile then return false, "executor writefile is unavailable" end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(CONFIG_PROFILES) end)
	if not ok then return false, tostring(encoded) end
	local wrote, err = pcall(writefile, CONFIG_FILE, encoded)
	return wrote, err
end
local function loadProfilesFromDisk()
	if not (readfile and isfile) then return end
	local ok, decoded = pcall(function()
		if not isfile(CONFIG_FILE) then return nil end
		return HttpService:JSONDecode(readfile(CONFIG_FILE))
	end)
	if ok and type(decoded) == "table" and type(decoded.profiles) == "table" then
		CONFIG_PROFILES = decoded
		CONFIG_PROFILES.active = type(CONFIG_PROFILES.active) == "string" and CONFIG_PROFILES.active or "Default"
	end
end
loadProfilesFromDisk()
local createdDefaultProfile = type(CONFIG_PROFILES.profiles.Default) ~= "table"
if createdDefaultProfile then
	CONFIG_PROFILES.profiles.Default = configSnapshot()
end
local startupProfile = CONFIG_PROFILES.profiles[CONFIG_PROFILES.active]
if type(startupProfile) ~= "table" then
	CONFIG_PROFILES.active = "Default"
	startupProfile = CONFIG_PROFILES.profiles.Default
end
applyConfigSnapshot(startupProfile)
if createdDefaultProfile and writefile then pcall(persistProfiles) end
if env.FischFarm and env.FischFarm.stop then pcall(env.FischFarm.stop) end
if delfile then pcall(delfile, "fisch_farm.stopped") end -- a fresh run turns the teleport restart back on

local S = {
	running = true, paused = false, conns = {}, status = "starting", catches = 0, sinceSell = 0, bought = 0,
	startT = os.clock(), throw = {}, stands = {}, blocked = {}, shopPos = {}, explored = {},
	mastery = {}, xpCache = {}, lastFish = "-", hidden = {},
	spearTarget = nil, spearMoveAt = 0, spearLastTarget = "-",
}
env.FischFarm = S

local setId = setthreadidentity or set_thread_identity or setidentity or function() end
pcall(setId, 2) -- game modules must be required at identity 2

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local PPS = game:GetService("ProximityPromptService")
local PFS = game:GetService("PathfindingService")

-- a restart queued with queue_on_teleport runs before the game (and even LocalPlayer) exists
if not game:IsLoaded() then game.Loaded:Wait() end
local LP = Players.LocalPlayer
while not LP do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LP = Players.LocalPlayer
end
-- Let the loading screen finish BEFORE requiring any game module (requiring them early can hang the loader)
do
	local start = os.clock()
	local pg = LP:WaitForChild("PlayerGui", 60)
	task.wait(2) -- give the loading gui time to appear
	while not LP:GetAttribute("SpawnFinished") and os.clock() - start < 180 do
		local load = pg and pg:FindFirstChild("loading")
		if load and load.Enabled then
			task.spawn(function()
				pcall(setId, 8)
				pcall(function()
					local VIM = game:GetService("VirtualInputManager")
					VIM:SendKeyEvent(true, Enum.KeyCode.F13, false, game)
					task.wait(0.05)
					VIM:SendKeyEvent(false, Enum.KeyCode.F13, false, game)
				end)
			end)
		elseif os.clock() - start > 20 then
			break -- no loading screen present
		end
		task.wait(2)
	end
	task.wait(3)
	pcall(setId, 2)
end

local Net = RS:WaitForChild("packages"):WaitForChild("Net")
local Ev = RS:WaitForChild("events")
local function R(name) return Net:FindFirstChild(name) end

local Lib = RS:WaitForChild("shared"):WaitForChild("modules"):WaitForChild("library")
local RodsLib = require(Lib:WaitForChild("rods"))
local FishLib = require(Lib:WaitForChild("fish"))
local ZoneLib = require(Lib.fish:WaitForChild("zones"))
local RarLib = require(Lib:WaitForChild("rarities"))
local BaitLib = require(Lib:WaitForChild("bait"))
local Mastery = (function() local ok, m = pcall(require, Lib.rods:WaitForChild("mastery")) return ok and m and m.Mastery or {} end)()
local RC = require(RS:WaitForChild("client"):WaitForChild("legacyControllers"):WaitForChild("ReelController"))
local DCmod = require(RS.client.legacyControllers:WaitForChild("DataController"))
local Repl, Inv = DCmod.PlayerDataReplicator, DCmod.InventoryReplicator
local EnchLib = (function() local ok, m = pcall(require, Lib.rods:WaitForChild("enchants")) return ok and m and m.Enchants or {} end)()
local function lazy(path)
	local cache
	return function()
		if cache == nil then
			local ok, m = pcall(function() return require(path()) end)
			cache = ok and m or false
		end
		return cache or nil
	end
end
local FU = lazy(function() return RS.shared.utils.FischUtils end)
local QS = lazy(function() return RS.shared.modules.QuestShared end)
local BestiaryMod = lazy(function() return RS.shared.modules.Bestiary end)
local Locations = lazy(function() return Lib.locations end)
local SettingsC = lazy(function() return RS.client.legacyControllers.SettingsController end)
local RecipeLib = lazy(function() return Lib.recipes end)
local StatusC = lazy(function() return RS.client.legacyControllers.StatusEffectsController end)

local function log(...) if Config.Prints then print("[Fisch]", ...) end end
local function conn(sig, fn) local c = sig:Connect(fn) table.insert(S.conns, c) return c end
local function setStatus(s) if S.status ~= s then S.status = s log(s) end end
-- skip something for a while (secs) or for this session (no secs)
local function block(key, secs) S.blocked[key] = secs and (os.clock() + secs) or math.huge end
local function blocked(key) local t = S.blocked[key] return t ~= nil and os.clock() < t end
-- a rod whose purchase keeps failing waits longer each time (doubling, up to 4 h)
function S.failBuy(name, secs)
	S.buyFails = S.buyFails or {}
	local n = (S.buyFails[name] or 0) + 1
	S.buyFails[name] = n
	block(name, math.min(secs * 2 ^ (n - 1), 4 * 3600))
end

---------------------------------------------------------------- player data
local function statsFolder()
	local ps = workspace:FindFirstChild("PlayerStats")
	local a = ps and ps:FindFirstChild(LP.Name)
	local t = a and a:FindFirstChild("T")
	local b = t and t:FindFirstChild(LP.Name)
	return b and b:FindFirstChild("Stats")
end
local function stat(name)
	local s = statsFolder()
	local v = s and s:FindFirstChild(name)
	return v and v.Value
end
local function level() return tonumber(stat("realLevel")) or 0 end
local function xpNow() return tonumber(stat("xp")) or 0 end
local function cash()
	local ls = LP:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("C$")
	return c and c.Value or 0
end
-- C$ we may spend; with Travel = "respawn" the hop to a shop costs 10% of what you carry
local function budget() return cash() * (Config.Travel == "respawn" and 0.9 or 1) - (Config.KeepCash or 0) end
local function ownedRods() return Repl:TryIndex({ "Rods" }) or {} end
local function ownsRod(name) return Repl:TryIndex({ "Rods", name }) ~= nil end
local function rodCount() local n = 0 for _ in pairs(ownedRods()) do n += 1 end return n end
-- inventory replica: { [uid] = { name, sub = { Stack, Mutation, Favourited, ... } } }
local function invItems() return Inv:TryIndex({ "Inventory" }) or {} end
local function countItem(name, mutation)
	local n = 0
	for _, e in pairs(invItems()) do
		if e.name == name and (mutation == nil or (e.sub and e.sub.Mutation) == mutation) then n += (e.sub and e.sub.Stack) or 1 end
	end
	return n
end
local function itemUid(name)
	for uid, e in pairs(invItems()) do if e.name == name then return uid end end
end
-- luck / lure / XP that a rod's two enchants add (perfect-catch stacking passives sit at their max)
local function enchantBoost(rodName)
	local r = Repl:TryIndex({ "Rods", rodName })
	local luck, lure, xp, key = 0, 0, 1, ""
	for _, en in ipairs({ r and r.enchant or "none", r and r.secondaryEnchant or "none" }) do
		local e = EnchLib[en]
		key ..= en
		if type(e) == "table" then
			luck += tonumber(e.Luck) or 0
			lure += tonumber(e.Lure) or 0
			xp *= tonumber(e.XpMultiply) or 1
			for _, p in pairs(type(e.FishingPassives) == "table" and e.FishingPassives or {}) do
				if type(p) == "table" and tonumber(p.MaxBoost) then lure += tonumber(p.MaxBoost) end
			end
		end
	end
	return luck, lure, xp, key
end
local function xpNeed(L) return L * (L <= 1000 and 190 or 190 * 2 ^ (math.floor((L - 1001) / 500) + 1)) end
-- a lump of XP crossing two level-ups gets its remainder halved, so big rewards wait for a level where they fit
local function lumpSafe(amount) local L = level() return xpNow() + amount < xpNeed(L) + xpNeed(L + 1) end
local function cycle() local w = RS:FindFirstChild("world") local c = w and w:FindFirstChild("cycle") return c and c.Value or "Day" end

---------------------------------------------------------------- character
local function char() return LP.Character end
local function hum() local c = char() return c and c:FindFirstChildOfClass("Humanoid") end
local function root() local c = char() return c and c:FindFirstChild("HumanoidRootPart") end
local function backpack() return LP:FindFirstChildOfClass("Backpack") end
local function isRod(t) return t and t:IsA("Tool") and t:FindFirstChild("values") and t.values:FindFirstChild("state") and RodsLib[t.Name] ~= nil end
local function heldRod()
	local c = char()
	if not c then return end
	for _, t in ipairs(c:GetChildren()) do if isRod(t) then return t end end
end

-- Manual flight. The farm loop pauses while flight is enabled so its navigation does not fight the controls.
function S.setFly(enabled)
	enabled = enabled == true	
	if enabled then
		if S.fly then return true end
		local r, h = root(), hum()
		if not (r and h) then return false end
		local UIS = game:GetService("UserInputService")
		local RunService = game:GetService("RunService")
		local velocity = Instance.new("BodyVelocity")
		velocity.Name = "RynoFlyVelocity"
		velocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		velocity.P = 1e4
		velocity.Velocity = Vector3.zero
		velocity.Parent = r
		local gyro = Instance.new("BodyGyro")
		gyro.Name = "RynoFlyGyro"
		gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
		gyro.P = 1e4
		gyro.CFrame = r.CFrame
		gyro.Parent = r
		h.PlatformStand = true
		S.fly, S.flyVelocity, S.flyGyro, S.flyHumanoid = true, velocity, gyro, h
		S.flyConn = RunService.RenderStepped:Connect(function()
			if not S.running or not S.fly then return end
			local currentRoot = root()
			local camera = workspace.CurrentCamera
			if not (currentRoot and camera and velocity.Parent and gyro.Parent) then return end
			local move = Vector3.zero
			local cf = camera.CFrame
			if UIS:IsKeyDown(Enum.KeyCode.W) then move += cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.S) then move -= cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.D) then move += cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.A) then move -= cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.yAxis end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl) then move -= Vector3.yAxis end
			if move.Magnitude > 1 then move = move.Unit end
			velocity.Velocity = move * math.clamp(tonumber(Config.FlySpeed) or 60, 10, 200)
			gyro.CFrame = CFrame.lookAt(currentRoot.Position, currentRoot.Position + cf.LookVector)
		end)
		setStatus("manual flight enabled")
		return true
	end
	S.fly = false
	if S.flyConn then pcall(function() S.flyConn:Disconnect() end) S.flyConn = nil end
	for _, obj in ipairs({S.flyVelocity, S.flyGyro}) do
		if obj and obj.Parent then pcall(function() obj:Destroy() end) end
	end
	S.flyVelocity, S.flyGyro = nil, nil
	local h = S.flyHumanoid or hum()
	S.flyHumanoid = nil
	if h and h.Parent then
		h.PlatformStand = false
		pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
	end
	if S.running then setStatus("flight disabled") end
	return true
end
local function rodState(rod) return rod and rod.values.state.Value or 0 end
-- RodState: 3 Equipped, 4 Casting, 5 Searching, 6 Luring (shake), 7 PreReel, 8 Reeling, 9 CatchFinished

---------------------------------------------------------------- world helpers
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
rayParams.RespectCanCollide = true
local function ray(from, dir)
	rayParams.FilterDescendantsInstances = { char(), workspace:FindFirstChild("zones") }
	return workspace:Raycast(from, dir, rayParams)
end
local function inBox(part, pos)
	local p = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end
local function fishingZoneAt(pos)
	local zones = workspace:FindFirstChild("zones")
	local f = zones and zones:FindFirstChild("fishing")
	local best, bp = nil, -math.huge
	if not f then return nil end
	for _, z in ipairs(f:GetChildren()) do
		if z:IsA("BasePart") and inBox(z, pos) then
			local pr = ZoneLib[z.Name] and ZoneLib[z.Name].Priority or 0
			if pr > bp then best, bp = z.Name, pr end
		end
	end
	return best
end
-- zones the server guards (locked areas); never teleport into one
local function guardedZone(pos)
	for _, z in ipairs(CS:GetTagged("Anti_Zone_Exploit")) do
		if z:IsA("BasePart") and inBox(z, pos) then return z.Name end
	end
end
local function stream(pos, timeout)
	local done = false
	task.spawn(function() pcall(LP.RequestStreamAroundAsync, LP, pos, timeout or 4) done = true end)
	local t = os.clock()
	while not done and os.clock() - t < (timeout or 4) and S.running do task.wait(0.1) end
end

---------------------------------------------------------------- moving
local function putRodAway()
	local rod = heldRod()
	if rod and rodState(rod) >= 4 then
		pcall(function() R("RE/FishingRod/Reset"):FireServer() end)
		task.wait(0.4)
	end
	local h = hum()
	if h then
		if h.SeatPart then h.Sit = false h:ChangeState(Enum.HumanoidStateType.Jumping) task.wait(0.2) end
		h:UnequipTools()
	end
end

local function settle()
	local h, t = hum(), os.clock()
	while h and h.FloorMaterial == Enum.Material.Air and os.clock() - t < 2.5 do task.wait(0.1) end
end

-- instant client teleport (the game's own teleports also just pivot the character)
local function teleport(cf)
	local c, r = char(), root()
	if not (c and r) then return false end
	if guardedZone(cf.Position) then log("skip guarded zone", guardedZone(cf.Position)) return false end
	putRodAway()
	stream(cf.Position, 2.5)
	for _, n in ipairs({ "Anchor", "ZiplineAlignPos", "ZiplineAlignOrient", "RootPartAlignAttachment" }) do
		local x = r:FindFirstChild(n)
		if x then x:Destroy() end
	end
	r.AssemblyLinearVelocity = Vector3.zero
	-- hold still until the floor has streamed in, or a long jump can drop you through unloaded ground
	r.Anchored = true
	c:PivotTo(cf)
	local t = os.clock()
	repeat
		task.wait(0.1)
		local floor = ray(cf.Position, Vector3.new(0, -25, 0))
	until (floor and floor.Material ~= Enum.Material.Water) or os.clock() - t > 3
	r.Anchored = false
	settle()
	r = root()
	return r ~= nil and (r.Position - cf.Position).Magnitude < 30
end

-- server-side move: die and let the server spawn you at cf (game's RespawnController path). Costs 10% C$.
local lastHop = 0
local function respawnAt(cf)
	local gsp = R("RF/GetSpawnPosition")
	local ok, f = pcall(getcallbackvalue, gsp, "OnClientInvoke")
	local h = hum()
	if not (ok and type(f) == "function" and h) then return false end
	if os.clock() - lastHop < 12 then task.wait(12 - (os.clock() - lastHop)) end
	lastHop = os.clock()
	putRodAway()
	local died = false
	local c = h.Died:Connect(function() died = true end)
	h.Health = 0
	local t = os.clock()
	while not died and os.clock() - t < 3 do task.wait() end
	c:Disconnect()
	if not died then return false end
	task.wait()
	pcall(debug.setupvalue, f, 1, cf)
	local nc = LP.CharacterAdded:Wait()
	t = os.clock()
	repeat task.wait(0.2) until (nc:GetPivot().Position - cf.Position).Magnitude < 30 or os.clock() - t > 20
	task.wait(1)
	pcall(debug.setupvalue, f, 1, nil)
	settle()
	return (nc:GetPivot().Position - cf.Position).Magnitude < 30
end

local function walkTo(pos)
	local h, r = hum(), root()
	if not (h and r) then return false end
	local path = PFS:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
	if pcall(path.ComputeAsync, path, r.Position, pos) and path.Status == Enum.PathStatus.Success then
		for _, wp in ipairs(path:GetWaypoints()) do
			if not S.running then return false end
			if wp.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
			h:MoveTo(wp.Position)
			local t = os.clock()
			while (r.Position * Vector3.new(1, 0, 1) - wp.Position * Vector3.new(1, 0, 1)).Magnitude > 2.5 and os.clock() - t < 3 do task.wait(0.05) end
		end
	end
	return (r.Position - pos).Magnitude < 8
end

local function goTo(cf)
	local r = root()
	if not r or guardedZone(cf.Position) then return false end
	local d = (r.Position - cf.Position).Magnitude
	if d < 4 then
		r.CFrame = CFrame.new(r.Position) * cf.Rotation
		return true
	end
	if Config.Travel == "respawn" then
		if d < 250 and walkTo(cf.Position) then root().CFrame = CFrame.new(root().Position) * cf.Rotation return true end
		if respawnAt(cf) then return true end
	end
	return teleport(cf)
end

---------------------------------------------------------------- expected XP per catch (port of the game's fish pool)
-- the pool also reads the season, the weather and the Fireflies event. `what` asks "what if":
-- { cycle = "Day", weather = { Rain = true }, fireflies = false } (used to decide on totems)
local Totem = { SW = lazy(function() return RS.shared.modules.SharedWeather end), WLib = lazy(function() return Lib.weathers end) }
local function expectedXP(zoneName, rodName, what)
	local W = RS:FindFirstChild("world")
	local function wv(n, d) local v = W and W:FindFirstChild(n) return v and v.Value or d end
	local cyc = (what and what.cycle) or cycle()
	local wset, lm = {}, 1
	if what and what.weather then
		wset = what.weather
	else
		local sw = Totem.SW()
		local ok, act = pcall(function() return sw.GetAllActive() end)
		for _, n in ipairs(ok and type(act) == "table" and act or {}) do wset[n] = true end
	end
	local wl, names = Totem.WLib() or {}, {}
	for n in pairs(wset) do
		names[#names + 1] = n
		local d = wl[n] -- weather luck (Aurora Borealis: LuckMultiply 6)
		lm += type(d) == "table" and type(d.StatBoosts) == "table" and tonumber(d.StatBoosts.LuckMultiply) or 0
	end
	table.sort(names)
	local sl = wv("luck_Server", 1)
	lm += (sl == 1 and 0 or sl) + wv("luck_ServerSide", 0) + (wv("luck_Luck", 1) - 1) -- server luck events
	local season = wv("season", "")
	local ff = wv("event", "") == "Night of the Fireflies"
	if what and what.fireflies ~= nil then ff = what.fireflies end
	local eLuck, _, _, eKey = enchantBoost(rodName)
	local key = table.concat({ zoneName, rodName, cyc, eKey, table.concat(names, ","), lm, season, tostring(ff) }, "|")
	if S.xpCache[key] then return S.xpCache[key] end
	local z, rd = ZoneLib[zoneName], RodsLib[rodName]
	if not (type(z) == "table" and type(z.Pool) == "table" and type(rd) == "table") then return 0 end
	local str = tonumber(rd.Strength) or 0
	local luck = ((tonumber(rd.Luck) or 0) + eLuck) * (1 + (lm - 1) / 4) -- the game damps luck multipliers by 4
	local groups, rarities = RarLib.OrderedChanceGroups or {}, RarLib.Rarities or {}
	local weight, sums, members, carry = {}, {}, {}, 0
	for i = #groups, 1, -1 do
		local g = groups[i]
		local gw = g.BaseChance * ((z.RarityBaseChanceBoosts or {})[g.Name] or 1)
			+ luck / 100 * g.LuckFactor * ((z.RarityLuckFactorBoosts or {})[g.Name] or 1)
		members[i] = {}
		local s = 0
		for _, fn in ipairs(z.Pool) do
			local f = FishLib[fn]
			local grp = f and (f.ChanceGroup or (rarities[f.Rarity] and rarities[f.Rarity].ChanceGroup))
			if f and type(f.Chance) == "number" and f.Chance > 0 and grp == g.Name and type(f.WeightPool) == "table" and f.WeightPool[1] / 10 <= str then
				s += f.Chance
				members[i][fn] = f.Chance / (f.FinalChanceDivisor or 1)
			end
		end
		if s > 0 then weight[i] = math.max(gw, 0) + carry sums[i] = s carry = 0 else carry += gw end
	end
	if carry > 0 and (weight[2] or 0) > 0 then weight[2] += carry end
	local total, acc = 0, {}
	for i, m in pairs(members) do
		if sums[i] and weight[i] then
			for fn, c in pairs(m) do
				local x = math.max(c / sums[i] * weight[i], c / 2000)
				local f = FishLib[fn]
				if type(f.Seasons) == "table" and #f.Seasons > 0 and f.Seasons[1] ~= "None" then x *= table.find(f.Seasons, season) and 1.2 or 0.9 end
				if type(f.Weather) == "table" then for _, w in ipairs(f.Weather) do if wset[w] then x *= 1.35 break end end end
				if f.FavouriteTime and f.FavouriteTime ~= "None" then
					if f.FavouriteTime ~= cyc then x *= 0.25 end
					if f.FavouriteTime == "Night" and ff then x *= 2 end -- Night of the Fireflies
				end
				acc[fn] = x
				total += x
			end
		end
	end
	local e = 0
	if total > 0 then for fn, x in pairs(acc) do e += x / total * (tonumber(FishLib[fn].XP) or 0) end end
	S.xpCache[key] = e
	return e
end

---------------------------------------------------------------- fishing spots (stands checked live)
local everturnPos = Config.EverturnForestPosition or { 2540, 138, -2568 }
local SPOTS = {
	{ zone = "Everturn Forest", anchor = Vector3.new(tonumber(everturnPos[1]) or 2540, tonumber(everturnPos[2]) or 138, tonumber(everturnPos[3]) or -2568), dir = 0 },
}

local function dirVec(a) return Vector3.new(math.sin(math.rad(a)), 0, math.cos(math.rad(a))) end
local function throwOf(rodName)
	if S.throw[rodName] then return S.throw[rodName] end
	local d = RodsLib[rodName]
	return math.clamp((tonumber(d and d.LineDistance) or 19) + 2, 10, 30)
end

-- would a cast from stand at angle a (to distance throw +-3) land in this zone's water?
local function castOk(stand, groundY, a, throw, zone)
	local dir = dirVec(a)
	for _, dd in ipairs({ throw - 3, throw, throw + 3 }) do
		local land = stand + dir * dd
		local r = ray(land + Vector3.new(0, 12, 0), Vector3.new(0, -45, 0))
		if not (r and r.Material == Enum.Material.Water) then return false end
		local drop = groundY - r.Position.Y
		if drop < 0.5 or drop > 10 then return false end
		if fishingZoneAt(Vector3.new(land.X, r.Position.Y - 1, land.Z)) ~= zone then return false end
		local from = stand + Vector3.new(0, 2, 0)
		local los = ray(from, (r.Position + Vector3.new(0, 1, 0)) - from)
		if los and los.Material ~= Enum.Material.Water then return false end
	end
	return true
end

local function groundAt(pos, up)
	up = up or 30
	local g = ray(pos + Vector3.new(0, up, 0), Vector3.new(0, -(up + 50), 0))
	if not g or g.Material == Enum.Material.Water then return end
	local inst = g.Instance
	if inst ~= workspace.Terrain and (not inst.CanCollide or inst.Transparency >= 1) then return end
	if ray(g.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, 12, 0)) then return end -- no headroom
	return g.Position
end

-- grid search around the anchor for a stand on real ground that casts into the zone (the server refuses casts
-- from anything it cannot see, so the stand has to be part of the map)
local function findStand(zone, anchor, throw, radius)
	local best, n = nil, 0
	for dx = -radius, radius, 4 do
		for dz = -radius, radius, 4 do
			n += 1
			if n % 100 == 0 then task.wait() end
			local g = groundAt(anchor + Vector3.new(dx, 0, dz))
			if g and not guardedZone(g + Vector3.new(0, 3, 0)) then
				local stand = g + Vector3.new(0, 3, 0)
				local good = {}
				for i = 0, 23 do good[i] = castOk(stand, g.Y, i * 15, throw, zone) end
				local bestLen, bestMid, len, start = 0, nil, 0, 0
				for i = 0, 47 do
					if good[i % 24] then
						if len == 0 then start = i end
						len += 1
						if len > bestLen and len <= 24 then bestLen = len bestMid = (start + math.floor(len / 2)) % 24 end
					else
						len = 0
					end
				end
				if bestLen >= 3 then
					local score = math.min(bestLen, 12) * 2 - (stand - anchor).Magnitude / 25
					if not best or score > best.score then best = { pos = stand, dir = bestMid * 15, score = score } end
				end
			end
		end
	end
	return best
end

local function standKey(spot, rodName) return spot.zone .. "|" .. math.floor(throwOf(rodName) + 0.5) end
local function standFor(spot, rodName)
	local throw = math.floor(throwOf(rodName) + 0.5)
	local key = standKey(spot, rodName)
	local cached = S.stands[key]
	if cached ~= nil then return cached or nil end -- false = searched before and nothing workable
	if not goTo(CFrame.lookAt(spot.anchor, spot.anchor + dirVec(spot.dir))) then return end
	task.wait(1)
	local g = groundAt(spot.anchor)
	local st
	if g and castOk(g + Vector3.new(0, 3, 0), g.Y, spot.dir, throw, spot.zone) then
		st = { pos = g + Vector3.new(0, 3, 0), dir = spot.dir }
	else
		setStatus("finding a stand at " .. spot.zone)
		st = findStand(spot.zone, spot.anchor, throw, 72)
	end
	S.stands[key] = st or false
	return st
end

---------------------------------------------------------------- rods
local function purchasable(d)
	return type(d) == "table" and type(d.Price) == "number" and d.Price > 0 and d.Price < math.huge
		and not d.Unpurchasable and not d.DEV and not d.LocalCurrency and not d.Unregistered
end

-- shop spots seen live (workspace.world.interactables.<rod>); more are found while exploring
local SHOP = {
	["Training Rod"] = Vector3.new(457.7, 148.4, 230.4), ["Plastic Rod"] = Vector3.new(454.4, 148.2, 229.2),
	["Carbon Rod"] = Vector3.new(454.1, 150.6, 225.3), ["Long Rod"] = Vector3.new(485.7, 171.7, 145.7),
	["Fast Rod"] = Vector3.new(447.2, 148.2, 220.2), ["Lucky Rod"] = Vector3.new(446.1, 148.3, 222.2),
	["Steady Rod"] = Vector3.new(-1499.4, 139.2, 758.4), ["Rapid Rod"] = Vector3.new(-1499.9, 139.3, 756.5),
	["Fortune Rod"] = Vector3.new(-1513.8, 141.3, 753.0), ["Magnet Rod"] = Vector3.new(-242.6, 139.6, 1958.4),
	["Wildflower Rod"] = Vector3.new(-221.7, 139.4, 1979.3), ["Nocturnal Rod"] = Vector3.new(-141.9, -515.3, 1139.0),
	["Scurvy Rod"] = Vector3.new(-2828.2, 213.5, 1512.2), ["Splitbranch Twig"] = Vector3.new(2448.4, 151.8, -2366.2),
	["Kings Rod"] = Vector3.new(1375.9, -810.2, -303.5), ["Phoenix Rod"] = Vector3.new(5971.0, 270.4, 852.4),
	["Avalanche Rod"] = Vector3.new(19771.1, 413.3, 5418.7), ["Treasure Rod"] = Vector3.new(8360.7, 161.4, -17258.4),
	["Firefly Rod"] = Vector3.new(377.7, 198.5, -1774.9), ["Frog Rod"] = Vector3.new(2542.4, 127.6, -761.8),
	["Blazebringer Rod"] = Vector3.new(-1967.6, 179.7, 274.9), ["Azure Of Lagoon"] = Vector3.new(-2900.8, 127.9, -2233.4),
	["Verdant Shear Rod"] = Vector3.new(-2856.1, 254.5, -2061.8), ["Carrot Rod"] = Vector3.new(3723.1, -1130.5, -1058.6),
	-- far areas (Atlantis, Northern, Desolate pockets, Brine Pool, The Laboratory)
	["Reinforced Rod"] = Vector3.new(-986.5, -245.5, -2689.8), ["Brine-Infused Rod"] = Vector3.new(-1730.9, -104.8, -3345.2),
	["Trident Rod"] = Vector3.new(-1482.9, -224.8, -2194.6), ["Cinder Block Rod"] = Vector3.new(-1971.9, 259.2, -531.0),
	["Arctic Rod"] = Vector3.new(19576.1, 132.3, 5305.9), ["Boreal Rod"] = Vector3.new(21586.6, 134.1, 4153.6),
	["Depthseeker Rod"] = Vector3.new(-4466.2, -596.1, 1875.1), ["Champions Rod"] = Vector3.new(-4253.2, -602.3, 1873.1),
	["Tempest Rod"] = Vector3.new(-4927.7, -594.4, 1856.8), ["Abyssal Specter Rod"] = Vector3.new(-3804.2, -565.9, 1870.4),
	["Kraken Rod"] = Vector3.new(-4415.2, -995.2, 2054.6), ["Poseidon Rod"] = Vector3.new(-4086.2, -556.9, 895.0),
	["Zeus Rod"] = Vector3.new(-4270.9, -625.9, 2664.5), ["Aurora Rod"] = Vector3.new(-144.5, -514.4, 1130.2), -- Aurora Borealis only
	["Summit Rod"] = Vector3.new(20210.2, 736.1, 5712.2), ["Volcanic Rod"] = Vector3.new(-3178.2, -2037.8, 4021.6),
	["Challenger's Rod"] = Vector3.new(738.2, -3355.2, -1529.0), ["Leviathan's Fang Rod"] = Vector3.new(-2297.7, -11185.3, 7139.0),
}
-- areas with hazards (thin air, heat) or never visited by this farm: skipped unless AllowRiskyAreas.
-- LOCKED = behind puzzles / guarded zones: never.
local ROD_RISK = {
	["Summit Rod"] = "RISKY", ["Volcanic Rod"] = "RISKY", ["Challenger's Rod"] = "RISKY", ["Leviathan's Fang Rod"] = "RISKY",
	["Fallen Rod"] = "LOCKED", ["Rod Of The Depths"] = "LOCKED", ["Daybreaker Rod"] = "LOCKED", ["Ethereal Prism Rod"] = "LOCKED",
	["Luminescent Oath"] = "LOCKED", ["Ruinous Oath"] = "LOCKED", ["Sweet-Stinger"] = "LOCKED", ["Verdant Oath"] = "LOCKED",
	["Heaven's Rod"] = "LOCKED", ["Crystalized Rod"] = "LOCKED", ["Ice Warpers Rod"] = "LOCKED", ["Coral Rod"] = "LOCKED",
	["Free Spirit Rod"] = "LOCKED", ["Rainbow Cluster Rod"] = "LOCKED", ["Decayed Rod"] = "LOCKED",
	["Stone Rod"] = "LOCKED", ["Rod Of The Zenith"] = "LOCKED", -- no shop anywhere in v611 (60+ probe points)
}
local function shopAllowed(name)
	local r = ROD_RISK[name]
	return r ~= "LOCKED" and (r ~= "RISKY" or Config.AllowRiskyAreas)
end
local PARKED = Vector3.new(0, -2000, 0) -- weather rods wait here until their weather starts
-- the shop model wherever the game keeps it: world.interactables or the travelling merchant's boat
local function shopModel(name)
	local w = workspace:FindFirstChild("world")
	local ia = w and w:FindFirstChild("interactables")
	local m = ia and ia:FindFirstChild(name)
	if m and m:IsA("Model") and m:FindFirstChildWhichIsA("ProximityPrompt", true) and (m:GetPivot().Position - PARKED).Magnitude > 60 then return m end
	local a = workspace:FindFirstChild("active")
	local boat = a and a:FindFirstChild("Merchant Boat")
	m = boat and boat:FindFirstChild(name)
	if m and m:FindFirstChildWhichIsA("ProximityPrompt", true) then return m end
end
-- island landing spots (the game's own spawn points), for finding shops we have not seen yet
local ISLAND = {
	["Moosewood"] = Vector3.new(497.9, 160.5, 234.9), ["Roslit"] = Vector3.new(-1501.8, 133.5, 645.0),
	["Sunstone"] = Vector3.new(-930.6, 134.4, -1130.4), ["Terrapin"] = Vector3.new(-212.6, 153.6, 1928.5),
	["Snowcap"] = Vector3.new(2673.2, 151.4, 2402.2), ["Forsaken Shores"] = Vector3.new(-2489.4, 132.9, 1566.7),
	["Ancient Isle"] = Vector3.new(6066.7, 201.4, 320.5), ["Lost Jungle"] = Vector3.new(-2679.3, 149.4, -2045.6),
	["Desolate Deep"] = Vector3.new(-1648.0, -213.7, -2855.5), ["Overgrowth Caves"] = Vector3.new(19537.9, 136.6, 5295.8),
	["Frigid Cavern"] = Vector3.new(19759.8, 421.0, 5402.3), ["Glacial Grotto"] = Vector3.new(19903.4, 1159.9, 5510.1),
	["Statue Of Sovereignty"] = Vector3.new(-12.3, 136.9, -1137.7),
}

local function saveShops()
	if not (writefile and Config.ScriptFile) then return end
	pcall(function()
		local t = {}
		for k, v in pairs(S.shopPos) do t[k] = { v.X, v.Y, v.Z } end
		writefile("fisch_farm_shops.json", game:GetService("HttpService"):JSONEncode(t))
	end)
end
local function loadShops()
	if not (readfile and isfile) then return end
	pcall(function()
		if not isfile("fisch_farm_shops.json") then return end
		local t = game:GetService("HttpService"):JSONDecode(readfile("fisch_farm_shops.json"))
		for k, v in pairs(t) do
			local p = Vector3.new(v[1], v[2], v[3])
			if (p - PARKED).Magnitude > 60 then S.shopPos[k] = p end -- older runs saved parked weather rods
		end
	end)
end
local function scanShops()
	local ia = workspace:FindFirstChild("world") and workspace.world:FindFirstChild("interactables")
	if not ia then return end
	local found = false
	for _, m in ipairs(ia:GetChildren()) do
		if m:IsA("Model") and purchasable(RodsLib[m.Name]) and m:FindFirstChildWhichIsA("ProximityPrompt", true) then
			local p = m:GetPivot().Position
			if (p - PARKED).Magnitude > 60 and (not S.shopPos[m.Name] or (S.shopPos[m.Name] - p).Magnitude > 5) then
				S.shopPos[m.Name] = p
				found = true
			end
		end
	end
	if found then saveShops() end
end
local function shopAt(name) return S.shopPos[name] or SHOP[name] end

-- FischUtils.CanPurchase is the same check the server runs (level, bestiary, area unlocks, funds); needs identity 2
local function canBuy(name)
	local fu = FU()
	if fu and fu.CanPurchase then
		local ok, can, why = pcall(fu.CanPurchase, LP, "Rod", name)
		if ok then return can, why and tostring(why):gsub("<.->", "") or nil end
	end
	local d = RodsLib[name]
	if d.LevelRequirement and level() < d.LevelRequirement then return false, "level" end
	if cash() < d.Price then return false, "Insufficient funds." end
	return true
end

-- XP bonuses a rod adds on top of the fish's XP. Every catch is perfect, so perfect-catch passives sit at max
-- (Wisdom Rod: +5% per perfect-catch stack, 16 stacks = x1.8).
local function rodXpFactor(rodName)
	local d = RodsLib[rodName]
	if type(d) ~= "table" then return 1 end
	local f = 1 + (tonumber(d.XpMultiply) or 0)
	local fp = type(d.FishingPassives) == "table" and d.FishingPassives or {}
	local w = fp.WisdomPassive
	if type(w) == "table" and type(w.MultiplyBoostsPerStack) == "table" then
		f *= 1 + (tonumber(w.MultiplyBoostsPerStack.XpMultiply) or 0) * (tonumber(w.MaxStacks) or 0)
	end
	local pb = fp.Generic_PerfectBoost
	if type(pb) == "table" and tonumber(pb.XpBoost) then f *= tonumber(pb.XpBoost) end
	local _, _, eXp = enchantBoost(rodName)
	return f * eXp
end

-- seconds per fish. Measured: lure 0 = 10.4 s, lure -50 (Cinder Block) = 16.9 s -> 3.9 + 6.5 / (1 + lure/100)
local function cycleTime(rodName)
	local d = RodsLib[rodName] or {}
	local _, eLure = enchantBoost(rodName)
	local lure = (100 - (tonumber(d.LureSpeed) or 100)) + eLure
	return 3.9 + 6.5 / math.max(0.25, 1 + lure / 100)
end
local function bestSpotFor(rodName)
	local best, rate
	for _, spot in ipairs(SPOTS) do
		if S.stands[standKey(spot, rodName)] ~= false then -- false = no stand found for this rod's throw there
			local r = expectedXP(spot.zone, rodName) * 1.5 * rodXpFactor(rodName) / cycleTime(rodName)
			if not rate or r > rate then best, rate = spot, r end
		end
	end
	return best, rate or 0
end
local function rodRate(rodName)
	if blocked("fish:" .. rodName) then return 0 end
	local _, r = bestSpotFor(rodName)
	return r
end

---------------------------------------------------------------- shop UI helpers
local function closePromptUI()
	local over = LP.PlayerGui:FindFirstChild("over")
	local ui = over and over:FindFirstChild("prompt")
	if not ui then return end
	local btn = ui:FindFirstChild("deny") or ui:FindFirstChild("confirm")
	local fired = false
	if btn then
		for _, sig in ipairs({ "Activated", "MouseButton1Click" }) do
			for _, c in ipairs(getconnections(btn[sig])) do
				if c.Function then task.spawn(c.Function) fired = true end
			end
		end
	end
	task.wait(0.3)
	if ui.Parent then ui:Destroy() end
	if not fired then
		pcall(function() LP.PlayerGui.hud.Enabled = true LP.PlayerGui.backpack.Enabled = true end)
	end
end

-- only one prompt per key is shown at a time and only a shown prompt can be triggered, so hide its neighbours
local function hidePromptsExcept(keep)
	local r = root()
	local list = {}
	local world = workspace:FindFirstChild("world")
	for _, folder in ipairs({ world and world:FindFirstChild("interactables"), world and world:FindFirstChild("npcs"), workspace:FindFirstChild("active") }) do
		for _, p in ipairs(folder and folder:GetDescendants() or {}) do
			if p:IsA("ProximityPrompt") and p ~= keep and p.Enabled then
				local par = p.Parent
				local pos = par and (par:IsA("BasePart") and par.Position or par:IsA("Attachment") and par.WorldPosition or par:IsA("Model") and par:GetPivot().Position)
				if pos and r and (pos - r.Position).Magnitude < 40 then p.Enabled = false list[#list + 1] = p end
			end
		end
	end
	S.hidden = list
	return list
end
local function restorePrompts()
	for _, p in ipairs(S.hidden) do if p.Parent then p.Enabled = true end end
	S.hidden = {}
end

local function standNear(pos)
	for _, off in ipairs({ Vector3.new(0, 0, 0), Vector3.new(4, 0, 0), Vector3.new(-4, 0, 0), Vector3.new(0, 0, 4), Vector3.new(0, 0, -4),
		Vector3.new(3, 0, 3), Vector3.new(-3, 0, -3), Vector3.new(3, 0, -3), Vector3.new(-3, 0, 3) }) do
		local g = groundAt(pos + off, 6) -- start just above the shop so a roof is never picked
		if g and math.abs(g.Y - pos.Y) < 8 then return g + Vector3.new(0, 3, 0) end
	end
	return pos + Vector3.new(0, 3, 0)
end

local function claimJournal()
	local claimed = Repl:TryIndex({ "RodJournal", "ClaimedRods" }) or {}
	for name in pairs(ownedRods()) do
		local d = RodsLib[name]
		if type(d) == "table" and type(d.DiscoveryRewards) == "table" and not table.find(claimed, name) and not blocked("journal:" .. name) then
			local xp = 0
			for _, r in ipairs(d.DiscoveryRewards) do if r.Type == "XP" then xp += tonumber(r.Value) or 0 end end
			if lumpSafe(xp) then
				pcall(function() R("RE/RodJournal/ClaimRodReward"):FireServer(name) end)
				block("journal:" .. name, 120) -- retried in 2 min if the claim did not land
				task.wait(0.5)
			end
		end
	end
end

-- fire a shop's prompt and wait for the server's offer (events.prompt) or its refusal (events.denyprompt)
local function askShop(pp, name)
	if not PPS.Enabled then PPS.Enabled = true end
	local h = hum()
	if h then h:UnequipTools() end -- the game ignores an offer while a rod with a bobber is held
	local result
	local c1 = Ev.prompt.OnClientEvent:Connect(function(itemName, _, itemType, a4, a5)
		if itemName == name then result = { kind = "prompt", itemType = itemType, a4 = a4, a5 = a5 } end
	end)
	local c2 = Ev.denyprompt.OnClientEvent:Connect(function(reason)
		result = result or { kind = "deny", reason = tostring(reason) }
	end)
	hidePromptsExcept(pp)
	task.wait(0.3)
	pcall(fireproximityprompt, pp)
	local t = os.clock()
	while not result and os.clock() - t < 3.5 do task.wait() end
	c1:Disconnect()
	c2:Disconnect()
	restorePrompts()
	return result
end

local function buyRod(name)
	if ownsRod(name) then return true end
	local model = shopModel(name)
	local pos = (model and model:GetPivot().Position) or shopAt(name)
	if not pos then return false end
	setStatus("buying " .. name)
	if not model or (root() and (model:GetPivot().Position - root().Position).Magnitude > 12) then
		if not goTo(CFrame.new(standNear(pos))) then S.failBuy(name, 600) return false end
		stream(pos, 3)
		task.wait(0.8)
		scanShops()
		model = shopModel(name)
		if model then
			local p = model:GetPivot().Position
			if root() and (p - root().Position).Magnitude > 7 then goTo(CFrame.new(standNear(p))) task.wait(0.5) end
		end
	end
	local pp = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not pp or not pp.Enabled then S.failBuy(name, 900) return false end -- the game disables a locked shop's prompt
	local result = askShop(pp, name)
	local t
	if not result then closePromptUI() S.failBuy(name, 300) return false end
	if result.kind == "deny" then
		task.wait(0.2)
		closePromptUI()
		if not result.reason:find("funds") then S.failBuy(name, 600) else block(name, 60) end
		return false
	end
	for _ = 1, 3 do
		Ev.purchase:FireServer(name, result.itemType or "Rod", result.a4, 1) -- UnreliableRemoteEvent: verify + retry
		t = os.clock()
		while not ownsRod(name) and os.clock() - t < 3 do task.wait(0.2) end
		if ownsRod(name) then break end
	end
	closePromptUI()
	if ownsRod(name) then
		S.bought += 1
		S.spent = (S.spent or 0) + (tonumber(RodsLib[name].Price) or 0)
		if S.nextBuy and S.nextBuy.name == name then S.nextBuy = nil end
		S.nextShop = 0 -- look for the next rod right away
		S.planAt = 0
		log("bought", name)
		if Config.ClaimRewards then claimJournal() end
		return true
	end
	S.failBuy(name, 300) -- the server showed the offer but refused the sale; try other rods first
	return false
end

---------------------------------------------------------------- items: crates, potions, relics (all checked live)
local Items = {}
-- press a game button through its own connection (Activated first; MouseButton1Click only if nothing listens to it)
local function fireButton(btn)
	if not btn then return false end
	for _, sig in ipairs({ "Activated", "MouseButton1Click" }) do
		local n = 0
		for _, c in ipairs(getconnections(btn[sig])) do
			if c.Function then task.spawn(c.Function) n += 1 end
		end
		if n > 0 then return true end
	end
	return false
end
-- hold an inventory item as a Tool, the way the game's Backpack.handleEquip does it
function Items.hold(uid, name)
	local c, h = char(), hum()
	if not (c and h and uid) then return end
	local function linked(t)
		local l = t:IsA("Tool") and t:FindFirstChild("link")
		return (l and l.Value == uid) or (name and t:IsA("Tool") and t.Name == name)
	end
	for _, t in ipairs(c:GetChildren()) do if linked(t) then return t end end
	h:UnequipTools()
	task.wait(0.15)
	local bp, fromBp = backpack(), nil
	for _, t in ipairs(bp and bp:GetChildren() or {}) do if linked(t) then fromBp = t break end end
	if fromBp then h:EquipTool(fromBp) else pcall(function() R("RE/Backpack/Equip"):FireServer(uid) end) end
	local t0 = os.clock()
	repeat
		task.wait(0.1)
		for _, t in ipairs(c:GetChildren()) do if linked(t) then return t end end
		bp = backpack()
		for _, t in ipairs(bp and bp:GetChildren() or {}) do if linked(t) then h:EquipTool(t) end end
	until os.clock() - t0 > 5
end
local function putAway() local h = hum() if h then h:UnequipTools() end end

-- modelled XP/h gain of each bait at Desolate Deep (luck rods); 0 or less = never use it there
local BAIT_RANK = { ["Fish Head"] = 70, Seaweed = 62, Magnet = 61, ["Instant Catcher"] = 44, ["Super Flakes"] = 39,
	["Rapid Catcher"] = 33, Minnow = 33, Insect = 23, Worm = 15, Flakes = 10, Shrimp = 8,
	Bagel = 0, Squid = -1, Garbage = -95, ["Deep Coral"] = -3, ["Truffle Worm"] = -9 }
-- Bait Crates: the shop is the always-loaded map model world.map["Bait Crate"] at Roslit (120 C$ each)
function Items.usefulBait()
	local folder = statsFolder() and statsFolder():FindFirstChild("bait")
	local n = 0
	for _, v in ipairs(folder and folder:GetChildren() or {}) do
		local name = v.Name:match("^bait_(.+)$")
		if name and (BAIT_RANK[name] or 0) > 0 then n += tonumber(v.Value) or 0 end
	end
	return n
end
function Items.buyBaitCrates()
	local want = 100
	if blocked("buy:Bait Crate") or Items.usefulBait() >= 40 or countItem("Bait Crate") >= 10 then return end
	if budget() < want * 120 + 5000 then return end -- 12k of bait beats waiting on a rod
	local map = workspace.world:FindFirstChild("map")
	local model = map and map:FindFirstChild("Bait Crate")
	local pos = model and model:GetPivot().Position or Vector3.new(-1473, 132, 787)
	setStatus("buying Bait Crates")
	if not root() or (root().Position - pos).Magnitude > 7 then
		if not goTo(CFrame.new(standNear(pos))) then S.failBuy("buy:Bait Crate", 900) return end
		task.wait(0.5)
		model = map and map:FindFirstChild("Bait Crate")
	end
	local pp = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
	local res = pp and askShop(pp, "Bait Crate")
	if not res or res.kind == "deny" then task.wait(0.2) closePromptUI() S.failBuy("buy:Bait Crate", 900) return end
	local before = countItem("Bait Crate")
	Ev.purchase:FireServer("Bait Crate", res.itemType or "Item", res.a4, want)
	local t = os.clock()
	while countItem("Bait Crate") <= before and os.clock() - t < 5 do task.wait(0.2) end
	closePromptUI()
	if countItem("Bait Crate") <= before then S.failBuy("buy:Bait Crate", 900) return end
	S.spent = (S.spent or 0) + 120 * (countItem("Bait Crate") - before)
	pcall(Items.openCrates)
end

-- open the crates worth opening: Activate the crate, then answer the game's "Open Crates" box with its own button
function Items.openCrates()
	for name, on in pairs(Config.OpenCrates or {}) do
		local uid, before = itemUid(name), countItem(name)
		if on and uid and before >= 10 and not blocked("crate:" .. name) then -- a few seconds per opening: wait for a stack
			setStatus("opening " .. name)
			local tool = Items.hold(uid, name)
			if tool then
				task.wait(0.3)
				tool:Activate()
				task.wait()
				tool:Deactivate()
				local over, ui, t = LP.PlayerGui:FindFirstChild("over"), nil, os.clock()
				repeat
					local p = over and over:FindFirstChild("prompt")
					if p and p:FindFirstChild("title") and p.title.Text == "Open Crates" then ui = p else task.wait(0.05) end
				until ui or os.clock() - t > 4
				if ui then
					task.wait(0.2)
					if ui:FindFirstChild("amount") then ui.amount.Text = "1000" end -- the box clamps to what you hold
					task.wait(0.05)
					fireButton(ui:FindFirstChild("confirm"))
				end
				t = os.clock()
				while countItem(name) >= before and os.clock() - t < 15 do task.wait(0.25) end -- big stacks open slowly
			end
			if countItem(name) >= before then block("crate:" .. name, 600) end
			putAway()
		end
	end
end


-- Tutorial step: the game asks for one crate, so do not wait for a stack of ten.
function Items.openTutorialCrate()
	local names = { "Bait Crate", "Quality Bait Crate", "Tropical Bait Crate" }
	for _, name in ipairs(names) do
		local uid, before = itemUid(name), countItem(name)
		if uid and before >= 1 then
			setStatus("opening 1 " .. name .. " for tutorial")
			local tool = Items.hold(uid, name)
			if not tool then return false end
			task.wait(0.3)
			tool:Activate()
			task.wait(0.15)
			tool:Deactivate()
			local over, ui, t = LP.PlayerGui:FindFirstChild("over"), nil, os.clock()
			repeat
				local prompt = over and over:FindFirstChild("prompt")
				if prompt and prompt.Visible and prompt:FindFirstChild("title") and prompt.title.Text == "Open Crates" then ui = prompt else task.wait(0.05) end
			until ui or os.clock() - t > 5
			if not ui then putAway() return false end
			if ui:FindFirstChild("amount") then ui.amount.Text = "1" end
			task.wait(0.1)
			local clicked = fireButton(ui:FindFirstChild("confirm"))
			t = os.clock()
			while countItem(name) >= before and os.clock() - t < 8 do task.wait(0.2) end
			putAway()
			return clicked and countItem(name) < before
		end
	end
	log("tutorial needs a crate, but no Bait Crate is in inventory")
	return false
end

-- potions only come from rewards (none sell for C$); drink what you own while its effect is not running
local POTIONS = {
	["Luck Potion"] = "Luck", ["Lure Speed Potion"] = "Lure", ["Glitched Potion"] = "Glitched", ["All Season Potion"] = "AllSeasons",
	["Sunset Smoothie"] = "SunsetSmoothie", ["Pineapple Punch"] = "PineapplePunch", ["Lagoon Lemonade"] = "LagoonLemonade",
	["Four Leaf Clover"] = "FourLeafClover", ["Five Leaf Clover"] = "FiveLeafClover", ["Tasty Turkey Leg"] = "TastyTurkeyLeg",
}
local function statusActive(id)
	local sc = StatusC()
	if not (sc and sc.GetAllStatuses) then return false end
	local ok, all = pcall(sc.GetAllStatuses, sc)
	if not ok or type(all) ~= "table" then return false end
	for k, e in pairs(all) do
		if k == id or (type(e) == "table" and (e.Id == id or e.Type == id or e.Name == id)) then return true end
	end
	return false
end
function Items.drinkPotions()
	for name, id in pairs(POTIONS) do
		local uid = itemUid(name)
		if uid and not blocked("potion:" .. name) and not statusActive(id) then
			local before = countItem(name)
			setStatus("using " .. name)
			local tool = Items.hold(uid, name)
			if tool then
				task.wait(0.3)
				tool:Activate()
				task.wait()
				tool:Deactivate()
				local t = os.clock()
				while os.clock() - t < 3 and countItem(name) >= before do
					-- the server may ask yes/no first (hud.safezone.prompt): answer yes for our own potion
					local hud = LP.PlayerGui:FindFirstChild("hud")
					local box = hud and hud:FindFirstChild("safezone") and hud.safezone:FindFirstChild("prompt")
					if box and box.Visible then fireButton(box:FindFirstChild("confirm")) task.wait(0.5) end
					task.wait(0.1)
				end
			end
			block("potion:" .. name, 300) -- one of each per 5 min, even when its effect cannot be read
			putAway()
		end
	end
end

---------------------------------------------------------------- enchanting (Keepers Altar, night only; checked live)
local Ench = {
	PRIMARY = { Clever = 100, Insight = 90, Hasty = 75, Storming = 60, Momentum = 55, Divine = 55, Swift = 50, Breezed = 50,
		Quality = 45, Lucky = 40, Immortal = 35, Mystical = 30, Scavenger = 30 },
	SECONDARY = { Wise = 100, Tenacity = 80, ["Sea Prince"] = 20, Glittered = 15 },
	STAND = CFrame.lookAt(Vector3.new(1310.55, -802.4, -74.73), Vector3.new(1310.55, -802.4, -82.73)),
}
function Ench.night()
	local w = RS:FindFirstChild("world")
	local ts = w and w:FindFirstChild("cycle_timeshift")
	return cycle() == "Night" or (ts ~= nil and ts.Value ~= 0.04)
end
-- one relic = one roll on the equipped rod: hold the relic at the altar and call the altar's remote
function Ench.once(rod, relic)
	local uid = itemUid(relic)
	if not uid then return false end
	if stat("rod") ~= rod then
		pcall(function() R("RF/Rod/Equip"):InvokeServer(rod) end)
		task.wait(0.5)
		if stat("rod") ~= rod then return false end
	end
	if not goTo(Ench.STAND) then return false end
	local t = os.clock()
	repeat task.wait(0.2) until CS:GetTagged("EnchantAltar")[1] or os.clock() - t > 8
	if not Items.hold(uid, relic) then return false end
	-- the server asks "enchant this rod?" once per session through a click dialog: pre-answer it like the game does
	local ok, cb = pcall(getcallbackvalue, R("RF/Enchant/ConfirmTarget"), "OnClientInvoke")
	if ok and type(cb) == "function" then
		local cfe = debug.getupvalues(cb)[1]
		if type(cfe) == "function" then pcall(debug.setupvalue, cfe, 1, true) end
	end
	local before = Repl:TryIndex({ "Rods", rod }) or {}
	local b1, b2 = before.enchant, before.secondaryEnchant
	pcall(function() R("RF/EnchantAltar/Interact"):InvokeServer(relic) end)
	t = os.clock()
	local r
	repeat
		task.wait(0.2)
		r = Repl:TryIndex({ "Rods", rod })
	until (r and (r.enchant ~= b1 or r.secondaryEnchant ~= b2)) or os.clock() - t > 6
	putAway()
	S.xpCache, S.planAt = {}, 0
	return r ~= nil and (r.enchant ~= b1 or r.secondaryEnchant ~= b2)
end
function Ench.round(rod)
	if not (Config.AutoEnchant and rod and ownsRod(rod) and Ench.night()) then return end
	local function rec() return Repl:TryIndex({ "Rods", rod }) or {} end
	-- an Exalted result is never rerolled with a plain Enchant Relic (it cost a 1-in-2000 relic)
	local function primaryScore()
		local e = rec().enchant
		if type(EnchLib[e]) == "table" and EnchLib[e].RelicGroup == "Exalted" then return math.huge end
		return Ench.PRIMARY[e] or 0
	end
	local wantsClever = type(Config.CleverPriorityRods) == "table" and Config.CleverPriorityRods[rod] == true
	local function primaryDone()
		if wantsClever then return rec().enchant == "Clever" or primaryScore() == math.huge end
		return primaryScore() >= Config.EnchantMin
	end
	-- a roll the server refuses (e.g. a Keeper-enchanted rod) is not retried for 30 min
	local function try(relic)
		local key = "ench:" .. rod .. ":" .. relic
		if blocked(key) then return false end
		setStatus("enchanting " .. rod)
		local had = countItem(relic)
		local ok = Ench.once(rod, relic)
		if not ok and countItem(relic) >= had then block(key, 1800) end
		return ok
	end
	local n = 0
	while n < 12 and S.running and not primaryDone() and countItem("Enchant Relic") > 0 and Ench.night() do
		if not try("Enchant Relic") then break end
		n += 1
		log("enchant ->", rec().enchant)
	end
	-- Exalted replaces the primary: only on an empty primary with no Enchant Relic left, once per rod per session
	S.exalted = S.exalted or {}
	if rec().enchant == "none" and countItem("Enchant Relic") == 0 and countItem("Exalted Relic") > 0 and not S.exalted[rod] and Ench.night() then
		S.exalted[rod] = true
		try("Exalted Relic")
	end
	while n < 10 and S.running and (Ench.SECONDARY[rec().secondaryEnchant] or 0) < 80 and countItem("Cosmic Relic") > 0 and Ench.night() do
		if not try("Cosmic Relic") then break end
		n += 1
	end
end
-- would Ench.round still roll something on this rod? (then the night is kept for it)
function Ench.wants(rod)
	if not (Config.AutoEnchant and rod) then return false end
	local r = Repl:TryIndex({ "Rods", rod }) or {}
	local e = EnchLib[r.enchant]
	local function can(relic) return countItem(relic) > 0 and not blocked("ench:" .. rod .. ":" .. relic) end
	local wantsClever = type(Config.CleverPriorityRods) == "table" and Config.CleverPriorityRods[rod] == true
	local primaryNeedsWork = wantsClever and r.enchant ~= "Clever" or (not wantsClever and (Ench.PRIMARY[r.enchant] or 0) < Config.EnchantMin)
	if not (type(e) == "table" and e.RelicGroup == "Exalted") and primaryNeedsWork and can("Enchant Relic") then return true end
	if r.enchant == "none" and can("Exalted Relic") and not (S.exalted or {})[rod] then return true end
	return (Ench.SECONDARY[r.secondaryEnchant] or 0) < 80 and can("Cosmic Relic")
end

---------------------------------------------------------------- totems: a Sundial skips a night that farms worse than day,
-- an Aurora Totem gives a night of 7x luck. Using one = holding it and activating it (no remote).
Totem.NIGHT, Totem.DAY = 1080, 390 -- night starts at 18:00, day at 06:30 (MinutesAfterMidnight); 0.9 game-minutes per second
Totem.SHOP = { ["Sundial Totem"] = Vector3.new(-1149.5, 134.5, -1077.3) } -- Sunstone
Totem.AURORA = { -- every Aurora Totem shop sells one per account (PurchasedAuroraTotems.<Id>); nectar1 is in a guarded zone
	brine1 = Vector3.new(-1813.2, -139.3, -3280.4), brine2 = Vector3.new(-1836.2, -106.1, -3320.2), brine3 = Vector3.new(-1716.8, -103.5, -3392.9),
	castaway1 = Vector3.new(289.7, 210.6, -2234.4), castaway2 = Vector3.new(566.4, 279.0, -2121.5),
	ancient1 = Vector3.new(6026.9, 255.7, 588.6), ancient2 = Vector3.new(5944.7, 152.9, 453.6),
	terrapin1 = Vector3.new(14.6, 134.2, 1933.1), snowcap1 = Vector3.new(2793.5, 87.0, 2498.7),
	snowcap2 = Vector3.new(2885.4, 133.9, 2704.7), roslit1 = Vector3.new(-1886.8, 352.2, 200.8),
}
Totem.Items = lazy(function() return Lib.items end)
S.Totem, Totem.xp = Totem, expectedXP -- getgenv().FischFarm.Totem.xp(zone, rod, what) etc. for checking
function Totem.state()
	local W = RS.world
	local mins = game:GetService("Lighting"):GetAttribute("MinutesAfterMidnight") or 0
	local night = cycle() == "Night"
	local sw = Totem.SW()
	local okP, prot = pcall(function() return sw.IsProtected() end)
	return {
		night = night,
		left = (((night and Totem.DAY or Totem.NIGHT) - mins) % 1440) / 0.9, -- seconds to the next switch
		-- someone's totem is running (server-wide lock, Sundial fast-forward) or the weather is protected (Aurora)
		calm = not (W.timeSpedUp.Value or W.totemInUse.Value ~= 0 or (okP and prot)),
		sky = W.weather.meteorological.Value,
	}
end
function Totem.use(name)
	local uid, before = itemUid(name), countItem(name)
	if not uid or blocked("totem:" .. name) then return false end
	local function used() return tonumber(Repl:TryIndex({ "NewStats", "TotemsUsedTotal" })) or 0 end
	local u0, ok = used(), false
	local W = RS.world
	setStatus("using " .. name)
	local tool = Items.hold(uid, name)
	-- the totem's Script runs on the server: an Activate sent before the server sees the tool equipped is lost
	-- (0.3 s failed 2 of 3 times live, 1.2 s worked), so wait, and try a second time before giving up
	for _ = 1, 2 do
		if ok or not (tool and tool.Parent == char()) then break end
		task.wait(1.2)
		tool:Activate()
		task.wait()
		tool:Deactivate()
		local t = os.clock()
		while os.clock() - t < 5 do
			-- a Sundial shows up as timeSpedUp before the stack count drops; any totem takes the server-wide lock
			if countItem(name) < before or used() > u0 or W.timeSpedUp.Value or W.totemInUse.Value ~= 0 then ok = true break end
			local hud = LP.PlayerGui:FindFirstChild("hud") -- a yes/no box from the server, if it asks
			local box = hud and hud:FindFirstChild("safezone") and hud.safezone:FindFirstChild("prompt")
			if box and box.Visible then fireButton(box:FindFirstChild("confirm")) task.wait(0.5) end
			task.wait(0.15)
		end
	end
	putAway()
	S.totemNote = (ok and "used " or "could not use ") .. name
	if ok then S.totemsUsed = (S.totemsUsed or 0) + 1 else block("totem:" .. name, 60) end
	return ok
end
-- the nearest shop model that still sells it (a bought Aurora shop gets MaxActivationDistance 0)
function Totem.model(name)
	local bought, r, best, bd = Repl:TryIndex({ "PurchasedAuroraTotems" }) or {}, root(), nil, nil
	local f = workspace.world:FindFirstChild("interactables")
	for _, m in ipairs(f and f:GetChildren() or {}) do
		local pp = m.Name == name and m:IsA("PVInstance") and m:FindFirstChildWhichIsA("ProximityPrompt", true)
		local id, pos = m:GetAttribute("Id"), pp and m:GetPivot().Position
		if pp and pp.MaxActivationDistance > 0 and not (id and bought[id]) and not guardedZone(pos) then
			local d = r and (pos - r.Position).Magnitude or 0
			if not bd or d < bd then best, bd = m, d end
		end
	end
	return best
end
function Totem.shopPos(name)
	if name ~= "Aurora Totem" then return Totem.SHOP[name] end
	local bought, r, best, bd = Repl:TryIndex({ "PurchasedAuroraTotems" }) or {}, root(), nil, nil
	for id, p in pairs(Totem.AURORA) do
		local d = r and (p - r.Position).Magnitude or 0
		if not bought[id] and not blocked("aurora:" .. id) and (not bd or d < bd) then best, bd = p, d end
	end
	return best
end
function Totem.buy(name, amount)
	local il = Totem.Items()
	local price = tonumber(il and il.Items and il.Items[name] and il.Items[name].Price) or math.huge
	amount = math.min(amount, math.floor(budget() / price))
	if amount < 1 or blocked("buy:" .. name) then return false end
	local before = countItem(name)
	local model, r = Totem.model(name), root()
	if not model or not r or (model:GetPivot().Position - r.Position).Magnitude > 7 then
		local pos = (model and model:GetPivot().Position) or Totem.shopPos(name)
		if not pos then return false end
		setStatus("buying " .. name)
		if not goTo(CFrame.new(standNear(pos))) then S.failBuy("buy:" .. name, 1800) return false end
		stream(pos, 3)
		task.wait(0.8)
		model = Totem.model(name)
		if not model then -- an Aurora shop that is gone or already bought: try the next one later
			for id, p in pairs(Totem.AURORA) do if (p - pos).Magnitude < 1 then block("aurora:" .. id, 3600) end end
			block("buy:" .. name, 120)
			return false
		end
		local p = model:GetPivot().Position
		if root() and (p - root().Position).Magnitude > 7 then goTo(CFrame.new(standNear(p))) task.wait(0.5) end
	end
	local pp = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	local res = pp and askShop(pp, name)
	if not res or res.kind == "deny" then task.wait(0.2) closePromptUI() S.failBuy("buy:" .. name, 900) return false end
	for _ = 1, name == "Aurora Totem" and 1 or 2 do -- the purchase event is unreliable: check, then send once more
		if name == "Aurora Totem" then
			pcall(function() R("RF/AuroraTotem/Purchase"):InvokeServer(res.a5) end) -- the game's own Aurora path
		else
			Ev.purchase:FireServer(name, res.itemType or "Item", res.a4, amount)
		end
		local t = os.clock()
		while countItem(name) <= before and os.clock() - t < 4 do task.wait(0.2) end
		if countItem(name) > before then break end
	end
	closePromptUI()
	if countItem(name) <= before then S.failBuy("buy:" .. name, 900) return false end
	S.spent = (S.spent or 0) + price * (countItem(name) - before)
	return true
end
-- day and night XP per catch here, with no weather and no event (the weather re-rolls at every switch)
function Totem.dayGain(zone, rod)
	local night = expectedXP(zone, rod, { cycle = "Night", weather = {}, fireflies = false })
	return night > 0 and expectedXP(zone, rod, { cycle = "Day", weather = {}, fireflies = false }) / night or 1
end
-- between casts: an Aurora at night, or a Sundial on a night that farms 10%+ worse than day would
-- (enchRod = the rod the night's enchanting is for)
function Totem.tick(enchRod)
	local zone, rod = S.spotZone, stat("rod")
	if not (zone and rod) then return end
	local s = Totem.state()
	if not s.calm then return end
	-- Keep Everturn Forest on its night cycle: buy stock at one remaining, then advance daytime.
	if Config.EverturnForestOnly then
		if not s.night then
			if countItem("Sundial Totem") <= 1 then
				Totem.buy("Sundial Totem", 10)
			end
			if countItem("Sundial Totem") > 0 then Totem.use("Sundial Totem") end
		end
		return
	end
	if not s.night then return end
	if Config.AuroraTotem and countItem("Aurora Totem") > 0 and s.sky == "None" and s.left > 500 then
		Totem.use("Aurora Totem")
		return
	end
	-- not while unlocking a bestiary rod (its island has night fish) or while the enchanting still needs the night
	if s.left > 240 and countItem("Sundial Totem") > 0 and not S.bestiary and not Ench.wants(enchRod) then
		local day = expectedXP(zone, rod, { cycle = "Day", weather = {}, fireflies = false })
		if day > expectedXP(zone, rod) * 1.1 then
			Totem.use("Sundial Totem")
		end
	end
end
-- every 5 min: a few Sundials when skipping nights pays here; an Aurora once every rod is bought and C$ is plenty
function Totem.shopping()
	local zone, rod = S.spotZone, stat("rod")
	if Config.EverturnForestOnly then
		if countItem("Sundial Totem") <= 1 and budget() >= 20000 then
			Totem.buy("Sundial Totem", 10)
		end
	elseif zone and rod and countItem("Sundial Totem") < 1 and budget() >= 15000 and Totem.dayGain(zone, rod) > 1.1 then
		Totem.buy("Sundial Totem", 5)
	end
	if Config.AuroraTotem and not S.nextBuy and countItem("Aurora Totem") < 1 and budget() >= 650000 then
		Totem.buy("Aurora Totem", 1)
	end
end

---------------------------------------------------------------- Shady Bazaar unlock automation
local Shady = {
	NPC = {
		Todd = Vector3.new(500, 155, 220),
		Fisher = Vector3.new(635.5, 166.5, 201),
		Diver = Vector3.new(509.3, 152, 300.8),
		Watchman = Vector3.new(504.7, 154.4, 377.4),
		["..?"] = Vector3.new(694.7, 168.1, 302.2),
	},
	ITEMS = {
		{ npc = "Fisher", item = "Tarnished Lantern", category = "Lanterns" },
		{ npc = "Diver", item = "Barnacled Hook", category = "Bobbers" },
		{ npc = "Watchman", item = "Crow Feather Charm", category = "Accessories" },
	},
}
function Shady.optionsGui()
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local options = pg and pg:FindFirstChild("options")
	local safe = options and options:FindFirstChild("safezone")
	if not (options and safe and options.Enabled) then return end
	return safe
end
function Shady.choose(index, phrase, timeout)
	local deadline = os.clock() + (timeout or 5)
	repeat
		local safe = Shady.optionsGui()
		local frame = safe and safe:FindFirstChild(tostring(index) .. "option")
		if frame and frame.Visible ~= false then
			local label = frame:FindFirstChild("text", true)
			local value = label and tostring(label.Text or "") or ""
			if not phrase or value:lower():find(phrase:lower(), 1, true) then
				local button = frame:FindFirstChild("button", true)
				if fireButton(button) then task.wait(0.65) return true end
			end
		end
		task.wait(0.15)
	until os.clock() >= deadline or not S.running
	return false
end
function Shady.npc(name)
	local world = workspace:FindFirstChild("world")
	local npcs = world and world:FindFirstChild("npcs")
	return npcs and npcs:FindFirstChild(name)
end
function Shady.moveTo(name)
	local model = Shady.npc(name)
	local pos = model and model:GetPivot().Position or Shady.NPC[name]
	if not pos then return false end
	return goTo(CFrame.new(standNear(pos)))
end
function Shady.prompt(name)
	local model = Shady.npc(name)
	local pp = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not (model and pp and pp.Enabled) then return false end
	if not Shady.moveTo(name) then return false end
	local r = root()
	local par = pp.Parent
	local pos = par and (par:IsA("BasePart") and par.Position or par:IsA("Attachment") and par.WorldPosition or model:GetPivot().Position)
	if r and pos and (r.Position - pos).Magnitude > 18 then return false end
	hidePromptsExcept(pp)
	task.wait(0.2)
	local ok = pcall(fireproximityprompt, pp)
	restorePrompts()
	if not ok then return false end
	task.wait(0.9)
	return true
end
function Shady.ensureNight()
	local state = Totem.state()
	if state.night then return true end
	if countItem("Sundial Totem") <= 1 and budget() >= 20000 then
		setStatus("Shady Bazaar: restocking 10 Sundial Totems")
		Totem.buy("Sundial Totem", 10)
	end
	if countItem("Sundial Totem") > 0 and state.calm then
		setStatus("Shady Bazaar: using Sundial Totem")
		Totem.use("Sundial Totem")
		task.wait(1)
		return Totem.state().night
	end
	setStatus("Shady Bazaar: waiting for night / Sundial Totem")
	return false
end
function Shady.equip(item, category)
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local hud = pg and pg:FindFirstChild("hud")
	local equipment = hud and hud:FindFirstChild("safezone") and hud.safezone:FindFirstChild("equipment")
	local container = equipment and equipment:FindFirstChild("Right") and equipment.Right:FindFirstChild("Container")
	local folder = container and container:FindFirstChild(category)
	local scroll = folder and folder:FindFirstChild("ScrollingFrame")
	local card = scroll and scroll:FindFirstChild(item)
	if not card then return false end
	local equipButton = card:FindFirstChild("Equip", true)
	local label = equipButton and equipButton:FindFirstChild("Label", true)
	local state = label and tostring(label.Text or "") or ""
	if state:lower():find("unequip", 1, true) or state:lower():find("equipped", 1, true) then return true end
	if not fireButton(equipButton) then return false end
	task.wait(0.6)
	state = label and tostring(label.Text or "") or ""
	return state:lower():find("unequip", 1, true) ~= nil or state:lower():find("equipped", 1, true) ~= nil
end
function Shady.talkTodd(firstTime)
	if not Shady.prompt("Todd") then return false end
	if firstTime then
		local steps = { "what noise", "where from", "tell me more", "i'll find them" }
		for _, phrase in ipairs(steps) do
			if not Shady.choose(1, phrase, 3) then return false end
		end
		return true
	end
	-- The post-collection Todd dialogue varies slightly by quest revision.
	return Shady.choose(1, "thanks", 2) or Shady.choose(1, "found", 2)
end
function Shady.tick()
	if not Config.UnlockShadyBazaar then return false end
	if S.shadyDone then return false end
	if os.clock() < (S.shadyNext or 0) then return true end
	S.shadyNext = os.clock() + 2
	local r = root()
	if r and r.Position.X < -2500 and r.Position.X > -3600 and r.Position.Z > 5400 and r.Position.Z < 6600 then
		S.shadyDone = true
		setStatus("Shady Bazaar unlocked / inside")
		return false
	end
	local haveAll = true
	for _, entry in ipairs(Shady.ITEMS) do if countItem(entry.item) < 1 then haveAll = false break end end
	if not haveAll then
		if not S.shadyStarted then
			setStatus("Shady Bazaar: starting Todd quest")
			if Shady.talkTodd(true) then S.shadyStarted = true end
			return true
		end
		for _, entry in ipairs(Shady.ITEMS) do
			if countItem(entry.item) < 1 then
				if not Shady.ensureNight() then return true end
				setStatus("Shady Bazaar: finding " .. entry.npc)
				if Shady.npc(entry.npc) then
					local before = countItem(entry.item)
					if Shady.prompt(entry.npc) then
						-- Figure NPCs use a single dialogue response in the current quest flow.
					Shady.choose(1, nil, 1.5)
					local t = os.clock()
					while countItem(entry.item) <= before and os.clock() - t < 3 do task.wait(0.2) end
				end
				else
					setStatus("Shady Bazaar: waiting for " .. entry.npc .. " to spawn")
				end
				return true
			end
		end
		return true
	end
	if not S.shadyToddReturned then
		setStatus("Shady Bazaar: reporting clues to Todd")
		if Shady.talkTodd(false) then S.shadyToddReturned = true end
		return true
	end
	for _, entry in ipairs(Shady.ITEMS) do
		if not Shady.equip(entry.item, entry.category) then
			setStatus("Shady Bazaar: equip " .. entry.item .. " in equipment menu")
			return true
		end
	end
	if not Totem.state().night then
		if not Shady.ensureNight() then return true end
	end
	if not S.shadyLighthouseDone then
		setStatus("Shady Bazaar: answering lighthouse riddle")
		if Shady.prompt("..?") then
			local sequence = { {1, "light keeps honest folk safe"}, {1, "sea gives things up eventually"}, {3, "trust isn't given down there"} }
			for _, answer in ipairs(sequence) do
				if not Shady.choose(answer[1], answer[2], 5) then
					-- Do not guess if the current dialogue wording differs from the known answer.
					setStatus("Shady Bazaar: lighthouse answer not recognized; retrying safely")
					return true
				end
			end
			if Shady.choose(1, "yes", 4) then S.shadyLighthouseDone = true end
			return true
		end
	end
	local guard = Shady.npc("Bazaar Guard")
	if guard then
		setStatus("Shady Bazaar: speaking to Bazaar Guard")
		if Shady.prompt("Bazaar Guard") then
			Shady.choose(1, nil, 2)
			S.shadyDone = true
			setStatus("Shady Bazaar unlock sequence completed")
			return false
		end
	end
	setStatus("Shady Bazaar: waiting for lighthouse / guard interaction")
	return true
end

---------------------------------------------------------------- crafting (anvil in Ancient Archives)
local Craft = { STAND = CFrame.lookAt(Vector3.new(-3160, -745.4, 1682.7), Vector3.new(-3160, -745.4, 1678.7)) }
function Craft.unlocked(key) -- recipes come with level-ups: <player data>.Recipes.<key>
	local s = statsFolder()
	local f = s and s.Parent and s.Parent:FindFirstChild("Recipes")
	return f ~= nil and f:FindFirstChild(key) ~= nil
end
function Craft.wanted() -- unlocked rod recipes we have not crafted yet
	local out = {}
	for key, r in pairs(RecipeLib() or {}) do
		if type(r) == "table" and r.Type == "Rod" and not ownsRod(r.Output) and Craft.unlocked(key) then out[key] = r end
	end
	return out
end
-- favourite the copies those recipes need, so the merchant sale never takes them (items are {name, count, mutation?})
function Craft.protect()
	local fav = R("RE/Backpack/Favourite")
	if not (Config.Craft and fav) then return end
	local need = {}
	for _, r in pairs(Craft.wanted()) do
		for _, it in ipairs(r.Items or {}) do
			local m = it[3] or "*"
			need[it[1]] = need[it[1]] or {}
			need[it[1]][m] = (need[it[1]][m] or 0) + it[2]
		end
	end
	local inv, fired = invItems(), {}
	for name, byMut in pairs(need) do
		local list, kept = {}, {}
		for id, e in pairs(inv) do if e.name == name then list[#list + 1] = { id = id, sub = e.sub or {} } end end
		table.sort(list, function(a, b) return (a.sub.Favourited and 1 or 0) > (b.sub.Favourited and 1 or 0) end)
		for _, e in ipairs(list) do
			local m = e.sub.Mutation
			local slot = (m and (byMut[m] or 0) > (kept[m] or 0)) and m or (((byMut["*"] or 0) > (kept["*"] or 0)) and "*") or nil
			if slot then
				kept[slot] = (kept[slot] or 0) + (e.sub.Stack or 1)
				if not e.sub.Favourited then pcall(fav.FireServer, fav, e.id, true) fired[#fired + 1] = e.id end
			end
		end
	end
	local t = os.clock()
	while #fired > 0 and os.clock() - t < 3 do
		local all = true
		for _, id in ipairs(fired) do if Inv:TryIndex({ "Inventory", id, "sub", "Favourited" }) ~= true then all = false break end end
		if all then break end
		task.wait(0.1)
	end
end
-- copies a requirement may use: a plain requirement takes only unmutated copies, so mutated ones stay for
-- the recipes that ask for that mutation
local function matchesReq(e, it)
	if e.name ~= it[1] then return false end
	local m = e.sub and e.sub.Mutation
	if it[3] == nil then return m == nil end
	return m == it[3]
end
local function countReq(it)
	local n = 0
	for _, e in pairs(invItems()) do if matchesReq(e, it) then n += (e.sub and e.sub.Stack) or 1 end end
	return n
end
function Craft.round()
	if not Config.Craft then return end
	-- recipes that need a mutated material first
	local list = {}
	for key, r in pairs(Craft.wanted()) do
		local mutated = 0
		for _, it in ipairs(r.Items or {}) do if it[3] then mutated += 1 end end
		list[#list + 1] = { key = key, r = r, mutated = mutated }
	end
	table.sort(list, function(a, b) return a.mutated > b.mutated end)
	for _, entry in ipairs(list) do
		local key, r = entry.key, entry.r
		local ready = budget() >= (tonumber(r.Cost) or 0) and not blocked("craft:" .. key)
		for _, it in ipairs(r.Items or {}) do if countReq(it) < it[2] then ready = false end end
		if ready then
			setStatus("crafting " .. r.Output)
			if goTo(Craft.STAND) then
				task.wait(1)
				-- the server may skip favourited copies: release only the copies this recipe uses
				local fav = R("RE/Backpack/Favourite")
				for _, it in ipairs(r.Items or {}) do
					local left = it[2]
					for id, e in pairs(invItems()) do
						if fav and left > 0 and matchesReq(e, it) then
							left -= (e.sub and e.sub.Stack) or 1
							if e.sub and e.sub.Favourited then pcall(fav.FireServer, fav, id, false) end
						end
					end
				end
				task.wait(0.8)
				pcall(function() return Ev.AttemptCraft:InvokeServer(key) end)
				local t = os.clock()
				while os.clock() - t < 5 and not ownsRod(r.Output) do task.wait(0.25) end
			end
			if ownsRod(r.Output) then
				S.bought += 1
				S.planAt = 0
				log("crafted", r.Output)
			else
				block("craft:" .. key, 900)
			end
		end
	end
end

---------------------------------------------------------------- travelling merchant (Midas, Mythical...)
local Merch = {
	DOCKS = { Vector3.new(-1497.3, 130.7, 602.9), Vector3.new(426.5, 130.6, 350.6), Vector3.new(-930, 131, -1104),
		Vector3.new(-152, 144, 1950), Vector3.new(2717, 150, 2374), Vector3.new(2600, 130, -740), Vector3.new(-2509, 133, 1582),
		Vector3.new(6080, 195, 308), Vector3.new(-12, 137, -1137) },
	-- the server announces "The travelling merchant has arrived at Roslit Bay!": that dock is searched first
	NAMES = { "Roslit", "Moosewood", "Sunstone", "Terrapin", "Snowcap", "Mushgrove", "Forsaken", "Ancient", "Statue" },
}
function Merch.boat() local a = workspace:FindFirstChild("active") return a and a:FindFirstChild("Merchant Boat") end
function Merch.round()
	if not Config.Merchant or level() < (tonumber(Config.RodPurchaseStartLevel) or 950) then return end
	local want = math.huge -- only look when we could pay for a merchant rod we lack
	for name, d in pairs(RodsLib) do
		if purchasable(d) and (d.From == "Ocean" or tostring(d.Hint):find("Merchant")) and not ownsRod(name) and not Config.SkipRods[name] then
			want = math.min(want, d.Price)
		end
	end
	if budget() < want then return end
	local boat = Merch.boat()
	if not boat then
		setStatus("looking for the travelling merchant")
		local docks = table.clone(Merch.DOCKS)
		for i, n in ipairs(Merch.NAMES) do
			if S.merchantAt and S.merchantAt:find(n) then table.insert(docks, 1, Merch.DOCKS[i]) end
		end
		for _, p in ipairs(docks) do
			task.spawn(function() pcall(LP.RequestStreamAroundAsync, LP, p, 4) end) -- never wait on it: it can hang
			local t = os.clock()
			repeat task.wait(0.25) boat = Merch.boat() until boat or os.clock() - t > 2.5
			if boat then break end
		end
	end
	if not boat then return end
	for _, m in ipairs(boat:GetChildren()) do
		local d = RodsLib[m.Name]
		if m:IsA("Model") and purchasable(d) and not ownsRod(m.Name) and not Config.SkipRods[m.Name] and not blocked(m.Name)
			and budget() >= d.Price and canBuy(m.Name) then
			buyRod(m.Name)
		end
	end
end

---------------------------------------------------------------- bestiary-locked rods (fish the island until its % unlocks the rod)
local Best = {
	AREAS = { -- stands checked live: bestiary key = { fishing zone, stand, facing }
		["Castaway Cliffs"] = { zone = "Castaway Cliffs", anchor = Vector3.new(588, 161.9, -1865), dir = 60 },
		["Mushgrove"] = { zone = "Mushgrove Water", anchor = Vector3.new(2662, 130.8, -718), dir = 165 },
	},
}
function Best.pct(area)
	local B = BestiaryMod()
	if not (B and B.GetDiscoveryPercentages) then return 0 end
	local ok, p = pcall(B.GetDiscoveryPercentages, B, LP, area, false)
	return ok and tonumber(p) or 0
end
-- the cheapest affordable rod whose only gate left is one island's bestiary that we can fish
function Best.target()
	if not Config.BestiaryRods or level() < (tonumber(Config.RodPurchaseStartLevel) or 950) then return end
	local best
	for name, d in pairs(RodsLib) do
		if purchasable(d) and type(d.BestiaryRequirement) == "table" and not ownsRod(name) and not Config.SkipRods[name]
			and shopAllowed(name) and shopAt(name) and level() >= (tonumber(d.LevelRequirement) or 0)
			and budget() >= d.Price then
			local area, ok = nil, true
			for _, b in ipairs(d.BestiaryRequirement) do
				if Best.pct(b.Island) < (tonumber(b.Requirement) or 100) then
					if area or not Best.AREAS[b.Island] then ok = false break end
					area = b.Island
				end
			end
			if ok and area and (not best or d.Price < best.price) then best = { name = name, price = d.Price, area = area } end
		end
	end
	return best
end

local function claimChallenges()
	local qs = QS()
	if not qs then return end
	for _, kind in ipairs({ "Daily", "Weekly" }) do
		local id = Repl:TryIndex({ "Challenges", kind, "ActiveQuestId" })
		if id and not blocked("chal:" .. kind) then
			local ok, fin = pcall(qs.IsFinished, qs, LP, id)
			if ok and fin then
				pcall(function() R("RF/Challenges/Claim"):InvokeServer(kind) end)
				block("chal:" .. kind, 120)
			end
		end
	end
end

---------------------------------------------------------------- selling
-- merchants (Marc, Matt, Max, Mel...) live in world.npcs.Merchants; a few stay loaded from anywhere
local function merchant()
	local npcs = workspace:FindFirstChild("world") and workspace.world:FindFirstChild("npcs")
	if not npcs then return end
	local r, best, bd = root(), nil, nil
	local function consider(m)
		if m:IsA("Model") and m:GetAttribute("NpcType") == "Merchant" and m:GetAttribute("UID") then
			local d = r and (m:GetPivot().Position - r.Position).Magnitude or 0
			if not bd or d < bd then best, bd = m, d end
		end
	end
	local folder = npcs:FindFirstChild("Merchants")
	for _, m in ipairs(folder and folder:GetChildren() or {}) do consider(m) end
	for _, m in ipairs(npcs:GetChildren()) do consider(m) end
	return best
end
local function sellValue()
	local ok, v = pcall(function() return Ev.PreviewSellAll:InvokeServer(false) end)
	return ok and tonumber(v) or 0
end
-- SellAll sells only what the game's "Auto-sell Preferences" setting ticks (by default up to Unusual, so
-- Legendary+ piles up). Tick every rarity except KeepUnsold; saved through the game's own settings remote.
local function syncAutosell()
	if not Config.SellAllFish then return end
	local sc = SettingsC()
	if not (sc and sc.GetSettingValue and sc.EditSetting) then return end
	local ok, cur = pcall(sc.GetSettingValue, sc, "autosell")
	if not ok or type(cur) ~= "table" then return end
	local want, changed = {}, false
	for rarity, on in pairs(cur) do
		local w = not Config.KeepUnsold[rarity]
		want[rarity] = w
		if w ~= on then changed = true end
	end
	if changed then pcall(sc.EditSetting, sc, "autosell", want) end
end

local sellBusy = false
local lastSellAttempt = 0
local function sellAll()
	if not Config.SellAllFish or sellBusy then return false end
	-- Keep the catch count until a sale actually succeeds. Previously it was reset
	-- before checking for a merchant / sellable inventory, so one failed attempt
	-- silently discarded the 20-catch trigger.
	if os.clock() - lastSellAttempt < 8 then return false end
	lastSellAttempt = os.clock()
	sellBusy = true
	pcall(Items.openCrates) -- crates worth opening are opened first; the sale takes the rest
	pcall(Craft.protect)    -- crafting materials get favourited so the sale skips them
	local value = sellValue()
	if value <= 0 then
		sellBusy = false
		return false
	end
	local m = merchant()
	if not m then
		setStatus("sell pending: no merchant loaded")
		sellBusy = false
		return false
	end
	setStatus("selling")
	local before = cash()
	local ok, res = pcall(function()
		return Ev.SellAll:InvokeServer({ npc = m, uid = m:GetAttribute("UID") })
	end)
	task.wait(0.5)
	local sold = ok and res == true
	if sold then
		S.sinceSell = 0
		log("sold for", cash() - before, "after", S.catches, "catches")
	else
		setStatus("sell failed; will retry")
		log("sell attempt failed; catches retained:", S.sinceSell)
	end
	sellBusy = false
	return sold
end

---------------------------------------------------------------- rewards / extras
local function claimDaily()
	local gui = LP.PlayerGui:FindFirstChild("DailyRewards")
	if gui and gui.Enabled then
		pcall(function() R("RE/DailyReward/Claim"):FireServer() end)
		gui.Enabled = false
	end
end

local function masteryQuestId(rod, key) return rod .. "/" .. key .. "-MASTERY" end
local function doMastery()
	local qs = QS()
	if not qs then return end
	for rod in pairs(ownedRods()) do
		local def = Mastery[rod]
		if type(def) == "table" and type(def.Quests) == "table" and level() >= (def.MinimumLevel or 1)
			and Repl:TryIndex({ "GrandMasteryRewardsClaimed", rod }) == nil then
			if not S.mastery[rod] then
				S.mastery[rod] = true
				pcall(function() R("RF/Mastery/LoadQuests"):InvokeServer(rod) end)
				task.wait(0.5)
			end
			local total, done = 0, 0
			for key, q in pairs(def.Quests) do
				total += 1
				local id = masteryQuestId(rod, key)
				local okC, collected = pcall(qs.IsRewardCollected, qs, LP, id)
				local okF, finished = pcall(qs.IsFinished, qs, LP, id)
				if okC and collected then
					done += 1
				elseif okF and finished then
					local info = q.Reward and q.Reward.Info
					if not (type(info) == "table" and info[1] == "Xp" and not lumpSafe(tonumber(info[2]) or 0)) then
						pcall(function() R("RE/Mastery/ClaimQuest"):FireServer(rod, key) end)
						S.planAt = 0 -- a finished mastery may free the farm to switch to a better rod
						task.wait(0.5)
					end
				end
			end
			if def.CompleteReward and total > 0 and done == total and not S.mastery["done:" .. rod] then
				S.mastery["done:" .. rod] = true
				pcall(function() R("RE/Mastery/Complete"):FireServer(rod) end)
			end
		end
	end
end
-- quest goals keep filters in sparse slots: {"CatchFish", n, [5]={Perfect=true}, [6]={rod}} is fine,
-- anything else (fish names, bait, zones...) cannot be finished by plain fishing
local function plainCatchGoal(goal, rod)
	if type(goal) ~= "table" or goal[1] ~= "CatchFish" then return false end
	for k, v in pairs(goal) do
		if k == 5 then
			if type(v) ~= "table" then return false end
			for kk in pairs(v) do if kk ~= "Perfect" then return false end end
		elseif k == 6 then
			if type(v) ~= "table" or not table.find(v, rod) then return false end
		elseif k ~= 1 and k ~= 2 then
			return false
		end
	end
	return true
end
-- a rod whose mastery still wants plain catches with it (Flimsy Rod: catch 20 = 2,500 C$, 8 perfect = 5,000 XP);
-- only worth it while that rod is not far behind your best one
local function masteryRod(rateOf)
	local qs = QS()
	if not (Config.DoMastery and qs) then return end
	local top = 0
	for n in pairs(ownedRods()) do top = math.max(top, rateOf(n)) end
	for rod in pairs(ownedRods()) do
		local def = Mastery[rod]
		if type(def) == "table" and type(def.Quests) == "table" and S.mastery[rod] and level() >= (def.MinimumLevel or 1)
			and not blocked("fish:" .. rod) and rateOf(rod) >= 0.5 * top and rateOf(rod) > 0 then
			for key, q in pairs(def.Quests) do
				if plainCatchGoal(q.Goal, rod) then
					local id = masteryQuestId(rod, key)
					local okS, started = pcall(qs.IsStarted, qs, LP, id)
					local okF, fin = pcall(qs.IsFinishedOrClaimed, qs, LP, id)
					if okS and started and okF and not fin then return rod end
				end
			end
		end
	end
end

local function claimBestiary()
	local B, L = BestiaryMod(), Locations()
	local tracker = statsFolder() and statsFolder():FindFirstChild("tracker_locationsdiscovered")
	if not (B and L and tracker and B.GetDiscoveryPercentages) then return end
	for key, loc in pairs(L) do
		if type(loc) == "table" and loc.Rewards and not loc.Limited and not tracker:FindFirstChild(key) and not blocked("best:" .. key) then
			local ok, pct = pcall(B.GetDiscoveryPercentages, B, LP, key, false)
			if ok and tonumber(pct) and pct >= 99.95 then
				local xp = type(loc.Rewards) == "table" and tonumber(loc.Rewards.Xp) or 0
				if lumpSafe(xp) then
					block("best:" .. key, 300)
					pcall(function() Ev.bestiarycomplete:FireServer(key) end)
					task.wait(0.5)
				end
			end
		end
	end
end

local function equipBestBait()
	local folder = statsFolder() and statsFolder():FindFirstChild("bait")
	if not folder then return end
	local best, score = nil, 0
	for _, v in ipairs(folder:GetChildren()) do
		local name = v.Name:match("^bait_(.+)$")
		local d = name and BaitLib[name]
		if type(d) == "table" and (tonumber(v.Value) or 0) > 0 then
			local s = tonumber(d.PreferredLuck)
			if s == nil then s = BAIT_RANK[name] end
			if s == nil then s = ((tonumber(d.Luck) or 0) + 0.6 * (tonumber(d.Lure) or 0)) / 10 + 200 * (tonumber(d.XpMultiply) or 0) end
			if s > score then best, score = name, s end
		end
	end
	if not best and folder.Value ~= "None" and (BAIT_RANK[folder.Value] or 1) <= 0 then best = "None" end
	if best and folder.Value ~= best then pcall(function() R("RE/Bait/Equip"):FireServer(best) end) end
end

local function guardPopups()
	claimDaily()
	-- server yes/no box: the server waits for an answer; hiding it answers "no"
	local hud = LP.PlayerGui:FindFirstChild("hud")
	local box = hud and hud:FindFirstChild("safezone") and hud.safezone:FindFirstChild("prompt")
	if box and box.Visible then box.Visible = false end
	if not PPS.Enabled and not (char() and char():FindFirstChild("dialoglink")) then PPS.Enabled = true end
end

local function lowGraphics()
	local sc = SettingsC()
	if not (sc and sc.EditSetting) then return end
	for k, v in pairs({ cameraShake = false, windShake = false, showRain = false, cloudsEnabled = false, disableCutscenes = true }) do
		pcall(sc.EditSetting, sc, k, v, true) -- 3rd arg = local only, nothing sent to the server
	end
end

---------------------------------------------------------------- reel: let the game's reel run, then land it perfect
conn(RC.OnReelCreated, function(r)
	if not S.running then return end
	pcall(setId, 2)
	S.lastFish = type(r.fish) == "table" and tostring(r.fish.Name) or S.lastFish
	local function noTutorial()
		for _, ps in ipairs(r.ActivePassives or {}) do
			if ps.env and ps.env.PassiveName == "Tutorial" then ps._alive = false end
		end
		r.isPaused = false
	end
	noTutorial()
	task.defer(noTutorial)
	local t = os.clock()
	while r.reel and not r.ready and os.clock() - t < 15 do task.wait() end
	if not r.reel or not S.running then return end
	if Config.ReelDelay > 0 then task.wait(Config.ReelDelay) end
	noTutorial()
	r.perfect = true
	pcall(r.EndMinigame, r, true) -- sends RE/Reel/Finish {e=100, p=true}
end)

---------------------------------------------------------------- one cast
local function equipRod(name)
	local h = hum()
	if not h then return end
	local held = heldRod()
	if held and held.Name == name then return held end
	if stat("rod") ~= name then
		setStatus("equipping " .. name)
		pcall(function() R("RF/Rod/Equip"):InvokeServer(name) end)
	end
	local bp = backpack()
	local tool = (char() and char():FindFirstChild(name)) or (bp and bp:WaitForChild(name, 8))
	if tool and tool.Parent == bp then h:EquipTool(tool) end
	local t = os.clock()
	while os.clock() - t < 3 and not (heldRod() and rodState(heldRod()) >= 3) do task.wait(0.1) end
	return heldRod()
end

local function waitGates()
	local t = os.clock()
	while S.running and os.clock() - t < 30 do
		local h = hum()
		if workspace:GetAttribute("ClientCutsceneRunning") or LP:GetAttribute("BlockCast") or LP:GetAttribute("TeleportInProgress")
			or LP:GetAttribute("RodEquipInProgress") or not h or h.Health <= 0 then
			task.wait(0.25)
		else
			return true
		end
	end
	return false
end

local function bobberInWater(rod)
	local b = rod:FindFirstChild("bobber")
	if not b then return nil end
	local r = ray(b.Position + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0))
	return r ~= nil and r.Material == Enum.Material.Water, b.Position
end

-- returns "caught", "missed", "badstand" or "full"
local function castOnce(rod, rodName)
	local V = rod.values
	local cast, shake, reset = R("RF/FishingRod/Cast"), R("RE/LureShake/Shake"), R("RE/FishingRod/Reset")
	local t0 = os.clock()
	local ok, res = pcall(cast.InvokeServer, cast, 100, true)
	if not ok or not res then task.wait(1) return "missed" end
	while V.state.Value == 3 and os.clock() - t0 < 1.5 do task.wait() end
	local measured = false
	while V.state.Value == 4 or V.state.Value == 5 do
		if not measured and os.clock() - t0 > 1.2 then
			-- in water the shake game starts within ~1 s; still searching = the bobber hit land or a ledge
			measured = true
			local wet, bpos = bobberInWater(rod)
			local r = root()
			if bpos and r and wet == false then
				local d = ((bpos - r.Position) * Vector3.new(1, 0, 1)).Magnitude
				if d > 6 and d < 60 and math.abs(d - throwOf(rodName)) > 3 then S.throw[rodName] = d end -- learn the real throw
				pcall(reset.FireServer, reset)
				task.wait(0.5)
				return "badstand"
			end
		end
		if os.clock() - t0 > 6 then
			-- bobber sits in water but nothing bites: a full inventory gives no fish
			pcall(reset.FireServer, reset)
			task.wait(0.5)
			return "full"
		end
		task.wait()
	end
	if V.state.Value == 6 then
		task.wait(0.3) -- a shake before the shake game has started resets the cast
		local n = 0
		while S.running and V.state.Value == 6 and n < 300 do
			pcall(shake.FireServer, shake)
			n += 1
			task.wait(Config.ShakeEvery + math.random() * 0.02)
		end
	end
	local t1 = os.clock()
	while V.state.Value >= 7 and V.state.Value < 9 and os.clock() - t1 < 20 do task.wait() end
	local caught = V.state.Value == 9
	-- after a catch the rod goes 9 -> 2 (re-equip) -> 3; wait for 3 here so the next cast goes out at once
	while (V.state.Value > 3 or V.state.Value == 2) and os.clock() - t1 < 25 do task.wait() end
	if V.state.Value > 3 then pcall(reset.FireServer, reset) task.wait(0.5) end
	if caught then
		S.catches += 1
		S.sinceSell += 1
		S.lastCatchT = os.clock()
		return "caught"
	end
	return "missed"
end

---------------------------------------------------------------- planning
local function bestXpRod()
	local best, rate
	for name in pairs(ownedRods()) do
		local r = rodRate(name)
		if not rate or r > rate then best, rate = name, r end
	end
	return best or "Flimsy Rod"
end
local function planRod()
	return masteryRod(rodRate) or bestXpRod()
end

local function bestOwnedRate()
	local rate = 0
	for name in pairs(ownedRods()) do rate = math.max(rate, rodRate(name)) end
	return rate
end

-- what to buy next: the cheapest leveling upgrade first; other rods only with money left over after it
local function pickPurchase()
	local L = level()
	local startLevel = tonumber(Config.RodPurchaseStartLevel) or 950
	local fortuneLimit = tonumber(Config.FortuneRodLevelLimit) or 250
	local oscarLevel = tonumber(Config.OscarRodLevel) or 250
	local function allowedByProgression(name)
		if name == "Fortune Rod" then return L < fortuneLimit end
		if name == "Great Rod of Oscar" then return L >= oscarLevel end
		return L >= startLevel
	end
	local list = {}
	for name, d in pairs(RodsLib) do
		if allowedByProgression(name) and purchasable(d) and not ownsRod(name) and not Config.SkipRods[name] and not blocked(name) and shopAllowed(name) then
			local model = shopModel(name)
			local pos = shopAt(name) or (model and model:GetPivot().Position)
			if pos or (Config.ExploreShops and ISLAND[d.From] and not S.explored[d.From]) then
				list[#list + 1] = { name = name, price = d.Price, pos = pos, from = d.From,
					priority = (name == "Fortune Rod" and 1 or (name == "Great Rod of Oscar" and 2 or 3)) }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.priority ~= b.priority then return a.priority < b.priority end
		return a.price < b.price
	end)
	local money = budget()
	-- the game's own check minus money (level, bestiary %, unlocked areas); rejected rods are retried in 10 min
	local function eligible(c)
		local can, why = canBuy(c.name)
		if can or (why and why:find("funds")) then return true end
		block(c.name, 600)
		return false
	end
	-- Fortune and Oscar are explicit progression goals, not optional XP upgrades.
	for _, c in ipairs(list) do
		if (c.name == "Fortune Rod" or c.name == "Great Rod of Oscar") and eligible(c) then
			S.nextBuy = { name = c.name, price = c.price }
			if money >= c.price then return c end
			return nil
		end
	end
	local base = bestOwnedRate()
	local target
	for _, c in ipairs(list) do
		if rodRate(c.name) > base * 1.15 and eligible(c) then target = c break end
	end
	-- what the status panel shows as "Next rod"
	S.nextBuy = nil
	for _, c in ipairs(target and { target } or list) do
		if c == target or eligible(c) then S.nextBuy = { name = c.name, price = c.price } break end
	end
	if target then
		if money >= target.price then return target end
		-- other rods only with the money left over after the upgrade
		for _, c in ipairs(list) do
			if c ~= target and c.pos and money - c.price >= target.price and eligible(c) then return c end
		end
		return nil
	end
	for _, c in ipairs(list) do
		if c.price <= money and eligible(c) then return c end
	end
end

local function explore(island)
	S.explored[island] = true
	local p = ISLAND[island]
	if not p then return end
	setStatus("looking for rod shops at " .. island)
	if not goTo(CFrame.new(p)) then return end
	task.wait(2)
	scanShops()
	for _, off in ipairs({ Vector3.new(250, 0, 0), Vector3.new(-250, 0, 0), Vector3.new(0, 0, 250), Vector3.new(0, 0, -250) }) do
		stream(p + off, 3)
		scanShops()
	end
end

local function shopRound()
	-- the regular sale runs every SellEvery catches; an early one (0.5 s+ each) only when the fish pay for the next rod
	local target = pickPurchase()
	if not target and S.nextBuy and S.sinceSell >= 10 and budget() + sellValue() >= S.nextBuy.price then
		sellAll()
		target = pickPurchase()
	end
	if not target then return end
	if not target.pos then
		explore(target.from)
		target.pos = shopAt(target.name)
		if not target.pos then return end
	end
	buyRod(target.name)
end

---------------------------------------------------------------- status panel, assembled from the game's own UI
-- The panel is a clone of Fisch's rod-shop popup (resources.replicated.instances.ui.rodprompt: tiled backdrop,
-- title bar, fish silhouette, stat rows) with the level-up widget (resources.ui.level.ui: XP bar + level number)
-- where the Yes/No buttons were. Game scripts are stripped from the clones; nothing on it can be clicked.
local gui, P
local function commas(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^(-?),", "%1"))
end
local function short(n)
	n = tonumber(n) or 0
	if n >= 1e6 then return ("%.1fM"):format(n / 1e6) elseif n >= 1e4 then return ("%.0fk"):format(n / 1e3) end
	return commas(n)
end
local function totalXp() local L = level() return 95 * L * (L - 1) + xpNow() end -- cumulative XP (levels <= 1000)
local function noScripts(inst)
	for _, d in ipairs(inst:GetDescendants()) do if d:IsA("LuaSourceContainer") then d:Destroy() end end
	return inst
end
local function template(...)
	local o = RS
	for _, n in ipairs({ ... }) do o = o and o:FindFirstChild(n) end
	return o
end


local function uiCorner(obj, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = obj
	return c
end
local function uiStroke(obj, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(125, 75, 220)
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.Parent = obj
	return s
end
local PURPLE = Color3.fromRGB(151, 91, 255)
local BG = Color3.fromRGB(12, 10, 18)
local PANEL = Color3.fromRGB(21, 17, 31)
local PANEL2 = Color3.fromRGB(29, 23, 43)
local TEXT = Color3.fromRGB(241, 235, 255)
local MUTED = Color3.fromRGB(158, 147, 177)

local function makeLabel(parent, text, size, pos, fontSize, color)
	local x = Instance.new("TextLabel")
	x.BackgroundTransparency = 1
	x.Text = text or ""
	x.TextColor3 = color or TEXT
	x.Font = Enum.Font.Gotham
	x.TextSize = fontSize or 13
	x.TextXAlignment = Enum.TextXAlignment.Left
	x.TextYAlignment = Enum.TextYAlignment.Center
	x.Size = size
	x.Position = pos
	x.Parent = parent
	return x
end

local function makeButton(parent, text, size, pos, accent)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.Text = text
	b.TextColor3 = TEXT
	b.Font = Enum.Font.GothamSemibold
	b.TextSize = 12
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = accent and Color3.fromRGB(91, 49, 153) or PANEL2
	b.BorderSizePixel = 0
	b.Parent = parent
	uiCorner(b, 8)
	if accent then uiStroke(b, PURPLE, 1, 0.25) end
	return b
end

local function buildPanel()
	gui = Instance.new("ScreenGui")
	gui.Name = "RynoFischHub"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 80
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	P = {}

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.fromOffset(690, 440)
	main.Position = UDim2.new(0.5, -345, 0.5, -220)
	main.BackgroundColor3 = BG
	main.BorderSizePixel = 0
	main.Parent = gui
	uiCorner(main, 14)
	uiStroke(main, PURPLE, 1.4, 0.12)
	P.main = main

	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, 0, 0, 54)
	top.BackgroundColor3 = PANEL
	top.BorderSizePixel = 0
	top.Parent = main
	uiCorner(top, 14)
	local topFix = Instance.new("Frame")
	topFix.Size = UDim2.new(1, 0, 0, 15)
	topFix.Position = UDim2.new(0, 0, 1, -15)
	topFix.BackgroundColor3 = PANEL
	topFix.BorderSizePixel = 0
	topFix.Parent = top

	makeLabel(top, "RYNO", UDim2.fromOffset(70, 25), UDim2.fromOffset(20, 7), 18, PURPLE).Font = Enum.Font.GothamBlack
	makeLabel(top, "FISCH HUB", UDim2.fromOffset(120, 20), UDim2.fromOffset(83, 11), 13, TEXT).Font = Enum.Font.GothamBold
	P.activity = makeLabel(top, "●  INITIALIZING", UDim2.fromOffset(190, 20), UDim2.new(1, -250, 0, 16), 11, MUTED)
	local close = makeButton(top, "X", UDim2.fromOffset(32, 28), UDim2.new(1, -83, 0, 13), false)
	close.TextColor3 = Color3.fromRGB(255, 130, 130)
	close.MouseButton1Click:Connect(function()
		-- Close only the control panel. Use STOP FARM to stop automation itself.
		if gui and gui.Parent then gui:Destroy() end
	end)
	local minimize = makeButton(top, "—", UDim2.fromOffset(32, 28), UDim2.new(1, -45, 0, 13), false)
	local function minimizeUI()
		main.Visible = false
		if P.reopen and P.reopen.Parent then return end
		local reopen = Instance.new("TextButton")
		reopen.Name = "RynoReopen"
		reopen.Text = "RYNO"
		reopen.Font = Enum.Font.GothamBlack
		reopen.TextSize = 13
		reopen.TextColor3 = TEXT
		reopen.BackgroundColor3 = Color3.fromRGB(73, 39, 119)
		reopen.Size = UDim2.fromOffset(74, 34)
		reopen.Position = UDim2.new(0, 18, 0.5, -17)
		reopen.Parent = gui
		uiCorner(reopen, 9)
		P.reopen = reopen
		reopen.MouseButton1Click:Connect(function()
			main.Visible = true
			P.reopen = nil
			reopen:Destroy()
		end)
	end
	P.minimize = minimizeUI
	minimize.MouseButton1Click:Connect(minimizeUI)

	-- Drag the window from its header.
	local UIS = game:GetService("UserInputService")
	local dragging, dragInput, dragStart, startPos
	top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	top.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
	end)
	conn(UIS.InputChanged, function(input)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)

	local side = Instance.new("Frame")
	side.Position = UDim2.fromOffset(0, 54)
	side.Size = UDim2.new(0, 150, 1, -54)
	side.BackgroundColor3 = PANEL
	side.BorderSizePixel = 0
	side.Parent = main
	local sideTitle = makeLabel(side, "CONTROL CENTER", UDim2.new(1, -24, 0, 25), UDim2.fromOffset(14, 14), 10, MUTED)
	sideTitle.Font = Enum.Font.GothamBold

	local content = Instance.new("Frame")
	content.Position = UDim2.fromOffset(166, 70)
	content.Size = UDim2.new(1, -182, 1, -86)
	content.BackgroundTransparency = 1
	content.Parent = main
	P.content = content

	local pages = {}
	local function page(name)
		local f = Instance.new("ScrollingFrame")
		f.Name = name
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.ScrollBarThickness = 3
		f.ScrollBarImageColor3 = PURPLE
		f.CanvasSize = UDim2.new()
		f.Visible = false
		f.Parent = content
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 9)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = f
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			f.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12)
		end)
		pages[name] = f
		return f
	end
	local dashboard = page("Dashboard")
	local automation = page("Automation")
	local settings = page("Settings")
	local configRefreshers = {}
	local function showPage(name)
		for n, f in pairs(pages) do f.Visible = n == name end
	end

	local navY = 52
	for _, name in ipairs({"Dashboard", "Automation", "Settings"}) do
		local b = makeButton(side, name, UDim2.new(1, -20, 0, 34), UDim2.fromOffset(10, navY), false)
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.MouseButton1Click:Connect(function() showPage(name) end)
		navY = navY + 42
	end

	local function section(parent, title)
		local t = makeLabel(parent, title, UDim2.new(1, -8, 0, 25), UDim2.new(), 12, PURPLE)
		t.Font = Enum.Font.GothamBold
		return t
	end
	section(dashboard, "FARM OVERVIEW")
	P.line = makeLabel(dashboard, "Loading player statistics...", UDim2.new(1, -12, 0, 52), UDim2.new(), 13, TEXT)
	P.line.TextWrapped = true
	P.detail = makeLabel(dashboard, "Waiting for Fisch data...", UDim2.new(1, -12, 0, 44), UDim2.new(), 12, MUTED)
	P.detail.TextWrapped = true
	P.foot = makeLabel(dashboard, "RYNO STORE  •  CUSTOM FISCH CONTROL", UDim2.new(1, -12, 0, 24), UDim2.new(), 10, MUTED)

	local controls = Instance.new("Frame")
	controls.Size = UDim2.new(1, -8, 0, 44)
	controls.BackgroundTransparency = 1
	controls.Parent = dashboard
	local resume = makeButton(controls, "RESUME", UDim2.new(0, 112, 0, 34), UDim2.fromOffset(0, 4), true)
	local pause = makeButton(controls, "PAUSE", UDim2.new(0, 112, 0, 34), UDim2.fromOffset(122, 4), false)
	local stop = makeButton(controls, "STOP FARM", UDim2.new(0, 112, 0, 34), UDim2.fromOffset(244, 4), false)
	resume.MouseButton1Click:Connect(function()
		if S.running then S.paused = false setStatus("resumed") end
	end)
	pause.MouseButton1Click:Connect(function()
		if S.running then S.paused = true setStatus("paused by user") end
	end)
	stop.MouseButton1Click:Connect(function() S.stop() end)

	section(automation, "MANUAL MOVEMENT")
	local flyRow = Instance.new("Frame")
	flyRow.Size = UDim2.new(1, -8, 0, 40)
	flyRow.BackgroundColor3 = PANEL
	flyRow.BorderSizePixel = 0
	flyRow.Parent = automation
	uiCorner(flyRow, 8)
	makeLabel(flyRow, "Manual fly  •  WASD / Space / Ctrl", UDim2.new(1, -92, 1, 0), UDim2.fromOffset(10, 0), 11, TEXT)
	local flyToggle = makeButton(flyRow, "OFF", UDim2.fromOffset(54, 26), UDim2.new(1, -64, 0.5, -13), false)
	flyToggle.TextSize = 10
	flyToggle.MouseButton1Click:Connect(function()
		local wantFly = not S.fly
		local ok = S.setFly(wantFly)
		if ok then
			flyToggle.Text = S.fly and "ON" or "OFF"
			flyToggle.BackgroundColor3 = S.fly and Color3.fromRGB(91, 49, 153) or PANEL2
		end
	end)

	section(automation, "AUTOMATION SWITCHES")
	local toggles = {
		{"BuyRods", "Auto-buy rods"}, {"ExploreShops", "Explore rod shops"},
		{"SellAllFish", "Auto-sell fish"}, {"AutoEnchant", "Auto-enchant rods"},
		{"UsePotions", "Use potions"}, {"UseTotems", "Use Sundial Totems"},
		{"AuroraTotem", "Use Aurora Totem"}, {"Craft", "Auto-craft rods"},
		{"BestiaryRods", "Unlock bestiary rods"}, {"Merchant", "Check travelling merchant"},
		{"UseBait", "Equip best bait"}, {"HuntEvents", "Hunt events"},
		{"UnlockShadyBazaar", "Unlock Shady Bazaar"}, {"SpearHunter", "Spear Hunter (track + approach)"},
		{"HuntAll", "Hunt every event"}, {"BuyBait", "Buy bait crates"},
		{"DoMastery", "Do rod mastery"}, {"ClaimRewards", "Claim rewards"},
		{"AntiAFK", "Anti-AFK"}, {"LowGraphics", "Low graphics"},
	}
	for _, item in ipairs(toggles) do
		local key, label = item[1], item[2]
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 34)
		row.BackgroundColor3 = PANEL
		row.BorderSizePixel = 0
		row.Parent = automation
		uiCorner(row, 8)
		makeLabel(row, label, UDim2.new(1, -72, 1, 0), UDim2.fromOffset(10, 0), 12, TEXT)
		local toggle = makeButton(row, Config[key] and "ON" or "OFF", UDim2.fromOffset(48, 24), UDim2.new(1, -58, 0.5, -12), Config[key])
		toggle.TextSize = 10
		toggle.MouseButton1Click:Connect(function()
			Config[key] = not Config[key]
			toggle.Text = Config[key] and "ON" or "OFF"
			toggle.BackgroundColor3 = Config[key] and Color3.fromRGB(91, 49, 153) or PANEL2
		end)
		configRefreshers[#configRefreshers + 1] = function()
			toggle.Text = Config[key] and "ON" or "OFF"
			toggle.BackgroundColor3 = Config[key] and Color3.fromRGB(91, 49, 153) or PANEL2
		end
	end

	section(settings, "PERFORMANCE")
	local UIS = game:GetService("UserInputService")
	local function sliderRow(parent, label, key, minValue, maxValue, step, formatter, onChanged)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 58)
		row.BackgroundColor3 = PANEL
		row.BorderSizePixel = 0
		row.Parent = parent
		uiCorner(row, 8)
		local title = makeLabel(row, label, UDim2.new(0.7, 0, 0, 22), UDim2.fromOffset(10, 3), 12, TEXT)
		local value = makeLabel(row, "", UDim2.new(0.25, -8, 0, 22), UDim2.new(0.75, 0, 0, 3), 11, PURPLE)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local track = Instance.new("TextButton")
		track.Name = "SliderTrack"
		track.Text = ""
		track.AutoButtonColor = false
		track.BackgroundColor3 = PANEL2
		track.BorderSizePixel = 0
		track.Position = UDim2.new(0, 10, 0, 36)
		track.Size = UDim2.new(1, -20, 0, 8)
		track.Parent = row
		uiCorner(track, 5)
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = PURPLE
		fill.BorderSizePixel = 0
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.Parent = track
		uiCorner(fill, 5)		
		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(14, 14)
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Position = UDim2.new(0, 0, 0.5, 0)
		knob.BackgroundColor3 = TEXT
		knob.BorderSizePixel = 0
		knob.Parent = track
		uiCorner(knob, 8)
		local function render()
			local v = tonumber(Config[key]) or minValue
			local pct = math.clamp((v - minValue) / (maxValue - minValue), 0, 1)
			fill.Size = UDim2.new(pct, 0, 1, 0)
			knob.Position = UDim2.new(pct, 0, 0.5, 0)
			value.Text = formatter and formatter(v) or tostring(v)
		end
		local function setFromX(x)
			local pct = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
			local raw = minValue + (maxValue - minValue) * pct
			local v = minValue + math.floor((raw - minValue) / step + 0.5) * step
			local decimals = step < 1 and 2 or 0
			Config[key] = tonumber(string.format("%." .. decimals .. "f", math.clamp(v, minValue, maxValue)))
			render()
			if onChanged then pcall(onChanged, Config[key]) end
		end
		local dragging = false
		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true setFromX(input.Position.X)
			end
		end)
		UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then setFromX(input.Position.X) end
		end)
		UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end)
		render()
		configRefreshers[#configRefreshers + 1] = function()
			render()
			if onChanged then pcall(onChanged, Config[key]) end
		end
		return row
	end
	local function numberRow(parent, label, key, minValue, maxValue, decimals)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 38)
		row.BackgroundColor3 = PANEL
		row.BorderSizePixel = 0
		row.Parent = parent
		uiCorner(row, 8)
		makeLabel(row, label, UDim2.new(0.58, 0, 1, 0), UDim2.fromOffset(10, 0), 12, TEXT)
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(0.35, -8, 0, 26)
		box.Position = UDim2.new(0.63, 0, 0.5, -13)
		box.BackgroundColor3 = PANEL2
		box.BorderSizePixel = 0
		box.TextColor3 = TEXT
		box.Font = Enum.Font.Gotham
		box.TextSize = 11
		box.ClearTextOnFocus = false
		box.Text = tostring(Config[key])
		box.Parent = row
		uiCorner(box, 6)
		box.FocusLost:Connect(function()
			local n = tonumber(box.Text)
			if n then
				n = math.clamp(n, minValue, maxValue)
				if decimals == 0 then n = math.floor(n + 0.5) else n = tonumber(string.format("%." .. decimals .. "f", n)) end
				Config[key] = n
			end
			box.Text = tostring(Config[key])
		end)
		configRefreshers[#configRefreshers + 1] = function() box.Text = tostring(Config[key]) end
	end
	sliderRow(settings, "FPS limit  •  0 = uncapped", "FPSCap", 0, 240, 1, function(v) return tostring(math.floor(v)) .. " FPS" end, function(v)
		if setfpscap then pcall(setfpscap, math.floor(v)) end
	end)
	sliderRow(settings, "Manual fly speed", "FlySpeed", 10, 200, 1, function(v) return tostring(math.floor(v)) end)

	section(settings, "FARM SETTINGS")
	numberRow(settings, "Sell every (catches)", "SellEvery", 1, 200, 0)
	sliderRow(settings, "Shake interval", "ShakeEvery", 0.25, 1, 0.01, function(v) return string.format("%.2f sec", v) end)
	sliderRow(settings, "Reel delay", "ReelDelay", 0, 5, 0.05, function(v) return string.format("%.2f sec", v) end)
	numberRow(settings, "Keep cash (C$)", "KeepCash", 0, 100000000, 0)
	local travelRow = Instance.new("Frame")
	travelRow.Size = UDim2.new(1, -8, 0, 38)
	travelRow.BackgroundColor3 = PANEL
	travelRow.BorderSizePixel = 0
	travelRow.Parent = settings
	uiCorner(travelRow, 8)	
	makeLabel(travelRow, "Travel mode", UDim2.new(0.55, 0, 1, 0), UDim2.fromOffset(10, 0), 12, TEXT)
	local travelButton = makeButton(travelRow, Config.Travel, UDim2.fromOffset(104, 26), UDim2.new(1, -114, 0.5, -13), false)
	travelButton.MouseButton1Click:Connect(function()
		Config.Travel = Config.Travel == "teleport" and "respawn" or "teleport"
		travelButton.Text = Config.Travel
	end)
	configRefreshers[#configRefreshers + 1] = function() travelButton.Text = Config.Travel end
	local riskRow = Instance.new("Frame")
	riskRow.Size = UDim2.new(1, -8, 0, 38)
	riskRow.BackgroundColor3 = PANEL
	riskRow.BorderSizePixel = 0
	riskRow.Parent = settings
	uiCorner(riskRow, 8)
	makeLabel(riskRow, "Allow risky areas", UDim2.new(1, -76, 1, 0), UDim2.fromOffset(10, 0), 12, TEXT)
	local riskButton = makeButton(riskRow, Config.AllowRiskyAreas and "ON" or "OFF", UDim2.fromOffset(54, 26), UDim2.new(1, -64, 0.5, -13), Config.AllowRiskyAreas)
	riskButton.MouseButton1Click:Connect(function()
		Config.AllowRiskyAreas = not Config.AllowRiskyAreas
		riskButton.Text = Config.AllowRiskyAreas and "ON" or "OFF"
		riskButton.BackgroundColor3 = Config.AllowRiskyAreas and Color3.fromRGB(91, 49, 153) or PANEL2
	end)
	configRefreshers[#configRefreshers + 1] = function()
		riskButton.Text = Config.AllowRiskyAreas and "ON" or "OFF"
		riskButton.BackgroundColor3 = Config.AllowRiskyAreas and Color3.fromRGB(91, 49, 153) or PANEL2
	end

	-- Configuration manager: create, save, load and delete independent named profiles.
	section(settings, "CONFIGURATION PROFILES")
	local profileStatus = makeLabel(settings, "Active: " .. CONFIG_PROFILES.active, UDim2.new(1, -8, 0, 22), UDim2.new(), 11, MUTED)
	local profileName = Instance.new("TextBox")
	profileName.Size = UDim2.new(1, -8, 0, 34)
	profileName.BackgroundColor3 = PANEL
	profileName.BorderSizePixel = 0
	profileName.TextColor3 = TEXT
	profileName.PlaceholderColor3 = MUTED
	profileName.PlaceholderText = "Enter configuration name"
	profileName.Text = CONFIG_PROFILES.active
	profileName.ClearTextOnFocus = false
	profileName.Font = Enum.Font.Gotham
	profileName.TextSize = 12
	profileName.Parent = settings
	uiCorner(profileName, 8)
	local profileFeedback = makeLabel(settings, "Profiles are stored in " .. CONFIG_FILE, UDim2.new(1, -8, 0, 22), UDim2.new(), 10, MUTED)
	local profileButtons = Instance.new("Frame")
	profileButtons.Size = UDim2.new(1, -8, 0, 38)
	profileButtons.BackgroundTransparency = 1
	profileButtons.Parent = settings
	local function profileButton(label, x, width)
		return makeButton(profileButtons, label, UDim2.new(width, -6, 0, 32), UDim2.new(x, 0, 0, 2), true)
	end
	local createProfile = profileButton("CREATE", 0, 0.25)
	local saveProfile = profileButton("SAVE", 0.25, 0.25)
	local loadProfile = profileButton("LOAD", 0.5, 0.25)
	local deleteProfile = profileButton("DELETE", 0.75, 0.25)
	local function profileNameValid(name)
		return type(name) == "string" and #name >= 1 and #name <= 32 and name:match("^[%w _%-]+$") ~= nil
	end
	local function refreshConfigUI()
		for _, refresh in ipairs(configRefreshers) do pcall(refresh) end
		profileStatus.Text = "Active: " .. CONFIG_PROFILES.active
	end
	local function saveActiveProfile()
		CONFIG_PROFILES.profiles[CONFIG_PROFILES.active] = configSnapshot()
		local ok, err = persistProfiles()
		profileFeedback.Text = ok and ("Saved: " .. CONFIG_PROFILES.active) or ("Save failed: " .. tostring(err))
	end
	createProfile.MouseButton1Click:Connect(function()
		local name = profileName.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if not profileNameValid(name) then profileFeedback.Text = "Use 1-32 letters, numbers, spaces, _ or -" return end
		if CONFIG_PROFILES.profiles[name] then profileFeedback.Text = "That profile already exists" return end
		CONFIG_PROFILES.profiles[name] = configSnapshot()
		CONFIG_PROFILES.active = name
		local ok, err = persistProfiles()
		refreshConfigUI()
		profileName.Text = name
		profileFeedback.Text = ok and ("Created: " .. name) or ("Created in memory; save failed: " .. tostring(err))
	end)
	saveProfile.MouseButton1Click:Connect(function()
		saveActiveProfile()
	end)
	loadProfile.MouseButton1Click:Connect(function()
		local name = profileName.Text:gsub("^%s+", ""):gsub("%s+$", "")
		local selected = CONFIG_PROFILES.profiles[name]
		if type(selected) ~= "table" then profileFeedback.Text = "Profile not found" return end
		applyConfigSnapshot(selected)
		CONFIG_PROFILES.active = name
		refreshConfigUI()
		local ok, err = persistProfiles()
		profileFeedback.Text = ok and ("Loaded: " .. name) or ("Loaded; disk save failed: " .. tostring(err))
	end)
	deleteProfile.MouseButton1Click:Connect(function()
		local name = profileName.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if name == "Default" then profileFeedback.Text = "Default cannot be deleted" return end
		if not CONFIG_PROFILES.profiles[name] then profileFeedback.Text = "Profile not found" return end
		CONFIG_PROFILES.profiles[name] = nil
		if CONFIG_PROFILES.active == name then
			CONFIG_PROFILES.active = "Default"
			local d = CONFIG_PROFILES.profiles.Default or {}
			applyConfigSnapshot(d)
			profileName.Text = "Default"
			refreshConfigUI()
		end
		local ok, err = persistProfiles()
		profileStatus.Text = "Active: " .. CONFIG_PROFILES.active
		profileFeedback.Text = ok and ("Deleted: " .. name) or ("Deleted in memory; save failed: " .. tostring(err))
	end)
	showPage("Dashboard")
end

local function updateStatus()
	if not Config.Status then return end
	if not S.startCash and level() > 0 and LP:FindFirstChild("leaderstats") then
		S.startCash, S.startXp = cash(), totalXp() -- session baselines, once the player's data is in
	end
	if not gui then buildPanel() end
	if not gui.Parent then
		-- CoreGui only exists for identity 8 (this thread); fall back to PlayerGui
		local cg = select(2, pcall(game.GetService, game, "CoreGui"))
		if not (typeof(cg) == "Instance" and pcall(function() gui.Parent = cg end) and gui.Parent) then
			gui.Parent = LP:FindFirstChildOfClass("PlayerGui")
		end
	end
	local L = level()
	local need = math.max(1, xpNeed(L))
	local pct = math.clamp(xpNow() / need, 0, 1)
	local hours = math.max(1 / 60, (os.clock() - S.startT) / 3600)
	local gained = math.max(0, totalXp() - (S.startXp or totalXp()))
	local earned = cash() - (S.startCash or cash()) + (S.spent or 0)
	local held = heldRod()
	if P.line then
		P.line.Text = ("LEVEL  %d  (%d%% XP)     CASH  C$ %s\nRODS  %d     FISH  %d     XP/H  %s"):format(L, pct * 100, commas(cash()), rodCount(), S.catches, short(gained / hours))
		if P.activity then P.activity.Text = "●  " .. (Config.SpearHunter and "SPEAR HUNT" or (S.fly and "FLYING" or (S.paused and "PAUSED" or (S.running and "RUNNING" or "STOPPED")))) .. "  •  " .. S.status end
		if P.detail then
			local bait = stat("bait")
			P.detail.Text = ("Current rod: %s  •  Bait: %s\nLast catch: %s  •  Next rod: %s"):format(held and held.Name or (stat("rod") or "-"), (bait and bait ~= "None") and bait or "none", S.lastFish, S.nextBuy and S.nextBuy.name or "-")
		end
		if P.foot then P.foot.Text = ("SESSION  %dh %02dm  •  NEW RODS  %d  •  STATUS  %s"):format((os.clock()-S.startT)//3600, ((os.clock()-S.startT)%3600)//60, S.bought, S.status) end
		return
	end
	-- short rows: the game's stat labels are TextScaled, so long text shrinks
	local gold, dim = "#ffe597", "#a8a8a8"
	local rows = {
		("Level <font color='%s'>%d</font> <font color='%s'>· %s XP/h</font>"):format(gold, L, dim, short(gained / hours)),
		("C$ <font color='%s'>%s</font> <font color='%s'>· +%s/h</font>"):format(gold, short(cash()), dim, short(earned / hours)),
		("Rods <font color='%s'>%d</font> <font color='%s'>· +%d new</font>"):format(gold, rodCount(), dim, S.bought),
		("Fish <font color='%s'>%d</font> <font color='%s'>· %.1f/min</font>"):format(gold, S.catches, dim, S.catches / (hours * 60)),
		S.nextBuy and ("Next <font color='%s'>%s</font>"):format(gold, S.nextBuy.name) or "Next <font color='#a8a8a8'>-</font>",
	}
	for i, row in ipairs(P.rows) do row.Text = rows[i] or "" end
	if P.activity then P.activity.Text = S.status end
	if P.detail then
		local bait = stat("bait")
		local totems = Config.UseTotems and ("  ·  sundials: %d (used %d)"):format(countItem("Sundial Totem"), S.totemsUsed or 0) or ""
		P.detail.Text = ("%s  ·  bait: %s%s  ·  last catch: %s"):format(held and held.Name or (stat("rod") or "-"),
			(bait and bait ~= "None") and bait or "none", totems, S.lastFish)
	end
	if P.foot then
		local up = os.clock() - S.startT
		P.foot.Text = ("running %dh %02dm  ·  stop: getgenv().FischFarm.stop()"):format(up // 3600, (up % 3600) // 60)
	end
	if P.lvlNum then P.lvlNum.Text = tostring(L) end
	if P.fill then P.fill.Size = UDim2.new(pct, 0, 1, 0) end
	if P.pct then P.pct.Text = ("%d%%"):format(pct * 100) end
end

---------------------------------------------------------------- main loop
function S.stop()
	S.running = false
	pcall(function() S.setFly(false) end)
	-- the queued teleport restart checks this file, so a stopped farm stays stopped after a teleport
	if writefile then pcall(writefile, "fisch_farm.stopped", "1") end
	for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
	restorePrompts()
	setStatus("stopped")
	-- Keep the control panel alive after stopping so it can be reopened.
	-- The small RYNO button remains available; reopening shows the stopped status.
	if P and P.minimize then pcall(P.minimize) end
end

local function antiAfk()
	task.spawn(function()
		pcall(setId, 8) -- VirtualUser needs identity 8
		local VU = game:GetService("VirtualUser")
		conn(LP.Idled, function()
			pcall(setId, 8)
			pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end)
			task.wait(1)
			pcall(function() Ev.idleReport:FireServer(false) end) -- what the game sends on the next input
		end)
	end)
end

-- queue the restart now (one payload per teleport; each new run queues the next). Waiting for OnTeleport
-- missed rejoins, so it is armed at boot.
local function armRestart()
	local q = queue_on_teleport or queueonteleport
	if not (q and isfile and Config.ScriptFile and isfile(Config.ScriptFile)) or env.FischQueued == game.JobId then return end
	env.FischQueued = game.JobId
	pcall(q, ("if isfile and isfile(\"fisch_farm.stopped\") then return end if not (getgenv().FischFarm and getgenv().FischFarm.running) then loadstring(readfile(%q))() end"):format(Config.ScriptFile))
end

-- after joining, Fisch waits on its title screen for any key; press one so an unattended rejoin keeps farming
local function passTitleScreen()
	-- Match the working loading-screen handler from the supplied script.
	local t = os.clock()
	while S.running and not LP:GetAttribute("SpawnFinished") and os.clock() - t < 120 do
		-- A queued restart can run before PlayerGui exists.
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		local load = pg and pg:FindFirstChild("loading")
		if load and load.Enabled then
			task.spawn(function()
				pcall(setId, 8)
				local VIM = game:GetService("VirtualInputManager")
				pcall(function()
					VIM:SendKeyEvent(true, Enum.KeyCode.F13, false, game)
					task.wait(0.05)
					VIM:SendKeyEvent(false, Enum.KeyCode.F13, false, game)
				end)
			end)
		end
		task.wait(2)
	end
end

---------------------------------------------------------------- event hunts: fish the zone from your own boat (casts from a boat deck count)
local Hunt = { SHARKS = { ["Great White Shark"] = true, ["Great Hammerhead Shark"] = true, ["Whale Shark"] = true } }
local ZoneMeta = ZoneLib
-- live events as { Name, Position, inst }: zone parts in zones.fishing, plus the map markers
-- (Terrain attachments with a POIHeader) that shark hunts show while their zone part is not streamed in
function Hunt.live()
	local out, seen = {}, {}
	local function add(name, pos, inst)
		local z = ZoneMeta[name]
		if not seen[name] and type(z) == "table" and (z.IsHunt or Hunt.SHARKS[name]) and not guardedZone(pos) and not blocked("hunt:" .. name) then
			seen[name] = true
			out[#out + 1] = { Name = name, Position = pos, inst = inst }
		end
	end
	local f = workspace:FindFirstChild("zones") and workspace.zones:FindFirstChild("fishing")
	for _, p in ipairs(f and f:GetChildren() or {}) do
		if p:IsA("BasePart") then add(p.Name, p.Position, p) end
	end
	for _, a in ipairs(workspace.Terrain:GetChildren()) do
		local h = a:IsA("Attachment") and a:FindFirstChild("POIHeader")
		local t = h and h.Enabled and h:FindFirstChild("title", true)
		if t then add(t.Text, a.WorldPosition, h) end
	end
	return out
end
function Hunt.alive(e)
	return e and e.inst and e.inst.Parent ~= nil and (not e.inst:IsA("BillboardGui") or e.inst.Enabled)
end
-- the live event worth leaving the current spot for (nil = stay)
function Hunt.pick(rod, zoneName)
	if not (Config.HuntEvents and zoneName) then return end -- no spot planned yet = nothing to compare with
	local here = expectedXP(zoneName, rod)
	local best, bx
	for _, p in ipairs(Hunt.live()) do
		local x = expectedXP(p.Name, rod)
		if not (Config.HuntSkip or {})[p.Name] and (Config.HuntAll or x > here * 1.1) and (not bx or x > bx) then best, bx = p, x end
	end
	return best
end
function Hunt.boat()
	local f = workspace:FindFirstChild("active") and workspace.active:FindFirstChild("boats")
	local mine = f and f:FindFirstChild(LP.Name)
	return mine and mine:FindFirstChildWhichIsA("Model")
end
function Hunt.ownBoat()
	local ok, V = pcall(require, RS.shared.modules.vessels)
	if not ok then return end
	local best, speed
	for name, d in V.library do
		if type(d) == "table" and V:Has(LP, name) then
			local sp = tonumber(d.Speed or d.MaxSpeed) or 1
			if not speed or sp > speed then best, speed = name, sp end
		end
	end
	return best
end
-- The standard Rowboat is exposed by this game build as "1Rowboat" in the Shipwright menu.
local TUTORIAL_BOAT = "1Rowboat"
function Hunt.hasTutorialBoat()
	local ok, V = pcall(require, RS.shared.modules.vessels)
	if not ok or type(V) ~= "table" or type(V.Has) ~= "function" then return false end
	local checkOk, owned = pcall(function() return V:Has(LP, TUTORIAL_BOAT) end)
	return checkOk and owned == true
end
function Hunt.cheapestBoat()
	if Hunt.hasTutorialBoat() then return nil, 400 end
	return TUTORIAL_BOAT, 400
end
-- Open the real Shipwright conversation through its Talk ProximityPrompt.
function Hunt.openShipwright()
	local function getShipGui()
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		local hud = pg and pg:FindFirstChild("hud")
		local safe = hud and hud:FindFirstChild("safezone")
		return safe and safe:FindFirstChild("shipwright")
	end

	local function dialogueVisible()
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		if not pg then return false end
		for _, item in ipairs(pg:GetDescendants()) do
			if item:IsA("TextButton") and item.Visible then
				local label = tostring(item.Text or ""):lower()
				if label:find("barcos", 1, true) or label:find("boats", 1, true) or label:find("ships", 1, true) then
					return true
				end
			end
		end
		return false
	end

	local gui = getShipGui()
	if gui and gui.Visible then return gui end

	local world = workspace:FindFirstChild("world")
	local npcs = world and world:FindFirstChild("npcs")
	local npc = npcs and npcs:FindFirstChild("Moosewood Shipwright")
	local prompt = npc and npc:FindFirstChild("dialogprompt", true)
	if not (npc and prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled) then
		log("Shipwright not found or Talk prompt is disabled")
		return nil
	end

	local r = root()
	local npcRoot = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart")
	if not (r and npcRoot) then
		log("missing character root or Shipwright root")
		return nil
	end

	local maxDistance = math.max(6, prompt.MaxActivationDistance - 1)
	if (r.Position - npcRoot.Position).Magnitude > maxDistance then
		if not goTo(CFrame.new(standNear(npcRoot.Position))) then
			log("could not reach Moosewood Shipwright")
			return nil
		end
		task.wait(0.6)
	end

	-- Re-check distance after movement; the prompt can silently ignore E when too far away.
	r = root()
	if not r or (r.Position - npcRoot.Position).Magnitude > prompt.MaxActivationDistance then
		log("too far from Shipwright Talk prompt to interact")
		return nil
	end

	-- Use the confirmed VirtualInputManager E-key sequence first (same as the
	-- successful diagnostic), then fall back to the prompt helper if needed.
	local vim
	pcall(function()
		vim = game:GetService("VirtualInputManager")
	end)
	if vim then
		local hold = math.max(0.2, tonumber(prompt.HoldDuration) or 0)
		local downOk = pcall(function()
			vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
		end)
		task.wait(hold)
		pcall(function()
			vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
		end)
		if downOk then log("sent E-key interaction to Moosewood Shipwright") end
	else
		log("VirtualInputManager unavailable; trying proximity-prompt fallback")
	end

	local openDeadline = os.clock() + 1.5
	while os.clock() < openDeadline do
		if dialogueVisible() or (getShipGui() and getShipGui().Visible) then break end
		task.wait(0.1)
	end

	if not dialogueVisible() and not (getShipGui() and getShipGui().Visible) then
		if type(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, prompt)
			log("tried proximity-prompt fallback for Moosewood Shipwright")
		end
	end

	local dialogueDeadline = os.clock() + 6
	local choseBoats = false
	repeat
		task.wait(0.15)
		gui = getShipGui()
		if gui and gui.Visible then return gui end

		local pg = LP:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, item in ipairs(pg:GetDescendants()) do
				if item:IsA("TextButton") and item.Visible then
					local label = tostring(item.Text or ""):lower()
					if label:find("barcos", 1, true) or label:find("boats", 1, true) or label:find("ships", 1, true) then
						if fireButton(item) then
							choseBoats = true
							log("selected Shipwright dialogue option: view my boats")
							break
						end
					end
				end
			end
		end
	until choseBoats or os.clock() >= dialogueDeadline

	if not choseBoats then
		log("Shipwright Talk dialogue did not open or boats option was not found; check distance and E-key support")
		return nil
	end

	local t = os.clock()
	repeat
		task.wait(0.15)
		gui = getShipGui()
	until (gui and gui.Visible) or os.clock() - t > 7

	if not (gui and gui.Visible) then
		log("selected boats dialogue option but Shipwright list did not appear")
		return nil
	end
	return gui
end
-- Buy the tutorial Rowboat through the Shipwright card and normal purchase prompt.
function Hunt.buyBoat()
	local name, price = Hunt.cheapestBoat()
	if not name or (price and budget() < price) or blocked("buy:boat") then return end
	local list = Hunt.openShipwright()
	local ships = list and list:FindFirstChild("ships")
	local main = ships and ships:FindFirstChild("main")
	local safezone = main and main:FindFirstChild("safezone")
	local search = list and list:FindFirstChild("Search")
	local box = search and search:FindFirstChild("TextBox")
	if box then box.Text = name task.wait(0.4) end
	local entry = safezone and safezone:FindFirstChild(name)
	if not entry then log("Shipwright card not found: " .. name) return end
	putAway()
	local res
	local c = Ev.prompt.OnClientEvent:Connect(function(n, _, t, a4) if n == name then res = { t = t, a4 = a4 } end end)
	fireButton(entry:FindFirstChild("spawn"))
	local t = os.clock()
	while not res and os.clock() - t < 5 do task.wait() end
	c:Disconnect()
	if res then
		for _ = 1, 3 do
			Ev.purchase:FireServer(name, res.t, res.a4, 1)
			task.wait(1.5)
			if Hunt.hasTutorialBoat() then break end
		end
	end
	closePromptUI()
	if not Hunt.hasTutorialBoat() then block("buy:boat", 30) end
end
function Hunt.spawn(forceName)
	if blocked("boatspawn") then return end
	local name = forceName or Hunt.ownBoat()
	if forceName then
		local ok, V = pcall(require, RS.shared.modules.vessels)
		if not ok or type(V) ~= "table" or type(V.Has) ~= "function" then return end
		local checkOk, owned = pcall(function() return V:Has(LP, forceName) end)
		if not checkOk or not owned then return end
	else
		if not name then Hunt.buyBoat() name = Hunt.ownBoat() end
		if not name then return end
	end

	-- Replace any active vessel before selecting the tutorial Rowboat.
	if forceName and Hunt.boat() then
		pcall(function() R("RE/Boats/Despawn"):FireServer() end)
		local despawnAt = os.clock()
		repeat task.wait(0.25) until not Hunt.boat() or os.clock() - despawnAt > 8
		if Hunt.boat() then
			log("Rowboat spawn waiting: previous boat has not despawned")
			return
		end
	end

	local gui = Hunt.openShipwright()
	if not gui then
		log("waiting for Shipwright menu to open")
		return nil
	end
	local ships = gui:FindFirstChild("ships")
	local main = ships and ships:FindFirstChild("main")
	local safezone = main and main:FindFirstChild("safezone")
	local search = gui:FindFirstChild("Search")
	local box = search and search:FindFirstChild("TextBox")
	if box then box.Text = name task.wait(0.5) end
	local entry = safezone and safezone:FindFirstChild(name)
	local button = entry and entry:FindFirstChild("spawn")
	if not (entry and button) then
		log("Shipwright boat card not found: " .. tostring(name))
		return nil
	end
	putAway()
	if not fireButton(button) then
		log("could not activate Shipwright button for " .. name)
		return nil
	end
	local waitUntil = os.clock() + 10
	repeat task.wait(0.2) until Hunt.boat() or os.clock() >= waitUntil
	if Hunt.boat() then
		log(name .. " spawned through Shipwright successfully")
		return Hunt.boat()
	end
	log(name .. " Shipwright button activated but no active boat appeared")
	return nil
end

function Hunt.leave()
	S.hunt = nil
	if Hunt.boat() then pcall(function() R("RE/Boats/Despawn"):FireServer() end) end
	local h = hum()
	if h and h.SeatPart then h.Sit = false end
end
-- one cast inside the event zone; the zone drifts, so the boat follows it every cast
function Hunt.step(rodName)
	local part = S.hunt
	if not Hunt.alive(part) then Hunt.leave() return "done" end
	local zp = workspace.zones.fishing:FindFirstChild(part.Name) -- the real zone part once streamed in (it drifts)
	if zp and zp:IsA("BasePart") then part.Position = zp.Position end
	local boat = Hunt.boat() or Hunt.spawn()
	if not boat then block("hunt:" .. part.Name, 900) Hunt.leave() return "done" end
	local y = boat:GetPivot().Position.Y
	local target = Vector3.new(part.Position.X, y, part.Position.Z)
	if (boat:GetPivot().Position - target).Magnitude > 30 then
		task.spawn(function() pcall(LP.RequestStreamAroundAsync, LP, target, 3) end)
		boat:PivotTo(CFrame.new(target))
		task.wait(0.4)
	end
	local h, r = hum(), root()
	if not (h and r) then return end
	if h.SeatPart then h.Sit = false h:ChangeState(Enum.HumanoidStateType.Jumping) task.wait(0.8) end
	if (r.Position - boat:GetPivot().Position).Magnitude > 14 then char():PivotTo(boat:GetPivot() * CFrame.new(0, 5, 0)) task.wait(0.4) end
	local rod = equipRod(rodName)
	if not rod then return end
	if rodState(rod) ~= 3 then pcall(function() R("RE/FishingRod/Reset"):FireServer() end) task.wait(0.5) return end
	setStatus("event: " .. part.Name)
	local res = castOnce(rod, rod.Name)
	if res == "caught" then S.huntFails = 0 else S.huntFails = (S.huntFails or 0) + 1 end
	if S.huntFails >= 6 then S.huntFails = 0 block("hunt:" .. part.Name, 900) Hunt.leave() return "done" end
end

-- Spear Hunter: target acquisition + approach only. The actual throw/catch trigger is
-- intentionally not simulated until its normal in-game interaction is verified.
local SPEAR_RARITY_WEIGHT = { Secret = 4, Exotic = 3, Mythical = 2, Legendary = 1 }
local function spearTargetPart(model)
	if not model or not model.Parent then return nil end
	local center = model:FindFirstChild("Center Part")
	if center and center:IsA("BasePart") then return center end
	local hitbox = model:FindFirstChild("Hitbox Part")
	if hitbox and hitbox:IsA("BasePart") then return hitbox end
	if model:IsA("BasePart") then return model end
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function findSpearTarget(origin)
	local active = workspace:FindFirstChild("active")
	local fishRoot = active and active:FindFirstChild("roamingFish")
	if not fishRoot then return nil end
	local best, bestScore
	for rarity, weight in pairs(SPEAR_RARITY_WEIGHT) do
		local folder = fishRoot:FindFirstChild(rarity)
		if folder then
			for _, model in ipairs(folder:GetChildren()) do
				local part = spearTargetPart(model)
				if part and part:IsDescendantOf(workspace) then
					local distance = (origin - part.Position).Magnitude
					-- Rare targets receive a modest preference; nearby targets still win when
					-- the distance difference is substantial.
					local score = distance - weight * 18
					if not bestScore or score < bestScore then
						bestScore = score
						best = { model = model, part = part, rarity = rarity, distance = distance, score = score }
					end
				end
			end
		end
	end
	return best
end

local function spearHunterStep()
	local c, r, h = char(), root(), hum()
	if not (c and r and h) then setStatus("spear hunter: waiting for character") return end
	local toolName = Config.SpearName or "Flimsy Spear"
	local backpack = LP:FindFirstChildOfClass("Backpack")
	local tool = c:FindFirstChild(toolName) or (backpack and backpack:FindFirstChild(toolName))
	if not tool then setStatus("spear hunter: missing " .. toolName) task.wait(1) return end
	if tool.Parent ~= c then
		setStatus("spear hunter: equipping " .. toolName)
		pcall(function() h:EquipTool(tool) end)
		task.wait(0.35)
		return
	end
	local target = findSpearTarget(r.Position)
	if not target then
		S.spearTarget = nil
		S.spearLastTarget = "-"
		setStatus("spear hunter: waiting for Secret / Exotic / Mythical / Legendary")
		task.wait(1)
		return
	end
	local model, part = target.model, target.part
	if not (model.Parent and part.Parent) then task.wait(0.1) return end
	local targetId = target.rarity .. ":" .. model.Name
	local changed = S.spearLastTarget ~= targetId
	local tooFar = (r.Position - part.Position).Magnitude > 11
	local refreshDue = os.clock() >= (S.spearMoveAt or 0)
	S.spearTarget = model
	if changed or (tooFar and refreshDue) then
		local destination = part.Position + Vector3.new(0, tonumber(Config.SpearApproachHeight) or 5, 0)
		local look = part.Position
		setStatus(("spear hunter: approaching %s %s (%.0f studs)"):format(target.rarity, model.Name, target.distance))
		local ok = pcall(function() c:PivotTo(CFrame.lookAt(destination, look)) end)
		if ok then
			S.spearLastTarget = targetId
			S.spearMoveAt = os.clock() + (tonumber(Config.SpearRetargetSeconds) or 1.25)
		end
	elseif not tooFar then
		setStatus(("spear hunter: near %s %s — awaiting spear interaction"):format(target.rarity, model.Name))
		S.spearMoveAt = os.clock() + (tonumber(Config.SpearRetargetSeconds) or 1.25)
	end
	task.wait(0.2)
end

local spot, standing, rodName
local fails = 0

-- Read the currently displayed tutorial objective directly from the live UI.
-- This is intentionally checked by the main farm loop as well as the watcher,
-- so fishing is stopped even if the watcher thread is delayed.
local function currentTutorialObjective()
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local hud = pg and pg:FindFirstChild("hud")
	local safe = hud and hud:FindFirstChild("safezone")
	local onboarding = safe and safe:FindFirstChild("Onboarding")
	local steps = onboarding and onboarding:FindFirstChild("Steps", true)
	local taskFrame = steps and steps:FindFirstChild("Task", true)
	local labels = {}
	local header = taskFrame and taskFrame:FindFirstChild("StepHeader", true)
	if header and type(header.Text) == "string" and header.Text ~= "" then
		table.insert(labels, header.Text)
	end
	-- Include the other visible task labels too: some UI versions put the action
	-- in a sibling label while StepHeader only shows the step number/title.
	for _, node in ipairs(taskFrame and taskFrame:GetDescendants() or {}) do
		if (node:IsA("TextLabel") or node:IsA("TextButton")) and type(node.Text) == "string" and node.Text ~= "" then
			table.insert(labels, node.Text)
		end
	end
	return table.concat(labels, " ")
end

local function isTutorialBoatObjective()
	local objective = currentTutorialObjective():lower()
	return objective:find("boat") ~= nil or objective:find("ship") ~= nil
		or objective:find("vessel") ~= nil or objective:find("roslit") ~= nil
end

local function step()
	-- Do not run tutorial, travel, or farming logic until the title/loading screen is gone.
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local load = pg and pg:FindFirstChild("loading")
	if load and load.Enabled and not LP:GetAttribute("SpawnFinished") then
		setStatus("loading in")
		passTitleScreen()
		return
	end
	-- Highest-priority tutorial override: never let the normal farm choose a rod,
	-- travel to Everturn, or cast while the current objective is the boat/Roslit step.
	if isTutorialBoatObjective() then
		S.tutorialBoatActive = true
		if not Hunt.hasTutorialBoat() and not S.tutorialBoatPurchaseStarted then
			S.tutorialBoatPurchaseStarted = true
			task.spawn(function()
				local ok, err = pcall(function() Hunt.buyBoat() end)
				if not ok then log("tutorial boat purchase error: " .. tostring(err)) end
				S.tutorialBoatPurchaseStarted = false
				if Hunt.hasTutorialBoat() then S.tutorialBoatBought = true end
			end)
		end
	end
	if S.tutorialBoatActive then
		setStatus("tutorial boat step: buying boat / travelling to Roslit")
		task.wait(0.5)
		return
	end
	if Config.SpearHunter then spearHunterStep() return end
	if Config.UnlockShadyBazaar and Shady.tick() then return end
	local now = os.clock()
	if now >= (S.nextChores or 0) then
		S.nextChores = now + 25
		pcall(guardPopups)
		pcall(scanShops)
		pcall(syncAutosell)
		if Config.ClaimRewards then pcall(claimJournal) pcall(claimBestiary) pcall(claimChallenges) end
		if Config.DoMastery then pcall(doMastery) end
		if Config.UseBait then pcall(equipBestBait) end
		if Config.UsePotions then pcall(Items.drinkPotions) end
		if now >= (S.nextCraft or 0) then S.nextCraft = now + 120 pcall(Craft.round) end
		local enchRod
		for _, priorityRod in ipairs({ "Fortune Rod", "Great Rod of Oscar" }) do
			if ownsRod(priorityRod) and Config.CleverPriorityRods[priorityRod] and (Repl:TryIndex({ "Rods", priorityRod }) or {}).enchant ~= "Clever" then
				enchRod = priorityRod
				break
			end
		end
		enchRod = enchRod or bestXpRod()
		if Config.AutoEnchant and Ench.night() then pcall(Ench.round, enchRod) end
		if Config.UseTotems then pcall(Totem.tick, enchRod) end
	end
	if Config.Merchant and now >= (S.nextMerchant or 0) then
		S.nextMerchant = now + 1800 -- a dock sweep is ~24 s without fishing; an arrival announcement brings it forward
		pcall(Merch.round)
	end
	if S.sinceSell >= math.max(1, math.floor(tonumber(Config.SellEvery) or 20)) then sellAll() end
	if Config.UseTotems and S.spotZone and now >= (S.nextTotemShop or 0) then -- after the first plan picked a spot
		S.nextTotemShop = now + 15
		pcall(Totem.shopping)
	end
	if Config.BuyBait and S.spotZone and now >= (S.nextBaitShop or 0) then
		S.nextBaitShop = now + 120
		pcall(Items.buyBaitCrates)
		if Config.UseBait then pcall(equipBestBait) end
	end
	if Config.BuyRods and now >= (S.nextShop or 0) then
		S.nextShop = now + 30
		local before = rodCount()
		shopRound()
		if rodCount() ~= before then S.planAt = 0 end
	end
	if now >= (S.planAt or 0) or S.planCycle ~= cycle() then
		S.planAt = now + 90
		S.planCycle = cycle()
		local want = planRod()
		local sp = bestSpotFor(want)
		local bt = not Config.EverturnForestOnly and Best.target() or nil
		-- an island whose stand failed rests for 30 min (else it would re-search there forever)
		if bt and blocked("bestarea:" .. bt.area) then bt = nil end
		S.bestiary = bt
		if bt then sp = Best.AREAS[bt.area] S.planAt = now + 30 end -- unlock a bestiary rod first, re-checked often
		if want ~= rodName or sp ~= spot then
			rodName, spot, standing = want, sp, nil
			S.badStands, fails = 0, 0
		end
		S.spotZone = spot and spot.zone
	end
	if S.tutorialRodName and (S.tutorialFishRemaining or 0) > 0 then
		local tutorialSpot = bestSpotFor(S.tutorialRodName)
		if tutorialSpot then
			if rodName ~= S.tutorialRodName or spot ~= tutorialSpot then standing = nil end
			rodName, spot = S.tutorialRodName, tutorialSpot
			S.spotZone = spot.zone
		end
	end
	-- a live event zone that out-earns the spot (re-checked every 10 s; events drift and end)
	if Config.HuntEvents and not Config.EverturnForestOnly and rodName and now >= (S.huntCheck or 0) then
		S.huntCheck = now + 10
		local p = Hunt.pick(rodName, spot and spot.zone)
		if p and not (S.hunt and S.hunt.Name == p.Name) then S.hunt = p elseif not p and S.hunt then Hunt.leave() standing = nil end
	end
	if S.hunt then
		if Hunt.step(rodName) == "done" then standing = nil end
		return
	end
	if not (rodName and spot) then
		-- this rod has no usable stand anywhere: rest it for 30 min and give its spots a fresh search later
		setStatus("no fishing spot for " .. tostring(rodName) .. ", trying another rod")
		if rodName then
			block("fish:" .. rodName, 1800)
			for _, sp in ipairs(SPOTS) do S.stands[standKey(sp, rodName)] = nil end
		end
		rodName = nil
		task.wait(3)
		S.planAt = 0
		return
	end
	if not standing then
		setStatus("going to " .. spot.zone)
		standing = standFor(spot, rodName)
		if not standing then
			-- standFor stored false for this zone + throw, so the planner now picks the next best spot;
			-- a bestiary island instead rests 30 min and gets a fresh search afterwards
			if S.bestiary then
				block("bestarea:" .. S.bestiary.area, 1800)
				S.stands[standKey(spot, rodName)] = nil
			end
			S.planAt = 0
			spot = nil
			return
		end
	end
	local r, h = root(), hum()
	if not (r and h) then task.wait(1) return end
	if (r.Position - standing.pos).Magnitude > 6 or h:GetState() == Enum.HumanoidStateType.Swimming then
		if not goTo(CFrame.lookAt(standing.pos, standing.pos + dirVec(standing.dir))) then task.wait(2) return end
	end
	local rod = equipRod(rodName)
	if not rod then task.wait(1) return end
	if rodState(rod) ~= 3 then
		-- a cast or reel left over (e.g. after a purchase trip): cancel it, but give a running reel time to land
		S.busySince = S.busySince or now
		local st = rodState(rod)
		if (st >= 4 and st <= 6) or now - S.busySince > 25 then
			pcall(function() R("RE/FishingRod/Reset"):FireServer() end)
			S.busySince = nil
		end
		task.wait(0.3)
		return
	end
	S.busySince = nil
	if not waitGates() then return end
	r = root()
	r.CFrame = CFrame.lookAt(r.Position, r.Position + dirVec(standing.dir)) -- the reel turns you, so face the water every cast
	if S.bestiary then
		setStatus(("unlocking %s: %s bestiary %d%%"):format(S.bestiary.name, S.bestiary.area, Best.pct(S.bestiary.area)))
	else
		setStatus("fishing at " .. spot.zone)
	end
	local key = standKey(spot, rod.Name) -- before the cast: castOnce may re-learn the throw (and so the key)
	local res = castOnce(rod, rod.Name)
	if res == "caught" then
		fails = 0
		S.badStands = 0
		if S.tutorialRodName == rodName and (S.tutorialFishRemaining or 0) > 0 then
			S.tutorialFishRemaining -= 1
			log(("tutorial rod catches remaining: %d"):format(S.tutorialFishRemaining))
			if S.tutorialFishRemaining <= 0 then
				S.tutorialRodDone = true
				S.tutorialRodName = nil
				S.planAt = 0
				log("tutorial rod sequence complete: five catches")
			end
		end
		-- Check the live setting after every landed fish, so SellEvery=1 works immediately.
		if Config.SellAllFish and S.sinceSell >= math.max(1, math.floor(tonumber(Config.SellEvery) or 20)) then
			sellAll()
		end
	elseif res == "badstand" then
		-- re-check the stand twice, then drop it so the planner moves to the next spot
		S.badStands = (S.badStands or 0) + 1
		if S.badStands >= 3 then
			S.stands[key] = false
			if S.bestiary then block("bestarea:" .. S.bestiary.area, 1800) S.stands[key] = nil end
			S.badStands = 0
			S.planAt = 0
		else
			S.stands[key] = nil
		end
		standing = nil
	elseif res == "full" then
		sellAll()
		fails += 1
	else
		fails += 1
	end
	if fails >= 6 then
		-- this stand keeps failing (refused casts, no bites): drop only it and re-plan
		fails = 0
		S.stands[key] = false
		if S.bestiary then block("bestarea:" .. S.bestiary.area, 1800) S.stands[key] = nil end
		S.planAt = 0
		standing = nil
	end
end

task.spawn(function()
	pcall(setId, 2)
	pcall(armRestart)
	setStatus("loading in")
	local okTitle, errTitle = pcall(passTitleScreen)
	if not okTitle then S.lastErr = tostring(errTitle) end
	local t = os.clock()
	while not (char() and root() and statsFolder() and LP:FindFirstChildOfClass("PlayerGui")) and os.clock() - t < 60 do task.wait(0.5) end
	task.wait(1)
	S.startLevel = level()
	pcall(loadShops)
	if Config.AntiAFK then pcall(antiAfk) end
	if Config.LowGraphics then pcall(lowGraphics) end
	-- Complete tutorial tasks normally. When the live task asks to open a crate,
	-- open exactly one from inventory through the game's own Open Crates prompt.
	task.spawn(function()
		local pg = LP:WaitForChild("PlayerGui", 15)
		local hud = pg and pg:WaitForChild("hud", 15)
		local safe = hud and hud:WaitForChild("safezone", 15)
		local onboarding = safe and safe:WaitForChild("Onboarding", 15)
		if not onboarding then log("tutorial UI not found; manual tutorial steps remain available") return end
		local steps = onboarding:FindFirstChild("Steps", true)
		local taskFrame = steps and steps:FindFirstChild("Task", true)
		local header = taskFrame and taskFrame:FindFirstChild("StepHeader", true)
		local lastHandled = nil
		local rodTaskBusy = false
		local boatTaskBusy = false
		local boatBoughtForTutorial = false
		local roslitReachedForTutorial = false
		-- Preserve the exact leveling position before the temporary Roslit tutorial visit.
		local tutorialReturnCFrame = nil
		while S.running and onboarding.Parent do
			local taskName = currentTutorialObjective()
			local lower = taskName:lower()
			-- Tutorial steps 8-9: purchase a boat, spawn it at a dock, then travel to Roslit.
			-- Reuse the game's shipwright purchase and boat spawn flows; retry if cash/UI is not ready.
			local asksForBoat = (lower:find("boat") or lower:find("ship") or lower:find("vessel")) and (lower:find("buy") or lower:find("purchase") or lower:find("own") or lower:find("get") or lower:find("rent"))
			local asksForRoslit = lower:find("roslit") ~= nil
			-- Freeze the fishing loop as soon as step 8 appears; keep it frozen through step 9.
			if taskName ~= "" then
				if roslitReachedForTutorial then
					S.tutorialBoatActive = false
				elseif asksForBoat or asksForRoslit then
					S.tutorialBoatActive = true
				elseif boatBoughtForTutorial then
					S.tutorialBoatActive = false
				end
			end
			if not boatTaskBusy and asksForBoat and not boatBoughtForTutorial then
				boatTaskBusy = true
				task.spawn(function()
					local ok, bought = pcall(function()
						if not Hunt.hasTutorialBoat() then Hunt.buyBoat() end
						return Hunt.hasTutorialBoat()
					end)
					if ok and bought then
						boatBoughtForTutorial = true
						log("tutorial boat step complete: boat purchased; waiting for Roslit travel step")
					else
						log("tutorial boat step waiting: need enough cash for the cheapest boat and the shipwright shop open")
					end
					boatTaskBusy = false
				end)
			elseif not boatTaskBusy and asksForRoslit and not roslitReachedForTutorial then
				boatTaskBusy = true
				task.spawn(function()
					local ok, reachedAndReturned = pcall(function()
						if not Hunt.hasTutorialBoat() then Hunt.buyBoat() end
						if not Hunt.hasTutorialBoat() then return false end
						-- Explicitly equip the purchased Rowboat even if another vessel is currently active.
						local activeBoat = Hunt.boat()
						if not activeBoat or (activeBoat.Name ~= TUTORIAL_BOAT and not activeBoat:FindFirstChild(TUTORIAL_BOAT)) then
							activeBoat = Hunt.spawn(TUTORIAL_BOAT)
						end
						if not activeBoat then return false end
						local destination = ISLAND["Roslit"]
						if not destination then return false end

						-- Save the leveling location once, after the boat is ready. Keep it
						-- across retries so a failed return never replaces it with Roslit.
						if not tutorialReturnCFrame then
							local currentRoot = root()
							if not currentRoot then return false end
							tutorialReturnCFrame = currentRoot.CFrame
							log("saved leveling position for return after Roslit")
						end

						local currentRoot = root()
						if not currentRoot then return false end
						if (currentRoot.Position - destination).Magnitude > 35 then
							if not teleport(CFrame.new(destination)) then log("Roslit teleport failed or was blocked by the safe-zone check") return false end
						end
						task.wait(2) -- allow the tutorial's Roslit proximity check to register
						currentRoot = root()
						if not currentRoot or (currentRoot.Position - destination).Magnitude > 50 then
							return false
						end

						-- The Roslit visit is temporary: return to the exact saved leveling spot.
						local returnTo = tutorialReturnCFrame
						if not returnTo or not teleport(returnTo) then
							log("Roslit reached; retrying teleport back to the saved leveling position")
							return false
						end
						local returnedRoot = root()
						if not returnedRoot or (returnedRoot.Position - returnTo.Position).Magnitude > 30 then
							log("return teleport did not reach the saved leveling position; will retry")
							return false
						end
						tutorialReturnCFrame = nil
						return true
					end)
					if ok and reachedAndReturned then
						roslitReachedForTutorial = true
						S.tutorialBoatActive = false
						S.planAt = 0
						log("tutorial Roslit visit complete; returned to leveling position and resumed farming")
					else
						log("tutorial Roslit trip waiting: boat must be owned, spawnable, and both teleports must succeed")
					end
					boatTaskBusy = false
				end)
			end
			if taskName ~= "" and lower:find("crate") and lastHandled ~= taskName then
				lastHandled = taskName
				local ok, opened = pcall(Items.openTutorialCrate)
				if not ok or not opened then
					log("tutorial crate step is waiting: obtain a Bait Crate, then the script will retry")
					lastHandled = nil
					task.wait(3)
				end
			end
			-- Tutorial rod sequence: buy the least expensive currently purchasable shop rod,
			-- equip it, then let the normal fishing loop land five catches with that rod.
			local asksForRod = lower:find("rod") and (lower:find("buy") or lower:find("purchase") or lower:find("equip"))
			local asksForFish = lower:find("fish") or lower:find("catch")
			if not rodTaskBusy and not S.tutorialRodDone and (asksForRod or (asksForFish and S.tutorialRodName)) then
				rodTaskBusy = true
				task.spawn(function()
					if not S.tutorialRodName then
						local candidates = {}
						for name, data in pairs(RodsLib) do
							if purchasable(data) and shopAt(name) and not ownsRod(name) and not (Config.SkipRods and Config.SkipRods[name]) then
								table.insert(candidates, { name = name, price = data.Price })
							end
						end
						table.sort(candidates, function(a, b) return a.price < b.price end)
						local bought
						for _, candidate in ipairs(candidates) do
							local can = canBuy(candidate.name)
							if can and buyRod(candidate.name) then bought = candidate.name break end
						end
						if bought then
							S.tutorialRodName = bought
							S.tutorialFishRemaining = 5
							S.planAt = 0
							pcall(equipRod, bought)
							log("tutorial rod bought and equipped: " .. bought .. "; fishing five catches")
						else
							log("tutorial rod step waiting: no affordable rod shop found")
						end
					end
					rodTaskBusy = false
				end)
			end
			task.wait(1)
		end
	end)

	local top = Ev:FindFirstChild("anno_top")
	if top then
		pcall(conn, top.OnClientEvent, function(msg)
			local at = type(msg) == "string" and msg:match("travelling merchant has arrived at (.-)!")
			if at then S.merchantAt, S.nextMerchant = at, 0 end
		end)
	end
	local show = R("RE/DailyReward/Show")
	if show then pcall(conn, show.OnClientEvent, function() task.delay(2, claimDaily) end) end
	task.spawn(function()
		pcall(setId, 8) -- the panel lives in CoreGui, which needs identity 8
		while S.running do
			local ok, err = pcall(updateStatus)
			if not ok then S.panelErr = tostring(err) end
			task.wait(1)
		end
	end)
	-- watchdog: a server call that never answers would freeze the loop; restart the farm from its file
	task.spawn(function()
		while S.running do
			task.wait(20)
			if S.running and S.stepT and os.clock() - S.stepT > 240 and isfile and Config.ScriptFile and isfile(Config.ScriptFile) then
				local f = loadstring(readfile(Config.ScriptFile), "=fisch_farm")
				if f then task.spawn(f) end
				return
			end
		end
	end)
	while S.running do
		if S.paused or S.fly then
			task.wait(0.25)
		else
		S.stepT = os.clock()
		local ok, err = pcall(step)
		if not ok then
			S.lastErr = tostring(err)
			log("error:", err)
			task.wait(2)
		end
		task.wait()
		end
	end
end)
if setfpscap then pcall(setfpscap, math.clamp(math.floor(tonumber(Config.FPSCap) or 60), 0, 240)) end
