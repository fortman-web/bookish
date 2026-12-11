-- Balance simulator: plays a "steady active player" through the game using
-- the real Formula and Config, and prints when they reach each milestone.
-- Run: tools/run_pure.sh tools/simulate.luau
--
-- Player model (deliberately plain, not optimal):
--   * clicks CLICKS_PER_SECOND on the best unlocked dummy
--   * every DECIDE seconds: does one run from the start line, breaking
--     walls until a wall would take longer than WALL_SECONDS
--     (or a boss longer than its time limit) or the run passes RUN_SECONDS,
--     claims the last reward room reached, then rebirths if affordable
--   * spends Wins: next character first, then eggs, title rolls, upgrades
-- Results are a pacing guide, not a promise: real players are slower at
-- first and much faster once they learn the loop.

local Config = require(__node("Game.Config"))
local Formula = require(__node("Game.Formula"))
local Format = require(__node("Game.Format"))
local Odds = require(__node("LihFolk.Odds"))

local Balance = Config.Balance
local CLICKS_PER_SECOND = 7
local DECIDE = 30
local RUN_SECONDS = 240
local WALL_SECONDS = 45
local LIMIT_HOURS = 30
local rng = Random.new(7)

local data = {
	Aura = 0, Wins = 0, Rebirths = 0, Character = 1, World = 1, MaxWorld = 1,
	MaxWall = { 0 }, Pets = {}, Title = "", Titles = {}, EquippedArtifacts = {},
	Artifacts = {}, Trails = {}, Trail = "", Upgrades = {}, Boosts = {},
}
local ctx = { now = 0, passes = {} }
local t = 0
local log = {}
local function note(text)
	table.insert(log, string.format("%6.2fh  %s", t / 3600, text))
end

local function stats()
	ctx.world = data.World
	return Formula.Stats(data, ctx)
end

local function bestDummy()
	local best = 1
	for _, d in Formula.Dummies(data.World) do
		if data.Rebirths >= d.rebirths then
			best = math.max(best, d.multiplier)
		end
	end
	-- dummies of earlier worlds are still reachable
	for w = 1, data.World - 1 do
		for _, d in Formula.Dummies(w) do
			if data.Rebirths >= d.rebirths then
				best = math.max(best, d.multiplier)
			end
		end
	end
	return best
end

local petCount = 0
local function addPet(id)
	petCount += 1
	data.Pets["p" .. petCount] = { Id = id, E = false }
	-- keep the best `equipSlots` equipped, drop the rest (auto-delete weak pets)
	local list = {}
	for uid, p in data.Pets do
		table.insert(list, { uid = uid, aura = Config.Pets.PetsById[p.Id].aura })
	end
	table.sort(list, function(a, b) return a.aura > b.aura end)
	local slots = Config.Pets.BaseEquipSlots
	for i, entry in list do
		if i <= slots then
			data.Pets[entry.uid].E = true
		else
			data.Pets[entry.uid] = nil
		end
	end
end

local function spend()
	local s = stats()
	-- 1. next character
	while true do
		local nextIndex = data.Character + 1
		local c = Config.Characters[nextIndex]
		if not c or c.world > data.MaxWorld or data.Wins < c.price then
			break
		end
		data.Wins -= c.price
		data.Character = nextIndex
		note(("bought character %d %s (x%s/click)"):format(nextIndex, c.name, Format.Number(c.auraPerClick)))
	end
	-- 2. eggs: hatch the best egg we can buy 5 of, spending up to 40% of Wins
	local budget = data.Wins * 0.4
	for i = #Config.Pets.Eggs, 1, -1 do
		local egg = Config.Pets.Eggs[i]
		if egg.world <= data.MaxWorld and budget >= egg.price * 5 then
			local finals = Odds.Flatten(Formula.EggTiers(egg.id), { luck = s.eggLuck })
			local n = math.min(50, math.floor(budget / egg.price))
			for _ = 1, n do
				addPet(Odds.Pick(finals, rng).id)
			end
			data.Wins -= n * egg.price
			break
		end
	end
	-- 3. titles: up to 25% of Wins
	local cost = Formula.TitleRollCost(data)
	local rolls = math.min(400, math.floor(data.Wins * 0.25 / cost))
	if rolls > 0 then
		local finals = Odds.Flatten(Formula.TitleTiers(), { luck = s.titleLuck })
		for _ = 1, rolls do
			local id = Odds.Pick(finals, rng).id
			local cur = Config.Titles.ById[data.Title]
			if not cur or Config.Titles.ById[id].aura > cur.aura then
				data.Title = id
				if Config.Titles.ById[id].oneIn >= 25000 then note("title " .. id) end
			end
		end
		data.Wins -= rolls * cost
	end
	-- 4. upgrades: cheapest first, rest of the Wins
	local bought = true
	while bought do
		bought = false
		local cheapest, price = nil, math.huge
		for _, u in Balance.Upgrades do
			local lvl = data.Upgrades[u.id] or 0
			if lvl < u.maxLevel then
				local p = Formula.UpgradeCost(u.id, lvl)
				if p < price then
					cheapest, price = u.id, p
				end
			end
		end
		if cheapest and price <= data.Wins then
			data.Wins -= price
			data.Upgrades[cheapest] = (data.Upgrades[cheapest] or 0) + 1
			bought = true
		end
	end
