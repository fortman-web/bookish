--!strict
-- Worlds. Each world is one long lane of `Walls.PerWorld` walls with a hub at
-- its start. Wall strength and rewards continue from the previous world
-- (global wall index), so World 2 wall 1 is stronger than World 1 wall 500.
-- All the numbers that set the pace of the game live in Balance.luau.

export type World = {
	id: number,
	name: string,
	originX: number, -- each world is built at its own X offset in one place
	titleLuck: number, -- luck bonus on title rolls while in this world
	floorColor: Color3,
	laneColor: Color3,
	wallColor: Color3,
	accentColor: Color3,
	bossName: { string }, -- one per boss (every 50 walls)
}

local Worlds: { World } = {
	{
		id = 1,
		name = "Sakura Village",
		originX = 0,
		titleLuck = 1,
		floorColor = Color3.fromRGB(122, 196, 104),
		laneColor = Color3.fromRGB(232, 214, 186),
		wallColor = Color3.fromRGB(255, 166, 201),
		accentColor = Color3.fromRGB(255, 110, 170),
		bossName = {
			"Bandit Chief Goro", "Masked Puppeteer", "Twin Fang Wolves", "Oni of the Gate", "Lantern Witch",
			"Stone Golem Iwao", "Crimson Mantis", "Shadow Clone Sensei", "Thousand-Blade Taro", "Sakura Shogun",
		},
	},
	{
		id = 2,
		name = "Thunder Peaks",
		originX = 1200,
		titleLuck = 1.5,
		floorColor = Color3.fromRGB(70, 82, 120),
		laneColor = Color3.fromRGB(150, 160, 190),
		wallColor = Color3.fromRGB(120, 200, 255),
		accentColor = Color3.fromRGB(255, 230, 90),
		bossName = {
			"Storm Hawk", "Iron Raijin", "Cloud Serpent", "Volt Berserker", "Hail Monk",
			"Tempest Twins", "Sky Warden", "Lightning Oni", "Gale Empress", "Thunder God Raikou",
		},
	},
	{
		id = 3,
		name = "Void Citadel",
		originX = 2400,
		titleLuck = 2,
		floorColor = Color3.fromRGB(35, 22, 52),
		laneColor = Color3.fromRGB(78, 58, 110),
		wallColor = Color3.fromRGB(170, 90, 255),
		accentColor = Color3.fromRGB(90, 255, 220),
		bossName = {
			"Void Hound", "Hollow Knight Kuro", "Abyss Weaver", "Rift Reaper", "Null Sage",
			"Eclipse Twins", "Star Eater", "Black Sun Monk", "Fallen Archangel", "Void Emperor Mugen",
		},
	},
}

return table.freeze(Worlds)
