--!strict
local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")

local AvatarPreview = require(script.Parent.Parent.Ui.AvatarPreview)
local Button = require(script.Parent.Parent.Ui.Button)
local New = require(script.Parent.Parent.Ui.New)
local Notices = require(script.Parent.Parent.Ui.Notices)
local Shape = require(script.Parent.Parent.Ui.Shape)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Window = require(script.Parent.Parent.Ui.Window)

local CARD_SIZE = Vector2.new(351, 390)
local CARD_SHADE = ColorSequence.new(Color3.fromRGB(44, 44, 47), Color3.fromRGB(142, 142, 148))
local CARD_COOLDOWN: Button.Cooldown = { label = "", seconds = 1 }

local ONLY_OWNED = "roblox said no. it only saves items you own"
local OUTFIT_PROBLEMS: { [Enum.CreateOutfitFailure]: string } = {
	[Enum.CreateOutfitFailure.OutfitLimitReached] = "your outfits are full. delete one first",
	[Enum.CreateOutfitFailure.InvalidName] = "roblox didn't like that name. try another",
	[Enum.CreateOutfitFailure.Other] = ONLY_OWNED,
}

local player = Players.LocalPlayer

local SaveController = {}

type Look = { description: HumanoidDescription, rigType: Enum.HumanoidRigType }

-- nil until the avatar has loaded.
local worn: Look? = nil

local function promptWith(prompt: (look: Look) -> ()): () -> ()
	return function()
		local look = worn
		if not look then
			Notices.show("you're still getting dressed. one sec")
			return
		end
		local ok, problem = pcall(prompt, look)
		if not ok then
			warn(`Couldn't open the save prompt: {problem}`)
			Notices.show("saving is broken rn. try again ig")
		end
	end
end

local window = Window.new("Save To Roblox", Vector2.new(804, 552))
local preview = AvatarPreview.new({
	Active = false,
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
})

local function createCaption(text: string, y: number): TextLabel
	return New("TextLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		FontFace = Theme.Font.Title,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 40),
		Text = text,
		TextColor3 = Theme.Color.Text,
		TextSize = 29,
		ZIndex = 2,
	})
end

local function createCard(name: string, x: number, picture: GuiObject, onActivated: () -> ())
	local card = Button.new("", "Ink", onActivated, {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = window.body,
		Position = UDim2.new(0.5, x, 0, 219),
		Size = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y),
	}, CARD_COOLDOWN)
	New("UIGradient", { Color = CARD_SHADE, Parent = card, Rotation = 90 })
	Shape.outline(Theme.Color.Line, 2).Parent = card
	picture.Parent = card
	createCaption("Save As", 32).Parent = card
	createCaption(name, 356).Parent = card
end

createCard(
	"New Roblox Outfit",
	-190,
	preview.frame,
	promptWith(function(look)
		AvatarEditorService:PromptCreateOutfit(look.description, look.rigType)
	end)
)
createCard(
	"Current Avatar",
	190,
	New("ImageLabel", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = `rbxthumb://type=Avatar&id={player.UserId}&w=420&h=420`,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(284, 284),
	}),
	promptWith(function(look)
		AvatarEditorService:PromptSaveAvatar(look.description, look.rigType)
	end)
)
New("TextLabel", {
	Name = "OwnedOnly",
	AnchorPoint = Vector2.new(0, 0.5),
	BackgroundTransparency = 1,
	FontFace = Theme.Font.Body,
	Parent = window.body,
	Position = UDim2.fromOffset(0, 439),
	Size = UDim2.new(1, 0, 0, 30),
	Text = "roblox only saves items you own",
	TextColor3 = Theme.Color.Muted,
	TextSize = 23,
})

window.onHidden = function()
	preview:clear()
	worn = nil
end

function SaveController.open()
	preview:follow(player, function(description, rigType)
		worn = { description = description, rigType = rigType }
	end)
	window:open()
end

local function report(result: Enum.AvatarPromptResult, saved: string, problem: string)
	if result == Enum.AvatarPromptResult.Success then
		Notices.show(saved)
	elseif result == Enum.AvatarPromptResult.PermissionDenied then
		Notices.show("nothing saved. fair enough")
	else
		Notices.show(problem)
	end
end

function SaveController.start()
	AvatarEditorService.PromptCreateOutfitCompleted:Connect(function(result, failure)
		report(result, "saved. it's with your other outfits", OUTFIT_PROBLEMS[failure] or ONLY_OWNED)
	end)
	AvatarEditorService.PromptSaveAvatarCompleted:Connect(function(result)
		report(result, "that's you now. items you don't own stayed here", ONLY_OWNED)
	end)
end

return SaveController