end

local function equipArtifacts()
	local list = {}
	for id in data.Artifacts do
		local a = Config.Artifacts.ById[id]
		if a.kind == "Aura" or a.kind == "WallDamage" or a.kind == "Wins" then
			table.insert(list, a)
		end
	end
	table.sort(list, function(a, b) return a.bonus > b.bonus end)
	data.EquippedArtifacts = {}
	for i = 1, math.min(3, #list) do
		table.insert(data.EquippedArtifacts, list[i].id)
	end
end

local function doRun()
	local s = stats()
	local world = data.World
	local maxWall = data.MaxWall[world]
	local wall = 0
	local spent = (Formula.WallZ(1) + 12) / s.walkSpeed
	while wall < Balance.WallsPerWorld do
		local nextWall = wall + 1
		local hp = Formula.WallHP(world, nextWall)
		local isBoss = Formula.IsBoss(nextWall)
		local dmg = Formula.LevelDamage(Formula.Level(data.Aura)) * (if isBoss then s.bossDamage else s.damage)
		if dmg <= 0 then break end
		local hits = math.ceil(hp / dmg)
		local time = hits * s.attackInterval
		if isBoss and time > Balance.BossTimeLimit then break end
		if not isBoss and time > WALL_SECONDS then break end
		if spent + time > RUN_SECONDS then break end
		local walk = if wall > 0 then (Formula.WallZ(nextWall) - Formula.WallZ(wall)) / s.walkSpeed else 0
		spent += time + walk
		wall = nextWall
		if isBoss then
			data.Wins += Formula.BossKillWins(world, wall) * s.wins
			local art = Config.Artifacts.ByBoss[world .. ":" .. Formula.BossIndex(wall)]
			if art and not data.Artifacts[art.id] and rng:NextNumber() < art.dropChance then
				data.Artifacts[art.id] = 1
				note("artifact " .. art.name)
				equipArtifacts()
			end
		end
	end
	if wall > maxWall then
		data.MaxWall[world] = wall
		if wall // 10 > maxWall // 10 then
			note(("world %d wall %d  (level %d, aura %s, rebirths %d)"):format(world, wall, Formula.Level(data.Aura), Format.Number(data.Aura), data.Rebirths))
		end
	end
	local room = (wall // Balance.RoomEvery) * Balance.RoomEvery
	if room > 0 then
		data.Wins += Formula.RoomWins(world, room) * s.wins
	end
	if wall >= Balance.WallsPerWorld and world < #Config.Worlds then
		data.World = world + 1
		data.MaxWorld = math.max(data.MaxWorld, world + 1)
		data.MaxWall[world + 1] = data.MaxWall[world + 1] or 0
		note(("*** reached WORLD %d"):format(world + 1))
	elseif wall >= Balance.WallsPerWorld then
		return true
	end
	-- run time: no clicking
	t += spent + 5
	return false
end

local done = false
while t < LIMIT_HOURS * 3600 and not done do
	local s = stats()
	local dummy = bestDummy()
	data.Aura += CLICKS_PER_SECOND * dummy * s.perClick * DECIDE
	t += DECIDE
	ctx.now = t
	done = doRun()
	-- rebirth after the run, so the run used the Aura first
	if Formula.CanRebirth(data.Aura, data.Rebirths) then
		data.Aura = 0
		data.Rebirths += 1
		if data.Rebirths % 10 == 0 then
			note(("rebirth %d"):format(data.Rebirths))
		end
	end
	spend()
end

for _, line in log do
	print(line)
end
local s = stats()
print(("END %.2fh world %d wall %d rebirths %d aura %s wins %s perClick %s pets x%s title %s"):format(
	t / 3600, data.World, data.MaxWall[data.World], data.Rebirths, Format.Number(data.Aura), Format.Number(data.Wins),
	Format.Number(s.perClick), Format.Number(s.pets), data.Title))
