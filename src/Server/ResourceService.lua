-- ResourceService (server, Phase 6): harvestable resource nodes.
-- After world generation, nearby decorative trees/rocks convert into
-- harvestable nodes and berry bushes are planted around camp. Every
-- harvest is validated server-side (node exists in our table, not
-- depleted, player alive, distance, per-player cooldown, inventory
-- capacity) before yields are granted via InventoryService; nodes
-- deplete visually (canopy/trunk, rock size, berry dots) and respawn
-- on timers from RunConfig.Resources. Access is by ProximityPrompt
-- or the HarvestNode remote — both run the identical handler.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local ClassService = require(script.Parent:WaitForChild("ClassService"))

local R = RunConfig.Resources
local ResourceService = {}

local nodes = {} -- [Instance] = {type, health, maxHealth, rootPart, prompt, depleted, respawnAt, originals, yields}
local lastHarvestAt = {} -- [Player] = os.clock()

local YIELDS = {
	tree = { { Id = "wood", Count = R.TreeWoodYield }, { Id = "stick", Count = R.TreeStickYield } },
	rock = { { Id = "stone", Count = R.RockStoneYield } },
	berry = { { Id = "berry", Count = R.BerryYield } },
}
local MAX_HEALTH = { tree = R.TreeHealth, rock = R.RockHealth, berry = R.BerryHealth }
local RESPAWN_SECONDS = { tree = R.TreeRespawnSeconds, rock = R.RockRespawnSeconds, berry = R.BerryRespawnSeconds }
local PROMPT_TEXT = {
	tree = { Action = "Harvest Wood", Object = "Tree" },
	rock = { Action = "Mine Stone", Object = "Rock" },
	berry = { Action = "Pick Berries", Object = "Berry Bush" },
}
local HOLD_SECONDS = { tree = 0.9, rock = 0.9, berry = 0.3 }

local function snapshotOriginals(parts)
	local originals = {}
	for _, part in ipairs(parts) do
		table.insert(originals, {
			part = part,
			size = part.Size,
			cframe = part.CFrame,
			transparency = part.Transparency,
		})
	end
	return originals
end

local function deplete(node)
	node.depleted = true
	node.respawnAt = os.clock() + RESPAWN_SECONDS[node.type]
	local inst = node.instance
	inst:SetAttribute("Depleted", true)
	inst:SetAttribute("ResourceHealth", 0)
	if node.prompt then
		node.prompt.Enabled = false
		node.prompt.ActionText = "Depleted"
	end
	for _, entry in ipairs(node.originals) do
		local part = entry.part
		if not part.Parent then
			continue
		end
		if node.type == "tree" then
			if part.Material == Enum.Material.LeafyGrass then
				part.Transparency = 1
			elseif part.Material == Enum.Material.Wood and part.Shape == Enum.PartType.Cylinder then
				local shrink = math.max(0, entry.size.X - 1.6)
				part.Size = Vector3.new(1.6, entry.size.Y, entry.size.Z)
				part.CFrame = CFrame.new(entry.cframe.Position - Vector3.new(0, shrink / 2, 0)) * (entry.cframe - entry.cframe.Position)
			end
		elseif node.type == "rock" then
			local newSize = entry.size * 0.35
			part.Size = newSize
			part.CFrame = CFrame.new(entry.cframe.Position - Vector3.new(0, (entry.size.Y - newSize.Y) / 2, 0)) * (entry.cframe - entry.cframe.Position)
		elseif node.type == "berry" then
			if part.Name == "BerryDot" then
				part.Transparency = 1
			end
		end
	end
end

local function restore(node)
	node.depleted = false
	node.health = node.maxHealth
	node.instance:SetAttribute("Depleted", false)
	node.instance:SetAttribute("ResourceHealth", node.health)
	for _, entry in ipairs(node.originals) do
		if entry.part.Parent then
			entry.part.Size = entry.size
			entry.part.CFrame = entry.cframe
			entry.part.Transparency = entry.transparency
		end
	end
	if node.prompt then
		node.prompt.Enabled = true
		node.prompt.ActionText = PROMPT_TEXT[node.type].Action
	end
