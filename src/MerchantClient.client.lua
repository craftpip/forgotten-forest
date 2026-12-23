-- MerchantClient (client, Phase 15): trade menu.
-- T (or the TRADE touch button) toggles the panel near the wanderer.
-- Affordability tint comes from the server InventorySnapshot; the
-- server MerchantService revalidates distance, daily redemption,
-- materials, and capacity on every trade request.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local InventoryMath = require(Shared:WaitForChild("Utilities"):WaitForChild("InventoryMath"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local tradeRemote = remotes:WaitForChild("Trade")

local gui = Instance.new("ScreenGui")
gui.Name = "MerchantHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "TradePanel"
panel.Parent = gui
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.45, 0)
panel.Size = UDim2.new(0, 400, 0, 360)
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
title.Text = "WANDERER — trades (once per day each)"

local buttons = {}
for i, trade in ipairs(RunConfig.Merchant.Trades) do
	local function describe(entries)
		local parts = {}
		for _, entry in ipairs(entries) do
			table.insert(parts, entry.Id .. " x" .. tostring(entry.Count))
		end
		return table.concat(parts, ", ")
	end
	local button = Instance.new("TextButton")
	button.Name = "Trade_" .. trade.Id
	button.Parent = panel
	button.Position = UDim2.new(0, 14, 0, 40 + (i - 1) * 48)
	button.Size = UDim2.new(1, -28, 0, 42)
	button.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 13
	button.TextColor3 = Color3.fromRGB(235, 238, 245)
	button.Text = describe(trade.Give) .. "  ->  " .. describe(trade.Take)
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	local tradeId = trade.Id
	button.MouseButton1Click:Connect(function()
		tradeRemote:FireServer(tradeId)
	end)
	buttons[trade.Id] = { Button = button, Trade = trade }
end

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "TradeToggle"
toggleButton.Parent = gui
toggleButton.Position = UDim2.new(0, 16, 0, 438)
toggleButton.Size = UDim2.new(0, 84, 0, 44)
toggleButton.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
toggleButton.BackgroundTransparency = 0.15
toggleButton.BorderSizePixel = 0
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.TextColor3 = Color3.fromRGB(225, 229, 238)
toggleButton.Text = "TRADE"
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
	for _, entry in pairs(buttons) do
		local affordable = true
		for _, give in ipairs(entry.Trade.Give) do
			if (counts[give.Id] or 0) < give.Count then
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
	if input.KeyCode == Enum.KeyCode.T then
		togglePanel()
	end
end)
player:GetAttributeChangedSignal("InventorySnapshot"):Connect(function()
	if panel.Visible then
		refreshAffordability()
	end
end)
