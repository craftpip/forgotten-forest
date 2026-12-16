-- Map setup: styles the spawn box, generates uneven forest terrain around it,
-- and scatters trees/rocks/bushes. Runs once on the server at Play/start.
-- Terrain/forest only exist at runtime (not in Edit), which is fine for play.

local Lighting = game:GetService("Lighting")
local terrain = workspace.Terrain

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

Lighting.ClockTime = 13.5
Lighting.Brightness = 2.2
Lighting.Ambient = Color3.fromRGB(70, 72, 82)
Lighting.OutdoorAmbient = Color3.fromRGB(110, 120, 140)
Lighting.EnvironmentDiffuseScale = 0.45
Lighting.EnvironmentSpecularScale = 0.45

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

if not terrain:FindFirstChildOfClass("Clouds") then
	local clouds = Instance.new("Clouds")
	clouds.Density = 0.35
	clouds.Parent = terrain
end

-- Terrain ------------------------------------------------------------------
-- Square spawn clearing (matching the square spawn box) blends into rolling
-- noise hills, with higher rim mountains far out to bound the world.

local rng = Random.new(20261210)

local function terrainHeight(x, z)
	local d = math.max(math.abs(x), math.abs(z))
	local blend = math.clamp((d - 18) / 24, 0, 1)
	local smooth = blend * blend * (3 - 2 * blend)

	local height = 5 * math.noise(x * 0.015, z * 0.015, 7)
		+ 2.4 * math.noise(x * 0.045, z * 0.045, 13)
		+ 0.8 * math.noise(x * 0.12, z * 0.12, 29)
	height *= smooth

	if d > 135 then
		height += (d - 135) * 0.22
	end
	return height
end

local function terrainSlope(x, z)
	local h = terrainHeight(x, z)
	return math.abs(terrainHeight(x + 4, z) - h) + math.abs(terrainHeight(x, z + 4) - h)
end

terrain:Clear()

local WORLD_HALF = 170
local STEP = 4
local columnCount = 0
for gx = -WORLD_HALF, WORLD_HALF - STEP, STEP do
	for gz = -WORLD_HALF, WORLD_HALF - STEP, STEP do
		local x = gx + STEP / 2
		local z = gz + STEP / 2
		local top = terrainHeight(x, z)
		local bottom = -6
		local material = terrainSlope(x, z) > 2.4 and Enum.Material.Rock or Enum.Material.Grass
		terrain:FillBlock(
			CFrame.new(x, (bottom + top) / 2, z),
			Vector3.new(STEP, top - bottom, STEP),
			material
		)
		columnCount += 1
		if columnCount % 800 == 0 then
			task.wait()
		end
	end
end

-- Forest -------------------------------------------------------------------

local forest = Instance.new("Folder")
forest.Name = "Forest"

local trunkColors = {
	Color3.fromRGB(101, 67, 33),
	Color3.fromRGB(84, 55, 28),
	Color3.fromRGB(116, 78, 42),
}
local leafColors = {
	Color3.fromRGB(52, 96, 44),
	Color3.fromRGB(64, 116, 52),
	Color3.fromRGB(44, 82, 38),
	Color3.fromRGB(76, 128, 58),
}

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

-- Climb tower --------------------------------------------------------------
-- Very long spiral climb made of random objects: jump object-to-object from
-- the ground (crate/barrel/chair/table/tire/rock/bookshelf/washer/mushroom)
-- up to the finish pad at the top. Neon checkpoint platforms every 8 objects
-- only record progress; they never move you or change your respawn point.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local tower = Instance.new("Folder")
tower.Name = "ClimbTower"

local TOWER_CENTER = Vector3.new(26, 0, -10)
local LEVELS = 64
local LEVEL_HEIGHT = 5.0
local TOWER_RADIUS = 4.6

local checkpointPads = {}
local killPads = {}

local woodColors = {
	Color3.fromRGB(150, 100, 60),
	Color3.fromRGB(120, 78, 44),
	Color3.fromRGB(168, 118, 72),
}
local fabricColors = {
	Color3.fromRGB(198, 64, 64),
	Color3.fromRGB(64, 120, 214),
	Color3.fromRGB(64, 178, 84),
	Color3.fromRGB(238, 178, 42),
	Color3.fromRGB(150, 84, 210),
}
local metalColors = {
	Color3.fromRGB(150, 154, 160),
	Color3.fromRGB(120, 126, 134),
	Color3.fromRGB(96, 102, 110),
}

