--!nonstrict
-- INDEX (purple header, right-side launcher): every Pet, Artifact and Trail in
-- the game on three tabs, with a found/total counter. Discovered entries show
-- their name and colour; the rest show "???" and where to find them.
--   Pets: data.PetsSeen (every pet ever hatched, kept after deleting)
--   Artifacts: data.Artifacts (boss drops are never removed)
--   Trails: data.Trails
-- Every card is built once; refresh only changes text and state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Format = require(Game:WaitForChild("Format"))

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Store = require(UI.Parent.Store)

local C = Ui.C
local P = Ui.P
local S = Ui.S

local Artifacts = Config.Artifacts
local Rarities = Config.Rarities
local Balance = Config.Balance
local PetsConfig = Config.Pets

local Index = {}

local UNKNOWN = Color3.fromRGB(110, 110, 122)
local CARD = Vector2.new(140, 176)

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else P.textLow
end

local function build(window)
	local body = window.body
	local tab = "Pets"
	local refresh

	local tabs = Ui.row(body, S.buttonH + 4, 1)
	local tabButtons = {}
	for i, name in { "Pets", "Artifacts", "Trails" } do
		tabButtons[name] = C.Button({ text = string.upper(name), role = "neutral", size = UDim2.fromOffset(190, S.buttonH - 4), layoutOrder = i, parent = tabs, onActivated = function()
			tab = name
			refresh()
		end })
	end
	window.defaultSelection = tabButtons.Pets.hit
	local counter = Ui.text("display", "0/0", { size = UDim2.new(1, 0, 0, 40), layoutOrder = 2, parent = body })
	local hint = Ui.text("caption", "", { color = P.textMid, size = UDim2.new(1, 0, 0, 20), layoutOrder = 3, parent = body })

	-- One card per entry: portrait, name, rarity / where to find it.
	local sections = {}
	local function section(name: string, entries: { any }, describe)
		local grid = Ui.grid(body, CARD, 4)
		local cards = {}
		for i, entry in entries do
			local card = C.Card({ size = UDim2.fromOffset(CARD.X, CARD.Y), gap = 2, layoutOrder = i, parent = grid })
			local info = describe(entry)
			local c = {
				card = card,
				accent = Ui.accent(card.root, info.color),
				portrait = Ui.portrait({ key = info.key, text = "?", color = UNKNOWN, size = 56, layoutOrder = 1, parent = card.content }),
				name = Ui.text("small", "???", { scaled = true, size = UDim2.new(1, 0, 0, 22), layoutOrder = 2, parent = card.content }),
				info = Ui.text("caption", "", { wrap = true, size = UDim2.new(1, 0, 0, 40), layoutOrder = 3, parent = card.content }),
				entry = entry,
				describe = info,
			}
			cards[i] = c
		end
		sections[name] = { grid = grid, cards = cards }
	end

	section("Pets", PetsConfig.Pets, function(pet)
		local eggName = nil
		for _, egg in PetsConfig.Eggs do
			for _, row in egg.contents do
				if row.pet == pet.id then
					eggName = eggName or egg.name
				end
			end
		end
		return {
			key = "pet_" .. pet.id,
			color = rarityColor(pet.rarity),
			name = pet.name,
			glyph = Ui.initials(pet.name),
			tint = pet.color,
			known = `{string.upper(pet.rarity)}\nx{Format.Number(pet.aura)} Aura`,
			where = if eggName then `Hatch from the {eggName}` else "A special egg",
		}
	end)
	section("Artifacts", Artifacts.List, function(art)
		local color = rarityColor(art.rarity)
		return {
			key = "artifact_" .. art.id,
			color = color,
			name = art.name,
			glyph = art.glyph or "?",
			tint = color,
			known = `{string.upper(art.rarity)}\n{Format.Percent(art.bonus)} {Artifacts.KindLabel[art.kind]}`,
			where = `{Config.Worlds[art.world].bossName[art.boss]} (W{art.world}) drops it`,
		}
	end)
	section("Trails", Balance.Trails, function(trail)
		return {
			key = "trail_" .. trail.id,
			color = trail.colors[1],
			name = trail.name,
			glyph = "T",
			tint = trail.colors[1],
			known = `{Format.Percent(trail.aura)} Aura`,
			where = `No-hit {Config.Worlds[trail.world].name}'s final boss`,
		}
	end)

	local function found(data, name: string, entry): boolean
		if name == "Pets" then
			return (data.PetsSeen or {})[entry.id] == true
		elseif name == "Artifacts" then
			return (data.Artifacts or {})[entry.id] ~= nil
		end
		return (data.Trails or {})[entry.id] == true
	end

	refresh = function()
		local data = Store.data
		if not data then
			return
		end
		for name, button in tabButtons do
			button.setRole(if name == tab then "info" else "neutral")
		end
		local have, total = 0, 0
		for name, sec in sections do
			sec.grid.Visible = name == tab
			if name == tab then
				for _, c in sec.cards do
					local d = c.describe
					local known = found(data, name, c.entry)
					total += 1
					if known then
						have += 1
					end
					c.portrait.setColor(if known then d.tint else UNKNOWN)
					c.portrait.setText(if known then d.glyph else "?")
					if name == "Pets" then
						c.portrait.setPet(c.entry.id, known)
					end
					c.name.Text = if known then d.name else "???"
					c.info.Text = if known then d.known else d.where
					c.info.TextColor3 = if known then d.color else P.textLow
					c.accent.BackgroundColor3 = if known then d.color else UNKNOWN
				end
			end
		end
		counter.Text = `{have}/{total}`
		hint.Text = if tab == "Pets" then "Hatch eggs to discover pets." elseif tab == "Artifacts" then "Bosses drop Artifacts." else "Beat a world's final boss without getting hit to earn its Trail."
	end
	return refresh
end

function Index.Register()
	Menus.Define({
		name = "Index",
		title = "Index",
		theme = "titles", -- purple header
		icon = "index",
		size = Vector2.new(760, 560),
		hud = { label = "Index", icon = "index", side = "right", order = 4, color = "cyan" },
		build = build,
	})
end

return Index
