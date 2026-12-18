-- SurvivalService (server, Phase 4): authoritative survival stats.
-- Owns per-player hunger and stamina (server tables, published as
-- Player attributes Hunger/Stamina/Exhausted/Starving/Health for HUDs
-- and other services). Hunger drains over time; at zero the player
-- starves (health damage). Stamina mirrors the movement adapter
-- states (sprint drain, dash-entry cost, regen, exhaustion lockout)
-- using the same rates as the client, which still predicts movement
-- locally until a later phase migrates gating server-side.
-- Fall damage: peak downward speed while airborne is sampled on
-- Heartbeat and charged on landing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local SurvivalMath = require(Shared:WaitForChild("Utilities"):WaitForChild("SurvivalMath"))
local MovementStateService = require(script.Parent:WaitForChild("MovementStateService"))

local S = RunConfig.Survival
local SurvivalService = {}

local stats = {} -- [Player] = {hunger, stamina, exhausted, wasDash}
local fallPeak = {} -- [Player] = peak downward speed this airborne spell

local function publish(player, st)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	player:SetAttribute("Hunger", st.hunger)
	player:SetAttribute("Stamina", st.stamina)
	player:SetAttribute("Exhausted", st.exhausted)
	player:SetAttribute("Starving", st.hunger <= 0)
	player:SetAttribute("Health", humanoid and humanoid.Health or S.MaxHealth)
end

local function setupPlayer(player)
	if stats[player] then
		return
	end
	local st = {
		hunger = S.MaxHunger,
		stamina = S.MaxStamina,
		exhausted = false,
		wasDash = false,
	}
	stats[player] = st
	publish(player, st)
end

function SurvivalService.Init()
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(function(player)
		stats[player] = nil
		fallPeak[player] = nil
	end)

	-- Fall tracking at simulation rate.
	RunService.Heartbeat:Connect(function()
		for player in pairs(stats) do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root then
				if humanoid.FloorMaterial == Enum.Material.Air then
					local down = -root.AssemblyLinearVelocity.Y
					if down > (fallPeak[player] or 0) then
						fallPeak[player] = down
					end
				else
					local peak = fallPeak[player]
					if peak and peak > 0 then
						local damage = SurvivalMath.fallDamage(peak, S)
						if damage > 0 and humanoid.Health > 0 then
							humanoid:TakeDamage(damage)
						end
						fallPeak[player] = 0
					end
				end
			else
				fallPeak[player] = nil
			end
		end
	end)

	-- Survival tick at 10 Hz.
	task.spawn(function()
		local lastTick = os.clock()
		while true do
			task.wait(0.1)
			local now = os.clock()
			local dt = now - lastTick
			lastTick = now
			if dt > 0.5 then
				dt = 0.5
			end
			if dt <= 0 then
				dt = 0.1
			end
			for player, st in pairs(stats) do
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local alive = humanoid ~= nil and humanoid.Health > 0
				local state = MovementStateService.GetState(player) or "idle"
				local enteredDash = state == "dash" and not st.wasDash
				st.wasDash = state == "dash"
				if alive then
					st.hunger = SurvivalMath.stepHunger(st.hunger, dt, S)
					st.stamina, st.exhausted = SurvivalMath.stepStamina(
						state, st.stamina, st.exhausted, enteredDash, dt, S)
					if st.hunger <= 0 then
						humanoid:TakeDamage(S.StarvationDamagePerSecond * dt)
					end
				end
				publish(player, st)
			end
		end
	end)
end

-- Readers for future services (HUD sync, AI, quests). Attributes above
-- are the replicated view; these return the authoritative tables.
function SurvivalService.Get(player)
	return stats[player]
end

-- Restores hunger (food consumption, Phase 5). Returns new hunger, or
-- nil when the player has no survival state. Server-side only: clients
-- request eating via InventoryService, never set hunger directly.
function SurvivalService.AddHunger(player, amount)
	local st = stats[player]
	local validated = Validate.number(amount, 0, 1000)
	if not st or not validated then
		return nil
	end
	st.hunger = SurvivalMath.clamp(st.hunger + validated, 0, S.MaxHunger)
	publish(player, st)
	return st.hunger
end

return SurvivalService
