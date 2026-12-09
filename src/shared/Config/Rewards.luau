--!strict
-- Daily login rewards (7-day cycle) and playtime gifts (per session).
--
-- Reward kinds:
--   Wins        amount = rooms x (value of the best room the player has reached)
--               so the reward stays useful at every stage of the game
--   Boost       kind (Aura | Wins | Luck), seconds
--   TitleRolls  free title rolls (cost nothing, normal odds)
--
-- Daily resets at 00:00 UTC. Missing a day restarts the streak at Day 1.

export type Reward = {
	kind: string,
	rooms: number?,
	boost: string?,
	seconds: number?,
	rolls: number?,
}

export type DailyDay = { day: number, rewards: { Reward } }
export type Gift = { minutes: number, rewards: { Reward } }

local Daily: { DailyDay } = {
	{ day = 1, rewards = { { kind = "Wins", rooms = 3 } } },
	{ day = 2, rewards = { { kind = "Boost", boost = "Aura", seconds = 15 * 60 } } },
	{ day = 3, rewards = { { kind = "TitleRolls", rolls = 25 } } },
	{ day = 4, rewards = { { kind = "Wins", rooms = 10 } } },
	{ day = 5, rewards = { { kind = "Boost", boost = "Luck", seconds = 30 * 60 } } },
	{ day = 6, rewards = { { kind = "TitleRolls", rolls = 75 }, { kind = "Boost", boost = "Wins", seconds = 20 * 60 } } },
	{
		day = 7,
		rewards = {
			{ kind = "Wins", rooms = 40 },
			{ kind = "Boost", boost = "Aura", seconds = 60 * 60 },
			{ kind = "Boost", boost = "Luck", seconds = 60 * 60 },
			{ kind = "TitleRolls", rolls = 250 },
		},
	},
}

local Gifts: { Gift } = {
	{ minutes = 3, rewards = { { kind = "Wins", rooms = 1 } } },
	{ minutes = 6, rewards = { { kind = "TitleRolls", rolls = 10 } } },
	{ minutes = 10, rewards = { { kind = "Boost", boost = "Aura", seconds = 15 * 60 } } },
	{ minutes = 15, rewards = { { kind = "Wins", rooms = 3 } } },
	{ minutes = 20, rewards = { { kind = "Boost", boost = "Luck", seconds = 15 * 60 } } },
	{ minutes = 30, rewards = { { kind = "TitleRolls", rolls = 40 } } },
	{ minutes = 45, rewards = { { kind = "Boost", boost = "Wins", seconds = 20 * 60 } } },
	{ minutes = 60, rewards = { { kind = "Wins", rooms = 10 }, { kind = "Boost", boost = "Aura", seconds = 30 * 60 } } },
	{ minutes = 90, rewards = { { kind = "TitleRolls", rolls = 120 } } },
	{ minutes = 120, rewards = { { kind = "Wins", rooms = 25 }, { kind = "Boost", boost = "Luck", seconds = 45 * 60 } } },
}

return table.freeze({
	Daily = Daily,
	Gifts = Gifts,
	DailyResetOffsetSeconds = 0, -- 0 = midnight UTC
})
