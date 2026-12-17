--[[
	Headless Phase 3 tests for src/Shared/Utilities/WorldGen.lua
	(pure chunk-stream seeds, campsite blend, placement helpers)
	and the RunConfig.WorldGen values.

	Usage: lua5.4 tests/worldgen_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"

local WorldGen = assert(dofile(SRC .. "/Shared/Utilities/WorldGen.lua"))
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. chunk stream seeds are deterministic and separated")
local a = WorldGen.chunkStreamSeed(424242, 1, -2, WorldGen.Stream.Vegetation)
local b = WorldGen.chunkStreamSeed(424242, 1, -2, WorldGen.Stream.Vegetation)
check(a == b, "same seed+chunk+stream reproduces same stream seed")
check(a >= 1 and a <= 2147483646, "stream seed in Random.new range")
check(WorldGen.chunkStreamSeed(424242, 1, -2, WorldGen.Stream.Loot) ~= a, "different stream differs")
check(WorldGen.chunkStreamSeed(424242, 2, -2, WorldGen.Stream.Vegetation) ~= a, "different chunk differs")
check(WorldGen.chunkStreamSeed(424243, 1, -2, WorldGen.Stream.Vegetation) ~= a, "different world seed differs")
check(WorldGen.chunkStreamSeed(0, 0, 0, 1) >= 1, "zero world seed still yields valid stream seed")
-- No collisions across a whole 8x8 chunk grid for one stream.
local seen = {}
local collisions = 0
for cx = -4, 3 do
	for cz = -4, 3 do
		local s = WorldGen.chunkStreamSeed(777, cx, cz, WorldGen.Stream.Vegetation)
		if seen[s] then
			collisions = collisions + 1
		end
		seen[s] = true
	end
end
check(collisions == 0, "64 chunk seeds all distinct")

print("2. campsite blend guarantees a flat clearing")
local W = RunConfig.WorldGen
check(WorldGen.campsiteBlend(0, W.CampsiteFlatRadius, W.CampsiteBlendRadius) == 0, "center is flat (0)")
check(WorldGen.campsiteBlend(W.CampsiteFlatRadius, W.CampsiteFlatRadius, W.CampsiteBlendRadius) == 0, "flat radius edge is flat")
check(WorldGen.campsiteBlend(W.CampsiteBlendRadius, W.CampsiteFlatRadius, W.CampsiteBlendRadius) == 1, "blend edge is full height (1)")
local mid = WorldGen.campsiteBlend((W.CampsiteFlatRadius + W.CampsiteBlendRadius) / 2, W.CampsiteFlatRadius, W.CampsiteBlendRadius)
check(mid > 0.4 and mid < 0.6, "blend midpoint is smoothstep ~0.5")
local prev = -1
local monotonic = true
for d = 0, 60, 4 do
	local v = WorldGen.campsiteBlend(d, W.CampsiteFlatRadius, W.CampsiteBlendRadius)
	if v < prev then
		monotonic = false
	end
	prev = v
end
check(monotonic, "blend is monotonic non-decreasing with distance")

print("3. placement helpers")
check(WorldGen.chunkCoords(0, 0, 128) == 0 and select(2, WorldGen.chunkCoords(0, 0, 128)) == 0, "origin chunk is (0,0)")
local cx, cz = WorldGen.chunkCoords(-1, -129, 128)
check(cx == -1 and cz == -2, "negative coords floor into correct chunks")
check(WorldGen.distance2D(0, 0, 3, 4) == 5, "distance2D 3-4-5")
check(WorldGen.isInsideWorld(500, -500, 512, 12) == true, "inside world with margin")
check(WorldGen.isInsideWorld(501, 0, 512, 12) == false, "outside margin rejected")
local placed = { { X = 0, Z = 0 }, { X = 200, Z = 0 } }
check(WorldGen.spacingOk(100, 0, placed, 90) == true, "point 100 from both accepted at min 90")
check(WorldGen.spacingOk(50, 0, placed, 90) == false, "point 50 from a placed POI rejected")
check(WorldGen.spacingOk(0, 0, {}, 90) == true, "empty placed list always ok")

print("4. RunConfig.WorldGen shape (Phase 3 prototype)")
check(W.GeneratorVersion == 1, "generator version 1 stored with seeds")
check(W.WorldHalf * 2 == 1024, "prototype world is 1024x1024")
check(W.ChunkSize == 128, "logical chunk 128")
check(W.CampsiteFlatRadius > 0 and W.CampsiteBlendRadius > W.CampsiteFlatRadius, "campsite radii sane")
check(W.PoiMinPlaced <= W.PoiTargetCount, "validation minimum <= target")
check(W.PoiRingMinDistance > W.CampsiteBlendRadius, "POI ring outside campsite")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
