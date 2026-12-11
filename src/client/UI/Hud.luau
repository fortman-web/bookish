--!nonstrict
-- Always-on HUD in the Stud UI style (ReplicatedStorage.StudUI, see UI/Stud.luau).
--   top centre     Level (focal, glowing) / Wins / Rebirths stat slabs
--   under it       level bar (Aura to the next level), boss bar (only during a boss fight), then notices (Toast)
--   bottom left    Aura per click, training multiplier
--   bottom centre  world name and wall progress
--   left grid      menu launcher tiles (added by Menus.Define)
--   top bar ends   Playtime (left of Wins) and Daily (right of Rebirths) tiles
--   top right      active boosts with timers
-- Everything lives in stud HUD regions or follows the stud HUD scale.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GroupService = game:GetService("GroupService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Stud = require(script.Parent.Stud)
local Toast = require(script.Parent.Toast)
local Store = require(script.Parent.Parent.Store)

local C = Stud.C
local Theme = Stud.Theme
local Icons = Stud.Icons
local Palette = Theme.Palette

local player = Players.LocalPlayer
local Balance = Config.Balance

local Hud = {}

local OP_PRICE = Config.Shop.PassByKey.OPAutoClicker.robuxHint -- 39
local bottomRegion: Frame? = nil

local boss = {
	root = nil :: GuiObject?,
	name = nil :: TextLabel?,
	timer = nil :: TextLabel?,
	bar = nil :: any,
	endsAt = 0,
}

-- A stat slab for the top bar: icon, small caption, big number.
local function statSlab(parent: Instance, icon: string, caption: string, color: string, width: number, order: number, focal: boolean?): TextLabel
	local height = if focal then Theme.Size.hudButtonLarge.Y else Theme.Size.hudButton.Y
	local slab = C.Slab({
		name = caption,
		color = color,
		size = UDim2.fromOffset(width, height),
		radius = Theme.Size.radiusRound,
		lip = if focal then Theme.Size.lipLarge else 5,
		studs = "large",
		glow = true, -- soft halo in each slab's colour
		glowSpread = if focal then 18 else 14,
		shine = true, -- stationary glint
		order = order,
		parent = parent,
	})
	local iconSize = if focal then 50 else 40
	local iconFrame = Icons.make(icon, UDim2.fromOffset(iconSize, iconSize))
	iconFrame.AnchorPoint = Vector2.new(0, 0.5)
	iconFrame.Position = UDim2.new(0, 6, 0.5, 0)
	iconFrame.ZIndex = 7
	iconFrame.Parent = slab.content
	local left = iconSize + 12
	C.Text("tiny", caption, {
		parent = slab.content,
		align = "left",
		size = UDim2.new(1, -(left + 8), 0, 16),
		position = UDim2.fromOffset(left, 4),
		z = 8,
		name = "Caption",
	})
	return C.Text(if focal then "hudLarge" else "button", "0", {
		parent = slab.content,
		align = "left",
		size = UDim2.new(1, -(left + 8), 1, -22),
		position = UDim2.fromOffset(left, 18),
		z = 8,
		name = "Value",
	})
end

-- A free-floating HUD region that follows the stud HUD scale.
local function region(name: string, anchor: Vector2, position: UDim2, size: Vector2, gui: Instance): Frame
	local frame = C.new("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = anchor,
		Position = position,
		Size = UDim2.fromOffset(size.X, size.Y),
		Parent = gui,
	})
	local scale = C.new("UIScale", { Parent = frame })
	Stud.onScale(function(value: number)
		scale.Scale = value
	end)
	return frame
end

