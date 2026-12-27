--!strict
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AdvertCopy = require(script.Parent.Parent.AdvertCopy)
local Button = require(script.Parent.Parent.Ui.Button)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local CommunityController = require(script.Parent.CommunityController)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local ItemDetails = require(ReplicatedStorage.Shared.ItemDetails)
local New = require(script.Parent.Parent.Ui.New)
local Shape = require(script.Parent.Parent.Ui.Shape)
local Theme = require(script.Parent.Parent.Ui.Theme)
local ViewerController = require(script.Parent.ViewerController)

local ADVERT_TAG = "Advert"

-- Posters are laid out at half size: Roblox draws text at 100 pixels at most, before any UIScale.
local POSTER = Vector2.new(800, 450)
local POSTER_SCALE = 2
local COLUMN = POSTER.X / 2
local MARGIN = 30
local BUTTON_HEIGHT = 84
-- Taps above the button count too: on a phone by the plaza wall it is half a fingertip tall.
local TAP_HEIGHT = 200

local SLIDE_SECONDS = 9
-- Not a whole number, so neighbouring adverts show different tees and don't all change at once.
local SLIDES_BETWEEN_ADVERTS = 1.1
local ROLL = TweenInfo.new(1.6, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)

-- The top of the mannequin's head in a tee's thumbnail, as a share of the picture.
local HEAD_IN_THUMBNAIL = Vector2.new(0.488, 0.126)
local FIGURE_SIZE = 900
local HEADROOM = 25

local INK = Color3.fromRGB(16, 16, 18)
local PAPER = Color3.fromRGB(236, 236, 238)

type Look = { panel: Color3, text: Color3, backdrop: ColorSequence, button: Button.Style }
local LOOKS: { [string]: Look } = {
	White = {
		panel = INK,
		text = Color3.new(1, 1, 1),
		backdrop = ColorSequence.new(Color3.fromRGB(243, 243, 245), Color3.fromRGB(212, 212, 217)),
		button = "White",
	},
	Black = {
		panel = PAPER,
		text = INK,
		backdrop = ColorSequence.new(Color3.fromRGB(34, 34, 37), Color3.fromRGB(10, 10, 11)),
		button = "Ink",
	},
}

local AdvertController = {}

local GROUP_ICON = `rbxthumb://type=GroupIcon&id={Config.GroupId}&w=420&h=420`

type Slide = { advert: AdvertCopy.TeeAdvert, picture: string, outfitCode: string }

-- Tees that no outfit wears are left out, since their button would have nothing to open.
local function listSlides(): { Slide }
	local codeByTee: { [number]: string } = {}
	for _, side in { Catalog.Outfits.Dark, Catalog.Outfits.Light } do
		for _, outfit in side do
			codeByTee[outfit.Shirt] = codeByTee[outfit.Shirt] or outfit.code
		end
	end
	local slides: { Slide } = {}
	for _, advert in AdvertCopy.Tees do
		local outfitCode = codeByTee[advert.tee]
		if outfitCode then
			table.insert(slides, {
				advert = advert,
				picture = `rbxthumb://type=Asset&id={advert.tee}&w=420&h=420`,
				outfitCode = outfitCode,
			})
		end
	end
	return slides
end

local slides = listSlides()

local function createText(properties: { [string]: any }, children: { Instance }?): TextLabel
	local label: any = New("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, children)
	for property, value in properties do
		label[property] = value
	end
	return label
end

local function createTapArea(onActivated: () -> ()): TextButton
	local area: TextButton = New("TextButton", {
		Name = "TapArea",
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 1),
		Selectable = false,
		Size = UDim2.fromOffset(COLUMN, TAP_HEIGHT),
		Text = "",
	})
	area.Activated:Connect(function()
		onActivated()
	end)
	return area
end

