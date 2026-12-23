--[[
	Headless Phase 15 tests for merchant trades.

	Usage: lua5.4 tests/phase15_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SRC = HERE .. "/../src"
local RunConfig = assert(dofile(SRC .. "/Shared/Config/RunConfig.lua"))
local Defs = assert(dofile(SRC .. "/Shared/Config/ItemDefinitions.lua"))

local failures = 0
local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

print("1. merchant trades reference real items")
check(#RunConfig.Merchant.Trades >= 4, "wanderer offers several trades")
for _, trade in ipairs(RunConfig.Merchant.Trades) do
	check(type(trade.Id) == "string" and #trade.Id > 0, trade.Id .. " has id")
	check(#trade.Give >= 1 and #trade.Take >= 1, trade.Id .. " gives and takes")
	for _, entry in ipairs(trade.Give) do
		check(Defs[entry.Id] ~= nil, trade.Id .. " give " .. entry.Id .. " exists")
	end
	for _, entry in ipairs(trade.Take) do
		check(Defs[entry.Id] ~= nil, trade.Id .. " take " .. entry.Id .. " exists")
	end
end

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
