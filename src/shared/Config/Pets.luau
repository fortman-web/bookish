--!strict
-- Pets and eggs. Pets give ONLY an Aura multiplier (design rule).
-- Equipped pets stack additively on the bonus part: two x1.5 pets give
-- x2.0 (1 + 0.5 + 0.5), never x2.25. That keeps the pet category from
-- exploding when slots are added.
--
-- Eggs are bought with Wins only. Wins are never sold for Robux and no Robux
-- product changes egg luck, so eggs are not paid random items. Odds are
-- shown for every egg anyway (same table the server rolls from).
-- If you ever sell Wins or a luck boost for Robux, every egg becomes a paid
-- random item: gate it with Policy.CanBuyPaidRandom.
--
-- `chance` is in percent; each egg's chances must add up to 100.

export type Pet = {
	id: string,
	name: string,
	rarity: string,
	aura: number, -- multiplier, e.g. 1.5 = x1.5
	color: Color3,
}

export type EggEntry = { pet: string, chance: number }

export type Egg = {
	id: string,
	name: string,
	world: number,
	price: number, -- Wins
	color: Color3,
	contents: { EggEntry },
}

local rgb = Color3.fromRGB

local pets: { Pet } = {
	-- World 1
	{ id = "LeafPup", name = "Leaf Pup", rarity = "Common", aura = 1.1, color = rgb(120, 200, 90) },
	{ id = "EmberKit", name = "Ember Kit", rarity = "Uncommon", aura = 1.5, color = rgb(255, 130, 60) },
	{ id = "MoonHare", name = "Moon Hare", rarity = "Rare", aura = 2, color = rgb(220, 220, 255) },
	{ id = "SpiritFox", name = "Spirit Fox", rarity = "Epic", aura = 3.5, color = rgb(255, 120, 200) },

	{ id = "ThunderCub", name = "Thunder Cub", rarity = "Common", aura = 5, color = rgb(250, 220, 80) },
	{ id = "InkSerpent", name = "Ink Serpent", rarity = "Uncommon", aura = 7, color = rgb(40, 40, 60) },
	{ id = "CraneSage", name = "Crane Sage", rarity = "Rare", aura = 10, color = rgb(240, 240, 240) },
	{ id = "LotusDragon", name = "Lotus Dragon", rarity = "Legendary", aura = 20, color = rgb(255, 150, 220) },

	{ id = "TanukiMonk", name = "Tanuki Monk", rarity = "Uncommon", aura = 10, color = rgb(150, 110, 70) },
	{ id = "KoiSpirit", name = "Koi Spirit", rarity = "Rare", aura = 15, color = rgb(255, 100, 60) },
	{ id = "ShadowCat", name = "Shadow Cat", rarity = "Epic", aura = 25, color = rgb(70, 40, 100) },
	{ id = "GoldenKirin", name = "Golden Kirin", rarity = "Legendary", aura = 50, color = rgb(255, 210, 60) },
	{ id = "KitsunePrime", name = "Kitsune Prime", rarity = "Mythical", aura = 150, color = rgb(255, 240, 255) },

	{ id = "BlossomOwl", name = "Blossom Owl", rarity = "Rare", aura = 40, color = rgb(255, 180, 210) },
	{ id = "OniPup", name = "Oni Pup", rarity = "Epic", aura = 70, color = rgb(220, 40, 40) },
	{ id = "PhoenixChick", name = "Phoenix Chick", rarity = "Legendary", aura = 130, color = rgb(255, 120, 0) },
	{ id = "SakuraWyrm", name = "Sakura Wyrm", rarity = "Mythical", aura = 400, color = rgb(255, 160, 200) },
	{ id = "EternalBloom", name = "Eternal Bloom", rarity = "Secret", aura = 2500, color = rgb(40, 255, 230) },

	-- World 2
	{ id = "StormBat", name = "Storm Bat", rarity = "Common", aura = 300, color = rgb(90, 100, 140) },
	{ id = "HailWolf", name = "Hail Wolf", rarity = "Uncommon", aura = 450, color = rgb(200, 230, 255) },
	{ id = "VoltRam", name = "Volt Ram", rarity = "Rare", aura = 700, color = rgb(255, 240, 100) },
	{ id = "CloudWhale", name = "Cloud Whale", rarity = "Legendary", aura = 1500, color = rgb(230, 240, 255) },

	{ id = "RaijuCat", name = "Raiju Cat", rarity = "Uncommon", aura = 1200, color = rgb(250, 230, 60) },
	{ id = "IceTengu", name = "Ice Tengu", rarity = "Rare", aura = 1800, color = rgb(160, 210, 255) },
	{ id = "GaleGriffin", name = "Gale Griffin", rarity = "Epic", aura = 3000, color = rgb(200, 200, 160) },
	{ id = "ThunderBirdKing", name = "Thunderbird King", rarity = "Legendary", aura = 6000, color = rgb(255, 215, 0) },
	{ id = "RaijinSpawn", name = "Raijin Spawn", rarity = "Mythical", aura = 18000, color = rgb(120, 200, 255) },

	{ id = "AuroraDeer", name = "Aurora Deer", rarity = "Rare", aura = 5000, color = rgb(120, 255, 200) },
	{ id = "PlasmaDrake", name = "Plasma Drake", rarity = "Epic", aura = 9000, color = rgb(200, 90, 255) },
	{ id = "SkyLeviathan", name = "Sky Leviathan", rarity = "Legendary", aura = 16000, color = rgb(80, 160, 255) },
	{ id = "StormSovereign", name = "Storm Sovereign", rarity = "Mythical", aura = 50000, color = rgb(255, 255, 150) },
	{ id = "HeavensEye", name = "Heaven's Eye", rarity = "Secret", aura = 300000, color = rgb(255, 255, 255) },

	-- World 3
	{ id = "VoidMite", name = "Void Mite", rarity = "Common", aura = 30000, color = rgb(80, 40, 120) },
	{ id = "RiftJelly", name = "Rift Jelly", rarity = "Uncommon", aura = 45000, color = rgb(120, 255, 230) },
	{ id = "NullRaven", name = "Null Raven", rarity = "Rare", aura = 70000, color = rgb(30, 30, 40) },
	{ id = "StarWisp", name = "Star Wisp", rarity = "Legendary", aura = 150000, color = rgb(255, 250, 200) },

	{ id = "EclipseLynx", name = "Eclipse Lynx", rarity = "Uncommon", aura = 120000, color = rgb(60, 60, 90) },
	{ id = "AbyssKoi", name = "Abyss Koi", rarity = "Rare", aura = 180000, color = rgb(40, 0, 80) },
	{ id = "CosmicMoth", name = "Cosmic Moth", rarity = "Epic", aura = 300000, color = rgb(200, 140, 255) },
	{ id = "BlackHoleBear", name = "Black Hole Bear", rarity = "Legendary", aura = 600000, color = rgb(10, 10, 20) },
	{ id = "GalaxySerpent", name = "Galaxy Serpent", rarity = "Mythical", aura = 1800000, color = rgb(140, 80, 255) },

	{ id = "NebulaFox", name = "Nebula Fox", rarity = "Rare", aura = 500000, color = rgb(255, 120, 255) },
	{ id = "SingularityOwl", name = "Singularity Owl", rarity = "Epic", aura = 900000, color = rgb(90, 255, 220) },
	{ id = "AstralDragon", name = "Astral Dragon", rarity = "Legendary", aura = 1600000, color = rgb(255, 255, 255) },
	{ id = "VoidMonarch", name = "Void Monarch", rarity = "Mythical", aura = 5000000, color = rgb(170, 90, 255) },
	{ id = "Genesis", name = "Genesis", rarity = "Secret", aura = 30000000, color = rgb(255, 255, 255) },
}

