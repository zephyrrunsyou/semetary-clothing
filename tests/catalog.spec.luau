--!strict
local Catalog = require("../src/shared/Catalog")
local Config = require("../src/shared/Config")
local Items = require("../src/shared/Catalog/Items")
local Types = require("../src/shared/Types")

local function eachOutfit(check: (outfit: Types.Outfit) -> ())
	for _, side in { Catalog.Outfits.Light, Catalog.Outfits.Dark } do
		for _, outfit in side do
			check(outfit)
		end
	end
end

return {
	["codes are unique and typed the way they are stored"] = function()
		local seen: { [string]: boolean } = {}
		eachOutfit(function(outfit)
			assert(outfit.code == Catalog.normalizeCode(outfit.code), `{outfit.code} is not normalized`)
			assert(not seen[outfit.code], `{outfit.code} is used twice`)
			seen[outfit.code] = true
		end)
	end,

	["no code is longer than what a search accepts"] = function()
		eachOutfit(function(outfit)
			assert(Catalog.find(string.lower(outfit.code)) == outfit, `{outfit.code} can't be found`)
		end)
		assert(Catalog.find(string.rep("A", 1000)) == nil)
	end,

	["every outfit gets its day"] = function()
		local secondsPerDay = 24 * 60 * 60
		local seen: { [string]: boolean } = {}
		for day = 1, #Catalog.OutfitsAcrossStreet do
			local morning = Catalog.fitOfTheDay(day * secondsPerDay)
			assert(morning == Catalog.fitOfTheDay((day + 1) * secondsPerDay - 1), "changed during the day")
			assert(not seen[morning.code], `{morning.code} came up twice`)
			seen[morning.code] = true
		end
	end,

	["every outfit is built around a tee from the group"] = function()
		local isTee: { [number]: boolean } = {}
		for _, id in Items.Tees do
			isTee[id] = true
		end
		eachOutfit(function(outfit)
			assert(isTee[outfit.Shirt], `{outfit.code} wears {outfit.Shirt}`)
		end)
	end,

	["every outfit fits in one purchase prompt"] = function()
		eachOutfit(function(outfit)
			local ids = Catalog.itemIds(outfit)
			assert(#ids <= Config.MaxCartSize, `{outfit.code} has {#ids} items`)
		end)
	end,

	["outfits hold real, distinct item ids"] = function()
		eachOutfit(function(outfit)
			local seen: { [number]: boolean } = {}
			for _, id in Catalog.itemIds(outfit) do
				assert(id > 0 and id % 1 == 0, `{outfit.code} has the id {id}`)
				assert(not seen[id], `{outfit.code} lists {id} twice`)
				seen[id] = true
			end
		end)
	end,

	["items keep the same slot in every outfit"] = function()
		eachOutfit(function(outfit)
			for _, slot in Catalog.AccessorySlots do
				for _, id in Catalog.accessories(outfit, slot) do
					assert(Catalog.slotOf(id) == slot, `{id} is both {slot} and {Catalog.slotOf(id)}`)
				end
			end
		end)
	end,

	["find ignores case, spaces and punctuation"] = function()
		local outfit = Catalog.Outfits.Dark[1]
		assert(Catalog.find(` {string.lower(outfit.code)} !`) == outfit)
		assert(Catalog.find("") == nil)
		assert(Catalog.find("no such code") == nil)
	end,
}
