--!strict
-- Server -> client toasts and reward pop-ups. Text is built on the server
-- from server values only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Notify = {}

local push: Net.Push? = nil
local announce: Net.Push? = nil

function Notify.Init()
	push = Net.Push("Notify")
	announce = Net.Push("Announce")
end

-- kind: "info" | "good" | "bad" | "rare"
function Notify.Send(player: Player, text: string, kind: string?, extra: { [string]: any }?)
	if push then
		push:Fire(player, text, kind or "info", extra)
	end
end

-- Server-wide message for very rare drops ("X hatched a Secret pet!").
function Notify.Announce(text: string, color: Color3?)
	if announce then
		announce:FireAll(text, color)
	end
end

return Notify
