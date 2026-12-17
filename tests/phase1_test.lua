--[[
	Headless Phase 1 tests for the pure shared modules:
	src/Shared/Config/RunConfig.lua, Utilities/Validate.lua,
	Utilities/RunStateMachine.lua.

	Usage: lua5.4 tests/phase1_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local Validate = assert(dofile(SRC .. "/Shared/Utilities/Validate.lua"))
local RunStateMachine = assert(dofile(SRC .. "/Shared/Utilities/RunStateMachine.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. RunConfig mirrors BALANCING.md")
check(RunConfig.Cycle.DayLength == 180, "daylight 180s")
check(RunConfig.Cycle.NightLength == 90, "night 90s")
check(RunConfig.Cycle.SunsetLength == 15, "sunset 15s")
check(RunConfig.Cycle.DawnLength == 15, "dawn 15s")
local total = RunConfig.Cycle.DayLength + RunConfig.Cycle.SunsetLength
	+ RunConfig.Cycle.NightLength + RunConfig.Cycle.DawnLength
check(total == 300, "physical cycle totals 300s")
check(RunConfig.Campaign.PerRescue == 1, "+1 per unique rescue")
check(RunConfig.Campaign.PerBedTier == 1, "+1 per unique bed tier")
check(RunConfig.Campaign.MaxAdvance == 9, "max multiplier 9")
check(RunConfig.Campaign.ExampleAdvance == 5, "example multiplier 5")
check(RunConfig.Campaign.TargetDay == 99, "campaign target day 99")
check(RunConfig.Players.MaxPlayers == 5, "max 5 players (Phase 1 target)")
check(RunConfig.MovementNoise.crouch == 0.25, "crouch noise 0.25")
check(RunConfig.MovementNoise.walk == 1.0, "walk noise 1.0")
check(RunConfig.MovementNoise.sprint == 2.0, "sprint noise 2.0")
check(RunConfig.MovementNoise.dash == 3.0, "dash noise 3.0 (Phase 2: dash only)")
check(RunConfig.MovementNoise.slide == nil, "slide state removed (Phase 2)")

print("2. Validate")
check(Validate.isFiniteNumber(1.5) == true, "finite number accepted")
check(Validate.isFiniteNumber(0 / 0) == false, "NaN rejected")
check(Validate.isFiniteNumber(math.huge) == false, "+inf rejected as huge")
check(Validate.isFiniteNumber("1") == false, "string rejected as number")
check(Validate.isFiniteNumber(nil) == false, "nil rejected as number")
check(Validate.number(5, 0, 10) == 5, "in-range number passes through")
check(Validate.number(50, 0, 10) == nil, "out-of-range number rejected")
check(Validate.number(0 / 0, 0, 10) == nil, "NaN rejected by number()")
check(Validate.string("sprint", 64) == "sprint", "short string passes")
check(Validate.string(string.rep("a", 65), 64) == nil, "overlong string rejected")
check(Validate.string(42, 64) == nil, "non-string rejected")
check(Validate.oneOf("sprint", RunConfig.MovementNoise) == "sprint", "allowlisted state passes")
check(Validate.oneOf("flying", RunConfig.MovementNoise) == nil, "unknown state rejected")
check(Validate.oneOf(123, RunConfig.MovementNoise) == nil, "non-string state rejected")
check(Validate.oneOf({ "sprint" }, RunConfig.MovementNoise) == nil, "table state rejected")

print("3. RunStateMachine")
local machine = RunStateMachine.new()
check(machine.State == "Initializing", "starts at Initializing")
check(machine:TransitionTo("Daytime") == false, "skipping states rejected")
check(machine:TransitionTo("Initializing") == false, "self-transition rejected (no double fire)")
check(machine:TransitionTo(42) == false, "non-string transition rejected")
check(machine:TransitionTo(nil) == false, "nil transition rejected")
check(machine.State == "Initializing", "failed transitions do not move state")

local path = {
	"GeneratingWorld", "WaitingForPlayers", "Daytime", "Sunset",
	"Nighttime", "Dawn", "NextDay", "Daytime", "Sunset", "Nighttime",
	"Dawn", "Victory", "EndlessMode", "Daytime",
}
local allOk = true
for _, nextState in ipairs(path) do
	if not machine:TransitionTo(nextState) then
		allOk = false
		print("    failed at -> " .. nextState)
	end
end
check(allOk, "full legal cycle incl. Dawn->NextDay and Victory branch")
check(machine.State == "Daytime", "ends back at Daytime")
check(#machine.History == 1 + #path, "history records every transition")
check(machine:TransitionTo("GeneratingWorld") == false, "backwards transition rejected")

local defeat = RunStateMachine.new()
defeat:TransitionTo("GeneratingWorld")
defeat:TransitionTo("WaitingForPlayers")
defeat:TransitionTo("Daytime")
defeat:TransitionTo("Sunset")
defeat:TransitionTo("Nighttime")
defeat:TransitionTo("Dawn")
check(defeat:TransitionTo("Defeat") == true, "Dawn->Defeat allowed")
check(defeat:TransitionTo("ReturnToLobby") == true, "Defeat->ReturnToLobby allowed")
check(defeat:TransitionTo("Daytime") == false, "ReturnToLobby is terminal")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
