--!nonstrict
-- SHOP: green studded header, dark see-through body, then sections:
--   ~ Featured ~    the limited Robux egg banner (odds on every pet card)
--   ~ Game Passes ~ coloured cards: icon, name, benefit, gift + price
--   ~ Boosts ~      three 2x Aura products
--   ~ Codes ~       code box + Redeem
-- Prices come from the Marketplace when an id is set; until then the config's
-- robuxHint is shown and the server answers "Coming soon". Buttons only ask
-- the server to prompt; grants happen on the server (ProcessReceipt / passes).
-- Art is placeholder (icon pack + generated pet portraits); register real
-- images under the names in the PLACEHOLDER notes below to swap them in.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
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
local Stud = require(UI.Stud)
local Menus = require(UI.Menus)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local C = Stud.C
local Icons = Stud.Icons
local Palette = Stud.Theme.Palette

local ShopConfig = Config.Shop
local PetsConfig = Config.Pets
local Rarities = Config.Rarities

local Shop = {}

local WIDTH = 780 -- content width inside the body
local GOLD = Color3.fromHex("#FFD23A")
local LIME = Color3.fromHex("#86F81E")
local OUTLINE = Color3.fromHex("#0B0A0F")

-- Pass cards: gradient colours, icon and a benefit line where [x] is the
-- highlighted part. PLACEHOLDER icons: register "pass_<key>" for real art.
local PASS_STYLE = {
	DoubleAura = { from = "#FFD45C", to = "#FF8A1E", icon = "aura", text = "Earn [2x] Aura!" },
	FastAttack = { from = "#7FE6FF", to = "#2F8CEB", icon = "boost", text = "Attack [25%] faster!" },
	ExtraPets = { from = "#A6F56E", to = "#22B55A", icon = "pet", text = "Equip [+2] more pets!" },
	OPAutoClicker = { from = "#E79BFF", to = "#8B4DFF", icon = "opauto", text = "Auto click [3x] faster!" },
	VIP = { from = "#FF6FD8", via = "#8B5CFF", to = "#38C6FF", icon = "crown", text = "[x1.25] Aura, a gold name and the VIP tag!" },
	AutoRebirth = { from = "#FF8A8A", to = "#E0284F", icon = "rebirth", text = "Rebirth [automatically] as soon as you can! Toggle it in the Rebirth menu." },
}
local PASS_ROWS = { { "DoubleAura", "FastAttack" }, { "ExtraPets", "OPAutoClicker" }, { "AutoRebirth" }, { "VIP" } }
local BOOSTS = { "AuraBoost30", "AuraBoost1h", "AuraBoost3h" }

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function highlight(text: string): string
	return (string.gsub(text, "%[(.-)%]", '<font color="#86F81E">%1</font>'))
end

local function sectionTitle(text: string, color: Color3, order: number, parent: Instance)
	C.Text("buttonLarge", `~ {text} ~`, { parent = parent, color = color, size = UDim2.new(1, 0, 0, 40), order = order, name = "Section_" .. text })
end

-- A coloured card: gradient, faint stud texture and a light edge.
local function card(props): Frame
	local frame = C.new("Frame", {
		Name = props.name or "Card",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = props.size,
		Position = props.position or UDim2.new(),
		LayoutOrder = props.order or 0,
		ClipsDescendants = props.clip == true,
		Parent = props.parent,
	})
	C.corner(frame, props.radius or 5)
	local keys = { ColorSequenceKeypoint.new(0, Color3.fromHex(props.from)) }
	if props.via then
		table.insert(keys, ColorSequenceKeypoint.new(0.5, Color3.fromHex(props.via)))
	end
	table.insert(keys, ColorSequenceKeypoint.new(1, Color3.fromHex(props.to)))
	C.new("UIGradient", { Rotation = props.rotation or 0, Color = ColorSequence.new(keys), Parent = frame })
	local stud = Icons.get("stud")
	if stud then
		C.new("ImageLabel", {
			Name = "Studs",
			BackgroundTransparency = 1,
			Image = stud,
			ImageTransparency = 0.82,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(22, 22),
			Size = UDim2.fromScale(1, 1),
			Parent = frame,
		})
	end
	C.stroke(frame, props.edge or 2, props.edgeColor or Color3.fromHex("#E9E9F0"), props.edgeTransparency or 0.25)
	return frame
