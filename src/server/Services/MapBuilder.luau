--!strict
-- Builds every world from Formula's layout. The hub is a voxel "stud" island
-- (Plastic parts with Studs surfaces): checker grass, brick paths, stepped
-- cliffs with grass caps and pines, a torii gate, lanterns and trees, over an
-- ocean. The lane matches: a brick road between grass verges and cliffs, a
-- torii and lanterns at each reward room, braziers and banners at boss
-- arenas, a torii frame around the portal. There are no character, pet or
-- boss models. Dummy models: ServerStorage.DummyModels.<Name> (one per
-- training pad and world, see DUMMY_MODELS; a straw makiwara if missing). Egg models:
-- ServerStorage.EggModels.<EggId> (MeshParts built by tools/eggs/build_eggs.py,
-- front at -Z) stand on their pads, turned to face the main path (-X).
--
-- Per world:
--   hub     island, paths; facing the lane (+Z): nine square training pads
--           on the right (-X), the egg terrace on the left (+X), plus
--           three leaderboard boards, torii gate into the lane, props
--   lane    road, curbs, verges, cliffs, invisible walls, reward rooms with
--           reward pads, boss arenas, the portal to the next world, the sea
--
-- Gameplay reads positions from Formula and these tags + attributes; keep
-- them when you replace a piece with real art:
--   TrainingPad      (World, Index, Rebirths, Multiplier)   client labels it
--   EggStand         (Egg); the client shows the egg panel nearby
--   RoomPlatform     (World, Wall)                          touch: claim room
--   WorldPortal      (World)                                touch: next world
--   LeaderboardBoard (Board)                                client draws it
--   WorldGate        (World)                                client labels it
-- Labels over pads and markers are UI, so the client builds them (WorldFX).
-- If Workspace already has a "Map" folder (hand-built), this does nothing.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))

local Balance = Config.Balance

local MapBuilder = {}

local MAX_SEGMENT = 1000
local HUB_HALF_WIDTH = Formula.HubHalfWidth
local CURB = Color3.fromRGB(46, 40, 82) -- dusk, matches the UI canvas
local TRIM = Color3.fromRGB(240, 236, 255)

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = false
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- Tiny, well-spread size offsets (0 .. 0.2 studs) so overlapping decor never
-- puts two faces in exactly the same plane (that flickers: z-fighting).
-- A counter, not the layout rng, so the map layout stays the same.
local nudgeCount = 0
-- Grass caps are a hair over 2 studs, so a cap's top never lines up with the
-- (whole-stud) rock top of a neighbouring cliff.
local CAP_THICKNESS = 2.05
local function nudge(): number
	nudgeCount += 1
	return ((nudgeCount * 0.6180339887) % 1) * 0.2
end

-- A voxel block: Plastic with studs on every face but the bottom (the stud look).
local function block(name: string, size: Vector3, cf: CFrame | Vector3, color: Color3, parent: Instance, extra: { [string]: any }?): Part
	local p = part({
		Name = name,
		Size = size,
		CFrame = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf,
		Color = color,
		Material = Enum.Material.Plastic,
		TopSurface = Enum.SurfaceType.Studs,
		FrontSurface = Enum.SurfaceType.Studs,
		BackSurface = Enum.SurfaceType.Studs,
		LeftSurface = Enum.SurfaceType.Studs,
		RightSurface = Enum.SurfaceType.Studs,
		BottomSurface = Enum.SurfaceType.Inlet,
		CastShadow = true,
	}, parent)
	if extra then
		for key, value in extra do
			(p :: any)[key] = value
		end
	end
	return p
end

