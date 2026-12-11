--!strict
-- Client-side mirror of the server state. Read-only: the server is the truth.
--   Store.data / Store.stats / Store.passes   last snapshot (lists, levels)
--   Store.Aura() / Store.Level() / Store.Wins() live numbers from attributes
--   Store.Changed                             fires after a new snapshot
--   Store.NumbersChanged                      fires when Aura/Wins attributes move

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Signal = require(Shared:WaitForChild("Signal"))
local Formula = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Formula"))

local player = Players.LocalPlayer

local Store = {}
Store.Changed = Signal.new()
Store.NumbersChanged = Signal.new()
Store.data = nil :: any
Store.stats = nil :: any
Store.passes = {} :: { [string]: boolean }
Store.ready = false
Store.serverOffset = 0 -- serverTime - os.time() at the last snapshot

function Store.Aura(): number
	return (player:GetAttribute("Aura") :: number?) or 0
end

-- Level comes from Aura (see Formula.Level); worked out here so it never lags.
function Store.Level(): number
	return Formula.Level(Store.Aura())
end

function Store.Wins(): number
	return (player:GetAttribute("Wins") :: number?) or 0
end

function Store.ServerTime(): number
	return os.time() + Store.serverOffset
end

local function apply(snap: any)
	Store.data = snap.data
	Store.stats = snap.stats
	Store.passes = snap.passes or {}
	Store.serverOffset = (snap.serverTime or os.time()) - os.time()
	Store.ready = true
	Store.Changed:Fire()
end

function Store.Start()
	Net.On("State", apply)
	for _, name in { "Aura", "Wins" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			Store.NumbersChanged:Fire()
		end)
	end
	-- The first push may arrive before this script listens: ask once.
	task.spawn(function()
		while not Store.ready do
			if player:GetAttribute("DataReady") then
				local result = Net.Request("GetState")
				if result.ok then
					apply(result.data)
				end
			end
			task.wait(2)
		end
	end)
end

-- Yields until the first snapshot.
function Store.WaitReady()
	while not Store.ready do
		Store.Changed:Wait()
	end
end

return Store