end

local priceCache: { [string]: number } = {}
local function fetchPrice(kind: string, item, apply: (number) -> ())
	apply(item.robuxHint) -- shown until the Marketplace answers (or while the id is 0)
	if item.id <= 0 then
		return
	end
	local key = kind .. ":" .. item.key
	if priceCache[key] then
		apply(priceCache[key])
		return
	end
	task.spawn(function()
		local infoType = if kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, item.id, infoType)
		if ok and info and info.PriceInRobux then
			priceCache[key] = info.PriceInRobux
			apply(info.PriceInRobux)
		end
	end)
end

local function prompt(kind: string, key: string)
	Toast.Result(Net.Request("PromptPurchase", kind, key))
end

-- Purple gift square. Gifting is not built yet: placeholder.
local function giftButton(parent: Instance, size: number, order: number, position: UDim2?)
	local gift = C.Slab({
		name = "Gift",
		color = "purple",
		size = UDim2.fromOffset(size, size),
		position = position,
		lip = 4,
		radius = 3,
		order = order,
		onActivated = function()
			Toast.Show("Gifting is coming soon!", "info")
		end,
	})
	local icon = Icons.make("gift", UDim2.fromScale(0.72, 0.72))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ZIndex = 6
	icon.Parent = gift.content
	gift.root.Parent = parent
	return gift
end

