--!strict
local Price = require("../src/shared/Price")

local function priceWith(changes: { [string]: any }): number?
	local details: { [string]: any } = {
		Price = 7,
		SaleLocationType = "ShopAndAllExperiences",
		ItemRestrictions = {},
		UnitsAvailableForConsumption = 0,
		HasResellers = false,
		LowestResalePrice = 0,
	}
	for field, value in changes do
		details[field] = value
	end
	return Price.of(details)
end

return {
	["is the list price of what every game can sell"] = function()
		assert(priceWith({}) == 7)
		assert(priceWith({ Price = 0 }) == 0)
	end,

	["is nil for what this game can't sell"] = function()
		assert(priceWith({ IsOffSale = true }) == nil)
		assert(priceWith({ SaleLocationType = "ShopOnly" }) == nil)
		assert(priceWith({ SaleLocationType = "ExperiencesDevApiOnly" }) == nil)
	end,

	["is the list price of a limited with copies left"] = function()
		assert(priceWith({ ItemRestrictions = { "Collectible" }, UnitsAvailableForConsumption = 12 }) == 7)
	end,

	["is the cheapest resale once a limited sold out"] = function()
		local soldOut = { Price = 0, ItemRestrictions = { "Collectible" }, HasResellers = true, LowestResalePrice = 95 }
		assert(priceWith(soldOut) == 95)
	end,

	["is nil for a sold out limited nobody resells"] = function()
		assert(priceWith({ ItemRestrictions = { "Limited" } }) == nil)
	end,
}