local function createTeePoster(slide: Slide, isMirrored: boolean): Frame
	local look = LOOKS[slide.advert.backdrop]
	local item = ItemDetails.peek(slide.advert.tee)

	local function viewFit()
		ViewerController.viewOutfit(slide.outfitCode)
	end
	local button = Button.new("View Fit", look.button, viewFit, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, MARGIN, 1, -MARGIN),
		Selectable = false,
		Size = UDim2.new(1, -2 * MARGIN, 0, BUTTON_HEIGHT),
		TextSize = 38,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Shape.padding(24, 0).Parent = button
	createText({
		FontFace = Theme.Font.Title,
		Parent = button,
		Text = if item and item.price then Format.robux(item.price) else "",
		TextColor3 = button.TextColor3,
		TextSize = 46,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	return New("Frame", {
		Name = "TeePoster",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, {
		New("Frame", {
			Name = "Copy",
			BackgroundColor3 = look.panel,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(if isMirrored then COLUMN else 0, 0),
			Size = UDim2.fromOffset(COLUMN, POSTER.Y),
		}, {
			createText({
				FontFace = Theme.Font.Wordmark,
				Position = UDim2.fromOffset(MARGIN, 18),
				Size = UDim2.fromOffset(COLUMN - 2 * MARGIN, 58),
				Text = Config.GroupName,
				TextColor3 = look.text,
				TextSize = 58,
			}),
			createText({
				FontFace = Theme.Font.Title,
				LineHeight = 0.86,
				Position = UDim2.fromOffset(MARGIN, 0),
				Size = UDim2.new(1, -2 * MARGIN, 1, -MARGIN - BUTTON_HEIGHT - 22),
				Text = slide.advert.headline,
				TextColor3 = look.text,
				TextSize = 80,
				TextYAlignment = Enum.TextYAlignment.Bottom,
			}),
			createTapArea(viewFit),
			button,
		}),
		New("Frame", {
			Name = "Photo",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(if isMirrored then 0 else COLUMN, 0),
			Size = UDim2.fromOffset(COLUMN, POSTER.Y),
		}, {
			New("UIGradient", { Color = look.backdrop, Rotation = 90 }),
			New("ImageLabel", {
				Name = "Figure",
				AnchorPoint = HEAD_IN_THUMBNAIL,
				BackgroundTransparency = 1,
				Image = slide.picture,
				Position = UDim2.new(0.5, 0, 0, HEADROOM),
				Size = UDim2.fromOffset(FIGURE_SIZE, FIGURE_SIZE),
			}),
		}),
	})
end

local function createJoinPoster(): Frame
	return New("Frame", {
		Name = "JoinPoster",
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, {
		New("ImageLabel", {
			Name = "GroupIcon",
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1,
			Image = GROUP_ICON,
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(POSTER.Y, POSTER.Y),
		}, {
			New("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}),
		}),
		createText({
			FontFace = Theme.Font.Wordmark,
			Position = UDim2.fromOffset(MARGIN, 66),
			Size = UDim2.fromOffset(300, 100),
			Text = Config.GroupName,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 100,
		}, { New("UIScale", { Scale = 1.85 }) }),
		createText({
			FontFace = Theme.Font.Label,
			Position = UDim2.fromOffset(MARGIN + 4, 252),
			Size = UDim2.fromOffset(500, 34),
			Text = AdvertCopy.JoinLine,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 28,
		}),
		createTapArea(CommunityController.askToJoin),
		Button.new("Join Community", "White", CommunityController.askToJoin, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, MARGIN, 1, -MARGIN),
			Selectable = false,
			Size = UDim2.fromOffset(COLUMN - 2 * MARGIN, BUTTON_HEIGHT),
			TextSize = 35,
		}),
	})
end

local function createScreen(part: Instance, poster: Frame): SurfaceGui
	New("UIScale", { Parent = poster, Scale = POSTER_SCALE })
	poster.Size = UDim2.fromOffset(POSTER.X, POSTER.Y)
	return New("SurfaceGui", {
		Name = `Advert {part:GetAttribute("Order")}`,
		Adornee = part,
		CanvasSize = POSTER * POSTER_SCALE,
		ClipsDescendants = true,
		LightInfluence = 0,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
		ResetOnSpawn = false,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, { poster })
end

-- Rolls through the tees until `strip` is destroyed. The server clock picks the slide, so every
-- player sees the same one, and an advert that streams back in doesn't start over.
local function runSlideshow(strip: Frame, order: number)
	local function clock(): number
		return Workspace:GetServerTimeNow() / SLIDE_SECONDS + order * SLIDES_BETWEEN_ADVERTS
	end
	local function hang(turn: number, position: UDim2): Frame
		local poster = createTeePoster(slides[turn % #slides + 1], turn % 2 == 1)
		poster.Position = position
		poster.Parent = strip
		return poster
	end

	local current = hang(math.floor(clock()), UDim2.fromScale(0, 0))
	while strip.Parent do
		-- Waits below the edge, which gives its picture time to load.
		local upcoming = hang(math.floor(clock()) + 1, UDim2.fromScale(0, 1))
		task.wait((1 - clock() % 1) * SLIDE_SECONDS)

		local roll = TweenService:Create(strip, ROLL, { Position = UDim2.fromScale(0, -1) })
		roll:Play()
		roll.Completed:Wait()
		current:Destroy()
		upcoming.Position = UDim2.fromScale(0, 0)
		strip.Position = UDim2.fromScale(0, 0)
		current = upcoming
	end
end

local screenByPart: { [Instance]: SurfaceGui } = {}

local function onAdvertAdded(part: Instance)
	if part:GetAttribute("Kind") == "Join" then
		screenByPart[part] = createScreen(part, createJoinPoster())
		return
	end
	local strip: Frame = New("Frame", { Name = "Strip", BackgroundTransparency = 1 })
	screenByPart[part] = createScreen(part, strip)
	task.spawn(runSlideshow, strip, part:GetAttribute("Order") :: number)
end

local function onAdvertRemoved(part: Instance)
	screenByPart[part]:Destroy()
	screenByPart[part] = nil
end

function AdvertController.start()
	local tees, pictures = {} :: { number }, { GROUP_ICON }
	for _, slide in slides do
		table.insert(tees, slide.advert.tee)
		table.insert(pictures, slide.picture)
	end
	-- Pictures otherwise load when an advert first comes into view, which leaves it blank for a moment.
	task.spawn(ContentProvider.PreloadAsync, ContentProvider, pictures)
	ItemDetails.fetch(tees)

	CollectionService:GetInstanceAddedSignal(ADVERT_TAG):Connect(onAdvertAdded)
	CollectionService:GetInstanceRemovedSignal(ADVERT_TAG):Connect(onAdvertRemoved)
	for _, part in CollectionService:GetTagged(ADVERT_TAG) do
		onAdvertAdded(part)
	end
end

return AdvertController
