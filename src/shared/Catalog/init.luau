--!strict
local Types = require("./Types")
local Outfits = require("@self/Outfits")

type Outfit = Types.Outfit

local MAX_CODE_LENGTH = 32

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

-- nil for items the store doesn't sell.
function Catalog.slotOf(assetId: number): Types.ItemSlot?
	return slotById[assetId]
end

return table.freeze(Catalog)
