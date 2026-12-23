-- QuestService (server, Phase 12): survivor rescues.
-- Four survivors are held at the first four landmark POIs, each
-- guarded by wolves. Flow per survivor (plan §12):
--   Talk (guards alive) -> objective: defeat guards
--   Talk (guards dead, needs bandage) -> consume bandage, stabilize
--   Escort: survivor follows the rescuer (pathfinding, throttled)
--   Deliver: reaching the campfire radius marks the rescue, increments
--   RescuedSurvivors on the GameRun folder (Phase 16 campaign bonus),
--   and the survivor settles at camp. All prompts server-validated.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local AnimalService = require(script.Parent:WaitForChild("AnimalService"))
local CampfireService = require(script.Parent:WaitForChild("CampfireService"))

local Q = RunConfig.Quests
local QuestService = {}

local NAMES = { "Mara", "Jonah", "Priya", "Tomas" }
local SKIN_TONES = {
	Color3.fromRGB(220, 180, 150),
	Color3.fromRGB(160, 115, 85),
	Color3.fromRGB(195, 150, 115),
	Color3.fromRGB(230, 195, 165),
}
local SHIRT_COLORS = {
	Color3.fromRGB(180, 90, 70),
	Color3.fromRGB(80, 110, 160),
	Color3.fromRGB(90, 140, 100),
	Color3.fromRGB(160, 140, 80),
}

local survivors = {} -- array of {name, model, humanoid, root, prompt, stage, rescuer, guards}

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

local function buildSurvivor(name, index, position, yaw)
	local model = Instance.new("Model")
	model.Name = "Survivor_" .. name
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	local skin = SKIN_TONES[index]
	local shirt = SHIRT_COLORS[index]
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
		p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.45, 0.45), Vector3.new(sx, 1.1, 0), Color3.fromRGB(70, 60, 80), Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
	end
	root = p(Enum.PartType.Block, Vector3.new(1.8, 2.6, 1.0), Vector3.new(0, 3.4, 0), shirt, Enum.Material.SmoothPlastic, nil, true)
	for _, sx in ipairs({ -1.25, 1.25 }) do
		p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.4, 0.4), Vector3.new(sx, 3.6, 0), shirt, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
	end
	p(Enum.PartType.Ball, Vector3.new(1.3, 1.4, 1.3), Vector3.new(0, 5.4, 0), skin, Enum.Material.SmoothPlastic)
	p(Enum.PartType.Block, Vector3.new(1.35, 0.5, 1.35), Vector3.new(0, 6.0, 0.08), Color3.fromRGB(90, 65, 40), Enum.Material.SmoothPlastic)

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.WalkSpeed = Q.FollowSpeed
	humanoid.HipHeight = 2
	humanoid.DisplayName = name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.Parent = model
	model.Parent = workspace
	return model, humanoid, root
end

local function moveAlongPath(survivor, targetPos)
	local humanoid = survivor.humanoid
	local root = survivor.root
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 6,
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
		if survivor.stage ~= "following" then
			return
		end
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(waypoint.Position)
		local started = os.clock()
		while os.clock() - started < 3 do
			if survivor.stage ~= "following" then
				return
			end
			if (root.Position - waypoint.Position).Magnitude < 3.5 then
				break
			end
			task.wait(0.15)
		end
	end
end

local function guardsAlive(survivor)
	for _, guard in ipairs(survivor.guards) do
		if guard.model.Parent and guard.humanoid.Health > 0 then
			return true
		end
	end
	return false
end

local function setObjective(player, text)
	if player then
		player:SetAttribute("QuestText", text)
	end
end

local function completeRescue(survivor)
	survivor.stage = "rescued"
	if survivor.prompt then
		survivor.prompt.Enabled = false
		survivor.prompt.ActionText = "Safe at camp"
	end
	survivor.humanoid.WalkSpeed = 6
	local pitPos = CampfireService.GetPitPosition()
	if pitPos then
		local spot = pitPos + Vector3.new(9, 2, -3)
		survivor.root.CFrame = CFrame.new(spot)
		survivor.humanoid:MoveTo(spot)
	end
	local runFolder = ReplicatedStorage:FindFirstChild("GameRun")
	if runFolder then
		local count = runFolder:GetAttribute("RescuedSurvivors") or 0
		runFolder:SetAttribute("RescuedSurvivors", count + 1)
	end
	setObjective(survivor.rescuer, "Rescued " .. survivor.name .. "! (+1 campaign day)")
	print(string.format("[ForgottenForest] %s rescued and brought to camp", survivor.name))
