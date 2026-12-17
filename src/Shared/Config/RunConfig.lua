-- RunConfig: central Phase 1 configuration.
-- Mirrors BALANCING.md (the textual source of truth for numbers) and
-- MASTER_PLAN.md Phase 1/4/8/16. Change numbers here, not in services.
-- Movement speed constants still live in MovementClient.client.lua until
-- the Phase 2 input refactor; do not duplicate them here yet.

local RunConfig = {}

-- Day/night cycle (BALANCING.md): 180 + 15 + 90 + 15 = 300 s physical cycle.
RunConfig.Cycle = {
	DayLength = 180,
	SunsetLength = 15,
	NightLength = 90,
	DawnLength = 15,
}

-- Campaign progression shape (BALANCING.md / MASTER_PLAN Phase 16).
-- The advance itself is applied in Phase 16; Phase 1 only defines the numbers.
RunConfig.Campaign = {
	BaseAdvance = 1, -- per completed physical night
	PerRescue = 1, -- per unique rescued survivor
	PerBedTier = 1, -- per unique bed tier built
	MaxAdvance = 9, -- 1 + 4 rescues + 4 bed tiers
	ExampleAdvance = 5, -- BALANCING.md example: ~20 cycles, ~100 min to day 99
	TargetDay = 99,
}

RunConfig.Players = {
	MaxPlayers = 5, -- MASTER_PLAN Phase 1/18 initial multiplayer target
}

-- Remote names (single source so client/server typos are impossible).
RunConfig.Remotes = {
	FolderName = "Remotes",
	MovementState = "MovementState", -- client -> server, string state only
	-- Minimum seconds between accepted MovementState updates per player.
	-- State changes are rare (a few per second at most); anything faster
	-- is spam. Server enforces it; see MovementStateService.
	MovementStateMinInterval = 0.05,
}

-- Movement noise by state (MASTER_PLAN Phase 8.3 relative multipliers).
-- The server derives noise from the validated state; clients only report
-- the state string, never a noise value.
RunConfig.MovementNoise = {
	idle = 0,
	walk = 1.0,
	sprint = 2.0,
	crouch = 0.25,
	dash = 3.0, -- dash pulse (Phase 2: dash only, slide removed)
	airborne = 1.0, -- Phase 1 placeholder; refined with perception in Phase 8
	dead = 0,
}

-- Run state machine durations are driven by Cycle lengths above. A
-- "DevCycleScale" attribute on the GameRun folder multiplies all phase
-- lengths (1 = real time; 0.01 = fast dev/test cycles). Default 1.
RunConfig.GameRunFolderName = "GameRun"

return RunConfig
