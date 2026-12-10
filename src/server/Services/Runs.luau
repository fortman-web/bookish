--!strict
-- The wall-breaking run: walls, bosses, checkpoint rooms, warps and portals.
--
-- Walls are per player: each client draws only its own walls (locally) and
-- the server keeps the truth here. Damage is computed only on the server
-- from the player's real position, Aura and stats; the client never reports
-- hits. Walking past an unbroken wall (noclip, teleport exploits) puts the
-- player back in front of it.
--
-- A run starts at the hub (wall 0) or at any checkpoint room already
-- reached. Stepping on a room's reward platform pays its Wins once and ends
-- the run (back to the hub), which is the farming loop of the genre.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config")) :: any
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Signal = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Signal"))
local Server = ServerScriptService:WaitForChild("Server")
local GameData = require(Server.Services.GameData)
local Notify = require(Server.Services.Notify)

local Balance = Config.Balance
local T = Net.T

local Runs = {}
Runs.BossDefeated = Signal.new() -- (player, world, wall)
Runs.RoomClaimed = Signal.new() -- (player, world, wall, wins)

type BossFight = {
	wall: number,
	hp: number,
	maxHp: number,
	endsAt: number,
	nextSlam: number,
	noHit: boolean,
	id: number,
}

type Run = {
	world: number,
	start: number, -- checkpoint the run started from (walls <= start count as broken)
	broken: number, -- last broken wall in this run
	hp: number, -- remaining HP of wall broken + 1
	attackTimer: number,
	boss: BossFight?,
	lastWarn: number,
}

local runs: { [Player]: Run } = {}
local fightCounter = 0

local runPush: Net.Push? = nil
local hitPush: Net.Push? = nil
local bossPush: Net.Push? = nil

local TICK = 0.1
local SKIP_TOLERANCE = 1.5

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- StreamingEnabled is on: before a long jump, ask for the destination to
-- stream in for this player (yields up to 2 s, best effort). Call it BEFORE
-- changing run state (or the Heartbeat anti-skip may move them mid-wait) and
-- never from the Heartbeat step. Without it, the place's
-- PauseOutsideLoadedArea mode still holds the player until the area loads.
local function preload(player: Player, position: Vector3)
	pcall(player.RequestStreamAroundAsync, player, position, 2)
end

local function teleport(player: Player, position: Vector3)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, 1)))
	end
end

local function sendRun(player: Player)
	local run = runs[player]
	if run and runPush then
		local nextWall = run.broken + 1
		local maxHp = if nextWall <= Balance.WallsPerWorld then Formula.WallHP(run.world, nextWall) else 0
		runPush:Fire(player, {
			world = run.world,
			start = run.start,
			broken = run.broken,
			hp = run.hp,
			maxHp = maxHp,
		})
	end
end

local function newRun(player: Player, world: number, start: number)
	local nextWall = start + 1
	runs[player] = {
		world = world,
		start = start,
		broken = start,
		hp = if nextWall <= Balance.WallsPerWorld then Formula.WallHP(world, nextWall) else 0,
		attackTimer = 0,
		boss = nil,
		lastWarn = 0,
	}
	player:SetAttribute("RunStart", start)
	sendRun(player)
end

local function endBoss(player: Player, run: Run, result: string, extra: { [string]: any }?)
	local fight = run.boss
	if not fight then
		return
	end
	run.boss = nil
	if bossPush then
		bossPush:Fire(player, "end", { wall = fight.wall, result = result, extra = extra })
	end
end

-- Starts a run at the hub (checkpoint 0) or at a reached checkpoint room.
function Runs.Start(player: Player, world: number, checkpoint: number): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	if world < 1 or world > data.MaxWorld then
		return Net.fail("WorldLocked")
	end
	if checkpoint % Balance.RoomEvery ~= 0 or checkpoint < 0 or checkpoint > (data.MaxWall[world] or 0) or checkpoint >= Balance.WallsPerWorld then
		return Net.fail("CheckpointLocked")
	end
	preload(player, Formula.CheckpointPosition(world, checkpoint))
	if not player.Parent then
		return Net.fail("NotReady")
	end
	local run = runs[player]
	if run then
		endBoss(player, run, "left")
	end
	if data.World ~= world then
		data.World = world
		GameData.Changed(player, true)
	end
	newRun(player, world, checkpoint)
	teleport(player, Formula.CheckpointPosition(world, checkpoint))
	return Net.ok({ world = world, checkpoint = checkpoint })
end

