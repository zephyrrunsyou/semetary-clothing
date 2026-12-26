--!strict
local Catalog = require("./Catalog")
local Types = require("./Types")

local SKIN_COLORS: { [Types.Skin]: Color3 } = {
	White = Color3.fromRGB(242, 242, 242),
	Pale = Color3.fromRGB(214, 206, 200),
	Grey = Color3.fromRGB(128, 128, 132),
	Black = Color3.fromRGB(17, 17, 17),
}

local BODY_COLOR_PROPERTIES = {
	"HeadColor",
	"TorsoColor",
	"LeftArmColor",
	"RightArmColor",
	"LeftLegColor",
	"RightLegColor",
}

local BODY_ASSET_PROPERTIES = { "Head", "Face", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

local MAX_WORN_PER_SLOT = 4

local Wardrobe = {}

local function accessoryProperty(slot: Types.AccessorySlot): string
	return `{slot}Accessory`
end

-- Replaces clothing, accessories and skin tone; the wearer keeps their own body and face.
function Wardrobe.dress(description: HumanoidDescription, outfit: Types.Outfit)
	local properties = description :: any
	description.Shirt = outfit.Shirt
	description.Pants = outfit.Pants
	description.GraphicTShirt = 0
	description:SetAccessories({}, true)
	for _, slot in Catalog.AccessorySlots do
		properties[accessoryProperty(slot)] = table.concat(Catalog.accessories(outfit, slot), ",")
	end
	for _, property in BODY_COLOR_PROPERTIES do
		properties[property] = SKIN_COLORS[outfit.skin]
	end
end

-- Shirts, pants and hair replace what is worn. Other accessories are added, and the oldest
-- in a full slot makes room.
function Wardrobe.wear(description: HumanoidDescription, assetId: number, slot: Types.ItemSlot)
	if slot == "Shirt" then
		description.Shirt = assetId
		return
	elseif slot == "Pants" then
		description.Pants = assetId
		return
	end

	local properties = description :: any
	local property = accessoryProperty(slot)
	local current: string = properties[property]
	local worn: { string } = if slot == "Hair" or current == "" then {} else string.split(current, ",")
	if table.find(worn, tostring(assetId)) then
		return
	end
	if #worn >= MAX_WORN_PER_SLOT then
		table.remove(worn, 1)
	end
	table.insert(worn, tostring(assetId))
	properties[property] = table.concat(worn, ",")
end

function Wardrobe.assetIds(description: HumanoidDescription): { number }
	local ids: { number } = {}
	local function add(id: number)
		if id ~= 0 and not table.find(ids, id) then
			table.insert(ids, id)
		end
	end

	add(description.Shirt)
	add(description.Pants)
	add(description.GraphicTShirt)
	for _, accessory in description:GetAccessories(true) :: { { AssetId: number } } do
		add(accessory.AssetId)
	end
	for _, property in BODY_ASSET_PROPERTIES do
		add((description :: any)[property])
	end
	return ids
end

return table.freeze(Wardrobe)
