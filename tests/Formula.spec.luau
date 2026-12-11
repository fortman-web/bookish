-- Pure tests for the shared maths and config. Run outside Studio:
--   tools/run_pure.sh tests/Formula.spec.luau
-- Exits with an error on the first failed check.

local Config = require(__node("Game.Config"))
local Formula = require(__node("Game.Formula"))
local Format = require(__node("Game.Format"))
local Odds = require(__node("LihFolk.Odds"))

local Balance = Config.Balance
local passed, failed = 0, 0

local function check(name, cond, detail)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL  " .. name .. (if detail then "  (" .. tostring(detail) .. ")" else ""))
	end
end

-- Format -----------------------------------------------------------------
check("format 0", Format.Number(0) == "0", Format.Number(0))
check("format 999", Format.Number(999) == "999", Format.Number(999))
check("format 1000", Format.Number(1000) == "1K", Format.Number(1000))
check("format 999999 rounds up", Format.Number(999999) == "1M", Format.Number(999999))
check("format 1.5e6", Format.Number(1.5e6) == "1.5M", Format.Number(1.5e6))
check("format 12345", Format.Number(12345) == "12.3K", Format.Number(12345))
check("format 1e15", Format.Number(1e15) == "1Qa", Format.Number(1e15))
check("format huge", string.find(Format.Number(1e80), "e") ~= nil, Format.Number(1e80))
check("format nan", Format.Number(0 / 0) == "0")
check("format 1.5", Format.Number(1.5) == "1.5", Format.Number(1.5))
check("oneIn commas", Format.OneIn(1000000) == "1 in 1,000,000", Format.OneIn(1000000))
check("time", Format.Time(125) == "2m 05s", Format.Time(125))

-- Layout -----------------------------------------------------------------
local lastZ = -math.huge
local layoutOk = true
for wall = 1, Balance.WallsPerWorld do
	local z = Formula.WallZ(wall)
	if z - lastZ < Formula.WallSpacing - 1e-6 then
		layoutOk = false
	end
	if Formula.IsRoom(wall) and wall < Balance.WallsPerWorld then
		-- room must sit between this wall and the next
		local room = Formula.RoomZ(wall)
		if not (room > z and room < Formula.WallZ(wall + 1)) then
			layoutOk = false
		end
	end
	lastZ = z
end
check("walls strictly ordered and spaced", layoutOk)
check("boss arena adds space", Formula.WallZ(Balance.BossEvery) - Formula.WallZ(Balance.BossEvery - 1) >= Formula.WallSpacing + Formula.BossArenaLength)
check("portal after last room", Formula.PortalZ() > Formula.RoomZ(Balance.WallsPerWorld))
check("lane under part limits per segment", Formula.LaneEndZ() > 0)

