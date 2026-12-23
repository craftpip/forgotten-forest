-- WeatherService (server, Phase 14): daily weather + supply drops.
-- On each Daytime entry it rolls the day's weather (published as
-- GameRun attributes Weather/WeatherIntensity for TimeClient/
-- WeatherClient and the campfire burn multiplier) and may schedule a
-- parachute supply drop that lands as a loot container.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local WeatherMath = require(Shared:WaitForChild("Utilities"):WaitForChild("WeatherMath"))
local LootService = require(script.Parent:WaitForChild("LootService"))

local W = RunConfig.Weather
local WeatherService = {}

local INTENSITY = { Clear = 0, Rain = 0.6, Fog = 0.8, Wind = 0.4, Storm = 1 }

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0))
	return hit and hit.Position or nil
end

local function scheduleSupplyDrop(runFolder, rng)
	task.spawn(function()
		task.wait(rng:NextNumber(W.SupplyDropMinDelaySeconds, W.SupplyDropMaxDelaySeconds))
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(60, 160)
		local x = math.cos(angle) * dist
		local z = math.sin(angle) * dist
		local ground = groundAt(x, z)
		if not ground then
			return
		end
		local crate = Instance.new("Model")
		crate.Name = "SupplyDrop"
		local base = CFrame.new(x, 90, z)
		local box = Instance.new("Part")
		box.Shape = Enum.PartType.Block
		box.Size = Vector3.new(3, 3, 3)
		box.CFrame = base
		box.Color = Color3.fromRGB(130, 92, 52)
		box.Material = Enum.Material.WoodPlanks
		box.Anchored = true
		box.TopSurface = Enum.SurfaceType.Smooth
		box.BottomSurface = Enum.SurfaceType.Smooth
		box.Parent = crate
		local chute = Instance.new("Part")
		chute.Shape = Enum.PartType.Ball
		chute.Size = Vector3.new(9, 2, 9)
		chute.CFrame = base * CFrame.new(0, 4, 0)
		chute.Color = Color3.fromRGB(220, 120, 60)
		chute.Material = Enum.Material.Fabric
		chute.Anchored = true
		chute.CanCollide = false
		chute.Parent = crate
		crate.Parent = workspace

		local landY = ground.Y + 1.5
		while crate.PrimaryPart == nil and box.CFrame.Position.Y > landY do
			task.wait(0.1)
			if not crate.Parent then
				return
			end
			local newBase = CFrame.new(x, math.max(landY, box.CFrame.Position.Y - 2), z)
			box.CFrame = newBase
			chute.CFrame = newBase * CFrame.new(0, 4, 0)
		end
		local generated = workspace:FindFirstChild("GeneratedWorld")
		if generated then
			LootService.CreateLootContainer(generated, "supply_cache", Vector3.new(x, ground.Y, z), rng:NextNumber(0, 360))
			runFolder:SetAttribute("EncounterText", "A supply drop landed nearby!")
			runFolder:SetAttribute("EncounterStamp", os.time())
		end
		crate:Destroy()
	end)
end

function WeatherService.Init()
	task.spawn(function()
		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		local rng = Random.new()
		local lastPhase = nil
		while true do
			task.wait(0.5)
			local phase = runFolder:GetAttribute("State")
			if phase == "Daytime" and lastPhase ~= "Daytime" then
				local total = WeatherMath.totalWeight(W.Weights)
				local roll = rng:NextNumber(0, total)
				local weather = WeatherMath.pickWeather(roll, W.Weights)
				runFolder:SetAttribute("Weather", weather)
				runFolder:SetAttribute("WeatherIntensity", INTENSITY[weather] or 0)
				print(string.format("[ForgottenForest] Weather today: %s", weather))
				if rng:NextNumber() < W.SupplyDropChancePerDay then
					scheduleSupplyDrop(runFolder, rng)
				end
			end
			lastPhase = phase
		end
	end)
end

return WeatherService
