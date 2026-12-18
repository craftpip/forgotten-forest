-- CombatMath: pure melee target-selection math (Phase 7).
-- No Roblox APIs. CombatService (server) builds candidate tables from
-- live characters and asks here which one a swing should hit, so the
-- range/cone rules are headless-testable. Line-of-sight and actual
-- damage remain server-side in CombatService.

local CombatMath = {}

-- Dot product of two already-normalized 2D facing/aim vectors is the
-- caller's job; here we just apply the cone bound.
function CombatMath.inCone(dot, minDot)
	if type(dot) ~= "number" or dot ~= dot then
		return false
	end
	return dot >= minDot
end

-- candidates: array of { Distance=number, Dot=number, Blocked=bool }.
-- Returns the index of the nearest candidate that is within
-- range+tolerance, inside the cone (or point-blank), and not blocked
-- by line of sight. Returns nil when nothing is hittable.
function CombatMath.selectTarget(candidates, range, tolerance, minDot)
	local bestIndex = nil
	local bestDistance = nil
	local limit = range + tolerance
	for i, candidate in ipairs(candidates) do
		if not candidate.Blocked
			and candidate.Distance <= limit
			and (candidate.Distance <= 2 or CombatMath.inCone(candidate.Dot, minDot)) then
			if bestDistance == nil or candidate.Distance < bestDistance then
				bestIndex = i
				bestDistance = candidate.Distance
			end
		end
	end
	return bestIndex
end

return CombatMath
