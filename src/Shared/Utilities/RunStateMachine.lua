-- RunStateMachine: pure game-run state machine (MASTER_PLAN Phase 1.5).
-- No Roblox APIs: GameRunService wraps this and publishes attributes;
-- headless tests drive it directly. Transitions that are not in the
-- allowed table, and no-op self-transitions, are rejected so a state
-- change can never trigger twice (plan requirement).

local Allowed = {
	Initializing = { "GeneratingWorld" },
	GeneratingWorld = { "WaitingForPlayers" },
	WaitingForPlayers = { "Daytime" },
	Daytime = { "Sunset" },
	Sunset = { "Nighttime" },
	Nighttime = { "Dawn" },
	Dawn = { "NextDay", "Victory", "Defeat" },
	NextDay = { "Daytime", "EndlessMode", "ReturnToLobby" },
	Victory = { "EndlessMode", "ReturnToLobby" },
	Defeat = { "ReturnToLobby" },
	EndlessMode = { "Daytime", "ReturnToLobby" },
	ReturnToLobby = {},
}

local RunStateMachine = {
	Allowed = Allowed,
}

function RunStateMachine.new()
	local machine = {
		State = "Initializing",
		History = { "Initializing" },
	}

	function machine:CanTransitionTo(nextState)
		if type(nextState) ~= "string" then
			return false
		end
		if nextState == self.State then
			return false
		end
		local allowed = Allowed[self.State]
		if not allowed then
			return false
		end
		for _, candidate in ipairs(allowed) do
			if candidate == nextState then
				return true
			end
		end
		return false
	end

	-- Returns true exactly once per successful transition.
	function machine:TransitionTo(nextState)
		if not self:CanTransitionTo(nextState) then
			return false
		end
		self.State = nextState
		table.insert(self.History, nextState)
		return true
	end

	return machine
end

return RunStateMachine
