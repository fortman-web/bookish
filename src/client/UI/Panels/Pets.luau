--!nonstrict
-- Pets window (inventory, equip, delete) and the Egg window (odds, hatch,
-- auto hatch, hatch animation). Odds shown here come from the same tables
-- and the same luck value the server rolls with.

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Odds = require(Shared:WaitForChild("Odds"))

local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local PetsConfig = Config.Pets
local Rarities = Config.Rarities

local Pets = {}

local currentEgg: string? = nil
local autoHatch = false
local overlay: Frame? = nil

local function rarityColor(name: string): Color3
	local r = Rarities.ByName[name]
	return if r then r.color else Kit.Colors.Muted
end

---------------------------------------------------------------------------
-- Pets inventory
---------------------------------------------------------------------------

local function buildPets(body: Frame)
	local deleteMode = false
	local selected: { [string]: boolean? } = {}

	local top = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), Parent = body })
	local info = Kit.Label({ Parent = top, Text = "", Size = UDim2.new(0.5, 0, 1, -8), Position = UDim2.fromOffset(4, 4), MaxTextSize = 20 })
	info.TextXAlignment = Enum.TextXAlignment.Left
	local deleteButton
	Kit.Button({ Parent = top, Text = "Equip Best", Color = Kit.Colors.Good, Size = UDim2.fromOffset(140, 42), Position = UDim2.new(1, -300, 0, 2), MaxTextSize = 20 }, function()
		Toast.Result(Net.Request("EquipBestPets"))
	end)
	deleteButton = Kit.Button({ Parent = top, Text = "Delete...", Color = Kit.Colors.Bad, Size = UDim2.fromOffset(150, 42), Position = UDim2.new(1, -152, 0, 2), MaxTextSize = 20 }, function()
		if deleteMode then
			local uids = {}
			for uid in selected do
				table.insert(uids, uid)
			end
			if #uids > 0 then
				local result = Net.Request("DeletePets", uids)
				if Toast.Result(result) then
					Toast.Show(`Deleted {result.data.removed} pets.`, "info")
				end
			end
			deleteMode = false
			table.clear(selected)
			deleteButton.Text = "Delete..."
		else
			deleteMode = true
			deleteButton.Text = "Delete selected"
			Toast.Show("Tap unequipped pets to select them, then press Delete selected.", "info")
		end
		Windows.RefreshOpen()
	end)

	local holder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), Parent = body })
	local grid = Kit.Grid(holder, UDim2.fromOffset(118, 150))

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
			if a.pet.E ~= b.pet.E then
				return a.pet.E
			end
			if a.def.aura ~= b.def.aura then
				return a.def.aura > b.def.aura
			end
			return a.uid < b.uid
		end)
		info.Text = `Equipped {equipped}/{stats.equipSlots}   Storage {#list}/{stats.storage}   Pets x{Format.Number(stats.pets)} Aura`
		Kit.Clear(grid)
		for i, entry in list do
			local color = rarityColor(entry.def.rarity)
			local isSelected = selected[entry.uid] == true
			local card = Kit.Card({
				Parent = grid,
				LayoutOrder = i,
				Size = UDim2.fromOffset(118, 150),
				StrokeColor = if isSelected then Kit.Colors.Bad elseif entry.pet.E then Kit.Colors.Good else color,
				StrokeThickness = if entry.pet.E or isSelected then 4 else 2.5,
			})
			Kit.Icon({ Parent = card, Color = entry.def.color, StrokeColor = color, Text = Kit.Initials(entry.def.name), Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0) })
			Kit.Label({ Parent = card, Text = entry.def.name, Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 68), MaxTextSize = 17 })
			Kit.Label({ Parent = card, Text = entry.def.rarity, TextColor3 = color, Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 88), MaxTextSize = 15 })
			Kit.Label({ Parent = card, Text = `x{Format.Number(entry.def.aura)} Aura`, TextColor3 = Kit.Colors.Aura, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 106), MaxTextSize = 17 })
			if entry.pet.E then
				Kit.Label({ Parent = card, Text = "EQUIPPED", TextColor3 = Kit.Colors.Good, Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 128), MaxTextSize = 14 })
			end
			local hit = Kit.new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = card })
			hit.Activated:Connect(function()
				if deleteMode then
					if entry.pet.E then
						Toast.Show("Unequip a pet before deleting it.", "bad")
						return
					end
					selected[entry.uid] = if selected[entry.uid] then nil else true
					Windows.RefreshOpen()
					return
				end
				task.spawn(function()
					Toast.Result(Net.Request("EquipPet", entry.uid, not entry.pet.E))
				end)
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Hatch animation
---------------------------------------------------------------------------

local function playHatch(eggId: string, results: { { id: string } })
	if not overlay then
		return
	end
	local egg = PetsConfig.EggsById[eggId]
	Kit.Clear(overlay)
	overlay.Visible = true
	overlay.BackgroundTransparency = 0.35
	local row = Kit.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(600, 260),
		Parent = overlay,
	}, { Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 20) }) })
	local eggs = {}
	for i = 1, #results do
		local e = Kit.Icon({ Parent = row, Color = egg.color, Text = "?", Size = UDim2.fromOffset(150, 180) })
		e.LayoutOrder = i
		local corner = e:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(0.5, 0)
		end
		table.insert(eggs, e)
	end
	Kit.Sound("EggShake", 0.6)
	for _ = 1, 6 do
		for _, e in eggs do
			e.Rotation = math.random(-14, 14)
		end
		task.wait(0.09)
	end
	for i, e in eggs do
		e:Destroy()
		local def = PetsConfig.PetsById[results[i].id]
		local color = rarityColor(def.rarity)
		local card = Kit.Card({ Parent = row, Size = UDim2.fromOffset(170, 230), LayoutOrder = i, StrokeColor = color, StrokeThickness = 5 })
		Kit.Icon({ Parent = card, Color = def.color, StrokeColor = color, Text = Kit.Initials(def.name), Size = UDim2.fromOffset(90, 90), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0) })
		Kit.Label({ Parent = card, Text = def.name, Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 112), MaxTextSize = 26 })
		Kit.Label({ Parent = card, Text = def.rarity, TextColor3 = color, Size = UDim2.new(1, -10, 0, 26), Position = UDim2.fromOffset(5, 144), MaxTextSize = 22 })
		Kit.Label({ Parent = card, Text = `x{Format.Number(def.aura)} Aura`, TextColor3 = Kit.Colors.Aura, Size = UDim2.new(1, -10, 0, 26), Position = UDim2.fromOffset(5, 174), MaxTextSize = 22 })
		Kit.Pop(card)
		local rank = Rarities.ByName[def.rarity].rank
		Kit.Sound(if rank >= 5 then "Rare" else "Hatch", 0.7)
	end
	task.wait(if autoHatch then 1.1 else 1.8)
	overlay.Visible = false
	Kit.Clear(overlay)
