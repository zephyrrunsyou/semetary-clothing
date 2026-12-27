--!strict
local roblox = require("@lune/roblox")

local Layout = require("./Layout")
local Palette = require("./Palette")
local Parts = require("./Parts")
local Rows = require("./Rows")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local TAG = "Pedestal"
local SLAB_HEIGHT = 0.35
local BASE_WIDTH = 4.4
local TOP_WIDTH = 3.8

-- Row A fills first, from the plaza to the crossing. The others follow outwards from the crossing, taking turns.
local PLACE_AMONG_TURNS: { [string]: number } = { B = 1, C = 2, D = 3 }
local ROWS_TAKING_TURNS = 3

local function orderOf(row: Rows.Row, index: number): number
	if row.name == "A" then
		return index
	end
	return Rows.LENGTH + (index - 1) * ROWS_TAKING_TURNS + PLACE_AMONG_TURNS[row.name]
end

local function pedestal(parent: Instance, row: Rows.Row, index: number)
	local ground = Rows.place(row, index) + Vector3.new(0, Layout.PavementHeight, 0)
	local frame = CFrame.lookAt(ground, ground + row.facing)
	local top = Parts.solid(
		parent,
		TAG,
		Palette.White,
		Vector3.new(TOP_WIDTH, SLAB_HEIGHT, TOP_WIDTH),
		frame * CFrame.new(0, SLAB_HEIGHT * 1.5, 0)
	)
	top:SetAttribute("Side", row.side)
	top:SetAttribute("Order", orderOf(row, index))
	top:AddTag(TAG)
	-- Inside the pedestal, because the server removes the pedestals no outfit needs.
	Parts.solid(
		top,
		"Base",
		Palette.White,
		Vector3.new(BASE_WIDTH, SLAB_HEIGHT, BASE_WIDTH),
		frame * CFrame.new(0, SLAB_HEIGHT / 2, 0)
	)
end

return function(map: Instance)
	local folder = Parts.folder(map, "Pedestals")
	for _, row in Rows.all do
		local rowFolder = Parts.folder(folder, `{row.side}{row.name}`)
		for index = 1, Rows.LENGTH do
			pedestal(rowFolder, row, index)
		end
	end
end
