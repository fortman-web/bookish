--!nonstrict
-- Toast notifications (bottom-centre stack) and the result-code messages.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Format = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Format"))

local Toast = {}

local holder: Frame? = nil
local announceHolder: Frame? = nil

local KIND_COLOR = {
	info = Kit.Colors.Blue,
	good = Kit.Colors.Good,
	bad = Kit.Colors.Bad,
	rare = Kit.Colors.Pink,
}

-- Friendly text for server result codes.
local MESSAGES: { [string]: (any) -> string } = {
	NotReady = function()
		return "Still loading your data..."
	end,
	NotEnoughWins = function(d)
		return if d and d.cost then `Not enough Wins! You need {Format.Number(d.cost)}.` else "Not enough Wins!"
	end,
	NotEnoughAura = function(d)
		return if d and d.cost then `You need {Format.Number(d.cost)} Aura to rebirth.` else "Not enough Aura!"
	end,
	WorldLocked = function()
		return "That world is still locked."
	end,
	CheckpointLocked = function()
		return "You have not reached that checkpoint yet."
	end,
	MaxCharacter = function()
		return "You own every character!"
	end,
	MaxLevel = function()
		return "Already at max level."
	end,
	StorageFull = function(d)
		return `Pet storage full ({d and d.storage or "?"}). Delete pets or upgrade storage.`
	end,
	SlotsFull = function(d)
		return `All {d and d.slots or ""} slots are in use. Unequip one first.`
	end,
	TooFar = function()
		return "Walk up to the egg to hatch it."
	end,
	NotOwned = function()
		return "You do not own that."
	end,
	AlreadyClaimed = function()
		return "Already claimed."
	end,
	NotYet = function(d)
		return if d and d.wait then `Ready in {Format.Time(d.wait)}.` else "Not ready yet."
	end,
	JoinGroup = function()
		return "Join our community (group) to unlock the Auto Clicker!"
	end,
	NotAvailable = function()
		return "Coming soon!"
	end,
	AlreadyOwned = function()
		return "You already own this."
	end,
	TooFast = function()
		return "Slow down a little!"
	end,
	Busy = function()
		return "One moment..."
	end,
	NetworkError = function()
		return "Connection problem. Try again."
	end,
}

function Toast.Mount(screenGui: ScreenGui)
	holder = Kit.new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(520, 260),
		ZIndex = 20,
		Parent = screenGui,
	}, {
		Kit.new("UIListLayout", {
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	announceHolder = Kit.new("Frame", {
		Name = "Announcements",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(700, 120),
		ZIndex = 20,
		Parent = screenGui,
	}, {
		Kit.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4) }),
	})
end

local order = 0

function Toast.Show(text: string, kind: string?)
	if not holder then
		return
	end
	order += 1
	local color = KIND_COLOR[kind or "info"] or Kit.Colors.Blue
	local frame = Kit.new("Frame", {
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(500, 44),
		LayoutOrder = order,
		ZIndex = 20,
		Parent = holder,
	}, { Kit.Corner(12), Kit.Stroke(3), Kit.Gradient(Kit.Lighten(color, 0.1), Kit.Darken(color, 0.15)) })
	Kit.Label({ Parent = frame, Text = text, Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), ZIndex = 21, MaxTextSize = 24 })
	Kit.Pop(frame)
	if kind == "rare" then
		Kit.Sound("Rare", 0.7)
	elseif kind == "good" then
		Kit.Sound("Reward", 0.5)
	elseif kind == "bad" then
		Kit.Sound("Error", 0.4)
	end
	-- Keep at most 4 on screen.
	local count = 0
	for _, child in holder:GetChildren() do
		if child:IsA("Frame") then
			count += 1
		end
	end
	if count > 4 then
		local oldest, oldestOrder = nil, math.huge
		for _, child in holder:GetChildren() do
			if child:IsA("Frame") and child.LayoutOrder < oldestOrder then
				oldest, oldestOrder = child, child.LayoutOrder
			end
		end
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(if kind == "rare" then 5 else 3, function()
		if frame.Parent then
			Kit.Tween(frame, { BackgroundTransparency = 1 }, 0.3)
			task.wait(0.3)
			frame:Destroy()
		end
	end)
end

function Toast.Announce(text: string, color: Color3?)
	if not announceHolder then
		return
	end
	local label = Kit.Label({
		Parent = announceHolder,
		Text = text,
		TextColor3 = color or Kit.Colors.Wins,
		Size = UDim2.new(1, 0, 0, 34),
		MaxTextSize = 30,
		StrokeThickness = 2.5,
	})
	Kit.Pop(label)
	task.delay(6, function()
		label:Destroy()
	end)
end

-- Shows the message for a failed Net result. Returns result.ok.
function Toast.Result(result: { ok: boolean, code: string, data: any? }): boolean
	if result.ok then
		return true
	end
	local fn = MESSAGES[result.code]
	Toast.Show(if fn then fn(result.data) else "Something went wrong.", "bad")
	return false
end

return Toast
