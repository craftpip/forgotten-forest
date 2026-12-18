-- CampfireMath: pure campfire fuel/upgrade arithmetic (Phase 6).
-- No Roblox APIs. CampfireService applies these server-side;
-- headless tests drive the same functions with RunConfig.Campfire.

local CampfireMath = {}

local function finite(value, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return value
end

function CampfireMath.capacityForLevel(level, cfg)
	local lvl = math.floor(finite(level, 1))
	if lvl < 1 then
		lvl = 1
	end
	return cfg.BaseCapacitySeconds + (lvl - 1) * cfg.CapacityPerLevelSeconds
end

function CampfireMath.protectionRadius(level, cfg)
	local lvl = math.floor(finite(level, 1))
	local radius = cfg.LevelRadii[lvl]
	if radius == nil then
		radius = cfg.LevelRadii[#cfg.LevelRadii]
	end
	return radius
end

-- Adds burn seconds, clamped to capacity. Returns new fuel, added.
function CampfireMath.addFuel(fuel, secondsToAdd, capacity)
	local current = math.max(0, finite(fuel, 0))
	local add = math.max(0, finite(secondsToAdd, 0))
	local room = math.max(0, capacity - current)
	local added = math.min(room, add)
	return current + added, added
end

-- Burns dt seconds. Returns new fuel, lit (fuel > 0 after burn).
function CampfireMath.burn(fuel, dt)
	local remaining = math.max(0, finite(fuel, 0) - math.max(0, finite(dt, 0)))
	return remaining, remaining > 0
end

-- counts: { [itemId] = n }. cost: array of {Id=, Count=}.
function CampfireMath.canAfford(counts, cost)
	if not cost then
		return false
	end
	for _, entry in ipairs(cost) do
		if (counts[entry.Id] or 0) < entry.Count then
			return false
		end
	end
	return true
end

-- Returns a NEW counts table minus cost, or nil when unaffordable.
-- Callers only commit when non-nil (atomic upgrade payment).
function CampfireMath.applyCost(counts, cost)
	if not CampfireMath.canAfford(counts, cost) then
		return nil
	end
	local result = {}
	for id, n in pairs(counts) do
		result[id] = n
	end
	for _, entry in ipairs(cost) do
		result[entry.Id] = (result[entry.Id] or 0) - entry.Count
	end
	return result
end

return CampfireMath
