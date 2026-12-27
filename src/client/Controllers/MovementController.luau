--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local WALK_FIELD_OF_VIEW = 70
local SPRINT_FIELD_OF_VIEW = 78
local FIELD_OF_VIEW_CHANGE = TweenInfo.new(0.35, Enum.EasingStyle.Quad)

local player = Players.LocalPlayer
local isSprinting = false

local MovementController = {}

local function applySpeed(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if isSprinting then Config.SprintSpeed else Config.WalkSpeed
	end
end

-- Returns whether the player sprints now.
function MovementController.toggleSprint(): boolean
	isSprinting = not isSprinting
	if player.Character then
		applySpeed(player.Character)
	end
	local fieldOfView = if isSprinting then SPRINT_FIELD_OF_VIEW else WALK_FIELD_OF_VIEW
	TweenService:Create(Workspace.CurrentCamera, FIELD_OF_VIEW_CHANGE, { FieldOfView = fieldOfView }):Play()
	return isSprinting
end

local function onCharacterAdded(character: Model)
	character:WaitForChild("Humanoid")
	applySpeed(character)
end

function MovementController.start()
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

return MovementController