-- Robux price button: robux icon + price, optional second line ("10 Eggs").
local function priceButton(props)
	local button = C.Slab({
		name = props.name or "Buy",
		color = props.color or "green",
		size = props.size,
		position = props.position,
		lip = 4,
		radius = 3,
		order = props.order or 0,
		sweep = true,
		onActivated = props.onActivated,
	})
	local twoLines = props.sub ~= nil
	local row = C.new("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		Size = if twoLines then UDim2.new(1, 0, 0.55, 0) else UDim2.fromScale(1, 1),
		ZIndex = 6,
		Parent = button.content,
	})
	C.list(row, Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local iconSize = if twoLines then 26 else 34
	local icon = Icons.make("robux", UDim2.fromOffset(iconSize, iconSize))
	icon.LayoutOrder = 0
	icon.ZIndex = 7
	icon.Parent = row
	local label = C.Text(if twoLines then "button" else "buttonLarge", "", { parent = row, auto = "x", size = UDim2.fromScale(0, 1), order = 1, z = 7, name = "Price" })
	if twoLines then
		C.Text("button", props.sub, { parent = button.content, size = UDim2.new(1, -8, 0.42, 0), position = UDim2.new(0, 4, 0.52, 0), z = 7, name = "Sub" })
	end
	return {
		root = button.root,
		slab = button,
		setPrice = function(robux: number)
			icon.Visible = true
			label.Text = Format.Number(robux)
		end,
		setText = function(text: string)
			icon.Visible = false
			label.Text = text
		end,
	}
end

---------------------------------------------------------------------------
-- Featured: Robux egg banner
---------------------------------------------------------------------------
local function buildFeatured(body: Instance, order: number)
	local featured = ShopConfig.Featured
	local egg = PetsConfig.PaidEggsById[featured.egg]
	local banner = card({ name = "FeaturedEgg", size = UDim2.fromOffset(WIDTH, 310), order = order, parent = body, from = "#1D2B66", via = "#4B3C8E", to = "#B4628F", rotation = 90, edge = 5, edgeColor = Color3.fromHex("#E8B33A"), edgeTransparency = 0 })
	local trim = C.new("Frame", { Name = "Trim", BackgroundTransparency = 1, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), Parent = banner })
	C.corner(trim, 3)
	C.stroke(trim, 2, Color3.fromHex("#7A4A12"), 0)

	-- PLACEHOLDER egg art: register "egg_<id>" (e.g. egg_CelestialEgg) to replace it.
	if C.Sunburst then -- optional in older copies of the kit
		C.Sunburst({ sizePx = 260, position = UDim2.fromOffset(98, 150), z = 1, parent = banner })
	end
	local eggArt = Icons.make(if Icons.has("egg_" .. egg.id) then "egg_" .. egg.id else "egg", UDim2.fromOffset(150, 150))
	eggArt.AnchorPoint = Vector2.new(0.5, 0.5)
	eggArt.Position = UDim2.fromOffset(98, 150)
	eggArt.ZIndex = 3
	eggArt.Parent = banner

	local badge = C.Slab({ name = "Badge", color = "red", size = UDim2.fromOffset(150, 42), lip = 4, radius = 3, studs = false, position = UDim2.fromOffset(18, 14), z = 6 })
	badge.root.Rotation = -8
	local badgeText = C.Text("button", "LIMITED!", { parent = badge.content, z = 8, name = "Label" })
	badge.root.Parent = banner

	C.Text("titleLarge", string.upper(egg.name), { parent = banner, shadow = true, size = UDim2.fromOffset(520, 56), position = UDim2.fromOffset(220, 14), color = Color3.fromHex("#FFF4D6"), z = 4, name = "Title" })
	C.Text("label", featured.tagline, { parent = banner, size = UDim2.fromOffset(520, 28), position = UDim2.fromOffset(220, 72), z = 4, name = "Tagline" })
	local timer = C.Text("small", "", { parent = banner, size = UDim2.fromOffset(520, 22), position = UDim2.fromOffset(220, 100), color = GOLD, z = 4, name = "Timer" })

	-- Pet cards with their odds: the same odds the server rolls (no luck on paid eggs).
	local shown = Odds.Shown(Odds.Flatten(Formula.EggTiers(egg.id)))
	local cards = C.new("Frame", { Name = "Pets", BackgroundTransparency = 1, Position = UDim2.fromOffset(178, 126), Size = UDim2.fromOffset(590, 110), ZIndex = 3, Parent = banner })
	C.list(cards, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom)
	for i, row in shown do
		local def = PetsConfig.PetsById[row.id]
		local rarity = Rarities.ByName[def.rarity]
		local size = 76 + (i - 1) * 6
		local petCard = C.new("Frame", { Name = def.id, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), LayoutOrder = i, ZIndex = 3, Parent = cards })
		C.corner(petCard, 4)
		C.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rarity.color:Lerp(Color3.new(0, 0, 0), 0.55), rarity.color:Lerp(Color3.new(1, 1, 1), 0.15)), Parent = petCard })
		C.stroke(petCard, 2, OUTLINE)
		-- PLACEHOLDER pet art: a generated portrait (register "pet_<id>" for real art).
		local portrait = Ui.portrait({ key = "pet_" .. def.id, text = Ui.initials(def.name), color = def.color, size = math.floor(size * 0.6), position = UDim2.new(0.5, 0, 1, -4), anchor = Vector2.new(0.5, 1), parent = petCard })
		portrait.root.ZIndex = 4
		C.Text("button", row.text, { parent = petCard, size = UDim2.new(1, -4, 0, 26), position = UDim2.fromOffset(2, 2), z = 6, name = "Chance" })
	end

	-- Buttons: [gift][price / n Eggs] x3
	local buttons = C.new("Frame", { Name = "Buy", BackgroundTransparency = 1, Position = UDim2.fromOffset(170, 244), Size = UDim2.fromOffset(600, 56), ZIndex = 5, Parent = banner })
	C.list(buttons, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local restrictedNote = C.Text("label", "Not available for your account.", { parent = banner, size = UDim2.fromOffset(600, 40), position = UDim2.fromOffset(170, 252), color = Palette.white, z = 6, name = "Restricted" })
	restrictedNote.Visible = false
	for i, key in featured.products do
		local product = ShopConfig.ProductByKey[key]
		if i > 1 then
			C.new("Frame", { Name = "Gap", BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 10), LayoutOrder = i * 3 - 3, Parent = buttons })
		end
		giftButton(buttons, 52, i * 3 - 2)
		local price = priceButton({ name = key, color = if i == 1 then "purple" else "green", sub = product.name, size = UDim2.fromOffset(130, 52), order = i * 3 - 1, onActivated = function()
			prompt("product", key)
		end })
		price.root.Parent = buttons
		fetchPrice("product", product, price.setPrice)
	end

	-- Players whose policy restricts paid random items see a note instead of the buttons.
	local restricted = false
	task.spawn(function()
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, Players.LocalPlayer)
		restricted = not ok or (type(info) == "table" and info.ArePaidRandomItemsRestricted == true)
		buttons.Visible = not restricted
		restrictedNote.Visible = restricted
	end)

	return function()
		local ends = featured.endsAt
		badgeText.Text = if ends > 0 then "LIMITED!" else "NEW!"
		if ends <= 0 then
			timer.Text = ""
			return
		end
		local left = ends - Store.ServerTime()
		if left <= 0 then
			timer.Text = "No longer available"
			buttons.Visible = false
		else
			local d = left // 86400
			local h = (left % 86400) // 3600
			local m = (left % 3600) // 60
			timer.Text = if d > 0 then `Leaves the shop in {d}d {h}h` else `Leaves the shop in {h}h {m}m`
			buttons.Visible = not restricted
		end
	end
