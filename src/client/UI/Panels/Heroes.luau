--!nonstrict
-- HEROES (theme Ember). One focal action: BUY the next hero.
--   NOW -> NEXT hero comparison, a buy slab that says why it is locked,
--   then every hero as a card with its state (ACTIVE, OWNED, NEXT, LOCKED).
-- Heroes are bought in order; the server checks price and world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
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

local Heroes = {}

local function shortName(name: string): string
	return string.match(name, "^([^,]+)") or name
end

local function epithet(name: string): string
	return string.match(name, ",%s*(.+)$") or ""
end

local function build(window)
	local body = window.body
	C.SectionHeader("Next hero", "heroes", 1, body)
	local compare = C.TierCompare({
		current = { title = "", value = "", caption = "" },
		nextTier = { title = "", value = "", caption = "" },
		theme = "heroes",
		height = 168,
		layoutOrder = 2,
		window = window,
		parent = body,
	})

	local actions = Ui.row(body, S.buttonH + 8, 3)
	local busy = false
	local buy = C.Button({
		text = "BUY",
		icon = "wins",
		role = "locked",
		purchase = true,
		size = UDim2.fromOffset(280, S.buttonH),
		parent = actions,
		onActivated = function()
			if busy then
				return
			end
			busy = true
			local data = Store.data
			local nextHero = data and Config.Characters[data.Character + 1]
			local result = Net.Request("BuyCharacter")
			if Toast.Result(result) and nextHero then
				Ui.sound("Purchase", 0.6)
				Toast.Show(`{shortName(nextHero.name)} joined you!`, "rare")
			end
			busy = false
		end,
	})
	window.defaultSelection = buy.hit
	local hint = Ui.text("caption", "Heroes follow you and smash walls. Your best hero sets your Aura per click.", {
		color = P.textLow,
		wrap = true,
		size = UDim2.new(1, 0, 0, 22),
		layoutOrder = 4,
		parent = body,
	})
	hint.TextTruncate = Enum.TextTruncate.AtEnd

	C.SectionHeader("All heroes", "heroes", 5, body)
	local grid = Ui.grid(body, Vector2.new(156, 206), 6)
	local cards = {}
	for index, hero in Config.Characters do
		local card = C.Card({ size = UDim2.fromOffset(156, 206), layoutOrder = index, parent = grid })
		local portrait = Ui.portrait({ key = "hero_" .. hero.id, text = Ui.initials(hero.name), color = hero.primary, size = 72, layoutOrder = 1, parent = card.content })
		Ui.text("small", shortName(hero.name), { scaled = true, size = UDim2.new(1, 0, 0, 24), layoutOrder = 2, parent = card.content })
		Ui.text("caption", `+{Format.Number(hero.auraPerClick)} / click`, { color = P.aura, size = UDim2.new(1, 0, 0, 20), layoutOrder = 3, parent = card.content })
		local setStatus = Ui.statusPill(card.content, 4)
		cards[index] = { card = card, portrait = portrait, setStatus = setStatus }
	end

	local function refresh()
		local data = Store.data
		if not data then
			return
		end
		local owned = data.Character
		local current = Config.Characters[owned]
		local nextHero = Config.Characters[owned + 1]
		local wins = Store.Wins()

		if nextHero then
			compare.setTiers(
				{ title = shortName(current.name), value = `+{Format.Number(current.auraPerClick)}`, caption = "Aura per click" },
				{ title = shortName(nextHero.name), value = `+{Format.Number(nextHero.auraPerClick)}`, caption = epithet(nextHero.name) }
			)
			buy.setIcon("wins")
			if nextHero.world > data.MaxWorld then
				buy.setRole("locked")
				buy.setIcon("lock")
				buy.setText(`REACH WORLD {nextHero.world}`)
				buy.setEnabled(false)
			elseif wins >= nextHero.price then
				buy.setRole("go")
				buy.setText(`BUY  {Format.Number(nextHero.price)}`)
				buy.setEnabled(true)
			else
				buy.setRole("locked")
				buy.setText(`NEED {Format.Number(nextHero.price)}`)
				buy.setEnabled(false)
			end
		else
			compare.setTiers(
				{ title = shortName(current.name), value = `+{Format.Number(current.auraPerClick)}`, caption = "Aura per click" },
				{ title = "All heroes owned", value = "MAX", caption = "" }
			)
			buy.setRole("done")
			buy.setIcon("check")
			buy.setText("ALL OWNED")
			buy.setEnabled(false)
		end

		for index, entry in cards do
			local hero = Config.Characters[index]
			local locked = index > owned + 1 or (index == owned + 1 and hero.world > data.MaxWorld)
			entry.portrait.setLocked(locked)
			entry.card.setFeatured(index == owned)
			if index == owned then
				entry.setStatus("ACTIVE", "go")
			elseif index < owned then
				entry.setStatus("OWNED", "done")
			elseif index == owned + 1 and not locked then
				entry.setStatus(Format.Number(hero.price) .. " WINS", "premium")
			elseif hero.world > data.MaxWorld then
				entry.setStatus(`WORLD {hero.world}`, "locked")
			else
				entry.setStatus("LOCKED", "locked")
			end
		end
	end
	return refresh
end

local function updateBadge()
	local data = Store.data
	local nextHero = data and Config.Characters[data.Character + 1]
	Menus.SetBadge("Heroes", nextHero ~= nil and nextHero.world <= data.MaxWorld and Store.Wins() >= nextHero.price)
end

function Heroes.Register()
	Menus.Define({
		name = "Heroes",
		title = "Heroes",
		theme = "heroes",
		icon = "hero",
		size = Vector2.new(760, 560),
		-- No HUD tile: heroes are bought from characters in the world. This menu is
		-- temporary for testing (press H) and will be removed.
		build = build,
	})
	Store.Changed:Connect(updateBadge)
	Store.NumbersChanged:Connect(updateBadge)
	-- TEMPORARY test access until heroes are bought in the world: H toggles the menu.
	game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.H then
			Menus.Toggle("Heroes")
		end
	end)
end

return Heroes
