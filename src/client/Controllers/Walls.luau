--!nonstrict
-- Draws this player's walls and bosses locally (other players never see
-- them, and every player has their own). The server says which wall is
-- next (RunState), when it is hit (WallHit) and what the boss does (Boss).
-- Local walls are solid for the local character only, which is what stops
-- the player; the server separately puts anyone who slips past back.
--
-- Each wall is a studded voxel rampart in the world's colour: staggered
-- brick courses, stone pillars, battlements, glowing cracks and a dark HP
-- plate. Only the core slab collides; the rest is decoration. Bosses have no
-- generated model: put a Model named "Boss_<world>_<index>" in
-- ReplicatedStorage/Assets/Walls and it stands behind the boss wall.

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
local Ui = require(Client.UI.Ui)
local Hud = require(Client.UI.Hud)

local Balance = Config.Balance

local Walls = {}
Walls.Hit = Signal.new() -- (wallPosition: Vector3, broke: boolean)

local WINDOW = 14 -- walls drawn ahead of the next one
local WALL_HEIGHT = 34
local WALL_THICKNESS = 4

local folder: Folder = nil
local run = { world = 1, start = 0, broken = 0, hp = 0, maxHp = 1 }
local drawn: { [number]: Model } = {}

local function wallColor(world: number, wall: number): Color3
	local base = Config.Worlds[world].wallColor
	-- Darker after every boss so progress is visible at a glance.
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
	layout.Padding = UDim.new(0, 12)
	layout.Parent = gui
	for i, text in lines do
		local label = Ui.text(if i == 1 then "display" else "number", text, {
			name = "Line" .. i,
			color = color,
			scaled = false,
			size = UDim2.new(0.8, 0, 0, if i == 1 then 130 else 90),
			layoutOrder = i,
			parent = gui,
		})
		label.TextScaled = true
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = if i == 1 then 10 else 7
		end
	end
	gui.Parent = adornee
	return gui
end

-- Custom boss art only (no generated stand-in).
local function makeBoss(world: number, wall: number, at: Vector3): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local group = assets and assets:FindFirstChild("Walls")
	local custom = group and group:FindFirstChild(`Boss_{world}_{Formula.BossIndex(wall)}`)
	if custom and custom:IsA("Model") then
		local model = custom:Clone()
		model:PivotTo(CFrame.lookAt(at, at - Vector3.new(0, 0, 1)))
		return model
	end
	return nil
end

-- Studded voxel block (Plastic shows studs; the bottom gets inlets).
local function stud(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.FrontSurface = Enum.SurfaceType.Studs
	p.BackSurface = Enum.SurfaceType.Studs
	p.LeftSurface = Enum.SurfaceType.Studs
	p.RightSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Inlet
	if not solid then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = parent
	return p
end

local INK = Color3.fromRGB(36, 30, 40)
local STONE = Color3.fromRGB(206, 208, 220)
local CRACK = Color3.fromRGB(255, 140, 50)

local function makeWall(world: number, wall: number): Model
	local at = Formula.WallPosition(world, wall)
	local model = Instance.new("Model")
	model.Name = `Wall{wall}`
	local isBoss = Formula.IsBoss(wall)
	local rng = Random.new(world * 100003 + wall)
	local width = Formula.LaneWidth
	local base = if isBoss then Color3.fromRGB(70, 36, 84) else wallColor(world, wall)
	local light = base:Lerp(Color3.new(1, 1, 1), 0.18)
	local dark = base:Lerp(Color3.new(0, 0, 0), 0.22)
	local pillarColor = if isBoss then Color3.fromRGB(222, 52, 48) else base:Lerp(STONE, 0.55)
	local frontZ = -WALL_THICKNESS / 2 -- the face toward the player (-Z)
	local function cf(x: number, y: number, z: number): CFrame
		return CFrame.new(at + Vector3.new(x, y, z))
	end

	-- Core slab: the only solid part (stops the local character).
	-- The slab and plinth stop just inside the end pillars, so their ends never
	-- share a plane with the pillar faces (flicker).
	local core = stud("Wall", Vector3.new(width - 0.4, WALL_HEIGHT, WALL_THICKNESS), cf(0, WALL_HEIGHT / 2, 0), dark, model, true)
	model.PrimaryPart = core

	-- Plinth along the foot.
	stud("WallFoot", Vector3.new(width - 0.2, 2, WALL_THICKNESS + 2), cf(0, 1, 0), dark:Lerp(Color3.new(0, 0, 0), 0.2), model)

	-- Brick courses on the front: rows of 5 studs, staggered by half a brick,
	-- each brick a shade of the wall colour with a small mortar gap.
	local inner = width - 10 -- between the pillars
	local brick = 8
	local row = 0
	local y = 2
	while y < WALL_HEIGHT - 1 do
		local h = math.min(5, WALL_HEIGHT - y)
		local x = -inner / 2 - (if row % 2 == 1 then brick / 2 else 0)
		while x < inner / 2 do
			local x0, x1 = math.max(x, -inner / 2), math.min(x + brick, inner / 2)
			if x1 - x0 > 1 then
				local roll = rng:NextNumber()
				local color = if roll < 0.25 then light elseif roll < 0.45 then dark else base
				stud("Brick", Vector3.new(x1 - x0 - 0.4, h - 0.4, 0.8), cf((x0 + x1) / 2, y + h / 2, frontZ - 0.4), color, model)
			end
			x += brick
		end
		y += h
		row += 1
	end

	-- Stone pillars at both ends with caps and a top block.
	for _, side in { -1, 1 } do
		local px = side * (width / 2 - 2.5)
		stud("WallPillar", Vector3.new(5, WALL_HEIGHT + 4, WALL_THICKNESS + 3), cf(px, (WALL_HEIGHT + 4) / 2, 0), pillarColor, model)
		stud("WallPillarCap", Vector3.new(6.4, 1.6, WALL_THICKNESS + 4.4), cf(px, WALL_HEIGHT + 4.8, 0), INK, model)
		stud("WallPillarTop", Vector3.new(3, 3, 3), cf(px, WALL_HEIGHT + 7.1, 0), if isBoss then Color3.fromRGB(255, 196, 60) else light, model)
	end

	-- Battlements along the top.
	local merlons = 5
	for i = 1, merlons do
		local x = -inner / 2 + (i - 0.5) * inner / merlons
		stud("Merlon", Vector3.new(4, 3.6, WALL_THICKNESS + 0.6), cf(x, WALL_HEIGHT + 1.8, 0), if i % 2 == 0 then light else base, model)
	end

	-- Glowing cracks: it is meant to break.
	for k = 1, 3 do
		local x = rng:NextNumber(-inner / 2 + 4, inner / 2 - 4)
		local yy = if rng:NextNumber() < 0.5 then rng:NextNumber(5, 9) else rng:NextNumber(26, 30)
		local len = rng:NextNumber(4, 8)
		local crack = stud("Crack", Vector3.new(len, 0.6, 0.3), cf(x, yy, frontZ - 0.95 - k * 0.04) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-50, 50))), if isBoss then Color3.fromRGB(255, 80, 60) else CRACK, model)
		crack.Material = Enum.Material.Neon
	end

	-- HP plate: a dark sign framed in ink (gold on bosses).
	-- Bosses also show the Wins their kill pays (walls pay nothing; the
	-- reward pads do).
	local plateH = if isBoss then 15 else 11
	stud("PlateFrame", Vector3.new(28, plateH + 2, 0.6), cf(0, 17, frontZ - 1.1), if isBoss then Color3.fromRGB(255, 196, 60) else INK, model)
	local plate = stud("Plate", Vector3.new(26, plateH, 0.4), cf(0, 17, frontZ - 1.5), Color3.fromRGB(31, 27, 61), model)
	plate.FrontSurface = Enum.SurfaceType.Smooth
	local hp = Formula.WallHP(world, wall)
	local lines = {
		if isBoss then `BOSS {Formula.BossIndex(wall)}` else `WALL {wall}`,
		`{Format.Number(hp)} HP`,
	}
	if isBoss then
		table.insert(lines, `+{Format.Number(Formula.BossKillWins(world, wall))} WINS`)
	end
	local gui = surfaceText(plate, Enum.NormalId.Front, lines, if isBoss then Ui.Theme.Roles.danger.top else Color3.new(1, 1, 1))
	local winsLine = gui:FindFirstChild("Line3")
	if winsLine and winsLine:IsA("TextLabel") then
		winsLine.TextColor3 = Color3.fromRGB(255, 210, 60)
		winsLine.Size = UDim2.new(0.8, 0, 0, 56)
	end
	model:SetAttribute("MaxHp", hp)
	if isBoss then
		local boss = makeBoss(world, wall, at - Vector3.new(0, 0, 10))
		if boss then
			boss.Name = "Boss"
			boss.Parent = model
		end
	end
	model.Parent = folder
	return model
