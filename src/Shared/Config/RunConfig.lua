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
	PickupItem = "PickupItem", -- client -> server, pickup Model instance
	DropItem = "DropItem", -- client -> server, (slotIndex, count)
	UseItem = "UseItem", -- client -> server, (slotIndex)
	SelectSlot = "SelectSlot", -- client -> server, (hotbarIndex)
	HarvestNode = "HarvestNode", -- client -> server, (node Instance)
	AddCampfireFuel = "AddCampfireFuel", -- client -> server, ()
	UpgradeCampfire = "UpgradeCampfire", -- client -> server, ()
	Trade = "Trade", -- client -> server, (tradeId)
	SelectClass = "SelectClass", -- client -> server, (classId)
	Attack = "Attack", -- client -> server, () melee swing request
	CraftItem = "CraftItem", -- client -> server, (recipeId)
	PlaceStructure = "PlaceStructure", -- client -> server, (structureId, Vector3, yawDegrees)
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
	downed = 0,
}

-- Run state machine durations are driven by Cycle lengths above. A
-- "DevCycleScale" attribute on the GameRun folder multiplies all phase
-- lengths (1 = real time; 0.01 = fast dev/test cycles). Default 1.
RunConfig.GameRunFolderName = "GameRun"

-- Procedural world (MASTER_PLAN Phase 3). Prototype size 1024x1024;
-- expand only after performance testing. Logical chunk 128x128.
-- GeneratorVersion is stored with every world seed: the same seed +
-- version must reproduce the same initial layout.
RunConfig.WorldGen = {
	GeneratorVersion = 1,
	WorldHalf = 512, -- world spans [-512, 512] on X and Z
	ChunkSize = 128,
	TerrainStep = 8, -- terrain column size (studs); lower = finer/slower
	TerrainBottom = -6,
	CampsiteFlatRadius = 26, -- fully flat clearing around spawn
	CampsiteBlendRadius = 38, -- heights blend back in by this distance
	RimStartDistance = 420, -- mountain rim rises beyond this
	RimRisePerStud = 0.25,
	PoiRingMinDistance = 110, -- landmarks live outside the starter ring
	PoiRingMaxDistance = 420,
	PoiMinSeparation = 90,
	PoiTargetCount = 5,
	PoiMinPlaced = 4, -- validation minimum
	TreeAttemptsPerChunk = 14,
	RockAttemptsPerChunk = 3,
	BushAttemptsPerChunk = 5,
	StarterResourceRadius = 170,
	PondMinDistance = 55, -- fishing pond ring from campsite center
	PondMaxDistance = 85,
	PondRadius = 12,
	MinStarterTrees = 20, -- validation: reachable starting wood/cover
	GenerationYieldEveryColumns = 800,
}

-- Survival (MASTER_PLAN Phase 4). Maxima mirror plan §4.3. Rates are
-- provisional Phase 4 values (BALANCING.md only fixes cycle timings):
-- hunger 100 -> 0 over ~600 s (two physical cycles); starvation then
-- drains health; sprint/dash stamina rates mirror MovementClient's
-- constants until movement gating migrates server-side (keep in sync).
RunConfig.Survival = {
	MaxHealth = 100,
	MaxHunger = 100,
	MaxStamina = 100,
	HungerDrainPerSecond = 100 / 600,
	StarvationDamagePerSecond = 0.5,
	SprintStaminaDrainPerSecond = 24,
	StaminaRegenPerSecond = 20,
	DashStaminaCost = 25,
	ExhaustAt = 0.001,
	ExhaustRecoverAt = 40,
	FallSafeSpeed = 40, -- studs/s downward; below this, no damage
	FallDamagePerSpeed = 0.35,
	FallMaxDamage = 60,
}

-- Inventory (MASTER_PLAN Phase 5): 5-slot hotbar + 8 backpack slots.
RunConfig.Inventory = {
	HotbarSlots = 5,
	BackpackSlots = 8,
	TotalSlots = 13,
	PickupMaxDistance = 12, -- studs, server-validated on every pickup
}

