--!nonstrict
-- Draws this player's walls and bosses locally (other players never see
-- them, and every player has their own). The server says which wall is
-- next (RunState), when it is hit (WallHit) and what the boss does (Boss).
-- Local walls are solid for the local character only, which is what stops
-- the player; the server separately puts anyone who slips past back.
--
-- Walls are plain placeholder slabs (gameplay needs them to test). Bosses
-- have no generated model: put a Model named "Boss_<world>_<index>" in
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
	part.Color = if isBoss then Color3.fromRGB(58, 30, 70) else wallColor(world, wall)
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	model.PrimaryPart = part
	local hp = Formula.WallHP(world, wall)
	surfaceText(part, Enum.NormalId.Front, {
		if isBoss then `BOSS {Formula.BossIndex(wall)}` else `WALL {wall}`,
		`{Format.Number(hp)} HP`,
	}, if isBoss then Ui.Theme.Roles.danger.top else Color3.new(1, 1, 1))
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
	Ui.sound("Break", 0.6)
	for _ = 1, 10 do
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(math.random(3, 6), math.random(3, 6), 2)
		chunk.Color = color
		chunk.Material = Enum.Material.SmoothPlastic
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
			-- Quick shake.
			local base = part.CFrame
			part.CFrame = base * CFrame.new(math.random(-3, 3) / 10, 0, 0)
			task.delay(0.05, function()
				if part.Parent then
					part.CFrame = base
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
