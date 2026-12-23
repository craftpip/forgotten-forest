--[[
	Headless Phase 16 tests for CampaignMath.

	Usage: lua5.4 tests/phase16_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local CampaignMath = assert(dofile(SRC .. "/Shared/Utilities/CampaignMath.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. campaign advance formula (1 + rescues + bed tiers, cap 9)")
check(CampaignMath.advanceFor(0, 0) == 1, "no rescues/beds: +1")
check(CampaignMath.advanceFor(2, 1) == 4, "2 rescues + 1 bed: +4")
check(CampaignMath.advanceFor(4, 4) == 9, "full completion: +9 maximum")
check(CampaignMath.advanceFor(99, 99) == 9, "over-counted inputs clamp to caps")
check(CampaignMath.advanceFor(0 / 0, nil) == 1, "NaN/nil inputs fall back to base advance")

print("2. day progression + victory")
check(CampaignMath.nextCampaignDay(1, 0, 0) == 2, "day 1 -> 2 with no bonuses")
check(CampaignMath.nextCampaignDay(95, 4, 4) == 104, "big advance can overshoot 99")
check(CampaignMath.isVictory(98) == false and CampaignMath.isVictory(99) == true, "victory at day 99")
check(CampaignMath.nextCampaignDay(0 / 0, 0, 0) == 2, "invalid current day starts from 1")

print("3. difficulty bands")
check(CampaignMath.bandFor(1) == "Introduction" and CampaignMath.bandFor(5) == "Introduction", "days 1-5 introduction")
check(CampaignMath.bandFor(6) == "Wildlife" and CampaignMath.bandFor(15) == "Wildlife", "days 6-15 wildlife")
check(CampaignMath.bandFor(16) == "Construction" and CampaignMath.bandFor(30) == "Construction", "days 16-30 construction")
check(CampaignMath.bandFor(31) == "AdvancedBiomes" and CampaignMath.bandFor(50) == "AdvancedBiomes", "days 31-50 advanced biomes")
check(CampaignMath.bandFor(51) == "Dungeons" and CampaignMath.bandFor(75) == "Dungeons", "days 51-75 dungeons")
check(CampaignMath.bandFor(76) == "Endgame" and CampaignMath.bandFor(98) == "Endgame", "days 76-98 endgame")
check(CampaignMath.bandFor(99) == "Victory", "day 99 victory")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
