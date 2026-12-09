--!nonstrict
-- Draws this player's walls and bosses locally (other players never see
-- them, and every player has their own). The server says which wall is
-- next (RunState), when it is hit (WallHit) and what the boss does (Boss).
-- Local walls are solid for the local character only, which is what stops
-- the player; the server separately puts anyone who slips past back.
--
-- Real art: put a Model named "Wall" or "Boss_<world>_<index>" in
-- ReplicatedStorage/Assets/Walls to replace the generated pieces.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Signal = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Signal"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Client = script.Parent.Parent
local Kit = require(Client.UI.Kit)

local Balance = Config.Balance

local Walls = {}
Walls.Hit = Signal.new() -- (wallPosition: Vector3, broke: boolean)

local WINDOW = 14 -- walls drawn ahead of the next one
local WALL_HEIGHT = 34
local WALL_THICKNESS = 4

local folder: Folder = nil
local run = { world = 1, start = 0, broken = 0, hp = 0, maxHp = 1 }
local drawn: { [number]: Model } = {}
local bossGui: Frame? = nil
local bossFill: Frame? = nil
local bossText: TextLabel? = nil
local bossTimer: TextLabel? = nil
local bossEndsAt = 0

local function wallColor(world: number, wall: number): Color3
	local base = Config.Worlds[world].wallColor
	-- Darker every 50 walls so progress is visible at a glance.
	local band = ((wall - 1) // Balance.BossEvery) / 10
	return base:Lerp(Color3.fromRGB(30, 20, 40), band * 0.6)
end

local function surfaceText(adornee: BasePart, face: Enum.NormalId, lines: { string }, color: Color3): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.MaxDistance = 150
	gui.Adornee = adornee
	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	for i, text in lines do
		local label = Instance.new("TextLabel")
		label.Name = "Line" .. i
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(0.9, 0, 0, if i == 1 then 120 else 90)
		label.Font = Kit.Font
		label.TextScaled = true
		label.Text = text
		label.TextColor3 = color
		label.TextStrokeTransparency = 0
		label.LayoutOrder = i
		label.Parent = gui
	end
	gui.Parent = adornee
	return gui
end

local function makeBoss(world: number, wall: number, at: Vector3): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local custom = assets and assets:FindFirstChild("Walls") and assets.Walls:FindFirstChild(`Boss_{world}_{Formula.BossIndex(wall)}`)
	if custom and custom:IsA("Model") then
		local model = custom:Clone()
		model:PivotTo(CFrame.lookAt(at, at - Vector3.new(0, 0, 1)))
		return model
	end
	local accent = Config.Worlds[world].accentColor
	local scale = 1 + Formula.BossIndex(wall) * 0.08
	local model = Instance.new("Model")
	local function piece(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Size = size * scale
		p.Position = at + offset * scale
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end
	local body = piece("Body", Vector3.new(10, 10, 6), Vector3.new(0, 12, 0), Color3.fromRGB(40, 30, 50))
	piece("Head", Vector3.new(7, 7, 7), Vector3.new(0, 21, 0), Color3.fromRGB(50, 35, 60), nil, Enum.PartType.Ball)
	piece("EyeL", Vector3.new(1.4, 1.4, 1), Vector3.new(-1.6, 21.6, -3.2), Color3.fromRGB(255, 40, 40), Enum.Material.Neon)
	piece("EyeR", Vector3.new(1.4, 1.4, 1), Vector3.new(1.6, 21.6, -3.2), Color3.fromRGB(255, 40, 40), Enum.Material.Neon)
	piece("ArmL", Vector3.new(3, 10, 3), Vector3.new(-7, 12, 0), Color3.fromRGB(40, 30, 50))
	piece("ArmR", Vector3.new(3, 10, 3), Vector3.new(7, 12, 0), Color3.fromRGB(40, 30, 50))
	piece("LegL", Vector3.new(3.4, 7, 3.4), Vector3.new(-2.6, 3.5, 0), Color3.fromRGB(30, 22, 40))
	piece("LegR", Vector3.new(3.4, 7, 3.4), Vector3.new(2.6, 3.5, 0), Color3.fromRGB(30, 22, 40))
	piece("Sash", Vector3.new(10.2, 1.6, 6.2), Vector3.new(0, 9, 0), accent, Enum.Material.Neon)
	local aura = Instance.new("ParticleEmitter")
	aura.Color = ColorSequence.new(accent)
	aura.LightEmission = 1
	aura.Rate = 20
	aura.Lifetime = NumberRange.new(0.8, 1.4)
	aura.Speed = NumberRange.new(2, 5)
	aura.Size = NumberSequence.new(2.5, 0)
	aura.Transparency = NumberSequence.new(0.3, 1)
	aura.Parent = body
	model.PrimaryPart = body
	return model
end

local function makeWall(world: number, wall: number): Model
	local at = Formula.WallPosition(world, wall)
	local model = Instance.new("Model")
	model.Name = `Wall{wall}`
	local isBoss = Formula.IsBoss(wall)
	local part = Instance.new("Part")
	part.Name = "Wall"
	part.Anchored = true
	part.Size = Vector3.new(Formula.LaneWidth, WALL_HEIGHT, WALL_THICKNESS)
	part.Position = at + Vector3.new(0, WALL_HEIGHT / 2, 0)
	part.Color = if isBoss then Color3.fromRGB(70, 20, 30) else wallColor(world, wall)
	part.Material = if isBoss then Enum.Material.Slate else Enum.Material.Brick
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	model.PrimaryPart = part
	local hp = Formula.WallHP(world, wall)
	surfaceText(part, Enum.NormalId.Front, {
		if isBoss then `BOSS {Formula.BossIndex(wall)}` else `Wall {wall}`,
		`{Format.Number(hp)} HP`,
	}, Color3.new(1, 1, 1))
	model:SetAttribute("MaxHp", hp)
	if isBoss then
		local boss = makeBoss(world, wall, at - Vector3.new(0, 0, 10))
		boss.Name = "Boss"
		boss.Parent = model
	end
	model.Parent = folder
	return model
end

local function setWallText(model: Model, fraction: number)
	local part = model.PrimaryPart
	local gui = part and part:FindFirstChildOfClass("SurfaceGui")
	local line = gui and gui:FindFirstChild("Line2")
	if line then
		line.Text = `{Format.Number(((model:GetAttribute("MaxHp") :: number?) or 0) * fraction)} HP`
	end
end

local function shatter(model: Model)
	local part = model.PrimaryPart
	if not part then
		model:Destroy()
		return
	end
	local origin = part.Position
	local color = part.Color
	model:Destroy()
	Kit.Sound("Break", 0.6)
	for _ = 1, 10 do
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(math.random(3, 6), math.random(3, 6), 2)
		chunk.Color = color
		chunk.Material = Enum.Material.Brick
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.Position = origin + Vector3.new(math.random(-18, 18), math.random(-12, 12), 0)
		chunk.AssemblyLinearVelocity = Vector3.new(math.random(-30, 30), math.random(20, 50), math.random(10, 50))
		chunk.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
		chunk.Parent = folder
		Debris:AddItem(chunk, 1.6)
	end
end

local function redraw(previousBroken: number?)
	-- Shatter what was just broken, drop anything behind.
	for wall, model in drawn do
		if wall <= run.broken then
			drawn[wall] = nil
			if previousBroken and wall > previousBroken then
				shatter(model)
			else
				model:Destroy()
			end
		end
	end
	local last = math.min(run.broken + WINDOW, Balance.WallsPerWorld)
	for wall = run.broken + 1, last do
		if not drawn[wall] then
			drawn[wall] = makeWall(run.world, wall)
		end
	end
	for wall, model in drawn do
		if wall > last then
			model:Destroy()
			drawn[wall] = nil
		end
	end
	local nextModel = drawn[run.broken + 1]
	if nextModel and run.maxHp > 0 then
		setWallText(nextModel, math.max(0, run.hp / run.maxHp))
	end
end

local function clearAll()
	for wall, model in drawn do
		model:Destroy()
		drawn[wall] = nil
	end
end

---------------------------------------------------------------------------
-- Boss bar and slams
---------------------------------------------------------------------------

local function showBossBar(show: boolean)
	if bossGui then
		bossGui.Visible = show
	end
end

local function telegraph(position: Vector3, radius: number, delay: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 40, 40)
	ring.Transparency = 0.55
	ring.Size = Vector3.new(0.3, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = folder
	local inner = ring:Clone()
	inner.Size = Vector3.new(0.35, 0.5, 0.5)
	inner.Transparency = 0.2
	inner.Parent = folder
	Kit.Tween(inner, { Size = Vector3.new(0.35, radius * 2, radius * 2) }, delay, Enum.EasingStyle.Linear)
	task.delay(delay, function()
		ring.Color = Color3.fromRGB(255, 220, 120)
		ring.Transparency = 0.1
		inner:Destroy()
		Kit.Sound("Slam", 0.6)
		Kit.Tween(ring, { Transparency = 1 }, 0.35)
		Debris:AddItem(ring, 0.4)
	end)
end

local function onBoss(kind: string, info: any)
	if kind == "start" then
		bossEndsAt = os.clock() + info.timeLimit
		if bossText then
			bossText.Text = info.name
		end
		if bossFill then
			bossFill.Size = UDim2.fromScale(1, 1)
		end
		showBossBar(true)
		Kit.Sound("BossStart", 0.7)
	elseif kind == "slam" then
		telegraph(info.position, info.radius, info.delay)
	elseif kind == "hit" then
		Kit.Sound("Hurt", 0.6)
	elseif kind == "end" then
		showBossBar(false)
		if info.result == "win" then
			Kit.Sound("BossDefeated", 0.8)
		end
	end
end

local function mountBossBar(screenGui: ScreenGui)
	bossGui = Kit.new("Frame", {
		Name = "BossBar",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 136),
		Size = UDim2.fromOffset(520, 62),
		BackgroundColor3 = Kit.Colors.Background,
		BackgroundTransparency = 0.1,
		Parent = screenGui,
	}, { Kit.Corner(14), Kit.Stroke(3, Kit.Colors.Bad) })
	local gui = bossGui :: Frame
	local nameLabel = Kit.Label({ Parent = gui, Text = "", TextColor3 = Kit.Colors.Bad, Size = UDim2.new(0.7, 0, 0, 24), Position = UDim2.fromOffset(10, 4), MaxTextSize = 22 })
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	bossText = nameLabel
	local timerLabel = Kit.Label({ Parent = gui, Text = "", Size = UDim2.new(0.3, -10, 0, 24), Position = UDim2.new(0.7, 0, 0, 4), MaxTextSize = 20 })
	timerLabel.TextXAlignment = Enum.TextXAlignment.Right
	bossTimer = timerLabel
	local track = Kit.new("Frame", { Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 0, 22), BackgroundColor3 = Kit.Colors.Panel, Parent = gui }, { Kit.Corner(8) })
	bossFill = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.Colors.Bad, Parent = track }, { Kit.Corner(8) })
	RunService.Heartbeat:Connect(function()
		if gui.Visible then
			timerLabel.Text = `{math.max(0, math.ceil(bossEndsAt - os.clock()))}s`
		end
	end)
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------

