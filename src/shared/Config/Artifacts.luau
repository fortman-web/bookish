--!strict
-- Artifacts: rare boss drops. Each boss (every 10 walls) has one Artifact
-- with its own drop chance. Bonuses are fractions (+0.8 = +80%).
-- Bonuses of the same kind add up across equipped Artifacts, then apply as
-- one multiplier: 1 + sum.
--
-- Kinds: Aura, Wins, TitleLuck, EggLuck, WallDamage, BossDamage, AttackSpeed.
-- Icons: set `icon` to an uploaded image asset id ("rbxassetid://...") to
-- replace the generated glyph.

export type Artifact = {
	id: string,
	name: string,
	world: number,
	boss: number, -- 1..10: boss at wall boss*10
	rarity: string,
	kind: string,
	bonus: number,
	dropChance: number, -- 0..1 per boss kill
	glyph: string, -- short text used when no icon is set
	icon: string?,
}

local function a(id: string, name: string, world: number, boss: number, rarity: string, kind: string, bonus: number, dropChance: number, glyph: string): Artifact
	return { id = id, name = name, world = world, boss = boss, rarity = rarity, kind = kind, bonus = bonus, dropChance = dropChance, glyph = glyph }
end

local list: { Artifact } = {
	-- World 1
	a("BanditCharm", "Bandit's Charm", 1, 1, "Common", "Aura", 1.5, 0.25, "BC"),
	a("PuppetString", "Puppet String", 1, 2, "Common", "AttackSpeed", 0.15, 0.22, "PS"),
	a("WolfFang", "Twin Wolf Fang", 1, 3, "Uncommon", "WallDamage", 0.5, 0.2, "WF"),
	a("OniHorn", "Oni Horn", 1, 4, "Uncommon", "Wins", 1.0, 0.18, "OH"),
	a("WitchLantern", "Witch Lantern", 1, 5, "Rare", "TitleLuck", 0.5, 0.15, "WL"),
	a("GolemCore", "Golem Core", 1, 6, "Rare", "BossDamage", 1.0, 0.13, "GC"),
	a("MantisBlade", "Mantis Blade", 1, 7, "Epic", "Aura", 4.0, 0.1, "MB"),
	a("CloneScroll", "Clone Scroll", 1, 8, "Epic", "EggLuck", 0.5, 0.08, "CS"),
	a("ThousandEdge", "Thousand Edge", 1, 9, "Legendary", "WallDamage", 2.0, 0.06, "TE"),
	a("ShogunSeal", "Shogun's Seal", 1, 10, "Mythical", "Aura", 10.0, 0.04, "SS"),
	-- World 2
	a("HawkFeather", "Storm Hawk Feather", 2, 1, "Common", "Aura", 6.0, 0.25, "HF"),
	a("RaijinDrum", "Raijin Drum", 2, 2, "Uncommon", "AttackSpeed", 0.25, 0.22, "RD"),
	a("SerpentScale", "Cloud Serpent Scale", 2, 3, "Uncommon", "Wins", 2.0, 0.2, "SC"),
	a("VoltGauntlet", "Volt Gauntlet", 2, 4, "Rare", "WallDamage", 3.0, 0.18, "VG"),
	a("HailBeads", "Hail Prayer Beads", 2, 5, "Rare", "TitleLuck", 1.0, 0.15, "HB"),
	a("TempestMirror", "Tempest Mirror", 2, 6, "Epic", "BossDamage", 3.0, 0.13, "TM"),
	a("WardenEye", "Sky Warden Eye", 2, 7, "Epic", "Aura", 16.0, 0.1, "WE"),
	a("LightningPearl", "Lightning Pearl", 2, 8, "Legendary", "EggLuck", 1.0, 0.08, "LP"),
	a("GaleCrown", "Gale Crown", 2, 9, "Legendary", "Wins", 5.0, 0.06, "GC"),
	a("RaikouHeart", "Heart of Raikou", 2, 10, "Mythical", "Aura", 40.0, 0.04, "RH"),
	-- World 3
	a("HoundCollar", "Void Hound Collar", 3, 1, "Uncommon", "Aura", 25.0, 0.25, "VC"),
	a("KuroHelm", "Hollow Helm", 3, 2, "Rare", "AttackSpeed", 0.35, 0.22, "HH"),
	a("AbyssThread", "Abyss Thread", 3, 3, "Rare", "WallDamage", 8.0, 0.2, "AT"),
	a("ReaperScythe", "Reaper's Scythe", 3, 4, "Epic", "BossDamage", 8.0, 0.18, "RS"),
	a("NullTome", "Null Tome", 3, 5, "Epic", "TitleLuck", 2.0, 0.15, "NT"),
	a("EclipseShard", "Eclipse Shard", 3, 6, "Legendary", "Wins", 10.0, 0.13, "ES"),
	a("StarEaterFang", "Star Eater Fang", 3, 7, "Legendary", "Aura", 80.0, 0.1, "SF"),
	a("BlackSunBeads", "Black Sun Beads", 3, 8, "Legendary", "EggLuck", 2.0, 0.08, "BS"),
	a("FallenHalo", "Fallen Halo", 3, 9, "Mythical", "Aura", 160.0, 0.06, "FH"),
	a("MugenEye", "Eye of Mugen", 3, 10, "Secret", "Aura", 500.0, 0.03, "ME"),
}

local byId: { [string]: Artifact } = {}
local byBoss: { [string]: Artifact } = {} -- "world:boss"
for _, art in list do
	byId[art.id] = art
	byBoss[`{art.world}:{art.boss}`] = art
end

return table.freeze({
	List = list,
	ById = byId,
	ByBoss = byBoss,
	EquipSlots = 3,
	KindLabel = {
		Aura = "Aura",
		Wins = "Wins",
		TitleLuck = "Title Luck",
		EggLuck = "Egg Luck",
		WallDamage = "Wall Damage",
		BossDamage = "Boss Damage",
		AttackSpeed = "Attack Speed",
	},
})
