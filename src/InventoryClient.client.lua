-- InventoryClient (client, Phase 5): hotbar + backpack presentation.
-- Reads the server-published InventorySnapshot/HotbarIndex attributes
-- (never decides outcomes): number keys 1-5 select, F uses/eats the
-- selected stack, G drops one, Tab toggles the backpack list. All
-- mutations go through InventoryService remotes for server validation.
-- Pickups use ProximityPrompt (E / tap); InteractionService revalidates
-- distance/claim/capacity server-side on every attempt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("ItemDefinitions"))
local InventoryMath = require(Shared:WaitForChild("Utilities"):WaitForChild("InventoryMath"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local useRemote = remotes:WaitForChild("UseItem")
local dropRemote = remotes:WaitForChild("DropItem")
local selectRemote = remotes:WaitForChild("SelectSlot")

local TOTAL_SLOTS = 13
local HOTBAR_SIZE = 5
local selected = 1

local gui = Instance.new("ScreenGui")
gui.Name = "InventoryHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Hotbar (5 slots above the stamina/hunger bars).
local hotbar = Instance.new("Frame")
hotbar.Name = "Hotbar"
hotbar.Parent = gui
hotbar.AnchorPoint = Vector2.new(0.5, 1)
hotbar.Position = UDim2.new(0.5, 0, 1, -176) -- above the touch-button cluster (avoids overlap)
hotbar.Size = UDim2.new(0, HOTBAR_SIZE * 60 + (HOTBAR_SIZE - 1) * 6, 0, 56)
hotbar.BackgroundTransparency = 1

local slotLabels = {}
local slotFrames = {}
for i = 1, HOTBAR_SIZE do
	local frame = Instance.new("Frame")
	frame.Name = "Slot" .. tostring(i)
	frame.Parent = hotbar
	frame.Position = UDim2.new(0, (i - 1) * 66, 0, 0)
	frame.Size = UDim2.new(0, 60, 0, 56)
	frame.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Parent = frame
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = Color3.fromRGB(235, 238, 245)
	label.Text = tostring(i)
	slotFrames[i] = frame
	slotLabels[i] = label
end

-- Backpack panel (Tab): full slot listing.
local panel = Instance.new("Frame")
panel.Name = "BackpackPanel"
panel.Parent = gui
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.45, 0)
panel.Size = UDim2.new(0, 360, 0, 300)
panel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
panel.BackgroundTransparency = 0.1
panel.BorderSizePixel = 0
panel.Visible = false
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel
local panelTitle = Instance.new("TextLabel")
panelTitle.Parent = panel
panelTitle.Position = UDim2.new(0, 14, 0, 10)
panelTitle.Size = UDim2.new(1, -28, 0, 20)
panelTitle.BackgroundTransparency = 1
panelTitle.Font = Enum.Font.GothamBold
panelTitle.TextSize = 15
panelTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
panelTitle.TextXAlignment = Enum.TextXAlignment.Left
panelTitle.Text = "BACKPACK  (F use · G drop · 1-5 select)"
local panelBody = Instance.new("TextLabel")
panelBody.Parent = panel
panelBody.Position = UDim2.new(0, 14, 0, 38)
panelBody.Size = UDim2.new(1, -28, 1, -50)
panelBody.BackgroundTransparency = 1
panelBody.Font = Enum.Font.Code
panelBody.TextSize = 14
panelBody.TextXAlignment = Enum.TextXAlignment.Left
panelBody.TextYAlignment = Enum.TextYAlignment.Top
panelBody.TextColor3 = Color3.fromRGB(225, 229, 238)
panelBody.Text = "(empty)"

local lastSnapshot = nil
local function refreshFromAttributes()
	local snapshot = player:GetAttribute("InventorySnapshot")
	local hotbarIndex = player:GetAttribute("HotbarIndex")
	if type(hotbarIndex) == "number" and hotbarIndex >= 1 and hotbarIndex <= HOTBAR_SIZE then
		selected = math.floor(hotbarIndex)
	end
	if snapshot == lastSnapshot and typeof(snapshot) == "string" then
		-- Still refresh highlight when only the selection changed.
		for i = 1, HOTBAR_SIZE do
			slotFrames[i].BackgroundColor3 = i == selected
				and Color3.fromRGB(86, 110, 140)
				or Color3.fromRGB(28, 31, 40)
		end
		return
	end
	lastSnapshot = snapshot
	local slots = InventoryMath.decodeSnapshot(snapshot, TOTAL_SLOTS)
	local lines = {}
	for i = 1, TOTAL_SLOTS do
		local slot = slots[i]
		local def = slot and ItemDefinitions[slot.Id] or nil
		local display = def and def.Name or (slot and slot.Id or nil)
		if i <= HOTBAR_SIZE then
			slotLabels[i].Text = tostring(i) .. "\n" .. (slot and (display .. " x" .. tostring(slot.Count)) or "-")
			slotFrames[i].BackgroundColor3 = i == selected
				and Color3.fromRGB(86, 110, 140)
				or Color3.fromRGB(28, 31, 40)
		end
		table.insert(lines, tostring(i) .. ". " .. (slot and (display .. " x" .. tostring(slot.Count)) or "(empty)"))
	end
	panelBody.Text = table.concat(lines, "\n")
end

local KEY_TO_SLOT = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local slotPick = KEY_TO_SLOT[input.KeyCode]
	if slotPick then
		selected = slotPick
		selectRemote:FireServer(slotPick)
		refreshFromAttributes()
	elseif input.KeyCode == Enum.KeyCode.F then
		if player:GetAttribute("BuildMode") ~= true then
			useRemote:FireServer(selected)
		end
	elseif input.KeyCode == Enum.KeyCode.G then
		dropRemote:FireServer(selected, 1)
	elseif input.KeyCode == Enum.KeyCode.Tab then
		panel.Visible = not panel.Visible
	end
end)

-- Attribute-driven refresh (server snapshot/selection changes).
player:GetAttributeChangedSignal("InventorySnapshot"):Connect(refreshFromAttributes)
player:GetAttributeChangedSignal("HotbarIndex"):Connect(refreshFromAttributes)
refreshFromAttributes()
