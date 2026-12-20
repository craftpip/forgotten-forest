-- PerceptionMath: pure detection scoring for enemy AI (Phase 8).
-- No Roblox APIs. StalkerService gathers live inputs (distance,
-- line-of-sight raycast, movement noise from the Phase 1 adapter) and
-- asks here for a 0..1 detection score per player, so the stealth
-- rules are headless-testable and tuned in one place.

local PerceptionMath = {}

local function finite(value, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return value
end

local function clamp01(value)
	if value ~= value then
		return 0
	end
	if value < 0 then
		return 0
	elseif value > 1 then
		return 1
	end
	return value
end
PerceptionMath.clamp01 = clamp01

-- Hearing radius for a noise level: base radius scaled by the
-- movement-noise multiplier (crouch 0.25, walk 1, sprint 2, dash 3).
function PerceptionMath.hearingRadius(noise, baseRadius)
	local n = math.max(0, finite(noise, 0))
	return math.max(0, finite(baseRadius, 0)) * n
end

-- Detection score 0..1.
--   proximity: 1 at touching distance, 0 at/beyond maxDistance
--   vision:    full when line-of-sight is clear, heavily reduced
--              through cover (hearing still carries some signal)
--   noise:     louder movement is easier to detect, especially when
--              close; crouching (0.25) is quiet but never invisible
--              at point-blank with clear line of sight.
function PerceptionMath.detectionScore(input)
	local distance = math.max(0, finite(input.Distance, math.huge))
	local maxDistance = math.max(1, finite(input.MaxDistance, 90))
	local proximity = clamp01(1 - distance / maxDistance)
	local vision = input.HasLineOfSight and 1 or 0.3
	local noiseFactor = clamp01(finite(input.Noise, 0) / 3)
	-- Hearing carries only within its radius (scaled by noise level);
	-- beyond it, only clear-LOS proximity within ObserveRadius counts.
	local hearingRadius = finite(input.HearingRadius, math.huge)
	local heard = distance <= hearingRadius
	local noiseTerm = heard and (noiseFactor * 0.3 * (input.HasLineOfSight and 1 or 0.6)) or 0
	local score = proximity * vision * 0.85 + noiseTerm
	return clamp01(score)
end

return PerceptionMath
