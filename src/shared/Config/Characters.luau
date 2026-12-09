--!strict
-- Anime characters, in purchase order. A character can only be bought when the
-- one before it is owned (no skipping) and its world is unlocked.
-- The strongest owned character is the one that follows the player, attacks
-- walls and sets Aura per click.
--
-- Models: put a Model named after `id` in ReplicatedStorage/Assets/Characters
-- (with a PrimaryPart) and the client uses it; otherwise it builds a
-- coloured stand-in so the game is playable before art exists.

export type Character = {
	id: string,
	name: string,
	world: number,
	auraPerClick: number,
	price: number, -- Wins
	primary: Color3,
	secondary: Color3,
	auraColor: Color3, -- particle aura around the follower
	scale: number, -- stand-in size; later characters are larger
}

local function c(id: string, name: string, world: number, auraPerClick: number, price: number, primary: Color3, secondary: Color3, auraColor: Color3, scale: number): Character
	return {
		id = id,
		name = name,
		world = world,
		auraPerClick = auraPerClick,
		price = price,
		primary = primary,
		secondary = secondary,
		auraColor = auraColor,
		scale = scale,
	}
end

local rgb = Color3.fromRGB

local Characters: { Character } = {
	-- World 1: Sakura Village
	c("Kenji", "Kenji, Village Rookie", 1, 1, 0, rgb(255, 150, 60), rgb(40, 40, 60), rgb(255, 255, 255), 1.0),
	c("Mika", "Mika, Swift Kunoichi", 1, 2, 25, rgb(120, 70, 160), rgb(230, 230, 240), rgb(200, 160, 255), 1.0),
	c("Daichi", "Daichi, Iron Fist", 1, 6, 200, rgb(90, 90, 100), rgb(220, 60, 60), rgb(255, 120, 80), 1.05),
	c("Rei", "Rei, Spirit Archer", 1, 30, 2_500, rgb(80, 180, 140), rgb(240, 240, 220), rgb(120, 255, 200), 1.05),
	c("Hayato", "Hayato, Flame Blade", 1, 60, 15_000, rgb(200, 40, 40), rgb(30, 30, 30), rgb(255, 90, 40), 1.1),
	c("Sora", "Sora, Storm Monk", 1, 200, 120_000, rgb(70, 130, 220), rgb(250, 250, 255), rgb(120, 200, 255), 1.15),
	c("Akane", "Akane, Crimson Ronin", 1, 750, 1_500_000, rgb(160, 0, 40), rgb(255, 215, 120), rgb(255, 40, 90), 1.2),
	-- World 2: Thunder Peaks
	c("Raiden", "Raiden, Thunder Ronin", 2, 5_000, 3e7, rgb(40, 50, 90), rgb(255, 230, 90), rgb(255, 240, 120), 1.2),
	c("Yuki", "Yuki, Frost Empress", 2, 20_000, 4e8, rgb(200, 235, 255), rgb(80, 140, 220), rgb(170, 230, 255), 1.2),
	c("Goro", "Goro, Mountain Titan", 2, 90_000, 6e9, rgb(110, 85, 60), rgb(200, 180, 140), rgb(255, 200, 120), 1.3),
	c("Kaito", "Kaito, Lightning Fang", 2, 400_000, 9e10, rgb(250, 220, 60), rgb(30, 30, 40), rgb(255, 255, 140), 1.3),
	c("Shiro", "Shiro, Celestial Fox", 2, 2_000_000, 1.5e12, rgb(250, 250, 250), rgb(255, 120, 60), rgb(255, 180, 120), 1.35),
	c("Ryujin", "Ryujin, Storm Dragon Lord", 2, 1e7, 3e13, rgb(30, 120, 200), rgb(255, 215, 0), rgb(80, 220, 255), 1.45),
	-- World 3: Void Citadel
	c("Kuro", "Kuro, Void Walker", 3, 8e7, 3e14, rgb(30, 20, 40), rgb(170, 90, 255), rgb(170, 90, 255), 1.45),
	c("Hikari", "Hikari, Star Priestess", 3, 5e8, 6e15, rgb(255, 245, 200), rgb(255, 200, 80), rgb(255, 250, 180), 1.45),
	c("Zenon", "Zenon, Rift Breaker", 3, 3e9, 1.2e17, rgb(60, 255, 220), rgb(20, 20, 30), rgb(60, 255, 220), 1.5),
	c("Akuma", "Akuma, Demon Sovereign", 3, 2e10, 2.5e18, rgb(120, 0, 0), rgb(255, 80, 0), rgb(255, 60, 30), 1.55),
	c("Seraph", "Seraph, Fallen Angel", 3, 1.5e11, 5e19, rgb(240, 240, 255), rgb(60, 60, 80), rgb(220, 220, 255), 1.6),
	c("Mugen", "Mugen, the Infinite", 3, 1e12, 1e21, rgb(10, 10, 10), rgb(255, 255, 255), rgb(255, 255, 255), 1.75),
}

return table.freeze(Characters)
