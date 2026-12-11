--!strict
-- The player's game state (one PlayerData slice called "Game") plus the
-- helpers every other service uses to read and change it.
--
-- Rules for every service:
--   * validate, then change `data` synchronously (no yield between check and write)
--   * call GameData.Changed(player, full) after a change:
--       full = false  only numbers changed (Aura, Wins...): attributes update
--       full = true   lists changed (pets, titles, ...): a fresh snapshot is pushed
--   * Aura and Wins only change through AddAura / AddWins / Spend, which
--     clamp, refuse NaN/inf and keep lifetime totals
--
-- Replication: numbers go out as Player attributes (cheap, every click);
-- the full snapshot goes out through the "State" push, throttled.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Signal = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Signal"))
local PlayerData = require(ServerScriptService:WaitForChild("Server"):WaitForChild("LihFolk"):WaitForChild("PlayerData"))

local Balance = Config.Balance

local GameData = {}

GameData.Ready = Signal.new() -- (player, data): profile loaded, attributes set
GameData.StatsChanged = Signal.new() -- (player, stats)

local statsCache: { [Player]: Formula.Stats } = {}
local snapshotDue: { [Player]: boolean } = {}
local passOwnership: { [Player]: { [string]: boolean } } = {}
local statePush: Net.Push? = nil
local leaderstatsOf: { [Player]: { Level: IntValue, Aura: StringValue, Wins: StringValue, Rebirths: IntValue } } = {}

local SNAPSHOT_INTERVAL = 0.25

---------------------------------------------------------------------------
-- Schema
---------------------------------------------------------------------------

function GameData.MakeDefault(): { [string]: any }
	return {
		Aura = 0,
		Wins = 0,
		Rebirths = 0,
		TotalAura = 0,
		TotalWins = 0,
		TotalClicks = 0,
		BossKills = 0,
		Hatches = 0,
		TitleRolls = 0,
		FreeRolls = 0,
		Character = 1, -- index of the best owned character (all before it are owned)
		World = 1, -- world the player is in
		MaxWorld = 1, -- highest unlocked world
		MaxWall = { 0 }, -- furthest wall broken, per world (array, one entry per unlocked world)
		Pets = {}, -- uid -> { Id = petId, E = equipped }
		Titles = {}, -- titleId -> count
		Title = "", -- equipped title id
		Artifacts = {}, -- artifactId -> count
		EquippedArtifacts = {}, -- array of artifact ids
		Trails = {}, -- trailId -> true
		Trail = "", -- equipped trail id
		Upgrades = {}, -- upgradeId -> level
		Boosts = {}, -- kind -> unix expiry
		Daily = { Streak = 0, LastDay = -1 },
		Settings = { AutoEquipTitles = true },
		PetsSeen = {}, -- petId -> true: every pet ever hatched (egg previews)
		TutorialStep = 1, -- see Balance.TutorialDone; 1 for new players
		RedeemedCodes = {}, -- CODE -> true (Config.Codes)
	}
end

---------------------------------------------------------------------------
-- Access
---------------------------------------------------------------------------

function GameData.Get(player: Player): { [string]: any }?
	local profile = PlayerData.Get(player)
	if not profile then
		return nil
	end
	return profile.Data.Game
end

function GameData.Profile(player: Player): PlayerData.Profile?
	return PlayerData.Get(player)
end

function GameData.SetPassOwnership(player: Player, passes: { [string]: boolean })
	passOwnership[player] = passes
	statsCache[player] = nil
end

function GameData.Passes(player: Player): { [string]: boolean }
	return passOwnership[player] or {}
end

function GameData.Stats(player: Player): Formula.Stats?
	local cached = statsCache[player]
	if cached then
		return cached
	end
	local data = GameData.Get(player)
	if not data then
		return nil
	end
	local stats = Formula.Stats(data, { now = os.time(), passes = GameData.Passes(player) })
	statsCache[player] = stats
	return stats
end

---------------------------------------------------------------------------
-- Numbers
---------------------------------------------------------------------------

local function clamp(n: number): number
	if n ~= n then
		return 0
	end
	return math.clamp(n, 0, Balance.MaxValue)
end
GameData.Clamp = clamp

