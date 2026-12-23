-- CampaignMath: pure campaign progression arithmetic (Phase 16).
-- Campaign advance per completed physical night (plan §16):
--   advance = 1 + rescuedSurvivors (max 4) + uniqueBedTiers (max 4)
-- capped at 9. Applied once per completed night; skipped day numbers
-- never skip difficulty bands (band is derived from the day number).

local CampaignMath = {}

local function finiteInt(value, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.floor(value)
end

local function clampInt(value, lo, hi)
	if value < lo then
		return lo
	elseif value > hi then
		return hi
	end
	return value
end

function CampaignMath.advanceFor(rescuedSurvivors, uniqueBedTiers)
	local rescued = clampInt(finiteInt(rescuedSurvivors, 0), 0, 4)
	local beds = clampInt(finiteInt(uniqueBedTiers, 0), 0, 4)
	local advance = 1 + rescued + beds
	if advance > 9 then
		return 9
	end
	return advance
end

function CampaignMath.nextCampaignDay(currentDay, rescuedSurvivors, uniqueBedTiers)
	local current = math.max(1, finiteInt(currentDay, 1))
	return current + CampaignMath.advanceFor(rescuedSurvivors, uniqueBedTiers)
end

function CampaignMath.isVictory(campaignDay)
	return finiteInt(campaignDay, 1) >= 99
end

-- Difficulty band label for a campaign day (plan §16 table).
function CampaignMath.bandFor(campaignDay)
	local day = finiteInt(campaignDay, 1)
	if day >= 99 then
		return "Victory"
	elseif day >= 76 then
		return "Endgame"
	elseif day >= 51 then
		return "Dungeons"
	elseif day >= 31 then
		return "AdvancedBiomes"
	elseif day >= 16 then
		return "Construction"
	elseif day >= 6 then
		return "Wildlife"
	end
	return "Introduction"
end

return CampaignMath
