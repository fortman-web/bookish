--!nonstrict
-- Client bootstrap: LihFolk UI (menus, HUD, toasts) and the world controllers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Client = script.Parent
local Store = require(Client.Store)
local Settings = require(Client.Settings)
local Menus = require(Client.UI.Menus)
local Toast = require(Client.UI.Toast)
local Hud = require(Client.UI.Hud)
local Panels = Client.UI.Panels

Store.Start()
Menus.Start()
Toast.Mount()

-- Launch order: left grid (two columns), then the right column.
require(Panels.Heroes).Register()
require(Panels.Pets).Register()
require(Panels.Upgrades).Register()
require(Panels.Titles).Register()
require(Panels.Items).Register()
require(Panels.Index).Register()
require(Panels.Worlds).Register()
require(Panels.Rebirth).Register()
require(Panels.SettingsPanel).Register()
require(Panels.Shop).Register()
require(Panels.Rewards).Register()

Hud.Mount()
require(Client.UI.Tutorial).Mount()
Settings.Start()

require(Client.Controllers.Input).Mount()
require(Client.Controllers.Walls).Mount()
require(Client.Controllers.Followers).Mount()
require(Client.Controllers.Nametags).Mount()
require(Client.Controllers.WorldFX).Mount()

Net.On("Notify", function(text: string, kind: string, extra: any)
	Toast.Show(text, kind)
	if extra and extra.openDaily then
		task.delay(1.5, function()
			if not Menus.IsOpen("Daily") then
				Menus.Open("Daily")
			end
		end)
	end
end)
Net.On("Announce", function(text: string, color: Color3?)
	Toast.Announce(text, color)
end)

task.spawn(function()
	Store.WaitReady()
	Toast.Show("Click anywhere to gain Aura. Walk into the lane to break walls!", "info")
end)
