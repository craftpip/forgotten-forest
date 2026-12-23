-- ClassClient (client, Phase 17): class selection menu.
-- L (or the CLASS touch button) toggles the panel (9 classes with
-- passive + kit text). Clicking fires SelectClass; the server grants
-- the kit once and locks the choice for the run. Once selected, the
-- panel shows the chosen class and cannot change it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("ClassDefinitions"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local selectRemote = remotes:WaitForChild("SelectClass")

local gui = Instance.new("ScreenGui")
gui.Name = "ClassHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "ClassPanel"
panel.Parent = gui
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.48, 0)
panel.Size = UDim2.new(0, 430, 0, 470)
panel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
panel.BackgroundTransparency = 0.06
panel.BorderSizePixel = 0
panel.Visible = false
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Parent = panel
title.Position = UDim2.new(0, 14, 0, 10)
title.Size = UDim2.new(1, -28, 0, 24)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "CHOOSE YOUR CLASS (one per run)"

local ORDER = {
	"survivor", "lumberjack", "scout", "hunter", "medic",
	"engineer", "farmer", "beastmaster", "defender",
}
local buttons = {}
for i, classId in ipairs(ORDER) do
	local def = ClassDefinitions[classId]
	local kitParts = {}
	for _, kitEntry in ipairs(def.Kit) do
		table.insert(kitParts, kitEntry.Id .. " x" .. tostring(kitEntry.Count))
	end
	local button = Instance.new("TextButton")
	button.Name = "Class_" .. classId
	button.Parent = panel
	button.Position = UDim2.new(0, 14, 0, 42 + (i - 1) * 46)
	button.Size = UDim2.new(1, -28, 0, 40)
	button.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 12
	button.TextColor3 = Color3.fromRGB(235, 238, 245)
	button.Text = def.Name .. ": " .. def.Desc .. "  [Kit: " .. table.concat(kitParts, ", ") .. "]"
	button.TextWrapped = true
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	local id = classId
	button.MouseButton1Click:Connect(function()
		selectRemote:FireServer(id)
	end)
	buttons[classId] = button
end

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "ClassToggle"
toggleButton.Parent = gui
toggleButton.Position = UDim2.new(0, 16, 0, 492)
toggleButton.Size = UDim2.new(0, 84, 0, 44)
toggleButton.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
toggleButton.BackgroundTransparency = 0.15
toggleButton.BorderSizePixel = 0
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.TextColor3 = Color3.fromRGB(225, 229, 238)
toggleButton.Text = "CLASS"
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 10)
toggleCorner.Parent = toggleButton

local function refreshSelection()
	local chosen = player:GetAttribute("ClassId")
	for classId, button in pairs(buttons) do
		button.BackgroundColor3 = chosen == classId
			and Color3.fromRGB(86, 110, 140)
			or Color3.fromRGB(28, 31, 40)
	end
	if chosen then
		title.Text = "CLASS: " .. string.upper(tostring(chosen)) .. "  (locked for this run)"
	end
end

local function togglePanel()
	panel.Visible = not panel.Visible
	if panel.Visible then
		refreshSelection()
	end
end

toggleButton.MouseButton1Click:Connect(togglePanel)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.L then
		togglePanel()
	end
end)
player:GetAttributeChangedSignal("ClassId"):Connect(refreshSelection)
refreshSelection()
