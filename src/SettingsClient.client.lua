-- SettingsClient (client, Phase 20-lite): player settings panel.
-- Functional controls only (no decorative stubs):
--   Mouse sensitivity     -> UserInputService.MouseDeltaSensitivity
--   Reduced effects       -> ReducedEffects player attribute read by
--                            HorrorClient (softens the fear vignette)
-- Volume/graphics controls need per-sound/device work and arrive with
-- the full Phase 20 audio pass; they are intentionally absent here.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "SettingsHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "SettingsPanel"
panel.Parent = gui
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.45, 0)
panel.Size = UDim2.new(0, 360, 0, 220)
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
title.Text = "SETTINGS"

local sensitivityLabel = Instance.new("TextLabel")
sensitivityLabel.Parent = panel
sensitivityLabel.Position = UDim2.new(0, 14, 0, 48)
sensitivityLabel.Size = UDim2.new(1, -28, 0, 20)
sensitivityLabel.BackgroundTransparency = 1
sensitivityLabel.Font = Enum.Font.Code
sensitivityLabel.TextSize = 14
sensitivityLabel.TextColor3 = Color3.fromRGB(225, 229, 238)
sensitivityLabel.TextXAlignment = Enum.TextXAlignment.Left
sensitivityLabel.Text = "Mouse sensitivity: 0.50"

local function makeButton(name, y, text, onClick)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Parent = panel
	button.Position = UDim2.new(0, 14, 0, y)
	button.Size = UDim2.new(0, 150, 0, 38)
	button.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = Color3.fromRGB(235, 238, 245)
	button.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	button.MouseButton1Click:Connect(onClick)
	return button
end

local function refreshSensitivity()
	local value = UserInputService.MouseDeltaSensitivity
	sensitivityLabel.Text = string.format("Mouse sensitivity: %.2f", value)
end

local minusButton = makeButton("SensMinus", 76, "Sensitivity -", function()
	UserInputService.MouseDeltaSensitivity = math.max(0.1, UserInputService.MouseDeltaSensitivity - 0.1)
	refreshSensitivity()
end)
local plusButton = makeButton("SensPlus", 122, "Sensitivity +", function()
	UserInputService.MouseDeltaSensitivity = math.min(3, UserInputService.MouseDeltaSensitivity + 0.1)
	refreshSensitivity()
end)
plusButton.Position = UDim2.new(0, 176, 0, 76)

local reducedButton = makeButton("ReducedEffects", 168, "Reduced effects: OFF", function()
	local current = player:GetAttribute("ReducedEffects") == true
	player:SetAttribute("ReducedEffects", not current)
	reducedButton.Text = "Reduced effects: " .. (not current and "ON" or "OFF")
end)

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "SettingsToggle"
toggleButton.Parent = gui
toggleButton.Position = UDim2.new(0, 16, 0, 544)
toggleButton.Size = UDim2.new(0, 84, 0, 44)
toggleButton.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
toggleButton.BackgroundTransparency = 0.15
toggleButton.BorderSizePixel = 0
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 13
toggleButton.TextColor3 = Color3.fromRGB(225, 229, 238)
toggleButton.Text = "SETTINGS"
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 10)
toggleCorner.Parent = toggleButton

toggleButton.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		refreshSensitivity()
	end
end)

player:SetAttribute("ReducedEffects", player:GetAttribute("ReducedEffects") or false)
refreshSensitivity()
