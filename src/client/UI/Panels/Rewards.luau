--!nonstrict
-- REWARDS: two windows with their own top-bar buttons.
--   Daily Rewards (calendar, right of Rebirths): the 7-day login streak, days
--   1-4 on the top row, then 5, 6 and a double-width featured Day 7.
--   Playtime Rewards (gift, left of Wins): one card per gift with a countdown.
-- Timers tick only while a window is open. Each button gets a "!" when ready.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local C = Ui.C
local P = Ui.P
local SP = Ui.SP

local RewardsConfig = Config.Rewards
local Balance = Config.Balance

local Rewards = {}

-- Gift timer state (server-told elapsed time + local clock).
local giftBase = 0
local giftBaseClock = os.clock()
local giftClaimed: { [number]: boolean } = {}

local function giftElapsed(): number
	return giftBase + (os.clock() - giftBaseClock)
end

local ICON = { Wins = "wins", Boost = "boost", TitleRolls = "roll" }

local function describe(reward, data): string
	if reward.kind == "Wins" then
		local amount = if data then reward.rooms * Formula.BestRoomWins(data) else 0
		return `{Format.Number(amount)} Wins`
	elseif reward.kind == "Boost" then
		return `{Balance.BoostKinds[reward.boost].name} {Format.Time(reward.seconds)}`
	elseif reward.kind == "TitleRolls" then
		return `{reward.rolls} Title Rolls`
	end
	return "?"
end

-- Short amount for the card, and the icon.
local function headline(list, data): (string, string)
	if #list > 1 then
		return `{#list} REWARDS`, "gift"
	end
	local r = list[1]
	if r.kind == "Wins" then
		return Format.Number(if data then r.rooms * Formula.BestRoomWins(data) else 0), "wins"
	elseif r.kind == "Boost" then
		return Format.Time(r.seconds), "boost"
	end
	return `{r.rolls} ROLLS`, ICON[r.kind] or "gift"
end

-- setState only on change: re-setting "claim" would restart its glow loop.
local function setCardState(card, state: string)
	if card.button.getState() ~= state then
		card.setState(state)
	end
end

local function describeAll(list, data): string
	local parts = {}
	for _, r in list do
		table.insert(parts, describe(r, data))
	end
	return table.concat(parts, ", ")
end

function Rewards.GiftsReady(): number
	local elapsed = giftElapsed()
	local n = 0
	for i, gift in RewardsConfig.Gifts do
		if not giftClaimed[i] and gift.minutes * 60 <= elapsed then
			n += 1
		end
	end
	return n
end

local function dailyReady(): boolean
	local data = Store.data
	if not data then
		return false
	end
	return (Formula.DailyStatus(data.Daily, Formula.DayIndex(Store.ServerTime())))
end

-- Daily login streak ------------------------------------------------------
local function buildDaily(window)
	local body = window.body
	local dailyInfo = Ui.text("body", "", { color = P.textMid, size = UDim2.new(1, 0, 0, 24), layoutOrder = 1, parent = body })
	local rowA = Ui.row(body, 180, 2)
	local rowB = Ui.row(body, 180, 3)
	local dayCards = {}
	for i, day in RewardsConfig.Daily do
		local amount, icon = headline(day.rewards, nil)
		local big = i == #RewardsConfig.Daily
		dayCards[i] = C.RewardCard({
			title = `DAY {day.day}`,
			amount = amount,
			icon = icon,
			state = "locked",
			featured = big,
			tag = "BIG REWARD",
			size = UDim2.fromOffset(if big then 324 else 156, 180),
			layoutOrder = i,
			window = window,
			parent = if i <= 4 then rowA else rowB,
			onActivated = function(state)
				if state == "claim" then
					if Toast.Result(Net.Request("ClaimDaily")) then
						Ui.sound("Reward", 0.7)
					end
				end
			end,
		})
	end
	local dailyDetail = Ui.text("caption", "", { color = P.textLow, wrap = true, size = UDim2.new(1, 0, 0, 36), layoutOrder = 4, parent = body })
	Ui.text("caption", "Come back every day. Missing a day restarts the streak at Day 1.", { color = P.textLow, size = UDim2.new(1, 0, 0, 20), layoutOrder = 5, parent = body })

	return function()
		local data = Store.data
		if not data then
			return
		end
		local today = Formula.DayIndex(Store.ServerTime())
		local can, day = Formula.DailyStatus(data.Daily, today)
		local nextReset = (today + 1) * 86400 + RewardsConfig.DailyResetOffsetSeconds - Store.ServerTime()
		dailyInfo.Text = if can then `Day {day} is ready to claim!` else `Next reward in {Format.Time(nextReset)}`
		dailyDetail.Text = `Day {day}: {describeAll(RewardsConfig.Daily[day].rewards, data)}`
		for i, card in dayCards do
			local amount = headline(RewardsConfig.Daily[i].rewards, data)
			card.setAmount(amount)
			if (can and i < day) or (not can and i <= day) then
				setCardState(card, "claimed")
			elseif can and i == day then
				setCardState(card, "claim")
			else
				setCardState(card, "locked")
			end
		end
		Menus.SetBadge("Daily", can)
	end
