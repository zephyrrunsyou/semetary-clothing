--!strict
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Lights = require("./Lights")
local Palette = require("./Palette")
local Parts = require("./Parts")
local Rows = require("./Rows")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local HEIGHT = 20
local REACH = 12
local HEAD_LENGTH = 5
local FOOT_HEIGHT = 0.7
local BASE_HEIGHT = 1.7

-- Half-way between pedestals, so no post stands behind a mannequin. The gate stands where row A would start.
local PLACES_IN_ROW = {
	A = { 4.5, 7.5, 10.5 },
	B = { 1.5, 4.5, 7.5, 10.5 },
	C = { 1.5, 4.5, 7.5, 10.5 },
	D = { 1.5, 4.5, 7.5, 10.5 },
}
-- From the line of pedestals back to the middle of the concrete band.
local BEHIND_PEDESTALS = 6.5

local STREET_BRIGHTNESS = 1
-- The ring road has lamps along one side only.
local RING_BRIGHTNESS = 1.7
local RANGE = 60
local ANGLE = 150
-- Leans the beam over the street, so each lamp also lights the fronts of the row across from it.
local BEAM_LEAN = math.rad(25)

-- Along the ring road, by distance from the crossing. Only some posts carry a real light.
local RING_SIDE_POSTS = {
	{ z = -120, lit = true },
	{ z = -50, lit = true },
	{ z = 50, lit = true },
	{ z = 115, lit = true },
	{ z = 175, lit = false },
}
local RING_NORTH_POSTS = { { x = 40, lit = false }, { x = 85, lit = true }, { x = 130, lit = false } }
local RING_POST_LINE = 190

-- Two places lie outside the reach of the lamps: the middle of the crossing and the road before the chapel.
local OVERHEAD_HEIGHT = 24
local OVERHEAD_LIGHTS = {
	{ name = "CrossingLight", z = 0, brightness = 0.5 },
	{ name = "ChapelLight", z = -168, brightness = 0.7 },
}

-- `foot` stands on the pavement and looks at the street. A lamp without a brightness only glows.
local function lamp(parent: Instance, foot: CFrame, brightness: number?)
	local model = Parts.model(parent, "Lamp")
	Parts.solid(
		model,
		"Foot",
		Palette.Post,
		Vector3.new(2.2, FOOT_HEIGHT, 2.2),
		foot * CFrame.new(0, FOOT_HEIGHT / 2, 0)
	)
	Parts.detail(
		model,
		"Base",
		Palette.Post,
		Vector3.new(1.5, BASE_HEIGHT, 1.5),
		foot * CFrame.new(0, FOOT_HEIGHT + BASE_HEIGHT / 2, 0)
	)
	Parts.detail(
		model,
		"Collar",
		Palette.Post,
		Vector3.new(0.35, 1.5, 1.5),
		foot * CFrame.new(0, FOOT_HEIGHT + BASE_HEIGHT + 0.17, 0) * Parts.UPRIGHT,
		"Cylinder"
	)
	Parts.solid(
		model,
		"Post",
		Palette.Post,
		Vector3.new(HEIGHT, 0.8, 0.8),
		foot * CFrame.new(0, HEIGHT / 2, 0) * Parts.UPRIGHT,
		"Cylinder"
	)
	Parts.detail(
		model,
		"Arm",
		Palette.Post,
		Vector3.new(0.5, 0.4, REACH + 0.6),
		foot * CFrame.new(0, HEIGHT, 0.6 - (REACH + 0.6) / 2)
	)
	Parts.detail(
		model,
		"Head",
		Palette.Post,
		Vector3.new(1.8, 0.4, HEAD_LENGTH),
		foot * CFrame.new(0, HEIGHT - 0.1, HEAD_LENGTH / 2 - REACH)
	)
	Parts.detail(
		model,
		"Panel",
		Palette.Glow,
		Vector3.new(1.4, 0.12, HEAD_LENGTH - 0.6),
		foot * CFrame.new(0, HEIGHT - 0.34, HEAD_LENGTH / 2 - REACH)
	)
	if not brightness then
		return
	end
	local source = Parts.detail(
		model,
		"Light",
		Palette.Hidden,
		Vector3.new(1, 1, 0.2),
		foot * CFrame.new(0, HEIGHT - 0.6, HEAD_LENGTH / 2 - REACH) * CFrame.Angles(BEAM_LEAN - math.pi / 2, 0, 0)
	)
	Lights.spot(source, brightness, RANGE, ANGLE)
end

return function(map: Instance)
	local folder = Parts.folder(map, "Lamps")
	local lift = Vector3.new(0, Layout.PavementHeight, 0)
	for _, row in Rows.all do
		local rowFolder = Parts.folder(folder, `{row.side}{row.name}`)
		for _, index in PLACES_IN_ROW[row.name] do
			local foot = Rows.place(row, index, BEHIND_PEDESTALS) + lift
			lamp(rowFolder, CFrame.lookAt(foot, foot + row.facing), STREET_BRIGHTNESS)
		end
	end

	for _, light in OVERHEAD_LIGHTS do
		local place = CFrame.new(0, OVERHEAD_HEIGHT, light.z)
		Lights.point(Parts.detail(folder, light.name, Palette.Hidden, Vector3.one, place), light.brightness, RANGE)
	end

	local ring = Parts.folder(folder, "RingRoad")
	local function ringLamp(foot: Vector3, towardsRoad: Vector3, lit: boolean)
		lamp(ring, CFrame.lookAt(foot, foot + towardsRoad), if lit then RING_BRIGHTNESS else nil)
	end
	for _, side in Layout.Sides do
		for _, post in RING_SIDE_POSTS do
			local foot = Vector3.new(side.out * RING_POST_LINE, 0, post.z) + lift
			ringLamp(foot, -Vector3.xAxis * side.out, post.lit)
		end
		for _, post in RING_NORTH_POSTS do
			local foot = Vector3.new(side.out * post.x, 0, -RING_POST_LINE) + lift
			ringLamp(foot, Vector3.zAxis, post.lit)
		end
	end
end
