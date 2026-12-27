--!strict
-- Street names at two corners of the crossing.
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Lettering = require("./Lettering")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Enum, Vector3 = roblox.CFrame, roblox.Enum, roblox.Vector3

local MAIN_STREET = "lock in st."
local CROSS_STREET = "dilly dally ave."

local CORNER = 24
local POLE_HEIGHT = 12.4
local BLADE = Vector3.new(9, 1.3, 0.44)

local function signpost(parent: Instance, x: number, z: number)
	local model = Parts.model(parent, "Signpost")
	local foot = CFrame.new(x, Layout.PavementHeight, z)
	Parts.solid(
		model,
		"Pole",
		Palette.Iron,
		Vector3.new(POLE_HEIGHT, 0.36, 0.36),
		foot * CFrame.new(0, POLE_HEIGHT / 2, 0) * Parts.UPRIGHT,
		"Cylinder"
	)
	Parts.detail(
		model,
		"Knob",
		Palette.Iron,
		Vector3.new(0.7, 0.7, 0.7),
		foot * CFrame.new(0, POLE_HEIGHT + 0.2, 0),
		"Ball"
	)

	-- A street's sign lies along the street.
	local function blade(name: string, y: number, turn: number)
		local part =
			Parts.detail(model, name, Palette.Screen, BLADE, foot * CFrame.new(0, y, 0) * CFrame.Angles(0, turn, 0))
		Lettering.write(part, Enum.NormalId.Front, name, Lettering.PAINTED)
		Lettering.write(part, Enum.NormalId.Back, name, Lettering.PAINTED)
	end
	blade(MAIN_STREET, POLE_HEIGHT - 0.9, math.pi / 2)
	blade(CROSS_STREET, POLE_HEIGHT - 2.4, 0)
end

return function(map: Instance)
	local folder = Parts.folder(map, "Signposts")
	signpost(folder, -CORNER, CORNER)
	signpost(folder, CORNER, -CORNER)
end
