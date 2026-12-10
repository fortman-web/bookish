--!strict
-- Every number that sets the pace of the game. Tune here, then run
-- `tools/simulate.luau` (see README) to see how long each world takes.
--
-- Global wall index g = (world - 1) * WallsPerWorld + wall, so strength and
-- rewards keep growing across worlds.

local Balance = {}

-- Walls -------------------------------------------------------------------
Balance.WallsPerWorld = 500
Balance.RoomEvery = 10 -- a checkpoint room after every 10th wall
Balance.BossEvery = 50 -- every 50th wall is a boss
Balance.WallBaseHP = 10
Balance.WallGrowth = 1.0604 -- HP x1.0604 per wall (about x1.8 per room)

-- Boss HP = HP of that wall x BossHPMultiplier.
Balance.BossHPMultiplier = 40
Balance.BossTimeLimit = 60 -- seconds to defeat a boss before it resets
Balance.BossAttackInterval = 3.2 -- seconds between boss slams
Balance.BossTelegraph = 1.1 -- seconds of warning before a slam lands
Balance.BossSlamRadius = 11
Balance.BossSlamDamage = 35 -- player health per slam (max health 100)
Balance.BossTelegraphShrink = 0.06 -- later bosses warn slightly less (per boss), floor 0.6 s

-- Combat ------------------------------------------------------------------
Balance.AttackInterval = 0.9 -- seconds between follower attacks, before upgrades
Balance.MinAttackInterval = 0.15
Balance.AttackRange = 13 -- studs between the player and the wall face
-- Damage per follower hit = current Aura x DamageFromAura x damage multipliers.
Balance.DamageFromAura = 1

-- Wins --------------------------------------------------------------------
-- Room k (after wall 10k, global) pays RoomWinsBase x RoomWinsGrowth^(k-1).
Balance.RoomWinsBase = 3
Balance.RoomWinsGrowth = 1.32
Balance.BossRoomMultiplier = 3 -- the room after a boss pays x3
Balance.BossKillMultiplier = 9 -- defeating a boss pays x9 the room reward (3 x the boss room)

-- Clicking ----------------------------------------------------------------
Balance.MaxClicksPerSecond = 12 -- server accepts at most this many manual clicks per second
-- Aura only comes from clicks: manual clicks or an active Auto Clicker. There
-- is no passive Aura income.
Balance.FreeAutoClicksPerSecond = 5 -- free Auto Clicker (group members)
Balance.OPAutoClicksPerSecond = 15 -- OP Auto Clicker game pass: 3x the free one

-- Rebirth -----------------------------------------------------------------
-- Aura needed for the next rebirth = RebirthBase x RebirthGrowth^rebirths.
-- Rebirth resets Aura only. Multiplier = 1 + rebirths (x1, x2, x3, ...).
Balance.RebirthBase = 2_000
Balance.RebirthGrowth = 1.38

-- Training dummies (per world, 9 each) ------------------------------------
export type Dummy = { rebirths: number, multiplier: number }
Balance.DummyRadius = 11
Balance.Dummies = {
	[1] = {
		{ rebirths = 0, multiplier = 2 }, { rebirths = 1, multiplier = 4 }, { rebirths = 2, multiplier = 6 },
		{ rebirths = 5, multiplier = 10 }, { rebirths = 10, multiplier = 20 }, { rebirths = 15, multiplier = 30 },
		{ rebirths = 25, multiplier = 50 }, { rebirths = 35, multiplier = 75 }, { rebirths = 50, multiplier = 100 },
	},
	[2] = {
		{ rebirths = 55, multiplier = 150 }, { rebirths = 62, multiplier = 200 }, { rebirths = 70, multiplier = 300 },
		{ rebirths = 80, multiplier = 400 }, { rebirths = 90, multiplier = 550 }, { rebirths = 100, multiplier = 700 },
		{ rebirths = 112, multiplier = 900 }, { rebirths = 125, multiplier = 1200 }, { rebirths = 140, multiplier = 1600 },
	},
	[3] = {
		{ rebirths = 150, multiplier = 2500 }, { rebirths = 160, multiplier = 3500 }, { rebirths = 172, multiplier = 5000 },
		{ rebirths = 185, multiplier = 7000 }, { rebirths = 200, multiplier = 10000 }, { rebirths = 215, multiplier = 14000 },
		{ rebirths = 230, multiplier = 20000 }, { rebirths = 250, multiplier = 28000 }, { rebirths = 275, multiplier = 40000 },
	},
} :: { [number]: { Dummy } }

