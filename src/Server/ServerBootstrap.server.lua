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

local function ensureRemote(name)
	local existing = remotes:FindFirstChild(name)
	if existing then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local movementRemote = ensureRemote(RunConfig.Remotes.MovementState)
local pickupRemote = ensureRemote(RunConfig.Remotes.PickupItem)
local dropRemote = ensureRemote(RunConfig.Remotes.DropItem)
local useRemote = ensureRemote(RunConfig.Remotes.UseItem)
local selectRemote = ensureRemote(RunConfig.Remotes.SelectSlot)
local harvestRemote = ensureRemote(RunConfig.Remotes.HarvestNode)
local fuelRemote = ensureRemote(RunConfig.Remotes.AddCampfireFuel)
local upgradeRemote = ensureRemote(RunConfig.Remotes.UpgradeCampfire)
local tradeRemote = ensureRemote(RunConfig.Remotes.Trade)
local selectClassRemote = ensureRemote(RunConfig.Remotes.SelectClass)
local attackRemote = ensureRemote(RunConfig.Remotes.Attack)
local craftRemote = ensureRemote(RunConfig.Remotes.CraftItem)
local placeRemote = ensureRemote(RunConfig.Remotes.PlaceStructure)

local Services = ServerScriptService:WaitForChild("Services")
local MovementStateService = require(Services:WaitForChild("MovementStateService"))
local WorldGenerationService = require(Services:WaitForChild("WorldGenerationService"))
local GameRunService = require(Services:WaitForChild("GameRunService"))
local TimeService = require(Services:WaitForChild("TimeService"))
local SurvivalService = require(Services:WaitForChild("SurvivalService"))
local InventoryService = require(Services:WaitForChild("InventoryService"))
local InteractionService = require(Services:WaitForChild("InteractionService"))
local ResourceService = require(Services:WaitForChild("ResourceService"))
local CampfireService = require(Services:WaitForChild("CampfireService"))
local AnimalService = require(Services:WaitForChild("AnimalService"))
local CombatService = require(Services:WaitForChild("CombatService"))
local StalkerService = require(Services:WaitForChild("StalkerService"))
local EncounterService = require(Services:WaitForChild("EncounterService"))
local CraftingService = require(Services:WaitForChild("CraftingService"))
local BuildingService = require(Services:WaitForChild("BuildingService"))
local FishingService = require(Services:WaitForChild("FishingService"))
local QuestService = require(Services:WaitForChild("QuestService"))
local RaidService = require(Services:WaitForChild("RaidService"))
local DungeonService = require(Services:WaitForChild("DungeonService"))
local WeatherService = require(Services:WaitForChild("WeatherService"))
local MerchantService = require(Services:WaitForChild("MerchantService"))
local ClassService = require(Services:WaitForChild("ClassService"))
local LootService = require(Services:WaitForChild("LootService"))

MovementStateService.Init(movementRemote)
InventoryService.Init({
	dropItem = dropRemote,
	useItem = useRemote,
	selectSlot = selectRemote,
})
InteractionService.Init(InventoryService, pickupRemote)
WorldGenerationService.Start()
GameRunService.Start()
TimeService.Init(GameRunService.GetFolder())
SurvivalService.Init()
ResourceService.Init(harvestRemote)
CampfireService.Init(fuelRemote, upgradeRemote)
AnimalService.Init()
CombatService.Init(attackRemote)
StalkerService.Init()
EncounterService.Init()
CraftingService.Init(craftRemote)
BuildingService.Init(placeRemote)
FishingService.Init()
QuestService.Init()
RaidService.Init()
DungeonService.Init()
WeatherService.Init()
MerchantService.Init(tradeRemote)
ClassService.Init(selectClassRemote)
LootService.Init()

print("[ForgottenForest] ServerBootstrap ready (MovementStateService, InventoryService, InteractionService, WorldGenerationService, GameRunService, TimeService, SurvivalService, ResourceService, CampfireService, AnimalService, CombatService, StalkerService, EncounterService, CraftingService, BuildingService, FishingService, LootService, QuestService, RaidService, DungeonService, WeatherService, MerchantService, ClassService)
