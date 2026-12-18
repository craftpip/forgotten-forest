--[[
	Headless Phase 7 tests for CombatMath + weapon definitions/config.

	Usage: lua5.4 tests/phase7_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local CombatMath = assert(dofile(SRC .. "/Shared/Utilities/CombatMath.lua"))
local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))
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

print("1. weapons defined")
check(Defs.club ~= nil and Defs.club.Damage == 12 and Defs.club.Range == 5, "club damage/range")
check(Defs.axe ~= nil and Defs.axe.Damage > Defs.club.Damage, "axe hits harder than club")
check(RunConfig.Combat.AttackStaminaCost > 0, "attacks cost stamina")
check(RunConfig.Animals.WolfAttackDamage > 0, "wolves deal damage")
check(RunConfig.Downed.BleedoutSeconds > 0, "downed bleed-out configured")
check(RunConfig.MovementNoise.downed == 0, "downed movement state has zero noise")

print("2. cone + target selection")
check(CombatMath.inCone(0.9, 0.3) == true, "ahead target in cone")
check(CombatMath.inCone(0.1, 0.3) == false, "side target outside cone")
check(CombatMath.inCone(0 / 0, 0.3) == false, "NaN dot rejected")

local candidates = {
	{ Distance = 4.5, Dot = 0.9, Blocked = false },
	{ Distance = 3.0, Dot = 0.9, Blocked = true },
	{ Distance = 6.0, Dot = 0.95, Blocked = false },
	{ Distance = 2.0, Dot = -1, Blocked = false },
}
check(CombatMath.selectTarget(candidates, 5, 1.5, 0.3) == 4, "point-blank behind counts, blocked nearest skipped")
check(CombatMath.selectTarget({ { Distance = 9, Dot = 1, Blocked = false } }, 5, 1.5, 0.3) == nil, "out of range misses")
check(CombatMath.selectTarget({ { Distance = 3, Dot = 0, Blocked = false } }, 5, 1.5, 0.3) == nil, "perpendicular target misses cone")
check(CombatMath.selectTarget({ { Distance = 6.4, Dot = 1, Blocked = false } }, 5, 1.5, 0.3) == 1, "range tolerance applies")
check(CombatMath.selectTarget({}, 5, 1.5, 0.3) == nil, "no candidates -> no hit")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
