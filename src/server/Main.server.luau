--!strict
-- Bootstrap: the only server Script. Order matters:
--   1. PlayerData.Configure   (store name, schema)
--   2. service Init()         (each registers its data slice and remotes)
--   3. map build, leaderboards
--   4. PlayerData.Start       (loads players last, after every slice exists)

local ServerScriptService = game:GetService("ServerScriptService")

local Server = ServerScriptService:WaitForChild("Server")
local Services = Server:WaitForChild("Services")
local LihFolk = Server:WaitForChild("LihFolk")

local PlayerData = require(LihFolk.PlayerData)
local Leaderboard = require(LihFolk.Leaderboard)

local GameData = require(Services.GameData)
local Notify = require(Services.Notify)
local Monetization = require(Services.Monetization)
local Progression = require(Services.Progression)
local Runs = require(Services.Runs)
local Collection = require(Services.Collection)
local Tutorial = require(Services.Tutorial)
local Codes = require(Services.Codes)
local Rewards = require(Services.Rewards)
local MapBuilder = require(Services.MapBuilder)

-- 1. Data layer. Never rename storeName after launch (it would wipe saves).
PlayerData.Configure({
	storeName = "AuraWalls_PlayerData_v1",
	schemaVersion = 1,
	migrations = {},
})

-- 2. Services
Notify.Init()
GameData.Init()
Monetization.Init()
Progression.Init()
Runs.Init()
Collection.Init()
Tutorial.Init()
Codes.Init()
Rewards.Init()

-- 3. World and global leaderboards
MapBuilder.Build()

Leaderboard.Init({
	writeSeconds = 120,
	refreshSeconds = 120,
	boards = {
		Wins = {
			storeName = "LB_TotalWins_v1",
			period = "all",
			encode = Leaderboard.LogEncode,
			decode = Leaderboard.LogDecode,
			source = function(_player: Player, profile: PlayerData.Profile): number
				return profile.Data.Game.TotalWins
			end,
		},
		Rebirths = {
			storeName = "LB_Rebirths_v1",
			period = "all",
			source = function(_player: Player, profile: PlayerData.Profile): number
				return profile.Data.Game.Rebirths
			end,
		},
		Walls = {
			storeName = "LB_Walls_v1",
			period = "all",
			source = function(_player: Player, profile: PlayerData.Profile): number
				local total = 0
				for _, wall in profile.Data.Game.MaxWall do
					total += wall
				end
				return total
			end,
		},
	},
})

-- 4. Load players last.
PlayerData.Start()
