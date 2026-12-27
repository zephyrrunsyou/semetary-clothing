--!strict
-- The landmark at the far end of the main street: a small gothic chapel with a lit doorway.
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Lights = require("./Lights")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local GROUND = Layout.PavementHeight
local PODIUM_TOP = 2.3

local TOWER_WIDTH = 11
local TOWER_DEPTH = 10
local TOWER_TOP = 33
local SPIRE_HEIGHT = 23

local NAVE_WIDTH = 27
local NAVE_FRONT = 6
local NAVE_DEPTH = 30
local NAVE_WALL_TOP = 19
local ROOF_HEIGHT = 14

local DOOR_WIDTH = 4.8
local DOOR_HEIGHT = 7
local DOOR_POINT = 3
local DOOR_THICKNESS = 0.3
local DOOR_OPENING = math.rad(105)

local ROSE_Y = 21
local ROSE_DIAMETER = 5.6

-- Looks from the chapel's front, at ground level, back down the street.
local FRAME = CFrame.lookAt(Vector3.new(0, 0, Layout.ChapelFront), Vector3.zero)

-- `depth` and `z` count from the front plane into the building.
local function box(
	parent: Instance,
	name: string,
	look: Parts.Look,
	size: Vector3,
	x: number,
	bottom: number,
	z: number
)
	return Parts.solid(parent, name, look, size, FRAME * CFrame.new(x, bottom + size.Y / 2, z + size.Z / 2))
end

-- Two wedges that meet in a ridge running into the building.
local function gable(
	parent: Instance,
	name: string,
	look: Parts.Look,
	size: Vector3,
	x: number,
	bottom: number,
	z: number
)
	for _, side in { -1, 1 } do
		Parts.solid(
			parent,
			name,
			look,
			Vector3.new(size.Z, size.Y, size.X / 2),
			FRAME
				* CFrame.new(x + side * size.X / 4, bottom + size.Y / 2, z + size.Z / 2)
				* CFrame.Angles(0, -side * math.pi / 2, 0),
			"Wedge"
		)
	end
end

local function pyramid(parent: Instance, look: Parts.Look, width: number, height: number, base: CFrame)
	for quarter = 0, 3 do
		Parts.solid(
			parent,
			"Spire",
			look,
			Vector3.new(width / 2, height, width / 2),
			base * CFrame.Angles(0, quarter * math.pi / 2, 0) * CFrame.new(-width / 4, height / 2, width / 4),
			"CornerWedge"
		)
	end
end

local function podium(parent: Instance)
	local folder = Parts.folder(parent, "Forecourt")
	local depth = Layout.GroundDepth
	box(folder, "Ground", Palette.Band, Vector3.new(Layout.ForecourtHalfWidth * 2, depth, 52), 0, GROUND - depth, -15)
	box(folder, "Walk", Palette.Paving, Vector3.new(16, 2, 15), 0, GROUND - 1.96, -15)
	for index = 0, 2 do
		local run = 5.4 - index * 1.8
		box(folder, "Step", Palette.PaleStone, Vector3.new(22 - index * 2.4, 0.6, run), 0, GROUND + index * 0.6, -run)
	end
	box(folder, "Podium", Palette.GreyStone, Vector3.new(NAVE_WIDTH + 8, PODIUM_TOP - GROUND, 38), 0, GROUND, 0)
end

