--!strict
local roblox = require("@lune/roblox")

local Parts = require("./Parts")

local Color3, Enum = roblox.Color3, roblox.Enum
local Material = Enum.Material

local function look(
	material: Enum.Material,
	red: number,
	green: number,
	blue: number,
	transparency: number?
): Parts.Look
	return { Color = Color3.fromRGB(red, green, blue), Material = material, Transparency = transparency or 0 }
end

return table.freeze({
	Road = look(Material.RoofShingles, 46, 46, 49),
	Paving = look(Material.RoofShingles, 186, 186, 190),
	Kerb = look(Material.SmoothPlastic, 232, 232, 238),
	Band = look(Material.Concrete, 120, 120, 126),
	Seam = look(Material.SmoothPlastic, 34, 34, 37),
	LotGround = look(Material.Grass, 160, 160, 170),
	GraveEarth = look(Material.Ground, 164, 162, 160),
	Pit = look(Material.SmoothPlastic, 4, 4, 5),
	Path = look(Material.RoofShingles, 166, 166, 173),
	Horizon = look(Material.SmoothPlastic, 12, 12, 13),

	White = look(Material.SmoothPlastic, 240, 240, 242),
	Post = look(Material.SmoothPlastic, 218, 218, 226),
	Glow = look(Material.Neon, 255, 255, 255),
	SoftGlow = look(Material.Neon, 190, 190, 196),

	PlazaFloor = look(Material.Pavement, 124, 124, 125),
	PlazaWall = look(Material.Concrete, 96, 96, 98),
	PlazaCap = look(Material.Concrete, 156, 156, 166),

	Iron = look(Material.Metal, 56, 56, 60),
	Frame = look(Material.SmoothPlastic, 118, 118, 124),
	Screen = look(Material.SmoothPlastic, 14, 14, 16),

	PaleStone = look(Material.Concrete, 196, 196, 199),
	GreyStone = look(Material.Slate, 148, 148, 151),
	WornStone = look(Material.Concrete, 136, 136, 139),
	DarkStone = look(Material.Slate, 88, 88, 91),
	Masonry = look(Material.Brick, 70, 70, 75),
	Slates = look(Material.RoofShingles, 38, 38, 42),
	DeadWood = look(Material.Wood, 66, 65, 67),

	Hidden = look(Material.SmoothPlastic, 255, 255, 255, 1),
})