function Walls.Mount(screenGui: ScreenGui)
	folder = Instance.new("Folder")
	folder.Name = "MyWalls"
	folder.Parent = Workspace
	mountBossBar(screenGui)

	Net.On("RunState", function(state)
		local previous = run.broken
		local sameRun = state.world == run.world and state.start == run.start and state.broken >= run.broken
		if state.world ~= run.world then
			clearAll()
		end
		run = state
		redraw(if sameRun then previous else nil)
	end)

	Net.On("WallHit", function(wall: number, fraction: number)
		local model = drawn[wall]
		if not model then
			return
		end
		setWallText(model, fraction)
		local part = model.PrimaryPart
		if part then
			Walls.Hit:Fire(part.Position - Vector3.new(0, 0, WALL_THICKNESS / 2), fraction <= 0)
			-- Quick shake.
			local base = part.CFrame
			part.CFrame = base * CFrame.new(math.random(-3, 3) / 10, 0, 0)
			task.delay(0.05, function()
				if part.Parent then
					part.CFrame = base
				end
			end)
		end
		if bossFill and bossGui and bossGui.Visible and Formula.IsBoss(wall) then
			Kit.Tween(bossFill, { Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1) }, 0.15)
		end
		Kit.Sound("Hit", 0.35)
	end)

	Net.On("Boss", onBoss)
end

return Walls
