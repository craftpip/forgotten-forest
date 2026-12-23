-- RaidService (server, Phase 13): night camp raids.
-- On qualifying nights the director warns at sunset, then spawns
-- bandit raiders at nightfall. Raiders hunt the nearest player;
-- failing that they attack camp structures (BuildingService health)
-- and the campfire area. They burn away at dawn. Player damage routes
-- through SurvivalService (downed flow applies). Loot: a stick drop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local BuildingService = require(script.Parent:WaitForChild("BuildingService"))
local CampfireService = require(script.Parent:WaitForChild("CampfireService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local R = RunConfig.Raids
local RaidService = {}

local raiders = {} -- {model, humanoid, root, attackReadyAt, dead}
local raidTonight = false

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

local function buildRaider(position, yaw)
	local model = Instance.new("Model")
	model.Name = "Raider"
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	local cloth = Color3.fromRGB(120, 45, 40)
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
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = part
			weld.Parent = root
		end
		return part
	end
	for _, sx in ipairs({ -0.45, 0.45 }) do
		p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.45, 0.45), Vector3.new(sx, 1.1, 0), Color3.fromRGB(60, 50, 70), Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
	end
	root = p(Enum.PartType.Block, Vector3.new(1.8, 2.6, 1.0), Vector3.new(0, 3.4, 0), cloth, Enum.Material.SmoothPlastic, nil, true)
	p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.4, 0.4), Vector3.new(1.25, 3.6, 0), cloth, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
	p(Enum.PartType.Ball, Vector3.new(1.3, 1.4, 1.3), Vector3.new(0, 5.4, 0), Color3.fromRGB(205, 180, 155), Enum.Material.SmoothPlastic)
	p(Enum.PartType.Block, Vector3.new(1.35, 0.6, 1.35), Vector3.new(0, 6.0, 0.05), Color3.fromRGB(110, 35, 30), Enum.Material.SmoothPlastic)
	-- Club in the right hand.
	p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.35, 0.35), Vector3.new(1.5, 2.6, -0.4), Color3.fromRGB(96, 68, 40), Enum.Material.Wood, CFrame.Angles(math.rad(20), 0, math.rad(90)))

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = R.RaiderHealth
	humanoid.Health = R.RaiderHealth
	humanoid.WalkSpeed = R.RaiderSpeed
	humanoid.HipHeight = 2
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	model:SetAttribute("Species", "Raider")
	model.Parent = workspace
	return model, humanoid, root
end

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0))
	return hit and hit.Position or nil
end

local function nearestPlayer(pos)
	local best, bestDist = nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local rt = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and player:GetAttribute("Downed") ~= true and rt then
			local dist = (rt.Position - pos).Magnitude
			if dist < bestDist then
				bestDist = dist
				best = { player = player, root = rt, distance = dist }
			end
		end
	end
	return best
end

local function onRaiderDied(raider)
	raider.dead = true
	local pos = raider.root.Position
	local dropped = workspace:FindFirstChild("DroppedItems")
	if not dropped then
		dropped = Instance.new("Folder")
		dropped.Name = "DroppedItems"
		dropped.Parent = workspace
	end
	InteractionService.CreatePickup(dropped, "stick", 1, Vector3.new(pos.X, pos.Y - 1, pos.Z), 0)
	task.spawn(function()
		task.wait(1)
		if raider.model then
			raider.model:Destroy()
		end
	end)
	for i, entry in ipairs(raiders) do
		if entry == raider then
			table.remove(raiders, i)
			break
		end
	end
end

local function runRaider(raider)
	while raider.model.Parent and raider.humanoid.Health > 0 do
		local root = raider.root
		local nearest = nearestPlayer(root.Position)
		local now = os.clock()
		if nearest and nearest.distance < 60 then
			if nearest.distance <= 3.2 and now >= raider.attackReadyAt then
				raider.attackReadyAt = now + R.AttackCooldownSeconds
				SurvivalService.ApplyDamage(nearest.player, R.RaiderDamage)
			else
				raider.humanoid:MoveTo(nearest.root.Position)
			end
		else
			-- No player close: work on camp structures / the fire pit.
			local structures = BuildingService.GetStructures()
			local targetEntry = nil
			local targetDist = math.huge
			for _, entry in ipairs(structures) do
				local dist = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(entry.pos.X, 0, entry.pos.Z)).Magnitude
				if dist < targetDist then
					targetDist = dist
					targetEntry = entry
				end
			end
			if targetEntry then
				if targetDist <= 4.5 then
					if now >= raider.attackReadyAt then
						raider.attackReadyAt = now + R.AttackCooldownSeconds
						BuildingService.DamageStructure(targetEntry, R.StructureDamage)
					end
				else
					raider.humanoid:MoveTo(targetEntry.pos)
				end
			else
				local pitPos = CampfireService.GetPitPosition()
				if pitPos then
					raider.humanoid:MoveTo(pitPos)
				end
			end
		end
		task.wait(0.3)
	end
end

local function spawnRaiders(runFolder)
	local rng = Random.new()
	for _ = 1, R.RaiderCount do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(85, 110)
		local ground = groundAt(math.cos(angle) * dist, math.sin(angle) * dist)
		if ground then
			local model, humanoid, root = buildRaider(ground + Vector3.new(0, 3, 0), rng:NextNumber(0, math.pi * 2))
			local raider = {
				model = model,
				humanoid = humanoid,
				root = root,
				attackReadyAt = 0,
				dead = false,
			}
			table.insert(raiders, raider)
			humanoid.HealthChanged:Connect(function(newHealth)
				if newHealth <= 0 and not raider.dead then
					onRaiderDied(raider)
				end
			end)
			task.spawn(function()
				runRaider(raider)
			end)
		end
	end
	runFolder:SetAttribute("RaidActive", true)
	print(string.format("[ForgottenForest] Camp raid! (%d raiders)", #raiders))
end

local function despawnRaiders(runFolder)
	for _, raider in ipairs(raiders) do
		if raider.model then
			raider.model:Destroy()
		end
	end
	raiders = {}
	runFolder:SetAttribute("RaidActive", false)
	raidTonight = false
end

function RaidService.Init()
	task.spawn(function()
		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		local rng = Random.new()
		local lastPhase = nil
		while true do
			task.wait(0.5)
			local phase = runFolder:GetAttribute("State")
			if phase ~= lastPhase then
				if phase == "Sunset" then
					local physicalNight = runFolder:GetAttribute("PhysicalNight") or 0
					raidTonight = physicalNight >= R.MinPhysicalNight
						and rng:NextNumber() < R.ChancePerNight
					if raidTonight then
						runFolder:SetAttribute("EncounterText", "Raiders approach tonight! Man the campfire!")
						runFolder:SetAttribute("EncounterStamp", os.time())
					end
				elseif phase == "Nighttime" and raidTonight then
					spawnRaiders(runFolder)
				elseif (phase == "Dawn" or phase == "Daytime") and #raiders > 0 then
					despawnRaiders(runFolder)
				end
				lastPhase = phase
			end
		end
	end)
end

return RaidService
