--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Catalog.Items)

local Tees = Items.Tees

export type TeeAdvert = {
	tee: number,
	-- Up to three lines, broken by hand to fill the poster's column.
	headline: string,
	-- What the tee stands out against; the headline goes on the opposite colour.
	backdrop: "White" | "Black",
}

return table.freeze({
	JoinLine = "there's always room for one more.",

	Tees = table.freeze({
		{ tee = Tees.fih, headline = "why does\nit have\nshoes.", backdrop = "White" },
		{ tee = Tees.kitty, headline = "wasn't\nme.", backdrop = "White" },
		{ tee = Tees.lockIn, headline = "five\nmore\nminutes.", backdrop = "White" },
		{ tee = Tees.depression, headline = "you can\nafford\nthis one.", backdrop = "Black" },
		{ tee = Tees.motion, headline = "he's at\nthe door\nagain.", backdrop = "White" },
		{ tee = Tees.sigma, headline = "stand\nback.", backdrop = "White" },
	}) :: { TeeAdvert },
})