end

---------------------------------------------------------------------------
-- Game passes
---------------------------------------------------------------------------
local function passCard(parent: Instance, key: string, wide: boolean, order: number)
	local pass = ShopConfig.PassByKey[key]
	local style = PASS_STYLE[key]
	local width = if wide then WIDTH else (WIDTH - 12) / 2
	local frame = card({ name = key, size = UDim2.fromOffset(width, 210), order = order, parent = parent, from = style.from, via = style.via, to = style.to })
	local iconName = if Icons.has("pass_" .. key) then "pass_" .. key else style.icon
	local iconSize = if wide then 170 else 104
	local icon = Icons.make(iconName, UDim2.fromOffset(iconSize, iconSize))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = if wide then UDim2.fromOffset(110, 105) else UDim2.fromOffset(76, 64)
	icon.ZIndex = 3
	icon.Parent = frame
	local textLeft = if wide then 220 else 150
	C.Text("title", pass.name, { parent = frame, shadow = true, size = UDim2.new(1, -(textLeft + 12), 0, 46), position = UDim2.fromOffset(textLeft, 14), z = 4, name = "Name" })
	local benefit = C.Text("label", highlight(style.text), { parent = frame, size = UDim2.new(1, -(textLeft + 12), 0, 30), position = UDim2.fromOffset(textLeft, 66), z = 4, name = "Benefit" })
	benefit.RichText = true

	local buyWidth = if wide then 420 else width - 130
	local rowX = if wide then 260 else 40
	giftButton(frame, 70, 0, UDim2.fromOffset(rowX, 122))
	local price = priceButton({ name = "Buy", size = UDim2.fromOffset(buyWidth, 70), position = UDim2.fromOffset(rowX + 80, 122), onActivated = function()
		prompt("pass", key)
	end })
	price.root.Parent = frame
	fetchPrice("pass", pass, price.setPrice)
	return price
end

