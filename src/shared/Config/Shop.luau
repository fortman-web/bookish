--!strict
-- Robux items. Replace every id = 0 with your real Game Pass / Developer
-- Product ids (Creator Dashboard). Items with id 0 are shown as "Coming soon"
-- and can never be prompted.
--
-- Compliance: nothing here sells Wins, eggs, title rolls or luck. That keeps
-- eggs and titles free-currency rolls (not paid random items). Keep it that
-- way, or route those purchases through Policy.CanBuyPaidRandom first.

export type Pass = { key: string, id: number, name: string, description: string, robuxHint: number }
export type Product = {
	key: string,
	id: number,
	name: string,
	description: string,
	robuxHint: number,
	boost: string, -- Boost kind granted
	seconds: number,
}

local Passes: { Pass } = {
	{ key = "DoubleAura", id = 0, name = "2x Aura", description = "Permanently doubles all Aura you gain.", robuxHint = 199 },
	{ key = "ExtraPets", id = 0, name = "+2 Pet Slots", description = "Equip 2 more pets at once.", robuxHint = 249 },
	{ key = "VIP", id = 0, name = "VIP", description = "VIP tag, gold name and x1.25 Aura.", robuxHint = 299 },
	{ key = "FastAttack", id = 0, name = "Fast Attack", description = "Your characters attack 25% faster.", robuxHint = 149 },
}

local Products: { Product } = {
	{ key = "AuraBoost30", id = 0, name = "2x Aura (30 min)", description = "Double Aura for 30 minutes.", robuxHint = 49, boost = "Aura", seconds = 30 * 60 },
	{ key = "AuraBoost3h", id = 0, name = "2x Aura (3 hours)", description = "Double Aura for 3 hours.", robuxHint = 199, boost = "Aura", seconds = 3 * 3600 },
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
	VIPAura = 1.25,
	FastAttackSpeed = 0.25,
})
