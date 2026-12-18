--[[
	Headless Phase 6 tests for CampfireMath + RunConfig.Campfire/Resources.

	Usage: lua5.4 tests/phase6_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local CampfireMath = assert(dofile(SRC .. "/Shared/Utilities/CampfireMath.lua"))
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local C = RunConfig.Campfire
local R = RunConfig.Resources

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. campfire config shape (plan 6.4)")
check(#C.LevelRadii == 6, "six campfire levels")
check(C.LevelRadii[1] == 30 and C.LevelRadii[6] == 110, "radii 30 -> 110 studs")
check(C.UpgradeCosts[2] ~= nil and C.UpgradeCosts[6] ~= nil, "upgrade costs defined for levels 2..6")
check(C.FuelPerWoodSeconds > C.FuelPerStickSeconds, "wood burns longer than a stick")
check(R.TreeWoodYield >= 1 and R.RockStoneYield >= 1 and R.BerryYield >= 1, "nodes yield resources")
check(R.TreeRespawnSeconds > 0 and R.RockRespawnSeconds > 0, "nodes respawn")

print("2. capacity / radius / fuel math")
check(CampfireMath.capacityForLevel(1, C) == 180, "level 1 capacity 180s")
check(CampfireMath.capacityForLevel(3, C) == 420, "capacity grows per level")
check(CampfireMath.protectionRadius(1, C) == 30, "level 1 radius 30")
check(CampfireMath.protectionRadius(99, C) == 110, "radius clamps at max level")
local fuel, added = CampfireMath.addFuel(0, 45, 180)
check(fuel == 45 and added == 45, "add wood-fuel to empty fire")
fuel, added = CampfireMath.addFuel(170, 45, 180)
check(fuel == 180 and added == 10, "fuel clamps at capacity")
fuel, added = CampfireMath.burn(45, 10)
check(fuel == 35, "burn subtracts seconds")
local _, lit = CampfireMath.burn(5, 10)
check(lit == false, "fire goes out at zero fuel")
local _, stillLit = CampfireMath.burn(5, 1)
check(stillLit == true, "fire stays lit above zero")

print("3. upgrade affordability is atomic")
local counts = { wood = 25, stone = 12, stick = 0 }
check(CampfireMath.canAfford(counts, C.UpgradeCosts[2]) == true, "can afford level 2")
check(CampfireMath.canAfford(counts, C.UpgradeCosts[3]) == false, "cannot afford level 3")
local after = CampfireMath.applyCost(counts, C.UpgradeCosts[2])
check(after ~= nil and after.wood == 5 and after.stone == 2, "cost deducted from the copy")
check(counts.wood == 25, "original counts untouched by applyCost")
check(CampfireMath.applyCost(counts, C.UpgradeCosts[6]) == nil, "unaffordable upgrade returns nil (no partial payment)")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
