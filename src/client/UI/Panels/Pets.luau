--!nonstrict
-- PETS (theme Mint): equip, unequip, Equip Best, and a two-step delete mode
-- (the trash button in the header, left of Equip Best).
-- EGG window: opened from an egg pad's prompt. Shows the odds (same tables and
-- luck value the server rolls with), HATCH x1 (the focal action), x3 and Auto.
-- HATCH REVEAL: a full-screen overlay that flips egg tiles into pet cards.
-- Pet art: cards show the pet's 3D model (Ui.portrait setPet); pets you have
-- not discovered yet show as a dark grey silhouette in the egg window. Pets
-- without a model fall back to initials.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Odds = require(Shared:WaitForChild("Odds"))

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local C = Ui.C
local P = Ui.P
local S = Ui.S
local SP = Ui.SP

local PetsConfig = Config.Pets
local Rarities = Config.Rarities

local Pets = {}

local currentEgg: string? = nil
local toggleDeleteMode: () -> () = function() end
local autoHatch = false
local hatching = false

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else P.textLow
end

---------------------------------------------------------------------------
-- Pets window
---------------------------------------------------------------------------
local function buildPets(window)
	local body = window.body
	local deleteMode = false
	local selected: { [string]: boolean } = {}

	local summary = Ui.text("body", "", { color = P.textMid, size = UDim2.new(1, 0, 0, 24), layoutOrder = 1, parent = body })

	-- Delete mode is toggled by the trash button in the header (left of Equip
	-- Best, see Pets.Register); DELETE n confirms the selection.
	local actions = Ui.row(body, S.buttonH + 8, 2)
	local deleteButton
	local modeButton = window.headerIconButton
	toggleDeleteMode = function()
		deleteMode = not deleteMode
		table.clear(selected)
		Menus.RefreshOpen()
	end
	deleteButton = C.Button({
		text = "DELETE 0",
		role = "danger",
		size = UDim2.fromOffset(220, S.buttonH),
		layoutOrder = 2,
		parent = actions,
		onActivated = function()
			local uids = {}
			for uid in selected do
				table.insert(uids, uid)
			end
			if #uids == 0 then
				return
			end
			local result = Net.Request("DeletePets", uids)
			if Toast.Result(result) then
				Toast.Show(`Deleted {result.data.removed} pets.`, "info")
			end
			deleteMode = false
			table.clear(selected)
			Menus.RefreshOpen()
		end,
	})
	local hint = Ui.text("caption", "", { color = P.textLow, size = UDim2.new(1, 0, 0, 20), layoutOrder = 3, parent = body })

	local grid = Ui.grid(body, Vector2.new(140, 196), 4)
	local empty = Ui.text("body", "No pets yet. Walk to an egg pad in the hub to hatch one.", {
		color = P.textLow,
		size = UDim2.new(1, 0, 0, 60),
		wrap = true,
		layoutOrder = 5,
		parent = body,
	})

	-- Card pool: cards are reused in place, never rebuilt on refresh.
	local pool = {}
	local function getCard(i: number)
		local entry = pool[i]
		if entry then
			return entry
		end
		local card = C.Card({ size = UDim2.fromOffset(140, 196), gap = 4, layoutOrder = i, parent = grid })
		entry = { card = card, uid = nil, equipped = false }
		entry.portrait = Ui.portrait({ text = "", color = P.duskRaisedHi, size = 60, layoutOrder = 1, parent = card.content })
		entry.name = Ui.text("small", "", { scaled = true, size = UDim2.new(1, 0, 0, 22), layoutOrder = 2, parent = card.content })
		entry.info = Ui.text("caption", "", { size = UDim2.new(1, 0, 0, 18), layoutOrder = 3, parent = card.content })
		entry.accent = Ui.accent(card.root, P.textLow)
		entry.button = C.Button({
			text = "EQUIP",
			role = "info",
			size = UDim2.fromOffset(116, 46),
			depth = S.depthSmall,
			textStyle = "small",
			layoutOrder = 4,
			parent = card.content,
			onActivated = function()
				local uid = entry.uid
				if not uid then
					return
				end
				if deleteMode then
					selected[uid] = if selected[uid] then nil else true
					Menus.RefreshOpen()
					return
				end
				Toast.Result(Net.Request("EquipPet", uid, not entry.equipped))
			end,
		})
		pool[i] = entry
		return entry
	end

	return function()
		local data = Store.data
		local stats = Store.stats
		if not data or not stats then
			return
		end
		local list = {}
		local equipped = 0
		for uid, pet in data.Pets do
			local def = PetsConfig.PetsById[pet.Id]
			if def then
				table.insert(list, { uid = uid, pet = pet, def = def })
				if pet.E then
					equipped += 1
				end
			end
		end
		table.sort(list, function(a, b)
			if (a.pet.E == true) ~= (b.pet.E == true) then
				return a.pet.E == true
			end
			if a.def.aura ~= b.def.aura then
				return a.def.aura > b.def.aura
			end
			return a.uid < b.uid
		end)
		for uid in selected do
			if not data.Pets[uid] then
				selected[uid] = nil
			end
		end
		local count = 0
		for _ in selected do
			count += 1
		end

		summary.Text = `Equipped {equipped}/{stats.equipSlots}    Storage {#list}/{stats.storage}    Pets x{Format.Number(stats.pets)} Aura`
		if modeButton then
			modeButton.setColor(if deleteMode then "red" else "grey")
		end
		actions.Visible = deleteMode
		deleteButton.root.Visible = deleteMode
		deleteButton.setText(`DELETE {count}`)
		deleteButton.setRole(if count > 0 then "danger" else "locked")
		deleteButton.setEnabled(count > 0)
		hint.Text = if deleteMode then "Delete mode: select unequipped pets, then press DELETE. Tap the trash can to cancel." else "Equip your best pets to multiply your Aura."
		empty.Visible = #list == 0
		-- Nothing to equip or delete yet: dim the header buttons.
		if window.headerActionButton then
			window.headerActionButton.setEnabled(#list > 0)
		end
		if modeButton then
			modeButton.setEnabled(#list > 0 or deleteMode)
		end

		for i, item in list do
			local entry = getCard(i)
			entry.card.root.Visible = true
			entry.uid = item.uid
			entry.equipped = item.pet.E == true
			local color = rarityColor(item.def.rarity)
			entry.portrait.setColor(item.def.color)
			entry.portrait.setText(Ui.initials(item.def.name))
			entry.portrait.setPet(item.def.id, true)
			entry.name.Text = item.def.name
			entry.info.Text = `{item.def.rarity}  x{Format.Number(item.def.aura)}`
			entry.info.TextColor3 = color
			entry.accent.BackgroundColor3 = color
			entry.card.setFeatured(entry.equipped)
			local button = entry.button
			if deleteMode then
				if entry.equipped then
					button.setRole("locked")
					button.setText("EQUIPPED")
					button.setEnabled(false)
				else
					local isSelected = selected[item.uid] == true
					button.setRole(if isSelected then "danger" else "neutral")
					button.setText(if isSelected then "SELECTED" else "SELECT")
					button.setEnabled(true)
				end
			else
				button.setRole(if entry.equipped then "neutral" else "info")
				button.setText(if entry.equipped then "UNEQUIP" else "EQUIP")
				button.setEnabled(true)
			end
		end
		for i = #list + 1, #pool do
			pool[i].card.root.Visible = false
			pool[i].uid = nil
		end
	end
end

---------------------------------------------------------------------------
-- Hatch reveal overlay
---------------------------------------------------------------------------
local overlay: Frame? = nil
local reveal: Frame? = nil

local function mountOverlay()
	local gui = Ui.new("ScreenGui", {
		Name = "HatchReveal",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 55,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	overlay = Ui.new("Frame", {
		Name = "Dim",
		BackgroundColor3 = P.backdrop,
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = gui,
	})
	reveal = Ui.new("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(660, 300),
		Parent = overlay,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, SP.lg),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local scale = Ui.new("UIScale", { Parent = reveal })
	Ui.Controller.onHudScale(function(value: number)
		scale.Scale = value
	end)
end

local function playHatch(eggId: string, results: { { id: string } })
	local dim, row = overlay, reveal
	if not dim or not row then
		return
	end
	local egg = PetsConfig.EggsById[eggId] or PetsConfig.PaidEggsById[eggId]
	Ui.clear(row)
	dim.Visible = true
	local tiles = {}
	for i = 1, #results do
		local tile = Ui.portrait({ key = "egg_" .. eggId, text = "?", color = egg.color, size = 150, layoutOrder = i, parent = row })
		local eggPart = Ui.eggModel(eggId)
		if eggPart then
			local view = Ui.petView(eggPart)
			view.Parent = tile.root
			tile.setText("")
		end
		table.insert(tiles, tile.root)
	end
	Ui.sound("EggShake", 0.6)
	if not Ui.Theme.isReducedMotion() then
		for _ = 1, 6 do
			for _, tile in tiles do
				tile.Rotation = math.random(-12, 12)
			end
			task.wait(0.08)
		end
	end
	for i, tile in tiles do
		tile:Destroy()
		local def = PetsConfig.PetsById[results[i].id]
		local rarity = Rarities.ByName[def.rarity]
		local big = rarity and rarity.rank >= 5
		local card = C.Card({ size = UDim2.fromOffset(190, 270), featured = big, gap = SP.xs, layoutOrder = i, parent = row })
		if big then
			C.Sunburst({ size = UDim2.fromOffset(260, 260), position = UDim2.fromScale(0.5, 0.4), anchor = Vector2.new(0.5, 0.5), zIndex = 1, parent = card.root })
		end
		Ui.accent(card.root, rarityColor(def.rarity))
		local art = Ui.portrait({ key = "pet_" .. def.id, text = Ui.initials(def.name), color = def.color, size = 110, layoutOrder = 1, parent = card.content })
		art.setPet(def.id, true)
		Ui.text("title", def.name, { scaled = true, size = UDim2.new(1, 0, 0, 30), layoutOrder = 2, parent = card.content })
		Ui.text("small", string.upper(def.rarity), { color = rarityColor(def.rarity), size = UDim2.new(1, 0, 0, 24), layoutOrder = 3, parent = card.content })
		Ui.text("body", `x{Format.Number(def.aura)} Aura`, { color = P.aura, size = UDim2.new(1, 0, 0, 24), layoutOrder = 4, parent = card.content })
		Ui.pop(card.root, 0.6)
		Ui.sound(if big then "Rare" else "Hatch", 0.7)
	end
	task.wait(if autoHatch then 1.1 else 1.8)
	dim.Visible = false
	Ui.clear(row)
end

local function hatch(count: number): boolean
	if hatching or not currentEgg then
		return false
	end
	hatching = true
	local eggId = currentEgg
	local result = Net.Request("Hatch", eggId, count)
	local ok = Toast.Result(result)
	if ok then
		playHatch(eggId, result.data.pets)
	end
	hatching = false
	return ok
end

---------------------------------------------------------------------------
-- Egg panel: a small stud panel at the bottom centre while the player stands
-- at an egg (no prompt, no big window). E hatches 1, R hatches 3.
---------------------------------------------------------------------------
local PANEL_SIZE = Vector2.new(540, 252)
local CARD_SIZE = Vector2.new(92, 112)
local MAX_CARDS = 5

-- Egg panel header colour per egg (Stud swatch names), roughly the egg's own colour.
local EGG_SWATCH = {
	Starter = "orange",
	Blossom = "pink",
	Shrine = "red",
	Shogun = "yellow",
	Cloud = "ice",
	Thunder = "yellow",
	Tempest = "cyan",
	Rift = "purple",
	Eclipse = "magenta",
	Cosmos = "green",
}

local function mountEggPanel()
	local StudWindow = require(UI.StudWindow)
	local Stud = require(UI.Stud)
	local Hud = require(UI.Hud)
	local SC = Stud.C
	local player = Players.LocalPlayer

	local gui = Ui.new("ScreenGui", {
		Name = "EggPanel",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		DisplayOrder = 5,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local window = StudWindow.new({
		name = "Egg",
		title = "Egg",
		theme = "pets",
		icon = "egg",
		size = PANEL_SIZE,
		headerHeight = 52,
		closable = false,
		scroll = false,
		headerNote = "",
		headerNoteWidth = 150,
		bodyGap = 8,
	})
	local root = window.root
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.new(0.5, 0, 1, -14)
	root.Parent = gui
	Stud.onScale(function(value: number)
		window.fitScale.Scale = value
	end)
	local body = window.body

	-- Pet cards (preview, chance, rarity). Pets never hatched show greyed out.
	local cards = Ui.new("Frame", { Name = "Cards", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, CARD_SIZE.Y), LayoutOrder = 1, Parent = body }, {
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local pool = {}
	for i = 1, MAX_CARDS do
		local card = C.Card({ size = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y), gap = 0, layoutOrder = i, parent = cards })
		pool[i] = {
			card = card,
			portrait = Ui.portrait({ text = "", color = P.duskRaisedHi, size = 60, layoutOrder = 1, parent = card.content }),
			chance = Ui.text("number", "", { scaled = true, size = UDim2.new(1, 0, 0, 26), layoutOrder = 2, parent = card.content }),
			info = Ui.text("caption", "", { scaled = true, size = UDim2.new(1, 0, 0, 16), layoutOrder = 3, parent = card.content }),
			accent = Ui.accent(card.root, P.textLow),
		}
		-- Long rarity names (UNCOMMON) shrink to fit the small card.
		local info = pool[i].info
		info.TextScaled = true
		local limit = info:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit.MinTextSize = 9
		end
	end

	-- Buttons: Hatch (green), Hatch 3 (red), Auto (yellow when off).
	local actions = Ui.new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 2, Parent = body }, {
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	SC.Button({ name = "Hatch", text = "HATCH [E]", icon = "egg", color = "green", sweep = true, size = UDim2.fromOffset(160, 44), lip = 4, order = 1, parent = actions, onActivated = function()
		hatch(1)
	end })
	SC.Button({ name = "Hatch3", text = "HATCH 3 [R]", icon = "egg", color = "red", size = UDim2.fromOffset(150, 44), lip = 4, order = 2, parent = actions, onActivated = function()
		hatch(3)
	end })
	local autoButton
	local function paintAuto()
		autoButton.setColor(if autoHatch then "green" else "yellow")
		autoButton.setText(if autoHatch then "AUTO ON" else "AUTO OFF")
	end
	autoButton = SC.Button({ name = "Auto", text = "AUTO OFF", icon = "auto", color = "yellow", size = UDim2.fromOffset(130, 44), lip = 4, order = 3, parent = actions, onActivated = function()
		autoHatch = not autoHatch
		paintAuto()
		while autoHatch and currentEgg do
			if not hatch(1) then
				break
			end
			task.wait(0.2)
		end
		autoHatch = false
		paintAuto()
	end })

	local shownEgg: string? = nil
	local paintedEgg: string? = nil
	local function refresh()
		local stats = Store.stats
		local data = Store.data
		local egg = currentEgg and PetsConfig.EggsById[currentEgg]
		if not stats or not data or not egg then
			return
		end
		window.setTitle(egg.name)
		if paintedEgg ~= egg.id then
			paintedEgg = egg.id
			window.setColor(EGG_SWATCH[egg.id] or "yellow")
		end
		window.headerNote.Text = `{Format.Number(egg.price)} Wins`
		window.headerNote.TextColor3 = if (data.Wins or 0) >= egg.price then P.wins else Color3.fromRGB(255, 110, 110)
		local seen = data.PetsSeen or {}
		local shown = Odds.Shown(Odds.Flatten(Formula.EggTiers(egg.id), { luck = stats.eggLuck }))
		for i, entry in pool do
			local row = shown[i]
			entry.card.root.Visible = row ~= nil
			if row then
				local def = PetsConfig.PetsById[row.id]
				local known = seen[def.id] == true
				local color = rarityColor(def.rarity)
				entry.portrait.setColor(if known then def.color else Color3.fromRGB(150, 150, 160))
				entry.portrait.setText(if known then Ui.initials(def.name) else "?")
				entry.portrait.setPet(def.id, known)
				entry.chance.Text = row.text
				entry.info.Text = string.upper(def.rarity)
				entry.info.TextColor3 = color
				entry.accent.BackgroundColor3 = color
			end
		end
	end

	-- Open and close with the same motion as the menus (Theme.Motion): pop in
	-- from 0.86 with Back Out, shrink to 0.9 with Quad In, then hide.
	local M = Ui.Theme.Motion
	local motion = window.motionScale
	local tween: Tween? = nil
	local function animate(open: boolean)
		if tween then
			tween:Cancel()
			tween = nil
		end
		if Ui.Theme.isReducedMotion() then
			motion.Scale = 1
			root.Visible = open
			return
		end
		if open then
			if not root.Visible then
				motion.Scale = M.openFrom
				root.Visible = true
			end
			tween = TweenService:Create(motion, TweenInfo.new(M.openTime, M.openStyle, M.openDirection), { Scale = 1 })
		else
			tween = TweenService:Create(motion, TweenInfo.new(M.closeTime, M.closeStyle, M.closeDirection), { Scale = M.closeTo })
			local t = tween
			t.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and tween == t then
					root.Visible = false
				end
			end)
		end
		tween:Play()
	end

	local function setEgg(eggId: string?)
		if eggId == shownEgg then
			return
		end
		local wasOpen = shownEgg ~= nil
		shownEgg = eggId
		currentEgg = eggId
		if not eggId then
			autoHatch = false
			paintAuto()
		end
		refresh()
		if (eggId ~= nil) ~= wasOpen then
			animate(eggId ~= nil)
		elseif eggId and not Ui.Theme.isReducedMotion() then
			-- Walked from one egg straight to the next: replay the same pop-in.
			window.motionScale.Scale = Ui.Theme.Motion.openFrom
			animate(true)
		end
		Hud.SetBottomVisible(eggId == nil)
	end

	-- Jiggle: the panel reacts to the camera turning and the character moving
	-- as if it hung in the world on a spring. Turning or strafing right nudges it
	-- left (looking up or jumping nudges it down), then it settles back. Kept
	-- subtle, and position only: rotating a GuiObject turns off clipping, which
	-- lets the stud textures spill past the slab edges.
	local BASE = root.Position
	local jx, jy, vx, vy = 0, 0, 0, 0
	local lastLook: Vector3? = nil
	RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not root.Visible or not camera or Ui.Theme.isReducedMotion() then
			if jx ~= 0 or jy ~= 0 then
				jx, jy, vx, vy = 0, 0, 0, 0
				root.Position = BASE
			end
			lastLook = nil
			return
		end
		dt = math.clamp(dt, 1 / 240, 1 / 20)
		local cf = camera.CFrame
		local look = cf.LookVector
		local turnRight, lookUp = 0, 0
		if lastLook then
			turnRight = -lastLook:Cross(look).Y / dt -- radians per second
			lookUp = (look.Y - lastLook.Y) / dt
		end
		lastLook = look
		local velocity = Vector3.zero
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if rootPart then
			velocity = rootPart.AssemblyLinearVelocity
		end
		local targetX = math.clamp(-turnRight * 4 - velocity:Dot(cf.RightVector) * 0.4, -12, 12)
		local targetY = math.clamp(lookUp * 6 + velocity.Y * 0.1, -8, 8)
		-- Lightly underdamped spring (stiffness 260, damping 18): a small settle.
		vx += ((targetX - jx) * 260 - vx * 18) * dt
		vy += ((targetY - jy) * 260 - vy * 18) * dt
		jx += vx * dt
		jy += vy * dt
		root.Position = BASE + UDim2.fromOffset(math.round(jx), math.round(jy))
	end)

	Store.Changed:Connect(refresh)
	Store.NumbersChanged:Connect(refresh)

	-- Nearest egg stand within range of the character.
	local range = PetsConfig.HatchRange - 4
	task.spawn(function()
		while true do
			task.wait(0.2)
			local character = player.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart")
			local best, bestDist = nil, range
			if rootPart then
				for _, stand in CollectionService:GetTagged("EggStand") do
					if stand:IsA("BasePart") then
						local d = (stand.Position - rootPart.Position).Magnitude
						local id = stand:GetAttribute("Egg")
						if d < bestDist and type(id) == "string" and PetsConfig.EggsById[id] then
							best, bestDist = id, d
						end
					end
				end
			end
			setEgg(best)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not shownEgg then
			return
		end
		if input.KeyCode == Enum.KeyCode.E then
			hatch(1)
		elseif input.KeyCode == Enum.KeyCode.R then
			hatch(3)
		end
	end)
end

function Pets.Register()
	Menus.Define({
		name = "Pets",
		title = "Pets",
		theme = "pets",
		icon = "pet",
		size = Vector2.new(760, 560),
		headerAction = {
			text = "EQUIP BEST",
			width = 170,
			onActivated = function()
				Toast.Result(Net.Request("EquipBestPets"))
			end,
		},
		headerIcon = {
			icon = "trash",
			color = "grey",
			onActivated = function()
				toggleDeleteMode()
			end,
		},
		hud = { label = "Pets", icon = "pet", side = "left", order = 4 },
		build = buildPets,
	})
	mountOverlay()
	mountEggPanel()
	-- Robux egg purchases (shop): the server grants, then sends the pets to reveal.
	Net.On("PaidHatch", function(eggId: string, results)
		if type(results) == "table" and #results > 0 then
			playHatch(eggId, results)
		end
	end)
end

return Pets
