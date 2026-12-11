--!nonstrict
-- Hero and pet followers for every player, drawn on each client from the
-- player's attributes ("Character" and "Pets"). Nothing here replicates or
-- collides; damage is decided on the server. The local hero lunges at the
-- wall on each hit the server reports.
--
-- There are NO generated stand-ins: heroes and pets appear only once their
-- models exist in ReplicatedStorage/Assets/Characters/<id> and
-- ReplicatedStorage/Assets/Pets/<id> (each Model needs a PrimaryPart).
-- Until then this controller tracks state and draws nothing.
-- The "Hide other players' followers" setting hides everyone else's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Walls = require(script.Parent.Walls)
local Settings = require(script.Parent.Parent.Settings)

local localPlayer = Players.LocalPlayer

local Followers = {}

local CULL_DISTANCE = 220
local SNAP_DISTANCE = 60
local SMOOTHING = 10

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

local function makeHero(id: string): Model?
	return asset("Characters", id)
end

local function makePet(id: string): Model?
	return asset("Pets", id)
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
			if entry.hero then
				entry.hero.Parent = if entry.visible then folder else nil
			end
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
			if m then
				m.Parent = if entry.visible then folder else nil
				table.insert(entry.pets, m)
			end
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
				or (player ~= localPlayer and Settings.Get("HideOthers") == true)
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
				local offsetX = (i - (count + 1) / 2) * 3.6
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
