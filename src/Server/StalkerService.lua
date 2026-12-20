-- StalkerService (server, Phase 8): the Hollow Stalker.
-- An original night creature (no reference-game assets/designs): tall,
-- pale-masked, part-built. It spawns at nightfall and despawns at dawn.
-- Perception is server-side and never omniscient: each tick it scores
-- every player with PerceptionMath from distance + line-of-sight
-- raycast + the movement-noise published by the Phase 1 adapter
-- (crouch 0.25 / walk 1 / sprint 2 / dash 3), and hears noise events
-- within noise-scaled radius. States follow plan §8.2:
-- Dormant -> Roaming -> Observing -> Investigating -> Stalking ->
-- Pursuing -> Attacking -> Searching/Repelled. Lit campfire light
-- repels it: it will not chase a protected player past the fire's
-- radius. It cannot be killed by weapons (CombatService targets only
-- animals; this Humanoid's health is effectively infinite) — escape,
-- stealth, and firelight are the defenses.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local PerceptionMath = require(Shared:WaitForChild("Utilities"):WaitForChild("PerceptionMath"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local CampfireService = require(script.Parent:WaitForChild("CampfireService"))

local H = RunConfig.Horror
local StalkerService = {}

local creature = nil -- {model, humanoid, root, state, ...}
local lastNoiseAt = {} -- [Player] = os.clock()

local SPEEDS = {
	Roaming = H.SpeedRoam,
	Observing = H.SpeedObserve,
	Investigating = H.SpeedInvestigate,
	Stalking = H.SpeedStalk,
	Pursuing = H.SpeedPursue,
	Repelled = H.SpeedInvestigate,
	Searching = H.SpeedObserve,
}

local function makePart(parent, shape, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = false
	part.CanCollide = false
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

local function buildStalker(position, yaw)
	local model = Instance.new("Model")
	model.Name = "HollowStalker"
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	local dark = Color3.fromRGB(18, 16, 22)
	local root = nil
	local function p(shape, size, offset, color, material, rot, isRoot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		local part = makePart(model, shape, size, cf, color, material)
		if isRoot then
			part.Name = "HumanoidRootPart"
			root = part
		else
			weldTo(root, part)
		end
		return part
	end
	-- Legs, elongated torso (root), long arms, pale mask head + eyes.
	for _, sx in ipairs({ -0.5, 0.5 }) do
		p(Enum.PartType.Cylinder, Vector3.new(4.4, 0.5, 0.5), Vector3.new(sx, 2.2, 0), dark, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
	end
	root = p(Enum.PartType.Block, Vector3.new(1.7, 4.2, 1.0), Vector3.new(0, 6.2, 0), dark, Enum.Material.SmoothPlastic, nil, true)
	for _, sx in ipairs({ -1.25, 1.25 }) do
		p(Enum.PartType.Cylinder, Vector3.new(4.6, 0.38, 0.38), Vector3.new(sx, 5.6, 0.1), dark, Enum.Material.SmoothPlastic, CFrame.Angles(math.rad(8), 0, math.rad(sx > 0 and -8 or 8)))
	end
	p(Enum.PartType.Ball, Vector3.new(1.5, 1.9, 1.4), Vector3.new(0, 9.2, 0), Color3.fromRGB(205, 200, 185), Enum.Material.SmoothPlastic)
	for _, sx in ipairs({ -0.35, 0.35 }) do
		p(Enum.PartType.Ball, Vector3.new(0.28, 0.42, 0.15), Vector3.new(sx, 9.4, -0.68), Color3.fromRGB(5, 5, 8), Enum.Material.SmoothPlastic)
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = 1000000
	humanoid.Health = 1000000
	humanoid.WalkSpeed = H.SpeedRoam
	humanoid.HipHeight = 4
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.BreakJointsOnDeath = false
	humanoid.Parent = model
	model:SetAttribute("Species", "HollowStalker")
	model.Parent = workspace
	return model, humanoid, root
end

local function moveAlongPath(targetPos)
	if not creature then
		return
	end
	local humanoid = creature.humanoid
	local root = creature.root
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 9,
		AgentCanJump = true,
	})
	local ok = pcall(function()
		path:ComputeAsync(root.Position, targetPos)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		humanoid:MoveTo(targetPos)
		return
	end
	for _, waypoint in ipairs(path:GetWaypoints()) do
		if not creature or not creature.model.Parent then
			return
		end
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(waypoint.Position)
		local started = os.clock()
		while os.clock() - started < 3 do
			if not creature or not creature.model.Parent then
				return
			end
			if (root.Position - waypoint.Position).Magnitude < 3.5 then
				break
			end
			task.wait(0.15)
		end
	end
end

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0))
	return hit and hit.Position or nil
end

local function spawnStalker()
	local rng = Random.new()
	local position = nil
	for _ = 1, 20 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(H.StalkerSpawnMinDistance, H.StalkerSpawnMaxDistance)
		local ground = groundAt(math.cos(angle) * dist, math.sin(angle) * dist)
		if ground then
			position = ground + Vector3.new(0, 2, 0)
			break
		end
	end
	if not position then
		return
	end
	local model, humanoid, root = buildStalker(position, rng:NextNumber(0, math.pi * 2))
	creature = {
		model = model,
		humanoid = humanoid,
		root = root,
		state = "Roaming",
		target = nil,
		lastKnown = nil,
		nextPathAt = 0,
		attackReadyAt = 0,
		searchStartedAt = 0,
	}
	print("[ForgottenForest] The Hollow Stalker stirs...")
end

local function despawnStalker()
	if creature then
		creature.model:Destroy()
		creature = nil
	end
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("StalkerProximity", 0)
	end
	print("[ForgottenForest] The Hollow Stalker is gone with the night.")
end

local function hasLOS(fromPos, toPos, excludeList)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excludeList
	local direction = toPos - fromPos
	local hit = workspace:Raycast(fromPos, direction, params)
	return not hit or hit.Distance >= direction.Magnitude - 2
end

local function perceptionTick()
	if not creature then
		return
	end
	local root = creature.root
	local exclude = { creature.model }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end

	local best = nil
	local bestScore = 0
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local proot = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and proot and humanoid.Health > 0 and player:GetAttribute("Downed") ~= true then
			local distance = (proot.Position - root.Position).Magnitude
			local noise = Validate.number(player:GetAttribute("MovementNoise"), 0, 10) or 1
			local los = hasLOS(root.Position + Vector3.new(0, 6, 0), proot.Position + Vector3.new(0, 2, 0), exclude)
			local score = PerceptionMath.detectionScore({
				Distance = distance,
				MaxDistance = H.ObserveRadius,
				HasLineOfSight = los,
				Noise = noise,
				HearingRadius = PerceptionMath.hearingRadius(noise, H.HearingBaseRadius),
			})
			player:SetAttribute("StalkerProximity", score)
			-- Noise events: sprint/dash players are heard within radius.
			local moveState = player:GetAttribute("MovementState")
			if (moveState == "sprint" or moveState == "dash")
				and (os.clock() - (lastNoiseAt[player] or 0)) > 0.6 then
				lastNoiseAt[player] = os.clock()
				local hearing = PerceptionMath.hearingRadius(noise, H.HearingBaseRadius)
				if distance <= hearing and creature.state ~= "Pursuing" then
					creature.state = "Investigating"
					creature.lastKnown = proot.Position
					creature.target = creature.target or player
				end
			end
			if score > bestScore then
				bestScore = score
				best = player
			end
		else
			player:SetAttribute("StalkerProximity", 0)
		end
	end

	-- Campfire repulsion: a protected target breaks pursuit.
	local targetProtected = false
	if best then
		local bestChar = best.Character
		local bestRoot = bestChar and bestChar:FindFirstChild("HumanoidRootPart")
		if bestRoot then
			targetProtected = CampfireService.IsProtected(bestRoot.Position)
		end
	end

	local previous = creature.state
	if targetProtected and (creature.state == "Pursuing" or creature.state == "Stalking") then
		creature.state = "Repelled"
		creature.nextPathAt = 0
	elseif bestScore >= H.DetectionPursue then
		creature.state = "Pursuing"
		creature.target = best
		creature.lastKnown = best.Character.HumanoidRootPart.Position
	elseif bestScore >= H.DetectionStalk then
		creature.state = "Stalking"
		creature.target = best
	elseif bestScore >= H.DetectionObserve then
		creature.state = "Observing"
		creature.target = best
	elseif bestScore >= H.DetectionInvestigate then
		creature.state = "Investigating"
		creature.target = best
		creature.lastKnown = best.Character.HumanoidRootPart.Position
	elseif creature.state ~= "Investigating" and creature.state ~= "Searching" then
		creature.state = "Roaming"
		creature.target = nil
	end

	local speed = SPEEDS[creature.state] or H.SpeedRoam
	if creature.humanoid.WalkSpeed ~= speed then
		creature.humanoid.WalkSpeed = speed
	end
	if creature.state ~= previous then
		creature.nextPathAt = 0
	end
end


-- Live campfire protection radius from the pit's replicated attribute.
local function campfireRadius()
	local generated = workspace:FindFirstChild("GeneratedWorld")
	local pit = generated and generated.Campsite and generated.Campsite:FindFirstChild("CampfirePit")
	return (pit and pit:GetAttribute("ProtectionRadius")) or 30
end

local function movementTick()
	if not creature then
		return
	end
	local root = creature.root
	local now = os.clock()
	if now < creature.nextPathAt then
		return
	end

	local target = creature.target
	local targetRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")

	if creature.state == "Pursuing" or creature.state == "Stalking" then
		if not targetRoot then
			creature.state = "Searching"
			creature.searchStartedAt = now
			return
		end
		local dist = (targetRoot.Position - root.Position).Magnitude
		if creature.state == "Pursuing" and dist <= H.AttackRange and now >= creature.attackReadyAt then
			creature.attackReadyAt = now + H.AttackCooldownSeconds
			SurvivalService.ApplyDamage(target, H.AttackDamage)
			local away = (targetRoot.Position - root.Position)
			if away.Magnitude > 0.01 then
				targetRoot.AssemblyLinearVelocity += away.Unit * 10
			end
		end
		creature.nextPathAt = now + 1.2
		local dest = targetRoot.Position
		task.spawn(function()
			moveAlongPath(dest)
		end)
	elseif creature.state == "Observing" and targetRoot then
		local away = (root.Position - targetRoot.Position)
		away = Vector3.new(away.X, 0, away.Z)
		local spot = targetRoot.Position + (away.Magnitude > 0.01 and away.Unit * 32 or Vector3.new(32, 0, 0))
		creature.nextPathAt = now + 2
		task.spawn(function()
			moveAlongPath(spot)
		end)
	elseif creature.state == "Investigating" and creature.lastKnown then
		if (root.Position - creature.lastKnown).Magnitude < 6 then
			creature.state = "Searching"
			creature.searchStartedAt = now
			return
		end
		creature.nextPathAt = now + 1.5
		local dest = creature.lastKnown
		task.spawn(function()
			moveAlongPath(dest)
		end)
	elseif creature.state == "Searching" then
		if now - creature.searchStartedAt > 4 then
			creature.state = "Roaming"
			creature.lastKnown = nil
			creature.target = nil
			creature.nextPathAt = 0
		end
	elseif creature.state == "Repelled" then
		local pitPos = CampfireService.GetPitPosition()
		if pitPos then
			local away = (root.Position - pitPos)
			away = Vector3.new(away.X, 0, away.Z)
			local spot = pitPos + (away.Magnitude > 0.01 and away.Unit or Vector3.new(1, 0, 0)) * (campfireRadius() + 18)
			creature.nextPathAt = now + 2
			task.spawn(function()
				moveAlongPath(spot)
			end)
		else
			creature.state = "Roaming"
		end
	else -- Roaming
		local rng = Random.new()
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(60, 220)
		local dest = groundAt(math.cos(angle) * dist, math.sin(angle) * dist)
		creature.nextPathAt = now + rng:NextNumber(4, 7)
		if dest then
			task.spawn(function()
				moveAlongPath(dest)
			end)
		end
	end
end

function StalkerService.Init()
	Players.PlayerRemoving:Connect(function(player)
		lastNoiseAt[player] = nil
	end)

	task.spawn(function()
		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		local lastPhase = nil
		while true do
			task.wait(0.5)
			local phase = runFolder:GetAttribute("State")
			if phase ~= lastPhase then
				if phase == "Nighttime" and not creature then
					spawnStalker()
				elseif (phase == "Dawn" or phase == "Daytime") and creature then
					despawnStalker()
				end
				lastPhase = phase
			end
			if creature then
				perceptionTick()
				movementTick()
			end
		end
	end)
end

function StalkerService.GetState()
	return creature and creature.state or "Dormant"
end

function StalkerService.IsActive()
	return creature ~= nil
end

return StalkerService
