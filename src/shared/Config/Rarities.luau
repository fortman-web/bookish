--!strict
-- Shared rarity ladder for pets, titles and artifacts (ascending).

export type Rarity = { name: string, rank: number, color: Color3, lucky: boolean }

local rgb = Color3.fromRGB

local list: { Rarity } = {
	{ name = "Common", rank = 1, color = rgb(190, 190, 190), lucky = false },
	{ name = "Uncommon", rank = 2, color = rgb(90, 220, 90), lucky = false },
	{ name = "Rare", rank = 3, color = rgb(70, 150, 255), lucky = true },
	{ name = "Epic", rank = 4, color = rgb(180, 80, 255), lucky = true },
	{ name = "Legendary", rank = 5, color = rgb(255, 190, 40), lucky = true },
	{ name = "Mythical", rank = 6, color = rgb(255, 60, 90), lucky = true },
	{ name = "Secret", rank = 7, color = rgb(40, 255, 230), lucky = true },
}

local byName: { [string]: Rarity } = {}
for _, r in list do
	byName[r.name] = r
end

return table.freeze({
	List = table.freeze(list),
	ByName = table.freeze(byName),
})
