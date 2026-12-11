--!strict
-- Pure game maths, shared by server (authority) and client (display).
-- No Instances, no services: everything here is testable outside Studio.
--
-- Stacking rule for multipliers:
--   * inside a category, bonuses ADD (pets, artifacts of one kind, upgrades)
--   * categories MULTIPLY each other (rebirth x pets x title x artifacts x ...)
-- One function (Formula.Stats) builds every multiplier so the HUD, the click
-- handler and the combat loop can never disagree.

local Config = require(script.Parent.Config)

local Balance = Config.Balance
local Worlds = Config.Worlds
local Characters = Config.Characters
local Pets = Config.Pets
local Titles = Config.Titles
local Artifacts = Config.Artifacts
local Shop = Config.Shop

local Formula = {}

---------------------------------------------------------------------------
-- Layout (studs). Each world is a lane running along +Z from its origin.
---------------------------------------------------------------------------

Formula.LaneWidth = 44
Formula.WallSpacing = 24
Formula.RoomLength = 36
Formula.BossArenaLength = 60
Formula.FirstWallZ = 24
Formula.HubDepth = 110 -- hub spans Z = -HubDepth .. 0
Formula.HubHalfWidth = 65 -- hub spans X = -65 .. 65
Formula.FloorY = 0

function Formula.WorldOrigin(world: number): Vector3
	local def = Worlds[world]
	return Vector3.new(if def then def.originX else 0, Formula.FloorY, 0)
end

function Formula.IsBoss(wall: number): boolean
	return wall % Balance.BossEvery == 0
end

function Formula.IsRoom(wall: number): boolean
	return wall % Balance.RoomEvery == 0
end

