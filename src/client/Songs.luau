--!strict
export type Song = {
	name: string,
	assetId: number,
	volume: number,
}

-- The recordings differ by up to 17 dB. Each volume brings its song to about -24 LUFS, the rain to -28.
local Songs: { Song } = {
	{ name = "rain", assetId = 123621563998199, volume = 1.2 },
	{ name = "graveyard mist", assetId = 128280995092212, volume = 0.28 },
	{ name = "sad ghosts", assetId = 108253105125581, volume = 0.68 },
	{ name = "elevator bob", assetId = 1841998974, volume = 0.46 },
	{ name = "4am convenience store", assetId = 125713653242027, volume = 0.44 },
	{ name = "graveyard waltz", assetId = 1841601281, volume = 0.36 },
	{ name = "sad birthday", assetId = 131086949826075, volume = 0.68 },
	{ name = "cathedral", assetId = 91938431576046, volume = 1 },
}

return table.freeze(Songs)
