--[[
	Headless Phase 4 tests for src/Shared/Utilities/DayCycle.lua,
	SurvivalMath.lua and RunConfig.Survival.

	Usage: lua5.4 tests/phase4_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local DayCycle = assert(dofile(SRC .. "/Shared/Utilities/DayCycle.lua"))
local SurvivalMath = assert(dofile(SRC .. "/Shared/Utilities/SurvivalMath.lua"))
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local S = RunConfig.Survival

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end
local function approx(a, b, eps)
	return math.abs(a - b) <= (eps or 0.001)
end

print("1. DayCycle clock mapping")
check(approx(DayCycle.forState("Daytime", 0).Clock, 6.5), "daytime starts 06:30")
check(approx(DayCycle.forState("Daytime", 0.5).Clock, 12.25), "daytime midpoint midday")
check(approx(DayCycle.forState("Daytime", 1).Clock, 18.0), "daytime ends 18:00")
check(approx(DayCycle.forState("Sunset", 0.5).Clock, 18.65), "sunset midpoint ~18:39")
check(approx(DayCycle.forState("Nighttime", 0).Clock, 19.3), "night starts 19:18")
local nightMid = DayCycle.forState("Nighttime", 0.5)
check(approx(nightMid.Clock, 0.3), "night midpoint wraps past midnight")
check(approx(DayCycle.forState("Nighttime", 1).Clock, 5.3), "night ends 05:18")
check(approx(DayCycle.forState("Dawn", 1).Clock, 6.5), "dawn ends back at 06:30")
check(approx(DayCycle.forState("GeneratingWorld", 0.5).Clock, 13.5), "non-cycle states rest at 13:30")
check(approx(DayCycle.forState("Daytime", 5).Clock, 18.0), "progress clamps above 1")
check(approx(DayCycle.forState("Daytime", -2).Clock, 6.5), "progress clamps below 0")
check(approx(DayCycle.forState("Daytime", 0 / 0).Clock, 6.5), "NaN progress -> phase start")

print("2. DayCycle factors + progress")
check(DayCycle.daylightFactor(12) > 0.99, "midday daylight ~1")
check(DayCycle.daylightFactor(0) == 0, "midnight daylight 0")
check(DayCycle.daylightFactor(20) == 0, "evening daylight 0")
check(DayCycle.sunsetFactor(18.6) > 0.99, "sunset factor peaks ~18:36")
check(DayCycle.sunsetFactor(12) == 0, "no sunset factor at midday")
check(DayCycle.forState("Sunset", 0.5).Sunset > 0.9, "sunset state is warm at midpoint")
check(approx(DayCycle.progressFor(150, 100, 200), 0.5), "progress midpoint")
check(DayCycle.progressFor(50, 100, 200) == 0, "progress before start clamps 0")
check(DayCycle.progressFor(250, 100, 200) == 1, "progress after end clamps 1")
check(DayCycle.progressFor(100, 100, 100) == 0, "zero-length range -> 0")

print("3. Survival config + hunger")
check(S.MaxHunger == 100 and S.MaxStamina == 100 and S.MaxHealth == 100, "maxima are 100 (plan 4.3)")
check(approx(SurvivalMath.stepHunger(100, 600, S), 0, 0.01), "hunger empties after ~600s")
check(SurvivalMath.stepHunger(50, 60, S) > 39 and SurvivalMath.stepHunger(50, 60, S) < 41, "hunger drains at configured rate")
check(SurvivalMath.stepHunger(10, 9999, S) == 0, "hunger floors at 0")
check(SurvivalMath.stepHunger(0 / 0, 0, S) == 100, "NaN hunger falls back to full")

print("4. SurvivalMath stamina")
local v, ex = SurvivalMath.stepStamina("sprint", 100, false, false, 1, S)
check(approx(v, 76), "1s sprint drains 24")
v, ex = SurvivalMath.stepStamina("walk", 50, false, false, 1, S)
check(approx(v, 70), "1s walk regens 20")
v, ex = SurvivalMath.stepStamina("dash", 100, false, true, 0.016, S)
check(approx(v, 75), "dash entry charges 25 once")
v, ex = SurvivalMath.stepStamina("dash", 75, false, false, 0.016, S)
check(approx(v, 75), "dash continuation charges nothing")
v, ex = SurvivalMath.stepStamina("sprint", 10, false, false, 1, S)
check(v == 0 and ex == true, "empty stamina exhausts")
v, ex = SurvivalMath.stepStamina("walk", 0, true, false, 1, S)
check(approx(v, 20) and ex == true, "exhausted stays until 40 recovered")
v, ex = SurvivalMath.stepStamina("walk", 39, true, false, 0.1, S)
check(ex == false and v >= 40, "recovery at 40 clears exhaustion")

print("5. SurvivalMath fall damage")
check(SurvivalMath.fallDamage(20, S) == 0, "small hop: no damage")
check(SurvivalMath.fallDamage(40, S) == 0, "at safe speed: no damage")
check(approx(SurvivalMath.fallDamage(60, S), 7), "20 over safe speed -> 7 damage")
check(SurvivalMath.fallDamage(10000, S) == S.FallMaxDamage, "huge falls cap at max damage")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
