--!strict
-- New-player tutorial. The server owns the step (data.TutorialStep, mirrored
-- to the "TutorialStep" attribute); the client only shows hints.
--   1  Click anywhere for Aura        -> done after Balance.TutorialClicks clicks
--   2  Break your first wall          -> done when wall 1 of world 1 is broken
--   3  Open Titles                    -> the client reports it (harmless: UI only)
--   4  Roll a title (free)            -> one free roll is granted on entering
--                                        this step; the roll gives Titles.Starter
--   5  Done (Balance.TutorialDone)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Server = ServerScriptService:WaitForChild("Server")
local GameData = require(Server.Services.GameData)
local Collection = require(Server.Services.Collection)

local Balance = Config.Balance
local DONE = Balance.TutorialDone

local Tutorial = {}

local function setStep(player: Player, data: { [string]: any }, step: number)
	if data.TutorialStep == step then
		return
	end
	data.TutorialStep = step
	if step == 4 then
		data.FreeRolls += 1 -- the tutorial roll is free
	end
	player:SetAttribute("TutorialStep", step)
	GameData.Changed(player, true)
end

local function check(player: Player)
	local data = GameData.Get(player)
	if not data or data.TutorialStep >= DONE then
		return
	end
	if data.TutorialStep == 1 and data.TotalClicks >= Balance.TutorialClicks then
		setStep(player, data, 2)
	end
	if data.TutorialStep == 2 and (data.MaxWall[1] or 0) >= 1 then
		setStep(player, data, 3)
	end
	-- Step 4 needs its free roll; re-grant it if a save was cut short before it was used.
	if data.TutorialStep == 4 and data.FreeRolls < 1 then
		data.FreeRolls = 1
		GameData.Changed(player, true)
	end
end

function Tutorial.Init()
	if not Balance.TutorialEnabled then
		return
	end
	Net.Handle("TutorialOpenedTitles", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = GameData.Get(player)
			if data and data.TutorialStep == 3 then
				setStep(player, data, 4)
			end
			return Net.ok()
		end,
	})

	Net.Handle("SkipTutorial", {
		rate = { burst = 2, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = GameData.Get(player)
			if data and data.TutorialStep < DONE then
				setStep(player, data, DONE)
			end
			return Net.ok()
		end,
	})

	Collection.TitleRolled:Connect(function(player: Player)
		local data = GameData.Get(player)
		if data and data.TutorialStep == 4 then
			setStep(player, data, DONE)
		end
	end)

	GameData.Ready:Connect(function(player: Player)
		check(player)
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				check(player)
			end
		end
	end)
end

return Tutorial
