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

-- 100 titles, most common first. Each title's chance and multiplier sit on a
-- log-log curve through these reference points (1 in N -> xAura):
--   2 -> 1.2 · 100 -> 3 · 1,000 -> 10 · 12,000 -> 50 · 50,000 -> 140
--   1M -> 1,000 · 5M -> 3,000 · 20M -> 10,000 · 50M -> 20,000 · 100M -> 30,000
--   500M -> 100,000 · 5B -> 500,000 · 15B -> 1M · 100B -> 10M
-- The first title takes whatever chance is left (about 1 in 1.9).
-- Rarity bands by 1 in N: Common < 10, Uncommon < 100, Rare < 1,000,
-- Epic < 10,000, Legendary < 100,000, Mythical < 10M, Secret 10M+.
-- Ids of the original 13 titles are kept so saved titles stay valid.
local titles: { Title } = {
	{ id = "Rookie", name = "Rookie", rarity = "Common", oneIn = 2, aura = 1.2 },
	{ id = "Trainee", name = "Trainee", rarity = "Common", oneIn = 4, aura = 1.4 },
	{ id = "Brawler", name = "Brawler", rarity = "Common", oneIn = 8, aura = 1.65 },
	{ id = "Wanderer", name = "Wanderer", rarity = "Uncommon", oneIn = 18, aura = 2 },
	{ id = "StreetFighter", name = "Street Fighter", rarity = "Uncommon", oneIn = 40, aura = 2.4 },
	{ id = "Disciple", name = "Disciple", rarity = "Rare", oneIn = 100, aura = 3 },
	{ id = "BladeNovice", name = "Blade Novice", rarity = "Rare", oneIn = 160, aura = 3.8 },
	{ id = "Ronin", name = "Ronin", rarity = "Rare", oneIn = 250, aura = 4.85 },
	{ id = "IronFist", name = "Iron Fist", rarity = "Rare", oneIn = 400, aura = 6.2 },
	{ id = "Shinobi", name = "Shinobi", rarity = "Rare", oneIn = 630, aura = 7.85 },
	{ id = "ChosenOne", name = "Chosen One", rarity = "Epic", oneIn = 1_000, aura = 10 },
	{ id = "SpiritArcher", name = "Spirit Archer", rarity = "Epic", oneIn = 1_200, aura = 11.5 },
	{ id = "Sage", name = "Sage", rarity = "Epic", oneIn = 1_500, aura = 13 },
	{ id = "ThunderMonk", name = "Thunder Monk", rarity = "Epic", oneIn = 1_900, aura = 15 },
	{ id = "CrimsonBlade", name = "Crimson Blade", rarity = "Epic", oneIn = 2_300, aura = 17 },
	{ id = "ShadowWalker", name = "Shadow Walker", rarity = "Epic", oneIn = 2_800, aura = 19.5 },
	{ id = "WindDancer", name = "Wind Dancer", rarity = "Epic", oneIn = 3_500, aura = 22.5 },
	{ id = "Shogun", name = "Shogun", rarity = "Epic", oneIn = 4_300, aura = 25.5 },
	{ id = "FlameFist", name = "Flame Fist", rarity = "Epic", oneIn = 5_200, aura = 29 },
	{ id = "FrostWarden", name = "Frost Warden", rarity = "Epic", oneIn = 6_400, aura = 33.5 },
	{ id = "MoonHunter", name = "Moon Hunter", rarity = "Epic", oneIn = 7_900, aura = 38 },
	{ id = "DragonTamer", name = "Dragon Tamer", rarity = "Epic", oneIn = 9_800, aura = 43.5 },
	{ id = "AuraKnight", name = "Aura Knight", rarity = "Legendary", oneIn = 12_000, aura = 50 },
	{ id = "StormEmperor", name = "Storm Emperor", rarity = "Legendary", oneIn = 15_000, aura = 58 },
	{ id = "OniSlayer", name = "Oni Slayer", rarity = "Legendary", oneIn = 18_000, aura = 67 },
	{ id = "PhantomNinja", name = "Phantom Ninja", rarity = "Legendary", oneIn = 22_000, aura = 77.5 },
	{ id = "LotusMaster", name = "Lotus Master", rarity = "Legendary", oneIn = 27_000, aura = 90 },
	{ id = "Celestial", name = "Celestial", rarity = "Legendary", oneIn = 33_000, aura = 100 },
	{ id = "BloodMoon", name = "Blood Moon", rarity = "Legendary", oneIn = 41_000, aura = 120 },
	{ id = "RaijinsHeir", name = "Raijin's Heir", rarity = "Legendary", oneIn = 50_000, aura = 140 },
	{ id = "VoidWalker", name = "Void Walker", rarity = "Legendary", oneIn = 62_000, aura = 160 },
	{ id = "SkyBreaker", name = "Sky Breaker", rarity = "Legendary", oneIn = 77_000, aura = 190 },
	{ id = "Godspeed", name = "Godspeed", rarity = "Legendary", oneIn = 95_000, aura = 210 },
	{ id = "NineTails", name = "Nine Tails", rarity = "Mythical", oneIn = 120_000, aura = 250 },
	{ id = "SpiritKing", name = "Spirit King", rarity = "Mythical", oneIn = 150_000, aura = 280 },
	{ id = "EclipseLord", name = "Eclipse Lord", rarity = "Mythical", oneIn = 180_000, aura = 330 },
	{ id = "StarForger", name = "Star Forger", rarity = "Mythical", oneIn = 220_000, aura = 370 },
	{ id = "AbyssHunter", name = "Abyss Hunter", rarity = "Mythical", oneIn = 280_000, aura = 430 },
	{ id = "DragonEmperor", name = "Dragon Emperor", rarity = "Mythical", oneIn = 340_000, aura = 500 },
	{ id = "SoulReaper", name = "Soul Reaper", rarity = "Mythical", oneIn = 420_000, aura = 570 },
	{ id = "ThousandBlades", name = "Thousand Blades", rarity = "Mythical", oneIn = 530_000, aura = 660 },
	{ id = "Awakened", name = "The Awakened", rarity = "Mythical", oneIn = 650_000, aura = 760 },
	{ id = "Ascended", name = "Ascended", rarity = "Mythical", oneIn = 810_000, aura = 870 },
	{ id = "DivineFist", name = "Divine Fist", rarity = "Mythical", oneIn = 1_000_000, aura = 1_000 },
	{ id = "HeavenSplitter", name = "Heaven Splitter", rarity = "Mythical", oneIn = 1_200_000, aura = 1_100 },
	{ id = "MonkeyKingsRival", name = "Monkey King's Rival", rarity = "Mythical", oneIn = 1_500_000, aura = 1_300 },
	{ id = "DemonLord", name = "Demon Lord", rarity = "Mythical", oneIn = 1_800_000, aura = 1_500 },
	{ id = "CosmicMonk", name = "Cosmic Monk", rarity = "Mythical", oneIn = 2_200_000, aura = 1_700 },
	{ id = "TimeBender", name = "Time Bender", rarity = "Mythical", oneIn = 2_700_000, aura = 2_000 },
	{ id = "Overlord", name = "Overlord", rarity = "Mythical", oneIn = 3_300_000, aura = 2_300 },
	{ id = "WorldBreaker", name = "World Breaker", rarity = "Mythical", oneIn = 4_100_000, aura = 2_600 },
	{ id = "SageofSevenPaths", name = "Sage of Seven Paths", rarity = "Mythical", oneIn = 5_000_000, aura = 3_000 },
	{ id = "GalaxySamurai", name = "Galaxy Samurai", rarity = "Mythical", oneIn = 6_100_000, aura = 3_600 },
	{ id = "ChaosEmperor", name = "Chaos Emperor", rarity = "Mythical", oneIn = 7_400_000, aura = 4_200 },
	{ id = "InfinityFist", name = "Infinity Fist", rarity = "Mythical", oneIn = 9_100_000, aura = 5_000 },
	{ id = "MoonlitShogun", name = "Moonlit Shogun", rarity = "Secret", oneIn = 11_000_000, aura = 6_000 },
	{ id = "PhoenixLord", name = "Phoenix Lord", rarity = "Secret", oneIn = 13_000_000, aura = 7_100 },
	{ id = "Sovereign", name = "Sovereign", rarity = "Secret", oneIn = 16_000_000, aura = 8_400 },
	{ id = "SilentInstinct", name = "Silent Instinct", rarity = "Secret", oneIn = 20_000_000, aura = 10_000 },
	{ id = "LivingLegend", name = "Living Legend", rarity = "Secret", oneIn = 23_000_000, aura = 11_000 },
	{ id = "Primordial", name = "Primordial", rarity = "Secret", oneIn = 27_000_000, aura = 13_000 },
	{ id = "Starborn", name = "Starborn", rarity = "Secret", oneIn = 32_000_000, aura = 14_000 },
	{ id = "TitanSlayer", name = "Titan Slayer", rarity = "Secret", oneIn = 37_000_000, aura = 16_000 },
	{ id = "DimensionWalker", name = "Dimension Walker", rarity = "Secret", oneIn = 43_000_000, aura = 18_000 },
	{ id = "EternalFlame", name = "Eternal Flame", rarity = "Secret", oneIn = 50_000_000, aura = 20_000 },
	{ id = "ShadowSovereign", name = "Shadow Sovereign", rarity = "Secret", oneIn = 59_000_000, aura = 22_000 },
	{ id = "AuraGod", name = "Aura God", rarity = "Secret", oneIn = 71_000_000, aura = 24_000 },
	{ id = "Kami", name = "Kami", rarity = "Secret", oneIn = 84_000_000, aura = 27_000 },
	{ id = "RealmShatterer", name = "Realm Shatterer", rarity = "Secret", oneIn = 100_000_000, aura = 30_000 },
	{ id = "Absolute", name = "Absolute", rarity = "Secret", oneIn = 120_000_000, aura = 35_000 },
	{ id = "CelestialDragon", name = "Celestial Dragon", rarity = "Secret", oneIn = 150_000_000, aura = 41_000 },
	{ id = "VoidEmperor", name = "Void Emperor", rarity = "Secret", oneIn = 180_000_000, aura = 47_000 },
	{ id = "FateWeaver", name = "Fate Weaver", rarity = "Secret", oneIn = 220_000_000, aura = 55_000 },
	{ id = "OmniBlade", name = "Omni Blade", rarity = "Secret", oneIn = 270_000_000, aura = 64_000 },
	{ id = "SupremeSage", name = "Supreme Sage", rarity = "Secret", oneIn = 330_000_000, aura = 74_000 },
	{ id = "NebulaKing", name = "Nebula King", rarity = "Secret", oneIn = 410_000_000, aura = 86_000 },
	{ id = "BlackSun", name = "Black Sun", rarity = "Secret", oneIn = 500_000_000, aura = 100_000 },
	{ id = "Origin", name = "Origin", rarity = "Secret", oneIn = 630_000_000, aura = 120_000 },
	{ id = "Godslayer", name = "Godslayer", rarity = "Secret", oneIn = 790_000_000, aura = 140_000 },
	{ id = "TrueAwakening", name = "True Awakening", rarity = "Secret", oneIn = 1_000_000_000, aura = 160_000 },
	{ id = "TheUnbound", name = "The Unbound", rarity = "Secret", oneIn = 1_300_000_000, aura = 190_000 },
	{ id = "Eternity", name = "Eternity", rarity = "Secret", oneIn = 1_600_000_000, aura = 220_000 },
	{ id = "Omnipotent", name = "Omnipotent", rarity = "Secret", oneIn = 2_000_000_000, aura = 260_000 },
	{ id = "Genesis", name = "Genesis", rarity = "Secret", oneIn = 2_500_000_000, aura = 310_000 },
	{ id = "ApexDeity", name = "Apex Deity", rarity = "Secret", oneIn = 3_200_000_000, aura = 360_000 },
	{ id = "MultiverseKing", name = "Multiverse King", rarity = "Secret", oneIn = 4_000_000_000, aura = 430_000 },
	{ id = "TheInfinite", name = "The Infinite", rarity = "Secret", oneIn = 5_000_000_000, aura = 500_000 },
	{ id = "Singularity", name = "Singularity", rarity = "Secret", oneIn = 6_200_000_000, aura = 570_000 },
	{ id = "CosmicSovereign", name = "Cosmic Sovereign", rarity = "Secret", oneIn = 7_800_000_000, aura = 660_000 },
	{ id = "EndlessAura", name = "Endless Aura", rarity = "Secret", oneIn = 9_700_000_000, aura = 760_000 },
	{ id = "TheFirstLight", name = "The First Light", rarity = "Secret", oneIn = 12_000_000_000, aura = 870_000 },
	{ id = "BeyondGods", name = "Beyond Gods", rarity = "Secret", oneIn = 15_000_000_000, aura = 1_000_000 },
	{ id = "Zenith", name = "Zenith", rarity = "Secret", oneIn = 19_000_000_000, aura = 1_300_000 },
	{ id = "Paradox", name = "Paradox", rarity = "Secret", oneIn = 24_000_000_000, aura = 1_800_000 },
	{ id = "CelestialThrone", name = "Celestial Throne", rarity = "Secret", oneIn = 31_000_000_000, aura = 2_400_000 },
	{ id = "Omega", name = "Omega", rarity = "Secret", oneIn = 39_000_000_000, aura = 3_200_000 },
	{ id = "TheAbsoluteOne", name = "The Absolute One", rarity = "Secret", oneIn = 49_000_000_000, aura = 4_200_000 },
	{ id = "WorldSeed", name = "World Seed", rarity = "Secret", oneIn = 62_000_000_000, aura = 5_600_000 },
	{ id = "TheUnknowable", name = "The Unknowable", rarity = "Secret", oneIn = 79_000_000_000, aura = 7_500_000 },
	{ id = "TheFinalAura", name = "The Final Aura", rarity = "Secret", oneIn = 100_000_000_000, aura = 10_000_000 },
}

-- Tutorial reward (tutorial is off for now, see Balance.TutorialEnabled): the
-- first tutorial roll gives this 1-in-1,000 title.
local starter: Title

local byId: { [string]: Title } = {}
for _, t in titles do
	byId[t.id] = t
end
starter = byId.ChosenOne

return table.freeze({
	List = titles,
	ById = byId,
	Starter = starter,
	-- Auto Roll: one roll per this many seconds (server rate limit allows a bit more).
	AutoRollInterval = 0.35,
	-- Auto-equip a rolled title when it is better than the equipped one.
	AutoEquipBetter = true,
})
