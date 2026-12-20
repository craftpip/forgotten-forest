-- EncounterService (server, Phase 8): the horror director's pacing.
-- At night, on a randomized cadence, it broadcasts a short atmospheric
-- cue to all clients via GameRun attributes (EncounterText +
-- EncounterStamp). HorrorClient renders the text; the stalker itself
-- is owned by StalkerService. Major scares are suppressed while the
-- stalker is actively pursuing, so tension alternates with recovery
-- (plan §8.7) instead of stacking threats. No audio assets are faked:
-- cues are text/vignette presentation until the Phase 20 audio pass.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local StalkerService = require(script.Parent:WaitForChild("StalkerService"))

local H = RunConfig.Horror
local EncounterService = {}

local CUES = {
	"Footsteps. Behind you.",
	"The forest goes silent.",
	"Something moves in the trees nearby.",
	"[Radio static] ...please... help...",
	"You feel watched.",
	"A branch snaps. Then nothing.",
	"Your breath fogs, though the night is warm.",
}

function EncounterService.Init()
	task.spawn(function()
		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		local rng = Random.new()
		local nextAt = math.huge
		local wasNight = false
		while true do
			task.wait(1)
			local isNight = runFolder:GetAttribute("State") == "Nighttime"
			if isNight and not wasNight then
				nextAt = os.clock() + rng:NextNumber(H.EncounterMinIntervalSeconds, H.EncounterMaxIntervalSeconds)
			end
			wasNight = isNight
			if isNight and os.clock() >= nextAt then
				local stalkerState = StalkerService.GetState()
				if stalkerState ~= "Pursuing" then
					local cue = CUES[rng:NextInteger(1, #CUES)]
					runFolder:SetAttribute("EncounterText", cue)
					runFolder:SetAttribute("EncounterStamp", os.time())
				end
				nextAt = os.clock() + rng:NextNumber(H.EncounterMinIntervalSeconds, H.EncounterMaxIntervalSeconds)
			end
		end
	end)
end

return EncounterService
