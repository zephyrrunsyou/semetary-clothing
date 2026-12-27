--!strict
-- The cemetery wall round the world, and the hidden walls that keep players inside it.
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local EDGE = Layout.RingOuter + Layout.PavementWidth
local SOUTH = Layout.SouthEdge
local FORECOURT = Layout.ForecourtHalfWidth

local WALL_HEIGHT = 4.6
local WALL_THICKNESS = 1.4
local COPING_HEIGHT = 0.4
local PIER_WIDTH = 2.4
local PIER_HEIGHT = 5.8
local PIER_SPACING = 36

local HIDDEN_HEIGHT = 70
local HIDDEN_BOTTOM = -10
local HIDDEN_THICKNESS = 2

local HORIZON_SIZE = 2000

local function stoneWall(parent: Instance, name: string, from: Vector3, to: Vector3)
	local folder = Parts.folder(parent, name)
	local length = (to - from).Magnitude
	local frame = CFrame.lookAt(from, to)
	local function run(partName: string, look: Parts.Look, width: number, bottom: number, height: number)
		Parts.solid(
			folder,
			partName,
			look,
			Vector3.new(width, height, length),
			frame * CFrame.new(0, bottom + height / 2, -length / 2)
		)
	end
	run("Wall", Palette.Masonry, WALL_THICKNESS, 0, WALL_HEIGHT)
	run("Coping", Palette.GreyStone, WALL_THICKNESS + 0.6, WALL_HEIGHT, COPING_HEIGHT)

	local bays = math.round(length / PIER_SPACING)
	for index = 0, bays do
		local along = index / bays * length
		Parts.solid(
			folder,
			"Pier",
			Palette.DarkStone,
			Vector3.new(PIER_WIDTH, PIER_HEIGHT, PIER_WIDTH),
			frame * CFrame.new(0, PIER_HEIGHT / 2, -along)
		)
		Parts.solid(
			folder,
			"PierCap",
			Palette.GreyStone,
			Vector3.new(PIER_WIDTH + 0.5, 0.45, PIER_WIDTH + 0.5),
			frame * CFrame.new(0, PIER_HEIGHT + 0.22, -along)
		)
	end
end

-- `x1, z1` to `x2, z2` is the edge players can reach; the wall stands outside it.
local function hiddenWall(parent: Instance, x1: number, z1: number, x2: number, z2: number)
	local from, to = Vector3.new(x1, HIDDEN_BOTTOM, z1), Vector3.new(x2, HIDDEN_BOTTOM, z2)
	local length = (to - from).Magnitude
	local wall = Parts.solid(
		parent,
		"Barrier",
		Palette.Hidden,
		Vector3.new(HIDDEN_THICKNESS, HIDDEN_HEIGHT, length),
		CFrame.lookAt(from, to) * CFrame.new(-HIDDEN_THICKNESS / 2, HIDDEN_HEIGHT / 2, -length / 2)
	)
	wall.CanQuery = false
	wall.CastShadow = false
end

return function(map: Instance)
	local folder = Parts.folder(map, "Bounds")

	local walls = Parts.folder(folder, "CemeteryWall")
	local wallEdge, wallSouth = EDGE + WALL_THICKNESS, SOUTH + WALL_THICKNESS
	stoneWall(walls, "South", Vector3.new(-wallEdge, 0, wallSouth), Vector3.new(wallEdge, 0, wallSouth))
	for _, side in Layout.Sides do
		stoneWall(
			walls,
			side.name,
			Vector3.new(side.out * wallEdge, 0, wallSouth),
			Vector3.new(side.out * wallEdge, 0, -wallEdge)
		)
		stoneWall(
			walls,
			"North" .. side.name,
			Vector3.new(side.out * wallEdge, 0, -wallEdge),
			Vector3.new(side.out * (FORECOURT + 1), 0, -wallEdge)
		)
	end

	-- Clockwise seen from above, which keeps every wall on the outer side of its edge.
	local barriers = Parts.folder(folder, "Barriers")
	local front = Layout.ChapelFront
	hiddenWall(barriers, -EDGE, SOUTH, -EDGE, -EDGE)
	hiddenWall(barriers, -EDGE, -EDGE, -FORECOURT, -EDGE)
	hiddenWall(barriers, -FORECOURT, -EDGE, -FORECOURT, front)
	hiddenWall(barriers, -FORECOURT, front, FORECOURT, front)
	hiddenWall(barriers, FORECOURT, front, FORECOURT, -EDGE)
	hiddenWall(barriers, FORECOURT, -EDGE, EDGE, -EDGE)
	hiddenWall(barriers, EDGE, -EDGE, EDGE, SOUTH)
	hiddenWall(barriers, EDGE, SOUTH, -EDGE, SOUTH)

	Parts.detail(folder, "Horizon", Palette.Horizon, Vector3.new(HORIZON_SIZE, 1, HORIZON_SIZE), CFrame.new(0, -5, 0))
end
