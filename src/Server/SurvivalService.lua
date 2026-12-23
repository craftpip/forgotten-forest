-- SurvivalService (server, Phases 4+7): authoritative survival stats
-- and the downed/revive death flow.
-- Owns per-player hunger and stamina (published as Player attributes
-- Hunger/Stamina/Exhausted/Starving/Health/Downed). Hunger drains over
-- time; at zero the player starves. Stamina mirrors movement states
-- (sprint drain, dash-entry cost, regen, exhaustion lockout) at the
-- client's rates. Fall damage comes from Heartbeat-sampled peak
-- downward speed.
-- ALL damage to players routes through ApplyDamage: lethal damage
-- enters DOWNED instead of death (Health pinned at 1, PlatformStand,
-- revive prompt on the body, bleed-out timer). A teammate revive
-- (prompt, server-validated) restores ReviveHealth; bleed-out expires
-- into real death + engine respawn. Solo players bleed out and respawn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local SurvivalMath = require(Shared:WaitForChild("Utilities"):WaitForChild("SurvivalMath"))
local MovementStateService = require(script.Parent:WaitForChild("MovementStateService"))

local S = RunConfig.Survival
local D = RunConfig.Downed
local SurvivalService = {}

local stats = {} -- [Player] = {hunger, stamina, exhausted, wasDash, downed, downedAt, revivePrompt}
local fallPeak = {} -- [Player] = peak downward speed this airborne spell

local function publish(player, st)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	player:SetAttribute("Hunger", st.hunger)
	player:SetAttribute("Stamina", st.stamina)
	player:SetAttribute("Exhausted", st.exhausted)
	player:SetAttribute("Starving", st.hunger <= 0)
	player:SetAttribute("Health", humanoid and humanoid.Health or S.MaxHealth)
	player:SetAttribute("Downed", st.downed == true)
end

local function attemptRevive(reviver, target)
	local st = stats[target]
	local reviverStats = stats[reviver]
	if not st or not reviverStats or reviver == target then
		return false
	end
	if not st.downed or reviverStats.downed then
		return false
	end
	local reviverChar = reviver.Character
	local reviverHumanoid = reviverChar and reviverChar:FindFirstChildOfClass("Humanoid")
	local reviverRoot = reviverChar and reviverChar:FindFirstChild("HumanoidRootPart")
	local targetChar = target.Character
	local targetHumanoid = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
	local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	if not reviverHumanoid or reviverHumanoid.Health <= 0 or not reviverRoot then
		return false
	end
	if not targetHumanoid or not targetRoot then
		return false
	end
	if (reviverRoot.Position - targetRoot.Position).Magnitude > D.ReviveMaxDistance then
		return false
	end
	st.downed = false
	st.downedAt = nil
	if st.revivePrompt then
		st.revivePrompt:Destroy()
		st.revivePrompt = nil
	end
	targetHumanoid.PlatformStand = false
	targetHumanoid.Health = D.ReviveHealth
	publish(target, st)
	return true
end

local function enterDowned(player, st, humanoid)
	st.downed = true
	st.downedAt = os.clock()
	humanoid.Health = 1
	humanoid.PlatformStand = true
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		if st.revivePrompt then
			st.revivePrompt:Destroy()
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RevivePrompt"
		prompt.ActionText = "Revive"
		prompt.ObjectText = player.DisplayName
		prompt.MaxActivationDistance = D.ReviveMaxDistance
		prompt.HoldDuration = D.ReviveHoldSeconds
		prompt.RequiresLineOfSight = false
		prompt.Parent = root
		local target = player
		prompt.Triggered:Connect(function(reviver)
			attemptRevive(reviver, target)
		end)
		st.revivePrompt = prompt
	end
	publish(player, st)
end

