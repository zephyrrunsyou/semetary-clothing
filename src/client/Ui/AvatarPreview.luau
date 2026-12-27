--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage.Shared.Types)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

local FIELD_OF_VIEW = 30
local CAMERA_OFFSET = Vector3.new(0, 0.6, -14.7)
-- The middle of an R6 avatar with hair, from its HumanoidRootPart.
local FOCUS = Vector3.new(0, -0.25, 0)
local LIGHT_DIRECTION = Vector3.new(-0.5, -0.6, 1)

local SWAY_RADIANS = math.rad(32)
local SWAY_SECONDS = 9
local RADIANS_PER_PIXEL = 0.012

-- A new look's parts can replicate a few frames after the event that announces it.
local SETTLE_SECONDS = 0.15

local AvatarPreview = {}
AvatarPreview.__index = AvatarPreview

type Fields = {
	frame: ViewportFrame,
	camera: Camera,
	world: WorldModel,
	isStill: boolean,
	-- How far the player has turned the avatar.
	heading: number,
	swayedSeconds: number,
	-- Where the pointer that is turning the avatar was last seen.
	dragX: number?,
	-- Lives while something is shown.
	connections: { RBXScriptConnection },
	-- Bumped by every change so a slow load can tell that it is outdated.
	version: number,
}
export type AvatarPreview = typeof(setmetatable({} :: Fields, AvatarPreview))

local function aimCamera(self: AvatarPreview)
	local sway = SWAY_RADIANS * math.sin(2 * math.pi * self.swayedSeconds / SWAY_SECONDS)
	local rotation = CFrame.Angles(0, self.heading + sway, 0)
	self.camera.CFrame = CFrame.lookAt(FOCUS + rotation * CAMERA_OFFSET, FOCUS)
	self.frame.LightDirection = rotation * LIGHT_DIRECTION
end

local function connectDragging(self: AvatarPreview)
	self.frame.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			self.dragX = input.Position.X
			local released: RBXScriptConnection
			released = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState ~= Enum.UserInputState.Change then
					self.dragX = nil
					released:Disconnect()
				end
			end)
		end
	end)
	self.frame.InputChanged:Connect(function(input)
		if self.dragX then
			self.heading -= (input.Position.X - self.dragX) * RADIANS_PER_PIXEL
			self.dragX = input.Position.X
			aimCamera(self)
		end
	end)
end

local function create(properties: { [string]: any }, isStill: boolean): AvatarPreview
	local camera: Camera = New("Camera", { FieldOfView = FIELD_OF_VIEW })
	local world: WorldModel = New("WorldModel", {})
	local frame: any = New("ViewportFrame", {
		Name = "AvatarPreview",
		Active = not isStill,
		Ambient = Color3.fromRGB(150, 150, 155),
		BackgroundColor3 = Theme.Color.Cell,
		BackgroundTransparency = 0.45,
		CurrentCamera = camera,
		LightColor = Color3.fromRGB(190, 190, 190),
	}, { camera, world, Shape.corner(10) })
	for property, value in properties do
		frame[property] = value
	end

	return setmetatable(
		{
			frame = frame,
			camera = camera,
			world = world,
			isStill = isStill,
			heading = 0,
			swayedSeconds = 0,
			dragX = nil,
			connections = {},
			version = 0,
		} :: Fields,
		AvatarPreview
	)
end

-- Sways, and turns when it is dragged.
function AvatarPreview.new(properties: { [string]: any }): AvatarPreview
	local self = create(properties, false)
	connectDragging(self)
	return self
end

-- Never moves, so it costs nothing once it is drawn, and leaves presses to the button it lies in.
function AvatarPreview.newStill(properties: { [string]: any }): AvatarPreview
	return create(properties, true)
end

function AvatarPreview.clear(self: AvatarPreview)
	self.version += 1
	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)
	self.world:ClearAllChildren()
end

local function restart(self: AvatarPreview)
	self:clear()
	self.heading = 0
	self.swayedSeconds = 0
	aimCamera(self)
	if self.isStill then
		return
	end
	table.insert(
		self.connections,
		RunService.PreRender:Connect(function(deltaTime)
			if not self.dragX and not GuiService.ReducedMotionEnabled then
				self.swayedSeconds += deltaTime
				aimCamera(self)
			end
		end)
	)
end

local function copyOf(model: Model): Model
	local wasArchivable = model.Archivable
	model.Archivable = true
	local copy = model:Clone()
	model.Archivable = wasArchivable
	return copy
end

-- Scripts under PlayerGui run and tags are watched all over the game, so a copy keeps neither.
local function makeInert(model: Model)
	for _, tag in model:GetTags() do
		model:RemoveTag(tag)
	end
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
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		model:Destroy()
		return
	end
	makeInert(model)
	root.Anchored = true
	model:PivotTo(root.CFrame:Inverse() * model:GetPivot())
	self.world:ClearAllChildren()
	model.Parent = self.world
end

-- Shows a copy of the outfit's mannequin. Returns false when that hasn't streamed in.
function AvatarPreview.copyMannequin(self: AvatarPreview, outfit: Types.Outfit): boolean
	local mannequins = Workspace:FindFirstChild("Mannequins")
	local mannequin = if mannequins then mannequins:FindFirstChild(outfit.code) else nil
	if mannequin and mannequin:IsA("Model") and mannequin:FindFirstChild("HumanoidRootPart") then
		restart(self)
		present(self, copyOf(mannequin))
		return true
	end
	return false
end

-- Shows the outfit on an avatar without a face, like the mannequins on the street. Yields while Roblox makes it.
function AvatarPreview.buildMannequin(self: AvatarPreview, outfit: Types.Outfit)
	restart(self)
	local version = self.version
	local description = Instance.new("HumanoidDescription")
	Wardrobe.dress(description, outfit)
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
	local face = model:FindFirstChild("face", true)
	if face then
		face:Destroy()
	end
	present(self, model)
end

-- Calling GetAppliedDescription on a client before a new character's description has replicated leaves an
-- empty one in the Humanoid that hides the real one from then on. The newest instance is always right.
local function descriptionOf(humanoid: Humanoid): HumanoidDescription?
	local newest: HumanoidDescription? = nil
	for _, child in humanoid:GetChildren() do
		if child:IsA("HumanoidDescription") then
			newest = child
		end
	end
	return newest
end

-- Shows what `player` wears and keeps up with changes and respawns. `onLook` runs with every look.
function AvatarPreview.follow(
	self: AvatarPreview,
	player: Player,
	onLook: (description: HumanoidDescription, rigType: Enum.HumanoidRigType) -> ()
)
	restart(self)
	local version = self.version
	local watched: Humanoid? = nil

	local function show(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local description = if humanoid then descriptionOf(humanoid) else nil
		if humanoid and description and self.version == version and player.Character == character then
			present(self, copyOf(character))
			task.spawn(onLook, description:Clone(), humanoid.RigType)
		end
	end
	local function showSettled(character: Model)
		task.wait(SETTLE_SECONDS)
		show(character)
	end
	local function watch(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid ~= watched then
			watched = humanoid
			table.insert(
				self.connections,
				humanoid.ApplyDescriptionFinished:Connect(function()
					showSettled(character)
				end)
			)
		end
	end

	table.insert(
		self.connections,
		player.CharacterAppearanceLoaded:Connect(function(character)
			watch(character)
			showSettled(character)
		end)
	)
	local character = player.Character
	if character then
		watch(character)
		show(character)
	end
end

return AvatarPreview
