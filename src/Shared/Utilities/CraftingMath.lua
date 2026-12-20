-- CraftingMath: pure crafting gate logic (Phase 9).
-- Station tier: 1 = lit campfire, 2 = crafting bench, 3 = cooking
-- station. Affordability reuses the same counts/cost shape as
-- CampfireMath.canAfford; this module adds the tier gate.

local CraftingMath = {}

function CraftingMath.maxStationTier(nearLitCampfire, nearBench, nearCookingStation)
	if nearCookingStation then
		return 3
	end
	if nearBench then
		return 2
	end
	if nearLitCampfire then
		return 1
	end
	return 0
end

-- Returns true, "ok" | false, reason string ("station" | "materials").
function CraftingMath.canCraft(recipe, stationTier, counts)
	if not recipe then
		return false, "unknown"
	end
	if stationTier < recipe.Tier then
		return false, "station"
	end
	for _, entry in ipairs(recipe.Cost) do
		if (counts[entry.Id] or 0) < entry.Count then
			return false, "materials"
		end
	end
	return true, "ok"
end

return CraftingMath
