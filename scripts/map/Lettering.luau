--!strict
local roblox = require("@lune/roblox")

local Color3, Enum, Font, Instance, UDim2 = roblox.Color3, roblox.Enum, roblox.Font, roblox.Instance, roblox.UDim2

local GOTHIC = "rbxasset://fonts/families/GrenzeGotisch.json"

-- Roblox draws text at 100 pixels at most, so bigger letters are laid out small and scaled up.
local TEXT_PIXELS = 100

export type Style = {
	color: Color3,
	-- Height of a line in studs.
	size: number,
	pixelsPerStud: number,
	-- 0 glows by itself, 1 takes its light from the scene.
	lightInfluence: number,
	-- Above the threshold of the bloom in the project file, letters get a halo.
	brightness: number,
}

local Lettering = {}

Lettering.GLOWING = {
	color = Color3.fromRGB(255, 255, 255),
	size = 10.2,
	pixelsPerStud = 50,
	lightInfluence = 0,
	brightness = 3,
}

Lettering.ENGRAVED = {
	color = Color3.fromRGB(22, 22, 26),
	size = 0.95,
	pixelsPerStud = 60,
	lightInfluence = 1,
	brightness = 1,
}

Lettering.PAINTED = {
	color = Color3.fromRGB(236, 236, 240),
	size = 1.3,
	pixelsPerStud = 60,
	lightInfluence = 0,
	brightness = 1,
}

function Lettering.write(part: Part, face: Enum.NormalId, text: string, style: Style)
	local gui = Instance.new("SurfaceGui")
	gui.Name = `{face.Name}Text`
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = style.pixelsPerStud
	gui.LightInfluence = style.lightInfluence
	gui.Brightness = style.brightness
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = Font.new(GOTHIC, Enum.FontWeight.Bold)
	label.Text = text
	label.TextColor3 = style.color
	label.TextSize = TEXT_PIXELS
	label.TextWrapped = false
	label.Parent = gui

	local scale = style.size * style.pixelsPerStud / TEXT_PIXELS
	label.Size = UDim2.fromScale(1 / scale, 1 / scale)
	local uiScale = Instance.new("UIScale")
	uiScale.Scale = scale
	uiScale.Parent = label
end

return Lettering
