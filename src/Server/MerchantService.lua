-- MerchantService (server, Phase 15): the campfire wanderer.
-- A travelling merchant NPC sets up by the campfire after the first
-- night. Trading is by client menu (MerchantClient -> Trade remote);
-- the server validates distance, once-per-day-per-trade redemption,
-- affordability, and capacity before swapping items atomically.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("Config"):WaitForChild("RunConfig"))
local Validate = require(Shared:WaitForChild("Utilities"):WaitForChild("Validate"))
local CampfireMath = require(Shared:WaitForChild("Utilities"):WaitForChild("CampfireMath"))
local InventoryService = require(script.Parent:WaitForChild("InventoryService"))
local CampfireService = require(script.Parent:WaitForChild("CampfireService"))

local M = RunConfig.Merchant
local MerchantService = {}

local merchantRoot = nil
local redeemed = {} -- [Player] = { [tradeId] = true }
local lastTradeAt = {}

local TRADES_BY_ID = {}
for _, trade in ipairs(M.Trades) do
	TRADES_BY_ID[trade.Id] = trade
end

local function buildMerchant(position)
	local model = Instance.new("Model")
	model.Name = "Wanderer"
	local base = CFrame.new(position)
	local robe = Color3.fromRGB(70, 110, 105)
	local function part(shape, size, offset, color, material, rot, isRoot)
		local cf = base * CFrame.new(offset)
		if rot then
			cf *= rot
		end
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.Anchored = false
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	for _, sx in ipairs({ -0.45, 0.45 }) do
		part(Enum.PartType.Cylinder, Vector3.new(2.2, 0.45, 0.45), Vector3.new(sx, 1.1, 0), Color3.fromRGB(70, 60, 80), Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)))
	end
	local root = part(Enum.PartType.Block, Vector3.new(1.8, 2.6, 1.0), Vector3.new(0, 3.4, 0), robe, Enum.Material.SmoothPlastic)
	root.Name = "HumanoidRootPart"
	part(Enum.PartType.Ball, Vector3.new(1.3, 1.4, 1.3), Vector3.new(0, 5.4, 0), Color3.fromRGB(215, 175, 145), Enum.Material.SmoothPlastic)
	part(Enum.PartType.Cylinder, Vector3.new(0.5, 1.7, 1.7), Vector3.new(0, 6.3, 0), Color3.fromRGB(150, 120, 70), Enum.Material.Fabric, CFrame.Angles(0, 0, math.rad(90)))
	part(Enum.PartType.Block, Vector3.new(1.4, 1.8, 0.8), Vector3.new(0, 3.2, 1.0), Color3.fromRGB(140, 100, 60), Enum.Material.Wood)

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.WalkSpeed = 0
	humanoid.HipHeight = 2
	humanoid.DisplayName = "Wanderer"
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.Parent = model
	model.Parent = workspace
	return model, root
end

local function attemptTrade(player, rawTradeId)
	local tradeId = Validate.string(rawTradeId, 32)
	local trade = tradeId and TRADES_BY_ID[tradeId] or nil
	if not trade then
		return false
	end
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Downed") == true or not root or not merchantRoot then
		return false
	end
	if (root.Position - merchantRoot.Position).Magnitude > M.MaxDistance then
		return false
	end
	local now = os.clock()
	local last = lastTradeAt[player]
	if last and (now - last) < 0.25 then
		return false
	end
	local mine = redeemed[player]
	if mine and mine[trade.Id] then
		return false
	end
	local counts = {}
	for _, entry in ipairs(trade.Give) do
		counts[entry.Id] = InventoryService.CountItem(player, entry.Id)
	end
	if not CampfireMath.canAfford(counts, trade.Give) then
		return false
	end
	for _, entry in ipairs(trade.Take) do
		if not InventoryService.CanFit(player, entry.Id, entry.Count) then
			return false
		end
	end
	lastTradeAt[player] = now
	for _, entry in ipairs(trade.Give) do
		InventoryService.RemoveItemById(player, entry.Id, entry.Count)
	end
	for _, entry in ipairs(trade.Take) do
		InventoryService.AddItemForPlayer(player, entry.Id, entry.Count)
	end
	if not redeemed[player] then
		redeemed[player] = {}
	end
	redeemed[player][trade.Id] = true
	return true
end

function MerchantService.Init(tradeRemote)
	if tradeRemote then
		tradeRemote.OnServerEvent:Connect(function(player, rawTradeId)
			attemptTrade(player, rawTradeId)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		redeemed[player] = nil
		lastTradeAt[player] = nil
	end)

	task.spawn(function()
		local generated = workspace:WaitForChild("GeneratedWorld")
		while generated:GetAttribute("Ready") ~= true do
			task.wait(0.5)
		end
		local runFolder = ReplicatedStorage:WaitForChild("GameRun")
		-- The wanderer arrives after the first night completes.
		while (runFolder:GetAttribute("PhysicalNight") or 0) < 1 do
			task.wait(1)
		end
		local pitPos = CampfireService.GetPitPosition()
		if not pitPos then
			task.wait(2)
			pitPos = CampfireService.GetPitPosition()
		end
		if pitPos then
			local model, root = buildMerchant(pitPos + Vector3.new(5, 3, -4))
			merchantRoot = root
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "TradePrompt"
			prompt.ActionText = "Trade"
			prompt.ObjectText = "Wanderer"
			prompt.MaxActivationDistance = M.MaxDistance
			prompt.HoldDuration = 0.3
			prompt.RequiresLineOfSight = false
			prompt.Parent = root
			print("[ForgottenForest] The Wanderer (merchant) has arrived at camp")
		end

		local lastPhase = nil
		while true do
			task.wait(1)
			local phase = runFolder:GetAttribute("State")
			if phase == "Dawn" and lastPhase ~= "Dawn" then
				redeemed = {}
			end
			lastPhase = phase
		end
	end)
end

MerchantService.AttemptTrade = attemptTrade

return MerchantService