-- Resource gathering (MASTER_PLAN Phase 6). Node yields/health are
-- per-harvest-hit; respawn timers restore depleted nodes.
RunConfig.Resources = {
	MaxDistance = 14, -- server-validated harvest range (studs)
	TreeHealth = 3,
	TreeWoodYield = 2,
	TreeStickYield = 1,
	TreeRespawnSeconds = 120,
	RockHealth = 2,
	RockStoneYield = 2,
	RockRespawnSeconds = 180,
	BerryHealth = 1,
	BerryYield = 2,
	BerryRespawnSeconds = 90,
	MaxTreeNodes = 40,
	MaxRockNodes = 20,
	BerryBushCount = 12,
	NodeSearchRadius = 200, -- only nodes this close to camp convert to harvestable
	PlayerHarvestCooldownSeconds = 0.4,
}

-- Campfire (MASTER_PLAN Phase 6.3-6.5). Fuel is tracked in seconds of
-- burn time; permanent level is separate from remaining fuel.
RunConfig.Campfire = {
	FuelPerWoodSeconds = 45,
	FuelPerStickSeconds = 12,
	BaseCapacitySeconds = 180,
	CapacityPerLevelSeconds = 120,
	LowFuelWarningSeconds = 30,
	LevelRadii = { 30, 45, 60, 75, 90, 110 }, -- protection radius by level
	UpgradeCosts = {
		[2] = { { Id = "wood", Count = 20 }, { Id = "stone", Count = 10 } },
		[3] = { { Id = "wood", Count = 35 }, { Id = "stone", Count = 20 }, { Id = "stick", Count = 10 } },
		[4] = { { Id = "wood", Count = 50 }, { Id = "stone", Count = 35 } },
		[5] = { { Id = "wood", Count = 70 }, { Id = "stone", Count = 50 }, { Id = "stick", Count = 20 } },
		[6] = { { Id = "wood", Count = 100 }, { Id = "stone", Count = 80 }, { Id = "stick", Count = 30 } },
	},
	MaxDistance = 14, -- server-validated fuel/upgrade range (studs)
}

-- Downed/revive (MASTER_PLAN Phase 7 death flow). Lethal damage enters
-- downed instead of death; bleed-out then kills. Revive by teammate
-- prompt restores ReviveHealth.
RunConfig.Downed = {
	BleedoutSeconds = 30,
	ReviveHealth = 30,
	ReviveMaxDistance = 10,
	ReviveHoldSeconds = 2,
}

-- Combat (Phase 7). Weapon damage/range live on item definitions;
-- these are the fallbacks and swing rules.
RunConfig.Combat = {
	AttackCooldownSeconds = 0.5,
	AttackStaminaCost = 10,
	UnarmedDamage = 5,
	UnarmedRange = 4,
	RangeTolerance = 1.5, -- extra studs allowed for latency/aim slack
	MinDot = 0.3, -- facing cone (~72 degrees half-angle) for target pick
}

-- Wildlife (Phase 7). Server AI with throttled pathfinding.
RunConfig.Animals = {
	RabbitCount = 8,
	DeerCount = 4,
	WolfCount = 3,
	SpawnMinDistance = 60, -- from campsite center
	SpawnMaxDistance = 280,
	RespawnSeconds = 60,
	RabbitHealth = 20,
	DeerHealth = 40,
	WolfHealth = 60,
	RabbitSpeed = 18,
	DeerSpeed = 20,
	WolfSpeed = 22,
	PreyFleeRadius = 14,
	WolfAggroRadius = 40,
	WolfAttackRange = 3.5,
	WolfAttackDamage = 8,
	WolfAttackCooldownSeconds = 1.2,
	LootMeatBySpecies = { rabbit = 1, deer = 2, wolf = 1 },
}

-- Horror (MASTER_PLAN Phase 8): the Hollow Stalker + encounter pacing.
-- Perception radii feed PerceptionMath.detectionScore; noise/hearing
-- radii scale with the movement-noise table above (crouch 0.25, walk
-- 1, sprint 2, dash 3). The stalker cannot be killed by weapons
-- (CombatService only targets animals) — light and distance are the
-- defenses, per plan §8.1.
RunConfig.Horror = {
	StalkerSpawnMinDistance = 110, -- from nearest player, at nightfall
	StalkerSpawnMaxDistance = 180,
	ObserveRadius = 90, -- perception max range for detection scoring
	HearingBaseRadius = 18, -- studs at noise 1.0; scaled by player noise
	AttackRange = 3,
	AttackDamage = 15,
	AttackCooldownSeconds = 2,
	AttackStaminaCost = 0, -- stalker hits bypass stamina gating costs (damage only)
	SpeedRoam = 8,
	SpeedObserve = 10,
	SpeedInvestigate = 13,
	SpeedStalk = 13,
	SpeedPursue = 20, -- faster than walk (16), slower than sprint (34)
	DetectionInvestigate = 0.2,
	DetectionObserve = 0.35,
	DetectionStalk = 0.55,
	DetectionPursue = 0.8,
	EncounterMinIntervalSeconds = 45,
	EncounterMaxIntervalSeconds = 75,
}