-- Local Z of wall i (1-based) inside a world.
function Formula.WallZ(wall: number): number
	local i = wall - 1
	return Formula.FirstWallZ
		+ i * Formula.WallSpacing
		+ (i // Balance.RoomEvery) * Formula.RoomLength
		+ (wall // Balance.BossEvery) * Formula.BossArenaLength
end

-- Centre Z of the reward room that follows wall i (i must be a room wall).
function Formula.RoomZ(wall: number): number
	return Formula.WallZ(wall) + Formula.WallSpacing / 2 + Formula.RoomLength / 2
end

function Formula.PortalZ(): number
	return Formula.RoomZ(Balance.WallsPerWorld) + Formula.RoomLength / 2 + 10
end

function Formula.LaneEndZ(): number
	return Formula.PortalZ() + 20
end

function Formula.WallPosition(world: number, wall: number): Vector3
	return Formula.WorldOrigin(world) + Vector3.new(0, 0, Formula.WallZ(wall))
end

function Formula.RoomPosition(world: number, wall: number): Vector3
	return Formula.WorldOrigin(world) + Vector3.new(0, 0, Formula.RoomZ(wall))
end

-- Where a run starts: the start line in front of the lane gate.
function Formula.StartPosition(world: number): Vector3
	return Formula.WorldOrigin(world) + Vector3.new(0, 4, -12)
end

function Formula.SpawnPosition(world: number): Vector3
	return Formula.WorldOrigin(world) + Vector3.new(0, 4, -Formula.HubDepth + 20)
end

-- Training pads: a 3 x 3 grid of small squares on the right of the main path
-- (facing the lane, right is -X). Columns step away from the path, rows step
-- toward the lane, so the strongest pad is the far corner nearest the gate.
Formula.DummyGridX = { -24, -40, -56 }
Formula.DummyGridZ = { -72, -56, -40 }
function Formula.DummyPosition(world: number, index: number): Vector3
	local row = (index - 1) // 3 + 1
	local col = (index - 1) % 3 + 1
	return Formula.WorldOrigin(world) + Vector3.new(Formula.DummyGridX[col], 0, Formula.DummyGridZ[row])
end

-- True when (x, z) is on the square pad centred at `at` (a small margin so a
-- player standing on the rim still counts).
function Formula.OnDummyPad(at: Vector3, position: Vector3): boolean
	local half = Balance.DummyHalfSize + 1
	return math.abs(position.X - at.X) <= half and math.abs(position.Z - at.Z) <= half
end

-- Egg stands: one row on a grey terrace left of the main path (+X), facing it.
Formula.EggTerraceX = 38
Formula.EggTerraceZ = -58
Formula.EggSpread = 11
function Formula.EggPosition(world: number, slot: number, count: number): Vector3
	local z = Formula.EggTerraceZ + (slot - (count + 1) / 2) * Formula.EggSpread
	return Formula.WorldOrigin(world) + Vector3.new(Formula.EggTerraceX, 0, z)
end

---------------------------------------------------------------------------
-- Walls, bosses, rewards
---------------------------------------------------------------------------

function Formula.GlobalWall(world: number, wall: number): number
	return (world - 1) * Balance.WallsPerWorld + wall
end

function Formula.WallHP(world: number, wall: number): number
	local g = Formula.GlobalWall(world, wall)
	local hp = Balance.WallBaseHP * Balance.WallGrowth ^ (g - 1)
	if Formula.IsBoss(wall) then
		hp *= Balance.BossHPMultiplier
	end
	return hp
end

-- Value of wall i, before Wins multipliers (unrounded). Walls pay nothing
-- themselves; pads and boss kills are multiples of this.
local function wallWinsRaw(world: number, wall: number): number
	return Balance.WallWinsBase * Balance.WallWinsGrowth ^ (Formula.GlobalWall(world, wall) - 1)
end

-- Base Wins of the reward platform in the room after wall i. Grows with every
-- room, also across worlds; no extra for the room next to a boss.
function Formula.RoomWins(world: number, wall: number): number
	return math.max(1, math.floor(wallWinsRaw(world, wall) * Balance.RoomWinsMultiplier + 0.5))
end

function Formula.BossKillWins(world: number, wall: number): number
	return math.max(1, math.floor(wallWinsRaw(world, wall) * Balance.BossKillMultiplier + 0.5))
end

function Formula.BossIndex(wall: number): number
	return wall // Balance.BossEvery
end

function Formula.BossTelegraph(wall: number): number
	local boss = Formula.BossIndex(wall)
	return math.max(0.6, Balance.BossTelegraph - (boss - 1) * Balance.BossTelegraphShrink)
end

-- Value of the best room the player has reached: used to scale reward Wins.
function Formula.BestRoomWins(data: any): number
	local best = 3
	for world, maxWall in data.MaxWall do
		local room = (maxWall // Balance.RoomEvery) * Balance.RoomEvery
		if room > 0 then
			best = math.max(best, Formula.RoomWins(world, room))
		end
	end
	return math.floor(best)
end

function Formula.TitleRollCost(data: any): number
	return math.max(Balance.TitleRollMinCost, math.floor(Formula.BestRoomWins(data) * Balance.TitleRollRoomShare))
end

---------------------------------------------------------------------------
-- Levels: Aura is experience, Level sets damage and gates rebirth
---------------------------------------------------------------------------

-- Total Aura needed to reach `level` (level 1 needs 0).
function Formula.LevelAura(level: number): number
	if level <= 1 then
		return 0
	end
	local g = Balance.LevelGrowth
	return Balance.LevelBase * (g ^ (level - 1) - 1) / (g - 1)
end

-- Level reached with `aura` (1 or more). Uses the closed form, then steps one
-- level either way so float error can never show the wrong level.
function Formula.Level(aura: number): number
	if aura ~= aura or aura <= 0 then
		return 1
	end
	local g = Balance.LevelGrowth
	local level = math.max(1, 1 + math.floor(math.log(aura * (g - 1) / Balance.LevelBase + 1) / math.log(g)))
	if Formula.LevelAura(level) > aura then
		level -= 1
	elseif Formula.LevelAura(level + 1) <= aura then
		level += 1
	end
	return math.max(1, level)
end

-- (fraction 0..1 towards the next level, Aura into this level, Aura this level needs)
function Formula.LevelProgress(aura: number): (number, number, number)
	local level = Formula.Level(aura)
	local from = Formula.LevelAura(level)
	local span = Formula.LevelAura(level + 1) - from
	local into = math.max(0, aura - from)
	return math.clamp(into / span, 0, 1), into, span
end

-- Base damage of one follower hit at `level`, before damage multipliers.
function Formula.LevelDamage(level: number): number
	local g = Balance.DamageGrowth
	return Balance.DamageBase * (g ^ math.max(1, level) - 1) / (g - 1)
end

---------------------------------------------------------------------------
-- Rebirth
---------------------------------------------------------------------------

-- Level needed for the next rebirth: 10, 20, 30, ...
function Formula.RebirthLevel(rebirths: number): number
	return Balance.RebirthLevelStep * (rebirths + 1)
end

-- Aura needed for the next rebirth (the Aura total of its level).
function Formula.RebirthCost(rebirths: number): number
	return Formula.LevelAura(Formula.RebirthLevel(rebirths))
end

function Formula.CanRebirth(aura: number, rebirths: number): boolean
	return Formula.Level(aura) >= Formula.RebirthLevel(rebirths)
end

function Formula.RebirthMultiplier(rebirths: number): number
	return 1 + rebirths
end

---------------------------------------------------------------------------
-- Upgrades
---------------------------------------------------------------------------

local upgradeById: { [string]: any } = {}
for _, u in Balance.Upgrades do
	upgradeById[u.id] = u
end
Formula.UpgradeById = upgradeById

function Formula.UpgradeCost(id: string, level: number): number
	local u = upgradeById[id]
	return math.floor(u.base * u.growth ^ level)
end

-- Effect of `level` levels of an upgrade, as used by Stats.
function Formula.UpgradeEffect(id: string, level: number): number
	local u = upgradeById[id]
	if u.format == "speed" then
		return (1 - u.perLevel) ^ level -- attack interval factor
	end
	return u.perLevel * level
end

---------------------------------------------------------------------------
-- Characters
---------------------------------------------------------------------------

function Formula.Character(index: number): any
	return Characters[math.clamp(index, 1, #Characters)]
end

---------------------------------------------------------------------------
-- Stats: every multiplier in one place
---------------------------------------------------------------------------

export type Stats = {
	perClick: number, -- Aura per click before dummy / auto modifiers
	auraMultiplier: number, -- everything except the character and dummy
	rebirth: number,
	pets: number,
	title: number,
	artifactAura: number,
	trail: number,
	upgradeAura: number,
	boostAura: number,
	passAura: number,
	wins: number,
	damage: number, -- multiplier on LevelDamage for walls
	bossDamage: number, -- multiplier on LevelDamage for bosses
	attackInterval: number,
	walkSpeed: number,
	eggLuck: number,
	titleLuck: number,
	equipSlots: number,
	storage: number,
}

export type StatsContext = {
	now: number, -- os.time()
	passes: { [string]: boolean },
	world: number?,
}

Formula.MaxLuck = 25

function Formula.ArtifactBonuses(data: any): { [string]: number }
	local sums: { [string]: number } = {}
	for _, id in data.EquippedArtifacts do
		local art = Artifacts.ById[id]
		if art then
			sums[art.kind] = (sums[art.kind] or 0) + art.bonus
		end
	end
	return sums
end

function Formula.PetBonus(data: any): number
	local bonus = 0
	for _, pet in data.Pets do
		if pet.E then
			local def = Pets.PetsById[pet.Id]
			if def then
				bonus += def.aura - 1
			end
		end
	end
	return 1 + bonus
end

function Formula.BoostMultiplier(data: any, kind: string, now: number): number
	local expires = data.Boosts[kind]
	if expires and expires > now then
		return Balance.BoostKinds[kind].multiplier
	end
	return 1
end

function Formula.Stats(data: any, ctx: StatsContext): Stats
	local up = data.Upgrades
	local function level(id: string): number
		return up[id] or 0
	end
	local art = Formula.ArtifactBonuses(data)

	local character = Formula.Character(data.Character)
	local rebirth = Formula.RebirthMultiplier(data.Rebirths)
	local pets = Formula.PetBonus(data)
	local titleDef = Titles.ById[data.Title]
	local title = if titleDef then titleDef.aura else 1
	local artifactAura = 1 + (art.Aura or 0)
	local trail = 1
	for _, t in Balance.Trails do
		if t.id == data.Trail and data.Trails[t.id] then
			trail = 1 + t.aura
		end
	end
	local upgradeAura = 1 + Formula.UpgradeEffect("Aura", level("Aura"))
	local boostAura = Formula.BoostMultiplier(data, "Aura", ctx.now)
	local passAura = (if ctx.passes.DoubleAura then 2 else 1) * (if ctx.passes.VIP then Shop.VIPAura else 1)

	local auraMultiplier = rebirth * pets * title * artifactAura * trail * upgradeAura * boostAura * passAura

	local damageUp = 1 + Formula.UpgradeEffect("Damage", level("Damage"))
	local damage = damageUp * (1 + (art.WallDamage or 0))
	local bossDamage = damageUp * (1 + (art.BossDamage or 0))

	local interval = Balance.AttackInterval * Formula.UpgradeEffect("AttackSpeed", level("AttackSpeed"))
	interval /= 1 + (art.AttackSpeed or 0)
	if ctx.passes.FastAttack then
		interval /= 1 + Shop.FastAttackSpeed
	end
	interval = math.max(Balance.MinAttackInterval, interval)

	local luckBoost = Formula.BoostMultiplier(data, "Luck", ctx.now)
	local worldDef = Worlds[ctx.world or data.World]
	local worldLuck = if worldDef then worldDef.titleLuck else 1
	local eggLuck = math.min(Formula.MaxLuck, (1 + Formula.UpgradeEffect("EggLuck", level("EggLuck")) + (art.EggLuck or 0)) * luckBoost)
	local titleLuck = math.min(
		Formula.MaxLuck,
		(1 + Formula.UpgradeEffect("TitleLuck", level("TitleLuck")) + (art.TitleLuck or 0)) * luckBoost * worldLuck
	)

	local wins = (1 + Formula.UpgradeEffect("Wins", level("Wins")) + (art.Wins or 0)) * Formula.BoostMultiplier(data, "Wins", ctx.now)

	return {
		perClick = character.auraPerClick * auraMultiplier,
		auraMultiplier = auraMultiplier,
		rebirth = rebirth,
		pets = pets,
		title = title,
		artifactAura = artifactAura,
		trail = trail,
		upgradeAura = upgradeAura,
		boostAura = boostAura,
		passAura = passAura,
		wins = wins,
		damage = damage,
		bossDamage = bossDamage,
		attackInterval = interval,
		walkSpeed = Balance.BaseWalkSpeed + Formula.UpgradeEffect("WalkSpeed", level("WalkSpeed")),
		eggLuck = eggLuck,
		titleLuck = titleLuck,
		equipSlots = Pets.BaseEquipSlots + (if ctx.passes.ExtraPets then Pets.EquipSlotsPass else 0),
		storage = math.min(Pets.MaxStorage, Pets.BaseStorage + Formula.UpgradeEffect("PetStorage", level("PetStorage"))),
	}
end

---------------------------------------------------------------------------
-- Daily rewards
---------------------------------------------------------------------------

function Formula.DayIndex(unix: number): number
	return (unix - Config.Rewards.DailyResetOffsetSeconds) // 86400
end

-- (canClaim, dayNumber 1..7) for a saved daily state { Streak, LastDay }.
-- Missing a day restarts at Day 1; after Day 7 the cycle starts again.
function Formula.DailyStatus(daily: { Streak: number, LastDay: number }, today: number): (boolean, number)
	if daily.LastDay >= today then
		return false, ((daily.Streak - 1) % 7) + 1
	end
	if daily.LastDay == today - 1 then
		return true, (daily.Streak % 7) + 1
	end
	return true, 1
end

---------------------------------------------------------------------------
-- Dummies
---------------------------------------------------------------------------

function Formula.Dummies(world: number): { any }
	return Balance.Dummies[world] or {}
end

---------------------------------------------------------------------------
-- Odds tables (fed to LihFolk Odds.Flatten on both sides)
---------------------------------------------------------------------------

export type Tier = { name: string, weight: number, lucky: boolean?, items: { { id: string, weight: number, once: boolean? } } }

local rarityLucky: { [string]: boolean } = {}
for _, r in Config.Rarities.List do
	rarityLucky[r.name] = r.lucky
end

-- One tier per egg entry so each pet keeps its own exact chance.
function Formula.EggTiers(eggId: string): { Tier }
	local egg = Pets.EggsById[eggId] or Pets.PaidEggsById[eggId]
	local tiers: { Tier } = {}
	for _, entry in egg.contents do
		local pet = Pets.PetsById[entry.pet]
		table.insert(tiers, {
			name = pet.rarity,
			weight = entry.chance,
			lucky = rarityLucky[pet.rarity],
			items = { { id = pet.id, weight = 1 } },
		})
	end
	return tiers
end

-- Titles: every title is its own tier with weight 1/oneIn; the first
-- (most common) title takes whatever probability is left so base odds add to 1.
function Formula.TitleTiers(): { Tier }
	local tiers: { Tier } = {}
	local rest = 0
	for i, t in Titles.List do
		if i > 1 then
			rest += 1 / t.oneIn
		end
	end
	for i, t in Titles.List do
		local weight = if i == 1 then 1 - rest else 1 / t.oneIn
		table.insert(tiers, {
			name = t.rarity,
			weight = weight,
			lucky = rarityLucky[t.rarity],
			items = { { id = t.id, weight = 1 } },
		})
	end
	return tiers
end

return Formula
