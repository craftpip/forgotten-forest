--[[
	Headless Phase 12 tests for rescue configuration.

	Usage: lua5.4 tests/phase12_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
local Q = RunConfig.Quests

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. rescue configuration")
check(Q.SurvivorCount == 4, "four survivors (plan Phase 12)")
check(Q.GuardWolvesPerSurvivor >= 1, "each survivor is guarded")
check(Defs[Q.RescueBandageItem] ~= nil, "rescue consumes a real item: " .. Q.RescueBandageItem)
check(Q.DeliveryRadius > 0, "delivery radius configured")
check(Q.FollowSpeed > 0 and Q.FollowSpeed < 34, "follow speed below sprint (escortable pace)")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
