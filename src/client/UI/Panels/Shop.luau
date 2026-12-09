--!nonstrict
-- Shop window: game passes and boost products. Prices are read live from
-- the Marketplace (never hard-coded); items with id 0 show "Coming soon".

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)
local Toast = require(UI.Toast)
local Store = require(UI.Parent.Store)

local Shop = Config.Shop

local ShopPanel = {}

local priceCache: { [string]: string } = {}

local function fetchPrice(kind: string, id: number, key: string, label: TextLabel)
	if id <= 0 then
		label.Text = "Coming soon"
		return
	end
	if priceCache[key] then
		label.Text = priceCache[key]
		return
	end
	task.spawn(function()
		local infoType = if kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, infoType)
		if ok and info and info.PriceInRobux then
			priceCache[key] = `R$ {info.PriceInRobux}`
			label.Text = priceCache[key]
		else
			label.Text = "R$ ?"
		end
	end)
end

local function build(body: Frame)
	local grid = Kit.Grid(body, UDim2.fromOffset(200, 190))
	local passButtons = {}
	local order = 0
	for _, pass in Shop.Passes do
		order += 1
		local card = Kit.Card({ Parent = grid, LayoutOrder = order, Color = Kit.Darken(Kit.Colors.Good, 0.5) })
		Kit.Label({ Parent = card, Text = pass.name, Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 8), MaxTextSize = 26 })
		Kit.Label({ Parent = card, Text = pass.description, TextWrapped = true, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -14, 0, 60), Position = UDim2.fromOffset(7, 42), MaxTextSize = 16 })
		local price = Kit.Label({ Parent = card, Text = "...", TextColor3 = Kit.Colors.Wins, Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 104), MaxTextSize = 20 })
		fetchPrice("pass", pass.id, "pass:" .. pass.key, price)
		passButtons[pass.key] = Kit.Button({ Parent = card, Text = "Buy", Color = Kit.Colors.Good, Size = UDim2.new(1, -16, 0, 44), Position = UDim2.new(0, 8, 1, -52) }, function()
			Toast.Result(Net.Request("PromptPurchase", "pass", pass.key))
		end)
	end
	for _, product in Shop.Products do
		order += 1
		local card = Kit.Card({ Parent = grid, LayoutOrder = order, Color = Kit.Darken(Kit.Colors.Aura, 0.5) })
		Kit.Label({ Parent = card, Text = product.name, Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 8), MaxTextSize = 24 })
		Kit.Label({ Parent = card, Text = product.description, TextWrapped = true, TextColor3 = Kit.Colors.Muted, Size = UDim2.new(1, -14, 0, 60), Position = UDim2.fromOffset(7, 42), MaxTextSize = 16 })
		local price = Kit.Label({ Parent = card, Text = "...", TextColor3 = Kit.Colors.Wins, Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 104), MaxTextSize = 20 })
		fetchPrice("product", product.id, "product:" .. product.key, price)
		Kit.Button({ Parent = card, Text = "Buy", Color = Kit.Colors.Aura, Size = UDim2.new(1, -16, 0, 44), Position = UDim2.new(0, 8, 1, -52) }, function()
			Toast.Result(Net.Request("PromptPurchase", "product", product.key))
		end)
	end
	return function()
		for key, button in passButtons do
			local owned = Store.passes[key] == true
			button.Text = if owned then "Owned" else "Buy"
			Kit.SetButtonColor(button, if owned then Kit.Colors.Locked else Kit.Colors.Good)
		end
	end
end

function ShopPanel.Register()
	Windows.Register("Shop", "Shop", Color3.fromRGB(120, 230, 120), build, UDim2.fromOffset(720, 470))
end

return ShopPanel