local eggs: { Egg } = {
	{ id = "Starter", name = "Starter Egg", world = 1, price = 50, color = rgb(250, 240, 210), contents = {
		{ pet = "LeafPup", chance = 60 }, { pet = "EmberKit", chance = 30 }, { pet = "MoonHare", chance = 9 }, { pet = "SpiritFox", chance = 1 },
	} },
	{ id = "Blossom", name = "Blossom Egg", world = 1, price = 1_000, color = rgb(255, 190, 220), contents = {
		{ pet = "ThunderCub", chance = 60 }, { pet = "InkSerpent", chance = 30 }, { pet = "CraneSage", chance = 9 }, { pet = "LotusDragon", chance = 1 },
	} },
	{ id = "Shrine", name = "Shrine Egg", world = 1, price = 10_000, color = rgb(220, 60, 60), contents = {
		{ pet = "TanukiMonk", chance = 65 }, { pet = "KoiSpirit", chance = 28 }, { pet = "ShadowCat", chance = 6.4 },
		{ pet = "GoldenKirin", chance = 0.59 }, { pet = "KitsunePrime", chance = 0.01 },
	} },
	{ id = "Shogun", name = "Shogun Egg", world = 1, price = 400_000, color = rgb(255, 210, 80), contents = {
		{ pet = "BlossomOwl", chance = 70 }, { pet = "OniPup", chance = 26 }, { pet = "PhoenixChick", chance = 3.85 },
		{ pet = "SakuraWyrm", chance = 0.149 }, { pet = "EternalBloom", chance = 0.001 },
	} },

	{ id = "Cloud", name = "Cloud Egg", world = 2, price = 2e8, color = rgb(220, 230, 255), contents = {
		{ pet = "StormBat", chance = 60 }, { pet = "HailWolf", chance = 30 }, { pet = "VoltRam", chance = 9 }, { pet = "CloudWhale", chance = 1 },
	} },
	{ id = "Thunder", name = "Thunder Egg", world = 2, price = 1e10, color = rgb(255, 230, 90), contents = {
		{ pet = "RaijuCat", chance = 65 }, { pet = "IceTengu", chance = 28 }, { pet = "GaleGriffin", chance = 6.4 },
		{ pet = "ThunderBirdKing", chance = 0.59 }, { pet = "RaijinSpawn", chance = 0.01 },
	} },
	{ id = "Tempest", name = "Tempest Egg", world = 2, price = 5e12, color = rgb(120, 160, 255), contents = {
		{ pet = "AuroraDeer", chance = 70 }, { pet = "PlasmaDrake", chance = 26 }, { pet = "SkyLeviathan", chance = 3.85 },
		{ pet = "StormSovereign", chance = 0.149 }, { pet = "HeavensEye", chance = 0.001 },
	} },

	{ id = "Rift", name = "Rift Egg", world = 3, price = 2e15, color = rgb(120, 60, 200), contents = {
		{ pet = "VoidMite", chance = 60 }, { pet = "RiftJelly", chance = 30 }, { pet = "NullRaven", chance = 9 }, { pet = "StarWisp", chance = 1 },
	} },
	{ id = "Eclipse", name = "Eclipse Egg", world = 3, price = 1e17, color = rgb(40, 30, 60), contents = {
		{ pet = "EclipseLynx", chance = 65 }, { pet = "AbyssKoi", chance = 28 }, { pet = "CosmicMoth", chance = 6.4 },
		{ pet = "BlackHoleBear", chance = 0.59 }, { pet = "GalaxySerpent", chance = 0.01 },
	} },
	{ id = "Cosmos", name = "Cosmos Egg", world = 3, price = 5e19, color = rgb(90, 255, 220), contents = {
		{ pet = "NebulaFox", chance = 70 }, { pet = "SingularityOwl", chance = 26 }, { pet = "AstralDragon", chance = 3.85 },
		{ pet = "VoidMonarch", chance = 0.149 }, { pet = "Genesis", chance = 0.001 },
	} },
}

