-- BuildingDefinitions: placeable structures (Phase 9, plan §9.2).
-- Cost entries reference ItemDefinitions ids and are deducted by
-- BuildingService after validation; dismantling refunds the same cost.
-- Size is the footprint/full size in studs (X width, Y height, Z depth).
-- Rgb tints the main material. Order is the BuildClient cycle order.

local BuildingDefinitions = {
	Order = {
		"wooden_wall",
		"fence",
		"bed",
		"storage_box",
		"farm_plot",
		"crafting_bench",
		"cooking_station",
	},
	Definitions = {
		wooden_wall = {
			Id = "wooden_wall",
			Name = "Wooden Wall",
			Size = { 8, 6, 0.6 },
			Health = 250,
			Cost = { { Id = "wood", Count = 5 } },
			Rgb = { 120, 80, 45 },
		},
		fence = {
			Id = "fence",
			Name = "Fence",
			Size = { 8, 3, 0.6 },
			Health = 60,
			Cost = { { Id = "wood", Count = 2 } },
			Rgb = { 110, 76, 42 },
		},
		bed = {
			Id = "bed",
			Name = "Bed",
			Size = { 6, 2.5, 10 },
			Health = 80,
			Cost = { { Id = "wood", Count = 8 }, { Id = "stick", Count = 4 } },
			Rgb = { 140, 100, 64 },
		},
		storage_box = {
			Id = "storage_box",
			Name = "Storage Box",
			Size = { 3.5, 3, 3.5 },
			Health = 120,
			Cost = { { Id = "wood", Count = 6 } },
			Rgb = { 130, 92, 52 },
		},
		farm_plot = {
			Id = "farm_plot",
			Name = "Farm Plot",
			Size = { 6, 1, 6 },
			Health = 60,
			Cost = { { Id = "wood", Count = 4 }, { Id = "stick", Count = 4 } },
			Rgb = { 96, 70, 44 },
		},
		crafting_bench = {
			Id = "crafting_bench",
			Name = "Crafting Bench",
			Size = { 5, 3, 3 },
			Health = 100,
			Cost = { { Id = "wood", Count = 10 }, { Id = "stick", Count = 4 } },
			Rgb = { 125, 88, 50 },
		},
		cooking_station = {
			Id = "cooking_station",
			Name = "Cooking Station",
			Size = { 4, 3.5, 4 },
			Health = 150,
			Cost = { { Id = "wood", Count = 10 }, { Id = "stone", Count = 15 } },
			Rgb = { 112, 112, 118 },
		},
	},
}

return BuildingDefinitions
