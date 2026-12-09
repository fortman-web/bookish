--!nonstrict
-- Daily rewards (7-day streak, all days visible, Day 7 highlighted) and
-- playtime gifts (timers count down from when you joined).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local RewardsConfig = Config.Rewards
local Balance = Config.Balance

local RewardsPanel = {}

-- Gift timer state (server-told elapsed time + local clock).
local giftBase = 0
local giftBaseClock = os.clock()
local giftClaimed: { [number]: boolean } = {}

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

local function describeAll(list, data): string
	local parts = {}
	for _, r in list do
		table.insert(parts, describe(r, data))
	end
	return table.concat(parts, "\n")
end

local function buildDaily(body: Frame)
	local info = Kit.Label({ Parent = body, Text = "", TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, 0, 0, 24), MaxTextSize = 20 })
	local row = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -100), Parent = body }, {
		Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local cards = {}
	for i, day in RewardsConfig.Daily do
		local big = i == 7
		local card = Kit.Card({ Parent = row, LayoutOrder = i, Size = UDim2.fromOffset(if big then 130 else 88, 260), Color = if big then Kit.Darken(Kit.Colors.Wins, 0.45) else Kit.Colors.PanelLight })
		Kit.Label({ Parent = card, Text = `Day {day.day}`, Size = UDim2.new(1, -8, 0, 28), Position = UDim2.fromOffset(4, 6), MaxTextSize = 24 })
		local text = Kit.Label({ Parent = card, Text = "", TextColor3 = Kit.Colors.Wins, TextWrapped = true, Size = UDim2.new(1, -8, 0, 170), Position = UDim2.fromOffset(4, 40), MaxTextSize = 16 })
		local state = Kit.Label({ Parent = card, Text = "", Size = UDim2.new(1, -8, 0, 24), Position = UDim2.new(0, 4, 1, -32), MaxTextSize = 18 })
		cards[i] = { card = card, text = text, state = state }
	end
	local claim = Kit.Button({ Parent = body, Text = "Claim", Color = Kit.Colors.Good, Size = UDim2.fromOffset(240, 54), Position = UDim2.new(0.5, -120, 1, -58) }, function()
		if Toast.Result(Net.Request("ClaimDaily")) then
			Kit.Sound("Reward", 0.7)
		end
	end)
	return function()
		local data = Store.data
		if not data then
			return
		end
		local today = Formula.DayIndex(Store.ServerTime())
		local can, day = Formula.DailyStatus(data.Daily, today)
		local nextReset = (today + 1) * 86400 + RewardsConfig.DailyResetOffsetSeconds - Store.ServerTime()
		info.Text = if can then `Day {day} is ready! Come back every day - missing a day restarts at Day 1.` else `Next reward in {Format.Time(nextReset)}`
		for i, entry in cards do
			entry.text.Text = describeAll(RewardsConfig.Daily[i].rewards, data)
			if (can and i < day) or (not can and i <= day) then
				entry.state.Text = "Claimed"
				entry.state.TextColor3 = Kit.Colors.Good
			elseif can and i == day then
				entry.state.Text = "READY"
				entry.state.TextColor3 = Kit.Colors.Wins
			else
				entry.state.Text = "Locked"
				entry.state.TextColor3 = Kit.Colors.Muted
			end
			entry.card.BackgroundTransparency = if can and i == day then 0 else 0.15
		end
		Kit.SetButtonColor(claim, if can then Kit.Colors.Good else Kit.Colors.Locked)
		claim.Text = if can then `Claim Day {day}` else "Come back tomorrow"
	end
end

local function buildGifts(body: Frame)
	local grid = Kit.Grid(body, UDim2.fromOffset(160, 150))
	local cards = {}
	for i in RewardsConfig.Gifts do
		local card = Kit.Card({ Parent = grid, LayoutOrder = i })
		local text = Kit.Label({ Parent = card, Text = "", TextColor3 = Kit.Colors.Wins, TextWrapped = true, Size = UDim2.new(1, -10, 0, 60), Position = UDim2.fromOffset(5, 8), MaxTextSize = 18 })
		local button = Kit.Button({ Parent = card, Text = "", Size = UDim2.new(1, -16, 0, 44), Position = UDim2.new(0, 8, 1, -52), MaxTextSize = 20 }, function()
			local result = Net.Request("ClaimGift", i)
			if Toast.Result(result) then
				giftClaimed[i] = true
				Windows.RefreshOpen()
			end
		end)
		cards[i] = { text = text, button = button }
	end
	local function refresh()
		local data = Store.data
		local elapsed = giftBase + (os.clock() - giftBaseClock)
		for i, entry in cards do
			local gift = RewardsConfig.Gifts[i]
			entry.text.Text = describeAll(gift.rewards, data)
			local left = gift.minutes * 60 - elapsed
			if giftClaimed[i] then
				entry.button.Text = "Claimed"
				Kit.SetButtonColor(entry.button, Kit.Colors.Locked)
			elseif left <= 0 then
				entry.button.Text = "Claim!"
				Kit.SetButtonColor(entry.button, Kit.Colors.Good)
			else
				entry.button.Text = Format.Time(left)
				Kit.SetButtonColor(entry.button, Kit.Colors.Blue)
			end
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			if Windows.IsOpen("Gifts") then
				refresh()
			end
		end
	end)
	return refresh
end

-- Number of gifts ready to claim (for the HUD badge).
function RewardsPanel.GiftsReady(): number
	local elapsed = giftBase + (os.clock() - giftBaseClock)
	local n = 0
	for i, gift in RewardsConfig.Gifts do
		if not giftClaimed[i] and gift.minutes * 60 <= elapsed then
			n += 1
		end
	end
	return n
end

function RewardsPanel.Register()
	Windows.Register("Daily", "Daily Rewards", Kit.Colors.Wins, buildDaily, UDim2.fromOffset(820, 420))
	Windows.Register("Gifts", "Playtime Gifts", Color3.fromRGB(255, 120, 120), buildGifts, UDim2.fromOffset(740, 420))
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
end

return RewardsPanel