local function setAttributes(player: Player, data: { [string]: any })
	local stats = GameData.Stats(player)
	player:SetAttribute("Aura", data.Aura)
	player:SetAttribute("Level", Formula.Level(data.Aura))
	player:SetAttribute("Wins", data.Wins)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("World", data.World)
	player:SetAttribute("MaxWorld", data.MaxWorld)
	player:SetAttribute("MaxWall", data.MaxWall[data.World] or 0)
	player:SetAttribute("Character", Formula.Character(data.Character).id)
	local title = Config.Titles.ById[data.Title]
	player:SetAttribute("Title", if title then title.name else "")
	player:SetAttribute("TitleRarity", if title then title.rarity else "")
	player:SetAttribute("Trail", data.Trail)
	player:SetAttribute("TutorialStep", if Config.Balance.TutorialEnabled then data.TutorialStep else Config.Balance.TutorialDone)
	if stats then
		player:SetAttribute("PerClick", stats.perClick)
	end
	local equipped = {}
	for _, pet in data.Pets do
		if pet.E then
			table.insert(equipped, pet.Id)
		end
	end
	table.sort(equipped)
	player:SetAttribute("Pets", table.concat(equipped, ","))

	local stat = leaderstatsOf[player]
	if stat then
		stat.Level.Value = Formula.Level(data.Aura)
		stat.Aura.Value = Format.Number(data.Aura)
		stat.Wins.Value = Format.Number(data.Wins)
		stat.Rebirths.Value = data.Rebirths
	end
end

-- Call after any change. full = true when lists changed (sends a snapshot).
function GameData.Changed(player: Player, full: boolean?)
	local profile = PlayerData.Get(player)
	if not profile then
		return
	end
	PlayerData.MarkDirty(profile)
	local data = profile.Data.Game
	if full then
		statsCache[player] = nil
		snapshotDue[player] = true
		local stats = GameData.Stats(player)
		if stats then
			GameData.StatsChanged:Fire(player, stats)
		end
	end
	-- Numbers: cheap attribute writes (only changed values replicate).
	local level = Formula.Level(data.Aura)
	player:SetAttribute("Aura", data.Aura)
	player:SetAttribute("Level", level)
	player:SetAttribute("Wins", data.Wins)
	if full then
		setAttributes(player, data)
	else
		local stat = leaderstatsOf[player]
		if stat then
			stat.Level.Value = level
			stat.Aura.Value = Format.Number(data.Aura)
			stat.Wins.Value = Format.Number(data.Wins)
		end
	end
end

-- Invalidates cached stats (boost expired, pass bought) and pushes them.
function GameData.Refresh(player: Player)
	GameData.Changed(player, true)
end

function GameData.AddAura(player: Player, data: { [string]: any }, amount: number)
	if amount ~= amount or amount <= 0 then
		return
	end
	data.Aura = clamp(data.Aura + amount)
	data.TotalAura = clamp(data.TotalAura + amount)
end

function GameData.AddWins(player: Player, data: { [string]: any }, amount: number)
	if amount ~= amount or amount <= 0 then
		return
	end
	amount = math.floor(amount)
	data.Wins = clamp(data.Wins + amount)
	data.TotalWins = clamp(data.TotalWins + amount)
end

-- Spends Wins if affordable. Returns false (nothing changed) otherwise.
function GameData.SpendWins(data: { [string]: any }, amount: number): boolean
	if amount ~= amount or amount < 0 or data.Wins < amount then
		return false
	end
	data.Wins = clamp(data.Wins - amount)
	return true
end

-- Adds a timed boost; same kind stacks by extending (capped).
function GameData.AddBoost(data: { [string]: any }, kind: string, seconds: number)
	assert(Balance.BoostKinds[kind], `unknown boost {kind}`)
	local now = os.time()
	local current = data.Boosts[kind]
	local start = if current and current > now then current else now
	data.Boosts[kind] = math.min(start + seconds, now + Balance.MaxBoostSeconds)
end

---------------------------------------------------------------------------
-- Snapshot (full state for menus)
---------------------------------------------------------------------------

function GameData.Snapshot(player: Player): { [string]: any }?
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	if not data or not stats then
		return nil
	end
	return {
		data = data, -- remote serialisation copies it; the client never writes back
		stats = stats,
		passes = GameData.Passes(player),
		serverTime = os.time(),
	}
end

function GameData.PushNow(player: Player)
	local snap = GameData.Snapshot(player)
	if snap and statePush then
		statePush:Fire(player, snap)
	end
end

---------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------

