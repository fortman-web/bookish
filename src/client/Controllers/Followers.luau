--!nonstrict
-- Hero and pet followers for every player, drawn on each client from the
-- player's attributes ("Character" and "Pets"). Nothing here replicates or
-- collides; damage is decided on the server. The local hero lunges at the
-- wall on each hit the server reports.
--
-- Real art: Models in ReplicatedStorage/Assets/Characters/<id> and
-- ReplicatedStorage/Assets/Pets/<id> (with a PrimaryPart) replace the
-- generated stand-ins automatically.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))

local Walls = require(script.Parent.Walls)

local localPlayer = Players.LocalPlayer

local Followers = {}

local CULL_DISTANCE = 220
local SNAP_DISTANCE = 60
local SMOOTHING = 10

local characterById = {}
for _, c in Config.Characters do
	characterById[c.id] = c
end

type Entry = {
	hero: Model?,
	heroId: string?,
	pets: { Model },
	petKey: string?,
	lunge: number, -- os.clock() until which the hero lunges
	lungeTarget: Vector3?,
	visible: boolean,
}

local entries: { [Player]: Entry } = {}
local folder: Folder = nil

local function asset(kind: string, id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local group = assets and assets:FindFirstChild(kind)
	local model = group and group:FindFirstChild(id)
	if model and model:IsA("Model") and model.PrimaryPart then
		local clone = model:Clone()
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		return clone
	end
	return nil
end

local function basePart(model: Model, name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("Offset", offset)
	p.Parent = model
	return p
end

-- Stand-in hero: chunky anime-style figure with a glowing aura.
local function makeHero(id: string): Model
	local custom = asset("Characters", id)
	if custom then
		return custom
	end
	local def = characterById[id] or Config.Characters[1]
	local s = def.scale
	local model = Instance.new("Model")
	model.Name = id
	local root = basePart(model, "Root", Vector3.new(2, 2, 1) * s, CFrame.new(), def.primary)
	basePart(model, "Legs", Vector3.new(1.8, 2, 1) * s, CFrame.new(0, -2 * s, 0), def.secondary)
	basePart(model, "Head", Vector3.new(1.6, 1.6, 1.6) * s, CFrame.new(0, 1.8 * s, 0), Color3.fromRGB(255, 220, 190), Enum.PartType.Ball)
	basePart(model, "Hair", Vector3.new(1.8, 0.9, 1.8) * s, CFrame.new(0, 2.4 * s, 0.1), def.primary:Lerp(Color3.new(0, 0, 0), 0.3), nil, Enum.Material.SmoothPlastic)
	basePart(model, "Scarf", Vector3.new(2.1, 0.4, 1.1) * s, CFrame.new(0, 0.8 * s, 0), def.auraColor, nil, Enum.Material.Neon)
	basePart(model, "Blade", Vector3.new(0.3, 0.3, 3.2) * s, CFrame.new(1.3 * s, 0, -1.2 * s), Color3.fromRGB(230, 230, 240), nil, Enum.Material.Metal)
	local aura = Instance.new("ParticleEmitter")
	aura.Color = ColorSequence.new(def.auraColor)
	aura.LightEmission = 1
	aura.Rate = 12
	aura.Lifetime = NumberRange.new(0.5, 1)
	aura.Speed = NumberRange.new(1, 3)
	aura.Size = NumberSequence.new(1.2 * s, 0)
	aura.Transparency = NumberSequence.new(0.4, 1)
	aura.Parent = root
	model.PrimaryPart = root
	return model
end

local function makePet(id: string): Model
	local custom = asset("Pets", id)
	if custom then
		return custom
	end
	local def = Config.Pets.PetsById[id]
	local model = Instance.new("Model")
	model.Name = id
	local color = if def then def.color else Color3.new(1, 1, 1)
	local body = basePart(model, "Body", Vector3.new(1.8, 1.8, 1.8), CFrame.new(), color, Enum.PartType.Ball)
	basePart(model, "EarL", Vector3.new(0.4, 0.8, 0.4), CFrame.new(-0.5, 0.9, 0), color)
	basePart(model, "EarR", Vector3.new(0.4, 0.8, 0.4), CFrame.new(0.5, 0.9, 0), color)
	basePart(model, "EyeL", Vector3.new(0.25, 0.35, 0.1), CFrame.new(-0.35, 0.2, -0.85), Color3.new(0, 0, 0))
	basePart(model, "EyeR", Vector3.new(0.25, 0.35, 0.1), CFrame.new(0.35, 0.2, -0.85), Color3.new(0, 0, 0))
	local rarity = def and Config.Rarities.ByName[def.rarity]
	if rarity and rarity.rank >= 4 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(rarity.color)
		sparkle.LightEmission = 1
		sparkle.Rate = 6
		sparkle.Lifetime = NumberRange.new(0.5, 0.9)
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.Size = NumberSequence.new(0.5, 0)
		sparkle.Parent = body
	end
	model.PrimaryPart = body
	return model
end

-- Places a model (stand-in uses per-part Offset attributes; custom models pivot).
local function place(model: Model, cf: CFrame)
	local root = model.PrimaryPart
	if not root then
		return
	end
	if root:GetAttribute("Offset") ~= nil then
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				local offset = p:GetAttribute("Offset")
				p.CFrame = cf * (offset or CFrame.new())
			end
		end
	else
		model:PivotTo(cf)
	end
end

local function refresh(player: Player)
	local entry = entries[player]
	if not entry then
		entry = { pets = {}, lunge = 0, visible = true }
		entries[player] = entry
	end
	local heroId = player:GetAttribute("Character")
	if heroId ~= entry.heroId then
		if entry.hero then
			entry.hero:Destroy()
			entry.hero = nil
		end
		entry.heroId = heroId
		if type(heroId) == "string" then
			entry.hero = makeHero(heroId)
			entry.hero.Parent = folder
		end
	end
	local petKey = player:GetAttribute("Pets") or ""
	if petKey ~= entry.petKey then
		entry.petKey = petKey
		for _, m in entry.pets do
			m:Destroy()
		end
		table.clear(entry.pets)
		for id in string.gmatch(petKey, "[^,]+") do
			local m = makePet(id)
			m.Parent = folder
			table.insert(entry.pets, m)
		end
	end
end

local function remove(player: Player)
	local entry = entries[player]
	if entry then
		if entry.hero then
			entry.hero:Destroy()
		end
		for _, m in entry.pets do
			m:Destroy()
		end
		entries[player] = nil
	end
end

local function track(player: Player)
	refresh(player)
	player:GetAttributeChangedSignal("Character"):Connect(function()
		refresh(player)
	end)
	player:GetAttributeChangedSignal("Pets"):Connect(function()
		refresh(player)
	end)
end

local function setVisible(entry: Entry, visible: boolean)
	if entry.visible == visible then
		return
	end
	entry.visible = visible
	local parent = if visible then folder else nil
	if entry.hero then
		entry.hero.Parent = parent
	end
	for _, m in entry.pets do
		m.Parent = parent
	end
end

local function lerpCFrame(current: CFrame, target: CFrame, alpha: number): CFrame
	if (current.Position - target.Position).Magnitude > SNAP_DISTANCE then
		return target
	end
	return current:Lerp(target, alpha)
end

local current: { [Model]: CFrame } = {}

function Followers.Mount()
	folder = Instance.new("Folder")
	folder.Name = "Followers"
	folder.Parent = Workspace

	for _, p in Players:GetPlayers() do
		track(p)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(remove)

	Walls.Hit:Connect(function(wallPosition: Vector3)
		local entry = entries[localPlayer]
		if entry then
			entry.lunge = os.clock() + 0.18
			entry.lungeTarget = wallPosition
		end
	end)

	local camera = Workspace.CurrentCamera
	RunService:BindToRenderStep("Followers", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local alpha = 1 - math.exp(-SMOOTHING * dt)
		local now = os.clock()
		local camPos = camera.CFrame.Position
		for player, entry in entries do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				setVisible(entry, false)
				continue
			end
			local rootCF = root.CFrame
			local far = (rootCF.Position - camPos).Magnitude > CULL_DISTANCE
			setVisible(entry, not far)
			if far then
				continue
			end
			local flat = CFrame.lookAt(rootCF.Position, rootCF.Position + Vector3.new(rootCF.LookVector.X, 0, rootCF.LookVector.Z))
			local bob = math.sin(now * 3 + player.UserId % 10) * 0.3

			if entry.hero and entry.hero.PrimaryPart then
				local target = flat * CFrame.new(4, 0.5 + bob, 2.5)
				if entry.lunge > now and entry.lungeTarget then
					-- Dash to just in front of the wall face, at the player's height.
					local strike = Vector3.new(rootCF.Position.X + 2, rootCF.Position.Y + 0.5, entry.lungeTarget.Z - 3)
					target = CFrame.lookAt(strike, strike + Vector3.new(0, 0, 1))
				end
				local was = current[entry.hero] or target
				local cf = lerpCFrame(was, target, if entry.lunge > now then 0.6 else alpha)
				current[entry.hero] = cf
				place(entry.hero, cf)
			end
			local count = #entry.pets
			for i, pet in entry.pets do
				local offsetX = (i - (count + 1) / 2) * 3
				local target = flat * CFrame.new(offsetX, -1.4 + math.sin(now * 4 + i) * 0.35, 6 + (i % 2) * 2)
				local was = current[pet] or target
				local cf = lerpCFrame(was, target, alpha)
				current[pet] = cf
				place(pet, cf)
			end
		end
		-- Drop cached CFrames of destroyed models.
		for model in current do
			if not model.Parent and not model:IsDescendantOf(game) then
				local alive = false
				for _, entry in entries do
					if entry.hero == model or table.find(entry.pets, model) then
						alive = true
						break
					end
				end
				if not alive then
					current[model] = nil
				end
			end
		end
	end)
end

return Followers