end

local function setWallText(model: Model, fraction: number)
	local plate = model:FindFirstChild("Plate")
	local gui = plate and plate:FindFirstChildOfClass("SurfaceGui")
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
	local colors = {}
	for _, child in model:GetChildren() do
		if child.Name == "Brick" and child:IsA("BasePart") then
			table.insert(colors, child.Color)
		end
	end
	if #colors == 0 then
		table.insert(colors, part.Color)
	end
	model:Destroy()
	Ui.sound("Break", 0.6)
	for _ = 1, 14 do
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(math.random(3, 6), math.random(3, 6), 2)
		chunk.Color = colors[math.random(1, #colors)]
		chunk.Material = Enum.Material.Plastic
		chunk.TopSurface = Enum.SurfaceType.Studs
		chunk.FrontSurface = Enum.SurfaceType.Studs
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
	Ui.tween(inner, { Size = Vector3.new(0.35, radius * 2, radius * 2) }, delay, Enum.EasingStyle.Linear)
	task.delay(delay, function()
		ring.Color = Color3.fromRGB(255, 220, 120)
		ring.Transparency = 0.1
		inner:Destroy()
		Ui.sound("Slam", 0.6)
		Ui.tween(ring, { Transparency = 1 }, 0.35)
		Debris:AddItem(ring, 0.4)
	end)
end

local function onBoss(kind: string, info: any)
	if kind == "start" then
		Hud.BossStart(info.name, info.timeLimit)
		Ui.sound("BossStart", 0.7)
	elseif kind == "slam" then
		telegraph(info.position, info.radius, info.delay)
	elseif kind == "hit" then
		Ui.sound("Hurt", 0.6)
	elseif kind == "end" then
		Hud.BossEnd()
		if info.result == "win" then
			Ui.sound("BossDefeated", 0.8)
		end
	end
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------

function Walls.Mount()
	folder = Instance.new("Folder")
	folder.Name = "MyWalls"
	folder.Parent = Workspace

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
			-- Quick shake (the whole model).
			local base = model:GetPivot()
			model:PivotTo(base * CFrame.new(math.random(-3, 3) / 10, 0, 0))
			task.delay(0.05, function()
				if model.Parent then
					model:PivotTo(base)
				end
			end)
		end
		if Formula.IsBoss(wall) then
			Hud.BossHealth(fraction)
		end
		Ui.sound("Hit", 0.35)
	end)

	Net.On("Boss", onBoss)
end

return Walls
