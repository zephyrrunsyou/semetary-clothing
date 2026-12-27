--!strict
-- The four graveyards between the streets.
local roblox = require("@lune/roblox")

local Fences = require("./Fences")
local Headstones = require("./Headstones")
local Layout = require("./Layout")
local Mist = require("./Mist")
local Monuments = require("./Monuments")
local Palette = require("./Palette")
local Parts = require("./Parts")
local Rng = require("./Rng")
local Trees = require("./Trees")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local NEAR = Layout.StreetHalfWidth + Layout.PavementWidth
local FAR = Layout.RingInner - Layout.PavementWidth
local FENCE_INSET = 0.4
local GATE_PILLAR_Z = 126.5

-- Paths leave the pavements between two pedestals and meet at the monument.
local PATH_LINE = 83.5
local PATH_WIDTH = 5
local OPENING_WIDTH = 7
local MONUMENT_CLEARING = 14

local COLUMN_SPACING = 7.8
local ROW_SPACING = 10.5
local GRAVES_INSET = 6.5
local PLACE_JITTER = 0.8
local STREETSIDE = 62
local CHANCE_STREETSIDE = 0.68
local CHANCE_INSIDE = 0.32

-- The adverts beside the plaza are read across the graves, so the ground in between stays clear.
local PLAZA_CENTRE = { x = 0, z = 163 }
local ADVERT_VIEW_HALF_WIDTH = 11

local EPITAPH_LINE = 37
local OPEN_GRAVE = { lot = "SouthEast", x = 50, z = 97, text = "reserved for\nhomework" }
local TOWARDS_SOUTH = CFrame.Angles(0, math.pi, 0)

-- Places are distances from the crossing, so they mean the same in every lot.
type Place = { x: number, z: number }
type Tree = { x: number, z: number, trunk: number }
type Epitaph = { street: "Main" | "Cross", along: number, text: string }
type Lot = {
	name: string,
	seed: number,
	outX: number,
	outZ: number,
	monument: (parent: Instance, foot: CFrame) -> (),
	advert: Place,
	trees: { Tree },
	mist: { Place },
	epitaphs: { Epitaph },
}

local LOTS: { Lot } = {
	{
		name = "SouthWest",
		seed = 101,
		outX = -1,
		outZ = 1,
		monument = Monuments.greatCross,
		advert = { x = 45, z = 141 },
		trees = {
			{ x = 41, z = 119, trunk = 8 },
			{ x = 54, z = 55, trunk = 7 },
			{ x = 116, z = 58, trunk = 7.5 },
			{ x = 66, z = 172, trunk = 8.5 },
			{ x = 114, z = 160, trunk = 7.5 },
		},
		mist = { { x = 60, z = 105 }, { x = 95, z = 60 }, { x = 70, z = 170 } },
		epitaphs = {
			{ street = "Main", along = 110.5, text = "here lies\nmy motivation" },
			{ street = "Main", along = 56.5, text = "brb" },
			{ street = "Cross", along = 56.5, text = "was going to\nstart monday" },
		},
	},
	{
		name = "SouthEast",
		seed = 202,
		outX = 1,
		outZ = 1,
		monument = Monuments.mausoleum,
		advert = { x = 45, z = 141 },
		trees = {
			{ x = 42, z = 117, trunk = 7.6 },
			{ x = 52, z = 50, trunk = 7.8 },
			{ x = 118, z = 66, trunk = 7 },
			{ x = 62, z = 178, trunk = 7.6 },
			{ x = 112, z = 154, trunk = 8 },
		},
		mist = { { x = 58, z = 100 }, { x = 100, z = 62 }, { x = 80, z = 165 } },
		epitaphs = {
			{ street = "Main", along = 110.5, text = "last seen\ndilly dallying" },
			{ street = "Main", along = 56.5, text = "my phone\n1%" },
			{ street = "Cross", along = 56.5, text = "carried the\ngroup project" },
		},
	},
	{
		name = "NorthWest",
		seed = 303,
		outX = -1,
		outZ = -1,
		monument = Monuments.mausoleum,
		advert = { x = 46, z = 46 },
		trees = {
			{ x = 44, z = 114, trunk = 7.8 },
			{ x = 62, z = 60, trunk = 8.2 },
			{ x = 114, z = 48, trunk = 7.4 },
			{ x = 119, z = 112, trunk = 8 },
		},
		mist = { { x = 60, z = 100 }, { x = 100, z = 70 } },
		epitaphs = {
			{ street = "Main", along = 47.5, text = "forced to\nlock in" },
			{ street = "Main", along = 74.5, text = "he said\none more game" },
			{ street = "Cross", along = 74.5, text = "my sleep\nschedule" },
			{ street = "Cross", along = 110.5, text = "gone\nfih-ing" },
		},
	},
	{
		name = "NorthEast",
		seed = 404,
		outX = 1,
		outZ = -1,
		monument = Monuments.obelisk,
		advert = { x = 46, z = 46 },
		trees = {
			{ x = 43, z = 108, trunk = 8.2 },
			{ x = 64, z = 58, trunk = 7.6 },
			{ x = 116, z = 54, trunk = 8 },
			{ x = 112, z = 116, trunk = 7.2 },
		},
		mist = { { x = 58, z = 96 }, { x = 98, z = 74 } },
		epitaphs = {
			{ street = "Main", along = 47.5, text = "new year's\nresolutions\njan 1 - jan 3" },
			{ street = "Main", along = 74.5, text = "no motion\nwhatsoever" },
			{ street = "Cross", along = 74.5, text = "unread\nsince 2019" },
			{ street = "Cross", along = 110.5, text = "ok" },
		},
	},
}

