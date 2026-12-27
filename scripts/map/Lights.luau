--!strict
local roblox = require("@lune/roblox")

local Color3, Enum, Instance = roblox.Color3, roblox.Enum, roblox.Instance

-- Close to white, so clothes keep their own colours.
local COLOR = Color3.fromRGB(247, 247, 255)

local Lights = {}

local function add(class: string, part: Part, brightness: number, range: number): any
	local light: any = Instance.new(class)
	light.Color = COLOR
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = part
	return light
end

function Lights.point(part: Part, brightness: number, range: number)
	add("PointLight", part, brightness, range)
end

-- Shines out of the part's front.
function Lights.spot(part: Part, brightness: number, range: number, angle: number)
	local light = add("SpotLight", part, brightness, range)
	light.Face = Enum.NormalId.Front
	light.Angle = angle
end

-- Glows across the whole front of the part.
function Lights.surface(part: Part, brightness: number, range: number, angle: number)
	local light = add("SurfaceLight", part, brightness, range)
	light.Face = Enum.NormalId.Front
	light.Angle = angle
end

return Lights
