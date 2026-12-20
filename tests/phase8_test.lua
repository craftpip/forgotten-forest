--[[
	Headless Phase 8 tests for PerceptionMath + RunConfig.Horror.

	Usage: lua5.4 tests/phase8_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local Perception = assert(dofile(SRC .. "/Shared/Utilities/PerceptionMath.lua"))
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local H = RunConfig.Horror

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end
local function score(dist, los, noise)
	return Perception.detectionScore({
		Distance = dist,
		MaxDistance = H.ObserveRadius,
		HasLineOfSight = los,
		Noise = noise,
		HearingRadius = Perception.hearingRadius(noise, H.HearingBaseRadius),
	})
end

print("1. detection scoring (stealth rules)")
check(score(200, true, 1) == 0, "beyond observe radius: undetected")
check(score(5, true, 0.25) > 0.8, "point-blank crouching still seen with clear LOS")
check(score(30, true, 0.25) < score(30, true, 2), "sprinting is more detectable than crouching within hearing range")
check(score(40, true, 2) > score(40, false, 2), "line of sight raises detection")
check(score(50, false, 3) > 0, "dash noise carries through cover at long range (hearing)")
check(score(50, false, 0.25) < score(50, false, 3), "quiet movement is harder to hear through cover")
check(score(0 / 0, true, 1) == 0, "NaN distance -> 0 (no phantom detection)")
check(Perception.detectionScore({}) >= 0, "empty input does not crash")

print("2. hearing radius scales with movement noise (plan 8.3)")
check(Perception.hearingRadius(0.25, H.HearingBaseRadius) == H.HearingBaseRadius * 0.25, "crouch heard at quarter radius")
check(Perception.hearingRadius(1, H.HearingBaseRadius) == H.HearingBaseRadius, "walk baseline")
check(Perception.hearingRadius(2, H.HearingBaseRadius) == H.HearingBaseRadius * 2, "sprint heard twice as far")
check(Perception.hearingRadius(3, H.HearingBaseRadius) == H.HearingBaseRadius * 3, "dash heard three times as far")
check(Perception.hearingRadius(0, H.HearingBaseRadius) == 0, "idle is silent")

print("3. horror config shape")
check(H.SpeedPursue > 16, "pursuit faster than walk speed 16 (sprint to escape)")
check(H.DetectionInvestigate < H.DetectionObserve and H.DetectionObserve < H.DetectionStalk and H.DetectionStalk < H.DetectionPursue, "detection thresholds ascend")
check(H.AttackDamage > 0 and H.AttackRange > 0, "stalker can hurt you")
check(H.EncounterMinIntervalSeconds < H.EncounterMaxIntervalSeconds, "encounter pacing sane")
check(H.SpeedPursue < 34, "pursuit speed below sprint speed 34 (escapable)")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