local function makeLeaderstats(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local level = Instance.new("IntValue")
	level.Name = "Level"
	level.Value = 1
	level.Parent = folder
	local aura = Instance.new("StringValue")
	aura.Name = "Aura"
	aura.Parent = folder
	local wins = Instance.new("StringValue")
	wins.Name = "Wins"
	wins.Parent = folder
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = folder
	folder.Parent = player
	leaderstatsOf[player] = { Level = level, Aura = aura, Wins = wins, Rebirths = rebirths }
end

-- Repairs values a bad write or old version could leave behind.
local function sanitize(data: { [string]: any })
	data.World = math.clamp(math.floor(tonumber(data.World) or 1), 1, #Config.Worlds)
	data.MaxWorld = math.clamp(math.floor(tonumber(data.MaxWorld) or 1), 1, #Config.Worlds)
	data.World = math.min(data.World, data.MaxWorld)
	-- Worlds went from 500 walls to 100 (each new wall = five old ones): scale
	-- saved progress once so players keep their place in the world.
	if data.WallLayout ~= 2 then
		for w = 1, data.MaxWorld do
			data.MaxWall[w] = (tonumber(data.MaxWall[w]) or 0) // 5
		end
		data.WallLayout = 2
	end
	for w = 1, data.MaxWorld do
		data.MaxWall[w] = math.clamp(tonumber(data.MaxWall[w]) or 0, 0, Balance.WallsPerWorld)
	end
	data.Character = math.clamp(math.floor(tonumber(data.Character) or 1), 1, #Config.Characters)
	for _, key in { "Aura", "Wins", "TotalAura", "TotalWins" } do
		data[key] = clamp(tonumber(data[key]) or 0)
	end
	-- Drop unknown ids left by removed content.
	for uid, pet in data.Pets do
		if type(pet) ~= "table" or not Config.Pets.PetsById[pet.Id] then
			data.Pets[uid] = nil
		end
	end
	local arts = {}
	for _, id in data.EquippedArtifacts do
		if Config.Artifacts.ById[id] and data.Artifacts[id] and #arts < Config.Artifacts.EquipSlots and not table.find(arts, id) then
			table.insert(arts, id)
		end
	end
	data.EquippedArtifacts = arts
	-- Pets already owned count as seen. Players who already played skip the tutorial.
	for _, pet in data.Pets do
		data.PetsSeen[pet.Id] = true
	end
	if data.TutorialStep < Config.Balance.TutorialDone and (data.Rebirths > 0 or data.TitleRolls > 0 or data.TotalClicks > 200) then
		data.TutorialStep = Config.Balance.TutorialDone
	end
	if data.Title ~= "" and not (Config.Titles.ById[data.Title] and data.Titles[data.Title]) then
		data.Title = ""
	end
	if data.Trail ~= "" and not data.Trails[data.Trail] then
		data.Trail = ""
	end
end

function GameData.Init()
	PlayerData.RegisterSlice("Game", GameData.MakeDefault)
	statePush = Net.Push("State")

	Net.Handle("GetState", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local snap = GameData.Snapshot(player)
			if not snap then
				return Net.fail("NotReady")
			end
			return Net.ok(snap)
		end,
	})

	PlayerData.Loaded:Connect(function(player: Player, profile: PlayerData.Profile)
		local data = profile.Data.Game
		sanitize(data)
		makeLeaderstats(player)
		setAttributes(player, data)
		player:SetAttribute("DataReady", true)
		GameData.Ready:Fire(player, data)
		GameData.PushNow(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		statsCache[player] = nil
		snapshotDue[player] = nil
		passOwnership[player] = nil
		leaderstatsOf[player] = nil
	end)

	-- Throttled snapshot pushes, and boost expiry refresh.
	task.spawn(function()
		local lastBoostCheck = 0
		while true do
			task.wait(SNAPSHOT_INTERVAL)
			for player in snapshotDue do
				snapshotDue[player] = nil
				GameData.PushNow(player)
			end
			local now = os.time()
			if now ~= lastBoostCheck then
				lastBoostCheck = now
				for _, player in Players:GetPlayers() do
					local data = GameData.Get(player)
					if data then
						for kind, expires in data.Boosts do
							if expires <= now then
								data.Boosts[kind] = nil
								GameData.Refresh(player)
							end
						end
					end
				end
			end
		end
	end)
end

return GameData