-- Back to the hub spawn of a world (unlocked worlds only).
function Runs.Travel(player: Player, world: number): Net.Result
	local data = GameData.Get(player)
	if not data then
		return Net.fail("NotReady")
	end
	if world < 1 or world > data.MaxWorld then
		return Net.fail("WorldLocked")
	end
	preload(player, Formula.SpawnPosition(world))
	if not player.Parent then
		return Net.fail("NotReady")
	end
	local run = runs[player]
	if run then
		endBoss(player, run, "left")
	end
	data.World = world
	GameData.Changed(player, true)
	newRun(player, world, 0)
	teleport(player, Formula.SpawnPosition(world))
	return Net.ok({ world = world })
end

function Runs.Get(player: Player): Run?
	return runs[player]
end

---------------------------------------------------------------------------
-- Breaking walls
---------------------------------------------------------------------------

local function breakWall(player: Player, data: { [string]: any }, run: Run, wall: number)
	run.broken = wall
	local nextWall = wall + 1
	run.hp = if nextWall <= Balance.WallsPerWorld then Formula.WallHP(run.world, nextWall) else 0
	if wall > (data.MaxWall[run.world] or 0) then
		data.MaxWall[run.world] = wall
		player:SetAttribute("MaxWall", wall)
		GameData.Changed(player)
	end
	sendRun(player)
end

local function grantBossLoot(player: Player, data: { [string]: any }, run: Run, fight: BossFight): { [string]: any }
	local stats = GameData.Stats(player)
	local wins = Formula.BossKillWins(run.world, fight.wall) * (if stats then stats.wins else 1)
	GameData.AddWins(player, data, wins)
	data.BossKills += 1
	local loot: { [string]: any } = { wins = wins }

	local bossIndex = Formula.BossIndex(fight.wall)
	local artifact = Config.Artifacts.ByBoss[`{run.world}:{bossIndex}`]
	if artifact and Random.new():NextNumber() < artifact.dropChance then
		data.Artifacts[artifact.id] = (data.Artifacts[artifact.id] or 0) + 1
		if #data.EquippedArtifacts < Config.Artifacts.EquipSlots and not table.find(data.EquippedArtifacts, artifact.id) then
			table.insert(data.EquippedArtifacts, artifact.id)
		end
		loot.artifact = artifact.id
		Notify.Send(player, `Artifact drop: {artifact.name}!`, "rare", { artifact = artifact.id })
		if artifact.rarity == "Mythical" or artifact.rarity == "Secret" then
			Notify.Announce(`{player.DisplayName} found the {artifact.rarity} Artifact {artifact.name}!`, Color3.fromRGB(255, 80, 120))
		end
	end

	-- No-hit kill of the world's final boss: that world's Trail.
	if fight.wall == Balance.WallsPerWorld and fight.noHit then
		for _, trail in Balance.Trails do
			if trail.world == run.world and not data.Trails[trail.id] then
				data.Trails[trail.id] = true
				if data.Trail == "" then
					data.Trail = trail.id
				end
				loot.trail = trail.id
				Notify.Send(player, `Flawless! You earned the {trail.name}!`, "rare", { trail = trail.id })
				Notify.Announce(`{player.DisplayName} beat {Config.Worlds[run.world].name}'s final boss without a scratch!`, Color3.fromRGB(255, 220, 90))
			end
		end
	end
	GameData.Changed(player, true)
	return loot
end

local function startBoss(player: Player, run: Run, wall: number)
	fightCounter += 1
	local hp = Formula.WallHP(run.world, wall)
	local now = os.clock()
	local fight: BossFight = {
		wall = wall,
		hp = hp,
		maxHp = hp,
		endsAt = now + Balance.BossTimeLimit,
		nextSlam = now + 2,
		noHit = true,
		id = fightCounter,
	}
	run.boss = fight
	run.hp = hp
	local bossIndex = Formula.BossIndex(wall)
	local names = Config.Worlds[run.world].bossName
	if bossPush then
		bossPush:Fire(player, "start", {
			wall = wall,
			name = names[bossIndex] or "Boss",
			maxHp = hp,
			timeLimit = Balance.BossTimeLimit,
			world = run.world,
		})
	end
end

local function failBoss(player: Player, run: Run, reason: string)
	local fight = run.boss
	if not fight then
		return
	end
	endBoss(player, run, "fail", { reason = reason })
	run.hp = Formula.WallHP(run.world, fight.wall)
	sendRun(player)
	if reason == "time" then
		Notify.Send(player, "The boss was too strong! Gain more Aura and try again.", "bad")
		local back = Formula.WorldOrigin(run.world) + Vector3.new(0, 4, Formula.WallZ(fight.wall) - Formula.BossArenaLength - 10)
		teleport(player, back)
	end
