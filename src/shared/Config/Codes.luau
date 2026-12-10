--!strict
-- Redeemable codes (shop "Codes"). Matching ignores case. Each code works
-- once per player. expires is a Unix time (0 = never). Rewards: wins
-- (number), rolls (free title rolls) and boost ({ kind, seconds }).

export type Code = {
	code: string,
	expires: number,
	wins: number?,
	rolls: number?,
	boost: { kind: string, seconds: number }?,
}

local codes: { Code } = {
	{ code = "RELEASE", expires = 0, wins = 50, rolls = 3 },
	{ code = "AURA", expires = 0, boost = { kind = "Aura", seconds = 15 * 60 } },
}

local byCode: { [string]: Code } = {}
for _, c in codes do
	byCode[string.upper(c.code)] = c
end

return table.freeze({
	List = codes,
	ByCode = byCode,
	-- Shown in the shop under the CODES title.
	Hint = "Join the community group to find new codes!",
})
