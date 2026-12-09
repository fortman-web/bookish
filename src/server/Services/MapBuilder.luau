--!strict
-- Builds the static map for every world from Formula's layout: hub, lane,
-- checkpoint rooms with reward platforms, boss arenas, training dummies, egg
-- stands, warp pad, portal and leaderboard boards.
--
-- Walls and bosses are NOT built here: each client draws its own (they are
-- per player). Replace any generated piece with real art by keeping the tag
-- and attributes (RoomPlatform, WorldPortal, WarpPad, EggStand, TrainingDummy).
-- If Workspace already has a "Map" folder (hand-built), this does nothing.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))

local Balance = Config.Balance

local MapBuilder = {}

local MAX_SEGMENT = 1000

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function billboard(adornee: BasePart, lines: { { text: string, color: Color3?, size: number? } }, offsetY: number, maxDistance: number?): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, 34 * #lines + 10)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 120
	gui.AlwaysOnTop = false
	gui.Adornee = adornee
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	for i, line in lines do
		local label = Instance.new("TextLabel")
		label.Name = "Line" .. i
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 0, line.size or 30)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = line.text
		label.TextColor3 = line.color or Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.2
		label.LayoutOrder = i
		label.Parent = gui
	end
	gui.Parent = adornee
	return gui
end

local function buildLane(world: number, folder: Folder)
	local def = Config.Worlds[world]
	local origin = Formula.WorldOrigin(world)
	local laneEnd = Formula.LaneEndZ()
	local width = Formula.LaneWidth

	-- Floor and side walls in segments (a part is at most 2048 studs long).
	local z = 0
	while z < laneEnd do
		local length = math.min(MAX_SEGMENT, laneEnd - z)
		local centre = origin + Vector3.new(0, -1, z + length / 2)
		part({ Name = "Lane", Size = Vector3.new(width, 2, length), Position = centre, Color = def.laneColor }, folder)
		for _, side in { -1, 1 } do
			part({
				Name = "LaneWall",
				Size = Vector3.new(2, 60, length),
				Position = centre + Vector3.new(side * (width / 2 + 1), 30, 0),
				Color = def.accentColor,
				Transparency = 0.75,
				Material = Enum.Material.Glass,
			}, folder)
			-- Grass verge outside the glass.
			part({
				Name = "Verge",
				Size = Vector3.new(40, 2, length),
				Position = centre + Vector3.new(side * (width / 2 + 22), -0.5, 0),
				Color = def.floorColor,
				Material = Enum.Material.Grass,
			}, folder)
		end
		-- Invisible lid so nobody jumps over the walls.
		part({
			Name = "LaneLid",
			Size = Vector3.new(width + 4, 2, length),
			Position = centre + Vector3.new(0, 62, 0),
			Transparency = 1,
			CanQuery = false,
		}, folder)
		z += length
	end
	-- End cap.
	part({
		Name = "LaneEnd",
		Size = Vector3.new(width, 60, 2),
		Position = origin + Vector3.new(0, 30, laneEnd + 1),
		Color = def.accentColor,
		Transparency = 0.5,
		Material = Enum.Material.ForceField,
	}, folder)

	-- Checkpoint rooms and boss arenas.
	for wall = Balance.RoomEvery, Balance.WallsPerWorld, Balance.RoomEvery do
		local roomPos = Formula.RoomPosition(world, wall)
		local isBossRoom = Formula.IsBoss(wall)
		part({
			Name = "RoomFloor",
			Size = Vector3.new(width - 2, 0.4, Formula.RoomLength - 4),
			Position = roomPos + Vector3.new(0, 0.2, 0),
			Color = if isBossRoom then Color3.fromRGB(255, 215, 90) else def.accentColor,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.35,
			CanCollide = false,
		}, folder)
		local platform = part({
			Name = "RewardPlatform",
			Size = Vector3.new(14, 1, 14),
			Position = roomPos + Vector3.new(0, 0.5, 4),
			Color = if isBossRoom then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(90, 255, 140),
			Material = Enum.Material.Neon,
		}, folder)
		platform:SetAttribute("World", world)
		platform:SetAttribute("Wall", wall)
		CollectionService:AddTag(platform, "RoomPlatform")
		billboard(platform, {
			{ text = `Checkpoint {wall}`, color = Color3.new(1, 1, 1), size = 26 },
			{ text = `Step here: +{Format.Number(Formula.RoomWins(world, wall))} Wins`, color = Color3.fromRGB(255, 230, 90), size = 30 },
		}, 6, 160)

		if isBossRoom then
			local arenaStart = Formula.WallZ(wall) - Formula.BossArenaLength - Formula.WallSpacing / 2
			part({
				Name = "BossArena",
				Size = Vector3.new(width - 2, 0.3, Formula.BossArenaLength + Formula.WallSpacing / 2),
				Position = origin + Vector3.new(0, 0.15, arenaStart + (Formula.BossArenaLength + Formula.WallSpacing / 2) / 2),
				Color = Color3.fromRGB(60, 20, 30),
				Material = Enum.Material.Slate,
				CanCollide = false,
			}, folder)
		end
	end

	-- Portal to the next world.
	local portalPos = origin + Vector3.new(0, 12, Formula.PortalZ())
	local portal = part({
		Name = "Portal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 22, 22),
		CFrame = CFrame.new(portalPos) * CFrame.Angles(0, math.rad(90), 0),
		Color = if Config.Worlds[world + 1] then Config.Worlds[world + 1].accentColor else Color3.fromRGB(120, 120, 120),
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		CanCollide = false,
	}, folder)
	portal:SetAttribute("World", world)
	CollectionService:AddTag(portal, "WorldPortal")
	local nextWorld = Config.Worlds[world + 1]
	billboard(portal, {
		{ text = if nextWorld then `Portal to {nextWorld.name}` else "More worlds soon!", size = 32 },
		{ text = `Requires all {Balance.WallsPerWorld} walls`, color = Color3.fromRGB(255, 200, 200), size = 24 },
	}, 14, 200)
