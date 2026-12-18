-- CampfireClient (client, Phase 6): low-fuel warning only.
-- Watches the campfire pit's replicated attributes (Lit/FuelSeconds/
-- LowFuel set by CampfireService) and shows a warning label while the
-- fire is lit but nearly out. All campfire logic stays server-side.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CampfireHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local warning = Instance.new("TextLabel")
warning.Name = "LowFuelWarning"
warning.Parent = gui
warning.AnchorPoint = Vector2.new(0.5, 0)
warning.Position = UDim2.new(0.5, 0, 0, 68)
warning.Size = UDim2.new(0, 520, 0, 30)
warning.BackgroundTransparency = 1
warning.Font = Enum.Font.GothamBold
warning.TextSize = 18
warning.TextColor3 = Color3.fromRGB(255, 120, 90)
warning.Text = "The campfire is low on fuel!"
warning.Visible = false

local pit = nil

RunService.RenderStepped:Connect(function()
	if not pit then
		local generated = workspace:FindFirstChild("GeneratedWorld")
		local campsite = generated and generated:FindFirstChild("Campsite")
		pit = campsite and campsite:FindFirstChild("CampfirePit") or nil
	end
	if pit then
		warning.Visible = pit:GetAttribute("LowFuel") == true
	else
		warning.Visible = false
	end
end)
