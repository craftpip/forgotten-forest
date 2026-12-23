-- ClassService (server, Phase 17): class selection + progression.
-- One class per player per run (selected via ClassClient menu or any
-- future lobby flow): grants the starting kit once and publishes
-- ClassId/ClassXP/ClassLevel attributes. XP sources (harvest/combat/
-- craft/build successes in their services) call AddXP. Passive effects
-- are read from the ClassId attribute by the owning services.
-- Permanent persistence of class/XP arrives with Phase 19 DataStores.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassDefinitions = require(Shared:WaitForChild("Config"):WaitForChild("ClassDefinitions"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local ClassMath = require(Shared:WaitForChild("Utilities"):WaitForChild("ClassMath"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))

local ClassService = {}
local xpByPlayer = {}

local function attemptSelect(player, rawClassId)
	if player:GetAttribute("ClassId") then
		return false -- one class per run
	end
	local classId = Validate.string(rawClassId, 32)
	local def = classId and ClassDefinitions[classId] or nil
	if not def then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	player:SetAttribute("ClassId", def.Id)
	player:SetAttribute("ClassXP", 0)
	player:SetAttribute("ClassLevel", 1)
	xpByPlayer[player] = 0
	for _, kitEntry in ipairs(def.Kit) do
		InventoryService.AddItemForPlayer(player, kitEntry.Id, kitEntry.Count)
	end
	print(string.format("[ForgottenForest] %s chose class %s", player.Name, def.Name))
	return true
end

function ClassService.AddXP(player, amount)
	local validated = Validate.number(amount, 0, 1000)
	if not validated or not player:GetAttribute("ClassId") then
		return false
	end
	local xp = (xpByPlayer[player] or 0) + validated
	xpByPlayer[player] = xp
	player:SetAttribute("ClassXP", xp)
	player:SetAttribute("ClassLevel", ClassMath.levelForXP(xp))
	return true
end

function ClassService.Init(selectRemote)
	if selectRemote then
		selectRemote.OnServerEvent:Connect(function(player, rawClassId)
			attemptSelect(player, rawClassId)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		xpByPlayer[player] = nil
	end)
end

ClassService.AttemptSelect = attemptSelect

return ClassService