end

local function slam(player: Player, run: Run, fight: BossFight)
	local root = rootOf(player)
	if not root then
		return
	end
	local target = Vector3.new(root.Position.X, Formula.FloorY, root.Position.Z)
	local delay = Formula.BossTelegraph(fight.wall)
	if bossPush then
		bossPush:Fire(player, "slam", { position = target, radius = Balance.BossSlamRadius, delay = delay })
	end
	task.delay(delay, function()
		local current = runs[player]
		if not current or current.boss ~= fight then
			return
		end
		local r = rootOf(player)
		local humanoid = humanoidOf(player)
		if not r or not humanoid or humanoid.Health <= 0 then
			return
		end
		local dx, dz = r.Position.X - target.X, r.Position.Z - target.Z
		if dx * dx + dz * dz <= Balance.BossSlamRadius * Balance.BossSlamRadius then
			fight.noHit = false
			humanoid:TakeDamage(Balance.BossSlamDamage)
			if bossPush then
				bossPush:Fire(player, "hit", { noHit = false })
			end
		end
	end)
end

local function attack(player: Player, data: { [string]: any }, run: Run, stats: Formula.Stats, wall: number)
	local fight = run.boss
	local damage = data.Aura * (if fight then stats.bossDamage else stats.damage)
	if damage <= 0 then
		local now = os.clock()
		if now - run.lastWarn > 6 then
			run.lastWarn = now
			Notify.Send(player, "You have no Aura! Click (or train at a dummy) to power up.", "bad")
		end
		return
	end
	run.hp -= damage
	if fight then
		fight.hp = run.hp
		if hitPush then
			hitPush:Fire(player, wall, math.max(0, run.hp / fight.maxHp), damage)
		end
		if run.hp <= 0 then
			local loot = grantBossLoot(player, data, run, fight)
			endBoss(player, run, "win", loot)
			breakWall(player, data, run, wall)
			Runs.BossDefeated:Fire(player, run.world, wall)
		end
		return
	end
	local maxHp = Formula.WallHP(run.world, wall)
	if hitPush then
		hitPush:Fire(player, wall, math.max(0, run.hp / maxHp), damage)
	end
	if run.hp <= 0 then
		breakWall(player, data, run, wall)
	end
end

local function step(player: Player, run: Run, dt: number)
	local data = GameData.Get(player)
	local stats = GameData.Stats(player)
	local root = rootOf(player)
	if not data or not stats or not root then
		return
	end
	local origin = Formula.WorldOrigin(run.world)
	local localPos = root.Position - origin
	-- Only inside this world's lane strip.
	if math.abs(localPos.X) > Formula.LaneWidth / 2 + 30 then
		return
	end

	local nextWall = run.broken + 1
	if nextWall > Balance.WallsPerWorld then
		return
	end
	local wallZ = Formula.WallZ(nextWall)

	-- Anti-skip: nobody is past an unbroken wall.
	if localPos.Z > wallZ + SKIP_TOLERANCE then
		teleport(player, origin + Vector3.new(math.clamp(localPos.X, -14, 14), 4, wallZ - 8))
		return
	end

	local isBoss = Formula.IsBoss(nextWall)
	local distance = wallZ - localPos.Z
	if isBoss then
		local fight = run.boss
		if not fight and distance <= Formula.BossArenaLength + 4 then
			startBoss(player, run, nextWall)
			fight = run.boss
		end
		if fight then
			local now = os.clock()
			if now >= fight.endsAt then
				failBoss(player, run, "time")
				return
			end
			if now >= fight.nextSlam then
				fight.nextSlam = now + Balance.BossAttackInterval
				slam(player, run, fight)
			end
		end
	end

	local range = if isBoss then Balance.AttackRange + 10 else Balance.AttackRange
	if distance <= range and distance >= -SKIP_TOLERANCE then
		run.attackTimer += dt
		local interval = stats.attackInterval
		while run.attackTimer >= interval do
			run.attackTimer -= interval
			attack(player, data, run, stats, nextWall)
			if run.broken >= nextWall then
				run.attackTimer = 0
				break
			end
		end
	else
		-- Arrive ready to swing.
		run.attackTimer = stats.attackInterval
	end
end

---------------------------------------------------------------------------
-- Rooms and portals (touch)
---------------------------------------------------------------------------

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	return if model then Players:GetPlayerFromCharacter(model) else nil
end

