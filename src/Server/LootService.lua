-- LootService (server, Phase 11): loot containers + discovery.
-- After world generation, every landmark POI gets a loot crate beside
-- it (plus containers other services create, e.g. supply drops and the
-- dungeon cache). Opening is server-validated: alive/not-downed,
-- distance, not already looted, guaranteed-drop capacity pre-check.
-- Bonus rolls grant what fits. Containers reset at dawn. The service
-- also publishes per-player POI discovery (DiscoveredPOIs attribute)
-- for the MapClient fog-of-war.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local LootDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("LootDefinitions"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))

local LootService = {}
local containers = {} -- array of {model, rootPart, lid, looted, containerType}
local lastLootAt = {}

local function rollLoot(rng, tableDef)
	local results = {}
	for _, entry in ipairs(tableDef.Guaranteed or {}) do
		table.insert(results, { Id = entry.Id, Count = entry.Count })
	end
	local rollCount = rng:NextInteger(2, 3)
	for _ = 1, rollCount do
		local totalWeight = 0
		for _, entry in ipairs(tableDef.Rolls) do
			totalWeight += entry.Weight
		end
		local pick = rng:NextNumber(0, totalWeight)
		local cumulative = 0
		for _, entry in ipairs(tableDef.Rolls) do
			cumulative += entry.Weight
			if pick <= cumulative then
				table.insert(results, { Id = entry.Id, Count = entry.Count })
				break
			end
		end
	end
	return results
end

local function attemptLoot(player, container)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Downed") == true or not root then
		return false
	end
	if not container or container.looted then
		return false
	end
	local now = os.clock()
	local last = lastLootAt[player]
	if last and (now - last) < 0.25 then
		return false
	end
	local model = container.model
	if not model.Parent then
		return false
	end
	if (root.Position - container.rootPart.Position).Magnitude > 12 then
		return false
	end
	local def = LootDefinitions[container.containerType]
	if not def then
		return false
	end
	for _, entry in ipairs(def.Guaranteed or {}) do
		if not InventoryService.CanFit(player, entry.Id, entry.Count) then
			return false
		end
	end
	lastLootAt[player] = now
	local rng = Random.new()
	for _, entry in ipairs(rollLoot(rng, def)) do
		InventoryService.AddItemForPlayer(player, entry.Id, entry.Count)
	end
	container.looted = true
	model:SetAttribute("Looted", true)
	if container.lid then
		container.lid.CFrame = container.lid.CFrame * CFrame.Angles(math.rad(-55), 0, 0)
	end
	if container.prompt then
		container.prompt.Enabled = false
		container.prompt.ActionText = "Empty"
	end
	return true
end

local function resetContainer(container)
	container.looted = false
	container.model:SetAttribute("Looted", false)
	if container.lid and container.lidOriginal then
		container.lid.CFrame = container.lidOriginal
	end
	if container.prompt then
		container.prompt.Enabled = true
		container.prompt.ActionText = "Loot"
	end
end

function LootService.CreateLootContainer(parent, containerType, groundPos, yawDegrees)
	local def = LootDefinitions[containerType]
	if not def then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Loot_" .. containerType
	local base = CFrame.new(groundPos) * CFrame.Angles(0, math.rad(yawDegrees or 0), 0)
	local function part(shape, size, offset, color, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local body = part(Enum.PartType.Block, Vector3.new(2.4, 1.6, 2.4), Vector3.new(0, 0.8, 0), Color3.fromRGB(130, 92, 52), Enum.Material.WoodPlanks)
	local lid = part(Enum.PartType.Block, Vector3.new(2.7, 0.35, 2.7), Vector3.new(0, 1.75, 0), Color3.fromRGB(96, 68, 40), Enum.Material.Wood)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LootPrompt"
	prompt.ActionText = "Loot"
	prompt.ObjectText = "Supplies"
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0.3
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	model.WorldPivot = body.CFrame
	model:SetAttribute("ContainerType", containerType)
	model:SetAttribute("Looted", false)
	model.Parent = parent

	local container = {
		model = model,
		rootPart = body,
		lid = lid,
		lidOriginal = lid.CFrame,
		prompt = prompt,
		looted = false,
		containerType = containerType,
	}
	table.insert(containers, container)
	prompt.Triggered:Connect(function(player)
		attemptLoot(player, container)
	end)
	return container
end

local function discoveryTick()
	local generated = workspace:FindFirstChild("GeneratedWorld")
	local landmarks = generated and generated:FindFirstChild("Landmarks")
	if not landmarks then
		return
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local discovered = {}
			for name in string.gmatch(player:GetAttribute("DiscoveredPOIs") or "", "[^,]+") do
				discovered[name] = true
			end
			local changed = false
			for _, poi in ipairs(landmarks:GetChildren()) do
				if not discovered[poi.Name] then
					local pos = poi:GetPivot().Position
					if (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude <= RunConfig.Loot.DiscoveryRadius then
						discovered[poi.Name] = true
						changed = true
					end
				end
			end
			if changed then
				local names = {}
				for name in pairs(discovered) do
					table.insert(names, name)
				end
				table.sort(names)
				player:SetAttribute("DiscoveredPOIs", table.concat(names, ","))
			end
		end
	end
end

function LootService.Init()
	Players.PlayerRemoving:Connect(function(player)
		lastLootAt[player] = nil
	end)

	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		local landmarks = generated:WaitForChild("Landmarks")
		local count = 0
		local TYPE_MAP = {
			RuinedCabin = "ruined_cabin",
			AbandonedCamp = "abandoned_camp",
			Watchtower = "watchtower",
			SupplyCache = "supply_cache",
		}
		for _, poi in ipairs(landmarks:GetChildren()) do
			local poiType = TYPE_MAP[poi:GetAttribute("PoiType")] or poi:GetAttribute("PoiType")
			if poiType and LootDefinitions[poiType] then
				local pos = poi:GetPivot().Position
				-- A few studs from the POI pivot toward campsite center.
				local toward = Vector3.new(-pos.X, 0, -pos.Z)
				if toward.Magnitude < 0.1 then
					toward = Vector3.new(1, 0, 0)
				end
				local spot = pos + toward.Unit * 7
				local hit = workspace:Raycast(spot + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0))
				if hit then
					LootService.CreateLootContainer(generated, poiType, hit.Position, math.deg(math.atan2(toward.X, toward.Z)))
					count += 1
				end
			end
		end
		generated:SetAttribute("LootContainerCount", count)
		print(string.format("[ForgottenForest] LootService ready (%d containers)", count))
	end)

	task.spawn(function()
		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		local lastPhase = nil
		while true do
			task.wait(1)
			discoveryTick()
			local phase = runFolder:GetAttribute("State")
			if phase == "Dawn" and lastPhase ~= "Dawn" and RunConfig.Loot.RespawnAtDawn then
				for _, container in ipairs(containers) do
					if container.looted then
						resetContainer(container)
					end
				end
			end
			lastPhase = phase
		end
	end)
end

LootService.AttemptLoot = attemptLoot

return LootService
