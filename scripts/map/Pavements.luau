--!strict
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Palette = require("./Palette")
local Parts = require("./Parts")

local Vector3 = roblox.Vector3

local HALF, INNER, OUTER = Layout.StreetHalfWidth, Layout.RingInner, Layout.RingOuter
local WIDTH = Layout.PavementWidth
local BOTTOM = -Layout.GroundDepth

type Layer = { name: string, look: Parts.Look, from: number, to: number, height: number }

-- From the kerb inwards: light paving 8 wide, then a concrete band 5 wide between dark seams.
local LAYERS: { Layer } = {
	{ name = "Kerb", look = Palette.Kerb, from = 0, to = 0.7, height = Layout.PavementHeight + 0.04 },
	{ name = "Paving", look = Palette.Paving, from = 0.7, to = 8, height = Layout.PavementHeight },
	{ name = "Seam", look = Palette.Seam, from = 8, to = 8.35, height = Layout.PavementHeight - 0.06 },
	{ name = "Band", look = Palette.Band, from = 8.35, to = 12.6, height = Layout.PavementHeight },
	{ name = "Seam", look = Palette.Seam, from = 12.6, to = WIDTH, height = Layout.PavementHeight - 0.06 },
}

-- A strip between two corners seen from above; its pavers run across the strip.
local function strip(parent: Instance, layer: Layer, x1: number, z1: number, x2: number, z2: number)
	local span = if math.abs(x2 - x1) > math.abs(z2 - z1) then Parts.turnedSpan else Parts.span
	Parts.solid(parent, layer.name, layer.look, span(Vector3.new(x1, BOTTOM, z1), Vector3.new(x2, layer.height, z2)))
end

local function lot(parent: Instance, side: number, z1: number, z2: number)
	Parts.solid(
		parent,
		"LotGround",
		Palette.LotGround,
		Parts.span(
			Vector3.new(side * (HALF + WIDTH), BOTTOM, z1),
			Vector3.new(side * (INNER - WIDTH), Layout.LotHeight, z2)
		)
	)
end

local function northBlock(parent: Instance, name: string, side: number)
	local folder = Parts.folder(parent, name)
	for _, layer in LAYERS do
		local near, nearEnd = HALF + layer.from, HALF + layer.to
		local far, farEnd = INNER - layer.from, INNER - layer.to
		strip(folder, layer, side * near, -near, side * far, -nearEnd)
		strip(folder, layer, side * near, -far, side * far, -farEnd)
		strip(folder, layer, side * near, -nearEnd, side * nearEnd, -farEnd)
		strip(folder, layer, side * far, -nearEnd, side * farEnd, -farEnd)
	end
	lot(folder, side, -(HALF + WIDTH), -(INNER - WIDTH))
end

local function southBlock(parent: Instance, name: string, side: number)
	local folder = Parts.folder(parent, name)
	for _, layer in LAYERS do
		local near, nearEnd = HALF + layer.from, HALF + layer.to
		local far, farEnd = INNER - layer.from, INNER - layer.to
		strip(folder, layer, side * near, near, side * far, nearEnd)
		strip(folder, layer, side * near, nearEnd, side * nearEnd, Layout.PlazaFront)
		strip(folder, layer, side * far, nearEnd, side * farEnd, Layout.SouthEdge)
	end
	lot(folder, side, HALF + WIDTH, Layout.SouthEdge)
end

local function outerSidewalk(parent: Instance)
	local folder = Parts.folder(parent, "OuterSidewalk")
	for _, layer in LAYERS do
		local near, far = OUTER + layer.from, OUTER + layer.to
		strip(folder, layer, -far, -near, far, -far)
		strip(folder, layer, -near, -near, -far, Layout.SouthEdge)
		strip(folder, layer, near, -near, far, Layout.SouthEdge)
	end
end

local function behindThePlaza(parent: Instance)
	Parts.solid(
		parent,
		"BehindThePlaza",
		Palette.Band,
		Parts.span(
			Vector3.new(-Layout.PlazaHalfWidth, BOTTOM, Layout.PlazaBack),
			Vector3.new(Layout.PlazaHalfWidth, Layout.LotHeight, Layout.SouthEdge)
		)
	)
end

return function(map: Instance)
	local folder = Parts.persistent(map, "Pavements")
	northBlock(folder, "NorthWestBlock", -1)
	northBlock(folder, "NorthEastBlock", 1)
	southBlock(folder, "SouthWestBlock", -1)
	southBlock(folder, "SouthEastBlock", 1)
	outerSidewalk(folder)
	behindThePlaza(folder)
end
