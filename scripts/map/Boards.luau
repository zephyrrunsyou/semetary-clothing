--!strict
-- The big screens. Client code finds them by tag and draws what they show.
local roblox = require("@lune/roblox")

local Lights = require("./Lights")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local SCREEN_DEPTH = 0.6
local FRAME_WIDTH = 0.4
local FRAME_DEPTH = 1
local POST_WIDTH = 0.9
local LIGHT_TILT = math.rad(-22)

local BOARD_SIZE = Vector3.new(28, 16, SCREEN_DEPTH)
local BOARD_Z = 200
local BOARD_BOTTOM = 3

local ADVERT_TAG = "Advert"
local ADVERT_SIZE = Vector3.new(24, 13.5, SCREEN_DEPTH)

type Advert = { name: string, kind: "Join" | "Tees", position: Vector3, facing: Vector3 }

local PLAZA_CENTRE = Vector3.new(0, 0, 163)

local ADVERTS: { Advert } = {
	{ name = "PlazaWest", kind = "Join", position = Vector3.new(-45, 4.5, 141), facing = PLAZA_CENTRE },
	{ name = "PlazaEast", kind = "Tees", position = Vector3.new(45, 4.5, 141), facing = PLAZA_CENTRE },
	{ name = "CrossingWest", kind = "Tees", position = Vector3.new(-46, 8, -46), facing = Vector3.zero },
	{ name = "CrossingEast", kind = "Join", position = Vector3.new(46, 8, -46), facing = Vector3.zero },
	{ name = "RingWest", kind = "Tees", position = Vector3.new(-199, 7, 0), facing = Vector3.zero },
	{ name = "RingEast", kind = "Tees", position = Vector3.new(199, 7, 0), facing = Vector3.zero },
}

-- `screen` is the centre of the picture, which looks out of its front.
local function board(parent: Instance, name: string, size: Vector3, screen: CFrame): Part
	local model = Parts.model(parent, name)
	local part = Parts.solid(model, name, Palette.Screen, size, screen)

	local function bar(barSize: Vector3, x: number, y: number)
		Parts.detail(model, "Frame", Palette.Frame, barSize, screen * CFrame.new(x, y, 0))
	end
	local frameX, frameY = (size.X + FRAME_WIDTH) / 2, (size.Y + FRAME_WIDTH) / 2
	bar(Vector3.new(size.X + FRAME_WIDTH * 2, FRAME_WIDTH, FRAME_DEPTH), 0, frameY)
	bar(Vector3.new(size.X + FRAME_WIDTH * 2, FRAME_WIDTH, FRAME_DEPTH), 0, -frameY)
	bar(Vector3.new(FRAME_WIDTH, size.Y, FRAME_DEPTH), -frameX, 0)
	bar(Vector3.new(FRAME_WIDTH, size.Y, FRAME_DEPTH), frameX, 0)

	local underFrame = screen * CFrame.new(0, -frameY - FRAME_WIDTH / 2 - 0.07, -FRAME_DEPTH / 2)
	Parts.detail(model, "Glow", Palette.Glow, Vector3.new(size.X, 0.14, 0.14), underFrame)
	local source = Parts.detail(
		model,
		"Light",
		Palette.Hidden,
		Vector3.new(1, 0.2, 0.2),
		underFrame * CFrame.Angles(LIGHT_TILT, 0, 0)
	)
	Lights.spot(source, 1.2, 50, 130)

	local height = screen.Position.Y + size.Y / 2
	for _, x in { -size.X * 0.32, size.X * 0.32 } do
		Parts.solid(
			model,
			"Post",
			Palette.Iron,
			Vector3.new(POST_WIDTH, height, POST_WIDTH),
			screen * CFrame.new(x, size.Y / 2 - height / 2, (SCREEN_DEPTH + POST_WIDTH) / 2)
		)
	end
	return part
end

local function advert(parent: Instance, order: number, place: Advert)
	local bottom = place.position
	local flatTarget = Vector3.new(place.facing.X, bottom.Y, place.facing.Z)
	local screen = CFrame.lookAt(bottom, flatTarget) * CFrame.new(0, ADVERT_SIZE.Y / 2, 0)
	local part = board(parent, place.name, ADVERT_SIZE, screen)
	part:SetAttribute("Kind", place.kind)
	part:SetAttribute("Order", order)
	part:AddTag(ADVERT_TAG)
end

local function liveBoard(parent: Instance, name: string, x: number)
	local screen = CFrame.new(x, BOARD_BOTTOM + BOARD_SIZE.Y / 2, BOARD_Z)
	board(parent, name, BOARD_SIZE, screen):AddTag(name)
end

return function(map: Instance)
	local boards = Parts.folder(map, "Boards")
	liveBoard(boards, "SpendBoard", -17)
	liveBoard(boards, "PurchaseBoard", 17)

	local adverts = Parts.folder(map, "Adverts")
	for order, place in ADVERTS do
		advert(adverts, order, place)
	end
end
