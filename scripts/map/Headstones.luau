--!strict
-- Every stone stands on `foot`, a CFrame on the ground that looks the way the stone faces.
local roblox = require("@lune/roblox")

local Lettering = require("./Lettering")
local Palette = require("./Palette")
local Parts = require("./Parts")
local Rng = require("./Rng")

local CFrame, Enum, Vector3 = roblox.CFrame, roblox.Enum, roblox.Vector3

local PLINTH_HEIGHT = 0.5
local MAX_LEAN = math.rad(4)
local MAX_TURN = math.rad(7)
local MOUND_CHANCE = 0.3
local PLINTH_CHANCE = 0.5
local CANDLES = { { x = 3.2, z = -1.2, height = 0.95 }, { x = 3.8, z = -0.7, height = 0.55 } }

type Builder = (model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng) -> ()

local Headstones = {}

local function plinth(model: Model, foot: CFrame, width: number, depth: number)
	Parts.detail(
		model,
		"Plinth",
		Palette.DarkStone,
		Vector3.new(width, PLINTH_HEIGHT, depth),
		foot * CFrame.new(0, PLINTH_HEIGHT / 2, 0)
	)
end

local function slab(model: Model, foot: CFrame, look: Parts.Look, size: Vector3): Part
	local body = Parts.detail(model, "Stone", look, size, foot * CFrame.new(0, PLINTH_HEIGHT + size.Y / 2, 0))
	body.CanCollide = true
	return body
end

local function roundTop(model: Model, foot: CFrame, look: Parts.Look, size: Vector3)
	Parts.detail(
		model,
		"Stone",
		look,
		Vector3.new(size.Z, size.X, size.X),
		foot * CFrame.new(0, PLINTH_HEIGHT + size.Y, 0) * Parts.FACING,
		"Cylinder"
	)
end

