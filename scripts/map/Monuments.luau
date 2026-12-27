--!strict
-- The bigger tombs in the middle of the lots. Each stands on `foot` and looks the way `foot` looks.
local roblox = require("@lune/roblox")

local Headstones = require("./Headstones")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local COLUMN_PLACES = { -4.9, -2, 2, 4.9 }

local Monuments = {}

local function steps(parent: Instance, foot: CFrame, width: number, depth: number, count: number): CFrame
	local height = 0.6
	for index = 0, count - 1 do
		Parts.solid(
			parent,
			"Step",
			if index % 2 == 0 then Palette.DarkStone else Palette.GreyStone,
			Vector3.new(width - index * 1.6, height, depth - index * 1.6),
			foot * CFrame.new(0, (index + 0.5) * height, 0)
		)
	end
	return foot * CFrame.new(0, count * height, 0)
end

function Monuments.mausoleum(parent: Instance, foot: CFrame)
	local model = Parts.model(parent, "Mausoleum")
	local floor = steps(model, foot, 17, 19, 2)

	local function box(name: string, look: Parts.Look, size: Vector3, bottom: number, z: number): Part
		return Parts.solid(model, name, look, size, floor * CFrame.new(0, bottom + size.Y / 2, z))
	end

	box("Chamber", Palette.Masonry, Vector3.new(11.4, 8.4, 11), 0, 2)
	box("Door", Palette.Iron, Vector3.new(3.6, 6, 0.3), 0, -3.6)
	box("DoorSeam", Palette.SoftGlow, Vector3.new(0.12, 5.6, 0.36), 0.2, -3.62)
	for _, x in { -2.3, 2.3 } do
		Parts.solid(model, "Jamb", Palette.PaleStone, Vector3.new(0.9, 6.8, 0.6), floor * CFrame.new(x, 3.4, -3.7))
	end
	box("Lintel", Palette.PaleStone, Vector3.new(6, 0.9, 0.7), 6.4, -3.7)

	for _, x in COLUMN_PLACES do
		Parts.solid(
			model,
			"Column",
			Palette.PaleStone,
			Vector3.new(7.6, 1.1, 1.1),
			floor * CFrame.new(x, 4.2, -6.4) * Parts.UPRIGHT,
			"Cylinder"
		)
		for _, y in { 0.2, 8.2 } do
			Parts.detail(
				model,
				"ColumnEnd",
				Palette.PaleStone,
				Vector3.new(1.6, 0.4, 1.6),
				floor * CFrame.new(x, y, -6.4)
			)
		end
	end

	box("Entablature", Palette.PaleStone, Vector3.new(13, 1.2, 15), 8.4, 0.2)
	for _, side in { -1, 1 } do
		Parts.solid(
			model,
			"Roof",
			Palette.GreyStone,
			Vector3.new(15.6, 3.2, 6.9),
			floor * CFrame.new(side * 3.45, 11.2, 0.2) * CFrame.Angles(0, -side * math.pi / 2, 0),
			"Wedge"
		)
	end
end

function Monuments.obelisk(parent: Instance, foot: CFrame)
	local model = Parts.model(parent, "Obelisk")
	Headstones.obelisk(model, steps(model, foot, 11, 11, 3), Palette.PaleStone, 21)
end

function Monuments.greatCross(parent: Instance, foot: CFrame)
	local model = Parts.model(parent, "GreatCross")
	local floor = steps(model, foot, 10, 10, 3)
	Parts.solid(model, "Block", Palette.GreyStone, Vector3.new(4, 2.2, 3), floor * CFrame.new(0, 1.1, 0))
	Parts.solid(model, "Shaft", Palette.PaleStone, Vector3.new(1.6, 11, 1.2), floor * CFrame.new(0, 7.7, 0))
	Parts.detail(model, "Arms", Palette.PaleStone, Vector3.new(6.6, 1.6, 1.2), floor * CFrame.new(0, 9.8, 0))
	Parts.detail(
		model,
		"Ring",
		Palette.GreyStone,
		Vector3.new(0.7, 5, 5),
		floor * CFrame.new(0, 9.8, 0) * Parts.FACING,
		"Cylinder"
	)
end

-- A freshly dug grave: the pit is only a black patch, which is all the night shows of it.
function Monuments.openGrave(parent: Instance, foot: CFrame, text: string)
	local model = Parts.model(parent, "OpenGrave")
	Headstones.epitaph(model, foot, text)
	Parts.detail(model, "Pit", Palette.Pit, Vector3.new(4, 0.1, 7.4), foot * CFrame.new(0, 0.03, -5.4))
	for _, heap in { { x = 4.6, z = -4.4, size = 4.4 }, { x = 4.2, z = -6.8, size = 3.4 } } do
		Parts.detail(
			model,
			"Heap",
			Palette.GraveEarth,
			Vector3.new(heap.size, heap.size, heap.size),
			foot * CFrame.new(heap.x, -heap.size * 0.16, heap.z),
			"Ball"
		)
	end

	local shovel = foot * CFrame.new(4.4, 1.3, -5.2) * CFrame.Angles(math.rad(8), 0, math.rad(-14))
	Parts.detail(model, "ShovelBlade", Palette.Iron, Vector3.new(0.9, 1.3, 0.12), shovel)
	Parts.detail(model, "ShovelShaft", Palette.DeadWood, Vector3.new(0.18, 3.4, 0.18), shovel * CFrame.new(0, 2.3, 0))
	Parts.detail(model, "ShovelGrip", Palette.DeadWood, Vector3.new(0.9, 0.2, 0.2), shovel * CFrame.new(0, 4, 0))
end

return Monuments
