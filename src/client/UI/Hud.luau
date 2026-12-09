--!nonstrict
-- Always-on HUD: Aura / Wins / Rebirths, world and wall progress, menu
-- buttons, rebirth bar, active boosts, Auto Clicker toggle, dummy indicator.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Kit = require(script.Parent.Kit)
local Windows = require(script.Parent.Windows)
local Toast = require(script.Parent.Toast)
local Store = require(script.Parent.Parent.Store)

local player = Players.LocalPlayer
local Balance = Config.Balance

local Hud = {}

local MENU = {
	{ name = "Characters", label = "Heroes", color = Kit.Colors.Orange },
	{ name = "Pets", label = "Pets", color = Kit.Colors.Pink },
	{ name = "Upgrades", label = "Upgrades", color = Kit.Colors.Good },
	{ name = "Titles", label = "Titles", color = Kit.Colors.Aura },
	{ name = "Inventory", label = "Items", color = Kit.Colors.Blue },
	{ name = "Worlds", label = "Worlds", color = Kit.Colors.Rebirth },
	{ name = "Daily", label = "Daily", color = Kit.Colors.Wins },
	{ name = "Gifts", label = "Gifts", color = Color3.fromRGB(255, 120, 120) },
	{ name = "Shop", label = "Shop", color = Color3.fromRGB(120, 230, 120) },
}

local function statBox(parent: Instance, color: Color3, title: string, order: number)
	local box = Kit.new("Frame", {
		BackgroundColor3 = Kit.Colors.Background,
		BackgroundTransparency = 0.15,
		Size = UDim2.fromOffset(200, 64),
		LayoutOrder = order,
		Parent = parent,
	}, { Kit.Corner(14), Kit.Stroke(3, color) })
	Kit.Label({ Parent = box, Text = title, TextColor3 = color, Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(6, 4), MaxTextSize = 18 })
	local value = Kit.Label({ Parent = box, Text = "0", Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 24), MaxTextSize = 34 })
	return box, value
end

