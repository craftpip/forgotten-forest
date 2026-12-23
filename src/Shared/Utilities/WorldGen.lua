-- WorldGen: pure helpers for procedural generation (MASTER_PLAN Phase 3).
-- No Roblox APIs and no math.noise, so this runs under lua5.4 headless.
-- WorldGenerationService (server) uses these for deterministic streams,
-- campsite flattening, and placement validation. Determinism rule: the
-- same world seed + generator version must reproduce the same layout,
-- and chunk streams derive from seed + chunk coordinates so results
-- never depend on exploration or iteration order.

local WorldGen = {}

-- Independent RNG streams (plan §3.3). Never share one stream between
-- systems, or adding one tree would reshuffle every loot roll.
WorldGen.Stream = {
	Landmarks = 1,
	Vegetation = 2,
	Resources = 3,
	Loot = 4,
	Encounters = 5,
	Terrain = 6,
}

local MOD = 2147483647 -- 2^31 - 1

-- Deterministic per-chunk/per-stream seed in [1, MOD-1], suitable for
-- Random.new(). Pure integer mixing; identical in Luau and lua5.4.
function WorldGen.chunkStreamSeed(worldSeed, chunkX, chunkZ, streamIndex)
	local h = math.floor(tonumber(worldSeed) or 0) % MOD
	h = (h * 31 + (math.floor(chunkX) + 4096) * 17) % MOD
	h = (h * 131 + (math.floor(chunkZ) + 4096) * 101) % MOD
	h = (h * 17 + math.floor(streamIndex) * 7919) % MOD
	if h <= 0 then
		h = h + MOD - 1
	end
	return h
end

-- Chunk coordinates containing a world position.
function WorldGen.chunkCoords(x, z, chunkSize)
	return math.floor(x / chunkSize), math.floor(z / chunkSize)
end

function WorldGen.distance2D(x1, z1, x2, z2)
	local dx = x1 - x2
	local dz = z1 - z2
	return math.sqrt(dx * dx + dz * dz)
end

-- 0 inside the flat campsite radius, 1 outside the blend ring, smooth
-- (smoothstep) in between. Terrain height is multiplied by this so the
-- campsite is guaranteed flat and navigable.
function WorldGen.campsiteBlend(distance, flatRadius, blendRadius)
	if distance <= flatRadius then
		return 0
	end
	if distance >= blendRadius then
		return 1
	end
	local t = (distance - flatRadius) / (blendRadius - flatRadius)
	return t * t * (3 - 2 * t)
end

-- Danger zone by distance from campsite center (plan SS3.4):
-- 1 starting forest, 2 dense, 3 wetlands, 4 frozen, 5 corrupted, 6 forbidden.
function WorldGen.zoneForDistance(distance)
	if distance <= 170 then
		return 1
	elseif distance <= 260 then
		return 2
	elseif distance <= 350 then
		return 3
	elseif distance <= 430 then
		return 4
	elseif distance <= 500 then
		return 5
	end
	return 6
end

function WorldGen.isInsideWorld(x, z, halfSize, margin)
	local limit = halfSize - margin
	return math.abs(x) <= limit and math.abs(z) <= limit
end

-- placed: array of {X=number, Z=number}. True when (x,z) keeps at
-- least minDistance from every placed point.
function WorldGen.spacingOk(x, z, placed, minDistance)
	for _, point in ipairs(placed) do
		if WorldGen.distance2D(x, z, point.X, point.Z) < minDistance then
			return false
		end
	end
	return true
end

return WorldGen
