--!strict
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local HALF, INNER, OUTER = Layout.StreetHalfWidth, Layout.RingInner, Layout.RingOuter
local RING_CENTRE = (INNER + OUTER) / 2

local DIVIDER_WIDTH = 2.6
local DIVIDER_HEIGHT = 1
local DIVIDER_RIM = 0.3
local DIVIDER_CAP = 0.2
local DIVIDER_CAP_RISE = 0.03
local DASH_LENGTH = 9.4
local DASH_PERIOD = 14
local STUD_DIAMETER = 1
-- Room to walk and turn between a divider and the next junction.
local JUNCTION_GAP = 7

local CIRCLE_RADIUS = 8
local CIRCLE_SEGMENTS = 32

local function roads(parent: Instance)
	local folder = Parts.folder(parent, "Roads")
	local bottom, top = Vector3.new(0, -Layout.GroundDepth, 0), Vector3.zero

	-- The pavers run across the street, so east-west roads are turned.
	local function road(name: string, minX: number, maxX: number, minZ: number, maxZ: number, turned: boolean)
		local span = if turned then Parts.turnedSpan else Parts.span
		Parts.solid(
			folder,
			name,
			Palette.Road,
			span(Vector3.new(minX, 0, minZ) + bottom, Vector3.new(maxX, 0, maxZ) + top)
		)
	end

	road("MainStreetSouth", -HALF, HALF, HALF, Layout.PlazaFront, false)
	road("Crossing", -HALF, HALF, -HALF, HALF, false)
	road("MainStreetNorth", -HALF, HALF, -INNER, -HALF, false)
	road("CrossStreetWest", -INNER, -HALF, -HALF, HALF, true)
	road("CrossStreetEast", HALF, INNER, -HALF, HALF, true)
	road("RingWest", -OUTER, -INNER, -OUTER, Layout.SouthEdge, false)
	road("RingEast", INNER, OUTER, -OUTER, Layout.SouthEdge, false)
	road("RingNorth", -INNER, INNER, -OUTER, -INNER, true)
end

local function divider(parent: Instance, name: string, from: Vector3, to: Vector3)
	local model = Parts.model(parent, name)
	local frame = CFrame.lookAt(from, to)
	local length = (to - from).Magnitude
	Parts.solid(
		model,
		"Kerb",
		Palette.Paving,
		Vector3.new(DIVIDER_WIDTH, DIVIDER_HEIGHT, length),
		frame * CFrame.new(0, DIVIDER_HEIGHT / 2, -length / 2)
	)
	Parts.solid(
		model,
		"Top",
		Palette.Road,
		Vector3.new(DIVIDER_WIDTH - DIVIDER_RIM * 2, DIVIDER_CAP, length - DIVIDER_RIM * 2),
		frame * CFrame.new(0, DIVIDER_HEIGHT + DIVIDER_CAP_RISE - DIVIDER_CAP / 2, -length / 2)
	)

	local periods = math.floor((length - STUD_DIAMETER * 2) / DASH_PERIOD)
	local inset = (length - periods * DASH_PERIOD) / 2
	for index = 0, periods do
		local along = inset + index * DASH_PERIOD
		Parts.detail(
			model,
			"Stud",
			Palette.White,
			Vector3.new(0.24, STUD_DIAMETER, STUD_DIAMETER),
			frame * CFrame.new(0, DIVIDER_HEIGHT + 0.12, -along) * Parts.UPRIGHT,
			"Cylinder"
		)
		if index < periods then
			Parts.detail(
				model,
				"Dash",
				Palette.Glow,
				Vector3.new(0.32, 0.12, DASH_LENGTH),
				frame * CFrame.new(0, DIVIDER_HEIGHT + 0.07, -along - DASH_PERIOD / 2)
			)
		end
	end
end

local function dividers(parent: Instance)
	local folder = Parts.folder(parent, "Dividers")
	local near, far = HALF + JUNCTION_GAP, INNER - JUNCTION_GAP

	divider(folder, "MainStreetSouth", Vector3.new(0, 0, near), Vector3.new(0, 0, Layout.GateZ - JUNCTION_GAP))
	divider(folder, "MainStreetNorth", Vector3.new(0, 0, -near), Vector3.new(0, 0, -far))
	for _, side in Layout.Sides do
		local name, out = side.name, side.out
		divider(folder, "CrossStreet" .. name, Vector3.new(out * near, 0, 0), Vector3.new(out * far, 0, 0))
		divider(
			folder,
			`Ring{name}North`,
			Vector3.new(out * RING_CENTRE, 0, -near),
			Vector3.new(out * RING_CENTRE, 0, -far)
		)
		divider(
			folder,
			`Ring{name}South`,
			Vector3.new(out * RING_CENTRE, 0, near),
			Vector3.new(out * RING_CENTRE, 0, Layout.SouthEdge - JUNCTION_GAP)
		)
		divider(
			folder,
			"RingNorth" .. name,
			Vector3.new(out * near, 0, -RING_CENTRE),
			Vector3.new(out * far, 0, -RING_CENTRE)
		)
	end
end

local function crossingCircle(parent: Instance)
	local model = Parts.model(parent, "CrossingCircle")
	local segmentLength = 2 * CIRCLE_RADIUS * math.tan(math.pi / CIRCLE_SEGMENTS)
	for index = 1, CIRCLE_SEGMENTS do
		local turn = CFrame.Angles(0, index / CIRCLE_SEGMENTS * 2 * math.pi, 0)
		Parts.detail(
			model,
			"Segment",
			Palette.White,
			Vector3.new(segmentLength, 0.08, 0.28),
			turn * CFrame.new(0, 0.02, -CIRCLE_RADIUS)
		)
	end
end

return function(map: Instance)
	local folder = Parts.persistent(map, "Streets")
	roads(folder)
	dividers(folder)
	crossingCircle(folder)
end
