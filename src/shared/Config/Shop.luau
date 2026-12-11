--!strict
-- Robux items. Replace every id = 0 with your real Game Pass / Developer
-- Product ids (Creator Dashboard). Items with id 0 are shown as "Coming soon"
-- and can never be prompted.
--
-- Compliance: nothing here sells Wins, title rolls or luck, so the Wins eggs
-- and titles stay free-currency rolls. The one paid random item is the Robux
-- egg (Featured): its odds are shown before purchase and Monetization refuses
-- it for players whose PolicyService policy restricts paid random items.

export type Pass = { key: string, id: number, name: string, description: string, robuxHint: number }
export type Product = {
	key: string,
	id: number,
	name: string,
	description: string,
	robuxHint: number,
	boost: string?, -- Boost kind granted ...
	seconds: number?, -- ... for this long
	egg: string?, -- or: hatch this Robux egg (Pets.PaidEggs) ...
	count: number?, -- ... this many times
}

local Passes: { Pass } = {
	{ key = "DoubleAura", id = 0, name = "2x Aura", description = "Permanently doubles all Aura you gain.", robuxHint = 199 },
	{ key = "ExtraPets", id = 0, name = "+2 Pet Slots", description = "Equip 2 more pets at once.", robuxHint = 249 },
	{ key = "VIP", id = 0, name = "VIP", description = "VIP tag, gold name and x1.25 Aura.", robuxHint = 299 },
	{ key = "FastAttack", id = 0, name = "Fast Attack", description = "Your characters attack 25% faster.", robuxHint = 149 },
	{ key = "OPAutoClicker", id = 0, name = "OP Auto Clicker", description = "Auto clicks 3x faster than the free Auto Clicker.", robuxHint = 39 },
	{ key = "AutoRebirth", id = 0, name = "Auto Rebirth", description = "Rebirths for you as soon as you have enough Aura. Turn it on or off any time.", robuxHint = 149 },
}

local Products: { Product } = {
	{ key = "AuraBoost30", id = 0, name = "2x Aura (30 min)", description = "Double Aura for 30 minutes.", robuxHint = 49, boost = "Aura", seconds = 30 * 60 },
	{ key = "AuraBoost1h", id = 0, name = "2x Aura (1 hour)", description = "Double Aura for 1 hour.", robuxHint = 99, boost = "Aura", seconds = 3600 },
	{ key = "AuraBoost3h", id = 0, name = "2x Aura (3 hours)", description = "Double Aura for 3 hours.", robuxHint = 199, boost = "Aura", seconds = 3 * 3600 },
	{ key = "CelestialEgg1", id = 0, name = "1 Egg", description = "Hatch 1 Celestial Egg.", robuxHint = 149, egg = "CelestialEgg", count = 1 },
	{ key = "CelestialEgg3", id = 0, name = "3 Eggs", description = "Hatch 3 Celestial Eggs.", robuxHint = 349, egg = "CelestialEgg", count = 3 },
	{ key = "CelestialEgg10", id = 0, name = "10 Eggs", description = "Hatch 10 Celestial Eggs.", robuxHint = 799, egg = "CelestialEgg", count = 10 },
}

local passByKey: { [string]: Pass } = {}
for _, p in Passes do
	passByKey[p.key] = p
end
local productByKey: { [string]: Product } = {}
for _, p in Products do
	productByKey[p.key] = p
end

return table.freeze({
	Passes = Passes,
	Products = Products,
	PassByKey = passByKey,
	ProductByKey = productByKey,
	-- Shop "Featured" banner: a limited Robux egg. endsAt is a Unix time (0 = no
	-- countdown, always on sale). Buttons left to right.
	Featured = {
		egg = "CelestialEgg",
		tagline = "Exclusive pets with huge Aura!",
		endsAt = 0,
		products = { "CelestialEgg10", "CelestialEgg3", "CelestialEgg1" },
	},
	VIPAura = 1.25,
	FastAttackSpeed = 0.25,
})
