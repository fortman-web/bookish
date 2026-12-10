--!nonstrict
-- REBIRTH (theme Orchid). NOW -> NEXT multiplier, Aura progress, what resets
-- and what stays, and one REBIRTH slab with a confirm step (first tap turns it
-- red with TAP TO CONFIRM for 3 seconds). The server checks the cost.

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

local C = Ui.C
local P = Ui.P
local S = Ui.S

local player = Players.LocalPlayer

local Rebirth = {}

local CONFIRM_SECONDS = 3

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
	Ui.text("caption", "Rebirthing resets your Aura to 0. You keep Wins, heroes, pets, titles, items and upgrades.", {
		color = P.textMid,
		wrap = true,
		size = UDim2.new(1, 0, 0, 40),
		layoutOrder = 4,
		parent = body,
	})
	local actions = Ui.row(body, S.buttonH + 16, 5)

	local confirming = false
	local busy = false
	local token = 0
	local button
	local refresh

	local function endConfirm()
		confirming = false
		button.setState("locked") -- resets the role and text; refresh picks the real state
		refresh()
	end

	button = C.StateButton({
		state = "locked",
		texts = { claim = "REBIRTH", locked = "NEED AURA", pending = "..." },
		icons = { claim = "rebirth" },
		size = UDim2.fromOffset(300, S.buttonH),
		window = window,
		parent = actions,
		onActivated = function(state)
			if state ~= "claim" then
				return
			end
			if not confirming then
				confirming = true
				token += 1
				local mine = token
				button.button.setRole("danger")
				button.button.setText("TAP TO CONFIRM")
				task.delay(CONFIRM_SECONDS, function()
					if confirming and mine == token then
						endConfirm()
					end
				end)
				return
			end
			confirming = false
			busy = true
			token += 1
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
	window.defaultSelection = button.button.hit

	refresh = function()
		local rebirths = player:GetAttribute("Rebirths") or 0
		local have = Store.Aura()
		local need = Formula.RebirthCost(rebirths)
		compare.setTiers(
			{ title = `Rebirth {rebirths}`, value = `x{Format.Number(Formula.RebirthMultiplier(rebirths))}`, caption = "Aura multiplier" },
			{ title = `Rebirth {rebirths + 1}`, value = `x{Format.Number(Formula.RebirthMultiplier(rebirths + 1))}`, caption = "Aura multiplier" }
		)
		progress.setValue(math.clamp(have / need, 0, 1), Menus.IsOpen("Rebirth"))
		progress.setText(`{Format.Number(have)} / {Format.Number(need)} AURA`)
		unlock.Text = unlocksAt(rebirths + 1) or ""
		if not confirming and not busy then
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
	Menus.SetBadge("Rebirth", Store.Aura() >= Formula.RebirthCost(rebirths))
end

function Rebirth.Register()
	Menus.Define({
		name = "Rebirth",
		title = "Rebirth",
		theme = "rebirth",
		icon = "rebirth",
		size = Vector2.new(720, 520),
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