end

local function followerLoop(survivor)
	while survivor.stage == "following" do
		local rescuer = survivor.rescuer
		local char = rescuer and rescuer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 or rescuer:GetAttribute("Downed") == true then
			task.wait(1)
			continue
		end
		local pitPos = CampfireService.GetPitPosition()
		if pitPos then
			local flatSurvivor = Vector3.new(survivor.root.Position.X, 0, survivor.root.Position.Z)
			local flatPit = Vector3.new(pitPos.X, 0, pitPos.Z)
			if (flatSurvivor - flatPit).Magnitude <= Q.DeliveryRadius then
				completeRescue(survivor)
				return
			end
		end
		local dest = root.Position
		task.spawn(function()
			moveAlongPath(survivor, dest)
		end)
		task.wait(2)
	end
end

local function attemptInteract(player, survivor)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Downed") == true or not root then
		return false
	end
	if (root.Position - survivor.root.Position).Magnitude > 12 then
		return false
	end
	if survivor.stage == "waiting" then
		if guardsAlive(survivor) then
			setObjective(player, "Defeat the wolves holding " .. survivor.name .. " back!")
			return true
		end
		if InventoryService.CountItem(player, Q.RescueBandageItem) < 1 then
			setObjective(player, survivor.name .. " needs a Bandage to travel. Craft one at a lit campfire (2 berries).")
			return true
		end
		if InventoryService.RemoveItemById(player, Q.RescueBandageItem, 1) < 1 then
			return false
		end
		survivor.stage = "following"
		survivor.rescuer = player
		if survivor.prompt then
			survivor.prompt.Enabled = false
			survivor.prompt.ActionText = "Following you"
		end
		setObjective(player, "Bring " .. survivor.name .. " to the campfire!")
		task.spawn(function()
			followerLoop(survivor)
		end)
		return true
	end
	return false
end

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0))
	if hit then
		return hit.Position
	end
	return nil
end

function QuestService.Init()
	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		local landmarks = generated:WaitForChild("Landmarks")
		local pois = {}
		for _, poi in ipairs(landmarks:GetChildren()) do
			table.insert(pois, poi)
		end
		table.sort(pois, function(a, b)
			return a.Name < b.Name
		end)
		local rng = Random.new()
		for index = 1, math.min(Q.SurvivorCount, #pois) do
			local poi = pois[index]
			local name = NAMES[index]
			local poiPos = poi:GetPivot().Position
			local ground = groundAt(poiPos.X, poiPos.Z) or poiPos
			local model, humanoid, root = buildSurvivor(name, index, ground + Vector3.new(0, 3, 0), rng:NextNumber(0, math.pi * 2))
			local survivor = {
				name = name,
				model = model,
				humanoid = humanoid,
				root = root,
				stage = "waiting",
				rescuer = nil,
				guards = {},
				prompt = nil,
			}
			for g = 1, Q.GuardWolvesPerSurvivor do
				local angle = rng:NextNumber(0, math.pi * 2)
				local gx = ground.X + math.cos(angle) * rng:NextNumber(5, 9)
				local gz = ground.Z + math.sin(angle) * rng:NextNumber(5, 9)
				local gGround = groundAt(gx, gz)
				if gGround then
					local guard = AnimalService.SpawnAnimalAt("wolf", gGround + Vector3.new(0, 3, 0))
					if guard then
						table.insert(survivor.guards, guard)
					end
				end
			end
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "TalkPrompt"
			prompt.ActionText = "Talk"
			prompt.ObjectText = name
			prompt.MaxActivationDistance = 12
			prompt.HoldDuration = 0.4
			prompt.RequiresLineOfSight = false
			prompt.Parent = root
			survivor.prompt = prompt
			prompt.Triggered:Connect(function(player)
				attemptInteract(player, survivor)
			end)
			table.insert(survivors, survivor)
		end
		generated:SetAttribute("SurvivorCount", #survivors)
		print(string.format("[ForgottenForest] QuestService ready (%d survivors awaiting rescue)", #survivors))
	end)
end

QuestService.AttemptInteract = attemptInteract

return QuestService