-- Hub pieces must not overlap (dummy pads vs egg stands vs spawn).
for w = 1, #Config.Worlds do
	local eggs = {}
	for _, e in Config.Pets.Eggs do
		if e.world == w then
			table.insert(eggs, e)
		end
	end
	for i in Formula.Dummies(w) do
		local d = Formula.DummyPosition(w, i)
		for slot = 1, #eggs do
			local e = Formula.EggPosition(w, slot, #eggs)
			local dist = math.sqrt((d.X - e.X) ^ 2 + (d.Z - e.Z) ^ 2)
			check(("world %d dummy %d clear of egg %d"):format(w, i, slot), dist > Balance.DummyHalfSize * 1.5 + 6, dist)
			check(("world %d egg %d left of the path"):format(w, slot), e.X - Formula.WorldOrigin(w).X > 20)
		end
		local x = d.X - Formula.WorldOrigin(w).X
		check(("world %d dummy %d right of the path"):format(w, i), x + Balance.DummyHalfSize < -13, x)
		check(("world %d dummy %d inside hub"):format(w, i), math.abs(x) + Balance.DummyHalfSize + 1 < Formula.HubHalfWidth)
		check(("world %d dummy %d detects its own pad"):format(w, i), Formula.OnDummyPad(d, d + Vector3.new(Balance.DummyHalfSize, 3, -Balance.DummyHalfSize)))
		for j in Formula.Dummies(w) do
			if j ~= i then
				check(("world %d dummy %d pad apart from %d"):format(w, i, j), not Formula.OnDummyPad(d, Formula.DummyPosition(w, j)))
			end
		end
	end
end

-- Walls, rewards ---------------------------------------------------------
local hpOk, roomOk = true, true
local lastRoom = 0
for world = 1, #Config.Worlds do
	for wall = 2, Balance.WallsPerWorld do
		if not Formula.IsBoss(wall) and not Formula.IsBoss(wall - 1) then
			if Formula.WallHP(world, wall) <= Formula.WallHP(world, wall - 1) then
				hpOk = false
			end
		end
	end
	-- Every reward room pays more than the one before it, across worlds too.
	for wall = Balance.RoomEvery, Balance.WallsPerWorld, Balance.RoomEvery do
		local wins = Formula.RoomWins(world, wall)
		if wins <= lastRoom then
			roomOk = false
		end
		lastRoom = wins
	end
end
check("wall HP grows", hpOk)
check("each room pays more than the last", roomOk)
check("100 walls, boss every 10, pad every 2", Balance.WallsPerWorld == 100 and Formula.IsBoss(10) and not Formula.IsBoss(9) and Formula.IsRoom(2) and not Formula.IsRoom(3))
check("world 2 wall 1 > world 1 wall 99", Formula.WallHP(2, 1) > Formula.WallHP(1, 99))
check("boss much stronger", Formula.WallHP(1, 10) > 5 * Formula.WallHP(1, 9))
check("boss kill pays more than its room", Formula.BossKillWins(1, 10) > Formula.RoomWins(1, 10))
check("values finite at the end", Formula.WallHP(#Config.Worlds, Balance.WallsPerWorld) < 1e300)

-- Rebirth ----------------------------------------------------------------
check("rebirth multiplier table", Formula.RebirthMultiplier(0) == 1 and Formula.RebirthMultiplier(5) == 6)
check("rebirth cost grows", Formula.RebirthCost(10) > Formula.RebirthCost(9))
check("rebirth needs level 10, 20, 30", Formula.RebirthLevel(0) == 10 and Formula.RebirthLevel(1) == 20 and Formula.RebirthLevel(2) == 30)

-- Levels -----------------------------------------------------------------
check("no Aura is level 1", Formula.Level(0) == 1 and Formula.Level(-5) == 1 and Formula.Level(0 / 0) == 1)
check("level 1 needs 0 Aura, level 2 needs LevelBase", Formula.LevelAura(1) == 0 and math.abs(Formula.LevelAura(2) - Balance.LevelBase) < 1e-9)
local levelOk, stepOk, lastStep = true, true, 0
for level = 1, 3000 do
	local need = Formula.LevelAura(level)
	if Formula.Level(need) ~= level or (level > 1 and Formula.Level(need * (1 - 1e-12)) ~= level - 1) then
		levelOk = false
	end
	local step = Formula.LevelAura(level + 1) - need
	if step <= lastStep then
		stepOk = false
	end
	lastStep = step
end
check("Level and LevelAura agree at every boundary (1..3000)", levelOk)
check("each level needs more Aura than the last", stepOk)
check("level finite at max Aura", Formula.Level(Balance.MaxValue) > 3000 and Formula.Level(Balance.MaxValue) < 1e6)
check("damage grows with level", Formula.LevelDamage(2) > Formula.LevelDamage(1) and Formula.LevelDamage(1) > 0)
check("level 1 breaks wall 1 in a few hits", math.ceil(Formula.WallHP(1, 1) / Formula.LevelDamage(1)) <= 3)
check("CanRebirth at exactly the level", Formula.CanRebirth(Formula.LevelAura(10), 0) and not Formula.CanRebirth(Formula.LevelAura(10) - 1, 0))
local f, into, span = Formula.LevelProgress(Formula.LevelAura(5) + 1)
check("level progress", f > 0 and f < 1 and math.abs(into - 1) < 1e-6 and span > 0)

-- Stats ------------------------------------------------------------------
local data = {
	Aura = 0, Wins = 0, Rebirths = 2, Character = 3, World = 1, MaxWorld = 1, MaxWall = { 40 },
	Pets = { a = { Id = "EmberKit", E = true }, b = { Id = "EmberKit", E = true }, c = { Id = "SpiritFox", E = false } },
	Titles = { Ronin = 1 }, Title = "Ronin", Artifacts = { BanditCharm = 1 }, EquippedArtifacts = { "BanditCharm" },
	Trails = {}, Trail = "", Upgrades = { Aura = 10 }, Boosts = { Aura = 200 },
}
local s = Formula.Stats(data, { now = 100, passes = {} })
check("pets add (two x1.5 = x2)", math.abs(s.pets - 2) < 1e-9, s.pets)
check("rebirth x3", s.rebirth == 3)
local roninAura = Config.Titles.ById.Ronin.aura
check("title bonus from config", math.abs(s.title - roninAura) < 1e-9, s.title)
check("artifact +150%", math.abs(s.artifactAura - 2.5) < 1e-9)
check("aura upgrade +100%", math.abs(s.upgradeAura - 2) < 1e-9)
check("boost active", s.boostAura == 2)
local expected = 6 * 3 * 2 * roninAura * 2.5 * 2 * 2
check("per click multiplies categories", math.abs(s.perClick - expected) < 1e-6, s.perClick .. " vs " .. expected)
local s2 = Formula.Stats(data, { now = 300, passes = { DoubleAura = true, ExtraPets = true } })
check("boost expired", s2.boostAura == 1)
check("pass doubles", s2.passAura == 2)
check("extra slots", s2.equipSlots == Config.Pets.BaseEquipSlots + Config.Pets.EquipSlotsPass)
check("attack interval floor", s.attackInterval >= Balance.MinAttackInterval)

-- Odds -------------------------------------------------------------------
for _, egg in Config.Pets.Eggs do
	for _, luck in { 1, 3, Formula.MaxLuck } do
		local finals = Odds.Flatten(Formula.EggTiers(egg.id), { luck = luck })
		local sum = 0
		for _, f in finals do
			sum += f.p
		end
		check(("egg %s odds sum to 1 at luck %s"):format(egg.id, luck), math.abs(sum - 1) < 1e-9, sum)
	end
	local base = Odds.Flatten(Formula.EggTiers(egg.id), { luck = 1 })
	for i, entry in egg.contents do
		check(("egg %s %s base chance"):format(egg.id, entry.pet), math.abs(base[i].p * 100 - entry.chance) < 1e-9)
	end
end
local titleFinals = Odds.Flatten(Formula.TitleTiers(), { luck = 1 })
local tsum = 0
for i, f in titleFinals do
	tsum += f.p
	if i > 1 then
		check("title " .. f.id .. " base 1/oneIn", math.abs(f.p - 1 / Config.Titles.ById[f.id].oneIn) < 1e-12)
	end
end
check("title odds sum to 1", math.abs(tsum - 1) < 1e-9, tsum)
local lucky = Odds.Flatten(Formula.TitleTiers(), { luck = 10 })
check("luck raises the secret title", lucky[#lucky].p > titleFinals[#titleFinals].p)

-- Daily ------------------------------------------------------------------
check("first claim day 1", select(2, Formula.DailyStatus({ Streak = 0, LastDay = -1 }, 100)) == 1)
local can, day = Formula.DailyStatus({ Streak = 3, LastDay = 99 }, 100)
check("streak continues", can and day == 4)
can, day = Formula.DailyStatus({ Streak = 3, LastDay = 97 }, 100)
check("missed day resets", can and day == 1)
can, day = Formula.DailyStatus({ Streak = 7, LastDay = 99 }, 100)
check("after day 7 wraps to day 1", can and day == 1)
can = Formula.DailyStatus({ Streak = 2, LastDay = 100 }, 100)
check("no double claim", not can)

-- Config sanity -------------------------------------------------------------
for i = 2, #Config.Characters do
	local a, b = Config.Characters[i - 1], Config.Characters[i]
	check("character " .. b.id .. " stronger", b.auraPerClick > a.auraPerClick)
	check("character " .. b.id .. " pricier", b.price > a.price)
end
for w, list in Balance.Dummies do
	for i = 2, #list do
		check(("world %d dummy %d stronger and later"):format(w, i), list[i].multiplier > list[i - 1].multiplier and list[i].rebirths > list[i - 1].rebirths)
	end
end
for _, art in Config.Artifacts.List do
	check("artifact " .. art.id .. " kind known", Config.Artifacts.KindLabel[art.kind] ~= nil)
end

print(("%d passed, %d failed"):format(passed, failed))
if failed > 0 then
	error("tests failed")
end