function Hud.Mount()
	Stud.start()
	local hud = Stud.Controller.hud()
	local margin = Theme.Size.screenMargin

	-- Top centre: stat slabs --------------------------------------------------
	local levelValue = statSlab(hud.top, "star", "LEVEL", "purple", 220, 2, true)
	local winsValue = statSlab(hud.top, "wins", "WINS", "yellow", 180, 1)
	local rebirthValue = statSlab(hud.top, "rebirth", "REBIRTHS", "coral", 170, 3)

	-- Boss bar (between the top bar and the notices)
	-- Level bar: Aura into this level / Aura the level needs, and damage.
	hud.notices.LayoutOrder = 4
	local levelBar = C.ProgressBar({ name = "LevelBar", value = 0, color = "purple", text = "", size = UDim2.fromOffset(460, 30), order = 2, parent = hud.top.Parent })
	local bossCard = C.Slab({ name = "Boss", color = "dark", size = UDim2.fromOffset(520, 84), lip = 5, studs = false, order = 3, parent = hud.top.Parent })
	bossCard.root.Visible = false
	local bossIcon = Icons.make("boss", UDim2.fromOffset(36, 36))
	bossIcon.Position = UDim2.fromOffset(10, 6)
	bossIcon.ZIndex = 7
	bossIcon.Parent = bossCard.content
	boss.name = C.Text("button", "", { parent = bossCard.content, align = "left", size = UDim2.new(1, -150, 0, 30), position = UDim2.fromOffset(54, 6), z = 8, name = "BossName" })
	boss.timer = C.Text("button", "60s", { parent = bossCard.content, align = "right", size = UDim2.fromOffset(80, 30), position = UDim2.new(1, -12, 0, 6), anchor = Vector2.new(1, 0), z = 8, color = Palette.redText, name = "Timer" })
	boss.bar = C.ProgressBar({ value = 1, color = "red", text = "", size = UDim2.new(1, -24, 0, 28), position = UDim2.new(0, 12, 1, -36), parent = bossCard.content })
	boss.bar.root.ZIndex = 8
	boss.root = bossCard.root

	-- Bottom left: per-click and training -------------------------------------
	local training = C.Stat({ icon = "train", text = "TRAINING x2", color = Palette.greenText, small = true, order = 1, parent = hud.bottomLeft })
	training.root.Visible = false
	local perClick = C.Stat({ icon = "click", text = "+1 / click", color = Palette.gold, order = 2, parent = hud.bottomLeft })
	local damage = C.Stat({ icon = "boss", text = "0 damage", color = Palette.redText, order = 3, parent = hud.bottomLeft })
	local lastLevel, lastLevelToast = 0, 0

	-- Bottom centre: Auto Clickers, world name and wall progress --------------
	local bottom = region("WallProgress", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -margin), Vector2.new(400, 124), hud.gui)
	bottomRegion = bottom
	local autoRow = C.new("Frame", { Name = "AutoRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), Parent = bottom })
	C.list(autoRow, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

	-- Free Auto Clicker: join the group (and like the game) to use it.
	local freeAuto = C.Button({
		name = "FreeAuto",
		text = "AUTO",
		icon = "auto",
		color = "yellow",
		size = UDim2.fromOffset(180, 46),
		lip = 4,
		order = 1,
		parent = autoRow,
		onActivated = function()
			if player:GetAttribute("AutoClick") == "free" then
				Toast.Result(Net.Request("SetAutoClick", false, "free"))
				return
			end
			local result = Net.Request("SetAutoClick", true, "free")
			if result.ok or result.code ~= "JoinGroup" then
				Toast.Result(result)
				return
			end
			Toast.Show("Join the group and like the game to unlock the free Auto Clicker!", "info")
			if Balance.GroupId > 0 then
				local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, Balance.GroupId)
				if ok and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember) then
					Toast.Result(Net.Request("SetAutoClick", true, "free"))
				end
			end
		end,
	})

	-- OP Auto Clicker: a game pass, 3x faster. The image is a placeholder ("opauto").
	local opAuto = C.Button({
		name = "OPAuto",
		text = "OP AUTO",
		icon = "opauto",
		color = "green",
		sweep = true,
		price = `R$ {OP_PRICE}`,
		size = UDim2.fromOffset(180, 46),
		lip = 4,
		order = 2,
		parent = autoRow,
		onActivated = function()
			if player:GetAttribute("Pass_OPAutoClicker") ~= true then
				Toast.Result(Net.Request("PromptPurchase", "pass", "OPAutoClicker"))
				return
			end
			local on = player:GetAttribute("AutoClick") ~= "op"
			Toast.Result(Net.Request("SetAutoClick", on, "op"))
		end,
	})

	local worldName = C.Text("label", "", { parent = bottom, size = UDim2.new(1, 0, 0, 26), position = UDim2.new(0, 0, 1, -(Theme.Size.progress + 28)), name = "World" })
	local wallBar = C.ProgressBar({ value = 0, color = "yellow", text = "", size = UDim2.new(1, 0, 0, Theme.Size.progress), position = UDim2.new(0, 0, 1, -Theme.Size.progress), parent = bottom })

	-- Top right: active boosts ------------------------------------------------
	local boosts = region("Boosts", Vector2.new(1, 0), UDim2.new(1, -margin, 0, 8), Vector2.new(260, 200), hud.gui)
	C.list(boosts, Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Top)
	local boostBars: { [string]: Frame } = {}
	for kind, def in Balance.BoostKinds do
		local bar = C.Notice(def.name, "cyan", { parent = boosts })
		bar.Visible = false
		boostBars[kind] = bar
	end

	-- Updates -------------------------------------------------------------------
	local function refreshNumbers()
		local aura = Store.Aura()
		local level = Formula.Level(aura)
		levelValue.Text = Format.Number(level)
		local fraction, into, span = Formula.LevelProgress(aura)
		levelBar.setValue(fraction, `{Format.Number(into)} / {Format.Number(span)} AURA`)
		local stats = Store.stats
		if stats then
			damage.setText(`{Format.Number(Formula.LevelDamage(level) * stats.damage)} damage`)
		end
		if level > lastLevel and lastLevel > 0 and os.clock() - lastLevelToast > 1.5 then
			lastLevelToast = os.clock()
			Toast.Show(`Level {Format.Number(level)}!`, "good")
		end
		lastLevel = level
		winsValue.Text = Format.Number(Store.Wins())
		rebirthValue.Text = Format.Number(player:GetAttribute("Rebirths") or 0)
	end

	local function refreshWall()
		local data = Store.data
		if not data then
			return
		end
		local world = Config.Worlds[data.World]
		local maxWall = player:GetAttribute("MaxWall") or data.MaxWall[data.World] or 0
		worldName.Text = world.name
		wallBar.setValue(maxWall / Balance.WallsPerWorld, `WALL {maxWall} / {Balance.WallsPerWorld}`)
	end

	local function refreshTraining()
		local index = player:GetAttribute("Dummy") or 0
		local data = Store.data
		local pad = data and index > 0 and Formula.Dummies(data.World)[index]
		training.root.Visible = pad ~= nil
		if pad then
			training.setText(`TRAINING x{Format.Number(pad.multiplier)}`)
		end
	end

	local function refreshState()
		local stats = Store.stats
		if stats then
			perClick.setText(`+{Format.Number(stats.perClick)} / click`)
		end
		refreshNumbers()
		refreshWall()
		refreshTraining()
	end

	local function refreshAuto()
		local mode = player:GetAttribute("AutoClick")
		local freeOn = mode == "free"
		freeAuto.setColor(if freeOn then "green" else "yellow")
		freeAuto.setText(if freeOn then "AUTO ON" else "AUTO")
		local owns = player:GetAttribute("Pass_OPAutoClicker") == true
		local opOn = mode == "op"
		opAuto.priceTag.Visible = not owns
		opAuto.setColor(if not owns or opOn then "green" else "purple")
		opAuto.setText(if opOn then "OP ON" else "OP AUTO")
	end

	local function refreshBoosts()
		local data = Store.data
		local now = Store.ServerTime()
		for kind, bar in boostBars do
			local expires = data and data.Boosts[kind]
			local left = if expires then expires - now else 0
			bar.Visible = left > 0
			if left > 0 then
				local label = bar:FindFirstChild("Label", true)
				if label then
					label.Text = `{Balance.BoostKinds[kind].name}  {Format.Time(left)}`
				end
			end
		end
	end

	Store.NumbersChanged:Connect(refreshNumbers)
	Store.Changed:Connect(function()
		refreshState()
		refreshBoosts()
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refreshNumbers)
	player:GetAttributeChangedSignal("MaxWall"):Connect(refreshWall)
	player:GetAttributeChangedSignal("World"):Connect(refreshWall)
	player:GetAttributeChangedSignal("Dummy"):Connect(refreshTraining)
	player:GetAttributeChangedSignal("AutoClick"):Connect(refreshAuto)
	player:GetAttributeChangedSignal("Pass_OPAutoClicker"):Connect(refreshAuto)
	refreshAuto()
	refreshNumbers()
	if Store.ready then
		refreshState()
	end

	task.spawn(function()
		while true do
			task.wait(1)
			refreshBoosts()
		end
	end)
	RunService.Heartbeat:Connect(function()
		if boss.root and boss.root.Visible and boss.timer then
			boss.timer.Text = `{math.max(0, math.ceil(boss.endsAt - os.clock()))}s`
		end
	end)
end

---------------------------------------------------------------------------
-- Boss bar API (driven by the Walls controller)
---------------------------------------------------------------------------
function Hud.BossStart(name: string, timeLimit: number)
	if not boss.root then
		return
	end
	boss.endsAt = os.clock() + timeLimit
	boss.name.Text = name
	boss.bar.setValue(1, "100%")
	boss.root.Visible = true
end

function Hud.BossHealth(fraction: number)
	if boss.root and boss.root.Visible then
		local f = math.clamp(fraction, 0, 1)
		boss.bar.setValue(f, `{math.ceil(f * 100)}%`)
	end
end

function Hud.BossEnd()
	if boss.root then
		boss.root.Visible = false
	end
end

-- The egg panel takes the bottom centre while the player stands at an egg.
function Hud.SetBottomVisible(visible: boolean)
	if bottomRegion then
		bottomRegion.Visible = visible
	end
end

return Hud
