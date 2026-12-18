-- InteractionService (server, Phase 5): validated world interactions.
-- Phase 5 scope is item pickups (doors/containers/stations arrive with
-- their phases and plug into the same attempt pattern):
--   attemptPickup(player, model):
--     rate limit -> model is our pickup (ItemId attribute + defs) ->
--     not already claimed -> player alive -> SERVER distance check
--     (<= RunConfig.Inventory.PickupMaxDistance from the character
--     root to the pickup pivot) -> capacity pre-check -> claim flag ->
--     InventoryService.AddItemForPlayer -> destroy model.
-- The claim flag is set with no yields between check and set, and
-- Luau handlers run sequentially, so two players (or a prompt + a
-- forged remote) grabbing the same pickup cannot both succeed.
-- ProximityPrompt.Triggered reaches the server directly; the
-- PickupItem remote goes through the identical handler, so forged
-- remotes gain nothing — distance/claim/capacity are rechecked here.
-- Touched is never trusted for items.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local ItemDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("ItemDefinitions"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))

local InteractionService = {}

local inventoryService = nil
local lastAttemptAt = {} -- [Player] = os.clock()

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

local function attemptPickup(player, model)
	if not inventoryService then
		return false
	end
	local now = os.clock()
	local last = lastAttemptAt[player]
	if last and (now - last) < 0.15 then
		return false
	end
	lastAttemptAt[player] = now

	if typeof(model) ~= "Instance" or not model:IsA("Model") or not model.Parent then
		return false
	end
	local itemId = Validate.string(model:GetAttribute("ItemId"), 32)
	local def = itemId and ItemDefinitions[itemId] or nil
	if not def then
		return false
	end
	if model:GetAttribute("Claimed") == true then
		return false
	end
	local count = Validate.number(model:GetAttribute("Count"), 1, 999)
	if not count or math.floor(count) ~= count then
		return false
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then
		return false
	end
	local pivotPos = model:GetPivot().Position
	if (root.Position - pivotPos).Magnitude > RunConfig.Inventory.PickupMaxDistance then
		return false
	end

	-- Synchronous claim: no yield between check, flag and grant.
	model:SetAttribute("Claimed", true)
	if not inventoryService.AddItemForPlayer(player, itemId, count) then
		model:SetAttribute("Claimed", false)
		return false
	end
	model:Destroy()
	return true
end

local function registerPickup(model)
	local prompt = model:FindFirstChild("PickupPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Triggered:Connect(function(player)
			attemptPickup(player, model)
		end)
	end
end

-- Builds an anchored low-poly pickup model at a ground position.
-- yawDegrees is orientation around Y. Used by world generation
-- (starter pickups) and InventoryService drops. The ProximityPrompt
-- Triggered connection is wired once Init() has run; pickups created
-- before Init still work through the PickupItem remote handler.
function InteractionService.CreatePickup(parent, itemId, count, groundPos, yawDegrees)
	local def = ItemDefinitions[itemId]
	if not def then
		return nil
	end
	local rgb = def.Rgb
	local color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	local model = Instance.new("Model")
	model.Name = "Pickup_" .. itemId
	local base = CFrame.new(groundPos) * CFrame.Angles(0, math.rad(yawDegrees or 0), 0)
	local mainPart = nil

	local function p(shape, size, offset, partColor, material, rot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		local part = makePart(model, shape, size, cf, partColor, material)
		if not mainPart then
			mainPart = part
		end
		return part
	end

	if itemId == "berry" then
		mainPart = p(Enum.PartType.Ball, Vector3.new(1.7, 1.3, 1.7), Vector3.new(0, 0.9, 0), color, Enum.Material.LeafyGrass)
		for i = 1, 5 do
			local a = (i / 5) * math.pi * 2
			p(Enum.PartType.Ball, Vector3.new(0.35, 0.35, 0.35),
				Vector3.new(math.cos(a) * 0.7, 1.2 + (i % 2) * 0.3, math.sin(a) * 0.7),
				Color3.fromRGB(200, 50, 70), Enum.Material.SmoothPlastic)
		end
	elseif itemId == "wood" then
		mainPart = p(Enum.PartType.Cylinder, Vector3.new(2.6, 0.7, 0.7), Vector3.new(0, 0.45, 0), color, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(90)))
	elseif itemId == "stick" then
		mainPart = p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.28, 0.28), Vector3.new(0, 0.3, 0), color, Enum.Material.Wood, CFrame.Angles(0, math.rad(25), math.rad(90)))
		p(Enum.PartType.Cylinder, Vector3.new(2.2, 0.28, 0.28), Vector3.new(0.2, 0.45, 0.2), color, Enum.Material.Wood, CFrame.Angles(0, math.rad(-30), math.rad(90)))
	elseif itemId == "stone" then
		mainPart = p(Enum.PartType.Ball, Vector3.new(1.5, 1.1, 1.4), Vector3.new(0, 0.5, 0), color, Enum.Material.Slate)
	else -- raw_meat and anything else: simple slab
		mainPart = p(Enum.PartType.Ball, Vector3.new(1.4, 0.9, 1.1), Vector3.new(0, 0.5, 0), color, Enum.Material.SmoothPlastic)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupPrompt"
	prompt.ActionText = "Pickup"
	prompt.ObjectText = def.Name .. (count > 1 and (" x" .. tostring(count)) or "")
	prompt.MaxActivationDistance = RunConfig.Inventory.PickupMaxDistance
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = mainPart

	model:SetAttribute("ItemId", itemId)
	model:SetAttribute("Count", math.floor(count))
	model.WorldPivot = mainPart.CFrame
	model.Parent = parent

	if inventoryService then
		registerPickup(model)
	end
	return model
end

function InteractionService.Init(inventorySvc, pickupRemote)
	assert(inventorySvc, "InteractionService needs InventoryService")
	inventoryService = inventorySvc

	if pickupRemote then
		pickupRemote.OnServerEvent:Connect(function(player, rawModel)
			attemptPickup(player, rawModel)
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		lastAttemptAt[player] = nil
	end)
end

-- Exported for tests/future interactables sharing the validation path.
InteractionService.AttemptPickup = attemptPickup

return InteractionService
