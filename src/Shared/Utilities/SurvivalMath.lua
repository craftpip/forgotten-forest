-- SurvivalMath: pure survival-stat arithmetic (MASTER_PLAN Phase 4).
-- No Roblox APIs. SurvivalService (server) applies these each tick and
-- publishes the results as Player attributes; headless tests drive the
-- same functions. Config comes from RunConfig.Survival.

local SurvivalMath = {}

local function finite(value, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return value
end

local function clamp(value, lo, hi)
	if value < lo then
		return lo
	elseif value > hi then
		return hi
	end
	return value
end
SurvivalMath.clamp = clamp

function SurvivalMath.stepHunger(hunger, dt, cfg)
	local h = finite(hunger, cfg.MaxHunger)
	local step = math.max(0, finite(dt, 0))
	return clamp(h - cfg.HungerDrainPerSecond * step, 0, cfg.MaxHunger)
end

-- One stamina tick. `enteredDash` charges the dash cost exactly once
-- (on the transition into the dash state), mirroring the client.
-- Returns stamina, exhausted.
function SurvivalMath.stepStamina(state, stamina, exhausted, enteredDash, dt, cfg)
	local value = clamp(finite(stamina, cfg.MaxStamina), 0, cfg.MaxStamina)
	local step = math.max(0, finite(dt, 0))
	if enteredDash and state == "dash" then
		value = value - cfg.DashStaminaCost
	elseif state == "sprint" then
		value = value - cfg.SprintStaminaDrainPerSecond * step
	elseif state ~= "dash" then
		value = value + cfg.StaminaRegenPerSecond * step
	end
	value = clamp(value, 0, cfg.MaxStamina)

	local nowExhausted = exhausted == true
	if value <= cfg.ExhaustAt then
		nowExhausted = true
	elseif value >= cfg.ExhaustRecoverAt then
		nowExhausted = false
	end
	return value, nowExhausted
end

-- Damage for landing at a downward peak speed (studs/s). Gentle hops
-- and jumps stay under FallSafeSpeed and deal nothing.
function SurvivalMath.fallDamage(peakDownSpeed, cfg)
	local speed = math.abs(finite(peakDownSpeed, 0))
	if speed <= cfg.FallSafeSpeed then
		return 0
	end
	local damage = (speed - cfg.FallSafeSpeed) * cfg.FallDamagePerSpeed
	if damage > cfg.FallMaxDamage then
		return cfg.FallMaxDamage
	end
	return damage
end

return SurvivalMath