end

local function attemptHarvest(player, instance)
	if typeof(instance) ~= "Instance" then
		return false
	end
	local node = nodes[instance]
	if not node or node.depleted then
		return false
	end
	local now = os.clock()
	local last = lastHarvestAt[player]
	if last and (now - last) < R.PlayerHarvestCooldownSeconds then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then
		return false
	end
	if (root.Position - node.rootPart.Position).Magnitude > R.MaxDistance then
		return false
	end
	-- Lumberjack passive: +1 wood from trees.
	local yields = node.yields
	if node.type == "tree" and player:GetAttribute("ClassId") == "lumberjack" then
		yields = {}
		for _, entry in ipairs(node.yields) do
			local bonus = entry.Id == "wood" and 1 or 0
			table.insert(yields, { Id = entry.Id, Count = entry.Count + bonus })
		end
	end
	-- Capacity pre-check for every yield before any node damage.
	for _, yield in ipairs(yields) do
		if not InventoryService.CanFit(player, yield.Id, yield.Count) then
			return false
		end
	end
	lastHarvestAt[player] = now
	for _, yield in ipairs(yields) do
		InventoryService.AddItemForPlayer(player, yield.Id, yield.Count)
	end
	ClassService.AddXP(player, 5)
	node.health -= 1
	instance:SetAttribute("ResourceHealth", node.health)
	if node.health <= 0 then
		deplete(node)
	end
	return true
end

local function makePrompt(node)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HarvestPrompt"
	prompt.ActionText = PROMPT_TEXT[node.type].Action
	prompt.ObjectText = PROMPT_TEXT[node.type].Object
	prompt.MaxActivationDistance = R.MaxDistance
	prompt.HoldDuration = HOLD_SECONDS[node.type]
	prompt.RequiresLineOfSight = false
	prompt.Parent = node.rootPart
	node.prompt = prompt
	local instance = node.instance
	prompt.Triggered:Connect(function(player)
		attemptHarvest(player, instance)
	end)
end

local function registerNode(instance, nodeType, rootPart, parts)
	local node = {
		type = nodeType,
		instance = instance,
		rootPart = rootPart,
		health = MAX_HEALTH[nodeType],
		maxHealth = MAX_HEALTH[nodeType],
		depleted = false,
		respawnAt = 0,
		originals = snapshotOriginals(parts),
		yields = YIELDS[nodeType],
		prompt = nil,
	}
	nodes[instance] = node
	instance:SetAttribute("ResourceType", nodeType)
	instance:SetAttribute("ResourceHealth", node.health)
	instance:SetAttribute("Depleted", false)
	makePrompt(node)
	return node
end

local function convertTrees(vegetation)
	local candidates = {}
	for _, child in ipairs(vegetation:GetChildren()) do
		if child:IsA("Model") and child.Name == "Tree" then
			local pos = child:GetPivot().Position
			local dist = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
			if dist <= R.NodeSearchRadius then
				table.insert(candidates, { model = child, dist = dist })
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.dist < b.dist
	end)
	local converted = 0
	for _, candidate in ipairs(candidates) do
		if converted >= R.MaxTreeNodes then
			break
		end
		local model = candidate.model
		local trunk = nil
		local parts = {}
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				table.insert(parts, part)
				if not trunk and part.Material == Enum.Material.Wood then
					trunk = part
				end
			end
		end
		if trunk then
			registerNode(model, "tree", trunk, parts)
			converted += 1
		end
	end
	return converted
end

