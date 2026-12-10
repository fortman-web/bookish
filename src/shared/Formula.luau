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
Formula.WallSpacing = 16
Formula.RoomLength = 48
Formula.BossArenaLength = 60
Formula.FirstWallZ = 24
Formula.HubDepth = 170 -- hub spans Z = -HubDepth .. 0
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

-- Centre Z of the checkpoint room that follows wall i (i must be a room wall).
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

-- Where a player stands when starting a run from checkpoint `wall` (0 = hub start line).
function Formula.CheckpointPosition(world: number, wall: number): Vector3
	if wall <= 0 then
		return Formula.WorldOrigin(world) + Vector3.new(0, 4, -12)
	end
	-- Past the reward platform (RoomZ - 3 .. RoomZ + 11), a few steps before the next wall.
	return Formula.RoomPosition(world, wall) + Vector3.new(0, 4, 17)
end

function Formula.SpawnPosition(world: number): Vector3
	return Formula.WorldOrigin(world) + Vector3.new(0, 4, -Formula.HubDepth + 20)
end

-- Training dummies line both sides of the hub, strongest closest to the lane.
function Formula.DummyPosition(world: number, index: number): Vector3
	local side = if index % 2 == 1 then -1 else 1
	local row = (index - 1) // 2
	return Formula.WorldOrigin(world) + Vector3.new(side * 48, 0, -140 + row * 28)
end

-- Egg stands across the back of the hub.
function Formula.EggPosition(world: number, slot: number, count: number): Vector3
	local spread = 14
	local x = (slot - (count + 1) / 2) * spread
	return Formula.WorldOrigin(world) + Vector3.new(x, 0, -128)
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

-- Base Wins of the room after wall i (before Wins multipliers).
function Formula.RoomWins(world: number, wall: number): number
	local k = Formula.GlobalWall(world, wall) // Balance.RoomEvery
	local wins = Balance.RoomWinsBase * Balance.RoomWinsGrowth ^ (k - 1)
	if Formula.IsBoss(wall) then
		wins *= Balance.BossRoomMultiplier
	end
	return math.floor(wins + 0.5)
end

function Formula.BossKillWins(world: number, wall: number): number
	local k = Formula.GlobalWall(world, wall) // Balance.RoomEvery
	return math.floor(Balance.RoomWinsBase * Balance.RoomWinsGrowth ^ (k - 1) * Balance.BossKillMultiplier + 0.5)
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
			local k = Formula.GlobalWall(world, room) // Balance.RoomEvery
			best = math.max(best, Balance.RoomWinsBase * Balance.RoomWinsGrowth ^ (k - 1))
		end
	end
	return math.floor(best)
end

function Formula.TitleRollCost(data: any): number
	return math.max(Balance.TitleRollMinCost, math.floor(Formula.BestRoomWins(data) * Balance.TitleRollRoomShare))
end

---------------------------------------------------------------------------
-- Rebirth
---------------------------------------------------------------------------

function Formula.RebirthCost(rebirths: number): number
	return Balance.RebirthBase * Balance.RebirthGrowth ^ rebirths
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
	damage: number,
	bossDamage: number,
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
	local damage = Balance.DamageFromAura * damageUp * (1 + (art.WallDamage or 0))
	local bossDamage = Balance.DamageFromAura * damageUp * (1 + (art.BossDamage or 0))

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