local function onGround(lot: Lot, x: number, z: number): Vector3
	return Vector3.new(lot.outX * x, Layout.LotHeight, lot.outZ * z)
end

local function endOf(lot: Lot): number
	return if lot.outZ == 1 then Layout.SouthEdge else FAR
end

local function epitaphPlace(epitaph: Epitaph): Place
	return if epitaph.street == "Main"
		then { x = EPITAPH_LINE, z = epitaph.along }
		else { x = epitaph.along, z = EPITAPH_LINE }
end

local function fences(parent: Instance, lot: Lot)
	local folder = Parts.folder(parent, "Fences")
	local near, far = NEAR + FENCE_INSET, FAR - FENCE_INSET
	local gapStart, gapEnd = PATH_LINE - OPENING_WIDTH / 2, PATH_LINE + OPENING_WIDTH / 2

	local function run(x1: number, z1: number, x2: number, z2: number, picketed: boolean)
		Fences.run(
			folder,
			Vector3.new(lot.outX * x1, 0, lot.outZ * z1),
			Vector3.new(lot.outX * x2, 0, lot.outZ * z2),
			picketed
		)
	end
	local isSouth = lot.outZ == 1
	run(near, near, near, gapStart, true)
	run(near, gapEnd, near, if isSouth then GATE_PILLAR_Z else far, true)
	run(near, near, gapStart, near, true)
	run(gapEnd, near, far, near, true)
	run(far, near, far, if isSouth then Layout.SouthEdge else far, false)
	if not isSouth then
		run(near, far, far, far, false)
	end

	for _, along in { gapStart, gapEnd } do
		Fences.gatePost(folder, onGround(lot, near, along))
		Fences.gatePost(folder, onGround(lot, along, near))
	end
end

local function paths(parent: Instance, lot: Lot)
	local surface = Vector3.new(0, 0.08, 0)
	local half = PATH_WIDTH / 2
	Parts.solid(
		parent,
		"Path",
		Palette.Path,
		Parts.span(
			onGround(lot, NEAR, PATH_LINE - half) - Vector3.yAxis,
			onGround(lot, PATH_LINE, PATH_LINE + half) + surface
		)
	)
	Parts.solid(
		parent,
		"Path",
		Palette.Path,
		Parts.turnedSpan(
			onGround(lot, PATH_LINE - half, NEAR) - Vector3.yAxis,
			onGround(lot, PATH_LINE + half, PATH_LINE - half) + surface
		)
	)
end

