--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Format = require(ReplicatedStorage.Shared.Format)
local Types = require(ReplicatedStorage.Shared.Types)

local AvatarPreview = require("./AvatarPreview")
local Button = require("./Button")
local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

local PICTURE_HEIGHT = 326
local BADGE_HEIGHT = 32
local BADGE_MARGIN = 10

local OutfitCard = {}
OutfitCard.__index = OutfitCard

-- In 1080p pixels.
OutfitCard.Size = Vector2.new(236, 392)

type Fields = {
	button: TextButton,
	preview: AvatarPreview.AvatarPreview,
	badge: TextLabel,
	code: TextLabel,
	price: TextLabel,
	-- nil while the card is hidden.
	outfit: Types.Outfit?,
}
export type OutfitCard = typeof(setmetatable({} :: Fields, OutfitCard))

-- Lies below the feet, where it covers nothing of the outfit.
local function createBadge(): TextLabel
	return New("TextLabel", {
		Name = "FitOfTheDay",
		BackgroundColor3 = Theme.Color.Text,
		FontFace = Theme.Font.Label,
		Position = UDim2.fromOffset(BADGE_MARGIN, PICTURE_HEIGHT - BADGE_MARGIN - BADGE_HEIGHT),
		Size = UDim2.new(1, -2 * BADGE_MARGIN, 0, BADGE_HEIGHT),
		Text = "fit of the day",
		TextColor3 = Theme.Color.Ink,
		TextSize = 22,
		ZIndex = 2,
	}, { Shape.pill() })
end

local function createLine(name: string, top: number, height: number, font: Font, textSize: number): TextLabel
	return New("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		FontFace = font,
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 0, height),
		TextColor3 = Theme.Color.Text,
		TextSize = textSize,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

-- Stays hidden until it shows an outfit, whose code `onPressed` gets.
function OutfitCard.new(onPressed: (code: string) -> (), properties: { [string]: any }): OutfitCard
	local preview = AvatarPreview.newStill({ Size = UDim2.new(1, 0, 0, PICTURE_HEIGHT) })
	local badge = createBadge()
	local code = createLine("Code", 332, 28, Theme.Font.Label, 24)
	local price = createLine("Price", 360, 32, Theme.Font.Title, 26)
	local button: any = New("TextButton", {
		Name = "OutfitCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(OutfitCard.Size.X, OutfitCard.Size.Y),
		Text = "",
		Visible = false,
	}, { preview.frame, badge, code, price })
	for property, value in properties do
		button[property] = value
	end
	Button.addFeedback(button, button)

	local self = setmetatable(
		{
			button = button,
			preview = preview,
			badge = badge,
			code = code,
			price = price,
			outfit = nil,
		} :: Fields,
		OutfitCard
	)
	button.Activated:Connect(function()
		local outfit = self.outfit
		if outfit then
			onPressed(outfit.code)
		end
	end)
	return self
end

-- The avatar and the price take longer, so they are asked for separately.
function OutfitCard.show(self: OutfitCard, outfit: Types.Outfit, isFitOfTheDay: boolean)
	self.outfit = outfit
	self.badge.Visible = isFitOfTheDay
	self.code.Text = outfit.code
	self.price.Text = "..."
	self.price.TextColor3 = Theme.Color.Muted
	self.preview:clear()
	self.button.Visible = true
end

function OutfitCard.clear(self: OutfitCard)
	self.outfit = nil
	self.preview:clear()
	self.button.Visible = false
end

-- Adds up what is on sale. Items that Roblox said nothing about are missing from `items`.
function OutfitCard.showPrice(self: OutfitCard, items: { [number]: Types.Item })
	local outfit = self.outfit
	if not outfit then
		return
	end
	local total: number? = nil
	local isComplete = true
	for _, id in Catalog.itemIds(outfit) do
		local item = items[id]
		if not item then
			isComplete = false
		elseif item.price then
			total = (total or 0) + item.price
		end
	end
	if total then
		self.price.Text = Format.robux(total)
		self.price.TextColor3 = Theme.Color.Robux
	else
		self.price.Text = if isComplete then "Off-Sale" else "Unavailable"
	end
end

-- Returns false when the outfit's mannequin hasn't streamed in.
function OutfitCard.copyMannequin(self: OutfitCard): boolean
	local outfit = self.outfit
	return outfit ~= nil and self.preview:copyMannequin(outfit)
end

-- Yields while Roblox builds the avatar, which is thrown away if the card has moved on by then.
function OutfitCard.buildAvatar(self: OutfitCard)
	local outfit = self.outfit
	if outfit then
		self.preview:buildMannequin(outfit)
	end
end

return OutfitCard
