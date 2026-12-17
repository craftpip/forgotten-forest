-- DayCycle: pure mapping from run phase + progress to lighting values
-- (MASTER_PLAN Phase 4). No Roblox APIs: TimeService (server) owns the
-- authoritative phase timing attributes; each client's TimeClient
-- computes progress from workspace:GetServerTimeNow() and applies
-- Lighting locally, so every player sees a consistent cycle with no
-- per-frame replication traffic.

local DayCycle = {}

-- Unwrapped clock ranges (Night/Dawn run past 24 and wrap on return):
--   Daytime  06:30 -> 18:00
--   Sunset   18:00 -> 19:18
--   Nighttime 19:18 -> 29:18 (05:18 next day)
--   Dawn     29:18 -> 30:30 (06:30 next day)
local RANGES = {
	Daytime = { From = 6.5, To = 18.0 },
	Sunset = { From = 18.0, To = 19.3 },
	Nighttime = { From = 19.3, To = 29.3 },
	Dawn = { From = 29.3, To = 30.5 },
}

local function clamp01(value)
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	if value < 0 then
		return 0
	elseif value > 1 then
		return 1
	end
	return value
end

-- Daylight factor 0..1 from a ClockTime hour: peaks at midday,
-- zero through the night. Sine arch between 06:00 and 18:00.
function DayCycle.daylightFactor(clock)
	if clock >= 6 and clock <= 18 then
		return math.sin((clock - 6) / 12 * math.pi)
	end
	return 0
end

-- Sunset warmth factor 0..1, peaking around 18:36.
function DayCycle.sunsetFactor(clock)
	local distance = math.abs(clock - 18.6)
	if distance >= 1.1 then
		return 0
	end
	return 1 - distance / 1.1
end

-- clock/daylight/sunset for a phase at progress 0..1.
-- Unknown/non-cycle states (Initializing, GeneratingWorld,
-- WaitingForPlayers, NextDay, ...) rest at a pleasant 13:30 daytime.
function DayCycle.forState(state, progress)
	local range = RANGES[state]
	if not range then
		return { Clock = 13.5, Daylight = DayCycle.daylightFactor(13.5), Sunset = 0 }
	end
	local t = clamp01(progress)
	local unwrapped = range.From + (range.To - range.From) * t
	local clock = unwrapped % 24
	return {
		Clock = clock,
		Daylight = DayCycle.daylightFactor(clock),
		Sunset = DayCycle.sunsetFactor(clock),
	}
end

-- 0..1 progress between two server timestamps; invalid ranges -> 0.
function DayCycle.progressFor(now, startsAt, endsAt)
	if type(now) ~= "number" or type(startsAt) ~= "number" or type(endsAt) ~= "number" then
		return 0
	end
	if endsAt <= startsAt then
		return 0
	end
	return clamp01((now - startsAt) / (endsAt - startsAt))
end

return DayCycle
