--!strict
-- The rows of pedestals: one along each side of every street arm.
local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3

local LENGTH = 11
local SPACING = 9
local CENTRE_LINE_DISTANCE = 22
local PLAZA_END = 124
local CROSSING_END = 34

export type Row = {
	name: "A" | "B" | "C" | "D",
	side: "Light" | "Dark",
	first: Vector3,
	step: Vector3,
	facing: Vector3,
}

local function rowsOn(side: "Light" | "Dark"): { Row }
	local out = if side == "Light" then -1 else 1
	local towardsMainStreet = Vector3.new(-out, 0, 0)
	return {
		{
			name = "A",
			side = side,
			first = Vector3.new(out * CENTRE_LINE_DISTANCE, 0, PLAZA_END),
			step = Vector3.new(0, 0, -SPACING),
			facing = towardsMainStreet,
		},
		{
			name = "B",
			side = side,
			first = Vector3.new(out * CROSSING_END, 0, CENTRE_LINE_DISTANCE),
			step = Vector3.new(out * SPACING, 0, 0),
			facing = Vector3.new(0, 0, -1),
		},
		{
			name = "C",
			side = side,
			first = Vector3.new(out * CROSSING_END, 0, -CENTRE_LINE_DISTANCE),
			step = Vector3.new(out * SPACING, 0, 0),
			facing = Vector3.new(0, 0, 1),
		},
		{
			name = "D",
			side = side,
			first = Vector3.new(out * CENTRE_LINE_DISTANCE, 0, -CROSSING_END),
			step = Vector3.new(0, 0, -SPACING),
			facing = towardsMainStreet,
		},
	}
end

local Rows = {
	LENGTH = LENGTH,
	all = {} :: { Row },
}

for _, side in { "Light", "Dark" } :: { "Light" | "Dark" } do
	for _, row in rowsOn(side) do
		table.insert(Rows.all, row)
	end
end

-- The place of a pedestal, or with a half `index` the gap between two, moved `back` from the street.
function Rows.place(row: Row, index: number, back: number?): Vector3
	return row.first + row.step * (index - 1) - row.facing * (back or 0)
end

return Rows
