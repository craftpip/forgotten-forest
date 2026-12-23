-- AnimalService (server, Phase 7): wildlife with server-side AI.
-- Rabbits/deer are prey (wander, flee players/threats); wolves hunt
-- players (chase via PathfindingService, melee bite on cooldown).
-- Animals are anchored=false part assemblies welded to a
-- HumanoidRootPart and driven by their Humanoid; each animal runs its
-- own coroutine with throttled repaths (never per-frame pathfinding).
-- Death drops a raw_meat pickup (InteractionService) and schedules a
-- population respawn. No external assets: low-poly part builds only.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local WorldGen = require(Shared:WaitForChild("Utilities"):WaitForChild("WorldGen"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local A = RunConfig.Animals
local AnimalService = {}

local animals = {} -- array of animal state tables

local function makePart(parent, shape, size, cframe, color, material, collide)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = false
	part.CanCollide = collide == true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function weldTo(root, part)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = root
end

local SPECIES = {
	rabbit = { Health = A.RabbitHealth, Speed = A.RabbitSpeed, HipHeight = 0.4 },
	deer = { Health = A.DeerHealth, Speed = A.DeerSpeed, HipHeight = 2.2 },
	wolf = { Health = A.WolfHealth, Speed = A.WolfSpeed, HipHeight = 1.1 },
}

local function buildAnimal(species, position, yaw)
	local model = Instance.new("Model")
	model.Name = species
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	local root = nil
	local function p(shape, size, offset, color, material, rot, isRoot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		local part = makePart(model, shape, size, cf, color, material, not isRoot)
		if isRoot then
			part.Name = "HumanoidRootPart"
			part.CanCollide = false
			root = part
		else
			weldTo(root, part)
		end
		return part
	end

	if species == "rabbit" then
		local fur = Color3.fromRGB(205, 200, 190)
		root = p(Enum.PartType.Ball, Vector3.new(1.4, 1.1, 1.7), Vector3.new(0, 0.8, 0), fur, Enum.Material.SmoothPlastic, nil, true)
		p(Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, 1.5, -0.9), fur, Enum.Material.SmoothPlastic)
		p(Enum.PartType.Block, Vector3.new(0.25, 1.1, 0.5), Vector3.new(-0.3, 2.3, -0.9), fur, Enum.Material.SmoothPlastic)
		p(Enum.PartType.Block, Vector3.new(0.25, 1.1, 0.5), Vector3.new(0.3, 2.3, -0.9), fur, Enum.Material.SmoothPlastic)
		p(Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 1.0, 0.9), Color3.fromRGB(240, 238, 230), Enum.Material.SmoothPlastic)
	elseif species == "deer" then
		local hide = Color3.fromRGB(150, 105, 70)
		root = p(Enum.PartType.Block, Vector3.new(1.8, 1.9, 3.6), Vector3.new(0, 2.6, 0), hide, Enum.Material.SmoothPlastic, nil, true)
		p(Enum.PartType.Block, Vector3.new(1.1, 1.8, 1.1), Vector3.new(0, 4.2, -2.0), hide, Enum.Material.SmoothPlastic, CFrame.Angles(math.rad(20), 0, 0))
		p(Enum.PartType.Block, Vector3.new(0.9, 0.9, 1.6), Vector3.new(0, 5.1, -2.8), Color3.fromRGB(135, 92, 60), Enum.Material.SmoothPlastic)
		for _, sx in ipairs({ -0.5, 0.5 }) do
			p(Enum.PartType.Cylinder, Vector3.new(1.4, 0.18, 0.18), Vector3.new(sx * 1.6, 5.9, -2.6), Color3.fromRGB(210, 195, 170), Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(sx > 0 and -50 or 50)))
		end
		for _, sx in ipairs({ -0.6, 0.6 }) do
			for _, sz in ipairs({ -1.3, 1.3 }) do
				p(Enum.PartType.Cylinder, Vector3.new(2.0, 0.35, 0.35), Vector3.new(sx, 0.9, sz), hide, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
			end
		end
	else -- wolf
		local fur = Color3.fromRGB(105, 108, 115)
		root = p(Enum.PartType.Block, Vector3.new(1.6, 1.7, 3.4), Vector3.new(0, 1.7, 0), fur, Enum.Material.SmoothPlastic, nil, true)
		p(Enum.PartType.Block, Vector3.new(1.2, 1.1, 1.3), Vector3.new(0, 2.6, -2.0), fur, Enum.Material.SmoothPlastic)
		p(Enum.PartType.Block, Vector3.new(0.7, 0.6, 1.0), Vector3.new(0, 2.3, -3.0), Color3.fromRGB(90, 92, 100), Enum.Material.SmoothPlastic)
		for _, sx in ipairs({ -0.45, 0.45 }) do
			p(Enum.PartType.Block, Vector3.new(0.3, 0.5, 0.3), Vector3.new(sx, 3.3, -1.9), fur, Enum.Material.SmoothPlastic)
		end
		for _, sx in ipairs({ -0.55, 0.55 }) do
			for _, sz in ipairs({ -1.2, 1.2 }) do
				p(Enum.PartType.Cylinder, Vector3.new(1.5, 0.32, 0.32), Vector3.new(sx, 0.7, sz), fur, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
			end
		end
		p(Enum.PartType.Cylinder, Vector3.new(1.8, 0.35, 0.35), Vector3.new(0, 2.0, 2.2), fur, Enum.Material.SmoothPlastic, CFrame.Angles(math.rad(55), 0, 0))
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = SPECIES[species].Health
	humanoid.Health = SPECIES[species].Health
	humanoid.WalkSpeed = SPECIES[species].Speed
	humanoid.HipHeight = SPECIES[species].HipHeight
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model:SetAttribute("Species", species)
	model.Parent = workspace
	return model, humanoid, root
end

local function groundPosition(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0))
	if hit then
		return hit.Position
	end
	return nil
end

local function nearestPlayer(rootPos)
	local best = nil
	local bestDistance = math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and player:GetAttribute("Downed") ~= true and root then
			local dist = (root.Position - rootPos).Magnitude
			if dist < bestDistance then
				bestDistance = dist
				best = { player = player, root = root, distance = dist }
			end
		end
	end
	return best
end

local function moveAlongPath(animal, targetPos)
	local humanoid = animal.humanoid
	local root = animal.root
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = true,
	})
	local ok, result = pcall(function()
		path:ComputeAsync(root.Position, targetPos)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		humanoid:MoveTo(targetPos)
		return
	end
	for _, waypoint in ipairs(path:GetWaypoints()) do
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(waypoint.Position)
		local started = os.clock()
		while os.clock() - started < 3 do
			if not animal.model.Parent or animal.humanoid.Health <= 0 then
				return
			end
			if (root.Position - waypoint.Position).Magnitude < 3 then
				break
			end
			task.wait(0.15)
		end
	end
end

local function onAnimalDied(animal)
	animal.dead = true
	local model = animal.model
	local meat = animal.companionOwner and 0 or (A.LootMeatBySpecies[animal.species] or 0)
	if meat > 0 then
		local dropped = workspace:FindFirstChild("DroppedItems")
		if not dropped then
			dropped = Instance.new("Folder")
			dropped.Name = "DroppedItems"
			dropped.Parent = workspace
		end
		local pos = animal.root.Position
		InteractionService.CreatePickup(dropped, "raw_meat", meat, Vector3.new(pos.X, pos.Y - 1, pos.Z), 0)
	end
	task.spawn(function()
		task.wait(1)
		if model then
			model:Destroy()
		end
		task.wait(A.RespawnSeconds)
		AnimalService.SpawnAnimal(animal.species)
	end)
	for i, entry in ipairs(animals) do
		if entry == animal then
			table.remove(animals, i)
			break
		end
	end
end

local function runAI(animal)
	local rng = animal.rng
	while animal.model.Parent and animal.humanoid.Health > 0 do
		local root = animal.root
		local humanoid = animal.humanoid
		local nearest = nearestPlayer(root.Position)
		local recentlyHurt = (os.clock() - animal.lastDamagedAt) < 5

		if animal.companionOwner then
			local ownerChar = animal.companionOwner.Character
			local ownerRoot = ownerChar and ownerChar:FindFirstChild("HumanoidRootPart")
			if ownerRoot then
				local distToOwner = (ownerRoot.Position - root.Position).Magnitude
				if animal.companionMode == "Follow" then
					if distToOwner > 60 then
						root.CFrame = CFrame.new(ownerRoot.Position + Vector3.new(3, 2, 3))
					elseif distToOwner > 8 and os.clock() >= animal.nextPathAt then
						animal.nextPathAt = os.clock() + 2
						local dest = ownerRoot.Position
						task.spawn(function()
							moveAlongPath(animal, dest)
						end)
					end
				end
				task.wait(0.3)
				continue
			else
				animal.companionOwner = nil
				animal.companionMode = nil
			end
		end

		if animal.species == "wolf" and nearest and nearest.distance <= A.WolfAggroRadius and not recentlyHurt then
			-- Hunt: keep distance; bite inside attack range on cooldown.
			local targetPos = nearest.root.Position
			local dist = nearest.distance
			if dist <= A.WolfAttackRange and os.clock() >= animal.attackReadyAt then
				animal.attackReadyAt = os.clock() + A.WolfAttackCooldownSeconds
				root.AssemblyLinearVelocity += (targetPos - root.Position).Unit * 10
				SurvivalService.ApplyDamage(nearest.player, A.WolfAttackDamage)
			elseif os.clock() >= animal.nextPathAt then
				animal.nextPathAt = os.clock() + rng:NextNumber(1.2, 2)
				task.spawn(function()
					moveAlongPath(animal, targetPos)
				end)
			end
			task.wait(0.2)
			continue
		end

		-- Prey (and wolves that were just hurt): flee, else wander home.
		local fleeing = recentlyHurt or (nearest and nearest.distance < A.PreyFleeRadius)
		if animal.species == "wolf" and nearest and nearest.distance < A.WolfAggroRadius and not recentlyHurt then
			fleeing = false -- handled by hunt branch above this tick cadence
		end
		if fleeing and nearest then
			local away = (root.Position - nearest.root.Position)
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude > 0.01 then
				away = away.Unit
			else
				away = Vector3.new(1, 0, 0)
			end
			humanoid:MoveTo(root.Position + away * 30)
			task.wait(0.5)
			continue
		end

		if os.clock() >= animal.nextPathAt then
			animal.nextPathAt = os.clock() + rng:NextNumber(3, 6)
			local wander = animal.home + Vector3.new(rng:NextNumber(-30, 30), 0, rng:NextNumber(-30, 30))
			task.spawn(function()
				moveAlongPath(animal, wander)
			end)
		end
		task.wait(0.25)
	end
end

local function spawnAnimalAtInternal(species, position)
	local generated = workspace:FindFirstChild("GeneratedWorld")
	if not generated then
		return nil
	end
	local worldSeed = generated:GetAttribute("WorldSeed") or 1
	local spawnCounter = generated:GetAttribute("AnimalSpawnCounter") or 0
	spawnCounter += 1
	generated:SetAttribute("AnimalSpawnCounter", spawnCounter)
	local stream = WorldGen.Stream.Encounters
	local rng = Random.new(WorldGen.chunkStreamSeed(worldSeed, spawnCounter * 7 % 97, spawnCounter * 13 % 89, stream))

	local model, humanoid, root = buildAnimal(species, position, rng:NextNumber(0, math.pi * 2))
	local animal = {
		species = species,
		model = model,
		humanoid = humanoid,
		root = root,
		home = root.Position,
		rng = rng,
		lastDamagedAt = -100,
		companionOwner = nil,
		companionMode = nil,
		nextPathAt = 0,
		attackReadyAt = 0,
		dead = false,
	}
	table.insert(animals, animal)

	humanoid.HealthChanged:Connect(function(newHealth)
		if newHealth < humanoid.MaxHealth then
			animal.lastDamagedAt = os.clock()
		end
		if newHealth <= 0 and not animal.dead then
			onAnimalDied(animal)
		end
	end)
	if species == "rabbit" then
		local tamePrompt = Instance.new("ProximityPrompt")
		tamePrompt.Name = "TamePrompt"
		tamePrompt.ActionText = "Tame (Berry)"
		tamePrompt.ObjectText = "Rabbit"
		tamePrompt.MaxActivationDistance = 10
		tamePrompt.HoldDuration = 0.5
		tamePrompt.RequiresLineOfSight = false
		tamePrompt.Parent = root
		tamePrompt.Triggered:Connect(function(player)
			AnimalService.AttemptTame(player, animal)
		end)
		animal.tamePrompt = tamePrompt
	end
	task.spawn(function()
		runAI(animal)
	end)
	return animal
end

-- Spawn at an explicit position (quest guards, companions). Position
-- should already include any height offset above ground.
function AnimalService.SpawnAnimalAt(species, position)
	return spawnAnimalAtInternal(species, position)
end

function AnimalService.SpawnAnimal(species)
	local rng = Random.new()
	for _ = 1, 40 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(A.SpawnMinDistance, A.SpawnMaxDistance)
		local ground = groundPosition(math.cos(angle) * dist, math.sin(angle) * dist)
		if ground then
			return spawnAnimalAtInternal(species, ground + Vector3.new(0, 3, 0))
		end
	end
	return nil
end

local function companionCount(player)
	local count = 0
	for _, entry in ipairs(animals) do
		if entry.companionOwner == player then
			count += 1
		end
	end
	return count
end

function AnimalService.AttemptTame(player, animal)
	if not animal or animal.companionOwner or animal.species ~= "rabbit" then
		return false
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local rt = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or player:GetAttribute("Downed") == true or not rt then
		return false
	end
	if (rt.Position - animal.root.Position).Magnitude > 10 then
		return false
	end
	local limit = player:GetAttribute("ClassId") == "Beastmaster" and 2 or 1
	if companionCount(player) >= limit then
		return false
	end
	if InventoryService.CountItem(player, "berry") < 1 then
		return false
	end
	if InventoryService.RemoveItemById(player, "berry", 1) < 1 then
		return false
	end
	animal.companionOwner = player
	animal.companionMode = "Follow"
	animal.model:SetAttribute("Companion", true)
	animal.model:SetAttribute("CompanionOwner", player.Name)
	if animal.tamePrompt then
		animal.tamePrompt.Enabled = false
	end
	local toggle = Instance.new("ProximityPrompt")
	toggle.Name = "CompanionTogglePrompt"
	toggle.ActionText = "Stay / Follow"
	toggle.ObjectText = "Rabbit Companion"
	toggle.MaxActivationDistance = 10
	toggle.HoldDuration = 0.3
	toggle.RequiresLineOfSight = false
	toggle.Parent = animal.root
	toggle.Triggered:Connect(function(p2)
		local c = p2.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - animal.root.Position).Magnitude <= 10 then
			animal.companionMode = animal.companionMode == "Follow" and "Stay" or "Follow"
			animal.model:SetAttribute("CompanionMode", animal.companionMode)
		end
	end)
	return true
end

function AnimalService.Init()
	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		for _ = 1, A.RabbitCount do
			AnimalService.SpawnAnimal("rabbit")
		end
		for _ = 1, A.DeerCount do
			AnimalService.SpawnAnimal("deer")
		end
		for _ = 1, A.WolfCount do
			AnimalService.SpawnAnimal("wolf")
		end
		generated:SetAttribute("AnimalCount", #animals)
		print(string.format("[ForgottenForest] AnimalService ready (%d animals)", #animals))
	end)
end

-- Snapshot for CombatService target selection.
function AnimalService.GetAliveAnimals()
	local result = {}
	for _, animal in ipairs(animals) do
		if animal.model.Parent and animal.humanoid.Health > 0 then
			table.insert(result, {
				Model = animal.model,
				Humanoid = animal.humanoid,
				Root = animal.root,
				Species = animal.species,
			})
		end
	end
	return result
end

return AnimalService
