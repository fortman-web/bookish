--!strict
-- Daily login rewards (7-day streak, resets at 00:00 UTC) and playtime
-- gifts (per session). Wins rewards scale with the best room the player has
-- reached, so they stay useful from minute one to the last world.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Server = ServerScriptService:WaitForChild("Server")
local GameData = require(Server.Services.GameData)
local Notify = require(Server.Services.Notify)

local RewardsConfig = Config.Rewards
local T = Net.T

local Rewards = {}

local sessions: { [Player]: { started: number, claimed: { [number]: boolean } } } = {}
local giftPush: Net.Push? = nil

-- Pure daily maths lives in Formula (shared with the client's display).
Rewards.DayIndex = Formula.DayIndex
Rewards.DailyStatus = Formula.DailyStatus

-- Remotes do not carry sparse number keys reliably: send a plain array.
local function claimedList(claimed: { [number]: boolean }): { number }
	local list = {}
	for index in claimed do
		table.insert(list, index)
	end
	table.sort(list)
	return list
end

---------------------------------------------------------------------------
-- Granting
---------------------------------------------------------------------------

local function grant(player: Player, data: { [string]: any }, list: { any }): { string }
	local lines = {}
	for _, reward in list do
		if reward.kind == "Wins" then
			local amount = reward.rooms * Formula.BestRoomWins(data)
			GameData.AddWins(player, data, amount)
			table.insert(lines, `+{Format.Number(amount)} Wins`)
		elseif reward.kind == "Boost" then
			GameData.AddBoost(data, reward.boost, reward.seconds)
			table.insert(lines, `{Config.Balance.BoostKinds[reward.boost].name} for {Format.Time(reward.seconds)}`)
		elseif reward.kind == "TitleRolls" then
			data.FreeRolls += reward.rolls
			table.insert(lines, `{reward.rolls} free title rolls`)
		end
	end
	GameData.Changed(player, true)
	return lines
end

function Rewards.ClaimDaily(player: Player): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local today = Rewards.DayIndex(os.time())
	local can, day = Rewards.DailyStatus(data.Daily, today)
	if not can then
		return Net.fail("AlreadyClaimed", { nextIn = (today + 1) * 86400 + RewardsConfig.DailyResetOffsetSeconds - os.time() })
	end
	-- Mark first, then grant, all in one synchronous block.
	data.Daily.Streak = day
	data.Daily.LastDay = today
	local lines = grant(player, data, RewardsConfig.Daily[day].rewards)
	Notify.Send(player, `Day {day} reward: {table.concat(lines, ", ")}`, "good")
	return Net.ok({ day = day })
end

function Rewards.ClaimGift(player: Player, index: number): Net.Result
	local data = GameData.Get(player)
	local session = sessions[player]
	if not data or not session then
		return Net.fail("NotReady")
	end
	local gift = RewardsConfig.Gifts[index]
	if session.claimed[index] then
		return Net.fail("AlreadyClaimed")
	end
	local elapsed = os.clock() - session.started
	if elapsed < gift.minutes * 60 then
		return Net.fail("NotYet", { wait = gift.minutes * 60 - elapsed })
	end
	session.claimed[index] = true
	local lines = grant(player, data, gift.rewards)
	Notify.Send(player, `Gift: {table.concat(lines, ", ")}`, "good")
	if giftPush then
		giftPush:Fire(player, { elapsed = elapsed, claimed = claimedList(session.claimed) })
	end
	return Net.ok({ index = index })
end

function Rewards.Init()
	giftPush = Net.Push("Gifts")

	Net.Handle("ClaimDaily", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = Rewards.ClaimDaily,
	})
	Net.Handle("ClaimGift", {
		rate = { burst = 5, perSecond = 2 },
		args = { T.integer(1, #RewardsConfig.Gifts) },
		handler = Rewards.ClaimGift,
	})
	Net.Handle("GetGifts", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local session = sessions[player]
			if not session then
				return Net.fail("NotReady")
			end
			return Net.ok({ elapsed = os.clock() - session.started, claimed = claimedList(session.claimed) })
		end,
	})

	GameData.Ready:Connect(function(player: Player)
		sessions[player] = { started = os.clock(), claimed = {} }
		if giftPush then
			giftPush:Fire(player, { elapsed = 0, claimed = {} })
		end
		local data = GameData.Get(player)
		if data then
			local can, day = Rewards.DailyStatus(data.Daily, Rewards.DayIndex(os.time()))
			if can then
				Notify.Send(player, `Your Day {day} daily reward is ready!`, "info", { openDaily = true })
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
	end)
end

return Rewards