-- Robux egg (shop "Featured"). Bought with Robux, so it is a paid random
-- item: every chance is shown before purchase, egg luck never applies to it,
-- and players whose PolicyService policy restricts paid random items cannot
-- buy it (enforced on the server in Monetization). Not placed in the world.
local paidPets: { Pet } = {
	{ id = "StarPup", name = "Star Pup", rarity = "Rare", aura = 50, color = rgb(255, 230, 120) },
	{ id = "GlimmerCat", name = "Glimmer Cat", rarity = "Epic", aura = 80, color = rgb(180, 140, 255) },
	{ id = "NovaBunny", name = "Nova Bunny", rarity = "Epic", aura = 120, color = rgb(255, 160, 220) },
	{ id = "SolarLion", name = "Solar Lion", rarity = "Legendary", aura = 200, color = rgb(255, 170, 40) },
	{ id = "AstralKoi", name = "Astral Koi", rarity = "Legendary", aura = 400, color = rgb(120, 200, 255) },
	{ id = "CelestialWyvern", name = "Celestial Wyvern", rarity = "Mythical", aura = 1000, color = rgb(255, 240, 200) },
}
for _, p in paidPets do
	table.insert(pets, p)
end

local paidEggs: { Egg } = {
	{ id = "CelestialEgg", name = "Celestial Egg", world = 0, price = 0, color = rgb(255, 200, 90), contents = {
		{ pet = "StarPup", chance = 38 }, { pet = "GlimmerCat", chance = 30 }, { pet = "NovaBunny", chance = 18 },
		{ pet = "SolarLion", chance = 9 }, { pet = "AstralKoi", chance = 4 }, { pet = "CelestialWyvern", chance = 1 },
	} },
}

local petsById: { [string]: Pet } = {}
for _, p in pets do
	assert(petsById[p.id] == nil, "duplicate pet " .. p.id)
	petsById[p.id] = p
end
local eggsById: { [string]: Egg } = {}
for _, e in eggs do
	local total = 0
	for _, entry in e.contents do
		assert(petsById[entry.pet], `egg {e.id}: unknown pet {entry.pet}`)
		total += entry.chance
	end
	assert(math.abs(total - 100) < 1e-6, `egg {e.id}: chances add up to {total}, not 100`)
	eggsById[e.id] = e
end
local paidEggsById: { [string]: Egg } = {}
for _, e in paidEggs do
	local total = 0
	for _, entry in e.contents do
		assert(petsById[entry.pet], `egg {e.id}: unknown pet {entry.pet}`)
		total += entry.chance
	end
	assert(math.abs(total - 100) < 1e-6, `egg {e.id}: chances add up to {total}, not 100`)
	paidEggsById[e.id] = e
end

return table.freeze({
	Pets = pets,
	PetsById = petsById,
	Eggs = eggs,
	PaidEggs = paidEggs,
	PaidEggsById = paidEggsById,
	EggsById = eggsById,
	BaseEquipSlots = 4,
	EquipSlotsPass = 2, -- extra slots from the game pass
	BaseStorage = 60,
	StoragePerUpgrade = 10,
	MaxStorage = 400,
	HatchRange = 22, -- studs from an egg stand
})
