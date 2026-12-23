-- CampfireService (server, Phase 6): the campsite campfire.
-- Owns the unlit pit placed by WorldGenerationService at the campsite:
-- players add fuel (sticks first, then wood) through the pit prompt
-- (or AddCampfireFuel remote — identical handler), upgrading burns
-- inventory resources atomically, and a 1-second tick burns fuel down.
-- Permanent level is separate from remaining fuel: going out removes
-- protection but never erases upgrades. Protection queries
-- (IsProtected) are for enemy AI (Phase 8): lit fire hesitates
-- supernatural creatures inside its radius. All interactions are
-- server-validated (alive, distance, inventory, rate limit).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local CampfireMath = require(Shared:WaitForChild("Utilities"):WaitForChild("CampfireMath"))
local WeatherMath = require(Shared:WaitForChild("Utilities"):WaitForChild("WeatherMath"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))

local C = RunConfig.Campfire
local CampfireService = {}

local pit = nil -- Model (GeneratedWorld.Campsite.CampfirePit)
local pitRoot = nil -- BasePart at pit center (distance/prompts anchor)
local state = {
	fuel = 0,
	level = 1,
	lit = false,
}
local flameParts = {}
local fireLight = nil
local fireEmitter = nil
local fuelPrompt = nil
local upgradePrompt = nil
local lastActionAt = {} -- [Player] = os.clock()

local function publish()
	if not pit then
		return
	end
	pit:SetAttribute("FuelSeconds", math.floor(state.fuel))
	pit:SetAttribute("Level", state.level)
	pit:SetAttribute("Lit", state.lit)
	pit:SetAttribute("ProtectionRadius", CampfireMath.protectionRadius(state.level, C))
	pit:SetAttribute("LowFuel", state.lit and state.fuel < C.LowFuelWarningSeconds)
	if fuelPrompt then
		fuelPrompt.ActionText = state.lit and "Add Fuel" or "Light Campfire (add fuel)"
	end
end

local function setFlameVisible(visible)
	for _, part in ipairs(flameParts) do
		part.Transparency = visible and 0 or 1
	end
	if fireLight then
		fireLight.Enabled = visible
	end
	if fireEmitter then
		fireEmitter.Enabled = visible
	end
end

local function inRange(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not pitRoot then
		return false
	end
	return (root.Position - pitRoot.Position).Magnitude <= C.MaxDistance
end

local function rateLimited(player)
	local now = os.clock()
	local last = lastActionAt[player]
	if last and (now - last) < 0.25 then
		return true
	end
	lastActionAt[player] = now
	return false
end

local function attemptAddFuel(player)
	if not pit or rateLimited(player) or not inRange(player) then
		return false
	end
	-- Consume sticks first (cheap fuel), then wood.
	local itemId = nil
	local seconds = 0
	if InventoryService.CountItem(player, "stick") >= 1 then
		itemId, seconds = "stick", C.FuelPerStickSeconds
	elseif InventoryService.CountItem(player, "wood") >= 1 then
		itemId, seconds = "wood", C.FuelPerWoodSeconds
	else
		return false
	end
	if InventoryService.RemoveItemById(player, itemId, 1) < 1 then
		return false
	end
	local capacity = CampfireMath.capacityForLevel(state.level, C)
	state.fuel = CampfireMath.addFuel(state.fuel, seconds, capacity)
	state.lit = state.fuel > 0
	setFlameVisible(state.lit)
	publish()
	return true
end

local function attemptUpgrade(player)
	if not pit or rateLimited(player) or not inRange(player) then
		return false
	end
	local nextLevel = state.level + 1
	local cost = C.UpgradeCosts[nextLevel]
	if not cost then
		return false
	end
	local counts = {}
	for _, entry in ipairs(cost) do
		counts[entry.Id] = InventoryService.CountItem(player, entry.Id)
	end
	if not CampfireMath.canAfford(counts, cost) then
		return false
	end
	for _, entry in ipairs(cost) do
		InventoryService.RemoveItemById(player, entry.Id, entry.Count)
	end
	state.level = nextLevel
	publish()
	return true
end

local function buildFlameVisuals()
	local base = pitRoot.CFrame
	local function newPart(name, shape, size, offset, color, material)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape
		part.Size = size
		part.CFrame = base * CFrame.new(offset)
		part.Color = color
		part.Material = material
		part.Anchored = true
		part.CanCollide = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Transparency = 1
		part.Parent = pit
		return part
	end
	table.insert(flameParts, newPart("FlameOuter", Enum.PartType.Ball, Vector3.new(1.6, 2.6, 1.6), Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 120, 30), Enum.Material.Neon))
	table.insert(flameParts, newPart("FlameInner", Enum.PartType.Ball, Vector3.new(0.9, 1.7, 0.9), Vector3.new(0, 1.2, 0), Color3.fromRGB(255, 200, 80), Enum.Material.Neon))

	fireLight = Instance.new("PointLight")
	fireLight.Name = "CampfireLight"
	fireLight.Color = Color3.fromRGB(255, 150, 60)
	fireLight.Brightness = 2
	fireLight.Range = 30
	fireLight.Enabled = false
	fireLight.Parent = pitRoot

	local attachment = Instance.new("Attachment")
	attachment.Name = "FlameFx"
	attachment.Position = Vector3.new(0, 1, 0)
	attachment.Parent = pitRoot
	fireEmitter = Instance.new("ParticleEmitter")
	fireEmitter.Name = "Flames"
	fireEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fireEmitter.Rate = 24
	fireEmitter.Lifetime = NumberRange.new(0.4, 0.9)
	fireEmitter.Speed = NumberRange.new(2, 4)
	fireEmitter.SpreadAngle = Vector2.new(20, 20)
	fireEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(1, 3),
	})
	fireEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	fireEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 160, 70))
	fireEmitter.Enabled = false
	fireEmitter.Parent = attachment
