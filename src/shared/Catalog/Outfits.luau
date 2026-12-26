--!strict
local Types = require("../Types")
local Items = require("./Items")

local Tees, Pants = Items.Tees, Items.Pants

-- Mannequins fill the pedestals in list order, starting at the plaza.
local Light: { Types.Outfit } = {
	{ code = "BROKE1", skin = "White", Shirt = Tees.depression, Pants = Pants.greyStarJeans },
}

local Dark: { Types.Outfit } = {
	{ code = "FIH1", skin = "Black", Shirt = Tees.fih, Pants = Pants.blackVampJeans },
}

return table.freeze({ Light = Light, Dark = Dark })