local function convertRocks(vegetation)
	local candidates = {}
	for _, child in ipairs(vegetation:GetChildren()) do
		if child:IsA("BasePart") and child.Material == Enum.Material.Slate then
			local pos = child.Position
			local dist = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
			if dist <= R.NodeSearchRadius then
				table.insert(candidates, { part = child, dist = dist })
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.dist < b.dist
	end)
	local converted = 0
	for _, candidate in ipairs(candidates) do
		if converted >= R.MaxRockNodes then
			break
		end
		registerNode(candidate.part, "rock", candidate.part, { candidate.part })
		converted += 1
	end
	return converted
end

local function groundYAt(x, z, excludeFolder)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { excludeFolder }
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), params)
	if hit then
		return hit.Position.Y
	end
	return nil
end

local function plantBerryBushes(generated, campsite)
	local WorldGen = require(Shared:WaitForChild("Utilities"):WaitForChild("WorldGen"))
	local worldSeed = generated:GetAttribute("WorldSeed") or 1
	local rng = Random.new(WorldGen.chunkStreamSeed(worldSeed, 0, 0, WorldGen.Stream.Resources))
	local folder = Instance.new("Folder")
	folder.Name = "BerryBushes"
	folder.Parent = generated
	local planted = 0
	local attempts = 0
	while planted < R.BerryBushCount and attempts < 200 do
		attempts += 1
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(45, 170)
		local x = math.cos(angle) * dist
		local z = math.sin(angle) * dist
		local y = groundYAt(x, z, generated)
		if y then
			local model = Instance.new("Model")
			model.Name = "BerryBush"
			local base = CFrame.new(x, y, z)
			local main = Instance.new("Part")
			main.Shape = Enum.PartType.Ball
			main.Size = Vector3.new(2.2, 1.6, 2.2)
			main.CFrame = base * CFrame.new(0, 0.9, 0)
			main.Color = Color3.fromRGB(56, 102, 46)
			main.Material = Enum.Material.LeafyGrass
			main.Anchored = true
			main.TopSurface = Enum.SurfaceType.Smooth
			main.BottomSurface = Enum.SurfaceType.Smooth
			main.Parent = model
			for i = 1, 6 do
				local a = (i / 6) * math.pi * 2
				local dot = Instance.new("Part")
				dot.Name = "BerryDot"
				dot.Shape = Enum.PartType.Ball
				dot.Size = Vector3.new(0.4, 0.4, 0.4)
				dot.CFrame = base * CFrame.new(math.cos(a) * 0.95, 1.3 + (i % 2) * 0.35, math.sin(a) * 0.95)
				dot.Color = Color3.fromRGB(205, 45, 70)
				dot.Material = Enum.Material.SmoothPlastic
				dot.Anchored = true
				dot.TopSurface = Enum.SurfaceType.Smooth
				dot.BottomSurface = Enum.SurfaceType.Smooth
				dot.Parent = model
			end
			model.WorldPivot = main.CFrame
			model.Parent = folder
			registerNode(model, "berry", main, model:GetDescendants())
			planted += 1
		end
	end
	return planted
end

function ResourceService.Init(harvestRemote)
	if harvestRemote then
		harvestRemote.OnServerEvent:Connect(function(player, rawInstance)
			attemptHarvest(player, rawInstance)
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		lastHarvestAt[player] = nil
	end)

	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		local vegetation = generated:WaitForChild("Vegetation")
		local campsite = generated:WaitForChild("Campsite")
		local trees = convertTrees(vegetation)
		local rocks = convertRocks(vegetation)
		local berries = plantBerryBushes(generated, campsite)
		generated:SetAttribute("TreeNodes", trees)
		generated:SetAttribute("RockNodes", rocks)
		generated:SetAttribute("BerryNodes", berries)
		print(string.format(
			"[ForgottenForest] ResourceService ready trees=%d rocks=%d berryBushes=%d",
			trees, rocks, berries))
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for _, node in pairs(nodes) do
				if node.depleted and os.clock() >= node.respawnAt then
					restore(node)
				end
			end
		end
	end)
end

ResourceService.AttemptHarvest = attemptHarvest

return ResourceService
