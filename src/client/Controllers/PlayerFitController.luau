--!strict
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local New = require(script.Parent.Parent.Ui.New)
local ViewerController = require(script.Parent.ViewerController)

local PROMPT_NAME = "ViewFit"
-- 80 pixels down. Next to a mannequin both prompts show at once, and the mannequin's is higher up.
local PROMPT_OFFSET = Vector2.new(0, -80)

local PlayerFitController = {}

-- nil for anything that isn't part of a player's character.
local function playerAround(object: Instance): Player?
	local character = object:FindFirstAncestorOfClass("Model")
	return if character then Players:GetPlayerFromCharacter(character) else nil
end

-- Runs again when a character streams back in, with or without the prompt it had.
local function addPrompt(part: Instance)
	if part.Name ~= "HumanoidRootPart" or part:FindFirstChild(PROMPT_NAME) then
		return
	end
	local player = playerAround(part)
	if player then
		New("ProximityPrompt", {
			Name = PROMPT_NAME,
			ActionText = "View Fit",
			GamepadKeyCode = Enum.KeyCode.ButtonY,
			HoldDuration = 0.25,
			KeyboardKeyCode = Enum.KeyCode.F,
			MaxActivationDistance = 7,
			ObjectText = player.DisplayName,
			Parent = part,
			RequiresLineOfSight = false,
			UIOffset = PROMPT_OFFSET,
		})
	end
end

local function onCharacterAdded(character: Model)
	character.ChildAdded:Connect(addPrompt)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		addPrompt(root)
	end
end

local function onPlayerAdded(player: Player)
	if player == Players.LocalPlayer then
		return
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

function PlayerFitController.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local player = if prompt.Name == PROMPT_NAME then playerAround(prompt) else nil
		if player then
			ViewerController.viewPlayer(player)
		end
	end)
end

return PlayerFitController
