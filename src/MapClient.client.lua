-- MapClient (client, Phase 11): lightweight world map + compass.
-- The map is a schematic 280px panel (no rendered duplicate world):
-- player dot (live), campsite marker, and discovered POI markers
-- (server DiscoveredPOIs attribute, fog-of-war by proximity).
-- Toggle with M or the MAP touch button. Compass heading comes from
-- the camera look vector (North = -Z).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local WORLD_HALF = 512
local MAP_SIZE = 280

local gui = Instance.new("ScreenGui")
gui.Name = "MapHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Compass (always visible, top-center)
local compass = Instance.new("TextLabel")
compass.Name = "Compass"
compass.Parent = gui
compass.AnchorPoint = Vector2.new(0.5, 0)
compass.Position = UDim2.new(0.5, 0, 0, 8)
compass.Size = UDim2.new(0, 200, 0, 24)
compass.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
compass.BackgroundTransparency = 0.35
compass.BorderSizePixel = 0
compass.Font = Enum.Font.GothamBold
compass.TextSize = 15
compass.TextColor3 = Color3.fromRGB(235, 238, 245)
compass.Text = "N 000°"
local compassCorner = Instance.new("UICorner")
compassCorner.CornerRadius = UDim.new(0, 8)
compassCorner.Parent = compass

-- Map panel
local panel = Instance.new("Frame")
panel.Name = "MapPanel"
panel.Parent = gui
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.45, 0)
panel.Size = UDim2.new(0, MAP_SIZE + 24, 0, MAP_SIZE + 44)
panel.BackgroundColor3 = Color3.fromRGB(20, 30, 22)
panel.BackgroundTransparency = 0.05
panel.BorderSizePixel = 0
panel.Visible = false
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Parent = panel
title.Position = UDim2.new(0, 12, 0, 6)
title.Size = UDim2.new(1, -24, 0, 20)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(235, 238, 245)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "MAP  (undiscovered areas hidden)"

local mapArea = Instance.new("Frame")
mapArea.Name = "MapArea"
mapArea.Parent = panel
mapArea.Position = UDim2.new(0, 12, 0, 32)
mapArea.Size = UDim2.new(0, MAP_SIZE, 0, MAP_SIZE)
mapArea.BackgroundColor3 = Color3.fromRGB(32, 48, 38)
mapArea.BorderSizePixel = 0

local campMarker = Instance.new("Frame")
campMarker.Name = "CampMarker"
campMarker.Parent = mapArea
campMarker.AnchorPoint = Vector2.new(0.5, 0.5)
campMarker.Position = UDim2.new(0.5, 0, 0.5, 0)
campMarker.Size = UDim2.new(0, 10, 0, 10)
campMarker.BackgroundColor3 = Color3.fromRGB(255, 170, 60)
campMarker.BorderSizePixel = 0

local playerMarker = Instance.new("Frame")
playerMarker.Name = "PlayerMarker"
playerMarker.Parent = mapArea
playerMarker.AnchorPoint = Vector2.new(0.5, 0.5)
playerMarker.Size = UDim2.new(0, 8, 0, 8)
playerMarker.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
playerMarker.BorderSizePixel = 0

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "MapToggle"
toggleButton.Parent = gui
toggleButton.Position = UDim2.new(0, 16, 0, 384)
toggleButton.Size = UDim2.new(0, 84, 0, 44)
toggleButton.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
toggleButton.BackgroundTransparency = 0.15
toggleButton.BorderSizePixel = 0
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.TextColor3 = Color3.fromRGB(225, 229, 238)
toggleButton.Text = "MAP"
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 10)
toggleCorner.Parent = toggleButton

local function worldToMap(pos)
	local fx = (pos.X / (WORLD_HALF * 2) + 0.5) * MAP_SIZE
	local fz = (pos.Z / (WORLD_HALF * 2) + 0.5) * MAP_SIZE
	return UDim2.new(0, fx, 0, fz)
end

local poiMarkers = {}
local function refreshPoiMarkers()
	for _, marker in ipairs(poiMarkers) do
		marker:Destroy()
	end
	table.clear(poiMarkers)
	local generated = workspace:FindFirstChild("GeneratedWorld")
	local landmarks = generated and generated:FindFirstChild("Landmarks")
	if not landmarks then
		return
	end
	local discovered = {}
	for name in string.gmatch(player:GetAttribute("DiscoveredPOIs") or "", "[^,]+") do
		discovered[name] = true
	end
	for _, poi in ipairs(landmarks:GetChildren()) do
		if discovered[poi.Name] then
			local marker = Instance.new("Frame")
			marker.Name = "PoiMarker"
			marker.Parent = mapArea
			marker.AnchorPoint = Vector2.new(0.5, 0.5)
			marker.Position = worldToMap(poi:GetPivot().Position)
			marker.Size = UDim2.new(0, 9, 0, 9)
			marker.BackgroundColor3 = Color3.fromRGB(255, 210, 90)
			marker.BorderSizePixel = 0
			table.insert(poiMarkers, marker)
		end
	end
end

local function toggleMap()
	panel.Visible = not panel.Visible
	if panel.Visible then
		refreshPoiMarkers()
	end
end

toggleButton.MouseButton1Click:Connect(toggleMap)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.M then
		toggleMap()
	end
end)
player:GetAttributeChangedSignal("DiscoveredPOIs"):Connect(function()
	if panel.Visible then
		refreshPoiMarkers()
	end
end)

local CARDINALS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if camera then
		local look = camera.CFrame.LookVector
		local degrees = math.deg(math.atan2(-look.X, -look.Z)) % 360
		local cardinal = CARDINALS[math.floor((degrees + 22.5) / 45) % 8 + 1]
		compass.Text = string.format("%s %03d°", cardinal, math.floor(degrees))
	end
	if panel.Visible then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			playerMarker.Position = worldToMap(root.Position)
		end
	end
end)