-- First object's top sits one crate-height above the terrain at the tower
-- base, so the climb starts from the ground (walk up to it, jump on).
local FIRST_XZ = Vector3.new(TOWER_CENTER.X, 0, TOWER_CENTER.Z + TOWER_RADIUS)
local BASE_TOP = terrainHeight(FIRST_XZ.X, FIRST_XZ.Z) + 2.8

local function levelTop(i)
	local ang = math.rad(i * 30 + math.floor(i / 8) * 35)
	return Vector3.new(
		TOWER_CENTER.X + math.sin(ang) * TOWER_RADIUS,
		BASE_TOP + i * LEVEL_HEIGHT,
		TOWER_CENTER.Z + math.cos(ang) * TOWER_RADIUS
	), ang
end

local function makeRandomObject(i)
	local topPos, ang = levelTop(i)
	local yaw = ang + rng:NextNumber(-0.25, 0.25)
	local kind = if i == 0 then 1 else rng:NextInteger(1, 9)

	local model = Instance.new("Model")
	model.Name = "Obj" .. i

	local base = CFrame.new(topPos) * CFrame.Angles(0, yaw, 0)
	local function part(shape, size, offset, color, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		return makePart(model, shape, size, cf, color, material)
	end

	local wood = woodColors[rng:NextInteger(1, #woodColors)]
	local fabric = fabricColors[rng:NextInteger(1, #fabricColors)]
	local metal = metalColors[rng:NextInteger(1, #metalColors)]
	local darkWood = Color3.fromRGB(84, 55, 28)
	local spinZ = CFrame.Angles(0, 0, math.rad(90))

	if kind == 1 then
		-- Crate stack with a rimmed top.
		part(Enum.PartType.Block, Vector3.new(3.4, 2.8, 3.4), Vector3.new(0, -1.4, 0), wood, Enum.Material.Wood)
		part(Enum.PartType.Block, Vector3.new(3.7, 0.35, 3.7), Vector3.new(0, -0.18, 0), darkWood, Enum.Material.Wood)
		part(Enum.PartType.Block, Vector3.new(3.5, 0.5, 0.25), Vector3.new(0, -1.4, 1.72), darkWood, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(32)))
		part(Enum.PartType.Block, Vector3.new(3.5, 0.5, 0.25), Vector3.new(0, -1.4, 1.72), darkWood, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(-32)))
	elseif kind == 2 then
		-- Barrel with metal bands.
		part(Enum.PartType.Cylinder, Vector3.new(2.9, 2.8, 2.8), Vector3.new(0, -1.4, 0), wood, Enum.Material.Wood, spinZ)
		for _, bandY in ipairs({ -0.8, -2.0 }) do
			part(Enum.PartType.Cylinder, Vector3.new(0.3, 3.0, 3.0), Vector3.new(0, bandY, 0), metal, Enum.Material.Metal, spinZ)
		end
	elseif kind == 3 then
		-- Chair: seat is the landing, backrest behind.
		part(Enum.PartType.Block, Vector3.new(3, 0.4, 3), Vector3.new(0, -0.2, 0), fabric, Enum.Material.SmoothPlastic)
		part(Enum.PartType.Block, Vector3.new(3, 2.6, 0.4), Vector3.new(0, -1.7, -1.3), fabric, Enum.Material.SmoothPlastic)
		for _, sx in ipairs({ -1.2, 1.2 }) do
			for _, sz in ipairs({ -1.2, 1.2 }) do
				part(Enum.PartType.Block, Vector3.new(0.35, 2.2, 0.35), Vector3.new(sx, -1.5, sz), darkWood, Enum.Material.Wood)
			end
		end
	elseif kind == 4 then
		-- Table.
		part(Enum.PartType.Block, Vector3.new(4.2, 0.4, 3.4), Vector3.new(0, -0.2, 0), wood, Enum.Material.WoodPlanks)
		for _, sx in ipairs({ -1.8, 1.8 }) do
			for _, sz in ipairs({ -1.4, 1.4 }) do
				part(Enum.PartType.Block, Vector3.new(0.4, 2.8, 0.4), Vector3.new(sx, -1.8, sz), darkWood, Enum.Material.Wood)
			end
		end
	elseif kind == 5 then
		-- Tire stack.
		for j = 1, 2 do
			part(Enum.PartType.Cylinder, Vector3.new(0.9, 3.2, 3.2), Vector3.new(0, -0.45 - (j - 1) * 0.95, 0), Color3.fromRGB(36, 38, 42), Enum.Material.SmoothPlastic, spinZ)
		end
		part(Enum.PartType.Cylinder, Vector3.new(0.15, 1.3, 1.3), Vector3.new(0, 0.02, 0), Color3.fromRGB(16, 16, 18), Enum.Material.SmoothPlastic, spinZ)
	elseif kind == 6 then
		-- Rock with a flattened landing top.
		part(Enum.PartType.Ball, Vector3.new(4, 3, 4), Vector3.new(0, -1.5, 0), Color3.fromRGB(112, 112, 118), Enum.Material.Slate)
		part(Enum.PartType.Block, Vector3.new(2.6, 0.5, 2.6), Vector3.new(0, -0.25, 0), Color3.fromRGB(124, 124, 130), Enum.Material.Slate)
	elseif kind == 7 then
		-- Bookshelf with colorful spines.
		part(Enum.PartType.Block, Vector3.new(3.6, 3.4, 1.3), Vector3.new(0, -1.7, 0), darkWood, Enum.Material.Wood)
		for shelf = 1, 3 do
			local bx = -1.35
			while bx < 1.3 do
				local bw = rng:NextNumber(0.35, 0.6)
				part(
					Enum.PartType.Block,
					Vector3.new(bw, 0.8, 0.25),
					Vector3.new(bx + bw / 2, -0.9 - (shelf - 1) * 1.05, 0.72),
					fabricColors[rng:NextInteger(1, #fabricColors)],
					Enum.Material.SmoothPlastic
				)
				bx += bw + 0.08
			end
		end
	elseif kind == 8 then
		-- Washing machine with a round door.
		part(Enum.PartType.Block, Vector3.new(3.2, 3, 2.6), Vector3.new(0, -1.5, 0), Color3.fromRGB(225, 228, 232), Enum.Material.Metal)
		part(Enum.PartType.Cylinder, Vector3.new(0.3, 1.8, 1.8), Vector3.new(0, -1.6, 1.35), Color3.fromRGB(36, 44, 56), Enum.Material.Glass, CFrame.Angles(0, math.rad(90), 0))
		part(Enum.PartType.Block, Vector3.new(1, 0.3, 0.3), Vector3.new(0.9, -0.35, 1.35), metal, Enum.Material.Metal)
	else
		-- Mushroom: stem with a wide cap to land on.
		part(Enum.PartType.Cylinder, Vector3.new(2.4, 1.4, 1.4), Vector3.new(0, -1.9, 0), Color3.fromRGB(238, 228, 200), Enum.Material.SmoothPlastic, spinZ)
		part(Enum.PartType.Ball, Vector3.new(4.6, 1.9, 4.6), Vector3.new(0, -0.95, 0), Color3.fromRGB(198, 44, 44), Enum.Material.SmoothPlastic)
		for spot = 1, 4 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(0.8, 1.8)
			part(
				Enum.PartType.Ball,
				Vector3.new(0.55, 0.3, 0.55),
				Vector3.new(math.cos(a) * r, -0.35, math.sin(a) * r),
				Color3.fromRGB(245, 245, 240),
				Enum.Material.SmoothPlastic
			)
		end
	end

	model.Parent = tower
	return model, topPos, ang
end

local checkpointIndex = 0
for i = 0, LEVELS - 1 do
	local _, topPos, ang = makeRandomObject(i)

	if i % 8 == 7 then
		checkpointIndex += 1
		local outward = Vector3.new(math.sin(ang), 0, math.cos(ang))
		local padXZ = topPos + outward * 6
		local pad = makePart(
			tower,
			Enum.PartType.Block,
			Vector3.new(9, 1, 7),
			CFrame.new(Vector3.new(padXZ.X, topPos.Y - 0.5, padXZ.Z)) * CFrame.Angles(0, ang, 0),
			Color3.fromRGB(85, 255, 120),
			Enum.Material.Neon
		)
		pad.Name = "Checkpoint" .. checkpointIndex
		pad:SetAttribute("Stage", checkpointIndex)
		CollectionService:AddTag(pad, "Checkpoint")
		table.insert(checkpointPads, pad)

		if checkpointIndex % 2 == 0 then
			local kill = makePart(
				tower,
				Enum.PartType.Block,
				Vector3.new(2, 0.5, 2),
				pad.CFrame * CFrame.new(Vector3.new(3, 0.75, 2)),
				Color3.fromRGB(255, 60, 50),
				Enum.Material.Neon
			)
			kill.Name = "KillBlock"
			table.insert(killPads, kill)
		end
	end
end

do
	local lastTop = levelTop(LEVELS - 1)
	checkpointIndex += 1
	local finish = makePart(
		tower,
		Enum.PartType.Cylinder,
		Vector3.new(1.2, 13, 13),
		CFrame.new(TOWER_CENTER.X, lastTop.Y + 4.2, TOWER_CENTER.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(255, 190, 40),
		Enum.Material.Neon
	)
	finish.Name = "Finish"
	finish:SetAttribute("Stage", checkpointIndex)
	CollectionService:AddTag(finish, "Checkpoint")
	table.insert(checkpointPads, finish)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.Parent = finish
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = "FINISH"
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(20, 20, 20)
	label.Parent = gui
end

tower.Parent = workspace

-- Height scoreboard ---------------------------------------------------------
-- Server tracks each player's max height reached (root Y above ground level),
-- publishes it in leaderstats, and renders the ranked top 8 on a physical
-- banner north of spawn so it is visible on arrival.

local maxHeight = {}

local bannerLabel = nil
do
	local bannerCenter = Vector3.new(0, 7, -20)
	for _, sideX in ipairs({ -6.2, 6.2 }) do
		makePart(
			workspace,
			Enum.PartType.Block,
			Vector3.new(0.8, 10, 0.8),
			CFrame.new(bannerCenter.X + sideX, 5, bannerCenter.Z),
			Color3.fromRGB(84, 55, 28),
			Enum.Material.Wood
		)
	end
	makePart(
		workspace,
		Enum.PartType.Block,
		Vector3.new(14.5, 0.8, 0.8),
		CFrame.new(bannerCenter.X, 10.2, bannerCenter.Z),
		Color3.fromRGB(84, 55, 28),
		Enum.Material.Wood
	)
	local board = makePart(
		workspace,
		Enum.PartType.Block,
		Vector3.new(14, 5, 0.6),
		CFrame.new(bannerCenter.X, bannerCenter.Y, bannerCenter.Z),
		Color3.fromRGB(24, 28, 36),
		Enum.Material.SmoothPlastic
	)
	board.Name = "ScoreboardBanner"

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.Parent = board
	bannerLabel = Instance.new("TextLabel")
	bannerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	bannerLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
	bannerLabel.Size = UDim2.new(0.8, 0, 0.82, 0)
	bannerLabel.BackgroundTransparency = 1
	bannerLabel.Font = Enum.Font.GothamBold
	bannerLabel.TextScaled = true
	bannerLabel.TextColor3 = Color3.fromRGB(245, 245, 240)
	bannerLabel.Text = "HEIGHT LEADERBOARD"
	bannerLabel.Parent = gui
end

local function refreshBanner()
	if not bannerLabel then
		return
	end
	local rows = {}
	for player, height in pairs(maxHeight) do
		table.insert(rows, { name = player.DisplayName, height = height })
	end
	table.sort(rows, function(a, b)
		return a.height > b.height
	end)

	local lines = { "HEIGHT LEADERBOARD" }
	if #rows == 0 then
		table.insert(lines, "No climbers yet")
	else
		for i = 1, math.min(8, #rows) do
			table.insert(lines, string.format("%d. %s - %d", i, rows[i].name, rows[i].height))
		end
	end
	bannerLabel.Text = table.concat(lines, "\n")
end

local function ensureLeaderstats(player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local heightValue = Instance.new("IntValue")
	heightValue.Name = "Height"
	heightValue.Value = maxHeight[player] or 0
	heightValue.Parent = stats
	stats.Parent = player
end

Players.PlayerAdded:Connect(ensureLeaderstats)
for _, player in ipairs(Players:GetPlayers()) do
	ensureLeaderstats(player)
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local changed = false
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.FloorMaterial ~= Enum.Material.Air then
				local height = math.max(0, math.floor(root.Position.Y) - 3)
				if height > (maxHeight[player] or 0) then
					maxHeight[player] = height
					changed = true
					local stats = player:FindFirstChild("leaderstats")
					local heightValue = stats and stats:FindFirstChild("Height")
					if heightValue then
						heightValue.Value = height
					end
				end
			end
		end
		if changed then
			refreshBanner()
		end
	end
end)

local stageOf = {}

for _, pad in ipairs(checkpointPads) do
	pad.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local stage = pad:GetAttribute("Stage")
		if typeof(stage) ~= "number" then
			return
		end
		local current = stageOf[player] or 0
		if stage ~= current + 1 then
			return
		end

		stageOf[player] = stage
		player:SetAttribute("Stage", stage)

		if stage == #checkpointPads then
			player:SetAttribute("Finished", true)
			stageOf[player] = 0
			player:SetAttribute("Stage", 0)
		end
	end)
end

for _, pad in ipairs(killPads) do
	pad.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid:TakeDamage(100)
		end
	end)
end

-- Freedom: checkpoints only record progress (Stage attribute). They never
-- move the player, never change the respawn point, and falling to the ground
-- just lets you walk back and climb again. Death always respawns at the
-- initial SpawnLocation.

Players.PlayerRemoving:Connect(function(player)
	stageOf[player] = nil
	maxHeight[player] = nil
	refreshBanner()
end)

local function makeTree(x, z)
	local groundY = terrainHeight(x, z)
	local scale = rng:NextNumber(0.85, 1.4)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local pine = rng:NextNumber() < 0.45

	local model = Instance.new("Model")
	model.Name = "Tree"

	local trunkHeight = (pine and 7 or 5) * scale
	local trunkColor = trunkColors[rng:NextInteger(1, #trunkColors)]
	makePart(
		model,
		Enum.PartType.Cylinder,
		Vector3.new(trunkHeight, 1.1 * scale, 1.1 * scale),
		CFrame.new(x, groundY + trunkHeight / 2 - 0.5, z)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(0, 0, math.rad(90)),
		trunkColor,
		Enum.Material.Wood
	)

	local leafColor = leafColors[rng:NextInteger(1, #leafColors)]
	local topY = groundY + trunkHeight - 0.5
	if pine then
		for i = 1, 3 do
			local t = (i - 1) / 2
			local radius = (3.4 - t * 1.8) * scale
			makePart(
				model,
				Enum.PartType.Cylinder,
				Vector3.new(2.6 * scale, radius * 2, radius * 2),
				CFrame.new(x, topY + (i - 0.5) * 1.8 * scale, z)
					* CFrame.Angles(0, yaw, 0)
					* CFrame.Angles(0, 0, math.rad(90)),
				leafColor,
				Enum.Material.LeafyGrass
			)
		end
	else
		for i = 1, 3 do
			local offset = Vector3.new(
				rng:NextNumber(-1.2, 1.2) * scale,
				rng:NextNumber(-0.4, 1.0) * scale,
				rng:NextNumber(-1.2, 1.2) * scale
			)
			local size = Vector3.new(
				rng:NextNumber(3.6, 5.2) * scale,
				rng:NextNumber(3.0, 4.2) * scale,
				rng:NextNumber(3.6, 5.2) * scale
			)
			makePart(
				model,
				Enum.PartType.Ball,
				size,
				CFrame.new(Vector3.new(x, topY + 1.4 * scale, z) + offset)
					* CFrame.Angles(0, yaw, 0),
				leafColor,
				Enum.Material.LeafyGrass
			)
		end
	end

	model.Parent = forest
end

local placedTrees = {}
local function tryPlaceTree()
	local x = rng:NextNumber(-165, 165)
	local z = rng:NextNumber(-165, 165)
	if math.max(math.abs(x), math.abs(z)) < 22 then
		return false
	end
	if terrainSlope(x, z) > 3 then
		return false
	end
	if (Vector2.new(x, z) - Vector2.new(TOWER_CENTER.X, TOWER_CENTER.Z)).Magnitude < 20 then
		return false
	end
	for _, pos in ipairs(placedTrees) do
		if (Vector2.new(pos.X, pos.Z) - Vector2.new(x, z)).Magnitude < 7 then
			return false
		end
	end
	table.insert(placedTrees, Vector3.new(x, 0, z))
	makeTree(x, z)
	return true
end

local placed = 0
local attempts = 0
while placed < 160 and attempts < 1200 do
	attempts += 1
	if tryPlaceTree() then
		placed += 1
	end
end

-- Rocks and bushes ----------------------------------------------------------

for _ = 1, 45 do
	local x = rng:NextNumber(-165, 165)
	local z = rng:NextNumber(-165, 165)
	if math.max(math.abs(x), math.abs(z)) >= 20 then
		local groundY = terrainHeight(x, z)
		local s = rng:NextNumber(1.2, 3.2)
		makePart(
			forest,
			Enum.PartType.Ball,
			Vector3.new(s * rng:NextNumber(1, 1.6), s * 0.7, s),
			CFrame.new(x, groundY + s * 0.15, z)
				* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
			Color3.fromRGB(112, 112, 118),
			Enum.Material.Slate
		)
	end
end

for _ = 1, 70 do
	local x = rng:NextNumber(-165, 165)
	local z = rng:NextNumber(-165, 165)
	if math.max(math.abs(x), math.abs(z)) >= 19 then
		local groundY = terrainHeight(x, z)
		local s = rng:NextNumber(1.4, 2.6)
		makePart(
			forest,
			Enum.PartType.Ball,
			Vector3.new(s, s * 0.75, s),
			CFrame.new(x, groundY + s * 0.3, z)
				* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
			leafColors[rng:NextInteger(1, #leafColors)],
			Enum.Material.LeafyGrass
		)
	end
end

forest.Parent = workspace
