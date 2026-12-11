--!strict
-- Aura generation (manual clicks and the server-side Auto Clicker; there is
-- no passive income), training dummies, rebirth, characters, upgrades and the
-- Auto Clickers: free for group members, OP (3x faster) with a game pass.
-- Auto Rebirth (game pass): when on, the server rebirths the player as soon
-- as they can afford it. The switch lives for the session (attribute
-- "AutoRebirth") and turns off if the pass is somehow not owned.
--
-- Clicks: the client only says "I clicked". The server decides how much
-- Aura that is, and manual clicks spend from a per-player token bucket of
-- Balance.MaxClicksPerSecond, so an exploit that spams the remote earns
-- exactly as much as a fast honest clicker. Excess is dropped silently.
-- Auto clicks are generated here on the server at a fixed rate per mode.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Signal = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Signal"))
local Server = ServerScriptService:WaitForChild("Server")
local GameData = require(Server.Services.GameData)
local Notify = require(Server.Services.Notify)

local Balance = Config.Balance
local T = Net.T

local Progression = {}
Progression.Rebirthed = Signal.new() -- (player, rebirths)

type Bucket = { tokens: number, updated: number }
local buckets: { [Player]: Bucket } = {}
local autoClick: { [Player]: string? } = {} -- "free" | "op"
local groupMember: { [Player]: { member: boolean, checked: number } } = {}
local activeDummy: { [Player]: number } = {}
local autoRebirth: { [Player]: boolean } = {}

local GROUP_RECHECK_SECONDS = 20

---------------------------------------------------------------------------
-- Dummies
---------------------------------------------------------------------------

-- Multiplier of the unlocked dummy the player is standing at (1 if none).
local function dummyMultiplier(player: Player, data: { [string]: any }): (number, number)
	local character = player.Character
	-- lihfolk-ignore: findfirstchild-chain (guarded by `character and`, result checked below)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return 1, 0
	end
	local pos = root.Position
	for index, dummy in Formula.Dummies(data.World) do
		if Formula.OnDummyPad(Formula.DummyPosition(data.World, index), pos) then
			if data.Rebirths >= dummy.rebirths then
				return dummy.multiplier, index
			end
			return 1, 0
		end
	end
	return 1, 0
end

---------------------------------------------------------------------------
-- Clicking
---------------------------------------------------------------------------

local function takeToken(player: Player): boolean
	local now = os.clock()
	local bucket = buckets[player]
	if not bucket then
		bucket = { tokens = Balance.MaxClicksPerSecond, updated = now }
		buckets[player] = bucket
	end
	bucket.tokens = math.min(Balance.MaxClicksPerSecond, bucket.tokens + (now - bucket.updated) * Balance.MaxClicksPerSecond)
	bucket.updated = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function click(player: Player, auto: boolean?): boolean
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	if not data or not stats then
		return false
	end
	if not auto and not takeToken(player) then
		return false
	end
	local multiplier, index = dummyMultiplier(player, data)
	if activeDummy[player] ~= index then
		activeDummy[player] = index
		player:SetAttribute("Dummy", index)
	end
	GameData.AddAura(player, data, stats.perClick * multiplier)
	data.TotalClicks += 1
	GameData.Changed(player)
	return true
end

---------------------------------------------------------------------------
-- Group perk (Auto Clicker)
---------------------------------------------------------------------------

local function isGroupMemberAsync(player: Player, force: boolean): boolean
	if Balance.GroupId == 0 then
		-- Not configured yet: allow in Studio so the feature can be tested.
		return RunService:IsStudio()
	end
	local cached = groupMember[player]
	if cached and (cached.member or (not force) or os.clock() - cached.checked < GROUP_RECHECK_SECONDS) then
		return cached.member
	end
	local ok, result = pcall(player.IsInGroupAsync, player, Balance.GroupId)
	if not ok then
		return if cached then cached.member else false
	end
	groupMember[player] = { member = result == true, checked = os.clock() }
	player:SetAttribute("GroupMember", result == true)
	return result == true
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------

function Progression.Rebirth(player: Player): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local need = Formula.RebirthLevel(data.Rebirths)
	if Formula.Level(data.Aura) < need then
		return Net.fail("NeedLevel", { level = need })
	end
	data.Aura = 0
	data.Rebirths += 1
	GameData.Changed(player, true)
	Progression.Rebirthed:Fire(player, data.Rebirths)
	return Net.ok({ rebirths = data.Rebirths })
end

function Progression.BuyCharacter(player: Player): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local nextIndex = data.Character + 1
	local character = Config.Characters[nextIndex]
	if not character then
		return Net.fail("MaxCharacter")
	end
	if character.world > data.MaxWorld then
		return Net.fail("WorldLocked", { world = character.world })
	end
	if not GameData.SpendWins(data, character.price) then
		return Net.fail("NotEnoughWins")
	end
	data.Character = nextIndex
	GameData.Changed(player, true)
	return Net.ok({ character = character.id })
end

