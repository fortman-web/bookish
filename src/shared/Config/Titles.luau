--!strict
-- Titles rolled with Wins. `oneIn` is the base chance (1 in N) before luck.
-- Luck multiplies the chance of every title of Rare or better; the most
-- common title absorbs the difference (see Formula.TitleOdds).
-- Free-currency rolls: not paid random items while Wins are never sold for
-- Robux and no Robux product changes title luck. Odds are shown anyway.

export type Title = {
	id: string,
	name: string,
	rarity: string,
	oneIn: number,
	aura: number, -- multiplier while equipped
}

local titles: { Title } = {
	{ id = "Rookie", name = "Rookie", rarity = "Common", oneIn = 2, aura = 1.05 },
	{ id = "Trainee", name = "Trainee", rarity = "Common", oneIn = 4, aura = 1.1 },
	{ id = "Brawler", name = "Brawler", rarity = "Uncommon", oneIn = 10, aura = 1.15 },
	{ id = "Wanderer", name = "Wanderer", rarity = "Uncommon", oneIn = 30, aura = 1.25 },
	{ id = "Ronin", name = "Ronin", rarity = "Rare", oneIn = 120, aura = 1.35 },
	{ id = "Shinobi", name = "Shinobi", rarity = "Rare", oneIn = 400, aura = 1.45 },
	{ id = "Sage", name = "Sage", rarity = "Epic", oneIn = 1_500, aura = 1.5 },
	{ id = "Shogun", name = "Shogun", rarity = "Epic", oneIn = 9_000, aura = 1.5 },
	{ id = "StormEmperor", name = "Storm Emperor", rarity = "Legendary", oneIn = 25_000, aura = 3 },
	{ id = "Celestial", name = "Celestial", rarity = "Legendary", oneIn = 75_000, aura = 8 },
	{ id = "Godspeed", name = "Godspeed", rarity = "Mythical", oneIn = 200_000, aura = 30 },
	{ id = "EclipseLord", name = "Eclipse Lord", rarity = "Mythical", oneIn = 500_000, aura = 150 },
	{ id = "Awakened", name = "The Awakened", rarity = "Secret", oneIn = 1_000_000, aura = 1000 },
}

local byId: { [string]: Title } = {}
for _, t in titles do
	byId[t.id] = t
end

return table.freeze({
	List = titles,
	ById = byId,
	-- Auto Roll: one roll per this many seconds (server rate limit allows a bit more).
	AutoRollInterval = 0.35,
	-- Auto-equip a rolled title when it is better than the equipped one.
	AutoEquipBetter = true,
})
