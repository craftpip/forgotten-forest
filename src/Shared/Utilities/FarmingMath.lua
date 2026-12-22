-- FarmingMath: pure farm growth arithmetic (Phase 10).
-- Growth stages: 0 = just planted (invisible), 1 = sprouting,
-- 2 = ready. Watering halves the remaining grow time (implemented by
-- the caller adjusting plantedAt; this module owns the stage math).

local FarmingMath = {}

function FarmingMath.effectiveGrowSeconds(baseSeconds, watered)
	if watered then
		return math.max(1, baseSeconds / 2)
	end
	return math.max(1, baseSeconds)
end

function FarmingMath.growthStage(elapsed, growSeconds)
	if type(elapsed) ~= "number" or elapsed ~= elapsed or elapsed < 0 then
		return 0
	end
	local total = math.max(1, growSeconds or 60)
	if elapsed >= total then
		return 2
	elseif elapsed >= total / 3 then
		return 1
	end
	return 0
end

function FarmingMath.isReady(elapsed, growSeconds)
	return FarmingMath.growthStage(elapsed, growSeconds) >= 2
end

-- Remaining fraction 0..1 (1 = just planted, 0 = ready).
function FarmingMath.growthProgress(elapsed, growSeconds)
	if type(elapsed) ~= "number" or elapsed ~= elapsed then
		return 1
	end
	local total = math.max(1, growSeconds or 60)
	local remaining = 1 - elapsed / total
	if remaining < 0 then
		return 0
	elseif remaining > 1 then
		return 1
	end
	return remaining
end

return FarmingMath
