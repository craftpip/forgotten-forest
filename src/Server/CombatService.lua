-- CombatService (server, Phase 7): melee combat, server-validated.
-- Clients request a swing (Attack remote / mouse click / gamepad R2 /
-- touch ATTACK button). The server decides everything: cooldown,
-- stamina cost, equipped weapon (selected hotbar slot), target in
-- range + facing cone + line of sight (raycast vs static world), then
-- applies damage. Clients never report damage. Targets are animals
-- in Phase 7 (player-vs-player damage is a later design decision);
-- the dash gives evasion movement with no i-frames.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local ItemDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("ItemDefinitions"))
local CombatMath = require(Shared:WaitForChild("Utilities"):WaitForChild("CombatMath"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local SurvivalService = require(script.Parent:WaitForChild("SurvivalService"))
local AnimalService = require(script.Parent:WaitForChild("AnimalService"))
local ClassService = require(script.Parent:WaitForChild("ClassService"))

local Combat = RunConfig.Combat
local CombatService = {}

local lastAttackAt = {} -- [Player] = os.clock()

local function weaponFor(player)
	local inv = InventoryService.GetInventory(player)
	local selected = InventoryService.GetSelected(player)
	local slot = inv and inv.Slots[selected] or nil
	local def = slot and ItemDefinitions[slot.Id] or nil
	if def and def.Damage and def.Damage > 0 then
		return def.Damage, def.Range or Combat.UnarmedRange
	end
	return Combat.UnarmedDamage, Combat.UnarmedRange
end

local function attemptAttack(player)
	if player:GetAttribute("Downed") == true then
		return false
	end
	local now = os.clock()
	local last = lastAttackAt[player]
	if last and (now - last) < Combat.AttackCooldownSeconds then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then
		return false
	end
	if not SurvivalService.SpendStamina(player, Combat.AttackStaminaCost) then
		return false
	end
	lastAttackAt[player] = now

	local damage, range = weaponFor(player)
	local facing = root.CFrame.LookVector
	local candidates = {}
	local animals = AnimalService.GetAliveAnimals()
	local exclude = { character }
	for _, animal in ipairs(animals) do
		table.insert(exclude, animal.Model)
	end

	for _, animal in ipairs(animals) do
		local toTarget = animal.Root.Position - root.Position
		local distance = toTarget.Magnitude
		local dot = 0
		if distance > 0.01 then
			local flatTo = Vector3.new(toTarget.X, 0, toTarget.Z)
			local flatFacing = Vector3.new(facing.X, 0, facing.Z)
			if flatTo.Magnitude > 0.01 and flatFacing.Magnitude > 0.01 then
				dot = flatTo.Unit:Dot(flatFacing.Unit)
			end
		end
		-- Line of sight: chest height to target center vs static world.
		local blocked = false
		if distance > 2 then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = exclude
			local origin = root.Position + Vector3.new(0, 2, 0)
			local direction = (animal.Root.Position + Vector3.new(0, 1, 0)) - origin
			local hit = workspace:Raycast(origin, direction, params)
			if hit and hit.Distance < direction.Magnitude - 2 then
				blocked = true
			end
		end
		table.insert(candidates, {
			Distance = distance,
			Dot = dot,
			Blocked = blocked,
			Animal = animal,
		})
	end

	local index = CombatMath.selectTarget(candidates, range, Combat.RangeTolerance, Combat.MinDot)
	if not index then
		return false
	end
	local target = candidates[index].Animal
	if player:GetAttribute("ClassId") == "hunter" then
		damage = math.floor(damage * 1.25 + 0.5)
	end
	target.Humanoid:TakeDamage(damage)
	ClassService.AddXP(player, 10)
	-- Small knockback away from the attacker (server physics).
	local away = (target.Root.Position - root.Position)
	if away.Magnitude > 0.01 then
		target.Root.AssemblyLinearVelocity += away.Unit * 8 + Vector3.new(0, 4, 0)
	end
	return true
end

function CombatService.Init(attackRemote)
	assert(attackRemote, "Attack remote required")
	attackRemote.OnServerEvent:Connect(function(player)
		attemptAttack(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAttackAt[player] = nil
	end)
end

CombatService.AttemptAttack = attemptAttack

return CombatService