local function claimRoom(player: Player, world: number, wall: number)
	local data = GameData.Get(player)
	local run = runs[player]
	local stats = GameData.Stats(player)
	if not data or not run or not stats then
		return
	end
	if run.world ~= world or wall <= run.start or wall > run.broken then
		return
	end
	local wins = Formula.RoomWins(world, wall) * stats.wins
	GameData.AddWins(player, data, wins)
	GameData.Changed(player, true)
	Notify.Send(player, `+{Format.Number(wins)} Wins!`, "good", { wins = wins, room = wall })
	Runs.RoomClaimed:Fire(player, world, wall, wins)
	-- End of the run: back to the start line of this world.
	newRun(player, world, 0)
	teleport(player, Formula.CheckpointPosition(world, 0))
end

local function usePortal(player: Player, fromWorld: number)
	local data = GameData.Get(player)
	if not data then
		return
	end
	local target = fromWorld + 1
	if not Config.Worlds[target] then
		Notify.Send(player, "More worlds coming soon!", "info")
		return
	end
	if (data.MaxWall[fromWorld] or 0) < Balance.WallsPerWorld then
		Notify.Send(player, `Break all {Balance.WallsPerWorld} walls to open this portal.`, "bad")
		return
	end
	if data.MaxWorld < target then
		data.MaxWorld = target
		data.MaxWall[target] = data.MaxWall[target] or 0
		Notify.Send(player, `World unlocked: {Config.Worlds[target].name}!`, "rare")
		Notify.Announce(`{player.DisplayName} reached {Config.Worlds[target].name}!`, Config.Worlds[target].accentColor)
	end
	Runs.Travel(player, target)
end

local function hookTouch(tag: string, onTouch: (Player, BasePart) -> ())
	local debounce: { [Player]: number } = {}
	local function connect(part: Instance)
		if part:IsA("BasePart") then
			part.Touched:Connect(function(hit: BasePart)
				local player = playerFromHit(hit)
				if not player then
					return
				end
				local now = os.clock()
				if (debounce[player] or 0) > now then
					return
				end
				debounce[player] = now + 0.75
				onTouch(player, part)
			end)
		end
	end
	for _, part in CollectionService:GetTagged(tag) do
		connect(part)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(connect)
	Players.PlayerRemoving:Connect(function(player: Player)
		debounce[player] = nil
	end)
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------

function Runs.Init()
	runPush = Net.Push("RunState")
	hitPush = Net.Push("WallHit")
	bossPush = Net.Push("Boss")

	Net.Handle("StartRun", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.integer(1, #Config.Worlds), T.integer(0, Balance.WallsPerWorld) },
		handler = Runs.Start,
	})
	Net.Handle("Travel", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.integer(1, #Config.Worlds) },
		handler = Runs.Travel,
	})

	hookTouch("RoomPlatform", function(player: Player, part: BasePart)
		local world = part:GetAttribute("World")
		local wall = part:GetAttribute("Wall")
		if type(world) == "number" and type(wall) == "number" then
			claimRoom(player, world, wall)
		end
	end)
	hookTouch("WorldPortal", function(player: Player, part: BasePart)
		local world = part:GetAttribute("World")
		if type(world) == "number" then
			usePortal(player, world)
		end
	end)
	hookTouch("WarpPad", function(player: Player, part: BasePart)
		local world = part:GetAttribute("World")
		local data = GameData.Get(player)
		if type(world) == "number" and data then
			local best = ((data.MaxWall[world] or 0) // Balance.RoomEvery) * Balance.RoomEvery
			best = math.min(best, Balance.WallsPerWorld - Balance.RoomEvery)
			Runs.Start(player, world, best)
		end
	end)

	local function onCharacter(player: Player, character: Model)
		local data = GameData.Get(player)
		local world = if data then data.World else 1
		local run = runs[player]
		if run then
			endBoss(player, run, "fail", { reason = "died" })
		end
		newRun(player, world, 0)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and player.Character == character then
			preload(player, Formula.SpawnPosition(world))
			if player.Character == character then
				teleport(player, Formula.SpawnPosition(world))
			end
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Died:Connect(function()
				local current = runs[player]
				if current and current.boss then
					Notify.Send(player, "You were defeated! Dodge the red circles.", "bad")
					endBoss(player, current, "fail", { reason = "died" })
				end
			end)
		end
	end

	GameData.Ready:Connect(function(player: Player)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
		player.CharacterAdded:Connect(function(character: Model)
			onCharacter(player, character)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		runs[player] = nil
	end)

	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < TICK then
			return
		end
		local stepDt = accumulator
		accumulator = 0
		for player, run in runs do
			local ok, err = pcall(step, player, run, stepDt)
			if not ok then
				warn(`[Runs] step failed for {player.Name}: {err}`)
			end
		end
	end)
end

return Runs
