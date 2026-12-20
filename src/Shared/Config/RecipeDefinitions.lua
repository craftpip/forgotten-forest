-- RecipeDefinitions: data-driven crafting recipes (Phase 9, plan §9.1).
-- Tier gates: 1 = lit campfire, 2 = crafting bench, 3 = cooking
-- station. Costs reference ItemDefinitions ids; Result is granted by
-- CraftingService after affordability + capacity checks. Tiers 4–5
-- from the plan arrive with their structures/content in later phases.

local RecipeDefinitions = {
	axe = {
		Id = "axe",
		Name = "Stone Axe",
		Tier = 1,
		Cost = {
			{ Id = "wood", Count = 2 },
			{ Id = "stone", Count = 1 },
			{ Id = "stick", Count = 2 },
		},
		Result = { Id = "axe", Count = 1 },
	},
	torch = {
		Id = "torch",
		Name = "Torch",
		Tier = 1,
		Cost = {
			{ Id = "stick", Count = 2 },
		},
		Result = { Id = "torch", Count = 1 },
	},
	bandage = {
		Id = "bandage",
		Name = "Berry Bandage",
		Tier = 1,
		Cost = {
			{ Id = "berry", Count = 2 },
		},
		Result = { Id = "bandage", Count = 1 },
	},
	spear = {
		Id = "spear",
		Name = "Spear",
		Tier = 2,
		Cost = {
			{ Id = "wood", Count = 3 },
			{ Id = "stone", Count = 1 },
			{ Id = "stick", Count = 2 },
		},
		Result = { Id = "spear", Count = 1 },
	},
	bow = {
		Id = "bow",
		Name = "Bow",
		Tier = 2,
		Cost = {
			{ Id = "wood", Count = 4 },
			{ Id = "stick", Count = 6 },
		},
		Result = { Id = "bow", Count = 1 },
	},
	cooked_meat = {
		Id = "cooked_meat",
		Name = "Cooked Meat",
		Tier = 3,
		Cost = {
			{ Id = "raw_meat", Count = 1 },
		},
		Result = { Id = "cooked_meat", Count = 1 },
	},
}

return RecipeDefinitions
