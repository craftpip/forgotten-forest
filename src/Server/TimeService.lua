-- TimeService (server, Phase 4): authoritative phase timing.
-- GameRunService owns *which* phase it is; this service owns *when the
-- phase ends* on the synchronized server clock. It publishes
-- PhaseStartServerTime / PhaseEndServerTime / PhaseDurationSeconds /
-- SunsetWarning as attributes on the GameRun folder. Each client's
-- TimeClient computes progress locally from
-- workspace:GetServerTimeNow() — no per-frame replication traffic.
-- Durations come from RunConfig.Cycle, scaled live by the folder's
-- DevCycleScale attribute (dev fast cycles).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))

local TimeService = {}

local PHASE_DURATIONS = {
	Daytime = RunConfig.Cycle.DayLength,
	Sunset = RunConfig.Cycle.SunsetLength,
	Nighttime = RunConfig.Cycle.NightLength,
	Dawn = RunConfig.Cycle.DawnLength,
}

function TimeService.Init(runFolder)
	assert(runFolder, "TimeService needs the GameRun folder")

	local phaseStart = workspace:GetServerTimeNow()
	local lastState = nil

	local function durationFor(state)
		local base = PHASE_DURATIONS[state]
		if not base then
			return nil
		end
		local scale = Validate.number(runFolder:GetAttribute("DevCycleScale"), 0.0001, 10) or 1
		return base * scale
	end

	local function publish()
		local state = runFolder:GetAttribute("State")
		local duration = durationFor(state)
		runFolder:SetAttribute("PhaseStartServerTime", phaseStart)
		if duration then
			runFolder:SetAttribute("PhaseDurationSeconds", duration)
			runFolder:SetAttribute("PhaseEndServerTime", phaseStart + duration)
		else
			runFolder:SetAttribute("PhaseDurationSeconds", 0)
			runFolder:SetAttribute("PhaseEndServerTime", phaseStart)
		end
		runFolder:SetAttribute("SunsetWarning", state == "Sunset")
	end

	local function onStateChanged()
		local state = runFolder:GetAttribute("State")
		if state ~= lastState then
			lastState = state
			phaseStart = workspace:GetServerTimeNow()
		end
		publish()
	end

	runFolder:GetAttributeChangedSignal("State"):Connect(onStateChanged)
	runFolder:GetAttributeChangedSignal("DevCycleScale"):Connect(publish)
	onStateChanged()
end

return TimeService
