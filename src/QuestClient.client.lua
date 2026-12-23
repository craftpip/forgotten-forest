-- QuestClient (client, Phase 12): objective banner.
-- Displays the server-set QuestText attribute (rescue objectives) as a
-- subtle label under the movement panel. Pure presentation.

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "QuestHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Name = "Objective"
label.Parent = gui
label.Position = UDim2.new(0, 24, 0, 238)
label.Size = UDim2.new(0, 440, 0, 44)
label.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
label.BackgroundTransparency = 0.25
label.BorderSizePixel = 0
label.Font = Enum.Font.GothamBold
label.TextSize = 14
label.TextColor3 = Color3.fromRGB(255, 215, 140)
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextWrapped = true
label.Visible = false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = label

local function refresh()
	local text = player:GetAttribute("QuestText")
	if type(text) == "string" and text ~= "" then
		label.Text = "  " .. text
		label.Visible = true
	else
		label.Visible = false
	end
end

player:GetAttributeChangedSignal("QuestText"):Connect(refresh)
refresh()
