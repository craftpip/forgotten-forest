--[[
	Headless Phase 20/21 config sanity checks.

	Usage: lua5.4 tests/phase20_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. performance budgets (Phase 21 targets)")
check(RunConfig.Performance.TargetMobileFps >= 30, "mobile target 30 FPS (plan)")
check(RunConfig.Performance.TargetPcFps >= 60, "PC target 60 FPS (plan)")
check(RunConfig.Performance.MaxVegetationInstances > 0, "vegetation budget set")
check(RunConfig.Performance.MaxStructures > 0, "structure budget set")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