function Progression.BuyUpgrade(player: Player, id: string): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local upgrade = Formula.UpgradeById[id]
	local level = data.Upgrades[id] or 0
	if level >= upgrade.maxLevel then
		return Net.fail("MaxLevel")
	end
	if not GameData.SpendWins(data, Formula.UpgradeCost(id, level)) then
		return Net.fail("NotEnoughWins")
	end
	data.Upgrades[id] = level + 1
	GameData.Changed(player, true)
	if id == "WalkSpeed" then
		Progression.ApplyWalkSpeed(player)
	end
	return Net.ok({ level = level + 1 })
end

function Progression.ApplyWalkSpeed(player: Player)
	local stats = GameData.Stats(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if stats and humanoid then
		humanoid.WalkSpeed = stats.walkSpeed
	end
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------

function Progression.Init()
	Net.Listen("Click", {
		-- The remote's own limiter is looser than the click bucket so honest
		-- bursts are not logged as violations; the bucket does the capping.
		rate = { burst = 25, perSecond = Balance.MaxClicksPerSecond + 6 },
		args = {},
		handler = function(player: Player)
			click(player)
		end,
	})

	Net.Handle("Rebirth", {
		rate = { burst = 3, perSecond = 2 },
		args = {},
		handler = Progression.Rebirth,
	})

	Net.Handle("BuyCharacter", {
		rate = { burst = 4, perSecond = 2 },
		args = {},
		handler = Progression.BuyCharacter,
	})

	Net.Handle("BuyUpgrade", {
		rate = { burst = 10, perSecond = 6 },
		args = { T.key(Formula.UpgradeById) },
		handler = Progression.BuyUpgrade,
	})

	-- SetAutoClick(on, mode): mode "free" needs group membership, "op" needs
	-- the OP Auto Clicker pass. Only one runs at a time.
	Net.Handle("SetAutoClick", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.boolean, T.optional(T.oneOf({ "free", "op" })) },
		handler = function(player: Player, on: boolean, mode: string?)
			mode = mode or "free"
			if on and mode == "op" and not GameData.Passes(player).OPAutoClicker then
				return Net.fail("NeedPass", { pass = "OPAutoClicker" })
			end
			if on and mode == "free" and not isGroupMemberAsync(player, true) then
				return Net.fail("JoinGroup", { groupId = Balance.GroupId })
			end
			autoClick[player] = if on then mode else nil
			player:SetAttribute("AutoClick", if on then mode else "")
			return Net.ok({ on = on, mode = mode })
		end,
	})

	-- SetAutoRebirth(on): needs the Auto Rebirth pass to turn on.
	Net.Handle("SetAutoRebirth", {
		rate = { burst = 4, perSecond = 1 },
		args = { T.boolean },
		handler = function(player: Player, on: boolean)
			if on and not GameData.Passes(player).AutoRebirth then
				return Net.fail("NeedPass", { pass = "AutoRebirth" })
			end
			autoRebirth[player] = if on then true else nil
			player:SetAttribute("AutoRebirth", on)
			return Net.ok({ on = on })
		end,
	})

	GameData.Ready:Connect(function(player: Player)
		task.spawn(isGroupMemberAsync, player, false)
	end)

	Players.PlayerAdded:Connect(function(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if humanoid then
				Progression.ApplyWalkSpeed(player)
			end
		end)
	end)
	GameData.StatsChanged:Connect(function(player: Player)
		Progression.ApplyWalkSpeed(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		buckets[player] = nil
		autoClick[player] = nil
		groupMember[player] = nil
		activeDummy[player] = nil
		autoRebirth[player] = nil
	end)

	-- Auto Rebirth: checked twice a second, one rebirth per check.
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in autoRebirth do
				if not GameData.Passes(player).AutoRebirth then
					autoRebirth[player] = nil
					player:SetAttribute("AutoRebirth", false)
					continue
				end
				local data = GameData.Get(player)
				if data and Formula.CanRebirth(data.Aura, data.Rebirths) then
					local result = Progression.Rebirth(player)
					if result.ok then
						Notify.Send(player, `Auto Rebirth {data.Rebirths}! Aura multiplier is now x{Formula.RebirthMultiplier(data.Rebirths)}.`, "good")
					end
				end
			end
		end
	end)

	-- Server-side Auto Clickers: each mode clicks at its own fixed rate.
	task.spawn(function()
		local rates = { free = Balance.FreeAutoClicksPerSecond, op = Balance.OPAutoClicksPerSecond }
		local owed: { [Player]: number } = {}
		local last = os.clock()
		while true do
			task.wait(1 / Balance.OPAutoClicksPerSecond)
			local now = os.clock()
			local dt = now - last
			last = now
			for player, mode in autoClick do
				if mode == "op" and not GameData.Passes(player).OPAutoClicker then
					autoClick[player] = nil
					player:SetAttribute("AutoClick", "")
					continue
				end
				local due = (owed[player] or 0) + dt * (rates[mode] or 0)
				while due >= 1 do
					due -= 1
					click(player, true)
				end
				owed[player] = due
			end
			for player in owed do
				if not autoClick[player] then
					owed[player] = nil
				end
			end
		end
	end)
end

return Progression
