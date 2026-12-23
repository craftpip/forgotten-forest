-- DungeonService (server, Phase 13): underground bunker + boss.
-- A sealed stone room far under the terrain near the fifth landmark,
-- entered by prompt teleport at its surface hatch. Inside waits the
-- Corrupted Alpha (scaled wolf boss): chase/bite normally, and a
-- telegraphed slam (1 s wind-up attribute, then AoE damage) on
-- cooldown. Its guaranteed loot sits in the room's dungeon cache.
-- Boss resets at dawn. Players teleport in/out only via prompts
-- (server-validated distance/alive), so the room stays sealed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local LootService = require(script.Parent:WaitForChild("LootService"))

local D = RunConfig.Dungeon
local DungeonService = {}

local roomCenter = Vector3.new(D.CenterX, D.CenterY, D.CenterZ)
local boss = nil -- {model, humanoid, root, attackReadyAt, slamReadyAt}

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

local function teleportPlayer(player, toPos, facePos)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Downed") == true or not root then
		return false
	end
	root.CFrame = CFrame.lookAt(toPos, facePos)
	return true
end

local function buildBoss(position)
	local model = Instance.new("Model")
	model.Name = "CorruptedAlpha"
	local base = CFrame.new(position)
	local fur = Color3.fromRGB(70, 62, 78)
	local root = nil
	local function p(shape, size, offset, color, material, rot, isRoot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		local part = makePart(model, shape, size, cf, color, material)
		part.Anchored = false
		part.CanCollide = not isRoot
		if isRoot then
			part.Name = "HumanoidRootPart"
			part.CanCollide = false
			root = part
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = part
			weld.Parent = root
		end
		return part
	end
	root = p(Enum.PartType.Block, Vector3.new(4, 4.2, 8.5), Vector3.new(0, 4.2, 0), fur, Enum.Material.SmoothPlastic, nil, true)
	p(Enum.PartType.Block, Vector3.new(3, 2.8, 3.2), Vector3.new(0, 6.4, -5), fur, Enum.Material.SmoothPlastic)
	p(Enum.PartType.Block, Vector3.new(1.8, 1.5, 2.5), Vector3.new(0, 5.7, -7.4), Color3.fromRGB(52, 46, 60), Enum.Material.SmoothPlastic)
	for _, sx in ipairs({ -1.1, 1.1 }) do
		p(Enum.PartType.Block, Vector3.new(0.75, 1.2, 0.75), Vector3.new(sx, 8.2, -4.7), fur, Enum.Material.SmoothPlastic)
		p(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.3), Vector3.new(sx * 0.55, 6.8, -6.4), Color3.fromRGB(255, 60, 40), Enum.Material.Neon)
	end
	for _, sx in ipairs({ -1.35, 1.35 }) do
		for _, sz in ipairs({ -3, 3 }) do
			p(Enum.PartType.Cylinder, Vector3.new(3.6, 0.8, 0.8), Vector3.new(sx, 1.7, sz), fur, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
		end
	end
	p(Enum.PartType.Cylinder, Vector3.new(4.4, 0.9, 0.9), Vector3.new(0, 5, 5.4), fur, Enum.Material.SmoothPlastic, CFrame.Angles(math.rad(55), 0, 0))

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = D.BossHealth
	humanoid.Health = D.BossHealth
	humanoid.WalkSpeed = D.BossSpeed
	humanoid.HipHeight = 2.8
	humanoid.DisplayName = "Corrupted Alpha"
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.Parent = model
	model:SetAttribute("Species", "CorruptedAlpha")
	model.Parent = workspace
	return model, humanoid, root
end

local function runBoss()
	while boss and boss.model.Parent and boss.humanoid.Health > 0 do
		local root = boss.root
		local nearest = nil
		local nearestDist = math.huge
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local rt = char and char:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and player:GetAttribute("Downed") ~= true and rt then
				local dist = (rt.Position - root.Position).Magnitude
				local flatToRoom = (Vector3.new(rt.Position.X, 0, rt.Position.Z) - Vector3.new(roomCenter.X, 0, roomCenter.Z)).Magnitude
				if flatToRoom < 40 and dist < nearestDist then
					nearestDist = dist
					nearest = { player = player, root = rt, distance = dist }
				end
			end
		end
		if nearest then
			local now = os.clock()
			if nearest.distance <= 10 and now >= boss.slamReadyAt then
				-- Telegraph, then slam.
				boss.slamReadyAt = now + D.BossAttackCooldownSeconds + D.BossSlamTelegraphSeconds
				boss.model:SetAttribute("Telegraph", true)
				task.wait(D.BossSlamTelegraphSeconds)
				if boss.model.Parent and boss.humanoid.Health > 0 then
					boss.model:SetAttribute("Telegraph", false)
					if nearest.distance <= 7 then
						SurvivalService.ApplyDamage(nearest.player, D.BossSlamDamage)
						nearest.root.AssemblyLinearVelocity += Vector3.new(0, 18, 0)
					end
				end
			elseif nearest.distance <= 4 and now >= boss.attackReadyAt then
				boss.attackReadyAt = now + D.BossAttackCooldownSeconds
				SurvivalService.ApplyDamage(nearest.player, D.BossBiteDamage)
			else
				boss.humanoid:MoveTo(nearest.root.Position)
			end
		end
		task.wait(0.25)
	end
end

local function spawnBoss()
	local position = roomCenter + Vector3.new(0, 8, 0)
	local model, humanoid, root = buildBoss(position)
	boss = {
		model = model,
		humanoid = humanoid,
		root = root,
		attackReadyAt = 0,
		slamReadyAt = 0,
	}
	humanoid.HealthChanged:Connect(function(newHealth)
		if newHealth <= 0 and boss then
			local dead = boss
			boss = nil
			task.spawn(function()
				task.wait(2)
				if dead.model then
					dead.model:Destroy()
				end
			end)
		end
	end)
	task.spawn(runBoss)
	return boss
end

local function buildRoom(generated)
	local folder = Instance.new("Folder")
	folder.Name = "Dungeon"
	folder.Parent = generated
	local stone = Color3.fromRGB(92, 90, 98)
	local size = D.RoomSize
	local cy = D.CenterY
	-- Floor, ceiling, 4 walls (room interior is hollow).
	makePart(folder, Enum.PartType.Block, Vector3.new(size + 4, 2, size + 4), CFrame.new(D.CenterX, cy - 6, D.CenterZ), stone, Enum.Material.Slate)
	makePart(folder, Enum.PartType.Block, Vector3.new(size + 4, 2, size + 4), CFrame.new(D.CenterX, cy + 7, D.CenterZ), stone, Enum.Material.Slate)
	for _, side in ipairs({ -1, 1 }) do
		makePart(folder, Enum.PartType.Block, Vector3.new(size + 4, 12, 2), CFrame.new(D.CenterX, cy, D.CenterZ + side * (size / 2 + 1)), stone, Enum.Material.Slate)
		makePart(folder, Enum.PartType.Block, Vector3.new(2, 12, size + 4), CFrame.new(D.CenterX + side * (size / 2 + 1), cy, D.CenterZ), stone, Enum.Material.Slate)
	end
	-- Pillars for cover.
	for _, ox in ipairs({ -6, 6 }) do
		for _, oz in ipairs({ -6, 6 }) do
			makePart(folder, Enum.PartType.Block, Vector3.new(2.5, 12, 2.5), CFrame.new(D.CenterX + ox, cy, D.CenterZ + oz), Color3.fromRGB(110, 106, 114), Enum.Material.Slate)
		end
	end
	-- Guaranteed dungeon loot in the far corner.
	LootService.CreateLootContainer(generated, "dungeon", Vector3.new(D.CenterX - size / 2 + 4, cy - 5, D.CenterZ - size / 2 + 4), 0)
	-- Exit ladder back to the surface hatch.
	local ladder = makePart(folder, Enum.PartType.Block, Vector3.new(2, 10, 0.5), CFrame.new(D.CenterX, cy + 1, D.CenterZ + size / 2 - 0.5), Color3.fromRGB(96, 68, 40), Enum.Material.Wood)
	local exitPrompt = Instance.new("ProximityPrompt")
	exitPrompt.Name = "ExitPrompt"
	exitPrompt.ActionText = "Climb Out"
	exitPrompt.ObjectText = "Bunker Ladder"
	exitPrompt.MaxActivationDistance = 12
	exitPrompt.HoldDuration = 0.3
	exitPrompt.RequiresLineOfSight = false
	exitPrompt.Parent = ladder
	exitPrompt.Triggered:Connect(function(player)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local rt = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and rt and (rt.Position - ladder.Position).Magnitude <= 14 then
			local landmarks = generated:FindFirstChild("Landmarks")
			local anchor = nil
			if landmarks then
				for _, poi in ipairs(landmarks:GetChildren()) do
					if poi.Name == "RuinedCabin5" then
						anchor = poi
						break
					end
				end
			end
			local surface = anchor and anchor:GetPivot().Position or Vector3.new(0, 10, 0)
			rt.CFrame = CFrame.new(surface + Vector3.new(6, 4, 6))
		end
	end)
	return folder
end

local function buildEntrance(generated)
	local landmarks = generated:WaitForChild("Landmarks")
	local anchor = nil
	for _, poi in ipairs(landmarks:GetChildren()) do
		if poi.Name == "RuinedCabin5" then
			anchor = poi
			break
		end
	end
	local surfacePos = anchor and anchor:GetPivot().Position or Vector3.new(0, 0, 0)
	local hit = workspace:Raycast(surfacePos + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0))
	local ground = hit and hit.Position or surfacePos
	local folder = Instance.new("Folder")
	folder.Name = "DungeonEntrance"
	folder.Parent = generated
	local base = CFrame.new(ground + Vector3.new(6, 0, 6))
	local hatch = makePart(folder, Enum.PartType.Block, Vector3.new(5, 0.5, 5), base * CFrame.new(0, 0.4, 0) * CFrame.Angles(math.rad(-35), 0, 0), Color3.fromRGB(96, 68, 40), Enum.Material.Wood)
	makePart(folder, Enum.PartType.Block, Vector3.new(5.6, 0.6, 5.6), base * CFrame.new(0, 0.15, 0), Color3.fromRGB(112, 112, 118), Enum.Material.Slate)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EnterPrompt"
	prompt.ActionText = "Enter Bunker"
	prompt.ObjectText = "Collapsed Bunker"
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0.3
	prompt.RequiresLineOfSight = false
	prompt.Parent = hatch
	local insidePos = roomCenter + Vector3.new(0, 6, 0)
	prompt.Triggered:Connect(function(player)
		if teleportPlayer(player, insidePos, roomCenter) then
			player:SetAttribute("QuestText", "Defeat the Corrupted Alpha.")
		end
	end)
	return hatch
end

function DungeonService.Init()
	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		buildRoom(generated)
		buildEntrance(generated)
		spawnBoss()
		print("[ForgottenForest] DungeonService ready (bunker + Corrupted Alpha)")

		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		local lastPhase = nil
		while true do
			task.wait(1)
			local phase = runFolder:GetAttribute("State")
			if phase == "Dawn" and lastPhase ~= "Dawn" then
				-- Boss resets at dawn (heal or respawn in its room).
				if boss and boss.model.Parent then
					boss.humanoid.Health = D.BossHealth
					boss.root.CFrame = CFrame.new(roomCenter + Vector3.new(0, 8, 0))
				else
					spawnBoss()
				end
			end
			lastPhase = phase
		end
	end)
end

DungeonService.GetBoss = function()
	return boss
end

return DungeonService
