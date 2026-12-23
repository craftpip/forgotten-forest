--[[
	Headless Phase 17 tests for class definitions + ClassMath.

	Usage: lua5.4 tests/phase17_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local Classes = assert(dofile(SRC .. "/Shared/Config/ClassDefinitions.lua"))
local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
local ClassMath = assert(dofile(SRC .. "/Shared/Utilities/ClassMath.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. nine classes, kits resolve")
local count = 0
for id, def in pairs(Classes) do
	count = count + 1
	check(def.Id == id, id .. " id matches")
	check(def.Passive ~= nil and def.Name ~= nil, id .. " has passive/name")
	check(#def.Kit >= 1, id .. " has a starting kit")
	for _, entry in ipairs(def.Kit) do
		check(Defs[entry.Id] ~= nil, id .. " kit item exists: " .. entry.Id)
	end
end
check(count == 9, "exactly nine classes (plan list)")
check(Classes.lumberjack.Passive == "lumberjack" and Classes.defender.Passive == "defender", "passive hooks named")

print("2. XP levels + engineer discount")
check(ClassMath.levelForXP(0) == 1, "level 1 at 0 XP")
check(ClassMath.levelForXP(99) == 1 and ClassMath.levelForXP(100) == 2, "level boundary at 100 XP")
check(ClassMath.levelForXP(10000) == 10, "level caps at 10")
check(ClassMath.levelForXP(0 / 0) == 1, "NaN XP -> level 1")
check(ClassMath.discountedCost(10, true) == 8, "engineer pays 80%")
check(ClassMath.discountedCost(5, true) == 4, "engineer discount rounds up per entry")
check(ClassMath.discountedCost(5, false) == 5, "non-engineer pays full")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
