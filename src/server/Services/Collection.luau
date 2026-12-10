--!strict
-- Pets (eggs, equip, delete), Titles (rolls, auto roll, equip), Artifacts
-- and Trails (equip). All rolls happen here, from the same odds tables the
-- client displays (Formula.EggTiers / Formula.TitleTiers + LihFolk Odds,
-- with the luck value from Formula.Stats).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Odds = require(Shared:WaitForChild("Odds"))
local Signal = require(Shared:WaitForChild("Signal"))
local Server = ServerScriptService:WaitForChild("Server")
local GameData = require(Server.Services.GameData)
local Notify = require(Server.Services.Notify)

local PetsConfig = Config.Pets
local Titles = Config.Titles
local Artifacts = Config.Artifacts
local Balance = Config.Balance
local Rarities = Config.Rarities
local T = Net.T

local Collection = {}
Collection.Hatched = Signal.new() -- (player, eggId, petIds)
Collection.TitleRolled = Signal.new() -- (player, titleId)

local rng = Random.new()
local MAX_HATCH = 3

local eggTiers: { [string]: any } = {}
local titleTiers = Formula.TitleTiers() :: any
local trailById: { [string]: any } = {}

local function petCount(data: { [string]: any }): number
	local n = 0
	for _ in data.Pets do
		n += 1
	end
	return n
end

local function equippedCount(data: { [string]: any }): number
	local n = 0
	for _, pet in data.Pets do
		if pet.E then
			n += 1
		end
	end
	return n
end

local function rarityRank(name: string): number
	local r = Rarities.ByName[name]
	return if r then r.rank else 0
end

---------------------------------------------------------------------------
-- Pets
---------------------------------------------------------------------------

