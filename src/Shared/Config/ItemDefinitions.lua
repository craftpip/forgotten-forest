-- ItemDefinitions: data-driven item catalogue (MASTER_PLAN Phase 5).
-- Stable string IDs are the save/network identity of an item — never
-- rename an Id once shipped. Pure data (RGB arrays, no Color3) so the
-- same module loads in headless lua5.4 tests and in Roblox.
-- Fields: Name, Category, StackLimit, FoodValue (hunger restored),
-- FuelValue (campfire fuel, Phase 6), Rgb (world pickup tint).

local ItemDefinitions = {
	wood = {
		Id = "wood",
		Name = "Wood",
		Category = "Resource",
		StackLimit = 99,
		FoodValue = 0,
		FuelValue = 4,
		Rgb = { 140, 100, 60 },
	},
	stone = {
		Id = "stone",
		Name = "Stone",
		Category = "Resource",
		StackLimit = 99,
		FoodValue = 0,
		FuelValue = 0,
		Rgb = { 120, 122, 130 },
	},
	stick = {
		Id = "stick",
		Name = "Stick",
		Category = "Resource",
		StackLimit = 99,
		FoodValue = 0,
		FuelValue = 1,
		Rgb = { 110, 84, 48 },
	},
	berry = {
		Id = "berry",
		Name = "Berries",
		Category = "Food",
		StackLimit = 20,
		FoodValue = 25,
		FuelValue = 0,
		Rgb = { 90, 170, 80 },
	},
	club = {
		Id = "club",
		Name = "Club",
		Category = "Weapon",
		StackLimit = 1,
		FoodValue = 0,
		FuelValue = 0,
		Damage = 12,
		Range = 5,
		Rgb = { 120, 84, 48 },
	},
	axe = {
		Id = "axe",
		Name = "Axe",
		Category = "Weapon",
		StackLimit = 1,
		FoodValue = 0,
		FuelValue = 0,
		Damage = 18,
		Range = 5.5,
		Rgb = { 150, 150, 155 },
	},
	raw_meat = {
		Id = "raw_meat",
		Name = "Raw Meat",
		Category = "Food",
		StackLimit = 10,
		FoodValue = 12,
		FuelValue = 0,
		Rgb = { 175, 85, 75 },
	},
}

return ItemDefinitions