local function isNear(a: Place, x: number, z: number, distance: number): boolean
	local dx, dz = a.x - x, a.z - z
	return dx * dx + dz * dz < distance * distance
end

local function isBetween(a: Place, b: Place, x: number, z: number, halfWidth: number): boolean
	local dx, dz = b.x - a.x, b.z - a.z
	local along = ((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz)
	return along > 0 and along < 1 and isNear({ x = a.x + dx * along, z = a.z + dz * along }, x, z, halfWidth)
end

local function isFree(lot: Lot, x: number, z: number): boolean
	local clearing = PATH_WIDTH / 2 + 2
	local onPath = (math.abs(z - PATH_LINE) < clearing and x < PATH_LINE)
		or (math.abs(x - PATH_LINE) < clearing and z < PATH_LINE)
	if onPath or isNear({ x = PATH_LINE, z = PATH_LINE }, x, z, MONUMENT_CLEARING) or isNear(lot.advert, x, z, 9) then
		return false
	end
	if lot.outZ == 1 and isBetween(lot.advert, PLAZA_CENTRE, x, z, ADVERT_VIEW_HALF_WIDTH) then
		return false
	end
	if lot.name == OPEN_GRAVE.lot and isNear(OPEN_GRAVE, x, z, 10) then
		return false
	end
	for _, tree in lot.trees do
		if isNear(tree, x, z, 3.4) then
			return false
		end
	end
	for _, epitaph in lot.epitaphs do
		if isNear(epitaphPlace(epitaph), x, z, 6) then
			return false
		end
	end
	return true
end

local function graves(parent: Instance, lot: Lot)
	local folder = Parts.folder(parent, "Graves")
	local rng = Rng.new(lot.seed)
	for z = NEAR + GRAVES_INSET, endOf(lot) - GRAVES_INSET, ROW_SPACING do
		for x = NEAR + GRAVES_INSET, FAR - GRAVES_INSET, COLUMN_SPACING do
			local chance = if math.min(x, z) < STREETSIDE then CHANCE_STREETSIDE else CHANCE_INSIDE
			local placeX, placeZ = x + rng:spread(PLACE_JITTER), z + rng:spread(PLACE_JITTER)
			if rng:chance(chance) and isFree(lot, placeX, placeZ) then
				Headstones.random(folder, CFrame.new(onGround(lot, placeX, placeZ)) * TOWARDS_SOUTH, rng)
			end
		end
	end

	if lot.name == OPEN_GRAVE.lot then
		local foot = CFrame.new(onGround(lot, OPEN_GRAVE.x, OPEN_GRAVE.z)) * TOWARDS_SOUTH
		Monuments.openGrave(folder, foot, OPEN_GRAVE.text)
	end

	for _, epitaph in lot.epitaphs do
		local place = epitaphPlace(epitaph)
		local foot = onGround(lot, place.x, place.z)
		local street = if epitaph.street == "Main"
			then Vector3.new(0, foot.Y, foot.Z)
			else Vector3.new(foot.X, foot.Y, 0)
		Headstones.epitaph(folder, CFrame.lookAt(foot, street), epitaph.text)
	end
end

local function trees(parent: Instance, lot: Lot)
	local folder = Parts.folder(parent, "Trees")
	local rng = Rng.new(lot.seed + 1)
	for _, tree in lot.trees do
		Trees(folder, CFrame.new(onGround(lot, tree.x, tree.z)), tree.trunk, rng)
	end
end

return function(map: Instance)
	local folder = Parts.folder(map, "Lots")
	for _, lot in LOTS do
		local lotFolder = Parts.folder(folder, lot.name)
		paths(lotFolder, lot)
		fences(lotFolder, lot)
		graves(lotFolder, lot)
		trees(lotFolder, lot)
		local centre = onGround(lot, PATH_LINE, PATH_LINE)
		lot.monument(lotFolder, CFrame.lookAt(centre, Vector3.new(0, centre.Y, centre.Z)))
		for _, place in lot.mist do
			Mist(lotFolder, onGround(lot, place.x, place.z), 46, 40)
		end
	end
end
