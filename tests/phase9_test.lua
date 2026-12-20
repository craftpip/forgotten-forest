--[[
	Headless Phase 9 tests for Recipe/Building definitions + CraftingMath.

	Usage: lua5.4 tests/phase9_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
local Recipes = assert(dofile(SRC .. "/Shared/Config/RecipeDefinitions.lua"))
local Buildings = assert(dofile(SRC .. "/Shared/Config/BuildingDefinitions.lua"))
local CraftingMath = assert(dofile(SRC .. "/Shared/Utilities/CraftingMath.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. recipes reference real items and sane tiers")
for id, recipe in pairs(Recipes) do
	check(recipe.Id == id, id .. " recipe id matches")
	check(Defs[recipe.Result.Id] ~= nil, id .. " result item exists: " .. recipe.Result.Id)
	check(recipe.Tier >= 1 and recipe.Tier <= 3, id .. " tier in 1..3")
	local costsOk = #recipe.Cost > 0
	for _, entry in ipairs(recipe.Cost) do
		if not Defs[entry.Id] or entry.Count < 1 then
			costsOk = false
		end
	end
	check(costsOk, id .. " costs reference real items")
end
check(Recipes.axe.Tier == 1 and Recipes.spear.Tier == 2 and Recipes.cooked_meat.Tier == 3, "tier progression campfire->bench->cooking station")
check(Defs.bandage.HealValue ~= nil and Defs.bandage.HealValue > 0, "bandage heals")
check(Defs.torch.Category == "Utility", "torch is utility (light source)")

print("2. buildings reference real items and have sizes")
for _, id in ipairs(Buildings.Order) do
	local def = Buildings.Definitions[id]
	check(def ~= nil, id .. " in Order exists in Definitions")
	if def then
		check(#def.Size == 3 and def.Size[1] > 0 and def.Size[2] > 0 and def.Size[3] > 0, id .. " size sane")
		local costsOk = #def.Cost > 0
		for _, entry in ipairs(def.Cost) do
			if not Defs[entry.Id] then
				costsOk = false
			end
		end
		check(costsOk, id .. " costs reference real items")
	end
end
check(Buildings.Definitions.crafting_bench ~= nil and Buildings.Definitions.cooking_station ~= nil, "tier 2/3 stations defined as buildings")

print("3. station tier + craft gate")
check(CraftingMath.maxStationTier(false, false, false) == 0, "no station -> tier 0")
check(CraftingMath.maxStationTier(true, false, false) == 1, "lit campfire -> tier 1")
check(CraftingMath.maxStationTier(true, true, false) == 2, "bench -> tier 2")
check(CraftingMath.maxStationTier(false, false, true) == 3, "cooking station -> tier 3")
local counts = { wood = 2, stone = 1, stick = 2 }
local ok, reason = CraftingMath.canCraft(Recipes.axe, 1, counts)
check(ok == true and reason == "ok", "axe craftable at campfire with materials")
ok, reason = CraftingMath.canCraft(Recipes.axe, 0, counts)
check(ok == false and reason == "station", "axe denied without station")
ok, reason = CraftingMath.canCraft(Recipes.spear, 1, { wood = 99, stone = 99, stick = 99 })
check(ok == false and reason == "station", "spear denied at tier 1 even with materials")
ok, reason = CraftingMath.canCraft(Recipes.axe, 1, { wood = 1 })
check(ok == false and reason == "materials", "axe denied without materials")
ok, reason = CraftingMath.canCraft(nil, 3, counts)
check(ok == false, "unknown recipe denied")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
