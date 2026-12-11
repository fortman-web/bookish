--!nonstrict
-- Toasts (Stud UI notice bars under the HUD top bar) and announcements (big
-- stroked text, upper centre). Each toast kind has a colour and a glyph (i,
-- tick, !, star), so it never depends on colour alone. Also maps server result
-- codes to friendly messages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)
local Stud = require(script.Parent.Stud)
local Format = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Format"))

local Theme = Ui.Theme
local P = Ui.P

local Toast = {}

local announceHolder: Frame? = nil

local KINDS = {
	info = { notice = "dark", glyph = "i" },
	good = { notice = "green", glyph = "\u{2713}" },
	bad = { notice = "red", glyph = "!" },
	rare = { notice = "purple", glyph = "\u{2605}" },
}

-- Friendly text for server result codes.
local MESSAGES: { [string]: (any) -> string } = {
	NotReady = function()
		return "Still loading your data..."
	end,
	NotEnoughWins = function(d)
		return if d and d.cost then `Not enough Wins! You need {Format.Number(d.cost)}.` else "Not enough Wins!"
	end,
	NeedLevel = function(d)
		return if d and d.level then `Reach Level {d.level} to rebirth.` else "Your Level is too low to rebirth."
	end,
	NotEnoughAura = function(d)
		return if d and d.cost then `You need {Format.Number(d.cost)} Aura to rebirth.` else "Not enough Aura!"
	end,
	WorldLocked = function()
		return "That world is still locked."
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
	NeedPass = function()
		return "You need the game pass for that."
	end,
	Restricted = function()
		return "This item is not available for your account."
	end,
	InvalidCode = function()
		return "That code does not exist or has expired."
	end,
	CodeUsed = function()
		return "You already redeemed that code."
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

function Toast.Mount()
	Stud.start()
	local gui = Ui.new("ScreenGui", {
		Name = "Toasts",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		DisplayOrder = 60,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	announceHolder = Ui.new("Frame", {
		Name = "Announcements",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.3, 0),
		Size = UDim2.fromOffset(760, 140),
		Parent = gui,
	}, {
		Ui.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local scale = Ui.new("UIScale", { Parent = announceHolder })
	Stud.onScale(function(value: number)
		scale.Scale = value
	end)
end

local order = 0

-- Toasts are Stud UI notice bars under the top bar (max 3, newest on top).
-- Each kind has its own colour and a leading glyph, so it never relies on colour alone.
function Toast.Show(text: string, kind: string?)
	local spec = KINDS[kind or "info"] or KINDS.info
	Stud.start().Controller.notify(`{spec.glyph}  {text}`, spec.notice, if kind == "rare" then 5 else 3.2)
	if kind == "rare" then
		Ui.sound("Rare", 0.7)
	elseif kind == "good" then
		Ui.sound("Reward", 0.5)
	elseif kind == "bad" then
		Ui.sound("Error", 0.4)
	end
end

function Toast.Announce(text: string, color: Color3?)
	local stack = announceHolder
	if not stack then
		return
	end
	order += 1
	local label = Stud.C.Text("title", text, {
		color = color or Stud.Theme.Palette.gold,
		size = UDim2.new(1, 0, 0, 46),
		order = order,
		parent = stack,
	})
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
