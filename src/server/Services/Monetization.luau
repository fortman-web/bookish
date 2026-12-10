--!strict
-- Game passes and developer products.
--   * Pass ownership: UserOwnsGamePassAsync on join (errors retried, never
--     cached as "not owned"), updated by PromptGamePassPurchaseFinished.
--     Pass benefits are derived from this cache, never saved.
--   * Products: the ONLY ProcessReceipt in the game. Grants go through
--     PlayerData.ProcessPurchaseAsync, which records the PurchaseId in the
--     same save as the grant, so a receipt is granted exactly once.
-- Ids of 0 are placeholders: never prompted, never granted.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Odds = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Odds"))
local Formula = require(Game:WaitForChild("Formula"))
local Server = ServerScriptService:WaitForChild("Server")
local PlayerData = require(Server:WaitForChild("LihFolk"):WaitForChild("PlayerData"))
local GameData = require(Server.Services.GameData)

local Shop = Config.Shop
local T = Net.T

local Monetization = {}

local owned: { [Player]: { [string]: boolean } } = {}
local passKeyById: { [number]: string } = {}
local productKeyById: { [number]: string } = {}
local restricted: { [Player]: boolean } = {}
local hatchPush = nil
local rng = Random.new()

-- Paid random items (the Robux egg) are refused for players whose policy
-- restricts them. A failed lookup counts as restricted and is not cached.
local function paidRandomRestrictedAsync(player: Player): boolean
	local cached = restricted[player]
	if cached ~= nil then
		return cached
	end
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	if not ok or type(info) ~= "table" then
		return true
	end
	local value = info.ArePaidRandomItemsRestricted == true
	restricted[player] = value
	return value
end

-- Hatches a Robux egg into the profile (inside the purchase save). Odds are
-- the shown ones: no egg luck. Pets go into free equip slots like a normal hatch.
local function hatchPaidEgg(player: Player, data: { [string]: any }, eggId: string, count: number, results: { any })
	local finals = Odds.Flatten(Formula.EggTiers(eggId))
	local stats = GameData.Stats(player)
	local slots = if stats then stats.equipSlots else 0
	local equipped = 0
	for _, pet in data.Pets do
		if pet.E then
			equipped += 1
		end
	end
	for _ = 1, count do
		local pick = Odds.Pick(finals, rng)
		local uid = HttpService:GenerateGUID(false)
		local equip = equipped < slots
		if equip then
			equipped += 1
		end
		data.Pets[uid] = { Id = pick.id, E = equip }
		data.PetsSeen[pick.id] = true
		table.insert(results, { uid = uid, id = pick.id })
	end
	data.Hatches += count
end

local function checkPassAsync(player: Player, passId: number): boolean?
	for attempt = 1, 3 do
		local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
		if ok then
			return result
		end
		task.wait(attempt * 2)
	end
	return nil -- unknown: try again later, never treat as "not owned" for good
end

local function publish(player: Player)
	local passes = owned[player] or {}
	GameData.SetPassOwnership(player, table.clone(passes))
	for _, pass in Shop.Passes do
		player:SetAttribute("Pass_" .. pass.key, passes[pass.key] == true)
	end
	GameData.Refresh(player)
end

local function loadPasses(player: Player)
	local passes: { [string]: boolean } = {}
	owned[player] = passes
	local unknown = {}
	for _, pass in Shop.Passes do
		if pass.id > 0 then
			local result = checkPassAsync(player, pass.id)
			if result == nil then
				table.insert(unknown, pass)
			else
				passes[pass.key] = result
			end
		end
	end
	publish(player)
	-- Retry the ones that errored in the background.
	if #unknown > 0 then
		task.delay(30, function()
			if player.Parent ~= Players then
				return
			end
			for _, pass in unknown do
				local result = checkPassAsync(player, pass.id)
				if result ~= nil then
					passes[pass.key] = result
				end
			end
			publish(player)
		end)
	end
end

function Monetization.Owns(player: Player, key: string): boolean
	local passes = owned[player]
	return passes ~= nil and passes[key] == true
end

local function grantProduct(player: Player, key: string, results: { any }): (PlayerData.Profile) -> boolean
	local product = Shop.ProductByKey[key]
	return function(profile: PlayerData.Profile): boolean
		local data = profile.Data.Game
		table.clear(results)
		if product.boost and product.seconds then
			GameData.AddBoost(data, product.boost, product.seconds)
		end
		if product.egg and product.count then
			hatchPaidEgg(player, data, product.egg, product.count, results)
		end
		return true
	end
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local key = productKeyById[receipt.ProductId]
	if not key then
		warn(`[Monetization] unknown product id {receipt.ProductId}; leaving receipt pending`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = PlayerData.WaitForProfile(player, 15)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local entry: PlayerData.PurchaseEntry = {
		Id = tostring(receipt.PurchaseId),
		Product = key,
		Robux = tonumber(receipt.CurrencySpent) or 0,
		Time = os.time(),
	}
	local results = {}
	local result = PlayerData.ProcessPurchaseAsync(player, entry, grantProduct(player, key, results))
	if result == "granted" or result == "duplicate" then
		if result == "granted" then
			GameData.Changed(player, true)
			local product = Shop.ProductByKey[key]
			if product.egg and #results > 0 and hatchPush then
				hatchPush:Fire(player, product.egg, results) -- client plays the hatch reveal
			end
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Monetization.Init()
	for _, pass in Shop.Passes do
		if pass.id > 0 then
			passKeyById[pass.id] = pass.key
		end
	end
	for _, product in Shop.Products do
		if product.id > 0 then
			productKeyById[product.id] = product.key
		end
	end

	GameData.Ready:Connect(function(player: Player)
		task.spawn(loadPasses, player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		owned[player] = nil
		restricted[player] = nil
	end)
	hatchPush = Net.Push("PaidHatch")

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		local key = passKeyById[passId]
		if not key or not purchased then
			return
		end
		-- Confirm with the API rather than trusting the event alone.
		local result = checkPassAsync(player, passId)
		local passes = owned[player]
		if passes and result ~= nil then
			passes[key] = result
			publish(player)
		end
	end)

	-- Purchases are prompted from the server so ids stay server-validated.
	Net.Handle("PromptPurchase", {
		rate = { burst = 3, perSecond = 0.5 },
		args = { T.oneOf({ "pass", "product" }), T.string(32, "^[%w_]+$") },
		handler = function(player: Player, kind: string, key: string)
			if kind == "pass" then
				local pass = Shop.PassByKey[key]
				if not pass or pass.id <= 0 then
					return Net.fail("NotAvailable")
				end
				if Monetization.Owns(player, key) then
					return Net.fail("AlreadyOwned")
				end
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
				return Net.ok()
			end
			local product = Shop.ProductByKey[key]
			if not product or product.id <= 0 then
				return Net.fail("NotAvailable")
			end
			if not GameData.Get(player) then
				return Net.fail("NotReady")
			end
			if product.egg then
				local ends = Shop.Featured.endsAt
				if ends > 0 and os.time() >= ends then
					return Net.fail("NotAvailable")
				end
				if paidRandomRestrictedAsync(player) then
					return Net.fail("Restricted")
				end
			end
			MarketplaceService:PromptProductPurchase(player, product.id)
			return Net.ok()
		end,
	})

	MarketplaceService.ProcessReceipt = processReceipt
end

return Monetization
