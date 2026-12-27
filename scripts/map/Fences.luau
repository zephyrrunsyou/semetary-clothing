--!strict
-- Low wrought-iron fences between the pavements and the graves.
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local HEIGHT = 2.7
local POST_SPACING = 9
local PLAIN_POST_SPACING = 14
local PICKET_SPACING = 1.65
local PICKET_HEIGHT = 2.6
local RAIL_HEIGHTS = { 0.55, 2.1 }

local Fences = {}

-- A run of fence. `picketed` runs stand along the mannequins; the plain ones are only seen from afar.
function Fences.run(parent: Instance, from: Vector3, to: Vector3, picketed: boolean)
	local model = Parts.model(parent, "Fence")
	local length = (to - from).Magnitude
	local ground = Vector3.new(0, Layout.LotHeight, 0)
	local frame = CFrame.lookAt(from + ground, to + ground)

	for _, height in RAIL_HEIGHTS do
		Parts.detail(
			model,
			"Rail",
			Palette.Iron,
			Vector3.new(0.14, 0.18, length),
			frame * CFrame.new(0, height, -length / 2)
		)
	end

	local bays = math.max(1, math.round(length / (if picketed then POST_SPACING else PLAIN_POST_SPACING)))
	for index = 0, bays do
		Parts.detail(
			model,
			"Post",
			Palette.Iron,
			Vector3.new(0.34, HEIGHT + 0.4, 0.34),
			frame * CFrame.new(0, (HEIGHT + 0.4) / 2, -index / bays * length)
		)
	end

	if picketed then
		local pickets = math.round(length / PICKET_SPACING)
		for index = 1, pickets - 1 do
			Parts.detail(
				model,
				"Picket",
				Palette.Iron,
				Vector3.new(0.15, PICKET_HEIGHT, 0.15),
				frame * CFrame.new(0, PICKET_HEIGHT / 2, -index / pickets * length) * CFrame.Angles(0, math.pi / 4, 0)
			)
		end
	end

	local collider = Parts.solid(
		model,
		"Collider",
		Palette.Hidden,
		Vector3.new(0.4, HEIGHT, length),
		frame * CFrame.new(0, HEIGHT / 2, -length / 2)
	)
	collider.CanQuery = false
	collider.CastShadow = false
end

-- A stone post beside an opening.
function Fences.gatePost(parent: Instance, position: Vector3)
	local foot = CFrame.new(position)
	Parts.solid(parent, "GatePost", Palette.GreyStone, Vector3.new(1.5, 4, 1.5), foot * CFrame.new(0, 2, 0))
	Parts.detail(parent, "GatePostCap", Palette.PaleStone, Vector3.new(2, 0.4, 2), foot * CFrame.new(0, 4.2, 0))
end

return Fences
