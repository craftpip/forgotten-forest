-- WorldGenerationService (server, Phase 3): generates the whole run
-- world from one server seed at Play/start (MASTER_PLAN Phase 3):
--   1. seed resolution (DevSettings.WorldSeedOverride attribute wins,
--      else a fresh random seed) + generator version stamped on the
--      GeneratedWorld folder attributes
--   2. terrain (1024x1024, seeded math.noise heights, flat campsite
--      clearing blended in, mountain rim at the edges), in chunks with
--      yields so the server never freezes
--   3. campsite (starter cabin, unlit fire pit, crates) on flat ground
--   4. landmark POIs in the outer ring (ruined cabins, abandoned camp,
--      watchtower, supply cache) with separation/slope validation
--   5. vegetation/rocks/bushes from per-chunk deterministic RNG streams
--   6. validation (flat campsite, POI minimum, starter trees) published
--      as attributes; "Ready" attribute is the GameRunService signal
--
-- Same seed + GeneratorVersion reproduces the same initial layout:
-- every random choice comes from a Random.new() seeded by
-- WorldGen.chunkStreamSeed(worldSeed, chunk, stream). Terrain heights
-- are a pure function of (x, z, seed). This replaces MapSetup (fixed
-- 340x340 world + climb tower + height scoreboard, retired in Phase 3).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local WorldGen = require(Shared:WaitForChild("Utilities"):WaitForChild("WorldGen"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local W = RunConfig.WorldGen
local WorldGenerationService = {}

local worldSeed = 0
local noiseSeed = 0
local generated = nil
local campsiteFolder = nil
local landmarksFolder = nil
local vegetationFolder = nil
local poiPositions = {} -- {X=, Z=} tables, for spacing checks
local pondXZ = nil -- Vector3 pond center (set by makePond)
local treePositions = {}

local function terrainHeight(x, z)
	local d = math.sqrt(x * x + z * z)
	local blend = WorldGen.campsiteBlend(d, W.CampsiteFlatRadius, W.CampsiteBlendRadius)
	local height = 5.5 * math.noise(x * 0.012, z * 0.012, noiseSeed)
		+ 2.4 * math.noise(x * 0.045, z * 0.045, noiseSeed + 13)
		+ 0.8 * math.noise(x * 0.11, z * 0.11, noiseSeed + 29)
	height *= blend
	if d > W.RimStartDistance then
		height += (d - W.RimStartDistance) * W.RimRisePerStud
	end
	return height
end

local function terrainSlope(x, z)
	local h = terrainHeight(x, z)
	return math.abs(terrainHeight(x + W.TerrainStep, z) - h)
		+ math.abs(terrainHeight(x, z + W.TerrainStep) - h)
end

-- Part helper: properties first, parent last (one replication insert).
local function makePart(parent, shape, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function styleSpawnAndLighting()
	local function style(part, color, material)
		part.Color = color
		part.Material = material
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	local spawn = workspace:WaitForChild("SpawnLocation")
	style(spawn, Color3.fromRGB(205, 210, 198), Enum.Material.Concrete)
	local underlay = workspace:FindFirstChild("Underlay")
	if underlay and underlay:IsA("BasePart") then
		style(underlay, Color3.fromRGB(62, 48, 36), Enum.Material.Mud)
	end

	-- Lighting *values* are owned by TimeClient/TimeService (Phase 4);
	-- generation only ensures the Atmosphere/Clouds objects exist.
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.22
		atmosphere.Offset = 0.15
		atmosphere.Color = Color3.fromRGB(170, 200, 190)
		atmosphere.Decay = Color3.fromRGB(90, 110, 105)
		atmosphere.Glare = 0.1
		atmosphere.Haze = 1.2
		atmosphere.Parent = Lighting
	end
	if not workspace.Terrain:FindFirstChildOfClass("Clouds") then
		local clouds = Instance.new("Clouds")
		clouds.Density = 0.35
		clouds.Parent = workspace.Terrain
	end
end

local function generateTerrain()
	local terrain = workspace.Terrain
	terrain:Clear()
	local step = W.TerrainStep
	local half = W.WorldHalf
	local bottom = W.TerrainBottom
	local zoneMaterials = {
		Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Mud,
		Enum.Material.Snow, Enum.Material.Slate, Enum.Material.Rock,
	}
	local columns = 0
	for gx = -half, half - step, step do
		for gz = -half, half - step, step do
			local x = gx + step / 2
			local z = gz + step / 2
			local top = terrainHeight(x, z)
			local zone = WorldGen.zoneForDistance(math.sqrt(x * x + z * z))
			local material = terrainSlope(x, z) > 3.2 and Enum.Material.Rock or zoneMaterials[zone]
			terrain:FillBlock(
				CFrame.new(x, (bottom + top) / 2, z),
				Vector3.new(step, top - bottom, step),
				material
			)
			columns += 1
			if columns % W.GenerationYieldEveryColumns == 0 then
				task.wait()
			end
		end
	end
	return columns
end

-- Structures ---------------------------------------------------------------

local WOOD = Color3.fromRGB(120, 80, 45)
local DARK_WOOD = Color3.fromRGB(84, 55, 28)
local ROOF_COLOR = Color3.fromRGB(90, 60, 40)
local STONE_COLOR = Color3.fromRGB(112, 112, 118)

local function makeCabin(parent, name, x, y, z, yaw, broken)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local wallColor = broken and Color3.fromRGB(96, 74, 52) or WOOD
	local function p(shape, size, offset, color, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		return makePart(model, shape, size, cf, color, material)
	end
	-- Floor and walls (door opening 3 wide, lintel bottom at y=7).
	p(Enum.PartType.Block, Vector3.new(12, 0.5, 10), Vector3.new(0, 0.25, 0), WOOD, Enum.Material.WoodPlanks)
	p(Enum.PartType.Block, Vector3.new(12, 8, 0.6), Vector3.new(0, 4.5, -4.7), wallColor, Enum.Material.Wood)
	p(Enum.PartType.Block, Vector3.new(0.6, 8, 10), Vector3.new(-5.7, 4.5, 0), wallColor, Enum.Material.Wood)
	p(Enum.PartType.Block, Vector3.new(0.6, 8, 10), Vector3.new(5.7, 4.5, 0), wallColor, Enum.Material.Wood)
	p(Enum.PartType.Block, Vector3.new(4.5, 8, 0.6), Vector3.new(-3.75, 4.5, 4.7), wallColor, Enum.Material.Wood)
	p(Enum.PartType.Block, Vector3.new(4.5, 8, 0.6), Vector3.new(3.75, 4.5, 4.7), wallColor, Enum.Material.Wood)
	p(Enum.PartType.Block, Vector3.new(3, 1.5, 0.6), Vector3.new(0, 7.75, 4.7), wallColor, Enum.Material.Wood)
	-- Roof slabs (broken variant tilts one slab extra).
	p(Enum.PartType.Block, Vector3.new(13.5, 0.4, 6.2), Vector3.new(0, 9.4, -2.5), ROOF_COLOR, Enum.Material.Wood, CFrame.Angles(math.rad(-38), 0, 0))
	p(Enum.PartType.Block, Vector3.new(13.5, 0.4, 6.2), Vector3.new(0, 9.4, 2.5), ROOF_COLOR, Enum.Material.Wood, CFrame.Angles(math.rad(broken and 52 or 38), 0, 0))
	-- Chimney + dark window insets.
	p(Enum.PartType.Block, Vector3.new(1.2, 2.4, 1.2), Vector3.new(3.5, 10.2, -1.5), STONE_COLOR, Enum.Material.Slate)
	p(Enum.PartType.Block, Vector3.new(0.2, 2, 2.4), Vector3.new(-6.05, 5, -1), Color3.fromRGB(20, 22, 28), Enum.Material.SmoothPlastic)
	if broken then
		p(Enum.PartType.Cylinder, Vector3.new(8, 0.7, 0.7), Vector3.new(2, 0.4, 7.5), DARK_WOOD, Enum.Material.Wood, CFrame.Angles(0, math.rad(80), math.rad(90)))
	end
	model.Parent = parent
	return model
end

local function makeCamp(parent, name, x, y, z, yaw)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local function p(shape, size, offset, color, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		return makePart(model, shape, size, cf, color, material)
	end
	-- Two A-frame tents.
	for _, tentX in ipairs({ -5, 5 }) do
		p(Enum.PartType.Block, Vector3.new(5, 0.3, 7), Vector3.new(tentX - 1.4, 2.0, 0), Color3.fromRGB(150, 120, 80), Enum.Material.Fabric, CFrame.Angles(0, 0, math.rad(52)))
		p(Enum.PartType.Block, Vector3.new(5, 0.3, 7), Vector3.new(tentX + 1.4, 2.0, 0), Color3.fromRGB(150, 120, 80), Enum.Material.Fabric, CFrame.Angles(0, 0, math.rad(-52)))
	end
	-- Fire pit (unlit in Phase 3; CampfireService lights it in Phase 6).
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2
		p(Enum.PartType.Ball, Vector3.new(0.9, 0.7, 0.9), Vector3.new(math.cos(a) * 2.1, 0.3, math.sin(a) * 2.1), STONE_COLOR, Enum.Material.Slate)
	end
	for i = 1, 3 do
		p(Enum.PartType.Cylinder, Vector3.new(2.6, 0.35, 0.35), Vector3.new(0, 0.35, 0), DARK_WOOD, Enum.Material.Wood, CFrame.Angles(0, math.rad(i * 60), math.rad(90)))
	end
	-- Log seats.
	p(Enum.PartType.Cylinder, Vector3.new(4, 0.7, 0.7), Vector3.new(0, 0.4, 3.6), WOOD, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(90)))
	model.Parent = parent
	return model
end

local function makeWatchtower(parent, name, x, y, z, yaw)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local spinZ = CFrame.Angles(0, 0, math.rad(90))
	local function p(shape, size, offset, color, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		return makePart(model, shape, size, cf, color, material)
	end
	for _, sx in ipairs({ -2.4, 2.4 }) do
		for _, sz in ipairs({ -2.4, 2.4 }) do
			p(Enum.PartType.Cylinder, Vector3.new(10, 0.6, 0.6), Vector3.new(sx, 5, sz), DARK_WOOD, Enum.Material.Wood, spinZ)
		end
	end
	p(Enum.PartType.Block, Vector3.new(7, 0.5, 7), Vector3.new(0, 10.2, 0), WOOD, Enum.Material.WoodPlanks)
	for _, side in ipairs({ -3.3, 3.3 }) do
		p(Enum.PartType.Block, Vector3.new(7, 0.3, 0.3), Vector3.new(0, 11.4, side), DARK_WOOD, Enum.Material.Wood)
		p(Enum.PartType.Block, Vector3.new(0.3, 0.3, 7), Vector3.new(side, 11.4, 0), DARK_WOOD, Enum.Material.Wood)
	end
	p(Enum.PartType.Block, Vector3.new(8.5, 0.35, 5), Vector3.new(0, 13.6, -1.8), ROOF_COLOR, Enum.Material.Wood, CFrame.Angles(math.rad(30), 0, 0))
	p(Enum.PartType.Block, Vector3.new(8.5, 0.35, 5), Vector3.new(0, 13.6, 1.8), ROOF_COLOR, Enum.Material.Wood, CFrame.Angles(math.rad(-30), 0, 0))
	for rung = 1, 8 do
		p(Enum.PartType.Block, Vector3.new(1.8, 0.25, 0.25), Vector3.new(0, rung * 1.15, 3.1), WOOD, Enum.Material.Wood)
	end
	model.Parent = parent
	return model
end

local function makeSupplyCache(parent, name, x, y, z, yaw)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local function p(shape, size, offset, color, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		return makePart(model, shape, size, cf, color, material)
	end
	p(Enum.PartType.Block, Vector3.new(2.2, 2.2, 2.2), Vector3.new(-1.4, 1.1, 0), WOOD, Enum.Material.Wood)
	p(Enum.PartType.Block, Vector3.new(2.2, 2.2, 2.2), Vector3.new(1.2, 1.1, 0.4), WOOD, Enum.Material.Wood, CFrame.Angles(0, math.rad(20), 0))
	p(Enum.PartType.Block, Vector3.new(1.8, 1.8, 1.8), Vector3.new(-0.6, 3.1, 0.2), DARK_WOOD, Enum.Material.Wood, CFrame.Angles(0, math.rad(-15), 0))
	p(Enum.PartType.Cylinder, Vector3.new(2.8, 1.4, 1.4), Vector3.new(3.2, 1.4, -0.8), Color3.fromRGB(120, 90, 60), Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(90)))
	p(Enum.PartType.Block, Vector3.new(4.5, 0.25, 3.5), Vector3.new(0, 0.15, 2.6), Color3.fromRGB(70, 96, 58), Enum.Material.Fabric)
	model.Parent = parent
	return model
end

local POI_BUILDERS = {
	RuinedCabin = function(parent, name, x, y, z, yaw)
		return makeCabin(parent, name, x, y, z, yaw, true)
	end,
	AbandonedCamp = makeCamp,
	Watchtower = makeWatchtower,
	SupplyCache = makeSupplyCache,
}
local POI_PLAN = { "RuinedCabin", "AbandonedCamp", "Watchtower", "SupplyCache", "RuinedCabin" }

local function makePond()
	local rng = Random.new(WorldGen.chunkStreamSeed(worldSeed, 0, 0, WorldGen.Stream.Resources))
	local angle = rng:NextNumber(0, math.pi * 2)
	local dist = rng:NextNumber(W.PondMinDistance, W.PondMaxDistance)
	local cx = math.cos(angle) * dist
	local cz = math.sin(angle) * dist
	local waterY = terrainHeight(cx, cz) + 0.5
	pondXZ = Vector3.new(cx, waterY, cz)
	local terrain = workspace.Terrain
	-- Carve a bowl, then fill the lower part with water.
	terrain:FillCylinder(CFrame.new(cx, waterY, cz), W.PondRadius + 2, 6, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(cx, waterY - 1, cz), W.PondRadius, 2, Enum.Material.Water)
	for i = 1, 10 do
		local a = (i / 10) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local rx = cx + math.cos(a) * (W.PondRadius + 1.5)
		local rz = cz + math.sin(a) * (W.PondRadius + 1.5)
		local s = rng:NextNumber(1.2, 2.4)
		makePart(generated, Enum.PartType.Ball, Vector3.new(s, s * 0.7, s),
			CFrame.new(rx, terrainHeight(rx, rz) + s * 0.2, rz), STONE_COLOR, Enum.Material.Slate)
	end
	generated:SetAttribute("PondX", cx)
	generated:SetAttribute("PondY", waterY)
	generated:SetAttribute("PondZ", cz)
end

local function buildCampsite()
	-- Starter cabin + unlit fire pit + crates near the spawn platform.
	-- Positions are fixed by design (guaranteed starter layout, not RNG).
	makeCabin(campsiteFolder, "StarterCabin", 17, 0, -13, math.rad(25), false)
	local pit = makeCamp(campsiteFolder, "CampfirePit", 7, 0, 7, 0)
	pit:SetAttribute("Unlit", true)
	makeSupplyCache(campsiteFolder, "StarterCrates", 11, 0, -4, math.rad(-30))
	-- Starter pickups (Phase 5): food + basic resources by the campfire,
	-- so the interaction/inventory loop is testable from minute one.
	InteractionService.CreatePickup(campsiteFolder, "berry", 3, Vector3.new(4, 0, -5), 20)
	InteractionService.CreatePickup(campsiteFolder, "berry", 2, Vector3.new(-3, 0, -8), 140)
	InteractionService.CreatePickup(campsiteFolder, "wood", 2, Vector3.new(-6, 0, 9), 70)
	InteractionService.CreatePickup(campsiteFolder, "stone", 1, Vector3.new(12, 0, 9), 0)
end

local function placeLandmarks()
	local rng = Random.new(WorldGen.chunkStreamSeed(worldSeed, 0, 0, WorldGen.Stream.Landmarks))
	local placed = 0
	for slot, poiType in ipairs(POI_PLAN) do
		local builder = POI_BUILDERS[poiType]
		local done = false
		for _ = 1, 200 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(W.PoiRingMinDistance, W.PoiRingMaxDistance)
			local x = math.cos(angle) * dist
			local z = math.sin(angle) * dist
			if WorldGen.isInsideWorld(x, z, W.WorldHalf, 24)
				and terrainSlope(x, z) < 3.5
				and (not pondXZ or WorldGen.distance2D(x, z, pondXZ.X, pondXZ.Z) > W.PondRadius + 18)
				and WorldGen.spacingOk(x, z, poiPositions, W.PoiMinSeparation) then
				local name = poiType .. slot
				local model = builder(landmarksFolder, name, x, terrainHeight(x, z), z, rng:NextNumber(0, math.pi * 2))
				model:SetAttribute("PoiType", poiType)
				table.insert(poiPositions, { X = x, Z = z })
				placed += 1
				done = true
				break
			end
		end
		if not done then
			warn(string.format("[WorldGen] POI slot %d (%s) could not be placed after 200 attempts", slot, poiType))
		end
	end
	return placed
end

-- Vegetation -----------------------------------------------------------------

local TRUNK_COLORS = {
	Color3.fromRGB(101, 67, 33),
	Color3.fromRGB(84, 55, 28),
	Color3.fromRGB(116, 78, 42),
}
local LEAF_COLORS = {
	Color3.fromRGB(52, 96, 44),
	Color3.fromRGB(64, 116, 52),
	Color3.fromRGB(44, 82, 38),
	Color3.fromRGB(76, 128, 58),
}

local function makeTree(parent, x, z, rng)
	local groundY = terrainHeight(x, z)
	local scale = rng:NextNumber(0.85, 1.4)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local pine = rng:NextNumber() < 0.45
	local model = Instance.new("Model")
	model.Name = "Tree"
	local trunkHeight = (pine and 7 or 5) * scale
	makePart(model, Enum.PartType.Cylinder, Vector3.new(trunkHeight, 1.1 * scale, 1.1 * scale),
		CFrame.new(x, groundY + trunkHeight / 2 - 0.5, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(90)),
		TRUNK_COLORS[rng:NextInteger(1, #TRUNK_COLORS)], Enum.Material.Wood)
	local leafColor = LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)]
	local topY = groundY + trunkHeight - 0.5
	if pine then
		for i = 1, 3 do
			local t = (i - 1) / 2
			local radius = (3.4 - t * 1.8) * scale
			makePart(model, Enum.PartType.Cylinder, Vector3.new(2.6 * scale, radius * 2, radius * 2),
				CFrame.new(x, topY + (i - 0.5) * 1.8 * scale, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(90)),
				leafColor, Enum.Material.LeafyGrass)
		end
	else
		for i = 1, 3 do
			local offset = Vector3.new(rng:NextNumber(-1.2, 1.2) * scale, rng:NextNumber(-0.4, 1.0) * scale, rng:NextNumber(-1.2, 1.2) * scale)
			local size = Vector3.new(rng:NextNumber(3.6, 5.2) * scale, rng:NextNumber(3.0, 4.2) * scale, rng:NextNumber(3.6, 5.2) * scale)
			makePart(model, Enum.PartType.Ball, size,
				CFrame.new(Vector3.new(x, topY + 1.4 * scale, z) + offset) * CFrame.Angles(0, yaw, 0),
				leafColor, Enum.Material.LeafyGrass)
		end
	end
	model.Parent = parent
end

local function scatterVegetation()
	local chunkCount = (W.WorldHalf * 2) / W.ChunkSize
	local firstChunk = -W.WorldHalf / W.ChunkSize
	local placedTrees = 0
	local placedRocks = 0
	local placedBushes = 0
	for ci = firstChunk, firstChunk + chunkCount - 1 do
		for cj = firstChunk, firstChunk + chunkCount - 1 do
			local originX = -W.WorldHalf + (ci - firstChunk) * W.ChunkSize
			local originZ = -W.WorldHalf + (cj - firstChunk) * W.ChunkSize
			local rng = Random.new(WorldGen.chunkStreamSeed(worldSeed, ci, cj, WorldGen.Stream.Vegetation))

			for _ = 1, W.TreeAttemptsPerChunk do
				local x = originX + rng:NextNumber(0, W.ChunkSize)
				local z = originZ + rng:NextNumber(0, W.ChunkSize)
				if WorldGen.distance2D(x, z, 0, 0) > W.CampsiteBlendRadius + 6
					and (not pondXZ or WorldGen.distance2D(x, z, pondXZ.X, pondXZ.Z) > W.PondRadius + 6)
					and WorldGen.isInsideWorld(x, z, W.WorldHalf, 16)
					and terrainSlope(x, z) < 3
					and WorldGen.spacingOk(x, z, treePositions, 8)
					and WorldGen.spacingOk(x, z, poiPositions, 12) then
					makeTree(vegetationFolder, x, z, rng)
					table.insert(treePositions, { X = x, Z = z })
					placedTrees += 1
				end
			end

			for _ = 1, W.RockAttemptsPerChunk do
				local x = originX + rng:NextNumber(0, W.ChunkSize)
				local z = originZ + rng:NextNumber(0, W.ChunkSize)
				if WorldGen.distance2D(x, z, 0, 0) > W.CampsiteBlendRadius
					and (not pondXZ or WorldGen.distance2D(x, z, pondXZ.X, pondXZ.Z) > W.PondRadius + 4)
					and WorldGen.spacingOk(x, z, poiPositions, 10) then
					local s = rng:NextNumber(1.2, 3.2)
					makePart(vegetationFolder, Enum.PartType.Ball,
						Vector3.new(s * rng:NextNumber(1, 1.6), s * 0.7, s),
						CFrame.new(x, terrainHeight(x, z) + s * 0.15, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
						STONE_COLOR, Enum.Material.Slate)
					placedRocks += 1
				end
			end

			for _ = 1, W.BushAttemptsPerChunk do
				local x = originX + rng:NextNumber(0, W.ChunkSize)
				local z = originZ + rng:NextNumber(0, W.ChunkSize)
				if WorldGen.distance2D(x, z, 0, 0) > W.CampsiteBlendRadius
					and (not pondXZ or WorldGen.distance2D(x, z, pondXZ.X, pondXZ.Z) > W.PondRadius + 4)
					and WorldGen.spacingOk(x, z, poiPositions, 10) then
					local s = rng:NextNumber(1.4, 2.6)
					makePart(vegetationFolder, Enum.PartType.Ball,
						Vector3.new(s, s * 0.75, s),
						CFrame.new(x, terrainHeight(x, z) + s * 0.3, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
						LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)], Enum.Material.LeafyGrass)
					placedBushes += 1
				end
			end
			task.wait()
		end
	end
	return placedTrees, placedRocks, placedBushes
end

local function validateWorld(poiPlaced, placedTrees)
	-- Campsite must be flat inside the flat radius.
	local flatOk = true
	for ring = 0, W.CampsiteFlatRadius, 8 do
		for k = 1, 8 do
			local a = (k / 8) * math.pi * 2
			if math.abs(terrainHeight(math.cos(a) * ring, math.sin(a) * ring)) > 0.01 then
				flatOk = false
			end
		end
	end
	local starterTrees = 0
	for _, pos in ipairs(treePositions) do
		if WorldGen.distance2D(pos.X, pos.Z, 0, 0) <= W.StarterResourceRadius then
			starterTrees += 1
		end
	end
	local poisOk = poiPlaced >= W.PoiMinPlaced
	local resourcesOk = starterTrees >= W.MinStarterTrees
	local passed = flatOk and poisOk and resourcesOk
	generated:SetAttribute("CampsiteFlatOk", flatOk)
	generated:SetAttribute("StarterTrees", starterTrees)
	generated:SetAttribute("PoiPlaced", poiPlaced)
	generated:SetAttribute("TreeCount", placedTrees)
	generated:SetAttribute("ValidationPassed", passed)
	if not passed then
		warn(string.format(
			"[WorldGen] validation FAILED (flat=%s pois=%d starterTrees=%d)",
			tostring(flatOk), poiPlaced, starterTrees))
	end
	return passed
end

local function resolveSeed()
	local devSettings = ReplicatedStorage:FindFirstChild("DevSettings")
	if devSettings then
		local override = Validate.number(devSettings:GetAttribute("WorldSeedOverride"), 1, 1e9)
		if override then
			return math.floor(override)
		end
	end
	return Random.new():NextInteger(1, 999999999)
end

function WorldGenerationService.Start()
	task.spawn(function()
		worldSeed = resolveSeed()
		noiseSeed = worldSeed % 100000

		generated = Instance.new("Folder")
		generated.Name = "GeneratedWorld"
		campsiteFolder = Instance.new("Folder")
		campsiteFolder.Name = "Campsite"
		landmarksFolder = Instance.new("Folder")
		landmarksFolder.Name = "Landmarks"
		vegetationFolder = Instance.new("Folder")
		vegetationFolder.Name = "Vegetation"
		campsiteFolder.Parent = generated
		landmarksFolder.Parent = generated
		vegetationFolder.Parent = generated
		generated:SetAttribute("WorldSeed", worldSeed)
		generated:SetAttribute("GeneratorVersion", W.GeneratorVersion)
		generated:SetAttribute("Ready", false)
		generated.Parent = workspace

		styleSpawnAndLighting()
		local columns = generateTerrain()
		makePond()
		buildCampsite()
		local poiPlaced = placeLandmarks()
		local trees, rocks, bushes = scatterVegetation()
		local passed = validateWorld(poiPlaced, trees)
		generated:SetAttribute("TerrainColumns", columns)
		generated:SetAttribute("RockCount", rocks)
		generated:SetAttribute("BushCount", bushes)
		generated:SetAttribute("Ready", true)

		print(string.format(
			"[ForgottenForest] WorldGen ready seed=%d gen=%d columns=%d pois=%d trees=%d rocks=%d bushes=%d validation=%s",
			worldSeed, W.GeneratorVersion, columns, poiPlaced, trees, rocks, bushes, tostring(passed)))
	end)
end

return WorldGenerationService
