--!nonstrict
-- REBIRTH (theme Orchid). NOW -> NEXT multiplier, Level progress (rebirth N
-- needs Level 10 x N), what resets and what stays, and one REBIRTH slab (no
-- confirm step). The server checks the level. Below it: the Auto Rebirth ON/OFF toggle (Auto Rebirth game
-- pass; tapping it without the pass prompts the purchase) and a buy button
-- while the pass is not owned.

local Players = game:GetService("Players")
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
local Stud = require(UI.Stud)

local C = Ui.C
local P = Ui.P
local S = Ui.S

local player = Players.LocalPlayer

local Rebirth = {}

local AUTO_PRICE = Config.Shop.PassByKey.AutoRebirth.robuxHint

-- Training pads that a given rebirth count unlocks in the current world.
local function unlocksAt(rebirths: number): string?
	local data = Store.data
	if not data then
		return nil
	end
	for index, pad in Formula.Dummies(data.World) do
		if pad.rebirths == rebirths then
			return `Unlocks training pad {index} (x{Format.Number(pad.multiplier)} Aura)`
		end
	end
	return nil
end

local function build(window)
	local body = window.body
	local compare = C.TierCompare({
		current = { title = "", value = "", caption = "" },
		nextTier = { title = "", value = "", caption = "" },
		theme = "rebirth",
		layoutOrder = 1,
		window = window,
		parent = body,
	})
	local progress = C.ProgressBar({ role = "premium", size = UDim2.new(1, -16, 0, 34), layoutOrder = 2, parent = body })
	local unlock = Ui.text("small", "", { color = P.positive, size = UDim2.new(1, 0, 0, 24), layoutOrder = 3, parent = body })
	Ui.text("caption", "Rebirthing resets your Aura and Level (back to Level 1). You keep Wins, heroes, pets, titles, items and upgrades.", {
		color = P.textMid,
		wrap = true,
		size = UDim2.new(1, 0, 0, 40),
		layoutOrder = 4,
		parent = body,
	})
	local actions = Ui.row(body, S.buttonH + 16, 5)

	local busy = false
	local button
	local refresh

	button = C.StateButton({
		state = "locked",
		texts = { claim = "REBIRTH", locked = "NEED LEVEL", pending = "..." },
		icons = { claim = "rebirth" },
		size = UDim2.fromOffset(300, S.buttonH),
		window = window,
		parent = actions,
		onActivated = function(state)
			if state ~= "claim" or busy then
				return
			end
			busy = true
			button.setState("pending")
			local result = Net.Request("Rebirth")
			if Toast.Result(result) then
				Ui.sound("Rebirth", 0.7)
				Toast.Show(`Rebirth {result.data.rebirths}! Aura multiplier is now x{Formula.RebirthMultiplier(result.data.rebirths)}.`, "rare")
			end
			busy = false
			button.setState("locked")
			refresh()
		end,
	})

	-- Auto Rebirth: a small ON/OFF toggle, plus a buy button until the pass is owned.
	local autoRow = Ui.row(body, 54, 6, 12)
	local function ownsAuto(): boolean
		return player:GetAttribute("Pass_AutoRebirth") == true
	end
	local autoToggle
	autoToggle = Stud.C.Toggle({
		name = "AutoRebirth",
		label = "AUTO REBIRTH",
		value = player:GetAttribute("AutoRebirth") == true,
		size = UDim2.fromOffset(240, 40),
		order = 1,
		parent = autoRow,
		onChanged = function(on: boolean)
			if not ownsAuto() then
				autoToggle.set(false)
				Toast.Show("Auto Rebirth is a game pass. Get it to rebirth automatically!", "info")
				Toast.Result(Net.Request("PromptPurchase", "pass", "AutoRebirth"))
				return
			end
			local result = Net.Request("SetAutoRebirth", on)
			if not Toast.Result(result) then
				autoToggle.set(player:GetAttribute("AutoRebirth") == true)
			end
		end,
	})
	local buyAuto = Stud.C.Button({
		name = "BuyAutoRebirth",
		text = "BUY AUTO",
		icon = "rebirth",
		color = "green",
		sweep = true,
		price = `R$ {AUTO_PRICE}`,
		size = UDim2.fromOffset(210, 46),
		lip = 4,
		order = 2,
		parent = autoRow,
		onActivated = function()
			Toast.Result(Net.Request("PromptPurchase", "pass", "AutoRebirth"))
		end,
	})
	local function refreshAuto()
		buyAuto.root.Visible = not ownsAuto()
		local on = player:GetAttribute("AutoRebirth") == true
		if autoToggle.get() ~= on then
			autoToggle.set(on)
		end
	end
	refreshAuto()
	player:GetAttributeChangedSignal("Pass_AutoRebirth"):Connect(refreshAuto)
	player:GetAttributeChangedSignal("AutoRebirth"):Connect(refreshAuto)

	window.defaultSelection = button.button.hit

	refresh = function()
		local rebirths = player:GetAttribute("Rebirths") or 0
		local have = Store.Level()
		local need = Formula.RebirthLevel(rebirths)
		compare.setTiers(
			{ title = `Rebirth {rebirths}`, value = `x{Format.Number(Formula.RebirthMultiplier(rebirths))}`, caption = "Aura multiplier" },
			{ title = `Rebirth {rebirths + 1}`, value = `x{Format.Number(Formula.RebirthMultiplier(rebirths + 1))}`, caption = "Aura multiplier" }
		)
		-- Fill by Aura so the bar keeps moving inside a level; text shows levels.
		local fill = Store.Aura() / math.max(1, Formula.LevelAura(need))
		progress.setValue(math.clamp(fill, 0, 1), Menus.IsOpen("Rebirth"))
		progress.setText(`LEVEL {Format.Number(have)} / {Format.Number(need)}`)
		unlock.Text = unlocksAt(rebirths + 1) or ""
		if not busy then
			local want = if have >= need then "claim" else "locked"
			if button.getState() ~= want then
				button.setState(want)
			end
		end
	end
	return refresh
end

local function updateBadge()
	local rebirths = player:GetAttribute("Rebirths") or 0
	Menus.SetBadge("Rebirth", Formula.CanRebirth(Store.Aura(), rebirths))
end

function Rebirth.Register()
	Menus.Define({
		name = "Rebirth",
		title = "Rebirth",
		theme = "rebirth",
		icon = "rebirth",
		size = Vector2.new(720, 580),
		hud = { label = "Rebirth", icon = "rebirth", side = "left", order = 2 },
		build = build,
	})
	Store.NumbersChanged:Connect(updateBadge)
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		updateBadge()
		Menus.RefreshOpen()
	end)
end

return Rebirth
