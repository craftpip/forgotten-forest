--[[
	Headless Phase 5 tests for ItemDefinitions + InventoryMath.

	Usage: lua5.4 tests/phase5_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
local Inv = assert(dofile(SRC .. "/Shared/Utilities/InventoryMath.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. ItemDefinitions are well-formed")
for id, def in pairs(Defs) do
	check(def.Id == id, id .. " Id matches its key")
	check(type(def.Name) == "string" and #def.Name > 0, id .. " has a display name")
	check(type(def.StackLimit) == "number" and def.StackLimit >= 1, id .. " stack limit sane")
	check(type(def.FoodValue) == "number", id .. " food value present")
	check(type(def.FuelValue) == "number", id .. " fuel value present (Phase 6 ready)")
end
check(Defs.berry.FoodValue > 0, "berries restore hunger")
check(Defs.wood.FuelValue > Defs.stick.FuelValue, "wood burns longer than sticks (Phase 6)")

print("2. add/stacking/capacity")
local inv = Inv.newInventory(13, 5)
check(Inv.addItem(inv, Defs, "wood", 30) == 30, "add 30 wood")
check(inv.Slots[1].Count == 30, "first slot holds the stack")
check(Inv.addItem(inv, Defs, "wood", 80) == 80, "add 80 more wood")
check(inv.Slots[1].Count == 99, "first stack caps at limit 99")
check(inv.Slots[2].Count == 11, "overflow spills to a new stack")
check(Inv.countItem(inv, "wood") == 110, "countItem totals stacks")
check(Inv.hasItem(inv, "wood", 110) == true, "hasItem true at exact total")
check(Inv.hasItem(inv, "wood", 111) == false, "hasItem false above total")
check(Inv.addItem(inv, Defs, "unknown_item", 5) == 0, "unknown item refused")
check(Inv.addItem(inv, Defs, "wood", 0) == 0, "zero count refused")
check(Inv.addItem(inv, Defs, "wood", -3) == 0, "negative count refused")
check(Inv.addItem(inv, Defs, "wood", 1.5) == 0, "fractional count refused")

print("3. capacity / canFit (atomic pickup precondition)")
local small = Inv.newInventory(2, 5)
Inv.addItem(small, Defs, "berry", 20)
check(Inv.canFit(small, Defs, "berry", 1) == true, "one berry fits (new stack)")
check(Inv.canFit(small, Defs, "berry", 20) == true, "full berry stack fits in empty slot")
check(Inv.canFit(small, Defs, "berry", 21) == false, "21 berries do not fit")
check(Inv.addItem(small, Defs, "berry", 20) == 20, "second stack fills last slot")
check(Inv.canFit(small, Defs, "berry", 1) == false, "full inventory refuses pickup")
check(Inv.addItem(small, Defs, "stone", 1) == 0, "add to full inventory adds nothing")

print("4. targeted removal (drop/eat one slot)")
local inv2 = Inv.newInventory(13, 5)
Inv.addItem(inv2, Defs, "berry", 5)
local before = Inv.encodeSnapshot(inv2)
check(Inv.removeFromSlot(inv2, 1, 6) == false, "removing more than stack fails")
check(Inv.encodeSnapshot(inv2) == before, "failed removal changes nothing (atomic)")
check(Inv.removeFromSlot(inv2, 1, 2) == true, "remove 2 from slot 1")
check(inv2.Slots[1].Count == 3, "stack decremented")
check(Inv.removeFromSlot(inv2, 1, 3) == true, "remove last 3")
check(inv2.Slots[1] == false, "emptied slot clears")
check(Inv.removeFromSlot(inv2, 99, 1) == false, "out-of-range slot refused")
check(Inv.removeFromSlot(inv2, 0, 1) == false, "slot 0 refused")
check(Inv.removeFromSlot(inv2, 1, 0) == false, "zero removal refused")

print("5. spread removal + snapshot round-trip")
local inv3 = Inv.newInventory(13, 5)
Inv.addItem(inv3, Defs, "stone", 150)
check(Inv.removeItem(inv3, "stone", 120) == 120, "spread removal across stacks")
check(Inv.countItem(inv3, "stone") == 30, "30 stone remain")
local text = Inv.encodeSnapshot(inv3)
local decoded = Inv.decodeSnapshot(text, 13)
local ok = true
for i = 1, 13 do
	local a, b = inv3.Slots[i], decoded[i]
	if (a == false) ~= (b == false) then ok = false end
	if a and (a.Id ~= b.Id or a.Count ~= b.Count) then ok = false end
end
check(ok, "snapshot round-trips slots exactly")
check(Inv.encodeSnapshot({ Capacity = 3, Slots = { { Id = "wood", Count = 2 }, false, { Id = "berry", Count = 1 } } }) == "wood:2,-,berry:1", "snapshot format is id:count per slot")
local junk = Inv.decodeSnapshot("garbage,,wood:abc,stone:-5,berry:3", 5)
-- gmatch skips the empty entry, so "berry:3" lands in slot 4; every
-- malformed entry becomes an empty slot and nothing crashes.
check(junk[1] == false and junk[2] == false and junk[3] == false
	and junk[4] ~= false and junk[4].Id == "berry" and junk[4].Count == 3,
	"malformed snapshot entries become empty, valid tail survives")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