local function nearEgg(player: Player, egg: any): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return false
	end
	local worldEggs = {}
	for _, e in PetsConfig.Eggs do
		if e.world == egg.world then
			table.insert(worldEggs, e.id)
		end
	end
	local slot = table.find(worldEggs, egg.id) or 1
	local at = Formula.EggPosition(egg.world, slot, #worldEggs)
	local dx, dz = root.Position.X - at.X, root.Position.Z - at.Z
	return dx * dx + dz * dz <= PetsConfig.HatchRange * PetsConfig.HatchRange
end

function Collection.Hatch(player: Player, eggId: string, count: number): Net.Result
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	if not data or not stats then
		return Net.fail("NotReady")
	end
	local egg = PetsConfig.EggsById[eggId]
	if egg.world > data.MaxWorld then
		return Net.fail("WorldLocked")
	end
	if not nearEgg(player, egg) then
		return Net.fail("TooFar")
	end
	if petCount(data) + count > stats.storage then
		return Net.fail("StorageFull", { storage = stats.storage })
	end
	if not GameData.SpendWins(data, egg.price * count) then
		return Net.fail("NotEnoughWins")
	end
	local finals = Odds.Flatten(eggTiers[eggId], { luck = stats.eggLuck })
	local results = {}
	local slots = stats.equipSlots
	for _ = 1, count do
		local pick = Odds.Pick(finals, rng)
		local uid = HttpService:GenerateGUID(false)
		local def = PetsConfig.PetsById[pick.id]
		-- Auto-equip into a free slot so new players feel the boost right away.
		local equip = equippedCount(data) < slots
		data.Pets[uid] = { Id = pick.id, E = equip }
		data.PetsSeen[pick.id] = true
		table.insert(results, { uid = uid, id = pick.id })
		if rarityRank(def.rarity) >= 6 then
			Notify.Announce(`{player.DisplayName} hatched a {def.rarity} {def.name}!`, Rarities.ByName[def.rarity].color)
		end
	end
	data.Hatches += count
	GameData.Changed(player, true)
	local ids = {}
	for _, r in results do
		table.insert(ids, r.id)
	end
	Collection.Hatched:Fire(player, eggId, ids)
	return Net.ok({ pets = results })
end

function Collection.EquipPet(player: Player, uid: string, equip: boolean): Net.Result
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	if not data or not stats then
		return Net.fail("NotReady")
	end
	local pet = data.Pets[uid]
	if not pet then
		return Net.fail("NotFound")
	end
	if equip and not pet.E and equippedCount(data) >= stats.equipSlots then
		return Net.fail("SlotsFull", { slots = stats.equipSlots })
	end
	pet.E = equip
	GameData.Changed(player, true)
	return Net.ok()
end

function Collection.EquipBest(player: Player): Net.Result
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	if not data or not stats then
		return Net.fail("NotReady")
	end
	local list = {}
	for uid, pet in data.Pets do
		pet.E = false
		table.insert(list, { uid = uid, aura = PetsConfig.PetsById[pet.Id].aura })
	end
	table.sort(list, function(a, b)
		if a.aura == b.aura then
			return a.uid < b.uid
		end
		return a.aura > b.aura
	end)
	for i = 1, math.min(stats.equipSlots, #list) do
		data.Pets[list[i].uid].E = true
	end
	GameData.Changed(player, true)
	return Net.ok()
end

function Collection.DeletePets(player: Player, uids: { string }): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local removed = 0
	for _, uid in uids do
		local pet = data.Pets[uid]
		if pet and not pet.E then
			data.Pets[uid] = nil
			removed += 1
		end
	end
	GameData.Changed(player, true)
	return Net.ok({ removed = removed })
end

---------------------------------------------------------------------------
-- Titles
---------------------------------------------------------------------------

function Collection.RollTitle(player: Player): Net.Result
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	if not data or not stats then
		return Net.fail("NotReady")
	end
	local usedFree = false
	if data.FreeRolls > 0 then
		data.FreeRolls -= 1
		usedFree = true
	else
		local cost = Formula.TitleRollCost(data)
		if not GameData.SpendWins(data, cost) then
			return Net.fail("NotEnoughWins", { cost = cost })
		end
	end
	local pick
	if Balance.TutorialEnabled and data.TutorialStep == 4 then
		-- Tutorial roll: always the starter title (see Titles.Starter).
		pick = { id = Titles.Starter.id }
	else
		local finals = Odds.Flatten(titleTiers, { luck = stats.titleLuck })
		pick = Odds.Pick(finals, rng)
	end
	local def = Titles.ById[pick.id]
	data.Titles[pick.id] = (data.Titles[pick.id] or 0) + 1
	data.TitleRolls += 1
	local equipped = false
	local current = Titles.ById[data.Title]
	if data.Settings.AutoEquipTitles and (not current or def.aura > current.aura) then
		data.Title = pick.id
		equipped = true
	end
	local rank = rarityRank(def.rarity)
	if rank >= 5 and def.oneIn > 0 then
		Notify.Announce(`{player.DisplayName} rolled the {def.rarity} title "{def.name}" ({Format.OneIn(def.oneIn)})!`, Rarities.ByName[def.rarity].color)
	end
	-- Lists changed only when something new appeared or the title changed.
	GameData.Changed(player, equipped or data.Titles[pick.id] == 1 or usedFree)
	Collection.TitleRolled:Fire(player, pick.id)
	return Net.ok({ title = pick.id, equipped = equipped, free = usedFree, freeLeft = data.FreeRolls })
end

function Collection.EquipTitle(player: Player, id: string): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	if id ~= "" and not data.Titles[id] then
		return Net.fail("NotOwned")
	end
	data.Title = id
	GameData.Changed(player, true)
	return Net.ok()
end

-- Player preferences saved with their data. Only these keys, only booleans.
local SETTING_KEYS = {
	AutoEquipTitles = true,
	Sfx = true,
	Music = true,
	ReducedMotion = true,
	LargeUI = true,
	HideOthers = true,
}

function Collection.SetSetting(player: Player, key: string, value: boolean): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	data.Settings[key] = value
	GameData.Changed(player, true)
	return Net.ok()
end

function Collection.SetAutoEquipTitles(player: Player, on: boolean): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	data.Settings.AutoEquipTitles = on
	GameData.Changed(player, true)
	return Net.ok()
end

---------------------------------------------------------------------------
-- Artifacts and Trails
---------------------------------------------------------------------------

function Collection.EquipArtifact(player: Player, id: string, equip: boolean): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	if not data.Artifacts[id] then
		return Net.fail("NotOwned")
	end
	local index = table.find(data.EquippedArtifacts, id)
	if equip then
		if index then
			return Net.ok()
		end
		if #data.EquippedArtifacts >= Artifacts.EquipSlots then
			return Net.fail("SlotsFull", { slots = Artifacts.EquipSlots })
		end
		table.insert(data.EquippedArtifacts, id)
	elseif index then
		table.remove(data.EquippedArtifacts, index)
	end
	GameData.Changed(player, true)
	return Net.ok()
end

function Collection.EquipTrail(player: Player, id: string): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	if id ~= "" and not data.Trails[id] then
		return Net.fail("NotOwned")
	end
	data.Trail = id
	GameData.Changed(player, true)
	Collection.ApplyTrail(player)
	return Net.ok()
end

-- Trail visual: a server Trail object on the character (cheap, replicates).
function Collection.ApplyTrail(player: Player)
	local data = GameData.Get(player)
	local character = player.Character
	if not data or not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = root:FindFirstChild("AuraTrail")
	if old then
		old:Destroy()
	end
	local def = trailById[data.Trail]
	if not def then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "AuraTrail"
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.2, 0.4)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.2, 0.4)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(def.colors[1], def.colors[2])
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Parent = folder
	-- Keep attachments with the folder for cleanup.
	a0.Name = "AuraTrailA0"
	a1.Name = "AuraTrailA1"
	folder.Destroying:Connect(function()
		a0:Destroy()
		a1:Destroy()
	end)
	folder.Parent = root
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------

