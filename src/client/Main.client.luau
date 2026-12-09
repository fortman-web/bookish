--!nonstrict
-- Client bootstrap: builds the UI and starts every controller.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Client = script.Parent
local Store = require(Client.Store)
local Kit = require(Client.UI.Kit)
local Windows = require(Client.UI.Windows)
local Toast = require(Client.UI.Toast)
local Hud = require(Client.UI.Hud)
local Panels = Client.UI.Panels

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Main UI (scaled to the screen by the HUD).
local screenGui = Kit.new("ScreenGui", {
	Name = "GameUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})
-- Click pop text lives in an unscaled layer so it lines up with the cursor.
local clickLayer = Kit.new("ScreenGui", {
	Name = "ClickLayer",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	DisplayOrder = 5,
	Parent = playerGui,
})

Store.Start()
Windows.Mount(screenGui)
Toast.Mount(screenGui)
Hud.Mount(screenGui)

require(Panels.Progress).Register()
require(Panels.Pets).Register(screenGui)
require(Panels.Titles).Register()
require(Panels.Inventory).Register()
require(Panels.Worlds).Register()
require(Panels.Rewards).Register()
require(Panels.Shop).Register()

require(Client.Controllers.Input).Mount(clickLayer)
require(Client.Controllers.Walls).Mount(screenGui)
require(Client.Controllers.Followers).Mount()
require(Client.Controllers.Nametags).Mount()
require(Client.Controllers.WorldFX).Mount()

Net.On("Notify", function(text: string, kind: string, extra: any)
	Toast.Show(text, kind)
	if extra and extra.openDaily then
		task.delay(1.5, function()
			Windows.Open("Daily")
		end)
	end
end)
Net.On("Announce", function(text: string, color: Color3?)
	Toast.Announce(text, color)
end)

task.spawn(function()
	Store.WaitReady()
	Toast.Show("Click anywhere to gain Aura. Your heroes break walls for you!", "info")
end)
