--!strict
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")

local New = require(script.Parent.Parent.Ui.New)
local Theme = require(script.Parent.Parent.Ui.Theme)
local ViewerController = require(script.Parent.ViewerController)
local Window = require(script.Parent.Parent.Ui.Window)

local PROMPT_NAME = "ViewOutfit"

local highlight: Highlight = New("Highlight", {
	Name = "MannequinOutline",
	DepthMode = Enum.HighlightDepthMode.Occluded,
	Enabled = false,
	FillTransparency = 1,
	OutlineColor = Theme.Color.Text,
	OutlineTransparency = 0,
	-- PlayerGui would lose it on the next respawn.
	Parent = Workspace,
})

local MannequinController = {}

-- nil for prompts that aren't on a mannequin.
local function mannequinOf(prompt: ProximityPrompt): Model?
	return if prompt.Name == PROMPT_NAME then prompt:FindFirstAncestorOfClass("Model") else nil
end

local function outline(mannequin: Model?)
	highlight.Adornee = mannequin :: any
	highlight.Enabled = mannequin ~= nil
end

function MannequinController.start()
	ProximityPromptService.PromptShown:Connect(function(prompt)
		local mannequin = mannequinOf(prompt)
		if mannequin then
			outline(mannequin)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		-- Walking to the next mannequin can show its prompt before this one hides.
		if highlight.Adornee == mannequinOf(prompt) then
			outline(nil)
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local mannequin = mannequinOf(prompt)
		if mannequin then
			ViewerController.viewOutfit(mannequin.Name)
		end
	end)
	Window.OpenChanged:Connect(function(isOpen)
		ProximityPromptService.Enabled = not isOpen
	end)
end

return MannequinController