function Collection.Init()
	for _, egg in PetsConfig.Eggs do
		local tiers = Formula.EggTiers(egg.id)
		Odds.Validate(`egg {egg.id}`, tiers :: any)
		eggTiers[egg.id] = tiers
	end
	Odds.Validate("titles", titleTiers :: any)
	for _, t in Balance.Trails do
		trailById[t.id] = t
	end

	Net.Handle("Hatch", {
		rate = { burst = 4, perSecond = 3 },
		args = { T.key(PetsConfig.EggsById), T.integer(1, MAX_HATCH) },
		handler = Collection.Hatch,
	})
	Net.Handle("EquipPet", {
		rate = { burst = 10, perSecond = 6 },
		args = { T.guid, T.boolean },
		handler = Collection.EquipPet,
	})
	Net.Handle("EquipBestPets", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = Collection.EquipBest,
	})
	Net.Handle("DeletePets", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.array(T.guid, 100) },
		handler = Collection.DeletePets,
	})
	Net.Handle("RollTitle", {
		-- Auto Roll sends one request per Titles.AutoRollInterval.
		rate = { burst = 4, perSecond = math.ceil(1 / Titles.AutoRollInterval) + 1 },
		args = {},
		handler = Collection.RollTitle,
	})
	Net.Handle("EquipTitle", {
		rate = { burst = 5, perSecond = 3 },
		args = { T.string(32, "^[%w]*$") },
		handler = Collection.EquipTitle,
	})
	Net.Handle("SetSetting", {
		rate = { burst = 8, perSecond = 2 },
		args = { T.key(SETTING_KEYS), T.boolean },
		handler = Collection.SetSetting,
	})
	Net.Handle("SetAutoEquipTitles", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.boolean },
		handler = Collection.SetAutoEquipTitles,
	})
	Net.Handle("EquipArtifact", {
		rate = { burst = 6, perSecond = 3 },
		args = { T.key(Artifacts.ById), T.boolean },
		handler = Collection.EquipArtifact,
	})
	Net.Handle("EquipTrail", {
		rate = { burst = 4, perSecond = 2 },
		args = { T.string(32, "^[%w]*$") },
		handler = Collection.EquipTrail,
	})

	GameData.Ready:Connect(function(player: Player)
		Collection.ApplyTrail(player)
		player.CharacterAdded:Connect(function(character: Model)
			character:WaitForChild("HumanoidRootPart", 10)
			Collection.ApplyTrail(player)
		end)
	end)

end

return Collection
