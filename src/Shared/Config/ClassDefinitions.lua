-- ClassDefinitions: the nine starting classes (Phase 17, plan §17).
-- Passive is a stable hook id consumed by the owning service:
--   survivor  - none (balanced baseline)
--   lumberjack- ResourceService: +1 wood per tree harvest
--   scout     - SurvivalService: +25% stamina regen off-sprint
--   hunter    - CombatService: +25% melee damage
--   medic     - InventoryService: +50% healing from consumables
--   engineer  - BuildingService: placement costs x0.8 (ceil per entry)
--   farmer    - BuildingService: farm grows 25% faster, harvest always returns seed
--   beastmaster- AnimalService: companion limit 2 (others 1)
--   defender  - SurvivalService: -20% damage taken
-- Starting kits grant once at selection (ClassService). Class XP/level
-- are session-tracked here; persistence lands in Phase 19.

local ClassDefinitions = {
	survivor = {
		Id = "survivor", Name = "Survivor", Passive = "none",
		Desc = "Balanced. No passive, no weakness.",
		Kit = { { Id = "berry", Count = 2 } },
	},
	lumberjack = {
		Id = "lumberjack", Name = "Lumberjack", Passive = "lumberjack",
		Desc = "+1 Wood from every tree harvest. Starts with an Axe.",
		Kit = { { Id = "axe", Count = 1 } },
	},
	scout = {
		Id = "scout", Name = "Scout", Passive = "scout",
		Desc = "+25% stamina regeneration when not sprinting.",
		Kit = { { Id = "bandage", Count = 1 }, { Id = "berry", Count = 1 } },
	},
	hunter = {
		Id = "hunter", Name = "Hunter", Passive = "hunter",
		Desc = "+25% melee damage. Starts with a Spear.",
		Kit = { { Id = "spear", Count = 1 }, { Id = "raw_meat", Count = 2 } },
	},
	medic = {
		Id = "medic", Name = "Medic", Passive = "medic",
		Desc = "+50% healing from bandages and cooked food.",
		Kit = { { Id = "bandage", Count = 3 } },
	},
	engineer = {
		Id = "engineer", Name = "Engineer", Passive = "engineer",
		Desc = "Building costs 20% less. Starts with resources.",
		Kit = { { Id = "wood", Count = 10 }, { Id = "stick", Count = 4 } },
	},
	farmer = {
		Id = "farmer", Name = "Farmer", Passive = "farmer",
		Desc = "Farms grow 25% faster; harvests always return seeds.",
		Kit = { { Id = "seeds", Count = 3 }, { Id = "berry", Count = 1 } },
	},
	beastmaster = {
		Id = "beastmaster", Name = "Beastmaster", Passive = "beastmaster",
		Desc = "Keep up to 2 animal companions. Starts with berries.",
		Kit = { { Id = "berry", Count = 4 } },
	},
	defender = {
		Id = "defender", Name = "Defender", Passive = "defender",
		Desc = "Take 20% less damage. Starts with stone and a bandage.",
		Kit = { { Id = "stone", Count = 8 }, { Id = "bandage", Count = 1 } },
	},
}

return ClassDefinitions
