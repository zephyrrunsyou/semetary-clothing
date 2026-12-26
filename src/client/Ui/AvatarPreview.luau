--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

local FIELD_OF_VIEW = 30
local CAMERA_DISTANCE = 13.5
local LOOK_AT_HEIGHT = 0.4
local RADIANS_PER_SECOND = 0.5
local RADIANS_PER_PIXEL = 0.012

local AvatarPreview = {}
AvatarPreview.__index = AvatarPreview

type Fields = {
	frame: ViewportFrame,
	camera: Camera,
	world: WorldModel,
	focus: Vector3,
	angle: number,
	isDragging: boolean,
	-- Bumped by every change so a slow load can tell that it is outdated.
	version: number,
}
export type AvatarPreview = typeof(setmetatable({} :: Fields, AvatarPreview))

local function aimCamera(self: AvatarPreview)
	local rotation = CFrame.Angles(0, self.angle, 0)
	local eye = self.focus + rotation:VectorToWorldSpace(Vector3.new(0, 0.6, -CAMERA_DISTANCE))
	self.camera.CFrame = CFrame.lookAt(eye, self.focus)
	self.frame.LightDirection = rotation:VectorToWorldSpace(Vector3.new(-0.4, -0.6, 1))
end

local function connectDragging(self: AvatarPreview)
	self.frame.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			self.isDragging = true
			input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					self.isDragging = false
				end
			end)
		end
	end)
	self.frame.InputChanged:Connect(function(input)
		if self.isDragging then
			self.angle += input.Delta.X * RADIANS_PER_PIXEL
			aimCamera(self)
		end
	end)
end

function AvatarPreview.new(properties: { [string]: any }): AvatarPreview
	local camera: Camera = New("Camera", { FieldOfView = FIELD_OF_VIEW })
	local world: WorldModel = New("WorldModel", {})
	local frame: any = New("ViewportFrame", {
		Name = "AvatarPreview",
		Active = true,
		Ambient = Color3.fromRGB(215, 215, 220),
		BackgroundColor3 = Theme.Color.Cell,
		BackgroundTransparency = 0.45,
		CurrentCamera = camera,
		LightColor = Color3.fromRGB(255, 255, 255),
	}, { camera, world, Shape.corner(10) })
	for property, value in properties do
		frame[property] = value
	end

	local self = setmetatable(
		{
			frame = frame,
			camera = camera,
			world = world,
			focus = Vector3.zero,
			angle = 0,
			isDragging = false,
			version = 0,
		} :: Fields,
		AvatarPreview
	)
	connectDragging(self)

	RunService.PreRender:Connect(function(deltaTime)
		if not self.isDragging and frame.Visible and self.world:FindFirstChildOfClass("Model") then
			self.angle += deltaTime * RADIANS_PER_SECOND
			aimCamera(self)
		end
	end)
	return self
end

function AvatarPreview.clear(self: AvatarPreview)
	self.version += 1
	self.world:ClearAllChildren()
end

-- Scripts under PlayerGui run, so an avatar's own Animate script would pose the preview.
local function removeBehaviour(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") or descendant:IsA("ProximityPrompt") or descendant:IsA("Highlight") then
			descendant:Destroy()
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.EvaluateStateMachine = false
	end
end

local function present(self: AvatarPreview, model: Model)
	removeBehaviour(model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		model:Destroy()
		return
	end
	root.Anchored = true
	model:PivotTo(CFrame.new(-root.Position) * model:GetPivot())
	self.focus = Vector3.new(0, LOOK_AT_HEIGHT, 0)
	self.angle = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)
	model.Parent = self.world
	aimCamera(self)
end

-- Shows a copy of a character or mannequin that is already in the world.
function AvatarPreview.showCopyOf(self: AvatarPreview, model: Model)
	self:clear()
	local wasArchivable = model.Archivable
	model.Archivable = true
	local copy = model:Clone()
	model.Archivable = wasArchivable
	present(self, copy)
end

-- Yields while the avatar loads.
function AvatarPreview.showDescription(self: AvatarPreview, description: HumanoidDescription)
	self:clear()
	local version = self.version
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
	end)
	if not ok then
		warn(`Couldn't build the avatar preview: {model}`)
		return
	end
	if self.version ~= version then
		model:Destroy()
		return
	end
	present(self, model)
end

return AvatarPreview
