--!strict
local Catalog = require("./Catalog")
local Types = require("./Types")

local SKIN_COLORS: { [Types.Skin]: Color3 } = {
	White = Color3.fromRGB(242, 242, 242),
	Pale = Color3.fromRGB(214, 206, 200),
	Grey = Color3.fromRGB(128, 128, 132),
	Black = Color3.fromRGB(17, 17, 17),
}

local CLOTHING_PROPERTIES = { "Shirt", "Pants", "GraphicTShirt" }

local BODY_COLOR_PROPERTIES = {
	"HeadColor",
	"TorsoColor",
	"LeftArmColor",
	"RightArmColor",
	"LeftLegColor",
	"RightLegColor",
}

local BODY_ASSET_PROPERTIES = { "Head", "Face", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

local ACCESSORY_TYPES: { [Types.AccessorySlot]: Enum.AccessoryType } = {
	Hair = Enum.AccessoryType.Hair,
	Hat = Enum.AccessoryType.Hat,
	Face = Enum.AccessoryType.Face,
	Neck = Enum.AccessoryType.Neck,
	Shoulders = Enum.AccessoryType.Shoulder,
	Front = Enum.AccessoryType.Front,
	Back = Enum.AccessoryType.Back,
	Waist = Enum.AccessoryType.Waist,
}

-- The other types are 3D clothing, which R6 avatars don't show.
local isShownOnR6: { [Enum.AccessoryType]: boolean } = {}
for _, accessoryType in ACCESSORY_TYPES do
	isShownOnR6[accessoryType] = true
end

local MAX_WORN_PER_SLOT = 4

local Wardrobe = {}

-- Replaces clothing, accessories and skin tone; the wearer keeps their own body and face.
function Wardrobe.dress(description: HumanoidDescription, outfit: Types.Outfit)
	local properties = description :: any
	description.Shirt = outfit.Shirt
	description.Pants = outfit.Pants
	description.GraphicTShirt = 0
	description:SetAccessories({}, true)
	for _, slot in Catalog.AccessorySlots do
		properties[`{slot}Accessory`] = table.concat(Catalog.accessories(outfit, slot), ",")
	end
	for _, property in BODY_COLOR_PROPERTIES do
		properties[property] = SKIN_COLORS[outfit.skin]
	end
end

-- Roblox keeps one of these in a description for every accessory, whichever way it was set. Adding and
-- destroying them changes what the description puts on.
local function accessoriesOf(description: HumanoidDescription): { AccessoryDescription }
	local accessories: { AccessoryDescription } = {}
	for _, child in description:GetChildren() do
		if child:IsA("AccessoryDescription") and isShownOnR6[child.AccessoryType] then
			table.insert(accessories, child)
		end
	end
	return accessories
end

-- Replaces the same as `dress` with what someone else has on.
function Wardrobe.copyLook(from: HumanoidDescription, to: HumanoidDescription)
	for _, properties in { CLOTHING_PROPERTIES, BODY_COLOR_PROPERTIES } do
		for _, property in properties do
			(to :: any)[property] = (from :: any)[property]
		end
	end
	to:SetAccessories({}, true)
	for _, accessory in accessoriesOf(from) do
		accessory:Clone().Parent = to
	end
end

-- Hair replaces what is worn. Other accessories are added, and the oldest in a full slot makes room.
local function addAccessory(description: HumanoidDescription, added: AccessoryDescription)
	local inSameSlot: { AccessoryDescription } = {}
	for _, worn in accessoriesOf(description) do
		if worn.AssetId == added.AssetId then
			return
		elseif worn.AccessoryType == added.AccessoryType then
			table.insert(inSameSlot, worn)
		end
	end
	local isHair = added.AccessoryType == Enum.AccessoryType.Hair
	local surplus = if isHair then #inSameSlot else #inSameSlot + 1 - MAX_WORN_PER_SLOT
	for index = 1, surplus do
		inSameSlot[index]:Destroy()
	end
	added.Parent = description
end

function Wardrobe.wear(description: HumanoidDescription, assetId: number, slot: Types.ItemSlot)
	if slot == "Shirt" then
		description.Shirt = assetId
	elseif slot == "Pants" then
		description.Pants = assetId
	else
		local accessory = Instance.new("AccessoryDescription")
		accessory.AccessoryType = ACCESSORY_TYPES[slot]
		accessory.AssetId = assetId
		addAccessory(description, accessory)
	end
end

-- `wear` for a piece the catalog doesn't know, which `from` has on.
function Wardrobe.copyPiece(from: HumanoidDescription, to: HumanoidDescription, assetId: number)
	for _, property in CLOTHING_PROPERTIES do
		if (from :: any)[property] == assetId then
			(to :: any)[property] = assetId
			return
		end
	end
	for _, accessory in accessoriesOf(from) do
		if accessory.AssetId == assetId then
			addAccessory(to, accessory:Clone())
			return
		end
	end
end

function Wardrobe.takeOff(description: HumanoidDescription, assetId: number)
	for _, property in CLOTHING_PROPERTIES do
		if (description :: any)[property] == assetId then
			(description :: any)[property] = 0
			return
		end
	end
	for _, accessory in accessoriesOf(description) do
		if accessory.AssetId == assetId then
			accessory:Destroy()
			return
		end
	end
end

local function insertId(ids: { number }, id: number)
	if id ~= 0 and not table.find(ids, id) then
		table.insert(ids, id)
	end
end

-- Clothing and accessories, which can be tried on and taken off.
function Wardrobe.pieceIds(description: HumanoidDescription): { number }
	local ids: { number } = {}
	for _, property in CLOTHING_PROPERTIES do
		insertId(ids, (description :: any)[property])
	end
	for _, accessory in accessoriesOf(description) do
		insertId(ids, accessory.AssetId)
	end
	return ids
end

-- The head, the face and body parts, which players keep their own of.
function Wardrobe.bodyIds(description: HumanoidDescription): { number }
	local ids: { number } = {}
	for _, property in BODY_ASSET_PROPERTIES do
		insertId(ids, (description :: any)[property])
	end
	return ids
end

return table.freeze(Wardrobe)
