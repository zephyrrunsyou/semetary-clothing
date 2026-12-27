--!strict
-- The cemetery gate over the main street, at the plaza end.
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Lettering = require("./Lettering")
local Lights = require("./Lights")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Enum, Vector3 = roblox.CFrame, roblox.Enum, roblox.Vector3

local WORDMARK = "semetary."
local WORDMARK_SIZE = Vector3.new(38, 14, 0.2)
local WORDMARK_Y = 18.6

local PILLAR_X = 29
local SHAFT_WIDTH = 3.7
local SHAFT_BOTTOM = 2.7
local COURSE_COUNT = 7
local COURSE_HEIGHT = 1.84
local COURSE_GAP = 0.2

local ARCH_HALF_SPAN = PILLAR_X - SHAFT_WIDTH / 2
local ARCH_SEGMENTS = 18
local ARCH_GAP = 1.1
local BEAM_Y = 14
local ARCH_FOOT_Y = 14.7
local ARCH_RISE = 7.6

local PICKET_COLUMNS = { 17.6, 19.4, 21.2, 23, 24.8 }
local SPIKE_COUNT = 13

local ROW_LIGHT_X = 26.8
local ROW_LIGHT_Y = 12.8
local FIRST_PEDESTALS = Vector3.new(22, 4, 112)

-- The inner arch line; the outer one runs ARCH_GAP above it.
local function archY(x: number): number
	local ratio = x / ARCH_HALF_SPAN
	return ARCH_FOOT_Y + ARCH_RISE * (1 - ratio * ratio)
end

local function pillar(parent: Instance, name: string, x: number)
	local model = Parts.model(parent, name)
	local foot = CFrame.new(x, 0, Layout.GateZ)

	local function slab(partName: string, look: Parts.Look, width: number, bottom: number, height: number)
		return Parts.solid(
			model,
			partName,
			look,
			Vector3.new(width, height, width),
			foot * CFrame.new(0, bottom + height / 2, 0)
		)
	end

	slab("Plinth", Palette.DarkStone, 5, 0, 2.3)
	slab("PlinthCap", Palette.PaleStone, 4.4, 2.3, SHAFT_BOTTOM - 2.3)
	local shaftHeight = COURSE_COUNT * (COURSE_HEIGHT + COURSE_GAP)
	slab("Core", Palette.Seam, SHAFT_WIDTH - 0.4, SHAFT_BOTTOM, shaftHeight)
	for course = 0, COURSE_COUNT - 1 do
		local bottom = SHAFT_BOTTOM + course * (COURSE_HEIGHT + COURSE_GAP) + COURSE_GAP / 2
		slab("Course", Palette.GreyStone, SHAFT_WIDTH, bottom, COURSE_HEIGHT)
	end
	local top = SHAFT_BOTTOM + shaftHeight
	slab("Cornice", Palette.PaleStone, 4.3, top, 0.5)
	slab("Coping", Palette.PaleStone, 4.9, top + 0.5, 0.5)

	local lanternY = top + 1
	slab("LanternFoot", Palette.Iron, 2.2, lanternY, 0.3)
	local flame = slab("LanternGlow", Palette.Glow, 1.2, lanternY + 0.3, 1.9)
	Lights.point(flame, 1.4, 34)
	for _, cornerX in { -0.8, 0.8 } do
		for _, cornerZ in { -0.8, 0.8 } do
			Parts.detail(
				model,
				"LanternBar",
				Palette.Iron,
				Vector3.new(0.16, 1.9, 0.16),
				foot * CFrame.new(cornerX, lanternY + 1.25, cornerZ)
			)
		end
	end
	slab("LanternRoof", Palette.Iron, 2.3, lanternY + 2.2, 0.25)
	slab("LanternPeak", Palette.Iron, 1.3, lanternY + 2.45, 0.5)
	slab("LanternKnob", Palette.Iron, 0.5, lanternY + 2.95, 0.6)
end

local function arch(parent: Instance)
	local model = Parts.model(parent, "Arch")

	local function at(x: number, y: number): Vector3
		return Vector3.new(x, y, Layout.GateZ)
	end

	local function rail(from: Vector3, to: Vector3, thickness: number)
		Parts.detail(model, "Rail", Palette.Iron, Parts.beam(from, to, thickness))
	end

	rail(at(-ARCH_HALF_SPAN, BEAM_Y), at(ARCH_HALF_SPAN, BEAM_Y), 0.5)
	rail(at(-ARCH_HALF_SPAN, BEAM_Y + 0.8), at(ARCH_HALF_SPAN, BEAM_Y + 0.8), 0.24)
	for index = 1, ARCH_SEGMENTS do
		local x1 = ARCH_HALF_SPAN * (2 * (index - 1) / ARCH_SEGMENTS - 1)
		local x2 = ARCH_HALF_SPAN * (2 * index / ARCH_SEGMENTS - 1)
		rail(at(x1, archY(x1)), at(x2, archY(x2)), 0.36)
		local underRail = Vector3.new(0, -0.24, 0)
		Parts.detail(
			model,
			"GlowLine",
			Palette.Glow,
			Parts.beam(at(x1, archY(x1)) + underRail, at(x2, archY(x2)) + underRail, 0.16)
		)
		rail(at(x1, archY(x1) + ARCH_GAP), at(x2, archY(x2) + ARCH_GAP), 0.5)
		rail(at(x2, archY(x2)), at(x2, archY(x2) + ARCH_GAP), 0.2)
	end
	for _, column in PICKET_COLUMNS do
		for _, x in { -column, column } do
			rail(at(x, BEAM_Y), at(x, archY(x)), 0.22)
		end
	end
	for index = 1, SPIKE_COUNT do
		local x = ARCH_HALF_SPAN * 0.92 * (2 * (index - 1) / (SPIKE_COUNT - 1) - 1)
		local y = archY(x) + ARCH_GAP
		rail(at(x, y), at(x, y + 1), 0.18)
		Parts.detail(
			model,
			"SpikeTip",
			Palette.Iron,
			Vector3.new(0.42, 0.42, 0.42),
			CFrame.new(at(x, y + 1)) * CFrame.Angles(0, 0, math.pi / 4)
		)
	end
end

local function wordmark(parent: Instance)
	local part =
		Parts.detail(parent, "Wordmark", Palette.Hidden, WORDMARK_SIZE, CFrame.new(0, WORDMARK_Y, Layout.GateZ))
	Lettering.write(part, Enum.NormalId.Front, WORDMARK, Lettering.GLOWING)
	Lettering.write(part, Enum.NormalId.Back, WORDMARK, Lettering.GLOWING)
end

-- Each pillar lights the fronts of the first mannequins across the street, which stand outside the reach of the lamps.
local function rowLights(parent: Instance)
	for _, side in Layout.Sides do
		local from = Vector3.new(side.out * ROW_LIGHT_X, ROW_LIGHT_Y, Layout.GateZ - 2)
		local target = Vector3.new(-side.out * FIRST_PEDESTALS.X, FIRST_PEDESTALS.Y, FIRST_PEDESTALS.Z)
		local source =
			Parts.detail(parent, "RowLight", Palette.Iron, Vector3.new(0.8, 0.8, 1.2), CFrame.lookAt(from, target))
		Lights.spot(source, 1.6, 60, 70)
	end
end

return function(map: Instance)
	local folder = Parts.persistent(map, "Gate")
	pillar(folder, "WestPillar", -PILLAR_X)
	pillar(folder, "EastPillar", PILLAR_X)
	arch(folder)
	wordmark(folder)
	rowLights(folder)
end
