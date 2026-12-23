-- HorrorClient (client, Phase 8): fear presentation only.
-- Reads the per-player StalkerProximity attribute (set by
-- StalkerService) to drive a darkening vignette, and the broadcast
-- EncounterText/EncounterStamp attributes on the GameRun folder to
-- show director cues for a few seconds. No gameplay decisions here,
-- and no audio assets are referenced (Phase 20 owns the soundscape).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "HorrorHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

-- Full-screen vignette: transparency driven by stalker proximity.
local vignette = Instance.new("Frame")
vignette.Name = "Vignette"
vignette.Parent = gui
vignette.Size = UDim2.new(1, 0, 1, 0)
vignette.BackgroundColor3 = Color3.fromRGB(5, 2, 8)
vignette.BackgroundTransparency = 1
vignette.BorderSizePixel = 0
vignette.Active = false

local cue = Instance.new("TextLabel")
cue.Name = "EncounterCue"
cue.Parent = gui
cue.AnchorPoint = Vector2.new(0.5, 0)
cue.Position = UDim2.new(0.5, 0, 0, 104)
cue.Size = UDim2.new(0, 620, 0, 30)
cue.BackgroundTransparency = 1
cue.Font = Enum.Font.GothamBold
cue.TextSize = 18
cue.TextColor3 = Color3.fromRGB(230, 220, 235)
cue.Text = ""
cue.Visible = false

local runFolder = nil
local lastStamp = nil
local cueUntil = 0

RunService.RenderStepped:Connect(function()
	local proximity = player:GetAttribute("StalkerProximity")
	if type(proximity) ~= "number" or proximity ~= proximity then
		proximity = 0
	end
	if proximity < 0 then
		proximity = 0
	elseif proximity > 1 then
		proximity = 1
	end
	local vignetteStrength = player:GetAttribute("ReducedEffects") == true and 0.15 or 0.45
	vignette.BackgroundTransparency = 1 - proximity * vignetteStrength

	if not runFolder then
		runFolder = ReplicatedStorage:FindFirstChild("GameRun")
	end
	if runFolder then
		local stamp = runFolder:GetAttribute("EncounterStamp")
		if stamp ~= lastStamp then
			lastStamp = stamp
			local text = runFolder:GetAttribute("EncounterText")
			if type(text) == "string" and text ~= "" then
				cue.Text = text
				cueUntil = os.clock() + 6
			end
		end
	end
	cue.Visible = os.clock() < cueUntil
end)
