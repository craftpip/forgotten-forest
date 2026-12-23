-- BuildingService (server, Phase 9): base building.
-- Clients preview placement locally (BuildClient) and request final
-- placement (PlaceStructure remote). The server validates everything:
-- alive/not-downed, rate limit, known structure id, finite position +
-- distance, real ground hit, overlap vs existing structures, campsite
-- core protection, and resource affordability — then deducts costs and
-- builds. Structures are co-op shared: beds (Rest), storage boxes
-- (deposit/withdraw), farm plots (plant -> grow -> harvest), crafting
-- stations (tier queries for CraftingService), and dismantling with
-- full refunds, all through server-validated prompts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local BuildingDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("BuildingDefinitions"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local CampfireMath = require(Shared:WaitForChild("Utilities"):WaitForChild("CampfireMath"))
local FarmingMath = require(Shared:WaitForChild("Utilities"):WaitForChild("FarmingMath"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local CampfireService = require(script.Parent:WaitForChild("CampfireService"))
local ClassService = require(script.Parent:WaitForChild("ClassService"))
local ClassMath = require(Shared:WaitForChild("Utilities"):WaitForChild("ClassMath"))

local BuildingService = {}

local structures = {} -- array of entries
local structuresFolder = nil
local lastPlaceAt = {}
local FARM_GROW_SECONDS = 60

local function makePart(parent, shape, size, cframe, color, material, rot)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = rot and (cframe * rot) or cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function structureBuilders()
	local wood = Color3.fromRGB(125, 88, 50)
	local darkWood = Color3.fromRGB(84, 55, 28)
	local stone = Color3.fromRGB(112, 112, 118)
	return {
		wooden_wall = function(model, base, def)
			local color = Color3.fromRGB(def.Rgb[1], def.Rgb[2], def.Rgb[3])
			local main = makePart(model, Enum.PartType.Block, Vector3.new(8, 6, 0.6), base * CFrame.new(0, 3, 0), color, Enum.Material.WoodPlanks)
			for _, sx in ipairs({ -3.6, 0, 3.6 }) do
				makePart(model, Enum.PartType.Block, Vector3.new(0.6, 6.4, 0.9), base * CFrame.new(sx, 3.2, 0), darkWood, Enum.Material.Wood)
			end
			return main
		end,
		fence = function(model, base, def)
			local color = Color3.fromRGB(def.Rgb[1], def.Rgb[2], def.Rgb[3])
			local main = makePart(model, Enum.PartType.Block, Vector3.new(8, 0.4, 0.3), base * CFrame.new(0, 2.2, 0), color, Enum.Material.Wood)
			makePart(model, Enum.PartType.Block, Vector3.new(8, 0.4, 0.3), base * CFrame.new(0, 1.1, 0), color, Enum.Material.Wood)
			for _, sx in ipairs({ -3.6, -1.2, 1.2, 3.6 }) do
				makePart(model, Enum.PartType.Block, Vector3.new(0.5, 3, 0.5), base * CFrame.new(sx, 1.5, 0), darkWood, Enum.Material.Wood)
			end
			return main
		end,
		bed = function(model, base, def)
			local main = makePart(model, Enum.PartType.Block, Vector3.new(6, 1, 10), base * CFrame.new(0, 0.5, 0), wood, Enum.Material.Wood)
			makePart(model, Enum.PartType.Block, Vector3.new(5.4, 0.8, 9.2), base * CFrame.new(0, 1.3, 0), Color3.fromRGB(220, 205, 180), Enum.Material.Fabric)
			makePart(model, Enum.PartType.Block, Vector3.new(5.4, 0.35, 5), base * CFrame.new(0, 1.65, 1.8), Color3.fromRGB(150, 70, 60), Enum.Material.Fabric)
			makePart(model, Enum.PartType.Block, Vector3.new(3.4, 0.7, 1.8), base * CFrame.new(0, 1.7, -3.6), Color3.fromRGB(240, 238, 230), Enum.Material.Fabric)
			return main
		end,
		storage_box = function(model, base, def)
			local main = makePart(model, Enum.PartType.Block, Vector3.new(3.5, 3, 3.5), base * CFrame.new(0, 1.5, 0), wood, Enum.Material.WoodPlanks)
			makePart(model, Enum.PartType.Block, Vector3.new(3.9, 0.4, 3.9), base * CFrame.new(0, 3.2, 0), darkWood, Enum.Material.Wood)
			makePart(model, Enum.PartType.Block, Vector3.new(3.6, 0.35, 3.6), base * CFrame.new(0, 2.2, 0), stone, Enum.Material.Metal)
			return main
		end,
		farm_plot = function(model, base, def)
			local main = makePart(model, Enum.PartType.Block, Vector3.new(6, 0.8, 6), base * CFrame.new(0, 0.4, 0), Color3.fromRGB(96, 70, 44), Enum.Material.Mud)
			for row = -1, 1 do
				makePart(model, Enum.PartType.Block, Vector3.new(5.6, 0.35, 1.2), base * CFrame.new(0, 0.9, row * 1.8), Color3.fromRGB(110, 82, 52), Enum.Material.Mud)
			end
			for i = 1, 9 do
				local crop = makePart(model, Enum.PartType.Ball, Vector3.new(0.7, 0.9, 0.7),
					base * CFrame.new(-2 + (i % 3) * 2, 1.4, -2 + math.floor((i - 1) / 3) * 2),
					Color3.fromRGB(80, 150, 70), Enum.Material.LeafyGrass)
				crop.Name = "Crop"
				crop.Transparency = 1
				crop.CanCollide = false
			end
			return main
		end,
		crafting_bench = function(model, base, def)
			local main = makePart(model, Enum.PartType.Block, Vector3.new(5, 0.5, 3), base * CFrame.new(0, 2.2, 0), wood, Enum.Material.WoodPlanks)
			for _, sx in ipairs({ -2.1, 2.1 }) do
				for _, sz in ipairs({ -1.1, 1.1 }) do
					makePart(model, Enum.PartType.Block, Vector3.new(0.5, 2.2, 0.5), base * CFrame.new(sx, 1.1, sz), darkWood, Enum.Material.Wood)
				end
			end
			makePart(model, Enum.PartType.Block, Vector3.new(1.2, 0.7, 0.8), base * CFrame.new(-1.2, 2.85, 0.4), stone, Enum.Material.Metal)
			makePart(model, Enum.PartType.Cylinder, Vector3.new(1.8, 0.3, 0.3), base * CFrame.new(1.1, 2.7, -0.5), darkWood, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(90)))
			return main
		end,
		cooking_station = function(model, base, def)
			local main = makePart(model, Enum.PartType.Cylinder, Vector3.new(2, 4, 4), base * CFrame.new(0, 1, 0), stone, Enum.Material.Slate, CFrame.Angles(0, 0, math.rad(90)))
			makePart(model, Enum.PartType.Cylinder, Vector3.new(1.2, 1.6, 1.6), base * CFrame.new(0, 2.8, 0), Color3.fromRGB(60, 58, 62), Enum.Material.Metal, CFrame.Angles(0, 0, math.rad(90)))
			makePart(model, Enum.PartType.Block, Vector3.new(0.4, 1.6, 0.4), base * CFrame.new(0, 3.9, 0), stone, Enum.Material.Slate)
			return main
		end,
	}
end

local function ensureFolder()
	if structuresFolder and structuresFolder.Parent then
		return structuresFolder
	end
	local generated = workspace:FindFirstChild("GeneratedWorld")
	local folder = Instance.new("Folder")
	folder.Name = "Structures"
	folder.Parent = generated or workspace
	structuresFolder = folder
	return folder
end

local function inRange(player, entry, maxDistance)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Downed") == true or not root then
		return false
	end
	local flatPlayer = Vector3.new(root.Position.X, 0, root.Position.Z)
	local flatEntry = Vector3.new(entry.pos.X, 0, entry.pos.Z)
	return (flatPlayer - flatEntry).Magnitude <= (maxDistance or 14)
end

local function refreshFarmPrompts(entry)
	if entry.plantPrompt then
		entry.plantPrompt.Enabled = not entry.farm.planted
	end
	if entry.harvestPrompt then
		entry.harvestPrompt.Enabled = entry.farm.planted and entry.farm.ready
	end
	if entry.waterPrompt then
		entry.waterPrompt.Enabled = entry.farm.planted and not entry.farm.ready and not entry.farm.watered
	end
end

local function setCropsVisible(entry, visible)
	for _, descendant in ipairs(entry.model:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "Crop" then
			descendant.Transparency = visible and 0 or 1
		end
	end
end

-- Growth-stage visuals: stage 0 hidden, 1 sprouting (55% size), 2 full.
local function refreshCropStage(entry)
	if not entry.cropParts then
		return
	end
	local farm = entry.farm
	local stage = 0
	if farm and farm.planted then
		local growSeconds = FarmingMath.effectiveGrowSeconds(farm.planterClass == "farmer" and FARM_GROW_SECONDS * 0.75 or FARM_GROW_SECONDS, farm.watered)
		stage = FarmingMath.growthStage(os.clock() - farm.plantedAt, growSeconds)
	end
	if farm then
		farm.stage = stage
	end
	for _, crop in ipairs(entry.cropParts) do
		if stage == 0 then
			crop.part.Transparency = 1
		else
			crop.part.Transparency = 0
			local scale = stage == 1 and 0.55 or 1
			crop.part.Size = crop.size * scale
		end
	end
end

local function addPrompt(entry, name, actionText, objectText, holdSeconds, handler)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = holdSeconds
	prompt.RequiresLineOfSight = false
	prompt.Parent = entry.rootPart
	prompt.Triggered:Connect(function(player)
		handler(player)
	end)
	return prompt
end

local function registerPrompts(entry)
	local def = entry.def
	if def.Id == "bed" then
		addPrompt(entry, "RestPrompt", "Rest", def.Name, 1, function(player)
			if inRange(player, entry, 10) then
				SurvivalService.Rest(player)
				SurvivalService.Heal(player, 10)
			end
		end)
	elseif def.Id == "storage_box" then
		addPrompt(entry, "DepositPrompt", "Deposit Selected", def.Name, 0.2, function(player)
			if not inRange(player, entry) then
				return
			end
			local inv = InventoryService.GetInventory(player)
			local slot = inv and inv.Slots[InventoryService.GetSelected(player)]
			if slot and InventoryService.RemoveItemById(player, slot.Id, 1) >= 1 then
				entry.storage[slot.Id] = (entry.storage[slot.Id] or 0) + 1
				entry.model:SetAttribute("StoredCount", entry.storage[slot.Id])
			end
		end)
		addPrompt(entry, "WithdrawPrompt", "Withdraw", def.Name, 0.2, function(player)
			if not inRange(player, entry) then
				return
			end
			for _, itemId in ipairs({ "wood", "stone", "stick", "berry", "raw_meat", "cooked_meat", "club", "axe", "spear", "torch", "bandage" }) do
				if (entry.storage[itemId] or 0) >= 1 and InventoryService.CanFit(player, itemId, 1) then
					if InventoryService.AddItemForPlayer(player, itemId, 1) then
						entry.storage[itemId] -= 1
					end
					break
				end
			end
		end)
	elseif def.Id == "farm_plot" then
			entry.plantPrompt = addPrompt(entry, "PlantPrompt", "Plant Berries", def.Name, 0.5, function(player)
			if not inRange(player, entry) or entry.farm.planted then
				return
			end
			-- Seeds preferred, berries as fallback planting stock.
			local plantedItem = nil
			if InventoryService.RemoveItemById(player, "seeds", 1) >= 1 then
				plantedItem = "seeds"
			elseif InventoryService.RemoveItemById(player, "berry", 1) >= 1 then
				plantedItem = "berry"
			end
			if plantedItem then
				entry.farm.planterClass = player:GetAttribute("ClassId")
				entry.farm.planted = true
				entry.farm.ready = false
				entry.farm.watered = false
				entry.farm.plantedAt = os.clock()
				refreshCropStage(entry)
				entry.model:SetAttribute("CropReady", false)
				refreshFarmPrompts(entry)
			end
		end)
		entry.waterPrompt = addPrompt(entry, "WaterPrompt", "Water Crops", def.Name, 0.5, function(player)
			if not inRange(player, entry) or not entry.farm.planted or entry.farm.ready or entry.farm.watered then
				return
			end
			local now = os.clock()
			local elapsed = math.max(0, now - entry.farm.plantedAt)
			entry.farm.watered = true
			entry.farm.plantedAt = now - elapsed / 2 -- remaining time halves
			refreshCropStage(entry)
			refreshFarmPrompts(entry)
		end)
		entry.harvestPrompt = addPrompt(entry, "HarvestPrompt", "Harvest", def.Name, 0.5, function(player)
			if not inRange(player, entry) or not entry.farm.ready then
				return
			end
			local seedBonus = entry.farm.planterClass == "farmer" or Random.new():NextNumber() < 0.5
			if not InventoryService.CanFit(player, "berry", 3) then
				return
			end
			if seedBonus and not InventoryService.CanFit(player, "seeds", 1) then
				seedBonus = false
			end
			if InventoryService.AddItemForPlayer(player, "berry", 3) then
				if seedBonus then
					InventoryService.AddItemForPlayer(player, "seeds", 1)
				end
				entry.farm.planted = false
				entry.farm.ready = false
				entry.farm.watered = false
				refreshCropStage(entry)
				entry.model:SetAttribute("CropReady", false)
				refreshFarmPrompts(entry)
			end
		end)
		refreshFarmPrompts(entry)
	end

	addPrompt(entry, "RemovePrompt", "Dismantle (refund)", def.Name, 0.5, function(player)
		BuildingService.AttemptRemove(player, entry.model)
	end)
end

local function buildStructure(entry)
	local def = entry.def
	local model = Instance.new("Model")
	model.Name = def.Id
	local base = CFrame.new(entry.pos) * CFrame.Angles(0, math.rad(entry.yawDegrees), 0)
	local builders = structureBuilders()
	local builder = builders[def.Id]
	local main = builder(model, base, def)
	model.WorldPivot = main.CFrame
	model:SetAttribute("StructureId", def.Id)
	model:SetAttribute("StructureHealth", entry.health or def.Health or 100)
	model.Parent = ensureFolder()
	entry.model = model
	entry.rootPart = main
	if entry.farm then
		entry.cropParts = {}
		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("BasePart") and descendant.Name == "Crop" then
				table.insert(entry.cropParts, { part = descendant, size = descendant.Size })
			end
		end
	end
	registerPrompts(entry)
	return model
end

local function groundHitAt(position)
	local generated = workspace:FindFirstChild("GeneratedWorld")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excluded = { ensureFolder() }
	if generated then
		table.insert(excluded, generated.Vegetation or generated)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(excluded, player.Character)
		end
	end
	params.FilterDescendantsInstances = excluded
	return workspace:Raycast(position + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), params)
end

local function attemptPlace(player, rawId, rawPosition, rawYaw)
	if player:GetAttribute("Downed") == true then
		return false
	end
	local now = os.clock()
	local last = lastPlaceAt[player]
	if last and (now - last) < 0.4 then
		return false
	end
	local id = Validate.string(rawId, 32)
	local def = id and BuildingDefinitions.Definitions[id] or nil
	if not def then
		return false
	end
	if typeof(rawPosition) ~= "Vector3" then
		return false
	end
	local yaw = Validate.number(rawYaw, -720, 720)
	if not yaw then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then
		return false
	end
	if (root.Position - rawPosition).Magnitude > 16 then
		return false
	end
	local hit = groundHitAt(rawPosition)
	if not hit then
		return false
	end
	local finalPos = Vector3.new(rawPosition.X, hit.Position.Y, rawPosition.Z)
	-- Protect the campsite core and the campfire pit.
	if Vector3.new(finalPos.X, 0, finalPos.Z).Magnitude < 7 then
		return false
	end
	local pitPos = CampfireService.GetPitPosition()
	if pitPos and (Vector3.new(finalPos.X, 0, finalPos.Z) - Vector3.new(pitPos.X, 0, pitPos.Z)).Magnitude < 6 then
		return false
	end
	-- Overlap vs existing structures.
	local radius = math.max(def.Size[1], def.Size[3]) / 2
	for _, entry in ipairs(structures) do
		local otherRadius = math.max(entry.def.Size[1], entry.def.Size[3]) / 2
		local dist = (Vector3.new(finalPos.X, 0, finalPos.Z) - Vector3.new(entry.pos.X, 0, entry.pos.Z)).Magnitude
		if dist < radius + otherRadius + 0.5 then
			return false
		end
	end
	-- Affordability (engineers pay 20% less per entry, rounded up).
	local isEngineer = player:GetAttribute("ClassId") == "engineer"
	local effectiveCost = {}
	for _, costEntry in ipairs(def.Cost) do
		table.insert(effectiveCost, { Id = costEntry.Id, Count = ClassMath.discountedCost(costEntry.Count, isEngineer) })
	end
	local counts = {}
	for _, costEntry in ipairs(effectiveCost) do
		counts[costEntry.Id] = InventoryService.CountItem(player, costEntry.Id)
	end
	if not CampfireMath.canAfford(counts, effectiveCost) then
		return false
	end
	lastPlaceAt[player] = now
	for _, costEntry in ipairs(effectiveCost) do
		InventoryService.RemoveItemById(player, costEntry.Id, costEntry.Count)
	end
	ClassService.AddXP(player, 15)
	local entry = {
		health = def.Health or 100,
		def = def,
		pos = finalPos,
		yawDegrees = yaw,
		model = nil,
		rootPart = nil,
		storage = def.Id == "storage_box" and {} or nil,
		farm = def.Id == "farm_plot" and { planted = false, ready = false, plantedAt = 0, watered = false, stage = 0 } or nil,
		cropParts = nil,
		plantPrompt = nil,
		harvestPrompt = nil,
	}
	buildStructure(entry)
	table.insert(structures, entry)
	return true
end

local function attemptRemove(player, model)
	local entry = nil
	for _, candidate in ipairs(structures) do
		if candidate.model == model then
			entry = candidate
			break
		end
	end
	if not entry or not inRange(player, entry) then
		return false
	end
	-- Capacity pre-check for the full refund.
	for _, costEntry in ipairs(entry.def.Cost) do
		if not InventoryService.CanFit(player, costEntry.Id, costEntry.Count) then
			return false
		end
	end
	for _, costEntry in ipairs(entry.def.Cost) do
		InventoryService.AddItemForPlayer(player, costEntry.Id, costEntry.Count)
	end
	for i, candidate in ipairs(structures) do
		if candidate == entry then
			table.remove(structures, i)
			break
		end
	end
	model:Destroy()
	return true
end

function BuildingService.Init(placeRemote)
	if placeRemote then
		placeRemote.OnServerEvent:Connect(function(player, rawId, rawPosition, rawYaw)
			attemptPlace(player, rawId, rawPosition, rawYaw)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastPlaceAt[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, entry in ipairs(structures) do
				if entry.farm and entry.farm.planted then
					local growSeconds = FarmingMath.effectiveGrowSeconds(entry.farm.planterClass == "farmer" and FARM_GROW_SECONDS * 0.75 or FARM_GROW_SECONDS, entry.farm.watered)
					if not entry.farm.ready and FarmingMath.isReady(os.clock() - entry.farm.plantedAt, growSeconds) then
						entry.farm.ready = true
						entry.model:SetAttribute("CropReady", true)
						refreshFarmPrompts(entry)
					end
					refreshCropStage(entry)
				end
			end
		end
	end)
end

-- Station proximity for CraftingService: returns (nearCooking, nearBench).
function BuildingService.StationTierAt(position)
	local nearCooking = false
	local nearBench = false
	for _, entry in ipairs(structures) do
		local dist = (Vector3.new(position.X, 0, position.Z) - Vector3.new(entry.pos.X, 0, entry.pos.Z)).Magnitude
		if dist <= 10 then
			if entry.def.Id == "cooking_station" then
				nearCooking = true
			elseif entry.def.Id == "crafting_bench" then
				nearBench = true
			end
		end
	end
	return nearCooking, nearBench
end

function BuildingService.GetBedCount()
	local count = 0
	for _, entry in ipairs(structures) do
		if entry.def.Id == "bed" then
			count += 1
		end
	end
	return count
end

function BuildingService.GetStructureCount()
	return #structures
end

-- Damage from raids/enemies. Returns true while the structure stands.
function BuildingService.DamageStructure(entry, amount)
	if not entry or not entry.model or not entry.model.Parent then
		return false
	end
	entry.health = (entry.health or 100) - (amount or 0)
	entry.model:SetAttribute("StructureHealth", math.max(0, entry.health))
	if entry.health > 0 then
		return true
	end
	for i, candidate in ipairs(structures) do
		if candidate == entry then
			table.remove(structures, i)
			break
		end
	end
	entry.model:Destroy()
	return false
end

function BuildingService.GetStructures()
	local result = {}
	for _, entry in ipairs(structures) do
		table.insert(result, entry)
	end
	return result
end

BuildingService.AttemptPlace = attemptPlace
BuildingService.AttemptRemove = attemptRemove

return BuildingService
