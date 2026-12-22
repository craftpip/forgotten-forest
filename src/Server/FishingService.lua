-- FishingService (server, Phase 10): pond fishing.
-- WorldGenerationService carves the pond (attributes PondX/Y/Z on
-- GeneratedWorld); this service builds a dock on the campsite-facing
-- edge and owns the catch loop: prompt at the dock requires a
-- fishing rod, then a timed wait (3–7 s) after which the server
-- revalidates alive/not-downed/distance/rod/capacity and grants
-- raw_fish (rare golden_fish). Moving away cancels the catch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))

local F = RunConfig.Fishing
local W = RunConfig.WorldGen
local FishingService = {}

local dockPos = nil
local fishing = {} -- [Player] = { endsAt = number }

local function startFishing(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Downed") == true or not root then
		return false
	end
	if not dockPos or fishing[player] then
		return false
	end
	if (root.Position - dockPos).Magnitude > 14 then
		return false
	end
	if InventoryService.CountItem(player, "fishing_rod") < 1 then
		return false
	end
	local rng = Random.new()
	local duration = rng:NextNumber(F.MinWaitSeconds, F.MaxWaitSeconds)
	fishing[player] = { endsAt = os.clock() + duration }
	task.spawn(function()
		task.wait(duration)
		local active = fishing[player]
		fishing[player] = nil
		if not active then
			return -- cancelled/cleaned up
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local rt = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or hum.Health <= 0 or player:GetAttribute("Downed") == true or not rt then
			return
		end
		if (rt.Position - dockPos).Magnitude > 16 then
			return -- walked away: catch lost
		end
		if InventoryService.CountItem(player, "fishing_rod") < 1 then
			return
		end
		local itemId = "raw_fish"
		if rng:NextNumber() < F.GoldenChance then
			itemId = "golden_fish"
		end
		InventoryService.AddItemForPlayer(player, itemId, 1)
	end)
	return true
end

local function buildDock(generated)
	local pondX = generated:GetAttribute("PondX")
	local pondY = generated:GetAttribute("PondY")
	local pondZ = generated:GetAttribute("PondZ")
	if not pondX or not pondY or not pondZ then
		warn("[Fishing] pond attributes missing; fishing disabled")
		return
	end
	local pondCenter = Vector3.new(pondX, pondY, pondZ)
	local toCamp = Vector3.new(-pondX, 0, -pondZ)
	if toCamp.Magnitude < 0.1 then
		toCamp = Vector3.new(1, 0, 0)
	end
	toCamp = toCamp.Unit
	local yaw = math.atan2(-toCamp.X, -toCamp.Z)
	local dockCenter = pondCenter + toCamp * (W.PondRadius + 1)
	dockPos = Vector3.new(dockCenter.X, pondY + 1, dockCenter.Z)

	local model = Instance.new("Model")
	model.Name = "FishingDock"
	local base = CFrame.new(dockPos) * CFrame.Angles(0, yaw, 0)
	local function plank(size, offset, color)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Block
		part.Size = size
		part.CFrame = base * CFrame.new(offset)
		part.Color = color
		part.Material = Enum.Material.WoodPlanks
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		return part
	end
	local deck = plank(Vector3.new(3, 0.4, 7), Vector3.new(0, 0, 0), Color3.fromRGB(130, 95, 55))
	for _, sx in ipairs({ -1.2, 1.2 }) do
		for _, sz in ipairs({ -2.8, 2.8 }) do
			plank(Vector3.new(0.4, 2.4, 0.4), Vector3.new(sx, -1.2, sz), Color3.fromRGB(96, 68, 40))
		end
	end
	model.WorldPivot = deck.CFrame
	model.Parent = generated

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "FishPrompt"
	prompt.ActionText = "Fish"
	prompt.ObjectText = "Pond (needs Fishing Rod)"
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0.4
	prompt.RequiresLineOfSight = false
	prompt.Parent = deck
	prompt.Triggered:Connect(function(player)
		startFishing(player)
	end)
	generated:SetAttribute("FishingDockReady", true)
	print("[ForgottenForest] FishingService ready (pond dock built)")
end

function FishingService.Init()
	Players.PlayerRemoving:Connect(function(player)
		fishing[player] = nil
	end)
	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		buildDock(generated)
	end)
end

FishingService.StartFishing = startFishing

return FishingService