end

local hatching = false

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
-- Egg window
---------------------------------------------------------------------------

local function buildEgg(body: Frame)
	local title = Kit.Label({ Parent = body, Text = "", Size = UDim2.new(1, 0, 0, 34), MaxTextSize = 30 })
	local price = Kit.Label({ Parent = body, Text = "", TextColor3 = Kit.Colors.Wins, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 34), MaxTextSize = 22 })
	local luck = Kit.Label({ Parent = body, Text = "", TextColor3 = Kit.Colors.Good, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 58), MaxTextSize = 18 })
	local oddsHolder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 1, -170), Parent = body })
	local grid = Kit.Grid(oddsHolder, UDim2.fromOffset(120, 140))
	Kit.Label({ Parent = body, Text = "Odds: " .. Odds.Disclaimer, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -84), MaxTextSize = 14 })

	local buttons = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -62), Size = UDim2.new(1, 0, 0, 56), Parent = body }, {
		Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	Kit.Button({ Parent = buttons, Text = "Hatch x1", Color = Kit.Colors.Good, Size = UDim2.fromOffset(170, 52), LayoutOrder = 1 }, function()
		hatch(1)
	end)
	Kit.Button({ Parent = buttons, Text = "Hatch x3", Color = Kit.Colors.Blue, Size = UDim2.fromOffset(170, 52), LayoutOrder = 2 }, function()
		hatch(3)
	end)
	local autoButton
	autoButton = Kit.Button({ Parent = buttons, Text = "Auto: OFF", Color = Kit.Colors.Locked, Size = UDim2.fromOffset(170, 52), LayoutOrder = 3 }, function()
		autoHatch = not autoHatch
		autoButton.Text = if autoHatch then "Auto: ON" else "Auto: OFF"
		Kit.SetButtonColor(autoButton, if autoHatch then Kit.Colors.Good else Kit.Colors.Locked)
		while autoHatch and Windows.IsOpen("Egg") do
			if not hatch(1) then
				autoHatch = false
				break
			end
			task.wait(0.2)
		end
		autoHatch = false
		autoButton.Text = "Auto: OFF"
		Kit.SetButtonColor(autoButton, Kit.Colors.Locked)
	end)

	return function()
		local stats = Store.stats
		local egg = currentEgg and PetsConfig.EggsById[currentEgg]
		if not stats or not egg then
			return
		end
		title.Text = egg.name
		price.Text = `{Format.Number(egg.price)} Wins each`
		luck.Text = if stats.eggLuck > 1.0001 then `Egg Luck x{Format.Number(stats.eggLuck)} (odds below include it)` else "Base odds"
		local finals = Odds.Flatten(Formula.EggTiers(egg.id), { luck = stats.eggLuck })
		Kit.Clear(grid)
		for i, row in Odds.Shown(finals) do
			local def = PetsConfig.PetsById[row.id]
			local color = rarityColor(def.rarity)
			local card = Kit.Card({ Parent = grid, LayoutOrder = i, Size = UDim2.fromOffset(120, 140), StrokeColor = color })
			Kit.Icon({ Parent = card, Color = def.color, StrokeColor = color, Text = Kit.Initials(def.name), Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0) })
			Kit.Label({ Parent = card, Text = def.name, Size = UDim2.new(1, -6, 0, 18), Position = UDim2.fromOffset(3, 56), MaxTextSize = 16 })
			Kit.Label({ Parent = card, Text = `x{Format.Number(def.aura)}`, TextColor3 = Kit.Colors.Aura, Size = UDim2.new(1, -6, 0, 18), Position = UDim2.fromOffset(3, 76), MaxTextSize = 16 })
			Kit.Label({ Parent = card, Text = row.text, TextColor3 = color, Size = UDim2.new(1, -6, 0, 20), Position = UDim2.fromOffset(3, 96), MaxTextSize = 18 })
			Kit.Label({ Parent = card, Text = row.oneIn, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -6, 0, 14), Position = UDim2.fromOffset(3, 118), MaxTextSize = 13 })
		end
	end
end

function Pets.OpenEgg(eggId: string)
	currentEgg = eggId
	Windows.Close()
	Windows.Open("Egg")
end

function Pets.Register(screenGui: ScreenGui)
	Windows.Register("Pets", "Pets", Kit.Colors.Pink, buildPets, UDim2.fromOffset(720, 480))
	Windows.Register("Egg", "Egg", Kit.Colors.Wins, buildEgg, UDim2.fromOffset(700, 480))
	overlay = Kit.new("Frame", {
		Name = "HatchOverlay",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 30,
		Parent = screenGui,
	})
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local eggId = prompt:GetAttribute("Egg")
		if type(eggId) == "string" and PetsConfig.EggsById[eggId] then
			Pets.OpenEgg(eggId)
		end
	end)
end

return Pets
