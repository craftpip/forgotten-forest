-- TimeClient (client, Phase 4): renders the day/night cycle locally.
-- Reads the authoritative phase timing attributes published by the
-- server TimeService on ReplicatedStorage.GameRun, computes progress
-- from workspace:GetServerTimeNow(), maps it through the pure
-- DayCycle module, and applies Lighting/Atmosphere on this client.
-- Also shows the sunset warning label. No remotes: attributes
-- replicate server -> client automatically.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local DayCycle = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("DayCycle")
)

local DAY_AMBIENT = Color3.fromRGB(70, 72, 82)
local NIGHT_AMBIENT = Color3.fromRGB(24, 27, 38)
local DAY_OUTDOOR = Color3.fromRGB(110, 120, 140)
local NIGHT_OUTDOOR = Color3.fromRGB(32, 40, 58)
local DAY_ATMOSPHERE = Color3.fromRGB(170, 200, 190)
local NIGHT_ATMOSPHERE = Color3.fromRGB(40, 48, 70)
local SUNSET_ATMOSPHERE = Color3.fromRGB(232, 140, 80)
local DAY_FOG = Color3.fromRGB(170, 190, 205)
local NIGHT_FOG = Color3.fromRGB(16, 20, 32)

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "TimeHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local warning = Instance.new("TextLabel")
warning.Name = "SunsetWarning"
warning.Parent = gui
warning.AnchorPoint = Vector2.new(0.5, 0)
warning.Position = UDim2.new(0.5, 0, 0, 28)
warning.Size = UDim2.new(0, 520, 0, 34)
warning.BackgroundTransparency = 1
warning.Font = Enum.Font.GothamBold
warning.TextSize = 20
warning.TextColor3 = Color3.fromRGB(255, 190, 90)
warning.Text = ""
warning.Visible = false

Lighting.FogStart = 0

local atmosphere = nil
local runFolder = nil

RunService.RenderStepped:Connect(function()
	if not runFolder then
		runFolder = ReplicatedStorage:FindFirstChild("GameRun")
	end

	local state = "Daytime"
	local progress = 0.55 -- pleasant mid-morning until timing arrives
	local remaining = math.huge
	if runFolder then
		state = runFolder:GetAttribute("State") or state
		local startsAt = runFolder:GetAttribute("PhaseStartServerTime")
		local endsAt = runFolder:GetAttribute("PhaseEndServerTime")
		local now = workspace:GetServerTimeNow()
		progress = DayCycle.progressFor(now, startsAt, endsAt)
		if type(endsAt) == "number" then
			remaining = endsAt - now
		end
	end

	local info = DayCycle.forState(state, progress)
	Lighting.ClockTime = info.Clock
	Lighting.Brightness = 0.55 + 1.65 * info.Daylight
	Lighting.Ambient = NIGHT_AMBIENT:Lerp(DAY_AMBIENT, info.Daylight)
	Lighting.OutdoorAmbient = NIGHT_OUTDOOR:Lerp(DAY_OUTDOOR, info.Daylight)
	Lighting.FogEnd = 320 + 880 * info.Daylight
	Lighting.FogColor = NIGHT_FOG:Lerp(DAY_FOG, info.Daylight)

	if not atmosphere then
		atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	end
	if atmosphere then
		atmosphere.Density = 0.32 - 0.1 * info.Daylight + 0.08 * info.Sunset
		local base = NIGHT_ATMOSPHERE:Lerp(DAY_ATMOSPHERE, info.Daylight)
		atmosphere.Color = base:Lerp(SUNSET_ATMOSPHERE, info.Sunset * 0.65)
	end

	if state == "Sunset" then
		warning.Text = "Night is falling - get to the campfire!"
		warning.Visible = true
	elseif state == "Daytime" and remaining < 20 then
		warning.Text = "The sun is setting soon..."
		warning.Visible = true
	else
		warning.Visible = false
	end
end)
