--!strict
local SOLD_IN_EVERY_GAME = "ShopAndAllExperiences"

local Price = {}

-- Takes an entry of GetBatchItemDetailsAsync. nil for what can't be bought in this game: Roblox doesn't call an item
-- off sale for being sold out, or for being sold only on its website or in other games.
function Price.of(details: any): number?
	if details.IsOffSale then
		return nil
	end
	local isLimited = details.ItemRestrictions ~= nil and #details.ItemRestrictions > 0
	if isLimited and details.UnitsAvailableForConsumption == 0 then
		return if details.HasResellers then details.LowestResalePrice else nil
	end
	return if details.SaleLocationType == SOLD_IN_EVERY_GAME then details.Price else nil
end

return table.freeze(Price)
