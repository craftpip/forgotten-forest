--[[
	Headless Phase 10 tests for food/fishing definitions + FarmingMath.

	Usage: lua5.4 tests/phase10_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
local Recipes = assert(dofile(SRC .. "/Shared/Config/RecipeDefinitions.lua"))
local FarmingMath = assert(dofile(SRC .. "/Shared/Utilities/FarmingMath.lua"))
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. food chain definitions")
check(Defs.raw_fish ~= nil and Defs.raw_fish.FoodValue > 0, "raw fish is food")
check(Defs.cooked_fish.FoodValue > Defs.raw_fish.FoodValue, "cooking fish improves food value")
check(Defs.cooked_meat.HealValue ~= nil and Defs.cooked_meat.HealValue > 0, "cooked meat also heals a little")
check(Defs.stew.FoodValue >= Defs.cooked_meat.FoodValue, "stew is the premium meal")
check(Defs.seeds ~= nil and Defs.seeds.StackLimit >= 20, "seeds stack")
check(Defs.fishing_rod.Category == "Utility", "rod is utility, not weapon")
check(Recipes.cooked_fish.Tier == 1 and Recipes.cooked_fish.Result.Id == "cooked_fish", "cooked fish at campfire tier 1")
check(Recipes.cooked_meat.Tier == 1, "cooked meat moved to campfire tier 1")
check(Recipes.stew.Tier == 3, "stew needs cooking station tier 3")
check(Recipes.fishing_rod.Tier == 2 and Recipes.fishing_rod.Cost[1].Id == "stick", "rod crafted at bench from sticks")
for id, recipe in pairs(Recipes) do
	check(Defs[recipe.Result.Id] ~= nil, id .. " result exists")
end

print("2. farming growth stages")
check(FarmingMath.growthStage(0, 60) == 0, "just planted stage 0")
check(FarmingMath.growthStage(10, 60) == 0, "early stage 0")
check(FarmingMath.growthStage(30, 60) == 1, "mid growth stage 1")
check(FarmingMath.growthStage(60, 60) == 2, "ready at full duration")
check(FarmingMath.growthStage(600, 60) == 2, "overripe stays ready")
check(FarmingMath.isReady(59, 60) == false and FarmingMath.isReady(60, 60) == true, "ready boundary exact")
check(FarmingMath.effectiveGrowSeconds(60, false) == 60, "unwatered takes full time")
check(FarmingMath.effectiveGrowSeconds(60, true) == 30, "watering halves grow time")
check(FarmingMath.growthProgress(0, 60) == 1 and FarmingMath.growthProgress(60, 60) == 0, "progress 1 -> 0")

print("3. fishing config")
local F = RunConfig.Fishing
check(F.MinWaitSeconds > 0 and F.MaxWaitSeconds > F.MinWaitSeconds, "catch wait window sane")
check(F.GoldenChance > 0 and F.GoldenChance < 0.5, "golden fish rare but possible")
check(RunConfig.WorldGen.PondRadius > 0, "pond configured")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
