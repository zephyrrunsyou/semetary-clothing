--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local New = require(script.Parent.Parent.Ui.New)

local DUST_AREA = Vector3.new(50, 28, 50)
-- Keeps about 120 specks alive, of which a camera sees a tenth.
local SPECKS_PER_SECOND = 30
local SPECK_LIFETIME = NumberRange.new(3, 5)
local SPECK_SIZE, SPECK_SIZE_VARIATION = 0.03, 0.012

local AmbienceController = {}

local function createDust(): BasePart
	return New("Part", {
		Name = "Dust",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = Workspace,
		Size = DUST_AREA,
		Transparency = 1,
	}, {
		New("ParticleEmitter", {
			Lifetime = SPECK_LIFETIME,
			LightEmission = 0.5,
			LightInfluence = 0,
			Rate = SPECKS_PER_SECOND,
			Shape = Enum.ParticleEmitterShape.Box,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, SPECK_SIZE, SPECK_SIZE_VARIATION),
				NumberSequenceKeypoint.new(1, SPECK_SIZE, SPECK_SIZE_VARIATION),
			}),
			Speed = NumberRange.new(0.3, 1.2),
			SpreadAngle = Vector2.new(180, 180),
			Texture = "rbxasset://textures/smallWhiteCircle.png",
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.1),
				NumberSequenceKeypoint.new(0.75, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
end

function AmbienceController.start()
	local dust = createDust()
	RunService.PreRender:Connect(function()
		dust.Position = Workspace.CurrentCamera.CFrame.Position
	end)
end

return AmbienceController