-- Fishing (Phase 10). Prompt-hold at the pond dock starts a timed
-- catch; the server revalidates rod possession, alive state, and
-- distance when the catch lands. Golden fish is a rare catch.
RunConfig.Fishing = {
	MinWaitSeconds = 3,
	MaxWaitSeconds = 7,
	GoldenChance = 0.1,
}

-- Rescues (MASTER_PLAN Phase 12): four survivors held at landmarks,
-- each guarded by wolves; bandage to stabilize, escort to campfire.
RunConfig.Quests = {
	SurvivorCount = 4,
	GuardWolvesPerSurvivor = 2,
	RescueBandageItem = "bandage",
	DeliveryRadius = 18, -- studs from campfire pit that counts as rescued
	FollowSpeed = 15,
}

-- Raids/dungeon/boss (MASTER_PLAN Phase 13).
RunConfig.Raids = {
	MinPhysicalNight = 1,
	ChancePerNight = 0.65,
	RaiderCount = 3,
	RaiderHealth = 50,
	RaiderSpeed = 18,
	RaiderDamage = 7,
	StructureDamage = 10,
	AttackCooldownSeconds = 1.2,
}

RunConfig.Dungeon = {
	CenterX = 300,
	CenterY = -80,
	CenterZ = -200,
	RoomSize = 24,
	BossHealth = 600,
	BossSpeed = 17,
	BossBiteDamage = 20,
	BossSlamDamage = 25,
	BossAttackCooldownSeconds = 3,
	BossSlamTelegraphSeconds = 1,
}

-- Loot containers (Phase 11/14): guaranteed item(s) plus weighted rolls.
-- Respawn resets containers at dawn.
RunConfig.Loot = {
	RespawnAtDawn = true,
	DiscoveryRadius = 40,
}

-- Weather & events (Phase 14). Weights are relative pick weights.
RunConfig.Weather = {
	Weights = { Clear = 50, Rain = 25, Fog = 15, Wind = 5, Storm = 5 },
	SupplyDropChancePerDay = 0.4,
	SupplyDropMinDelaySeconds = 30,
	SupplyDropMaxDelaySeconds = 70,
}

-- Merchant (Phase 15): rotating daily trades at the campfire wanderer.
-- Each trade can be redeemed once per player per day (dawn resets).
RunConfig.Merchant = {
	Trades = {
		{ Id = "cooked_meal", Name = "Cooked Meal", Give = { { Id = "wood", Count = 5 } }, Take = { { Id = "cooked_meat", Count = 1 } } },
		{ Id = "bandage", Name = "Bandage", Give = { { Id = "berry", Count = 3 } }, Take = { { Id = "bandage", Count = 1 } } },
		{ Id = "seeds", Name = "Seeds", Give = { { Id = "berry", Count = 2 } }, Take = { { Id = "seeds", Count = 2 } } },
		{ Id = "stew", Name = "Stew", Give = { { Id = "raw_meat", Count = 2 } }, Take = { { Id = "stew", Count = 1 } } },
		{ Id = "torch", Name = "Torch", Give = { { Id = "stick", Count = 3 } }, Take = { { Id = "torch", Count = 1 } } },
		{ Id = "treasure", Name = "Golden Fish", Give = { { Id = "stone", Count = 15 } }, Take = { { Id = "golden_fish", Count = 1 } } },
	},
	MaxDistance = 14,
}

-- Performance budgets (Phase 21 targets; measured on devices later).
RunConfig.Performance = {
	TargetMobileFps = 30,
	TargetPcFps = 60,
	-- Instance budgets for generated content (parts are the main cost).
	MaxVegetationInstances = 2500,
	MaxStructures = 200,
}

return RunConfig