end

-- Playtime gifts ----------------------------------------------------------
local function buildPlaytime(window)
	local body = window.body
	Ui.text("body", "Gifts unlock the longer you play this session.", { color = P.textMid, size = UDim2.new(1, 0, 0, 24), layoutOrder = 1, parent = body })
	local giftGrid = Ui.grid(body, Vector2.new(156, 196), 2)
	local giftCards = {}
	local refresh
	for i, gift in RewardsConfig.Gifts do
		local amount, icon = headline(gift.rewards, nil)
		giftCards[i] = C.RewardCard({
			title = `{gift.minutes} MIN`,
			amount = amount,
			icon = icon,
			state = "locked",
			layoutOrder = i,
			window = window,
			parent = giftGrid,
			onActivated = function(state)
				if state ~= "claim" then
					return
				end
				local result = Net.Request("ClaimGift", i)
				if Toast.Result(result) then
					giftClaimed[i] = true
					Ui.sound("Reward", 0.6)
					refresh()
				end
			end,
		})
	end

	refresh = function()
		local data = Store.data
		if not data then
			return
		end
		local elapsed = giftElapsed()
		for i, card in giftCards do
			local gift = RewardsConfig.Gifts[i]
			card.setAmount((headline(gift.rewards, data)))
			local left = gift.minutes * 60 - elapsed
			if giftClaimed[i] then
				setCardState(card, "claimed")
			elseif left <= 0 then
				setCardState(card, "claim")
			else
				setCardState(card, "locked")
				card.button.button.setText(Format.Time(left))
			end
		end
		Menus.SetBadge("Playtime", Rewards.GiftsReady() > 0)
	end
	return refresh
end

function Rewards.Register()
	-- Playtime sits left of the Wins display, Daily right of Rebirths (top bar).
	local playtime = Menus.Define({
		name = "Playtime",
		title = "Playtime Rewards",
		theme = "playtime",
		icon = "gift",
		size = Vector2.new(720, 560),
		hud = { label = "Playtime", icon = "gift", side = "topbar", order = 0 },
		build = buildPlaytime,
	})
	local daily = Menus.Define({
		name = "Daily",
		title = "Daily Rewards",
		theme = "daily",
		icon = "daily",
		size = Vector2.new(720, 620), -- room for both card rows and the streak lines (no scrolling)
		hud = { label = "Daily", icon = "daily", side = "topbar", order = 4 },
		build = buildDaily,
	})
	Net.On("Gifts", function(state)
		giftBase = state.elapsed or 0
		giftBaseClock = os.clock()
		table.clear(giftClaimed)
		for _, index in state.claimed or {} do
			giftClaimed[index] = true
		end
	end)
	task.spawn(function()
		local result = Net.Request("GetGifts")
		if result.ok then
			giftBase = result.data.elapsed or 0
			giftBaseClock = os.clock()
			for _, index in result.data.claimed or {} do
				giftClaimed[index] = true
			end
		end
	end)
	-- Timers tick while open; the badges are checked every few seconds.
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(1)
			tick += 1
			for _, entry in { { "Playtime", playtime }, { "Daily", daily } } do
				if Menus.IsOpen(entry[1]) and entry[2].refresh and Store.ready then
					entry[2].refresh()
				end
			end
			if tick % 5 == 0 then
				if not Menus.IsOpen("Daily") then
					Menus.SetBadge("Daily", dailyReady())
				end
				if not Menus.IsOpen("Playtime") then
					Menus.SetBadge("Playtime", Rewards.GiftsReady() > 0)
				end
			end
		end
	end)
end

return Rewards
