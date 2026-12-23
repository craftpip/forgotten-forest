--[[
	Headless Phase 14 tests for WeatherMath + config.

	Usage: lua5.4 tests/phase14_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local WeatherMath = assert(dofile(SRC .. "/Shared/Utilities/WeatherMath.lua"))
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local W = RunConfig.Weather

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. weighted weather pick")
check(WeatherMath.totalWeight(W.Weights) == 100, "weights sum to 100")
check(WeatherMath.pickWeather(0, W.Weights) == "Clear", "roll 0 -> Clear")
check(WeatherMath.pickWeather(49, W.Weights) == "Clear", "roll 49 -> Clear")
check(WeatherMath.pickWeather(50, W.Weights) == "Rain", "roll 50 -> Rain")
check(WeatherMath.pickWeather(80, W.Weights) == "Fog", "roll 80 -> Fog")
check(WeatherMath.pickWeather(92, W.Weights) == "Wind", "roll 92 -> Wind")
check(WeatherMath.pickWeather(99, W.Weights) == "Storm", "roll 99 -> Storm")
check(WeatherMath.pickWeather(10000, W.Weights) == "Storm", "overflow roll clamps to Storm")
check(WeatherMath.pickWeather(0 / 0, W.Weights) == "Clear", "NaN roll -> Clear (safe default)")

print("2. weather effects")
check(WeatherMath.burnMultiplier("Clear") == 1, "clear burns normal")
check(WeatherMath.burnMultiplier("Rain") > 1, "rain soaks fuel faster")
check(WeatherMath.burnMultiplier("Storm") > WeatherMath.burnMultiplier("Rain"), "storm worst for fuel")
check(WeatherMath.burnMultiplier("Unknown") == 1, "unknown weather neutral")
check(WeatherMath.rainRate("Storm") > WeatherMath.rainRate("Rain"), "storm rains harder")
check(WeatherMath.rainRate("Fog") == 0, "fog has no rain particles")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
