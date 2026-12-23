-- WeatherClient (client, Phase 14): rain particles + fog tightening.
-- Reads Weather/WeatherIntensity from the GameRun folder. Rain is a
-- local ParticleEmitter following the camera (client-only effect).
-- Fog tightening is applied after TimeClient's daylight fog each
-- frame (this script loads after TimeClient). No lightning flashes
-- (accessibility; deferred with Phase 20 settings).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeatherMath = require(Shared:WaitForChild("Utilities"):WaitForChild("WeatherMath"))

local emitterPart = Instance.new("Part")
emitterPart.Name = "RainEmitterAnchor"
emitterPart.Anchored = true
emitterPart.CanCollide = false
emitterPart.CanQuery = false
emitterPart.Transparency = 1
emitterPart.Size = Vector3.new(1, 1, 1)
emitterPart.Parent = workspace

local attachment = Instance.new("Attachment")
attachment.Parent = emitterPart

local emitter = Instance.new("ParticleEmitter")
emitter.Name = "Rain"
emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
emitter.Rate = 0
emitter.Lifetime = NumberRange.new(0.5, 0.8)
emitter.Speed = NumberRange.new(1, 2)
emitter.SpreadAngle = Vector2.new(180, 180)
emitter.Acceleration = Vector3.new(0, -55, 0)
emitter.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.35),
	NumberSequenceKeypoint.new(1, 0.35),
})
emitter.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.35),
	NumberSequenceKeypoint.new(1, 0.9),
})
emitter.Color = ColorSequence.new(Color3.fromRGB(170, 190, 220))
emitter.Parent = attachment

local runFolder = nil

RunService.RenderStepped:Connect(function()
	if not runFolder then
		runFolder = ReplicatedStorage:FindFirstChild("GameRun")
	end
	local weather = runFolder and runFolder:GetAttribute("Weather") or "Clear"
	emitter.Rate = WeatherMath.rainRate(weather)

	if weather == "Fog" or weather == "Rain" or weather == "Storm" then
		local cap = weather == "Storm" and 180 or 300
		if Lighting.FogEnd > cap then
			Lighting.FogEnd = cap
		end
	end

	local camera = workspace.CurrentCamera
	if camera and emitter.Rate > 0 then
		emitterPart.CFrame = camera.CFrame * CFrame.new(0, 6, 0)
	end
end)
