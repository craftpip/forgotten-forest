-- MovementStateService (server): receives movement-state reports from
-- clients ("idle" | "walk" | "sprint" | "crouch" | "slide" | "airborne"
-- | "dead"), validates and rate-limits them, derives the noise level
-- server-side from RunConfig, and publishes both as attributes on the
-- Player instance (server-set attributes replicate to all clients).
--
-- The client only *requests* a state; the server decides the published
-- values. Noise is never trusted from the client. Invalid or too-fast
-- reports are dropped silently. Full server-authoritative survival
-- stats arrive in Phase 4; this service is the Phase 1 adapter that
-- the inherited MovementClient publishes into (MASTER_PLAN §2.2/§8.3).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))

local MovementStateService = {}

local lastAcceptedAt = {} -- [Player] = os.clock() of last accepted report

function MovementStateService.Init(movementRemote)
	assert(movementRemote and movementRemote:IsA("RemoteEvent"), "MovementState remote required")

	movementRemote.OnServerEvent:Connect(function(player, rawState)
		-- 1. Type + allowlist validation against the server-owned table.
		local state = Validate.oneOf(rawState, RunConfig.MovementNoise)
		if not state then
			return
		end

		-- 2. Per-player rate limit via server clock.
		local now = os.clock()
		local last = lastAcceptedAt[player]
		if last and (now - last) < RunConfig.Remotes.MovementStateMinInterval then
			return
		end
		lastAcceptedAt[player] = now

		-- 3. Publish server-derived values as replicated attributes.
		player:SetAttribute("MovementState", state)
		player:SetAttribute("MovementNoise", RunConfig.MovementNoise[state])
		player:SetAttribute("MovementStateAt", now)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastAcceptedAt[player] = nil
	end)
end

-- For future server services (perception, survival): last accepted
-- state string for a player, or nil if none reported yet.
function MovementStateService.GetState(player)
	return player:GetAttribute("MovementState")
end

function MovementStateService.GetNoise(player)
	return player:GetAttribute("MovementNoise")
end

return MovementStateService