local function rounded(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	local size = Vector3.new(rng:between(2, 2.9), rng:between(1.7, 2.8), rng:between(0.5, 0.75))
	if rng:chance(PLINTH_CHANCE) then
		plinth(model, foot, size.X + 0.8, size.Z + 0.8)
	else
		foot *= CFrame.new(0, -PLINTH_HEIGHT, 0)
	end
	slab(model, foot, look, size)
	roundTop(model, foot, look, size)
end

local function pointed(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	local size = Vector3.new(rng:between(1.9, 2.6), rng:between(2.4, 3.3), rng:between(0.5, 0.75))
	plinth(model, foot, size.X + 0.8, size.Z + 0.8)
	slab(model, foot, look, size)
	local tipHeight = size.X * rng:between(0.5, 0.75)
	for _, side in { -1, 1 } do
		Parts.detail(
			model,
			"Stone",
			look,
			Vector3.new(size.Z, tipHeight, size.X / 2),
			foot
				* CFrame.new(side * size.X / 4, PLINTH_HEIGHT + size.Y + tipHeight / 2, 0)
				* CFrame.Angles(0, -side * math.pi / 2, 0),
			"Wedge"
		)
	end
end

local function tablet(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	local size = Vector3.new(rng:between(2, 3.4), rng:between(2.2, 3), rng:between(0.6, 0.9))
	slab(model, foot * CFrame.new(0, -PLINTH_HEIGHT, 0), look, size)
	Parts.detail(
		model,
		"Coping",
		Palette.DarkStone,
		Vector3.new(size.X + 0.4, 0.35, size.Z + 0.4),
		foot * CFrame.new(0, size.Y + 0.17, 0)
	)
end

local function cross(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	local height = rng:between(3.8, 5)
	local thickness = height * 0.14
	plinth(model, foot, height * 0.42, height * 0.3)
	slab(model, foot, look, Vector3.new(thickness, height, thickness))
	Parts.detail(
		model,
		"Arms",
		look,
		Vector3.new(height * 0.6, thickness, thickness),
		foot * CFrame.new(0, PLINTH_HEIGHT + height * 0.68, 0)
	)
end

local function ringedCross(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	cross(model, foot, look, rng)
	Parts.detail(
		model,
		"Ring",
		Palette.DarkStone,
		Vector3.new(0.35, 2, 2),
		foot * CFrame.new(0, PLINTH_HEIGHT + 3, 0) * Parts.FACING,
		"Cylinder"
	)
end

local function ledger(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	local length = rng:between(5.6, 6.8)
	local chest =
		Parts.detail(model, "Chest", Palette.DarkStone, Vector3.new(2.6, 1.1, length), foot * CFrame.new(0, 0.55, 0))
	chest.CanCollide = true
	Parts.detail(
		model,
		"Lid",
		look,
		Vector3.new(3.2, 0.35, length + 0.6),
		foot * CFrame.new(0, 1.27, 0) * CFrame.Angles(0, rng:spread(math.rad(5)), 0)
	)
end

local function broken(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	local size = Vector3.new(rng:between(2, 2.8), rng:between(1, 1.7), 0.7)
	slab(model, foot * CFrame.new(0, -PLINTH_HEIGHT, 0), look, size)
	Parts.detail(
		model,
		"Stone",
		look,
		Vector3.new(size.Z, 0.9, size.X),
		foot * CFrame.new(0, size.Y + 0.45, 0) * CFrame.Angles(0, math.pi / 2, 0),
		"Wedge"
	)
end

local function obelisk(model: Model, foot: CFrame, look: Parts.Look, rng: Rng.Rng)
	Headstones.obelisk(model, foot, look, rng:between(7, 10))
end

-- Repeated entries come up more often.
local STYLES: { Builder } = {
	rounded,
	rounded,
	rounded,
	rounded,
	pointed,
	pointed,
	tablet,
	tablet,
	cross,
	cross,
	ringedCross,
	ledger,
	broken,
	obelisk,
}

local LOOKS = { Palette.PaleStone, Palette.GreyStone, Palette.GreyStone, Palette.WornStone }

-- A square shaft with a pyramid on top; also used for the big monument.
function Headstones.obelisk(parent: Instance, foot: CFrame, look: Parts.Look, height: number)
	local width = height * 0.16
	local shaftBottom = height * 0.16
	local shaftHeight = height * 0.72
	Parts.detail(
		parent,
		"Base",
		Palette.DarkStone,
		Vector3.new(width * 2.2, height * 0.06, width * 2.2),
		foot * CFrame.new(0, height * 0.03, 0)
	)
	Parts.detail(
		parent,
		"Pedestal",
		look,
		Vector3.new(width * 1.5, height * 0.1, width * 1.5),
		foot * CFrame.new(0, height * 0.11, 0)
	)
	local shaft = Parts.detail(
		parent,
		"Shaft",
		look,
		Vector3.new(width, shaftHeight, width),
		foot * CFrame.new(0, shaftBottom + shaftHeight / 2, 0)
	)
	shaft.CanCollide = true
	for quarter = 0, 3 do
		Parts.detail(
			parent,
			"Tip",
			look,
			Vector3.new(width / 2, width * 0.9, width / 2),
			foot
				* CFrame.new(0, shaftBottom + shaftHeight, 0)
				* CFrame.Angles(0, quarter * math.pi / 2, 0)
				* CFrame.new(-width / 4, width * 0.45, width / 4),
			"CornerWedge"
		)
	end
end

function Headstones.random(parent: Instance, foot: CFrame, rng: Rng.Rng)
	local model = Parts.model(parent, "Headstone")
	local settled = foot * CFrame.Angles(rng:spread(MAX_LEAN), rng:spread(MAX_TURN), rng:spread(MAX_LEAN))
	rng:pick(STYLES)(model, settled, rng:pick(LOOKS), rng)
	if rng:chance(MOUND_CHANCE) then
		Parts.detail(
			model,
			"Mound",
			Palette.GraveEarth,
			Vector3.new(5.2, 2.4, 2.4),
			foot * CFrame.new(0, -0.85, -3.6) * Parts.FACING,
			"Cylinder"
		)
	end
end

-- A wide pale stone with a few words on it.
function Headstones.epitaph(parent: Instance, foot: CFrame, text: string)
	local model = Parts.model(parent, "Epitaph")
	local size = Vector3.new(4.6, 3.4, 0.8)
	plinth(model, foot, size.X + 1, size.Z + 1)
	slab(model, foot, Palette.PaleStone, size)
	roundTop(model, foot, Palette.PaleStone, size)
	local face = Parts.detail(
		model,
		"Inscription",
		Palette.Hidden,
		Vector3.new(size.X - 0.2, 3.6, 0.1),
		foot * CFrame.new(0, PLINTH_HEIGHT + size.Y - 0.15, -size.Z / 2)
	)
	Lettering.write(face, Enum.NormalId.Front, text, Lettering.ENGRAVED)

	for _, candle in CANDLES do
		local wick = foot * CFrame.new(candle.x, candle.height, candle.z)
		Parts.detail(
			model,
			"Candle",
			Palette.White,
			Vector3.new(candle.height, 0.34, 0.34),
			wick * CFrame.new(0, -candle.height / 2, 0) * Parts.UPRIGHT,
			"Cylinder"
		)
		Parts.detail(model, "Flame", Palette.Glow, Vector3.new(0.26, 0.26, 0.26), wick * CFrame.new(0, 0.16, 0), "Ball")
	end
end

return Headstones