-- One half of the double door, swung open towards the street.
local function doorLeaf(parent: Instance, side: number, hingeZ: number)
	local width = DOOR_WIDTH / 2
	local middle = FRAME
		* CFrame.new(side * width, PODIUM_TOP, hingeZ)
		* CFrame.Angles(0, -side * DOOR_OPENING, 0)
		* CFrame.new(-side * width / 2, 0, 0)
	Parts.solid(
		parent,
		"DoorLeaf",
		Palette.DeadWood,
		Vector3.new(width, DOOR_HEIGHT, DOOR_THICKNESS),
		middle * CFrame.new(0, DOOR_HEIGHT / 2, 0)
	)
	Parts.solid(
		parent,
		"DoorLeaf",
		Palette.DeadWood,
		Vector3.new(DOOR_THICKNESS, DOOR_POINT, width),
		middle * CFrame.new(0, DOOR_HEIGHT + DOOR_POINT / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
		"Wedge"
	)
end

local function doorway(parent: Instance)
	local folder = Parts.folder(parent, "Doorway")
	local front = 1
	box(folder, "Glow", Palette.Glow, Vector3.new(DOOR_WIDTH, DOOR_HEIGHT, 0.3), 0, PODIUM_TOP, front - 0.1)
	gable(
		folder,
		"Glow",
		Palette.Glow,
		Vector3.new(DOOR_WIDTH, DOOR_POINT, 0.3),
		0,
		PODIUM_TOP + DOOR_HEIGHT,
		front - 0.1
	)
	gable(
		folder,
		"Arch",
		Palette.DarkStone,
		Vector3.new(DOOR_WIDTH + 2, DOOR_POINT + 1.3, 0.3),
		0,
		PODIUM_TOP + DOOR_HEIGHT,
		front - 0.05
	)
	for _, side in { -1, 1 } do
		local x = side * (DOOR_WIDTH / 2 + 0.5)
		box(folder, "Jamb", Palette.DarkStone, Vector3.new(1, DOOR_HEIGHT + 0.2, 0.9), x, PODIUM_TOP, front - 0.7)
		doorLeaf(folder, side, front - 0.8)
	end
	local source = Parts.detail(
		folder,
		"Light",
		Palette.Hidden,
		Vector3.new(DOOR_WIDTH, DOOR_HEIGHT, 0.2),
		FRAME * CFrame.new(0, PODIUM_TOP + DOOR_HEIGHT / 2, front - 0.4)
	)
	Lights.surface(source, 2, 44, 120)
end

local function roseWindow(parent: Instance)
	local folder = Parts.folder(parent, "RoseWindow")
	local centre = FRAME * CFrame.new(0, ROSE_Y, 1)
	local function disc(name: string, look: Parts.Look, diameter: number, depth: number)
		Parts.detail(folder, name, look, Vector3.new(depth, diameter, diameter), centre * Parts.FACING, "Cylinder")
	end
	disc("Surround", Palette.DarkStone, ROSE_DIAMETER + 1.4, 0.5)
	disc("Glow", Palette.Glow, ROSE_DIAMETER, 0.7)
	disc("Hub", Palette.Seam, 1.2, 0.95)
	for spoke = 0, 3 do
		Parts.detail(
			folder,
			"Spoke",
			Palette.Seam,
			Vector3.new(0.28, ROSE_DIAMETER, 0.9),
			centre * CFrame.Angles(0, 0, spoke * math.pi / 4)
		)
	end
end

local function lancet(parent: Instance, x: number, bottom: number, height: number, width: number, front: number)
	box(parent, "Lancet", Palette.Glow, Vector3.new(width, height, 0.3), x, bottom, front - 0.15)
	gable(parent, "LancetTip", Palette.Glow, Vector3.new(width, width * 0.9, 0.3), x, bottom + height, front - 0.15)
end

local function cross(parent: Instance, base: CFrame, height: number)
	Parts.detail(
		parent,
		"Cross",
		Palette.PaleStone,
		Vector3.new(0.45, height, 0.45),
		base * CFrame.new(0, height / 2, 0)
	)
	Parts.detail(
		parent,
		"Cross",
		Palette.PaleStone,
		Vector3.new(height * 0.62, 0.45, 0.45),
		base * CFrame.new(0, height * 0.66, 0)
	)
end

local function tower(parent: Instance)
	local folder = Parts.folder(parent, "Tower")
	local front = 1
	box(folder, "Walls", Palette.Masonry, Vector3.new(TOWER_WIDTH, TOWER_TOP, TOWER_DEPTH), 0, 0, front)
	for _, y in { 14.4, 26, TOWER_TOP } do
		box(
			folder,
			"StringCourse",
			Palette.GreyStone,
			Vector3.new(TOWER_WIDTH + 1, 0.6, TOWER_DEPTH + 1),
			0,
			y - 0.3,
			front - 0.5
		)
	end
	for _, side in { -1, 1 } do
		local x = side * (TOWER_WIDTH / 2 - 0.2)
		box(folder, "Buttress", Palette.GreyStone, Vector3.new(1.6, 24, 1.6), x, PODIUM_TOP, front - 0.9)
		box(folder, "Pinnacle", Palette.GreyStone, Vector3.new(1.3, 4.4, 1.3), x, TOWER_TOP, front - 0.4)
		lancet(folder, side * 2.2, 27.6, 3.2, 1.3, front)
	end
	local spireBase = FRAME * CFrame.new(0, TOWER_TOP + 0.3, front + TOWER_DEPTH / 2)
	pyramid(folder, Palette.Slates, TOWER_WIDTH - 0.6, SPIRE_HEIGHT, spireBase)
	cross(folder, spireBase * CFrame.new(0, SPIRE_HEIGHT - 0.6, 0), 4)
end

local function nave(parent: Instance)
	local folder = Parts.folder(parent, "Nave")
	box(folder, "Walls", Palette.Masonry, Vector3.new(NAVE_WIDTH, NAVE_WALL_TOP, NAVE_DEPTH), 0, 0, NAVE_FRONT)
	gable(folder, "Gable", Palette.Masonry, Vector3.new(NAVE_WIDTH, ROOF_HEIGHT, 1), 0, NAVE_WALL_TOP, NAVE_FRONT)
	gable(
		folder,
		"Roof",
		Palette.Slates,
		Vector3.new(NAVE_WIDTH + 2, ROOF_HEIGHT + 1, NAVE_DEPTH - 0.6),
		0,
		NAVE_WALL_TOP - 0.1,
		NAVE_FRONT + 0.8
	)
	for _, side in { -1, 1 } do
		lancet(folder, side * 9.4, 7, 7, 1.7, NAVE_FRONT)
		local x = side * (NAVE_WIDTH / 2 + 0.6)
		box(folder, "Turret", Palette.GreyStone, Vector3.new(3.2, 23, 3.2), x, 0, NAVE_FRONT - 1)
		box(folder, "TurretCap", Palette.PaleStone, Vector3.new(3.8, 0.5, 3.8), x, 23, NAVE_FRONT - 1.3)
		pyramid(folder, Palette.Slates, 3.2, 8, FRAME * CFrame.new(x, 23.5, NAVE_FRONT + 0.6))
	end
end

local function facadeLights(parent: Instance)
	local target = (FRAME * CFrame.new(0, 22, 4)).Position
	for _, side in { -1, 1 } do
		local place = FRAME * CFrame.new(side * 15, GROUND + 0.4, -12)
		Parts.detail(parent, "Floodlight", Palette.Iron, Vector3.new(1.2, 0.8, 1.2), place)
		local beam = Parts.detail(
			parent,
			"Beam",
			Palette.Hidden,
			Vector3.new(0.6, 0.6, 0.2),
			CFrame.lookAt(place.Position + Vector3.yAxis, target)
		)
		Lights.spot(beam, 3, 60, 80)
	end
end

return function(map: Instance)
	local folder = Parts.persistent(map, "Chapel")
	podium(folder)
	tower(folder)
	nave(folder)
	doorway(folder)
	roseWindow(folder)
	facadeLights(folder)
end