local function applyDamage(player, amount)
	local st = stats[player]
	local validated = Validate.number(amount, 0, 10000)
	if not st or not validated or validated <= 0 or st.downed then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	if player:GetAttribute("ClassId") == "defender" then
		validated = validated * 0.8
	end
	if humanoid.Health - validated <= 0 then
		enterDowned(player, st, humanoid)
	else
		humanoid:TakeDamage(validated)
		publish(player, st)
	end
	return true
end

local function clearDowned(player, st)
	st.downed = false
	st.downedAt = nil
	if st.revivePrompt then
		st.revivePrompt:Destroy()
		st.revivePrompt = nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.PlatformStand = false
	end
	publish(player, st)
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
		downed = false,
		downedAt = nil,
		revivePrompt = nil,
	}
	stats[player] = st
	player.CharacterAdded:Connect(function()
		local current = stats[player]
		if current and current.downed then
			clearDowned(player, current)
		end
	end)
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

	-- Fall tracking at simulation rate (damage routed via ApplyDamage).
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
						if damage > 0 then
							applyDamage(player, damage)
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
				if st.downed then
					if st.downedAt and (now - st.downedAt) >= D.BleedoutSeconds then
						clearDowned(player, st)
						if humanoid then
							humanoid.Health = 0
						end
					else
						publish(player, st)
					end
					continue
				end
				local alive = humanoid ~= nil and humanoid.Health > 0
				local stateName = MovementStateService.GetState(player) or "idle"
				local enteredDash = stateName == "dash" and not st.wasDash
				st.wasDash = stateName == "dash"
				if alive then
					st.hunger = SurvivalMath.stepHunger(st.hunger, dt, S)
					st.stamina, st.exhausted = SurvivalMath.stepStamina(
						stateName, st.stamina, st.exhausted, enteredDash, dt, S)
					if player:GetAttribute("ClassId") == "scout" and stateName ~= "sprint" and stateName ~= "dash" then
						st.stamina = SurvivalMath.clamp(st.stamina + S.StaminaRegenPerSecond * 0.25 * dt, 0, S.MaxStamina)
						if st.stamina >= S.ExhaustRecoverAt then
							st.exhausted = false
						end
					end
					if st.hunger <= 0 then
						applyDamage(player, S.StarvationDamagePerSecond * dt)
					end
				end
				publish(player, st)
			end
		end
	end)
end

function SurvivalService.Get(player)
	return stats[player]
end

-- Restores hunger (food). Downed players cannot eat.
function SurvivalService.AddHunger(player, amount)
	local st = stats[player]
	local validated = Validate.number(amount, 0, 1000)
	if not st or not validated or st.downed then
		return nil
	end
	st.hunger = SurvivalMath.clamp(st.hunger + validated, 0, S.MaxHunger)
	publish(player, st)
	return st.hunger
end

-- Restores health (bandages, rest). Downed players cannot heal themselves.
function SurvivalService.Heal(player, amount)
	local st = stats[player]
	local validated = Validate.number(amount, 0, 1000)
	if not st or not validated or st.downed then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	humanoid.Health = SurvivalMath.clamp(humanoid.Health + validated, 0, S.MaxHealth)
	publish(player, st)
	return true
end

-- Full stamina restore (bed rest). Returns false while downed.
function SurvivalService.Rest(player)
	local st = stats[player]
	if not st or st.downed then
		return false
	end
	st.stamina = S.MaxStamina
	st.exhausted = false
	publish(player, st)
	return true
end

-- Spends stamina for actions (attacks). False when exhausted/insufficient.
function SurvivalService.SpendStamina(player, amount)
	local st = stats[player]
	local validated = Validate.number(amount, 0, 1000)
	if not st or not validated or st.downed or st.exhausted then
		return false
	end
	if st.stamina < validated then
		return false
	end
	st.stamina = SurvivalMath.clamp(st.stamina - validated, 0, S.MaxStamina)
	if st.stamina <= S.ExhaustAt then
		st.exhausted = true
	end
	publish(player, st)
	return true
end

SurvivalService.ApplyDamage = applyDamage
SurvivalService.AttemptRevive = attemptRevive

return SurvivalService
