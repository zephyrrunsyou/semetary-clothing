--!strict
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Lights = require("./Lights")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Enum, Instance, Vector3 = roblox.CFrame, roblox.Enum, roblox.Instance, roblox.Vector3

local HALF, FRONT, BACK, FLOOR = Layout.PlazaHalfWidth, Layout.PlazaFront, Layout.PlazaBack, Layout.PlazaFloor
local OPENING = Layout.PlazaOpeningHalfWidth

local WALL_THICKNESS = 1.6
local WALL_TOP = 1
local CAP_HEIGHT = 0.45
local CAP_OVERHANG = 0.4

-- The glowing line runs at the height of the top stair riser, so it carries on across the stairs.
local GLOW_Y = -0.3
local GLOW_HEIGHT = 0.34
local GLOW_DEPTH = 0.1
-- The light of the glowing line comes from higher up, which spreads it over the whole floor.
local LIGHT_Y = 5
local LIGHT_TILT = math.rad(-25)

local STEP_HEIGHT = 0.6
local STEP_DEPTH = 1.8
local STEP_COUNT = 4

local SPAWN_COLUMNS = { -12, -4, 4, 12 }
local SPAWN_ROWS = { 171, 180 }

local function floor(parent: Instance)
	Parts.solid(
		parent,
		"Floor",
		Palette.PlazaFloor,
		Parts.span(Vector3.new(-HALF, FLOOR - Layout.GroundDepth, FRONT), Vector3.new(HALF, FLOOR, BACK))
	)
end

-- A wall between two points on its inner face, seen from inside with `from` on the left.
local function wall(parent: Instance, name: string, from: Vector3, to: Vector3)
	local folder = Parts.folder(parent, name)
	local length = (to - from).Magnitude
	local middle = (from + to) / 2
	local inwards = (to - from):Cross(Vector3.yAxis).Unit
	-- Looking into the plaza, with the wall behind.
	local frame = CFrame.lookAt(middle, middle + inwards)

	local height = WALL_TOP - FLOOR
	Parts.solid(
		folder,
		"Wall",
		Palette.PlazaWall,
		Vector3.new(length, height, WALL_THICKNESS),
		frame * CFrame.new(0, FLOOR + height / 2, WALL_THICKNESS / 2)
	)
	Parts.solid(
		folder,
		"Cap",
		Palette.PlazaCap,
		Vector3.new(length + CAP_OVERHANG * 2, CAP_HEIGHT, WALL_THICKNESS + CAP_OVERHANG * 2),
		frame * CFrame.new(0, WALL_TOP + CAP_HEIGHT / 2, WALL_THICKNESS / 2)
	)
	Parts.detail(
		folder,
		"Glow",
		Palette.Glow,
		Vector3.new(length, GLOW_HEIGHT, GLOW_DEPTH),
		frame * CFrame.new(0, GLOW_Y, -GLOW_DEPTH / 2)
	)
	if length > HALF then
		local source = Parts.detail(
			folder,
			"Light",
			Palette.Hidden,
			Vector3.new(length, 0.2, 0.2),
			frame * CFrame.new(0, LIGHT_Y, 0) * CFrame.Angles(LIGHT_TILT, 0, 0)
		)
		Lights.surface(source, 1.1, 46, 140)
	end
end

local function walls(parent: Instance)
	local inner = HALF - WALL_THICKNESS
	local innerBack, innerFront = BACK - WALL_THICKNESS, FRONT + WALL_THICKNESS
	wall(parent, "BackWall", Vector3.new(inner, 0, innerBack), Vector3.new(-inner, 0, innerBack))
	wall(parent, "WestWall", Vector3.new(-inner, 0, innerBack), Vector3.new(-inner, 0, innerFront))
	wall(parent, "EastWall", Vector3.new(inner, 0, innerFront), Vector3.new(inner, 0, innerBack))
	wall(parent, "FrontWallWest", Vector3.new(-inner, 0, innerFront), Vector3.new(-OPENING, 0, innerFront))
	wall(parent, "FrontWallEast", Vector3.new(OPENING, 0, innerFront), Vector3.new(inner, 0, innerFront))
end

local function stairs(parent: Instance)
	local folder = Parts.folder(parent, "Stairs")
	for index = 1, STEP_COUNT do
		local top = -index * STEP_HEIGHT
		local front = FRONT + index * STEP_DEPTH
		local step = Parts.solid(
			folder,
			"Step",
			Palette.PlazaCap,
			Parts.span(Vector3.new(-OPENING, FLOOR, front - STEP_DEPTH), Vector3.new(OPENING, top, front))
		)
		step.CanCollide = false
		Parts.detail(
			folder,
			"Edge",
			Palette.White,
			Vector3.new(OPENING * 2, 0.08, 0.22),
			CFrame.new(0, top + 0.02, front - 0.11)
		)
	end
	Parts.detail(
		folder,
		"Glow",
		Palette.Glow,
		Vector3.new(OPENING * 2, GLOW_HEIGHT, GLOW_DEPTH),
		CFrame.new(0, GLOW_Y, FRONT + GLOW_DEPTH / 2)
	)

	-- Feet follow a hidden slope along the edges of the steps, which is smoother than climbing them.
	local rise, run = -FLOOR, -FLOOR / STEP_HEIGHT * STEP_DEPTH
	local ramp = Parts.solid(
		folder,
		"Ramp",
		Palette.Hidden,
		Vector3.new(OPENING * 2, rise, run),
		CFrame.new(0, FLOOR + rise / 2, FRONT + run / 2) * CFrame.Angles(0, math.pi, 0),
		"Wedge"
	)
	ramp.CanQuery = false
	ramp.CastShadow = false
end

local function spawns(parent: Instance)
	local folder = Parts.folder(parent, "Spawns")
	for _, z in SPAWN_ROWS do
		for _, x in SPAWN_COLUMNS do
			local spawn = Instance.new("SpawnLocation")
			spawn.Anchored = true
			spawn.CanCollide = false
			spawn.CanQuery = false
			spawn.CanTouch = false
			spawn.CastShadow = false
			spawn.Transparency = 1
			spawn.Neutral = true
			spawn.Duration = 0
			spawn.TopSurface = Enum.SurfaceType.Smooth
			spawn.Size = Vector3.new(5, 0.2, 5)
			spawn.CFrame = CFrame.new(x, FLOOR + 0.1, z)
			spawn.Parent = folder
		end
	end
end

return function(map: Instance)
	local folder = Parts.persistent(map, "Plaza")
	floor(folder)
	walls(folder)
	stairs(folder)
	spawns(folder)
end
