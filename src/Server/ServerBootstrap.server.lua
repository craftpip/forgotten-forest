-- ServerBootstrap: single server entry point for Phase 1 architecture.
-- Ensures the Remotes folder/remote exist (build.py also pre-creates
-- them in the place file; this is the runtime guarantee), then starts
-- services in dependency order. Phase 3: WorldGenerationService
-- replaces the retired MapSetup script.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))

local remotes = ReplicatedStorage:FindFirstChild(RunConfig.Remotes.FolderName)
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = RunConfig.Remotes.FolderName
	remotes.Parent = ReplicatedStorage
end

local movementRemote = remotes:FindFirstChild(RunConfig.Remotes.MovementState)
if not movementRemote then
	movementRemote = Instance.new("RemoteEvent")
	movementRemote.Name = RunConfig.Remotes.MovementState
	movementRemote.Parent = remotes
end

local Services = ServerScriptService:WaitForChild("Services")
local MovementStateService = require(Services:WaitForChild("MovementStateService"))
local WorldGenerationService = require(Services:WaitForChild("WorldGenerationService"))
local GameRunService = require(Services:WaitForChild("GameRunService"))
local TimeService = require(Services:WaitForChild("TimeService"))
local SurvivalService = require(Services:WaitForChild("SurvivalService"))

MovementStateService.Init(movementRemote)
WorldGenerationService.Start()
GameRunService.Start()
TimeService.Init(GameRunService.GetFolder())
SurvivalService.Init()

print("[ForgottenForest] ServerBootstrap ready (MovementStateService, WorldGenerationService, GameRunService, TimeService, SurvivalService)")
