--!strict
local roblox = require("@lune/roblox")

local Palette = require("./Palette")
local Parts = require("./Parts")

local CFrame, Color3, ColorSequence, Enum, Instance, NumberRange, NumberSequence, NumberSequenceKeypoint, Vector2, Vector3 =
	roblox.CFrame,
	roblox.Color3,
	roblox.ColorSequence,
	roblox.Enum,
	roblox.Instance,
	roblox.NumberRange,
	roblox.NumberSequence,
	roblox.NumberSequenceKeypoint,
	roblox.Vector2,
	roblox.Vector3

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- A patch of slow mist that lies on the ground around `position`.
return function(parent: Instance, position: Vector3, width: number, depth: number)
	local source = Parts.detail(
		parent,
		"MistPatch",
		Palette.Hidden,
		Vector3.new(width, 0.5, depth),
		CFrame.new(position + Vector3.new(0, 1.6, 0))
	)
	local mist = Instance.new("ParticleEmitter")
	mist.Name = "Mist"
	mist.Texture = SMOKE
	mist.Color = ColorSequence.new(Color3.fromRGB(170, 170, 172))
	mist.LightInfluence = 0
	mist.LightEmission = 0.1
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 9),
		NumberSequenceKeypoint.new(1, 14),
	})
	mist.Squash = NumberSequence.new(-0.8)
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.82),
		NumberSequenceKeypoint.new(0.7, 0.82),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(11, 15)
	mist.Rate = 1.6
	mist.Speed = NumberRange.new(0.2, 0.7)
	mist.SpreadAngle = Vector2.new(80, 80)
	mist.Rotation = NumberRange.new(-8, 8)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Shape = Enum.ParticleEmitterShape.Box
	mist.Parent = source
end
