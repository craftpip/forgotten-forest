-- WeatherMath: pure weather selection + effect multipliers (Phase 14).
-- No Roblox APIs: WeatherService rolls the dice, this module owns the
-- thresholds so the distribution is headless-testable.

local WeatherMath = {}

-- weights: { Clear=50, Rain=25, Fog=15, Wind=5, Storm=5 } (relative).
-- roll is a number in [0, totalWeight).
function WeatherMath.pickWeather(roll, weights)
	if type(roll) ~= "number" or roll ~= roll or roll < 0 then
		return "Clear"
	end
	local order = { "Clear", "Rain", "Fog", "Wind", "Storm" }
	local cumulative = 0
	for _, name in ipairs(order) do
		cumulative = cumulative + (weights[name] or 0)
		if roll < cumulative then
			return name
		end
	end
	return "Storm"
end

function WeatherMath.totalWeight(weights)
	local total = 0
	for _, name in ipairs({ "Clear", "Rain", "Fog", "Wind", "Storm" }) do
		total = total + (weights[name] or 0)
	end
	return total
end

-- Campfire burn-rate multiplier per weather (rain/storm soak fuel).
function WeatherMath.burnMultiplier(weather)
	if weather == "Rain" then
		return 1.5
	elseif weather == "Storm" then
		return 2
	elseif weather == "Wind" then
		return 1.25
	elseif weather == "Fog" then
		return 1.1
	end
	return 1
end

-- Particle emission rate for client rain effects per weather.
function WeatherMath.rainRate(weather)
	if weather == "Storm" then
		return 70
	elseif weather == "Rain" then
		return 35
	end
	return 0
end

return WeatherMath
