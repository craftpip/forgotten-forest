-- Validate: pure argument-validation helpers for server handlers.
-- No Roblox APIs, so this runs under plain lua5.4 in headless tests too.
-- Rule: every handler parameter after `player` is untrusted; empty/nil
-- results mean "drop silently" (see roblox-security guidance).

local Validate = {}

-- Finite-number check without math.isfinite so the same module works
-- in Luau and in lua5.4 headless tests. NaN fails v == v; huge
-- magnitudes beyond 1e308 are rejected as effectively infinite.
local function isFiniteNumber(value)
	return type(value) == "number"
		and value == value
		and value > -1e308
		and value < 1e308
end

Validate.isFiniteNumber = isFiniteNumber

-- Returns the number if it is finite and within [min, max], else nil.
function Validate.number(value, min, max)
	if not isFiniteNumber(value) then
		return nil
	end
	if value < min or value > max then
		return nil
	end
	return value
end

-- Returns the value if it is a string of at most maxLength bytes, else nil.
function Validate.string(value, maxLength)
	if type(value) ~= "string" or #value > maxLength then
		return nil
	end
	return value
end

-- Returns the value if it is one of the keys of allowedSet, else nil.
-- Use with a server-owned table (e.g. RunConfig.MovementNoise).
function Validate.oneOf(value, allowedSet)
	if type(value) ~= "string" then
		return nil
	end
	if allowedSet[value] == nil then
		return nil
	end
	return value
end

return Validate