-- Trails: beat a world's final boss (wall 500) without taking a hit -------
export type Trail = { id: string, name: string, world: number, aura: number, colors: { Color3 } }
Balance.Trails = {
	{ id = "SakuraTrail", name = "Sakura Petal Trail", world = 1, aura = 1.0, colors = { Color3.fromRGB(255, 180, 210), Color3.fromRGB(255, 255, 255) } },
	{ id = "ThunderTrail", name = "Thunderclap Trail", world = 2, aura = 5.0, colors = { Color3.fromRGB(255, 240, 90), Color3.fromRGB(120, 200, 255) } },
	{ id = "VoidTrail", name = "Void Rift Trail", world = 3, aura = 25.0, colors = { Color3.fromRGB(170, 90, 255), Color3.fromRGB(60, 255, 220) } },
} :: { Trail }

-- Upgrades (bought with Wins) ----------------------------------------------
-- cost(level) = base x growth^level, level = levels already owned.
export type Upgrade = {
	id: string,
	name: string,
	description: string,
	maxLevel: number,
	base: number,
	growth: number,
	perLevel: number, -- meaning depends on id (see Formula.UpgradeEffect)
	format: string, -- "percent" | "flat" | "speed"
}
Balance.Upgrades = {
	{ id = "Aura", name = "Aura Multiplier", description = "More Aura from every click.", maxLevel = 100, base = 40, growth = 1.4, perLevel = 0.1, format = "percent" },
	{ id = "Wins", name = "Wins Multiplier", description = "More Wins from rooms and bosses.", maxLevel = 100, base = 80, growth = 1.42, perLevel = 0.1, format = "percent" },
	{ id = "Damage", name = "Damage", description = "Your characters hit walls and bosses harder.", maxLevel = 100, base = 60, growth = 1.4, perLevel = 0.15, format = "percent" },
	{ id = "AttackSpeed", name = "Attack Speed", description = "Your characters attack faster.", maxLevel = 30, base = 150, growth = 1.9, perLevel = 0.03, format = "speed" },
	{ id = "WalkSpeed", name = "Walk Speed", description = "Run faster.", maxLevel = 24, base = 25, growth = 1.9, perLevel = 1, format = "flat" },
	{ id = "EggLuck", name = "Egg Luck", description = "Better chance of rare pets.", maxLevel = 40, base = 300, growth = 1.75, perLevel = 0.05, format = "percent" },
	{ id = "TitleLuck", name = "Title Luck", description = "Better chance of rare titles.", maxLevel = 40, base = 300, growth = 1.75, perLevel = 0.05, format = "percent" },
	{ id = "PetStorage", name = "Pet Storage", description = "Hold more pets.", maxLevel = 34, base = 200, growth = 1.85, perLevel = 10, format = "flat" },
} :: { Upgrade }

Balance.BaseWalkSpeed = 18
Balance.MaxValue = 1e300 -- clamp for every currency before saving

-- Title rolls -----------------------------------------------------------------
-- A roll costs a share of the best room reward the player has reached, so
-- rolling stays a real choice at every stage (never below TitleRollMinCost).
Balance.TitleRollMinCost = 10
Balance.TitleRollRoomShare = 0.02 -- 50 rolls per claim of your best room

-- Boosts --------------------------------------------------------------------
-- Timed boosts run in real time (offline too). Same kind stacks by extending.
Balance.BoostKinds = {
	Aura = { name = "2x Aura", multiplier = 2 },
	Wins = { name = "2x Wins", multiplier = 2 },
	Luck = { name = "2x Luck", multiplier = 2 }, -- egg and title luck; never sold for Robux
}
Balance.MaxBoostSeconds = 6 * 3600

-- Tutorial ------------------------------------------------------------------------
-- Steps: 1 click for Aura, 2 break a wall, 3 open Titles, 4 roll (free, gives
-- Titles.Starter, a 1-in-1,000 title), 5 done.
-- Off for now: no hints, no tutorial roll. Set true to bring it back (the
-- data field, server service and client hints are all kept).
Balance.TutorialEnabled = false
Balance.TutorialClicks = 15 -- clicks to finish step 1
Balance.TutorialDone = 5

-- Group perk ------------------------------------------------------------------
-- The free Auto Clicker unlocks for members of this Roblox group (community).
-- 0 = not set: allowed in Studio only, refused in live servers.
Balance.GroupId = 0

return Balance
