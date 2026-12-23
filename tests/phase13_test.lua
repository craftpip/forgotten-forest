--[[
	Headless Phase 13 tests for raid/dungeon configuration.

	Usage: lua5.4 tests/phase13_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local Buildings = assert(dofile(SRC .. "/Shared/Config/BuildingDefinitions.lua"))
local Loot = assert(dofile(SRC .. "/Shared/Config/LootDefinitions.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. raid configuration")
check(RunConfig.Raids.RaiderCount >= 1, "raiders come in groups")
check(RunConfig.Raids.ChancePerNight > 0 and RunConfig.Raids.ChancePerNight <= 1, "raid chance is a probability")
check(RunConfig.Raids.RaiderHealth > 0, "raiders have health")

print("2. dungeon configuration")
check(RunConfig.Dungeon.BossHealth >= 300, "boss is a serious fight")
check(RunConfig.Dungeon.BossSlamDamage > RunConfig.Dungeon.BossBiteDamage, "slam out-damages bite (telegraph matters)")
check(Loot.dungeon ~= nil and #Loot.dungeon.Guaranteed >= 1, "dungeon loot guaranteed (boss reward cache exists)")

print("3. structures can be damaged")
for id, def in pairs(Buildings.Definitions) do
	check(type(def.Health) == "number" and def.Health > 0, id .. " has structure health")
end

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
