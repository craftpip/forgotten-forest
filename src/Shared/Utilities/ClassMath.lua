-- ClassMath: pure class progression arithmetic (Phase 17).

local ClassMath = {}

local function finite(value, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return value
end

-- Level 1..10, one level per 100 XP.
function ClassMath.levelForXP(xp)
	local level = 1 + math.floor(math.max(0, finite(xp, 0)) / 100)
	if level > 10 then
		return 10
	end
	return level
end

-- Engineer building-cost discount: 20% off per entry, rounded up.
function ClassMath.discountedCost(count, isEngineer)
	local n = math.max(0, math.floor(finite(count, 0)))
	if isEngineer then
		n = math.ceil(n * 0.8)
	end
	return n
end

return ClassMath
