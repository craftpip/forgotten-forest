-- CraftingService (server, Phase 9): tier-gated crafting.
-- Clients request a recipe by id (CraftItem remote); the server
-- validates the recipe, the player's station tier (lit campfire = 1,
-- crafting bench nearby = 2, cooking station nearby = 3), material
-- affordability, and result capacity, then deducts and grants
-- atomically. No yields between checks, so spam cannot dupe crafts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RecipeDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("RecipeDefinitions"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local CraftingMath = require(Shared:WaitForChild("Utilities"):WaitForChild("CraftingMath"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local CampfireService = require(script.Parent:WaitForChild("CampfireService"))
local ClassService = require(script.Parent:WaitForChild("ClassService"))
local BuildingService = require(script.Parent:WaitForChild("BuildingService"))

local CraftingService = {}
local lastCraftAt = {} -- [Player] = os.clock()

local function stationTierFor(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return 0
	end
	local nearCooking, nearBench = BuildingService.StationTierAt(root.Position)
	local nearFire = CampfireService.IsProtected(root.Position)
	return CraftingMath.maxStationTier(nearFire, nearBench, nearCooking)
end

local function attemptCraft(player, rawRecipeId)
	if player:GetAttribute("Downed") == true then
		return false
	end
	local now = os.clock()
	local last = lastCraftAt[player]
	if last and (now - last) < 0.25 then
		return false
	end
	local recipeId = Validate.string(rawRecipeId, 32)
	local recipe = recipeId and RecipeDefinitions[recipeId] or nil
	if not recipe then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	local counts = {}
	for _, entry in ipairs(recipe.Cost) do
		counts[entry.Id] = InventoryService.CountItem(player, entry.Id)
	end
	local tier = stationTierFor(player)
	local ok = CraftingMath.canCraft(recipe, tier, counts)
	if not ok then
		return false
	end
	if not InventoryService.CanFit(player, recipe.Result.Id, recipe.Result.Count) then
		return false
	end
	lastCraftAt[player] = now
	for _, entry in ipairs(recipe.Cost) do
		InventoryService.RemoveItemById(player, entry.Id, entry.Count)
	end
	local granted = InventoryService.AddItemForPlayer(player, recipe.Result.Id, recipe.Result.Count)
	if granted then
		ClassService.AddXP(player, 10)
	end
	return granted
end

function CraftingService.Init(craftRemote)
	assert(craftRemote, "CraftItem remote required")
	craftRemote.OnServerEvent:Connect(function(player, rawRecipeId)
		attemptCraft(player, rawRecipeId)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastCraftAt[player] = nil
	end)
end

CraftingService.AttemptCraft = attemptCraft
CraftingService.StationTierFor = stationTierFor

return CraftingService
