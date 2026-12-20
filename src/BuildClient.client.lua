-- BuildClient (client, Phase 9): placement preview + requests.
-- B toggles build mode, [ / ] cycle structures, R rotates 45°, F places.
-- The ghost part is client-local presentation only; BuildingService
-- (server) revalidates position/cost/overlap on every placement.
-- While build mode is on, the BuildMode player attribute tells
-- InventoryClient/MovementClient to stand down from F-use and attacks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingDefinitions = require(
	Shared:WaitForChild("Config"):WaitForChild("BuildingDefinitions")
)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local placeRemote = remotes:WaitForChild("PlaceStructure")

local buildMode = false
local selectedIndex = 1
local yawDegrees = 0

local gui = Instance.new("ScreenGui")
gui.Name = "BuildHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local menu = Instance.new("TextLabel")
menu.Name = "BuildMenu"
menu.Parent = gui
menu.Position = UDim2.new(0, 16, 0, 230)
menu.Size = UDim2.new(0, 320, 0, 64)
menu.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
menu.BackgroundTransparency = 0.15
menu.BorderSizePixel = 0
menu.Font = Enum.Font.Code
menu.TextSize = 13
menu.TextColor3 = Color3.fromRGB(225, 229, 238)
menu.TextXAlignment = Enum.TextXAlignment.Left
menu.TextYAlignment = Enum.TextYAlignment.Top
menu.Visible = false
local menuCorner = Instance.new("UICorner")
menuCorner.CornerRadius = UDim.new(0, 10)
menuCorner.Parent = menu

local ghost = Instance.new("Part")
ghost.Name = "BuildGhost"
ghost.Anchored = true
ghost.CanCollide = false
ghost.CanQuery = false
ghost.Transparency = 0.45
ghost.Material = Enum.Material.Neon
ghost.Color = Color3.fromRGB(90, 200, 255)
ghost.Size = Vector3.new(8, 6, 0.6)
ghost.Parent = workspace

local function selectedDef()
	local id = BuildingDefinitions.Order[selectedIndex]
	return BuildingDefinitions.Definitions[id]
end

local function costText(def)
	local parts = {}
	for _, entry in ipairs(def.Cost) do
		table.insert(parts, entry.Id .. " x" .. tostring(entry.Count))
	end
	return table.concat(parts, ", ")
end

local function refreshMenu()
	local def = selectedDef()
	menu.Text = "BUILD: " .. def.Name
		.. "\nCost: " .. costText(def)
		.. "\n[ ] select · R rotate · F place · B exit"
	ghost.Size = Vector3.new(def.Size[1], def.Size[2], def.Size[3])
end

local function setBuildMode(enabled)
	buildMode = enabled
	menu.Visible = enabled
	ghost.Transparency = enabled and 0.45 or 1
	player:SetAttribute("BuildMode", enabled)
	if enabled then
		refreshMenu()
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		setBuildMode(not buildMode)
		return
	end
	if not buildMode then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftBracket then
		selectedIndex = ((selectedIndex - 2) % #BuildingDefinitions.Order) + 1
		refreshMenu()
	elseif input.KeyCode == Enum.KeyCode.RightBracket then
		selectedIndex = (selectedIndex % #BuildingDefinitions.Order) + 1
		refreshMenu()
	elseif input.KeyCode == Enum.KeyCode.R then
		yawDegrees = (yawDegrees + 45) % 360
	elseif input.KeyCode == Enum.KeyCode.F then
		local def = selectedDef()
		local groundPos = Vector3.new(ghost.Position.X, ghost.Position.Y - def.Size[2] / 2, ghost.Position.Z)
		placeRemote:FireServer(def.Id, groundPos, yawDegrees)
	end
end)

RunService.RenderStepped:Connect(function()
	if not buildMode then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local def = selectedDef()
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	end
	local target = root.Position + flatLook.Unit * 8
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, ghost }
	local hit = workspace:Raycast(target + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), params)
	if hit then
		ghost.CFrame = CFrame.new(hit.Position + Vector3.new(0, def.Size[2] / 2, 0)) * CFrame.Angles(0, math.rad(yawDegrees), 0)
	end
end)

setBuildMode(false)