end

local function buildPrompts()
	fuelPrompt = Instance.new("ProximityPrompt")
	fuelPrompt.Name = "FuelPrompt"
	fuelPrompt.ActionText = "Light Campfire (add fuel)"
	fuelPrompt.ObjectText = "Campfire"
	fuelPrompt.MaxActivationDistance = C.MaxDistance
	fuelPrompt.HoldDuration = 0.3
	fuelPrompt.RequiresLineOfSight = false
	fuelPrompt.Parent = pitRoot
	fuelPrompt.Triggered:Connect(function(player)
		attemptAddFuel(player)
	end)

	-- Sign post beside the pit carries the upgrade prompt.
	local signBase = pitRoot.CFrame * CFrame.new(2.8, 0, 2.2)
	local post = Instance.new("Part")
	post.Name = "UpgradeSign"
	post.Size = Vector3.new(0.4, 3.2, 0.4)
	post.CFrame = signBase * CFrame.new(0, 1.6, 0)
	post.Color = Color3.fromRGB(84, 55, 28)
	post.Material = Enum.Material.Wood
	post.Anchored = true
	post.TopSurface = Enum.SurfaceType.Smooth
	post.BottomSurface = Enum.SurfaceType.Smooth
	post.Parent = pit
	local board = Instance.new("Part")
	board.Name = "UpgradeBoard"
	board.Size = Vector3.new(2.2, 1.4, 0.25)
	board.CFrame = signBase * CFrame.new(0, 2.8, 0)
	board.Color = Color3.fromRGB(120, 80, 45)
	board.Material = Enum.Material.WoodPlanks
	board.Anchored = true
	board.TopSurface = Enum.SurfaceType.Smooth
	board.BottomSurface = Enum.SurfaceType.Smooth
	board.Parent = pit

	upgradePrompt = Instance.new("ProximityPrompt")
	upgradePrompt.Name = "UpgradePrompt"
	upgradePrompt.ActionText = "Upgrade Campfire"
	upgradePrompt.ObjectText = "Campfire Lv1"
	upgradePrompt.MaxActivationDistance = C.MaxDistance
	upgradePrompt.HoldDuration = 0.3
	upgradePrompt.RequiresLineOfSight = false
	upgradePrompt.Parent = board
	upgradePrompt.Triggered:Connect(function(player)
		if attemptUpgrade(player) and upgradePrompt then
			upgradePrompt.ObjectText = "Campfire Lv" .. tostring(state.level)
		end
	end)
end

function CampfireService.Init(fuelRemote, upgradeRemote)
	if fuelRemote then
		fuelRemote.OnServerEvent:Connect(function(player)
			attemptAddFuel(player)
		end)
	end
	if upgradeRemote then
		upgradeRemote.OnServerEvent:Connect(function(player)
			if attemptUpgrade(player) and upgradePrompt then
				upgradePrompt.ObjectText = "Campfire Lv" .. tostring(state.level)
			end
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		lastActionAt[player] = nil
	end)

	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		local campsite = generated:WaitForChild("Campsite")
		pit = campsite:WaitForChild("CampfirePit")
		-- Anchor distance/prompts on the pit's first BasePart.
		local pivotPart = pit.PrimaryPart
		if not pivotPart then
			for _, descendant in ipairs(pit:GetDescendants()) do
				if descendant:IsA("BasePart") then
					pivotPart = descendant
					break
				end
			end
		end
		pitRoot = pivotPart
		if not pitRoot then
			warn("[Campfire] CampfirePit has no BasePart anchor; service idle")
			return
		end
		buildFlameVisuals()
		buildPrompts()
		publish()
		print("[ForgottenForest] CampfireService ready (unlit, level 1, radius 30)")
	end)

	task.spawn(function()
		local lastTick = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			local dt = now - lastTick
			lastTick = now
			if pit and state.lit then
				local runFolder = ReplicatedStorage:FindFirstChild("GameRun")
				local weather = runFolder and runFolder:GetAttribute("Weather") or "Clear"
				local fuel, lit = CampfireMath.burn(state.fuel, dt * WeatherMath.burnMultiplier(weather))
				state.fuel = fuel
				if lit ~= state.lit then
					state.lit = lit
					setFlameVisible(lit)
				end
				publish()
			end
		end
	end)
end

-- Protection query for enemy AI / future services: true when a lit
-- campfire's radius covers the position. Level upgrades persist even
-- while unlit; protection does not.
function CampfireService.GetProtectionAt(position)
	if not pit or not pitRoot or not state.lit then
		return nil
	end
	local radius = CampfireMath.protectionRadius(state.level, C)
	local distance = (Vector3.new(position.X, 0, position.Z) - Vector3.new(pitRoot.Position.X, 0, pitRoot.Position.Z)).Magnitude
	if distance <= radius then
		return { Level = state.level, Radius = radius, Distance = distance }
	end
	return nil
end

function CampfireService.IsProtected(position)
	return CampfireService.GetProtectionAt(position) ~= nil
end

function CampfireService.GetPitPosition()
	return pitRoot and pitRoot.Position or nil
end

CampfireService.AttemptAddFuel = attemptAddFuel
CampfireService.AttemptUpgrade = attemptUpgrade

return CampfireService
