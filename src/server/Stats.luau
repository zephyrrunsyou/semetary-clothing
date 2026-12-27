--!strict
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Stats = {}

-- The numbers appear in the Creator Dashboard under Analytics > Explore, broken down by `detail`, within a day.
-- Roblox doesn't take events from Studio.
function Stats.log(player: Player, event: "OutfitTried" | "OutfitVisited" | "ItemSold", detail: string, value: number?)
	if RunService:IsStudio() then
		return
	end
	local ok, problem = pcall(function()
		AnalyticsService:LogCustomEvent(player, event, value or 1, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = detail,
		})
	end)
	if not ok then
		warn(`Couldn't log {event}: {problem}`)
	end
end

return table.freeze(Stats)
