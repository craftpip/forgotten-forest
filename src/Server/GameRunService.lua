-- GameRunService (server): owns the authoritative run state machine
-- (MASTER_PLAN Phase 1.5). Publishes state + counters as attributes on
-- the ReplicatedStorage "GameRun" folder so every client reads the same
-- values. Phase lengths come from RunConfig.Cycle; setting the
-- "DevCycleScale" attribute on that folder (dev/Studio only) scales
-- them for fast test cycles. Lighting sync is Phase 4 (TimeService);
-- campaign-day advancement is Phase 16. This service only tracks the
-- phase cycle and counts completed physical nights.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local RunStateMachine = require(Shared:WaitForChild("Utilities"):WaitForChild("RunStateMachine"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local CampaignMath = require(Shared:WaitForChild("Utilities"):WaitForChild("CampaignMath"))
local BuildingService = require(script.Parent:WaitForChild("BuildingService"))

local GameRunService = {}

local machine = RunStateMachine.new()
local folder = nil
local physicalNights = 0
local campaignDay = 1
local endlessNights = 0
local inEndless = false

local function publish()
	if not folder then
		return
	end
	folder:SetAttribute("State", machine.State)
	folder:SetAttribute("PhysicalNight", physicalNights)
	folder:SetAttribute("CampaignDay", campaignDay)
	folder:SetAttribute("DifficultyBand", CampaignMath.bandFor(campaignDay))
	folder:SetAttribute("EndlessNights", endlessNights)
	folder:SetAttribute("PhaseStartedAt", os.time())
end

local function transitionTo(nextState)
	if machine:TransitionTo(nextState) then
		publish()
		return true
	end
	warn(string.format("[GameRun] rejected illegal transition %s -> %s", machine.State, tostring(nextState)))
	return false
end

local function cycleScale()
	if not folder then
		return 1
	end
	local scale = Validate.number(folder:GetAttribute("DevCycleScale"), 0.0001, 10)
	return scale or 1
end

-- Waits length seconds, honouring live DevCycleScale changes and the
-- optional HardcoreEnabled attribute (shorter days, longer nights).
local function waitPhase(length, kind)
	local elapsed = 0
	while true do
		local hardcore = folder and folder:GetAttribute("HardcoreEnabled") == true
		local hardcoreMult = 1
		if hardcore and kind == "Daytime" then
			hardcoreMult = 0.8
		elseif hardcore and kind == "Nighttime" then
			hardcoreMult = 1.25
		end
		local target = length * cycleScale() * hardcoreMult
		if elapsed >= target then
			return
		end
		task.wait(0.25)
		elapsed += 0.25
	end
end

local WORLD_TIMEOUT_SECONDS = 180 -- 1024x1024 generation takes longer than the old fixed world

function GameRunService.Start()
	folder = Instance.new("Folder")
	folder.Name = RunConfig.GameRunFolderName
	folder:SetAttribute("DevCycleScale", 1)
	folder.Parent = ReplicatedStorage
	physicalNights = 0
	campaignDay = 1
	endlessNights = 0
	inEndless = false
	publish()

	task.spawn(function()
		-- GeneratingWorld: until WorldGenerationService publishes
		-- Ready=true on Workspace.GeneratedWorld (Phase 3 contract;
		-- replaces the old Forest-folder wait). Fall back to a timeout
		-- so a generation failure can never soft-lock a run.
		transitionTo("GeneratingWorld")
		local waited = 0
		local function worldReady()
			local generated = workspace:FindFirstChild("GeneratedWorld")
			return generated ~= nil and generated:GetAttribute("Ready") == true
		end
		while not worldReady() and waited < WORLD_TIMEOUT_SECONDS do
			task.wait(0.5)
			waited += 0.5
		end
		if not worldReady() then
			warn("[GameRun] world generation timed out; continuing without a ready world")
		end

		-- WaitingForPlayers: at least one player present.
		transitionTo("WaitingForPlayers")
		while #Players:GetPlayers() == 0 do
			task.wait(0.25)
		end

		-- Day/night loop. Dawn completion counts one physical night,
		-- passes through NextDay, then the next Daytime begins.
		transitionTo("Daytime")
		while true do
			waitPhase(RunConfig.Cycle.DayLength, "Daytime")
			transitionTo("Sunset")
			waitPhase(RunConfig.Cycle.SunsetLength, "Sunset")
			transitionTo("Nighttime")
			waitPhase(RunConfig.Cycle.NightLength, "Nighttime")
			transitionTo("Dawn")
			waitPhase(RunConfig.Cycle.DawnLength, "Dawn")
			physicalNights += 1
			if inEndless then
				endlessNights += 1
				transitionTo("NextDay")
				publish()
				transitionTo("Daytime")
			else
				local rescued = folder:GetAttribute("RescuedSurvivors") or 0
				local beds = math.min(4, BuildingService.GetBedCount())
				campaignDay = CampaignMath.nextCampaignDay(campaignDay, rescued, beds)
				if CampaignMath.isVictory(campaignDay) then
					local ending = rescued >= 4 and "CompleteRescue" or "Survival"
					folder:SetAttribute("EndingType", ending)
					transitionTo("Victory")
					publish()
					print(string.format("[GameRun] Campaign complete (%s ending, day %d) -> Endless Mode", ending, campaignDay))
					task.wait(10)
					inEndless = true
					transitionTo("EndlessMode")
					publish()
					transitionTo("Daytime")
				else
					transitionTo("NextDay")
					publish()
					transitionTo("Daytime")
				end
			end
		end
	end)
end

function GameRunService.GetState()
	return machine.State
end

-- The replicated folder other services (TimeService) publish onto.
function GameRunService.GetFolder()
	return folder
end

return GameRunService
