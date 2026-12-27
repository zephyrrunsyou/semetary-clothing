--!strict
local Players = game:GetService("Players")

local BLEND_SECONDS = 0.2

local player = Players.LocalPlayer
local isFrozen = false

local PoseController = {}

-- Roblox's Animate script restarts the right animation by itself when it is enabled again.
local function applyPose(character: Model)
	local animate = character:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then
		animate.Enabled = not isFrozen
	end
	local animator = character:FindFirstChildWhichIsA("Animator", true)
	if isFrozen and animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(BLEND_SECONDS)
		end
	end
end

-- Returns whether the player stands still now.
function PoseController.toggleFrozen(): boolean
	isFrozen = not isFrozen
	if player.Character then
		applyPose(player.Character)
	end
	return isFrozen
end

function PoseController.start()
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Animate")
		applyPose(character)
	end)
end

return PoseController