end

local function buildHub(world: number, folder: Folder)
	local def = Config.Worlds[world]
	local origin = Formula.WorldOrigin(world)
	local depth = Formula.HubDepth

	part({
		Name = "HubFloor",
		Size = Vector3.new(140, 2, depth + 10),
		Position = origin + Vector3.new(0, -1, -depth / 2 + 5),
		Color = def.floorColor,
		Material = Enum.Material.Grass,
	}, folder)
	-- Hub fence (invisible) so players do not fall off.
	for _, side in { -1, 1 } do
		part({ Name = "HubFence", Size = Vector3.new(2, 40, depth + 10), Position = origin + Vector3.new(side * 71, 20, -depth / 2 + 5), Transparency = 1 }, folder)
	end
	part({ Name = "HubFence", Size = Vector3.new(140, 40, 2), Position = origin + Vector3.new(0, 20, -depth - 1), Transparency = 1 }, folder)

	-- World sign over the lane entrance.
	local gate = part({
		Name = "Gate",
		Size = Vector3.new(Formula.LaneWidth + 8, 4, 4),
		Position = origin + Vector3.new(0, 26, 2),
		Color = def.accentColor,
		Material = Enum.Material.Neon,
	}, folder)
	billboard(gate, {
		{ text = def.name, color = Color3.new(1, 1, 1), size = 40 },
		{ text = "Break the walls ahead!", color = Color3.fromRGB(255, 240, 180), size = 24 },
	}, 6, 250)
	for _, side in { -1, 1 } do
		part({
			Name = "GatePost",
			Size = Vector3.new(4, 28, 4),
			Position = origin + Vector3.new(side * (Formula.LaneWidth / 2 + 2), 14, 2),
			Color = Color3.fromRGB(150, 40, 40),
		}, folder)
	end

	-- Training dummies.
	for index, dummy in Formula.Dummies(world) do
		local at = Formula.DummyPosition(world, index)
		local pad = part({
			Name = "DummyPad",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.4, Balance.DummyRadius * 2, Balance.DummyRadius * 2),
			CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = def.accentColor,
			Transparency = 0.4,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, folder)
		local model = Instance.new("Model")
		model.Name = `Dummy{index}`
		local post = part({ Name = "Post", Size = Vector3.new(1, 4, 1), Position = at + Vector3.new(0, 2, 0), Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.Wood }, model)
		local body = part({ Name = "Body", Size = Vector3.new(3, 4, 1.6), Position = at + Vector3.new(0, 6, 0), Color = Color3.fromRGB(200, 170, 120), Material = Enum.Material.Fabric }, model)
		part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), Position = at + Vector3.new(0, 9.2, 0), Color = Color3.fromRGB(220, 190, 140), Material = Enum.Material.Fabric }, model)
		part({ Name = "Arms", Size = Vector3.new(6, 0.8, 0.8), Position = at + Vector3.new(0, 7, 0), Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.Wood }, model)
		model.PrimaryPart = post
		model:SetAttribute("World", world)
		model:SetAttribute("Index", index)
		model:SetAttribute("Rebirths", dummy.rebirths)
		model:SetAttribute("Multiplier", dummy.multiplier)
		CollectionService:AddTag(model, "TrainingDummy")
		pad.Parent = model
		local gui = billboard(body, {
			{ text = `Dummy {index}`, size = 26 },
			{ text = `x{Format.Number(dummy.multiplier)} Aura`, color = Color3.fromRGB(255, 220, 90), size = 30 },
			{ text = if dummy.rebirths > 0 then `Needs {dummy.rebirths} Rebirths` else "Unlocked", color = Color3.fromRGB(220, 220, 220), size = 22 },
		}, 7, 90)
		gui.Name = "DummyLabel"
		model.Parent = folder
	end

	-- Egg stands.
	local eggs = {}
	for _, egg in Config.Pets.Eggs do
		if egg.world == world then
			table.insert(eggs, egg)
		end
	end
	for slot, egg in eggs do
		local at = Formula.EggPosition(world, slot, #eggs)
		local model = Instance.new("Model")
		model.Name = `Egg_{egg.id}`
		local base = part({ Name = "Pedestal", Size = Vector3.new(8, 3, 8), Position = at + Vector3.new(0, 1.5, 0), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Marble }, model)
		local shell = part({
			Name = "Egg",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(5, 6.5, 5),
			Position = at + Vector3.new(0, 6.3, 0),
			Color = egg.color,
			Material = Enum.Material.SmoothPlastic,
		}, model)
		-- Balls ignore non-uniform size; a mesh gives the egg shape.
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 1.3, 1)
		mesh.Parent = shell
		model.PrimaryPart = base
		model:SetAttribute("Egg", egg.id)
		CollectionService:AddTag(model, "EggStand")
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = egg.name
		prompt.MaxActivationDistance = Config.Pets.HatchRange - 4
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Egg", egg.id)
		prompt.Parent = base
		billboard(shell, {
			{ text = egg.name, size = 28 },
			{ text = `{Format.Number(egg.price)} Wins`, color = Color3.fromRGB(255, 230, 90), size = 26 },
		}, 5, 90)
		model.Parent = folder
	end

	-- Warp pad: start a run from your furthest checkpoint.
	local warp = part({
		Name = "WarpPad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 10, 10),
		CFrame = CFrame.new(origin + Vector3.new(30, 0.3, -12)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(90, 200, 255),
		Material = Enum.Material.Neon,
	}, folder)
	warp:SetAttribute("World", world)
	CollectionService:AddTag(warp, "WarpPad")
	billboard(warp, {
		{ text = "Warp", size = 30 },
		{ text = "to your furthest checkpoint", color = Color3.fromRGB(200, 240, 255), size = 22 },
	}, 5, 90)

	-- Global leaderboard boards (the client fills them).
	for i, boardId in { "Wins", "Rebirths", "Walls" } do
		local board = part({
			Name = `Board_{boardId}`,
			Size = Vector3.new(16, 20, 1),
			CFrame = CFrame.new(origin + Vector3.new(-40 + (i - 1) * 40, 11, -depth + 2)),
			Color = Color3.fromRGB(25, 25, 35),
		}, folder)
		board:SetAttribute("Board", boardId)
		CollectionService:AddTag(board, "LeaderboardBoard")
	end
end

function MapBuilder.Build()
	if Workspace:FindFirstChild("Map") then
		return -- hand-built map present
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	for world in Config.Worlds do
		local folder = Instance.new("Folder")
		folder.Name = `World{world}`
		buildHub(world, folder)
		buildLane(world, folder)
		folder.Parent = map
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Formula.SpawnPosition(1) - Vector3.new(0, 3.5, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = map
	map.Parent = Workspace

	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.2
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
end

return MapBuilder
