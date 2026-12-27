--!strict
local Types = require("./Types")
local Outfits = require("@self/Outfits")

type Outfit = Types.Outfit

local MAX_CODE_LENGTH = 32
local SECONDS_PER_DAY = 24 * 60 * 60

local Catalog = {}

Catalog.Outfits = Outfits
Catalog.AccessorySlots = table.freeze({
	"Hair",
	"Hat",
	"Face",
	"Neck",
	"Shoulders",
	"Front",
	"Back",
	"Waist",
}) :: { Types.AccessorySlot }

function Catalog.normalizeCode(text: string): string
	return (string.gsub(string.upper(text), "[^%w]", ""))
end

function Catalog.accessories(outfit: Outfit, slot: Types.AccessorySlot): { number }
	return (outfit :: any)[slot] or {}
end

function Catalog.itemIds(outfit: Outfit): { number }
	local ids = { outfit.Shirt, outfit.Pants }
	for _, slot in Catalog.AccessorySlots do
		for _, id in Catalog.accessories(outfit, slot) do
			table.insert(ids, id)
		end
	end
	return ids
end

-- Crossing the street with every step: the first on each side, then the second on each side, and so on.
local outfitsAcrossStreet: { Outfit } = {}
for index = 1, math.max(#Outfits.Light, #Outfits.Dark) do
	for _, side in { Outfits.Light, Outfits.Dark } do
		if side[index] then
			table.insert(outfitsAcrossStreet, side[index])
		end
	end
end
Catalog.OutfitsAcrossStreet = table.freeze(outfitsAcrossStreet)

local outfitByCode: { [string]: Outfit } = {}
local slotById: { [number]: Types.ItemSlot } = {}

for _, side in { Outfits.Light, Outfits.Dark } do
	for _, outfit in side do
		outfitByCode[outfit.code] = outfit
		slotById[outfit.Shirt] = "Shirt"
		slotById[outfit.Pants] = "Pants"
		for _, slot in Catalog.AccessorySlots do
			for _, id in Catalog.accessories(outfit, slot) do
				slotById[id] = slot
			end
		end
	end
end

function Catalog.find(code: string): Outfit?
	return if #code <= MAX_CODE_LENGTH then outfitByCode[Catalog.normalizeCode(code)] else nil
end

-- The same everywhere until midnight UTC.
function Catalog.fitOfTheDay(unixTime: number): Outfit
	local day = unixTime // SECONDS_PER_DAY
	return outfitsAcrossStreet[day % #outfitsAcrossStreet + 1]
end

-- nil for items the store doesn't sell.
function Catalog.slotOf(assetId: number): Types.ItemSlot?
	return slotById[assetId]
end

return table.freeze(Catalog)
