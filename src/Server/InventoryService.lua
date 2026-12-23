-- InventoryService (server, Phase 5): authoritative per-player
-- inventories (5-slot hotbar + 8 backpack slots = 13). Clients never
-- decide inventory outcomes: they send requests (DropItem/UseItem/
-- SelectSlot remotes) which are type-checked, range-checked and rate
-- limited here; the server mutates state and publishes a snapshot
-- string attribute (InventoryMath.encodeSnapshot) for HUD rendering.
-- Other services add items via AddItemForPlayer (all-or-nothing via
-- canFit pre-check), so two players grabbing the same pickup can
-- never duplicate it (see InteractionService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local ItemDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("ItemDefinitions"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local InventoryMath = require(Shared:WaitForChild("Utilities"):WaitForChild("InventoryMath"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local CAPACITY = (RunConfig.Inventory and RunConfig.Inventory.TotalSlots) or 13
local HOTBAR_SIZE = (RunConfig.Inventory and RunConfig.Inventory.HotbarSlots) or 5

local InventoryService = {}
local inventories = {} -- [Player] = { Inv=..., Selected=int }
local lastActionAt = {} -- [Player] = os.clock()

local function rateLimited(player)
	local now = os.clock()
	local last = lastActionAt[player]
	if last and (now - last) < 0.1 then
		return true
	end
	lastActionAt[player] = now
	return false
end

-- Torch light: a PointLight on the character while a torch is the
-- selected hotbar item (Phase 9). Managed server-side on selection.
local function applyTorchLight(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local existing = root:FindFirstChild("TorchLight")
	local state = inventories[player]
	local slot = state and state.Inv.Slots[state.Selected] or nil
	local wantTorch = slot ~= nil and slot.Id == "torch"
	if existing and not wantTorch then
		existing:Destroy()
	elseif wantTorch and not existing then
		local light = Instance.new("PointLight")
		light.Name = "TorchLight"
		light.Color = Color3.fromRGB(255, 170, 80)
		light.Brightness = 1.4
		light.Range = 20
		light.Parent = root
	end
end

local function publish(player)
	local state = inventories[player]
	if not state then
		return
	end
	player:SetAttribute("InventorySnapshot", InventoryMath.encodeSnapshot(state.Inv))
	player:SetAttribute("HotbarIndex", state.Selected)
end

local function parseSlotIndex(value, max)
	local n = Validate.number(value, 1, max)
	if not n or math.floor(n) ~= n then
		return nil
	end
	return n
end

function InventoryService.Init(remotes)
	assert(remotes.dropItem and remotes.useItem and remotes.selectSlot, "inventory remotes required")

	local function setupPlayer(player)
		if inventories[player] then
			return
		end
		local inv = InventoryMath.newInventory(CAPACITY, HOTBAR_SIZE)
		InventoryMath.addItem(inv, ItemDefinitions, "club", 1) -- Phase 7 starter weapon
		inventories[player] = {
			Inv = inv,
			Selected = 1,
		}
		publish(player)
		player.CharacterAdded:Connect(function()
			applyTorchLight(player)
		end)
	end

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(function(player)
		inventories[player] = nil
		lastActionAt[player] = nil
	end)

	-- Drop one stack portion as a world pickup in front of the player.
	remotes.dropItem.OnServerEvent:Connect(function(player, rawSlot, rawCount)
		local state = inventories[player]
		if not state or rateLimited(player) then
			return
		end
		local parsedSlot = parseSlotIndex(rawSlot, CAPACITY)
		local count = parsedSlot and parseSlotIndex(rawCount, 999) or nil
		if not parsedSlot or not count then
			return
		end
		local slot = state.Inv.Slots[parsedSlot]
		if not slot or slot.Count < count then
			return
		end
		local itemId = slot.Id
		if not InventoryMath.removeFromSlot(state.Inv, parsedSlot, count) then
			return
		end
		publish(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local dropped = workspace:FindFirstChild("DroppedItems")
			if not dropped then
				dropped = Instance.new("Folder")
				dropped.Name = "DroppedItems"
				dropped.Parent = workspace
			end
			local pos = root.Position + root.CFrame.LookVector * 4
			InteractionService.CreatePickup(dropped, itemId, count, Vector3.new(pos.X, root.Position.Y - 2, pos.Z), root.Orientation.Y)
		end
	end)

	-- Use/eat the selected stack (food restores hunger server-side).
	remotes.useItem.OnServerEvent:Connect(function(player, rawSlot)
		local state = inventories[player]
		if not state or rateLimited(player) then
			return
		end
		local index = parseSlotIndex(rawSlot, CAPACITY)
		if not index then
			return
		end
		local slot = state.Inv.Slots[index]
		if not slot then
			return
		end
		local def = ItemDefinitions[slot.Id]
		if not def then
			return
		end
		-- Food and healing both apply (cooked meals do both); the item
		-- is consumed only if at least one effect succeeded.
		local applied = false
		if def.FoodValue and def.FoodValue > 0 then
			applied = SurvivalService.AddHunger(player, def.FoodValue) ~= nil or applied
		end
		if def.HealValue and def.HealValue > 0 then
			local healAmount = def.HealValue
			if player:GetAttribute("ClassId") == "medic" then
				healAmount *= 1.5
			end
			applied = SurvivalService.Heal(player, healAmount) or applied
		end
		if not applied then
			return
		end
		InventoryMath.removeFromSlot(state.Inv, index, 1)
		publish(player)
	end)

	remotes.selectSlot.OnServerEvent:Connect(function(player, rawIndex)
		local state = inventories[player]
		if not state or rateLimited(player) then
			return
		end
		local index = parseSlotIndex(rawIndex, HOTBAR_SIZE)
		if not index then
			return
		end
		state.Selected = index
		publish(player)
		applyTorchLight(player)
	end)
end

-- For InteractionService / future gathering: add only if it all fits.
-- Returns true when the full count was added (and snapshot published).
function InventoryService.AddItemForPlayer(player, itemId, count)
	local state = inventories[player]
	if not state then
		return false
	end
	if not InventoryMath.canFit(state.Inv, ItemDefinitions, itemId, count) then
		return false
	end
	local added = InventoryMath.addItem(state.Inv, ItemDefinitions, itemId, count)
	if added ~= count then
		return false
	end
	publish(player)
	return true
end

function InventoryService.GetInventory(player)
	local state = inventories[player]
	return state and state.Inv or nil
end

function InventoryService.GetSelected(player)
	local state = inventories[player]
	return state and state.Selected or 1
end

-- Capacity/count queries for other services (gathering, campfire).
function InventoryService.CanFit(player, itemId, count)
	local state = inventories[player]
	if not state then
		return false
	end
	return InventoryMath.canFit(state.Inv, ItemDefinitions, itemId, count)
end

function InventoryService.CountItem(player, itemId)
	local state = inventories[player]
	if not state then
		return 0
	end
	return InventoryMath.countItem(state.Inv, itemId)
end

-- Removes items by id across stacks (crafting/campfire costs). Only
-- call after a canAfford check; returns the amount actually removed.
function InventoryService.RemoveItemById(player, itemId, count)
	local state = inventories[player]
	if not state then
		return 0
	end
	local removed = InventoryMath.removeItem(state.Inv, itemId, count)
	if removed > 0 then
		publish(player)
	end
	return removed
end

return InventoryService