function Hud.Mount(screenGui: ScreenGui)
	-- Responsive scale: designed at 1280x720.
	local uiScale = Kit.new("UIScale", { Parent = screenGui })
	local camera = workspace.CurrentCamera
	local function rescale()
		local size = camera.ViewportSize
		uiScale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.55, 1.4)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	-- Top stats -----------------------------------------------------------
	local top = Kit.new("Frame", {
		Name = "TopStats",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(660, 64),
		Parent = screenGui,
	}, {
		Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local auraBox, auraValue = statBox(top, Kit.Colors.Aura, "AURA", 1)
	auraBox.Size = UDim2.fromOffset(240, 64)
	local _, winsValue = statBox(top, Kit.Colors.Wins, "WINS", 2)
	local _, rebirthValue = statBox(top, Kit.Colors.Rebirth, "REBIRTHS", 3)
	local perClick = Kit.Label({
		Parent = screenGui,
		Text = "+1 Aura / click",
		TextColor3 = Kit.Colors.Aura,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 76),
		Size = UDim2.fromOffset(420, 24),
		MaxTextSize = 22,
	})

	-- World / wall progress ------------------------------------------------
	local progress = Kit.new("Frame", {
		Name = "WallProgress",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 102),
		Size = UDim2.fromOffset(420, 26),
		BackgroundColor3 = Kit.Colors.Background,
		BackgroundTransparency = 0.2,
		Parent = screenGui,
	}, { Kit.Corner(13), Kit.Stroke(2) })
	local fill = Kit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Kit.Colors.Orange, Parent = progress }, { Kit.Corner(13) })
	local progressLabel = Kit.Label({ Parent = progress, Text = "", Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), ZIndex = 2, MaxTextSize = 18 })

	-- Menu buttons (left) ---------------------------------------------------
	local menu = Kit.new("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(190, 420),
		Parent = screenGui,
	}, {
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(88, 64), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local badges = {}
	for i, entry in MENU do
		local button = Kit.Button({ Parent = menu, Text = entry.label, Color = entry.color, LayoutOrder = i, MaxTextSize = 20 }, function()
			Windows.Toggle(entry.name)
		end)
		local badge = Kit.new("Frame", {
			Name = "Badge",
			Visible = false,
			BackgroundColor3 = Kit.Colors.Bad,
			Size = UDim2.fromOffset(18, 18),
			Position = UDim2.new(1, -12, 0, -6),
			Parent = button,
		}, { Kit.Corner(9), Kit.Stroke(2) })
		badges[entry.name] = badge
	end

	-- Rebirth bar (bottom) -------------------------------------------------
	local rebirthBar = Kit.new("Frame", {
		Name = "RebirthBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(520, 58),
		BackgroundColor3 = Kit.Colors.Background,
		BackgroundTransparency = 0.15,
		Parent = screenGui,
	}, { Kit.Corner(14), Kit.Stroke(3, Kit.Colors.Rebirth) })
	local rebirthTrack = Kit.new("Frame", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -170, 0, 38),
		BackgroundColor3 = Kit.Colors.Panel,
		Parent = rebirthBar,
	}, { Kit.Corner(10) })
	local rebirthFill = Kit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Kit.Colors.Rebirth, Parent = rebirthTrack }, { Kit.Corner(10) })
	local rebirthText = Kit.Label({ Parent = rebirthTrack, Text = "", Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), ZIndex = 2, MaxTextSize = 20 })
	local rebirthButton = Kit.Button({
		Parent = rebirthBar,
		Text = "REBIRTH",
		Color = Kit.Colors.Locked,
		Size = UDim2.fromOffset(148, 42),
		Position = UDim2.new(1, -156, 0, 8),
	}, function()
		local result = Net.Request("Rebirth")
		if Toast.Result(result) then
			Kit.Sound("Rebirth", 0.7)
			Toast.Show(`Rebirth {result.data.rebirths}! Aura multiplier is now x{Formula.RebirthMultiplier(result.data.rebirths)}.`, "rare")
		end
	end)

	-- Right side: boosts, auto clicker, dummy ------------------------------
	local right = Kit.new("Frame", {
		Name = "Right",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(200, 300),
		Parent = screenGui,
	}, {
		Kit.new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local autoButton
	autoButton = Kit.Button({ Parent = right, Text = "Auto Click: OFF", Color = Kit.Colors.Locked, Size = UDim2.fromOffset(190, 46), LayoutOrder = 1, MaxTextSize = 20 }, function()
		local on = not player:GetAttribute("AutoClick")
		local result = Net.Request("SetAutoClick", on)
		if not Toast.Result(result) and result.code == "JoinGroup" then
			Toast.Show("Join the game's Roblox community, then press Auto Click again.", "info")
		end
	end)
	local dummyLabel = Kit.Label({ Parent = right, Text = "", TextColor3 = Kit.Colors.Wins, Size = UDim2.fromOffset(190, 28), LayoutOrder = 2, MaxTextSize = 22 })
	local boostList = Kit.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(190, 150),
		LayoutOrder = 3,
		Parent = right,
	}, { Kit.new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right }) })

	-- Updates ---------------------------------------------------------------
	local function refreshNumbers()
		local aura = Store.Aura()
		auraValue.Text = Format.Number(aura)
		winsValue.Text = Format.Number(Store.Wins())
		local rebirths = player:GetAttribute("Rebirths") or 0
		rebirthValue.Text = Format.Number(rebirths)
		local cost = Formula.RebirthCost(rebirths)
		local ratio = math.clamp(aura / cost, 0, 1)
		rebirthFill.Size = UDim2.fromScale(ratio, 1)
		rebirthText.Text = `{Format.Number(aura)} / {Format.Number(cost)} Aura  (next: x{Formula.RebirthMultiplier(rebirths + 1)})`
		Kit.SetButtonColor(rebirthButton, if ratio >= 1 then Kit.Colors.Rebirth else Kit.Colors.Locked)
	end

	local function refreshState()
		local data = Store.data
		local stats = Store.stats
		if not data or not stats then
			return
		end
		perClick.Text = `+{Format.Number(stats.perClick)} Aura / click`
		local world = data.World
		local maxWall = data.MaxWall[world] or 0
		fill.Size = UDim2.fromScale(maxWall / Balance.WallsPerWorld, 1)
		fill.BackgroundColor3 = Config.Worlds[world].accentColor
		progressLabel.Text = `{Config.Worlds[world].name}  |  Wall {maxWall} / {Balance.WallsPerWorld}`

		-- Badges: something to claim or buy.
		local next = Config.Characters[data.Character + 1]
		badges.Characters.Visible = next ~= nil and next.world <= data.MaxWorld and Store.Wins() >= next.price
		local canDaily = Formula.DailyStatus(data.Daily, Formula.DayIndex(Store.ServerTime()))
		badges.Daily.Visible = canDaily
		refreshNumbers()
	end

	local function refreshBoosts()
		Kit.Clear(boostList)
		local data = Store.data
		if not data then
			return
		end
		local now = Store.ServerTime()
		for kind, expires in data.Boosts do
			local left = expires - now
			if left > 0 then
				local def = Balance.BoostKinds[kind]
				local frame = Kit.new("Frame", {
					BackgroundColor3 = Kit.Colors.Background,
					BackgroundTransparency = 0.2,
					Size = UDim2.fromOffset(190, 32),
					Parent = boostList,
				}, { Kit.Corner(10), Kit.Stroke(2, Kit.Colors.Good) })
				Kit.Label({ Parent = frame, Text = `{def.name}  {Format.Time(left)}`, Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), MaxTextSize = 18 })
			end
		end
	end

	Store.NumbersChanged:Connect(refreshNumbers)
	Store.Changed:Connect(function()
		refreshState()
		refreshBoosts()
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refreshNumbers)
	player:GetAttributeChangedSignal("MaxWall"):Connect(function()
		local data = Store.data
		if data then
			local maxWall = player:GetAttribute("MaxWall") or 0
			fill.Size = UDim2.fromScale(maxWall / Balance.WallsPerWorld, 1)
			progressLabel.Text = `{Config.Worlds[data.World].name}  |  Wall {maxWall} / {Balance.WallsPerWorld}`
		end
	end)
	local function refreshAuto()
		local on = player:GetAttribute("AutoClick") == true
		autoButton.Text = if on then "Auto Click: ON" else "Auto Click: OFF"
		Kit.SetButtonColor(autoButton, if on then Kit.Colors.Good else Kit.Colors.Locked)
	end
	player:GetAttributeChangedSignal("AutoClick"):Connect(refreshAuto)
	refreshAuto()
	local function refreshDummy()
		local index = player:GetAttribute("Dummy") or 0
		local data = Store.data
		if index > 0 and data then
			local dummy = Formula.Dummies(data.World)[index]
			dummyLabel.Text = if dummy then `Training: x{Format.Number(dummy.multiplier)} Aura` else ""
		else
			dummyLabel.Text = ""
		end
	end
	player:GetAttributeChangedSignal("Dummy"):Connect(refreshDummy)

	-- Boost timers tick once a second.
	task.spawn(function()
		while true do
			task.wait(1)
			refreshBoosts()
		end
	end)
end

return Hud
