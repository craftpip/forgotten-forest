-- CraftClient (client, Phase 9): crafting menu.
-- C (or the CRAFT touch button) toggles a recipe list. Buttons show
-- material affordability from the server InventorySnapshot attribute;
-- the server CraftingService remains the authority for station tier,
-- materials, and capacity. Clicking a recipe fires CraftItem.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RecipeDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("RecipeDefinitions"))
local InventoryMath = require(Shared:WaitForChild("Utilities"):WaitForChild("InventoryMath"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local craftRemote = remotes:WaitForChild("CraftItem")

local gui = Instance.new("ScreenGui")
gui.Name = "CraftHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "CraftPanel"
panel.Parent = gui
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.45, 0)
panel.Size = UDim2.new(0, 380, 0, 330)
panel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Visible = false
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Parent = panel
title.Position = UDim2.new(0, 14, 0, 10)
title.Size = UDim2.new(1, -28, 0, 22)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "CRAFTING (need lit campfire / bench / station)"

local sorted = {}
for id, recipe in pairs(RecipeDefinitions) do
	table.insert(sorted, { Id = id, Recipe = recipe })
end
table.sort(sorted, function(a, b)
	if a.Recipe.Tier ~= b.Recipe.Tier then
		return a.Recipe.Tier < b.Recipe.Tier
	end
	return a.Recipe.Name < b.Recipe.Name
end)

local buttons = {}
for i, entry in ipairs(sorted) do
	local recipe = entry.Recipe
	local costParts = {}
	for _, costEntry in ipairs(recipe.Cost) do
		table.insert(costParts, costEntry.Id .. " x" .. tostring(costEntry.Count))
	end
	local button = Instance.new("TextButton")
	button.Name = "Craft_" .. entry.Id
	button.Parent = panel
	button.Position = UDim2.new(0, 14, 0, 40 + (i - 1) * 42)
	button.Size = UDim2.new(1, -28, 0, 36)
	button.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 13
	button.TextColor3 = Color3.fromRGB(235, 238, 245)
	button.Text = recipe.Name .. " (T" .. tostring(recipe.Tier) .. ") — " .. table.concat(costParts, ", ")
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	local recipeId = entry.Id
	button.MouseButton1Click:Connect(function()
		craftRemote:FireServer(recipeId)
	end)
	buttons[entry.Id] = { Button = button, Recipe = recipe }
end

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "CraftToggle"
toggleButton.Parent = gui
toggleButton.Position = UDim2.new(0, 16, 0, 330)
toggleButton.Size = UDim2.new(0, 84, 0, 44)
toggleButton.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
toggleButton.BackgroundTransparency = 0.15
toggleButton.BorderSizePixel = 0
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.TextColor3 = Color3.fromRGB(225, 229, 238)
toggleButton.Text = "CRAFT"
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 10)
toggleCorner.Parent = toggleButton

local function refreshAffordability()
	local slots = InventoryMath.decodeSnapshot(player:GetAttribute("InventorySnapshot"), 13)
	local counts = {}
	for _, slot in ipairs(slots) do
		if slot then
			counts[slot.Id] = (counts[slot.Id] or 0) + slot.Count
		end
	end
	for id, entry in pairs(buttons) do
		local affordable = true
		for _, costEntry in ipairs(entry.Recipe.Cost) do
			if (counts[costEntry.Id] or 0) < costEntry.Count then
				affordable = false
			end
		end
		entry.Button.BackgroundColor3 = affordable
			and Color3.fromRGB(52, 84, 56)
			or Color3.fromRGB(28, 31, 40)
	end
end

local function togglePanel()
	panel.Visible = not panel.Visible
	if panel.Visible then
		refreshAffordability()
	end
end

toggleButton.MouseButton1Click:Connect(togglePanel)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.C then
		togglePanel()
	end
end)
player:GetAttributeChangedSignal("InventorySnapshot"):Connect(function()
	if panel.Visible then
		refreshAffordability()
	end
end)