local function buildPasses(body: Instance, order: number)
	local holder = C.new("Frame", { Name = "Passes", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(WIDTH, 0), LayoutOrder = order, Parent = body })
	C.list(holder, Enum.FillDirection.Vertical, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	local buttons = {}
	for r, keys in PASS_ROWS do
		local row = C.new("Frame", { Name = "Row" .. r, BackgroundTransparency = 1, Size = UDim2.fromOffset(WIDTH, 210), LayoutOrder = r, Parent = holder })
		C.list(row, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
		for i, key in keys do
			buttons[key] = passCard(row, key, #keys == 1, i)
		end
	end
	return function()
		for key, price in buttons do
			if Store.passes[key] == true then
				price.setText("OWNED")
				price.slab.setColor("grey")
				price.slab.setEnabled(false)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Boosts
---------------------------------------------------------------------------
local function buildBoosts(body: Instance, order: number)
	local row = C.new("Frame", { Name = "Boosts", BackgroundTransparency = 1, Size = UDim2.fromOffset(WIDTH, 300), LayoutOrder = order, Parent = body })
	C.list(row, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	local width = (WIDTH - 24) / 3
	for i, key in BOOSTS do
		local product = ShopConfig.ProductByKey[key]
		local frame = card({ name = key, size = UDim2.fromOffset(width, 300), order = i, parent = row, from = "#FF9FB0", via = "#FFD98A", to = "#8FD3FF", rotation = 30 })
		local icon = Icons.make("aura", UDim2.fromOffset(96, 96))
		icon.Position = UDim2.fromOffset(12, 12)
		icon.ZIndex = 3
		icon.Parent = frame
		local minutes = (product.seconds or 0) // 60
		local duration = if minutes >= 60 then `{minutes // 60} {if minutes >= 120 then "Hours" else "Hour"}` else `{minutes} Min`
		C.Text("title", "2x Aura", { parent = frame, shadow = true, size = UDim2.new(1, -118, 0, 44), position = UDim2.fromOffset(112, 18), z = 4, name = "Name" })
		C.Text("label", duration, { parent = frame, size = UDim2.new(1, -118, 0, 30), position = UDim2.fromOffset(112, 64), z = 4, name = "Duration" })
		local text = C.Text("label", highlight(`[2x] Aura for [{string.lower(duration)}]!\nStacks with more time.`), { parent = frame, wrap = true, size = UDim2.new(1, -20, 0, 70), position = UDim2.fromOffset(10, 120), z = 4, name = "Benefit" })
		text.RichText = true
		local price = priceButton({ name = "Buy", size = UDim2.new(1, -28, 0, 70), position = UDim2.new(0, 14, 1, -86), onActivated = function()
			prompt("product", key)
		end })
		price.root.Parent = frame
		fetchPrice("product", product, price.setPrice)
	end
end

---------------------------------------------------------------------------
-- Codes
---------------------------------------------------------------------------
local function buildCodes(body: Instance, order: number)
	local frame = card({ name = "Codes", size = UDim2.fromOffset(WIDTH, 260), order = order, parent = body, from = "#4F63F0", via = "#8B4DE8", to = "#4F63F0", rotation = 20 })
	C.Text("titleLarge", "CODES", { parent = frame, shadow = true, size = UDim2.new(1, 0, 0, 60), position = UDim2.fromOffset(0, 20), z = 4, name = "Title" })
	C.Text("label", Config.Codes.Hint, { parent = frame, size = UDim2.new(1, -40, 0, 30), position = UDim2.fromOffset(20, 84), z = 4, name = "Hint" })
	local box = C.new("TextBox", {
		Name = "Input",
		BackgroundColor3 = Color3.fromHex("#22203A"),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(64, 140),
		Size = UDim2.fromOffset(420, 76),
		FontFace = Stud.Theme.Text.buttonLarge.font,
		PlaceholderText = "Enter code here",
		PlaceholderColor3 = Color3.fromHex("#9C9AB4"),
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 32,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 4,
		Parent = frame,
	})
	C.corner(box, 12)
	-- Border mode: a UIStroke on a TextBox would otherwise outline the text.
	C.new("UIStroke", { Thickness = 3, Color = Color3.fromHex("#E9E6FF"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = box })
	C.pad(box, 0, 18)
	local busy = false
	local redeem = C.Slab({
		name = "Redeem",
		color = "green",
		size = UDim2.fromOffset(210, 76),
		position = UDim2.fromOffset(500, 140),
		lip = 4,
		radius = 3,
		sweep = true,
		z = 4,
		onActivated = function()
			if busy or box.Text == "" then
				return
			end
			busy = true
			local result = Net.Request("RedeemCode", string.sub(box.Text, 1, 24))
			if result.ok then
				Toast.Show(`Code {result.data.code} redeemed!`, "good")
				box.Text = ""
			else
				Toast.Result(result)
			end
			task.wait(1)
			busy = false
		end,
	})
	C.Text("buttonLarge", "Redeem", { parent = redeem.content, z = 8, name = "Label" })
	redeem.root.Parent = frame
end

---------------------------------------------------------------------------

local function build(window)
	local body = window.body
	sectionTitle("Featured", GOLD, 1, body)
	local refreshFeatured = buildFeatured(body, 2)
	sectionTitle("Game Passes", LIME, 3, body)
	local refreshPasses = buildPasses(body, 4)
	sectionTitle("Boosts", GOLD, 5, body)
	buildBoosts(body, 6)
	sectionTitle("Codes", GOLD, 7, body)
	buildCodes(body, 8)
	C.new("Frame", { Name = "Bottom", BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 8), LayoutOrder = 9, Parent = body })

	-- The countdown ticks only while the shop is open.
	task.spawn(function()
		while true do
			task.wait(1)
			if Menus.IsOpen("Shop") then
				refreshFeatured()
			end
		end
	end)

	return function()
		refreshFeatured()
		refreshPasses()
	end
end

function Shop.Register()
	Menus.Define({
		name = "Shop",
		title = "Shop",
		theme = "shop",
		size = Vector2.new(840, 600),
		dark = true,
		bodyGap = 10,
		hud = { label = "Shop", icon = "shop", side = "left", order = 1, color = "pink" },
		build = build,
	})
end

return Shop
