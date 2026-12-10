--!strict
-- Code redemption (shop "Codes"). Codes live in Config.Codes; each works once
-- per player (data.RedeemedCodes). The client only sends the typed text.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Server = ServerScriptService:WaitForChild("Server")
local GameData = require(Server.Services.GameData)

local T = Net.T
local Codes = {}

function Codes.Init()
	Net.Handle("RedeemCode", {
		rate = { burst = 3, perSecond = 0.5 },
		args = { T.string(24) },
		handler = function(player: Player, text: string)
			local data = GameData.Get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local key = string.upper((string.gsub(text, "%s", "")))
			local code = Config.Codes.ByCode[key]
			if not code or (code.expires > 0 and os.time() >= code.expires) then
				return Net.fail("InvalidCode")
			end
			if data.RedeemedCodes[key] then
				return Net.fail("CodeUsed")
			end
			data.RedeemedCodes[key] = true
			if code.wins then
				GameData.AddWins(player, data, code.wins)
			end
			if code.rolls then
				data.FreeRolls += code.rolls
			end
			if code.boost then
				GameData.AddBoost(data, code.boost.kind, code.boost.seconds)
			end
			GameData.Changed(player, true)
			return Net.ok({ code = key })
		end,
	})
end

return Codes
