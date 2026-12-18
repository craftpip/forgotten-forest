-- InventoryMath: pure inventory operations (MASTER_PLAN Phase 5).
-- No Roblox APIs. Inventory = { Capacity, HotbarSize, Slots } where
-- Slots[i] is false (empty) or { Id=string, Count=int }.
-- Slots 1..HotbarSize are the hotbar; the rest is backpack.
-- Snapshot encoding ("wood:3,-,berry:2,...") is the replicated wire
-- format published as a Player attribute by InventoryService.

local InventoryMath = {}

local function isPositiveInt(value)
	return type(value) == "number"
		and value == value
		and value > 0
		and value < 1e9
		and math.floor(value) == value
end

function InventoryMath.newInventory(capacity, hotbarSize)
	local slots = {}
	for i = 1, capacity do
		slots[i] = false
	end
	return { Capacity = capacity, HotbarSize = hotbarSize, Slots = slots }
end

function InventoryMath.countItem(inv, itemId)
	local total = 0
	for _, slot in ipairs(inv.Slots) do
		if slot and slot.Id == itemId then
			total = total + slot.Count
		end
	end
	return total
end

function InventoryMath.hasItem(inv, itemId, count)
	return InventoryMath.countItem(inv, itemId) >= count
end

-- How many of `count` would fit right now (existing stacks first).
function InventoryMath.spaceFor(inv, defs, itemId, count)
	local def = defs[itemId]
	if not def or not isPositiveInt(count) then
		return 0
	end
	local space = 0
	for _, slot in ipairs(inv.Slots) do
		if slot == false then
			space = space + def.StackLimit
		elseif slot.Id == itemId then
			space = space + def.StackLimit - slot.Count
		end
	end
	if space > count then
		return count
	end
	return space
end

function InventoryMath.canFit(inv, defs, itemId, count)
	return InventoryMath.spaceFor(inv, defs, itemId, count) >= count
end

-- Adds up to `count`; returns the amount actually added. Callers who
-- need all-or-nothing check canFit() first (handlers do).
function InventoryMath.addItem(inv, defs, itemId, count)
	local def = defs[itemId]
	if not def or not isPositiveInt(count) then
		return 0
	end
	local remaining = count
	for _, slot in ipairs(inv.Slots) do
		if remaining <= 0 then
			break
		end
		if slot and slot.Id == itemId and slot.Count < def.StackLimit then
			local take = math.min(def.StackLimit - slot.Count, remaining)
			slot.Count = slot.Count + take
			remaining = remaining - take
		end
	end
	for i, slot in ipairs(inv.Slots) do
		if remaining <= 0 then
			break
		end
		if not slot then
			local take = math.min(def.StackLimit, remaining)
			inv.Slots[i] = { Id = itemId, Count = take }
			remaining = remaining - take
		end
	end
	return count - remaining
end

-- Removes `count` from one slot. All-or-nothing: false + no change
-- when the slot lacks the items.
function InventoryMath.removeFromSlot(inv, slotIndex, count)
	if type(slotIndex) ~= "number" or math.floor(slotIndex) ~= slotIndex then
		return false
	end
	if slotIndex < 1 or slotIndex > inv.Capacity or not isPositiveInt(count) then
		return false
	end
	local slot = inv.Slots[slotIndex]
	if not slot or slot.Count < count then
		return false
	end
	slot.Count = slot.Count - count
	if slot.Count <= 0 then
		inv.Slots[slotIndex] = false
	end
	return true
end

-- Removes up to `count` spread across stacks; returns amounts removed.
function InventoryMath.removeItem(inv, itemId, count)
	if not isPositiveInt(count) then
		return 0
	end
	local remaining = count
	for i, slot in ipairs(inv.Slots) do
		if remaining <= 0 then
			break
		end
		if slot and slot.Id == itemId then
			local take = math.min(slot.Count, remaining)
			slot.Count = slot.Count - take
			remaining = remaining - take
			if slot.Count <= 0 then
				inv.Slots[i] = false
			end
		end
	end
	return count - remaining
end

function InventoryMath.encodeSnapshot(inv)
	local parts = {}
	for i = 1, inv.Capacity do
		local slot = inv.Slots[i]
		if slot then
			table.insert(parts, slot.Id .. ":" .. tostring(slot.Count))
		else
			table.insert(parts, "-")
		end
	end
	return table.concat(parts, ",")
end

-- Decode into a fresh slot array of the given capacity. Malformed
-- entries become empty slots (never trust the wire format).
function InventoryMath.decodeSnapshot(text, capacity)
	local slots = {}
	for i = 1, capacity do
		slots[i] = false
	end
	if type(text) ~= "string" then
		return slots
	end
	local index = 0
	for entry in string.gmatch(text, "[^,]+") do
		index = index + 1
		if index > capacity then
			break
		end
		local id, countText = string.match(entry, "^([%w_]+):(%d+)$")
		local count = tonumber(countText or "")
		if id and count and count > 0 and count < 100000 then
			slots[index] = { Id = id, Count = count }
		end
	end
	return slots
end

return InventoryMath