-- A flat round pad with a rim (cylinders lie on their side: X is height).
-- The rim glows when rimNeon is set: glow marks things you can use.
local function disc(name: string, at: Vector3, diameter: number, color: Color3, parent: Instance, height: number?, rimColor: Color3?, rimNeon: boolean?): Part
	local h = height or 0.6
	part({
		Name = name .. "Rim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, diameter + 2, diameter + 2),
		CFrame = CFrame.new(at + Vector3.new(0, h / 2 - 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rimColor or CURB,
		Material = if rimNeon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		CanCollide = false,
	}, parent)
	return part({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h + 0.1, diameter, diameter),
		CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		CanCollide = false,
	}, parent)
end

-- Hub palette per world. Grass is a two-tone checker; rock is the cliff stone.
type Theme = {
	grassA: Color3, grassB: Color3, rock: Color3, rockDark: Color3, cap: Color3,
	path: Color3, pathEdge: Color3, pine: Color3, bloom: Color3, trunk: Color3,
	ocean: Color3, bamboo: Color3,
}

local THEMES: { [number]: Theme } = {
	{ -- Sakura Village: vivid green checker (the green of the pads and
		-- buttons), periwinkle cliffs, warm cream paths, pink blossom
		grassA = Color3.fromRGB(92, 218, 84), grassB = Color3.fromRGB(70, 198, 70),
		rock = Color3.fromRGB(134, 154, 230), rockDark = Color3.fromRGB(110, 130, 208), cap = Color3.fromRGB(104, 228, 78),
		path = Color3.fromRGB(248, 234, 206), pathEdge = Color3.fromRGB(230, 186, 132),
		pine = Color3.fromRGB(34, 172, 84), bloom = Color3.fromRGB(255, 146, 202), trunk = Color3.fromRGB(138, 82, 50),
		ocean = Color3.fromRGB(36, 168, 252), bamboo = Color3.fromRGB(146, 230, 76),
	},
	{ -- Thunder Peaks: slate checker, dark stone, gold "lightning" trees
		grassA = Color3.fromRGB(96, 170, 120), grassB = Color3.fromRGB(80, 150, 104),
		rock = Color3.fromRGB(88, 98, 132), rockDark = Color3.fromRGB(68, 76, 106), cap = Color3.fromRGB(84, 168, 110),
		path = Color3.fromRGB(196, 204, 222), pathEdge = Color3.fromRGB(130, 140, 168),
		pine = Color3.fromRGB(40, 112, 96), bloom = Color3.fromRGB(255, 222, 80), trunk = Color3.fromRGB(80, 66, 70),
		ocean = Color3.fromRGB(56, 110, 190), bamboo = Color3.fromRGB(120, 190, 150),
	},
	{ -- Void Citadel: violet checker, black stone, cyan crystal trees
		grassA = Color3.fromRGB(92, 64, 150), grassB = Color3.fromRGB(76, 52, 128),
		rock = Color3.fromRGB(58, 44, 86), rockDark = Color3.fromRGB(42, 32, 64), cap = Color3.fromRGB(120, 80, 190),
		path = Color3.fromRGB(150, 136, 190), pathEdge = Color3.fromRGB(96, 80, 140),
		pine = Color3.fromRGB(110, 70, 180), bloom = Color3.fromRGB(90, 255, 220), trunk = Color3.fromRGB(40, 30, 56),
		ocean = Color3.fromRGB(40, 24, 80), bamboo = Color3.fromRGB(150, 110, 230),
	},
}

local TORII_RED = Color3.fromRGB(240, 52, 52)
local TORII_BLACK = Color3.fromRGB(36, 30, 40)
local STONE = Color3.fromRGB(250, 236, 206)
local LANTERN_GLOW = Color3.fromRGB(255, 196, 110)

-- Blocky pine: trunk, three shrinking tiers, a cap.
local function pine(at: Vector3, scale: number, t: Theme, parent: Instance, leaf: Color3?)
	local s = scale
	local green = leaf or t.pine
	block("PineTrunk", Vector3.new(1.6, 3, 1.6) * s, at + Vector3.new(0, 1.5 * s, 0), t.trunk, parent)
	local y = 3 * s
	for i, width in { 8, 6, 4 } do
		local tier = block("PineTier", Vector3.new(width, 2.4, width) * s, at + Vector3.new(0, y + 1.2 * s, 0), if i == 2 then green:Lerp(Color3.new(0, 0, 0), 0.12) else green, parent)
		tier.CanCollide = false
		y += 2.4 * s
	end
	block("PineTop", Vector3.new(2, 1.6, 2) * s, at + Vector3.new(0, y + 0.8 * s, 0), green, parent, { CanCollide = false })
end

-- Blossom tree: chunky trunk with a branch, canopy of overlapping blocks.
local function blossom(at: Vector3, rng: Random, t: Theme, parent: Instance)
	block("TreeTrunk", Vector3.new(2.4, 9, 2.4), at + Vector3.new(0, 4.5, 0), t.trunk, parent)
	block("TreeBranch", Vector3.new(4, 1.6, 1.6), at + Vector3.new(1.6, 7.2, 0), t.trunk, parent)
	local light = t.bloom:Lerp(Color3.new(1, 1, 1), 0.25)
	local canopy = {
		{ Vector3.new(0, 11, 0), Vector3.new(12, 5, 12) },
		{ Vector3.new(-2, 14, 1), Vector3.new(8, 3, 8) },
		{ Vector3.new(3, 12, -2), Vector3.new(7, 4, 7) },
		{ Vector3.new(-4, 10, -3), Vector3.new(6, 3, 6) },
		{ Vector3.new(2, 9.4, 4), Vector3.new(5, 2, 5) },
	}
	for i, c in canopy do
		block("TreeLeaves", c[2] + Vector3.one * (i * 0.07), at + c[1], if i % 2 == 0 then light else t.bloom, parent, { CanCollide = false })
	end
	-- A few loose petals on the grass.
	for _ = 1, 5 do
		local off = Vector3.new(rng:NextNumber(-7, 7), 0.3, rng:NextNumber(-7, 7))
		local j = nudge()
		block("Petal", Vector3.new(1 + j, 0.6, 1 + j), at + off, light, parent, { CanCollide = false, CastShadow = false })
	end
end

-- Stone lantern (toro) with a warm glowing box.
local function lantern(at: Vector3, parent: Instance)
	block("LanternBase", Vector3.new(3, 1, 3), at + Vector3.new(0, 0.5, 0), STONE, parent)
	block("LanternPost", Vector3.new(1.4, 3, 1.4), at + Vector3.new(0, 2.5, 0), STONE, parent)
	block("LanternBox", Vector3.new(2.6, 0.6, 2.6), at + Vector3.new(0, 4.3, 0), STONE, parent)
	part({ Name = "LanternLight", Size = Vector3.new(1.8, 1.6, 1.8), Position = at + Vector3.new(0, 5.4, 0), Color = LANTERN_GLOW, Material = Enum.Material.Neon }, parent)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			block("LanternPillar", Vector3.new(0.5, 1.7, 0.5), at + Vector3.new(x * 1.05, 5.45, z * 1.05), STONE, parent)
		end
	end
	block("LanternRoof", Vector3.new(3.8, 0.8, 3.8), at + Vector3.new(0, 6.6, 0), STONE, parent)
	block("LanternRoof", Vector3.new(2.2, 0.8, 2.2), at + Vector3.new(0, 7.4, 0), STONE, parent)
	block("LanternTop", Vector3.new(0.9, 0.9, 0.9), at + Vector3.new(0, 8.2, 0), STONE, parent)
end

-- Bamboo clump: thin stalks with darker joints and a leaf tuft.
local function bamboo(at: Vector3, rng: Random, t: Theme, parent: Instance)
	for stalk = 1, 5 do
		local base = at + Vector3.new(rng:NextInteger(-2, 2), 0, rng:NextInteger(-2, 2))
		local height = rng:NextInteger(5, 9)
		-- Stalks can share a spot: each gets a slightly different thickness.
		local w = 0.9 + stalk * 0.05
		for seg = 0, height - 1 do
			local color = if seg % 2 == 0 then t.bamboo else t.bamboo:Lerp(Color3.new(0, 0, 0), 0.15)
			block("Bamboo", Vector3.new(w, 2, w), base + Vector3.new(0, seg * 2 + 1, 0), color, parent, { CanCollide = seg < 2 })
		end
		block("BambooLeaf", Vector3.new(2.6 + stalk * 0.05, 0.6 + stalk * 0.03, 1 + stalk * 0.05), base + Vector3.new(0.9, height * 2 - 0.5, 0), t.pine, parent, { CanCollide = false })
	end
end

-- Red parasol (nodate) over a bench.
local function parasol(at: Vector3, parent: Instance)
	block("ParasolPole", Vector3.new(0.5, 9, 0.5), at + Vector3.new(0, 4.5, 0), TORII_BLACK, parent)
	block("ParasolTop", Vector3.new(10, 0.8, 10), at + Vector3.new(0, 9, 0), TORII_RED, parent, { CanCollide = false })
	block("ParasolTop", Vector3.new(6, 0.8, 6), at + Vector3.new(0, 9.8, 0), TORII_RED:Lerp(Color3.new(1, 1, 1), 0.15), parent, { CanCollide = false })
	block("ParasolTop", Vector3.new(1.4, 0.8, 1.4), at + Vector3.new(0, 10.6, 0), TORII_BLACK, parent, { CanCollide = false })
	block("Bench", Vector3.new(7, 1, 3), at + Vector3.new(0, 1.8, 2.5), TORII_RED, parent)
	for _, x in { -3, 3 } do
		block("BenchLeg", Vector3.new(0.8, 1.3, 2.4), at + Vector3.new(x, 0.65, 2.5), TORII_BLACK, parent)
	end
end

-- Straw training dummy (makiwara); stands on its training pad.
-- Training dummy models, by pad index (weakest to strongest).
local DUMMY_MODELS = {
	{ "Straw", "Rope", "Wooden", "Bamboo", "Sakura", "Ninja", "Samurai", "Oni", "Celestial" },
	{ "Cloud", "Hail", "Gale", "Spark", "StormNinja", "Tengu", "StormSamurai", "RaijinOni", "SkyCelestial" },
	{ "Rift", "Shade", "Crystal", "Star", "Eclipse", "Golem", "VoidSamurai", "NebulaOni", "CosmicCelestial" },
}

local function makiwara(at: Vector3, t: Theme, parent: Instance)
	block("PostBase", Vector3.new(3, 1, 3), at + Vector3.new(0, 0.5, 0), STONE, parent)
	block("Post", Vector3.new(1.4, 7, 1.4), at + Vector3.new(0, 4.5, 0), t.trunk, parent)
	block("PostStraw", Vector3.new(2.2, 3, 2.2), at + Vector3.new(0, 5.5, 0), Color3.fromRGB(226, 196, 120), parent)
	block("PostRope", Vector3.new(2.4, 0.5, 2.4), at + Vector3.new(0, 5.2, 0), TORII_RED, parent)
end

-- One cliff column: stone up to `height`, a grass cap, a stepped back block.
local function cliffColumn(centre: Vector3, footprint: Vector2, height: number, outward: Vector3, rng: Random, t: Theme, parent: Instance)
	local bottom = -42 -- runs down into the sea
	local depthOut = if outward.X ~= 0 then footprint.X else footprint.Y
	local h = height - bottom
	local stone = if rng:NextNumber() < 0.5 then t.rock else t.rockDark
	-- Neighbouring blocks get slightly different footprints and every grass cap
	-- overhangs its rock a little, so no two faces share a plane (flicker).
	-- Only along the outward axis: columns side by side still meet exactly.
	local alongX = outward.X ~= 0
	local function grow(v: Vector2, by: number): Vector2
		return if alongX then v + Vector2.new(by, 0) else v + Vector2.new(0, by)
	end
	local fp = grow(footprint, nudge())
	local capFp = grow(fp, 0.3)
	block("Cliff", Vector3.new(fp.X, h, fp.Y), centre + Vector3.new(0, bottom + h / 2, 0), stone, parent)
	block("CliffCap", Vector3.new(capFp.X, CAP_THICKNESS, capFp.Y), centre + Vector3.new(0, height + CAP_THICKNESS / 2, 0), t.cap, parent)
	-- Grass dripping down the face toward the hub.
	if rng:NextNumber() < 0.6 then
		local drip = rng:NextInteger(2, 5)
		local dripSize = if outward.X ~= 0 then Vector3.new(1, drip, footprint.Y * 0.5) else Vector3.new(footprint.X * 0.5, drip, 1)
		block("CliffDrip", dripSize, centre - outward * (depthOut / 2 + 0.75) + Vector3.new(0, height + 1 - drip / 2, 0), t.cap, parent)
	end
	-- Taller step behind it.
	local backHeight = height + rng:NextInteger(6, 16)
	local back = centre + outward * (depthOut * 0.75)
	local bh = backHeight - bottom
	local bfp = footprint - Vector2.new(0.4, 0.4) + Vector2.new(nudge(), nudge())
	block("Cliff", Vector3.new(bfp.X, bh, bfp.Y), back + Vector3.new(0, bottom + bh / 2, 0), t.rock:Lerp(t.rockDark, 0.5), parent)
	block("CliffCap", Vector3.new(bfp.X + 0.3, CAP_THICKNESS, bfp.Y + 0.3), back + Vector3.new(0, backHeight + CAP_THICKNESS / 2, 0), t.cap, parent)
	if rng:NextNumber() < 0.45 then
		pine(back + Vector3.new(rng:NextNumber(-1, 1), backHeight + 2, 0), rng:NextNumber(0.8, 1.25), t, parent)
	elseif rng:NextNumber() < 0.35 then
		pine(centre + Vector3.new(0, height + 2, 0), rng:NextNumber(0.6, 0.9), t, parent)
	end
end

-- Simple lane lantern: base, post, glowing box, roof, top (5 parts).
local function roadLantern(at: Vector3, parent: Instance)
	block("LanternBase", Vector3.new(2.6, 1, 2.6), at + Vector3.new(0, 0.5, 0), STONE, parent)
	block("LanternPost", Vector3.new(1.2, 4, 1.2), at + Vector3.new(0, 3, 0), STONE, parent)
	part({ Name = "LanternLight", Size = Vector3.new(2, 2, 2), Position = at + Vector3.new(0, 6, 0), Color = LANTERN_GLOW, Material = Enum.Material.Neon }, parent)
	block("LanternRoof", Vector3.new(3.4, 0.8, 3.4), at + Vector3.new(0, 7.4, 0), STONE, parent)
	block("LanternTop", Vector3.new(1.4, 0.8, 1.4), at + Vector3.new(0, 8.2, 0), STONE, parent)
end

-- A torii across the lane at local Z `z`; posts stand outside the lane walls.
local function laneTorii(origin: Vector3, z: number, halfSpan: number, height: number, plaque: Color3, parent: Instance)
	for _, side in { -1, 1 } do
		block("ToriiFoot", Vector3.new(5, 1.6, 5), origin + Vector3.new(side * halfSpan, 0.8, z), TORII_BLACK, parent)
		block("ToriiPost", Vector3.new(3, height, 3), origin + Vector3.new(side * halfSpan, height / 2, z), TORII_RED, parent)
		block("ToriiTip", Vector3.new(4, 1.6, 5.3), origin + Vector3.new(side * (halfSpan + 6), height + 3.4, z), TORII_BLACK, parent)
	end
	block("ToriiTie", Vector3.new(halfSpan * 2 + 6, 2.4, 2.4), origin + Vector3.new(0, height - 5, z), TORII_RED, parent)
	block("ToriiBeam", Vector3.new(halfSpan * 2 + 10, 2, 4), origin + Vector3.new(0, height + 1, z), TORII_RED, parent)
	block("ToriiRoof", Vector3.new(halfSpan * 2 + 12, 1.4, 5), origin + Vector3.new(0, height + 2.7, z), TORII_BLACK, parent)
	part({ Name = "ToriiPlaque", Size = Vector3.new(4, 3.4, 0.8), Position = origin + Vector3.new(0, height - 2, z - 0.6), Color = plaque, Material = Enum.Material.Neon }, parent)
end

-- Lane cliff: one stone column with a grass cap, sometimes a drip and a tree.
local function laneCliff(centre: Vector3, footprint: Vector2, height: number, side: number, rng: Random, t: Theme, parent: Instance)
	local bottom = -42
	local h = height - bottom
	-- Depth (X) varies a hair; along the lane (Z) neighbours still meet exactly.
	local fp = footprint + Vector2.new(nudge(), 0)
	block("Cliff", Vector3.new(fp.X, h, fp.Y), centre + Vector3.new(0, bottom + h / 2, 0), if rng:NextNumber() < 0.5 then t.rock else t.rockDark, parent)
	block("CliffCap", Vector3.new(fp.X + 0.3, CAP_THICKNESS, fp.Y), centre + Vector3.new(0, height + CAP_THICKNESS / 2, 0), t.cap, parent)
	if rng:NextNumber() < 0.4 then
		local drip = rng:NextInteger(2, 6)
		local dz = rng:NextNumber(-footprint.Y / 4, footprint.Y / 4)
		block("CliffDrip", Vector3.new(1, drip, rng:NextInteger(4, 10)), centre + Vector3.new(-side * (footprint.X / 2 + 0.75), height + 1 - drip / 2, dz), t.cap, parent)
	end
	if rng:NextNumber() < 0.22 then
		local at = centre + Vector3.new(side * rng:NextNumber(0, footprint.X / 4), height + 2, rng:NextNumber(-footprint.Y / 3, footprint.Y / 3))
		pine(at, rng:NextNumber(0.9, 1.4), t, parent, if rng:NextNumber() < 0.3 then t.bloom else nil)
	end
end

local VERGE = 16 -- grass between the lane curb and the cliffs
local BAND = 40 -- length of one grass band along the lane

local function buildLane(world: number, folder: Folder)
	local def = Config.Worlds[world]
	local t = THEMES[world] or THEMES[1]
	local origin = Formula.WorldOrigin(world)
	local laneEnd = Formula.LaneEndZ()
	local width = Formula.LaneWidth
	local rng = Random.new(world * 104729)
	local decor = Instance.new("Folder")
	decor.Name = "LaneDecor"
	decor.Parent = folder

	-- Floor, curbs and the invisible walls/lid, in segments.
	local z = 0
	while z < laneEnd do
		local length = math.min(MAX_SEGMENT, laneEnd - z)
		local centre = origin + Vector3.new(0, -1, z + length / 2)
		block("Lane", Vector3.new(width, 2, length), centre, t.path, folder, { CastShadow = false })
		for _, side in { -1, 1 } do
			block("LaneEdge", Vector3.new(2, 0.3, length), centre + Vector3.new(side * (width / 2 - 1), 1.1, 0), t.pathEdge, folder, { CastShadow = false, CanCollide = false })
			block("Curb", Vector3.new(2, 3, length), centre + Vector3.new(side * (width / 2 + 1), 2.5, 0), t.pathEdge, folder)
			part({ Name = "LaneWall", Size = Vector3.new(2, 60, length), Position = centre + Vector3.new(side * (width / 2 + 1), 33, 0), Transparency = 1, CanQuery = false }, folder)
		end
		part({ Name = "LaneLid", Size = Vector3.new(width + 4, 2, length), Position = centre + Vector3.new(0, 64, 0), Transparency = 1, CanQuery = false }, folder)
		z += length
	end

	-- Grass verges in two-tone bands, then cliffs, both sides.
	local band = 0
	z = 0
	while z < laneEnd do
		local length = math.min(BAND, laneEnd - z)
		for _, side in { -1, 1 } do
			block("Verge", Vector3.new(VERGE, 2, length), origin + Vector3.new(side * (width / 2 + 2 + VERGE / 2), -1, z + length / 2), if band % 2 == 0 then t.grassA else t.grassB, decor, { CastShadow = false })
		end
		band += 1
		z += length
	end
	local cliffX = width / 2 + 2 + VERGE
	for _, side in { -1, 1 } do
		z = 0
		while z < laneEnd do
			local length = math.min(32, laneEnd - z)
			local d = rng:NextInteger(12, 20)
			laneCliff(origin + Vector3.new(side * (cliffX + d / 2), 0, z + length / 2), Vector2.new(d, length), rng:NextInteger(14, 34), side, rng, t, decor)
			z += length
		end
	end
	-- Closing cliff behind the portal.
	block("LaneEnd", Vector3.new(width + 2 * (2 + VERGE) + 24, 82, 6), origin + Vector3.new(0, -1, laneEnd + 3), t.rock, folder)
	block("CliffCap", Vector3.new(width + 2 * (2 + VERGE) + 24.4, 2, 6.4), origin + Vector3.new(0, 41, laneEnd + 3), t.cap, decor)

	-- Sea under the whole lane (the hub's island sits in the first piece).
	local seaZ = -424
	while seaZ < laneEnd + 400 do
		part({ Name = "Ocean", Size = Vector3.new(1200, 1, 2048), Position = origin + Vector3.new(0, -40, seaZ + 1024), Color = t.ocean, Reflectance = 0.15, CanCollide = false, CanQuery = false }, decor)
		seaZ += 2048
	end

	-- Reward rooms (one every RoomEvery walls): a Wins pad with lanterns; rooms
	-- after a boss also get a torii at the entrance. Later pads simply pay more.
	-- Boss arenas: a darker floor with red borders and fire braziers.
	local roomFloor = t.path:Lerp(def.accentColor, 0.18)
	for wall = Balance.RoomEvery, Balance.WallsPerWorld, Balance.RoomEvery do
		local roomPos = Formula.RoomPosition(world, wall)
		local roomZ = Formula.RoomZ(wall)
		local isBossRoom = Formula.IsBoss(wall)
		block("RoomFloor", Vector3.new(width - 4, 0.2, Formula.RoomLength - 4), roomPos + Vector3.new(0, 0.1, 0), roomFloor, folder, { CanCollide = false, CastShadow = false })
		-- Reward button: a small square pad on the right of the road (-X), out
		-- of the walking line; a gold rim frames it. The top is the touch target.
		local buttonAt = roomPos + Vector3.new(-(width / 2 - 7), 0, 4)
		block("RewardRim", Vector3.new(9.6, 0.6, 9.6), buttonAt + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 200, 70), folder, { CanCollide = false, CastShadow = false })
		local platform = part({
			Name = "RewardPlatform",
			Size = Vector3.new(8, 0.8, 8),
			Position = buttonAt + Vector3.new(0, 0.4, 0),
			Color = Color3.fromRGB(70, 214, 130),
			Material = Enum.Material.Neon,
		}, folder)
		platform:SetAttribute("World", world)
		platform:SetAttribute("Wall", wall)
		CollectionService:AddTag(platform, "RoomPlatform")

		if isBossRoom then
			laneTorii(origin, roomZ - Formula.RoomLength / 2 + 6, width / 2 + 5, 40, def.accentColor, decor)
		end
		for _, side in { -1, 1 } do
			roadLantern(origin + Vector3.new(side * (width / 2 + 9), 0, roomZ + 4), decor)
		end

		if isBossRoom then
			local arenaLength = Formula.BossArenaLength + Formula.WallSpacing / 2
			local arenaStart = Formula.WallZ(wall) - Formula.BossArenaLength - Formula.WallSpacing / 2
			local arenaCentre = origin + Vector3.new(0, 0, arenaStart + arenaLength / 2)
			block("BossArena", Vector3.new(width - 4, 0.2, arenaLength), arenaCentre + Vector3.new(0, 0.1, 0), Color3.fromRGB(70, 46, 84), folder, { CanCollide = false, CastShadow = false })
			for _, side in { -1, 1 } do
				block("BossBorder", Vector3.new(2, 0.34, arenaLength - 0.4), arenaCentre + Vector3.new(side * (width / 2 - 3.1), 0.17, 0), TORII_RED, decor, { CanCollide = false, CastShadow = false })
				for _, dz in { -arenaLength / 2 + 8, arenaLength / 2 - 8 } do
					local at = arenaCentre + Vector3.new(side * (width / 2 + 9), 0, dz)
					block("BrazierBase", Vector3.new(4, 3, 4), at + Vector3.new(0, 1.5, 0), TORII_BLACK, decor)
					block("BrazierBowl", Vector3.new(6, 1.6, 6), at + Vector3.new(0, 3.8, 0), TORII_BLACK, decor)
					part({ Name = "BrazierFire", Size = Vector3.new(4, 3, 4), Position = at + Vector3.new(0, 6, 0), Color = Color3.fromRGB(255, 120, 40), Material = Enum.Material.Neon }, decor)
					part({ Name = "BrazierFire", Size = Vector3.new(2, 2, 2), Position = at + Vector3.new(0, 8.4, 0), Color = Color3.fromRGB(255, 210, 80), Material = Enum.Material.Neon }, decor)
				end
				-- Tall banner on the verge.
				local pole = arenaCentre + Vector3.new(side * (width / 2 + 14), 0, 0)
				block("BannerPole", Vector3.new(1, 22, 1), pole + Vector3.new(0, 11, 0), TORII_BLACK, decor)
				block("Banner", Vector3.new(0.6, 12, 5), pole + Vector3.new(-side * 0.8, 15, 2.8), def.accentColor, decor, { CanCollide = false })
			end
		end
	end

	-- Portal to the next world: a tall torii around the glowing plane. Its
	-- beams sit above y 31 so the client label (centre y 28) stays clear.
	local portalZ = Formula.PortalZ()
	local nextWorld = Config.Worlds[world + 1]
	local glow = if nextWorld then nextWorld.accentColor else Color3.fromRGB(130, 130, 150)
	for _, side in { -1, 1 } do
		block("PortalPost", Vector3.new(4, 40, 4), origin + Vector3.new(side * 13, 20, portalZ), TORII_RED, folder)
		block("PortalFoot", Vector3.new(6, 2, 6), origin + Vector3.new(side * 13, 1, portalZ), TORII_BLACK, folder)
		block("PortalTip", Vector3.new(4, 2, 6.3), origin + Vector3.new(side * 21, 44, portalZ), TORII_BLACK, folder)
		roadLantern(origin + Vector3.new(side * 19, 0, portalZ - 8), decor)
	end
	block("PortalBeam", Vector3.new(29.8, 3, 3), origin + Vector3.new(0, 36, portalZ), TORII_RED, folder)
	block("PortalBeam", Vector3.new(38, 2.4, 5), origin + Vector3.new(0, 41, portalZ), TORII_RED, folder)
	block("PortalRoof", Vector3.new(42, 1.6, 6), origin + Vector3.new(0, 43, portalZ), TORII_BLACK, folder)
	local portal = part({
		Name = "Portal",
		Size = Vector3.new(22, 24, 1),
		Position = origin + Vector3.new(0, 12, portalZ),
		Color = glow,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		CanCollide = false,
	}, folder)
	portal:SetAttribute("World", world)
	CollectionService:AddTag(portal, "WorldPortal")
end

local function buildHub(world: number, folder: Folder)
	local def = Config.Worlds[world]
	local t = THEMES[world] or THEMES[1]
	local origin = Formula.WorldOrigin(world)
	local depth = Formula.HubDepth
	local hubZ = -depth / 2 + 5
	local rng = Random.new(world * 7919)
	local props = Instance.new("Folder")
	props.Name = "HubProps"
	props.Parent = folder

	-- Island floor: a 10-stud checker of studded grass tiles (Z -170 .. 10).
	local tile = 10
	local zStart = hubZ - (depth + 10) / 2
	for ix = 0, (HUB_HALF_WIDTH * 2) / tile - 1 do
		for iz = 0, (depth + 10) / tile - 1 do
			local x = -HUB_HALF_WIDTH + tile / 2 + ix * tile
			local z = zStart + tile / 2 + iz * tile
			-- 0.03 below the lane/verge tops where they overlap (no flicker).
			block("HubFloor", Vector3.new(tile, 2, tile), origin + Vector3.new(x, -1.03, z), if (ix + iz) % 2 == 0 then t.grassA else t.grassB, folder, { CastShadow = false })
		end
	end
	-- Rock underside, stepping in toward the sea.
	for i, layer in { { 146, 136, 12 }, { 120, 112, 12 }, { 92, 86, 14 }, { 56, 52, 14 } } do
		local y = -2 - (i - 1) * 12 - layer[3] / 2
		block("IslandRock", Vector3.new(layer[1], layer[3], layer[2]), origin + Vector3.new(0, y, hubZ), if i % 2 == 0 then t.rockDark else t.rock, folder, { CastShadow = false })
	end
	-- The sea is built with the lane (buildLane).

	-- Brick paths: the main path to the gate, a cross path in front of the
	-- training rows, one in front of the boards. A darker edge frames each.
	-- The hub is compact: Z -110 .. 0, X -65 .. 65 (Formula.HubDepth / HubHalfWidth).
	-- Each path sits 0.03 above the previous one, so crossings never share a
	-- plane (flicker).
	local pathLevel = 0
	local function path(name: string, size: Vector3, at: Vector3)
		local lift = pathLevel * 0.03
		pathLevel += 1
		block(name .. "Edge", size + Vector3.new(2, 0, 2), origin + at + Vector3.new(0, 0.15 + lift, 0), t.pathEdge, folder, { CastShadow = false })
		block(name, size, origin + at + Vector3.new(0, 0.2 + lift, 0), t.path, folder, { CastShadow = false })
	end
	path("Path", Vector3.new(24, 0.4, depth + 8), Vector3.new(0, 0, hubZ + 1))
	path("CrossPath", Vector3.new(HUB_HALF_WIDTH * 2 - 4, 0.4, 8), Vector3.new(0, 0, -26))
	path("CrossPath", Vector3.new(HUB_HALF_WIDTH * 2 - 4, 0.4, 6), Vector3.new(0, 0, -depth + 12))

	-- Invisible fences keep players on the island; the cliffs show the edge.
	for _, side in { -1, 1 } do
		part({ Name = "HubFence", Size = Vector3.new(2, 40, depth + 10), Position = origin + Vector3.new(side * (HUB_HALF_WIDTH + 1), 20, hubZ), Transparency = 1, CanQuery = false }, folder)
		local frontWidth = HUB_HALF_WIDTH - Formula.LaneWidth / 2 - 2
		part({ Name = "HubFence", Size = Vector3.new(frontWidth, 40, 2), Position = origin + Vector3.new(side * (Formula.LaneWidth / 2 + 2 + frontWidth / 2), 20, 5), Transparency = 1, CanQuery = false }, folder)
	end
	part({ Name = "HubFence", Size = Vector3.new(HUB_HALF_WIDTH * 2 + 4, 40, 2), Position = origin + Vector3.new(0, 20, -depth - 1), Transparency = 1, CanQuery = false }, folder)

	-- Cliffs: sides, back and the two front shoulders beside the gate.
	local cliffs = Instance.new("Folder")
	cliffs.Name = "Cliffs"
	cliffs.Parent = folder
	local col = 8
	for _, side in { -1, 1 } do
		local z = zStart
		while z < 10 do
			local d = rng:NextInteger(10, 14)
			local centre = origin + Vector3.new(side * (HUB_HALF_WIDTH + d / 2), 0, z + col / 2)
			cliffColumn(centre, Vector2.new(d, col), rng:NextInteger(12, 26), Vector3.new(side, 0, 0), rng, t, cliffs)
			z += col
		end
	end
	do
		local x = -HUB_HALF_WIDTH - 14
		while x < HUB_HALF_WIDTH + 14 do
			local d = rng:NextInteger(10, 14)
			local centre = origin + Vector3.new(x + col / 2, 0, zStart - d / 2)
			cliffColumn(centre, Vector2.new(col, d), rng:NextInteger(16, 30), Vector3.new(0, 0, -1), rng, t, cliffs)
			x += col
		end
	end
	for _, side in { -1, 1 } do
		local x = Formula.LaneWidth / 2 + 6
		while x < HUB_HALF_WIDTH + 14 do
			local centre = origin + Vector3.new(side * (x + col / 2), 0, 12)
			cliffColumn(centre, Vector2.new(col, 12), rng:NextInteger(10, 18), Vector3.new(0, 0, 1), rng, t, cliffs)
			x += col
		end
	end

	-- Torii gate into the lane. "Gate" (the top beam) keeps its tag; the
	-- client's label floats just above the black roof.
	local postX = Formula.LaneWidth / 2 + 3
	for _, side in { -1, 1 } do
		block("GateFoot", Vector3.new(6.2, 2, 6.2), origin + Vector3.new(side * postX, 1, 2), TORII_BLACK, folder)
		block("GatePost", Vector3.new(4, 30, 4.1), origin + Vector3.new(side * postX, 15, 2), TORII_RED, folder)
		block("GateTip", Vector3.new(5, 2, 6.3), origin + Vector3.new(side * (postX + 9), 33.5, 2), TORII_BLACK, folder)
	end
	block("GateTie", Vector3.new(Formula.LaneWidth + 14, 3, 3), origin + Vector3.new(0, 24, 2), TORII_RED, folder)
	local gate = block("Gate", Vector3.new(Formula.LaneWidth + 20, 2.4, 5), origin + Vector3.new(0, 30.4, 2), TORII_RED, folder)
	gate:SetAttribute("World", world)
	CollectionService:AddTag(gate, "WorldGate")
	block("GateRoof", Vector3.new(Formula.LaneWidth + 22, 1.6, 6), origin + Vector3.new(0, 32.4, 2), TORII_BLACK, folder)
	block("GatePlaque", Vector3.new(5, 5, 1.2), origin + Vector3.new(0, 27.4, 1.2), TORII_BLACK, folder)
	part({ Name = "GatePlaqueGlow", Size = Vector3.new(3.6, 3.6, 0.3), Position = origin + Vector3.new(0, 27.4, 0.5), Color = def.accentColor, Material = Enum.Material.Neon }, folder)
	-- Start line.
	part({ Name = "StartLine", Size = Vector3.new(Formula.LaneWidth, 0.25, 2), Position = origin + Vector3.new(0, 0.42, -2), Color = TRIM, Material = Enum.Material.Neon, CanCollide = false }, folder)

	-- Training pads: nine small squares in a 3 x 3 grid on the right of the
	-- main path (Formula.DummyPosition), each a studded pad on a grey path
	-- border with its straw dummy standing on the outer half. The client
	-- paints the pad green (unlocked) or purple (locked).
	local half = Balance.DummyHalfSize
	for index, pad in Formula.Dummies(world) do
		local at = Formula.DummyPosition(world, index)
		block("TrainingPadEdge", Vector3.new(half * 2 + 2, 0.5, half * 2 + 2), at + Vector3.new(0, 0.25, 0), t.pathEdge, folder, { CastShadow = false })
		local top = block("TrainingPad", Vector3.new(half * 2, 0.8, half * 2), at + Vector3.new(0, 0.5, 0), Color3.fromRGB(120, 114, 160), folder, { CastShadow = false })
		top:SetAttribute("World", world)
		top:SetAttribute("Index", index)
		top:SetAttribute("Rebirths", pad.rebirths)
		top:SetAttribute("Multiplier", pad.multiplier)
		CollectionService:AddTag(top, "TrainingPad")
		-- The pad's dummy model (ServerStorage.DummyModels.<name>, built by
		-- tools/dummies/build_dummies.py, front at -Z), turned to face the main
		-- path (+X). Falls back to a plain straw makiwara.
		local dummyAt = at + Vector3.new(-(half - 2.2), 0.9, 0)
		local models = ServerStorage:FindFirstChild("DummyModels")
		local names = DUMMY_MODELS[world] or DUMMY_MODELS[1]
		local source = models and models:FindFirstChild(names[index] or "")
		if source and source:IsA("BasePart") then
			local model = source:Clone()
			model.Name = `Dummy_{index}`
			model.Anchored = true
			model.CFrame = CFrame.new(dummyAt + Vector3.new(0, model.Size.Y / 2, 0)) * CFrame.Angles(0, -math.pi / 2, 0)
			model.Parent = props
		else
			makiwara(dummyAt, t, props)
		end
	end
	-- A short spur joins the grid to the main path.
	local padZ = Formula.DummyGridZ[2]
	local nearX = Formula.DummyGridX[1] + half + 1
	path("TrainingSpur", Vector3.new(-13 - nearX, 0.4, 6), Vector3.new((-13 + nearX) / 2, 0, padZ))

	-- Egg terrace: a grey path-stone platform left of the main path with a
	-- connecting path; the eggs stand in a row on studded plinths, facing it.
	local eggs = {}
	for _, egg in Config.Pets.Eggs do
		if egg.world == world then
			table.insert(eggs, egg)
		end
	end
	local terraceLength = #eggs * Formula.EggSpread + 5
	local terraceX = Formula.EggTerraceX
	local terraceZ = Formula.EggTerraceZ
	path("EggTerrace", Vector3.new(16, 0.4, terraceLength), Vector3.new(terraceX, 0, terraceZ))
	path("EggPath", Vector3.new(terraceX - 8 - 13, 0.4, 8), Vector3.new((13 + terraceX - 8) / 2, 0, terraceZ))
	for slot, egg in eggs do
		local at = Formula.EggPosition(world, slot, #eggs)
		block("EggPlinth", Vector3.new(9, 0.6, 9), at + Vector3.new(0, 0.7, 0), STONE, folder, { CastShadow = false })
		local top = disc("EggPad", at + Vector3.new(0, 0.4, 0), 7, egg.color, folder, 0.8, egg.color:Lerp(Color3.new(1, 1, 1), 0.3), true)
		top.Name = `Egg_{egg.id}`
		top:SetAttribute("Egg", egg.id)
		-- The egg itself, standing on the pad (pad top at at.Y + 1.25), turned
		-- to face the path (-X).
		local models = ServerStorage:FindFirstChild("EggModels")
		local source = models and models:FindFirstChild(egg.id)
		if source and source:IsA("BasePart") then
			local model = source:Clone()
			model.Name = `EggModel_{egg.id}`
			model.Anchored = true
			model.CFrame = CFrame.new(at + Vector3.new(0, 1.25 + model.Size.Y / 2, 0)) * CFrame.Angles(0, math.pi / 2, 0)
			model.Parent = folder
			CollectionService:AddTag(model, "EggModel") -- the client bobs it (WorldFX)
			top:SetAttribute("EggHeight", model.Size.Y)
		end
		-- No ProximityPrompt: the client shows the egg panel when a player is near
		-- (UI/EggPanel.luau); E hatches, R hatches 3.
		CollectionService:AddTag(top, "EggStand")
	end
	-- Two lanterns at the terrace's back corners.
	for _, dz in { -1, 1 } do
		lantern(origin + Vector3.new(terraceX + 6, 0.4, terraceZ + dz * (terraceLength / 2 - 2.5)), props)
	end

	-- Leaderboard boards under little pagoda roofs (the client draws them).
	for i, boardId in { "Wins", "Rebirths", "Walls" } do
		local x = -40 + (i - 1) * 40
		local base = origin + Vector3.new(x, 0, -depth + 1.4)
		block("BoardFrame", Vector3.new(18, 22, 1), base + Vector3.new(0, 11, 0), TORII_BLACK, folder)
		for _, side in { -1, 1 } do
			block("BoardPost", Vector3.new(1.6, 24, 1.6), base + Vector3.new(side * 9.8, 12, 0.45), TORII_RED, folder)
		end
		block("BoardRoof", Vector3.new(24, 1.4, 5), base + Vector3.new(0, 24.4, 0.6), TORII_BLACK, folder)
		block("BoardRoof", Vector3.new(18, 1.4, 3.6), base + Vector3.new(0, 25.8, 0.6), TORII_RED, folder)
		block("BoardRoof", Vector3.new(10, 1.4, 2.4), base + Vector3.new(0, 27.2, 0.6), TORII_BLACK, folder)
		for _, side in { -1, 1 } do
			block("BoardRoofTip", Vector3.new(2, 1.4, 5.3), base + Vector3.new(side * 12.5, 25.4, 0.6), TORII_BLACK, folder)
		end
		local board = part({ Name = `Board_{boardId}`, Size = Vector3.new(16, 20, 1), Position = base + Vector3.new(0, 11, 0.6), Color = Color3.fromRGB(31, 27, 61) }, folder)
		board:SetAttribute("Board", boardId)
		CollectionService:AddTag(board, "LeaderboardBoard")
	end

	-- Props: lanterns along the main path, trees in the corners, bamboo,
	-- parasols by the spawn, and small flowers on the grass.
	local lanternZ = { -16, -72 } -- none between the eggs and the training grid
	for _, z in lanternZ do
		for _, side in { -1, 1 } do
			lantern(origin + Vector3.new(side * 16, 0, z), props)
		end
	end
	for _, at in { Vector3.new(-57, 0, -depth + 5), Vector3.new(57, 0, -depth + 5), Vector3.new(-54, 0, -14), Vector3.new(54, 0, -14) } do
		blossom(origin + at, rng, t, props)
	end
	for _, at in { Vector3.new(-60, 0, -88), Vector3.new(60, 0, -88), Vector3.new(-36, 0, -12), Vector3.new(20, 0, -depth + 4) } do
		bamboo(origin + at, rng, t, props)
	end
	for _, side in { -1, 1 } do
		parasol(origin + Vector3.new(side * 22, 0, -depth + 18), props)
	end
	local blockers = {}
	for index in Formula.Dummies(world) do
		table.insert(blockers, { Formula.DummyPosition(world, index), Balance.DummyHalfSize * 1.5 + 3 })
	end
	table.insert(blockers, { origin + Vector3.new(-17, 0, Formula.DummyGridZ[2]), 6 })
	for slot = 1, #eggs do
		table.insert(blockers, { Formula.EggPosition(world, slot, #eggs), 11 })
	end
	for x = 14, 30, 4 do
		table.insert(blockers, { origin + Vector3.new(x, 0, terraceZ), 6 })
	end
	for _, z in lanternZ do
		table.insert(blockers, { origin + Vector3.new(16, 0, z), 3 })
		table.insert(blockers, { origin + Vector3.new(-16, 0, z), 3 })
	end
	local flowerColors = { t.bloom, Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 255, 255), t.cap:Lerp(Color3.new(0, 0, 0), 0.2) }
	local placed = 0
	for _ = 1, 400 do
		if placed >= 46 then
			break
		end
		local x = rng:NextNumber(18, HUB_HALF_WIDTH - 3) * (if rng:NextNumber() < 0.5 then -1 else 1)
		local z = rng:NextNumber(-depth + 20, -6)
		local pos = origin + Vector3.new(x, 0, z)
		local clear = math.abs(z + 26) > 6
		for _, b in blockers do
			if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(b[1].X, 0, b[1].Z)).Magnitude < b[2] then
				clear = false
				break
			end
		end
		if clear then
			local size = if rng:NextNumber() < 0.7 then 1 else 1.6
			block("Flower", Vector3.new(size, size, size), pos + Vector3.new(0, size / 2, 0), flowerColors[rng:NextInteger(1, #flowerColors)], props, { CanCollide = false, CastShadow = false })
			placed += 1
		end
	end
end

local function setupLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.8
	Lighting.Ambient = Color3.fromRGB(128, 126, 134)
	Lighting.OutdoorAmbient = Color3.fromRGB(172, 170, 176)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.6
	-- A light lift so the stud colours read vivid without going neon.
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local grade = Instance.new("ColorCorrectionEffect")
		grade.Saturation = 0.1
		grade.Contrast = 0.06
		grade.Brightness = 0.01
		grade.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.5
		bloom.Size = 22
		bloom.Threshold = 1.4
		bloom.Parent = Lighting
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
	-- The Baseplate template's SpawnLocation sits inside World 1's lane; only the
	-- map's own spawn may be used.
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
	setupLighting()
end

return MapBuilder
