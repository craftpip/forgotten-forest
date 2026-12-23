-- LootDefinitions: weighted loot tables per container type (Phase 11).
-- Guaranteed entries are the progression-critical items (checked for
-- capacity before the container opens); rolls are bonus loot. Weights
-- are relative, not percentages.

local LootDefinitions = {
	supply_cache = {
		Guaranteed = { { Id = "stone", Count = 2 } },
		Rolls = {
			{ Id = "wood", Count = 3, Weight = 30 },
			{ Id = "stick", Count = 2, Weight = 25 },
			{ Id = "berry", Count = 2, Weight = 20 },
			{ Id = "raw_meat", Count = 1, Weight = 15 },
			{ Id = "torch", Count = 1, Weight = 10 },
		},
	},
	ruined_cabin = {
		Guaranteed = { { Id = "wood", Count = 3 } },
		Rolls = {
			{ Id = "stick", Count = 2, Weight = 30 },
			{ Id = "berry", Count = 2, Weight = 25 },
			{ Id = "stone", Count = 2, Weight = 20 },
			{ Id = "seeds", Count = 1, Weight = 15 },
			{ Id = "bandage", Count = 1, Weight = 10 },
		},
	},
	abandoned_camp = {
		Guaranteed = { { Id = "berry", Count = 2 } },
		Rolls = {
			{ Id = "wood", Count = 2, Weight = 30 },
			{ Id = "stick", Count = 2, Weight = 25 },
			{ Id = "raw_meat", Count = 1, Weight = 20 },
			{ Id = "seeds", Count = 1, Weight = 15 },
			{ Id = "bandage", Count = 1, Weight = 10 },
		},
	},
	watchtower = {
		Guaranteed = { { Id = "stick", Count = 3 } },
		Rolls = {
			{ Id = "stone", Count = 2, Weight = 30 },
			{ Id = "berry", Count = 2, Weight = 25 },
			{ Id = "seeds", Count = 1, Weight = 20 },
			{ Id = "torch", Count = 1, Weight = 15 },
			{ Id = "bandage", Count = 1, Weight = 10 },
		},
	},
	dungeon = {
		Guaranteed = { { Id = "golden_fish", Count = 1 }, { Id = "stew", Count = 1 } },
		Rolls = {
			{ Id = "cooked_meat", Count = 2, Weight = 30 },
			{ Id = "bandage", Count = 2, Weight = 25 },
			{ Id = "stone", Count = 4, Weight = 25 },
			{ Id = "torch", Count = 1, Weight = 20 },
		},
	},
}

return LootDefinitions
