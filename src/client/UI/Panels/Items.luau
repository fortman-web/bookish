--!nonstrict
-- ITEMS (theme Sky): the Artifacts (boss drops) and Trails (no-hit final boss
-- rewards) you own, on two tabs, to equip. Items you don't own are hidden; an
-- empty tab says where to get them. The Index (Panels/Index)
-- lists everything, found or not. Every card is built once; refresh only
-- changes text and state.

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
local SP = Ui.SP

local Artifacts = Config.Artifacts
local Rarities = Config.Rarities
local Balance = Config.Balance

local Items = {}

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else P.textLow
end

local function build(window)
	local body = window.body
	local tab = "Artifacts"
	local refresh

	local tabs = Ui.row(body, S.buttonH + 4, 1)
	local tabButtons = {}
	for i, name in { "Artifacts", "Trails" } do
		tabButtons[name] = C.Button({ text = string.upper(name), role = "neutral", size = UDim2.fromOffset(200, S.buttonH - 4), layoutOrder = i, parent = tabs, onActivated = function()
			tab = name
			refresh()
		end })
	end
	window.defaultSelection = tabButtons.Artifacts.hit
	local summary = Ui.text("body", "", { color = P.textMid, wrap = true, size = UDim2.new(1, 0, 0, 24), layoutOrder = 2, parent = body })
	-- Same empty-state style as the Pets window: one plain sentence.
	local emptyLabel = Ui.text("body", "", { color = P.textLow, wrap = true, size = UDim2.new(1, 0, 0, 60), layoutOrder = 3, parent = body })

	-- Artifacts
	local artifactGrid = Ui.grid(body, Vector2.new(164, 226), 3)
	local artifactCards = {}
	for i, art in Artifacts.List do
		local card = C.Card({ size = UDim2.fromOffset(164, 226), gap = 2, layoutOrder = i, parent = artifactGrid })
		local color = rarityColor(art.rarity)
		Ui.accent(card.root, color)
		local entry = { card = card }
		entry.portrait = Ui.portrait({ key = "artifact_" .. art.id, text = art.glyph or "?", color = color, size = 56, layoutOrder = 1, parent = card.content })
		entry.name = Ui.text("small", "???", { scaled = true, size = UDim2.new(1, 0, 0, 22), layoutOrder = 2, parent = card.content })
		Ui.text("caption", art.rarity, { color = color, size = UDim2.new(1, 0, 0, 18), layoutOrder = 3, parent = card.content })
		entry.info = Ui.text("caption", "", { color = P.textMid, wrap = true, size = UDim2.new(1, 0, 0, 36), layoutOrder = 4, parent = card.content })
		entry.button = C.Button({ text = "EQUIP", role = "info", textStyle = "small", depth = S.depthSmall, size = UDim2.fromOffset(136, 44), layoutOrder = 5, parent = card.content, onActivated = function()
			local data = Store.data
			if data then
				local equipped = table.find(data.EquippedArtifacts, art.id) ~= nil
				Toast.Result(Net.Request("EquipArtifact", art.id, not equipped))
			end
		end })
		artifactCards[art.id] = entry
	end

	-- Trails
	local trailGrid = Ui.grid(body, Vector2.new(210, 226), 4)
	local trailCards = {}
	for i, trail in Balance.Trails do
		local card = C.Card({ size = UDim2.fromOffset(210, 226), gap = SP.xs, layoutOrder = i, parent = trailGrid })
		local swatch = Ui.new("Frame", { Name = "Swatch", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, Parent = card.content })
		Ui.corner(swatch, Ui.Theme.Radius.input)
		Ui.stroke(swatch, 2.5)
		Ui.new("UIGradient", { Color = ColorSequence.new(trail.colors[1], trail.colors[2]), Parent = swatch })
		local entry = { card = card, swatch = swatch }
		entry.name = Ui.text("small", "???", { scaled = true, size = UDim2.new(1, 0, 0, 24), layoutOrder = 2, parent = card.content })
		Ui.text("caption", `{Format.Percent(trail.aura)} Aura`, { color = P.positive, size = UDim2.new(1, 0, 0, 18), layoutOrder = 3, parent = card.content })
		entry.info = Ui.text("caption", "", { color = P.textLow, wrap = true, size = UDim2.new(1, 0, 0, 36), layoutOrder = 4, parent = card.content })
		entry.button = C.Button({ text = "EQUIP", role = "info", textStyle = "small", depth = S.depthSmall, size = UDim2.fromOffset(160, 44), layoutOrder = 5, parent = card.content, onActivated = function()
			local data = Store.data
			if data then
				Toast.Result(Net.Request("EquipTrail", if data.Trail == trail.id then "" else trail.id))
			end
		end })
		trailCards[trail.id] = entry
	end

	local function setButton(button, owned: boolean, equipped: boolean)
		button.root.Visible = owned
		if owned then
			button.setRole(if equipped then "neutral" else "info")
			button.setText(if equipped then "UNEQUIP" else "EQUIP")
		end
	end

	refresh = function()
		local data = Store.data
		if not data then
			return
		end
		for name, button in tabButtons do
			button.setRole(if name == tab then "info" else "neutral")
		end
		local count = 0

		if tab == "Artifacts" then
			local parts = {}
			for kind, value in Formula.ArtifactBonuses(data) do
				table.insert(parts, `{Artifacts.KindLabel[kind]} {Format.Percent(value)}`)
			end
			summary.Text = `Equipped {#data.EquippedArtifacts}/{Artifacts.EquipSlots}` .. (if #parts > 0 then "   ·   " .. table.concat(parts, ", ") else "   ·   Bosses drop Artifacts.")
			for _, art in Artifacts.List do
				local entry = artifactCards[art.id]
				local owned = data.Artifacts[art.id] ~= nil
				local equipped = table.find(data.EquippedArtifacts, art.id) ~= nil
				entry.card.root.Visible = owned
				if owned then
					count += 1
				end
				entry.portrait.setLocked(not owned)
				entry.card.setFeatured(equipped)
				entry.name.Text = if owned then art.name else "???"
				entry.info.Text = if owned
					then `{Format.Percent(art.bonus)} {Artifacts.KindLabel[art.kind]}`
					else `{Config.Worlds[art.world].bossName[art.boss]} (W{art.world}, wall {art.boss * Balance.BossEvery}) · {math.floor(art.dropChance * 1000 + 0.5) / 10}%`
				setButton(entry.button, owned, equipped)
			end
		else
			local current = nil
			for _, t in Balance.Trails do
				if t.id == data.Trail then
					current = t
				end
			end
			summary.Text = if current then `Equipped: {current.name} ({Format.Percent(current.aura)} Aura)` else "Beat a world's final boss without getting hit to earn its trail."
			for _, trail in Balance.Trails do
				local entry = trailCards[trail.id]
				local owned = data.Trails[trail.id] == true
				local equipped = data.Trail == trail.id
				entry.card.root.Visible = owned
				if owned then
					count += 1
				end
				entry.swatch.BackgroundTransparency = if owned then 0 else 0.75
				entry.card.setFeatured(equipped)
				entry.name.Text = if owned then trail.name else "???"
				entry.info.Text = if owned then "" else `No-hit {Config.Worlds[trail.world].name}'s final boss`
				setButton(entry.button, owned, equipped)
			end
		end
		artifactGrid.Visible = tab == "Artifacts" and count > 0
		trailGrid.Visible = tab == "Trails" and count > 0
		emptyLabel.Visible = count == 0
		emptyLabel.Text = if tab == "Artifacts" then "No artifacts yet. Bosses can drop one when you defeat them." else "No trails yet. Beat a world's final boss without getting hit to earn its Trail."
	end
	return refresh
end

function Items.Register()
	Menus.Define({
		name = "Items",
		title = "Items",
		theme = "items",
		icon = "item",
		size = Vector2.new(760, 560),
		hud = { label = "Items", icon = "item", side = "left", order = 3 },
		build = build,
	})
end

return Items
