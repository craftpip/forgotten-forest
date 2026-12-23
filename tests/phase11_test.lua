--[[
	Headless Phase 11 tests for zones + loot definitions.

	Usage: lua5.4 tests/phase11_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local WorldGen = assert(dofile(SRC .. "/Shared/Utilities/WorldGen.lua"))
local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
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

print("1. zones by distance")
check(WorldGen.zoneForDistance(0) == 1, "campsite is zone 1")
check(WorldGen.zoneForDistance(170) == 1, "zone 1 edge")
check(WorldGen.zoneForDistance(171) == 2, "dense forest zone 2")
check(WorldGen.zoneForDistance(300) == 3, "wetlands zone 3")
check(WorldGen.zoneForDistance(400) == 4, "frozen zone 4")
check(WorldGen.zoneForDistance(480) == 5, "corrupted zone 5")
check(WorldGen.zoneForDistance(900) == 6, "forbidden zone 6")

print("2. loot tables reference real items")
for containerType, def in pairs(Loot) do
	check(#def.Guaranteed >= 1, containerType .. " guarantees at least one item")
	check(#def.Rolls >= 3, containerType .. " has bonus rolls")
	for _, entry in ipairs(def.Guaranteed) do
		check(Defs[entry.Id] ~= nil, containerType .. " guaranteed " .. entry.Id .. " exists")
	end
	for _, entry in ipairs(def.Rolls) do
		check(Defs[entry.Id] ~= nil and entry.Weight > 0, containerType .. " roll " .. entry.Id .. " exists with weight")
	end
end
check(Loot.dungeon.Guaranteed[1].Id == "golden_fish", "dungeon guarantees golden fish")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
