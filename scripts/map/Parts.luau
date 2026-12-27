--!strict
local roblox = require("@lune/roblox")

local CFrame, Enum, Instance, Vector3 = roblox.CFrame, roblox.Enum, roblox.Instance, roblox.Vector3

export type Look = { Color: Color3, Material: Enum.Material, Transparency: number }
export type Shape = "Cylinder" | "Ball" | "Wedge" | "CornerWedge"

local PART_TYPES: { [Shape]: Enum.PartType } = {
	Cylinder = Enum.PartType.Cylinder,
	Ball = Enum.PartType.Ball,
	Wedge = Enum.PartType.Wedge,
	CornerWedge = Enum.PartType.CornerWedge,
}

-- In cubic studs. Nobody sees the shadow of anything smaller, and it costs as much as a big one.
local SMALLEST_SHADOW_CASTER = 4

local Parts = {}

-- A cylinder's axis is its X. This turns it upright: size it as (height, diameter, diameter).
Parts.UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
-- Turns a cylinder's axis to Z: size it as (depth, diameter, diameter).
Parts.FACING = CFrame.Angles(0, math.pi / 2, 0)

local function group(class: string, parent: Instance, name: string): any
	local instance = Instance.new(class)
	instance.Name = name
	instance.Parent = parent
	return instance
end

function Parts.folder(parent: Instance, name: string): Folder
	return group("Folder", parent, name)
end

function Parts.model(parent: Instance, name: string): Model
	return group("Model", parent, name)
end

-- Streaming loads these models first and keeps them: the ground, so nobody falls through it, and the landmarks,
-- so the view from the plaza is whole from the start.
function Parts.persistent(parent: Instance, name: string): Model
	local model = group("Model", parent, name)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return model
end

local function place(parent: Instance, name: string, look: Look, size: Vector3, cframe: CFrame, shape: Shape?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanTouch = false
	part.Color = look.Color
	part.Material = look.Material
	part.Transparency = look.Transparency
	if shape then
		part.Shape = PART_TYPES[shape]
	end
	part.Size = size
	part.CastShadow = size.X * size.Y * size.Z >= SMALLEST_SHADOW_CASTER
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Something players stand on or bump into.
Parts.solid = place

-- Decoration that players and raycasts pass through.
function Parts.detail(parent: Instance, name: string, look: Look, size: Vector3, cframe: CFrame, shape: Shape?): Part
	local part = place(parent, name, look, size, cframe, shape)
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- The size and position of the box between two corners, ready to end an argument list.
function Parts.span(a: Vector3, b: Vector3): (Vector3, CFrame)
	return a:Max(b) - a:Min(b), CFrame.new((a + b) / 2)
end

-- Like `span`, with the part turned so that its material runs along the other axis.
function Parts.turnedSpan(a: Vector3, b: Vector3): (Vector3, CFrame)
	local size, cframe = Parts.span(a, b)
	return Vector3.new(size.Z, size.Y, size.X), cframe * CFrame.Angles(0, math.pi / 2, 0)
end

-- A bar with a square section between two points.
function Parts.beam(from: Vector3, to: Vector3, thickness: number): (Vector3, CFrame)
	return Vector3.new(thickness, thickness, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to)
end

return Parts
