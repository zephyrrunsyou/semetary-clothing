--!strict
-- Shared measurements in studs. Y = 0 is the street surface and -Z leads from the plaza to the chapel.
return table.freeze({
	StreetHalfWidth = 18,
	PavementWidth = 13,
	PavementHeight = 0.5,
	LotHeight = 0.4,
	-- Deep enough to lift out a character that dropped into the ground before the ground had streamed in.
	GroundDepth = 8,

	RingInner = 144,
	RingOuter = 180,
	SouthEdge = 205,

	PlazaHalfWidth = 32,
	PlazaFront = 131,
	PlazaBack = 195,
	PlazaFloor = -3,
	PlazaOpeningHalfWidth = 26,

	GateZ = 129,
	ChapelFront = -208,
	ForecourtHalfWidth = 24,

	Sides = { { name = "West", out = -1 }, { name = "East", out = 1 } },
})
