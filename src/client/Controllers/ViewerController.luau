--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AvatarPreview = require(script.Parent.Parent.Ui.AvatarPreview)
local Button = require(script.Parent.Parent.Ui.Button)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local ItemGrid = require(script.Parent.Parent.Ui.ItemGrid)
local Net = require(ReplicatedStorage.Shared.Net)
local New = require(script.Parent.Parent.Ui.New)
local Notices = require(script.Parent.Parent.Ui.Notices)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(ReplicatedStorage.Shared.Types)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Window = require(script.Parent.Parent.Ui.Window)

local SIZE = Vector2.new(1100, 707)
-- Wide and low like a phone, with the total and the buttons moved up into the header.
local COMPACT_SIZE = Vector2.new(1182, 506)

local TOTAL_TEXT_SIZE = 44
local BUTTON_SIZE = Vector2.new(200, 61)
local COMPACT_TOTAL_TEXT_SIZE = 34
-- 44 pixels high on the smallest phones.
local COMPACT_BUTTON_SIZE = Vector2.new(150, 72)

local BUY_COOLDOWN: Button.Cooldown = { label = "Opening...", seconds = 1.5 }
local TRY_ON_COOLDOWN: Button.Cooldown = { label = "Trying...", seconds = 1 }

local ViewerController = {}

-- What the window shows: a mannequin's outfit, another player's look, or with neither what the player wears.
local shownOutfit: Types.Outfit? = nil
local shownPlayer: Player? = nil
local onSaleIds: { number } = {}
-- What the player asked to buy but hasn't been offered yet, and the other player it was seen on, if any.
local unofferedIds: { number } = {}
local seenOn: Player? = nil

local function offerNextCart()
	local cart = table.move(unofferedIds, 1, Config.MaxCartSize, 1, {})
	unofferedIds = table.move(unofferedIds, Config.MaxCartSize + 1, #unofferedIds, 1, {})
	if #cart > 0 then
		Net.BuyItems:FireServer(cart, seenOn)
	end
end

local function buy(assetIds: { number })
	unofferedIds = assetIds
	seenOn = shownPlayer
	offerNextCart()
end

local TRY: ItemGrid.PieceAction = {
	label = "Try",
	style = "Try",
	cooldown = { label = "Trying...", seconds = 1 },
	run = function(assetId)
		Net.TryItem:FireServer(assetId, shownPlayer)
	end,
}
local TAKE_OFF: ItemGrid.PieceAction = {
	label = "Take Off",
	style = "Ink",
	cooldown = { label = "Removing...", seconds = 1 },
	run = function(assetId)
		Net.TakeOff:FireServer(assetId)
	end,
}

local window = Window.new("Outfit Viewer", SIZE, COMPACT_SIZE)
local preview = AvatarPreview.new({ Parent = window.body })
local grid = ItemGrid.new(function(assetId)
	buy({ assetId })
end, { Parent = window.body })

local footerLine: Frame = New("Frame", {
	Name = "FooterLine",
	BackgroundColor3 = Theme.Color.Line,
	BorderSizePixel = 0,
	Parent = window.body,
	Position = UDim2.fromOffset(360, 513),
	Size = UDim2.fromOffset(740, 3),
})
local totalTextSize: UITextSizeConstraint = New("UITextSizeConstraint", {})
local totalLabel: TextLabel = New("TextLabel", {
	Name = "Total",
	BackgroundTransparency = 1,
	FontFace = Theme.Font.Title,
	LayoutOrder = 1,
	Size = UDim2.fromOffset(0, 48),
	TextColor3 = Theme.Color.Text,
	TextScaled = true,
}, {
	New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }),
	totalTextSize,
})
-- Closes the window, which is standing in front of the player's avatar.
local tryOnButton = Button.new("Try On", "White", function()
	if shownOutfit then
		Net.TryOutfit:FireServer(shownOutfit.code)
	elseif shownPlayer then
		Net.CopyLook:FireServer(shownPlayer)
	end
	window:close()
end, { LayoutOrder = 2, TextSize = 28 }, TRY_ON_COOLDOWN)
local buyAllButton = Button.new("Buy All", "White", function()
	buy(onSaleIds)
end, { LayoutOrder = 3, TextSize = 28 }, BUY_COOLDOWN)

local footer: Frame = New("Frame", {
	Name = "Footer",
	BackgroundTransparency = 1,
	LayoutOrder = 2,
}, {
	New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 11),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}),
	totalLabel,
	tryOnButton,
	buyAllButton,
})

local function place(object: GuiObject, x: number, y: number, width: number, height: number)
	object.Position = UDim2.fromOffset(x, y)
	object.Size = UDim2.fromOffset(width, height)
end

local function arrange(isCompact: boolean)
	if isCompact then
		place(preview.frame, 18, 17, 416, 384)
		place(grid.frame, 452, 0, 722, 418)
		place(footer, 0, 0, 620, 88)
		footer.Parent = window.header
		grid:setNeighbours({ tryOnButton, buyAllButton, window.closeButton }, {})
	else
		place(preview.frame, 18, 26, 323, 555)
		place(grid.frame, 377, 26, 722, 475)
		place(footer, 360, 516, 730, 86)
		footer.Parent = window.body
		grid:setNeighbours({ window.closeButton }, { tryOnButton, buyAllButton })
	end
	footerLine.Visible = not isCompact
	totalLabel.TextXAlignment = if isCompact then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	totalTextSize.MaxTextSize = if isCompact then COMPACT_TOTAL_TEXT_SIZE else TOTAL_TEXT_SIZE

	local buttonSize = if isCompact then COMPACT_BUTTON_SIZE else BUTTON_SIZE
	tryOnButton.Size = UDim2.fromOffset(buttonSize.X, buttonSize.Y)
	buyAllButton.Size = tryOnButton.Size
	grid.buttonHeight = buttonSize.Y
end

local function setOffer(total: string, assetIds: { number })
	totalLabel.Text = `Total: {total}`
	onSaleIds = assetIds
	buyAllButton.Interactable = #assetIds > 0
end

local function totalOf(offer: ItemGrid.Offer): string
	if #offer.assetIds > 0 then
		return Format.robux(offer.total)
	elseif offer.shownCount == 0 then
		return "Nothing"
	elseif offer.ownedCount == offer.shownCount then
		return "All Owned"
	end
	return if offer.unknownCount > 0 then "Unavailable" else "Off-Sale"
end

local function showItems(pieceIds: { number }, bodyIds: { number })
	setOffer("Loading...", {})
	grid:show(pieceIds, bodyIds)
end

-- Leaves the window empty for what is to be shown next.
local function reset(outfit: Types.Outfit?, player: Player?)
	shownOutfit = outfit
	shownPlayer = player
	local isOwnLook = not outfit and not player
	tryOnButton.Visible = not isOwnLook
	grid.pieceAction = if isOwnLook then TAKE_OFF else TRY
	grid:clear()
	setOffer("Loading...", {})
end

local function followLook(player: Player)
	preview:follow(player, function(description)
		showItems(Wardrobe.pieceIds(description), Wardrobe.bodyIds(description))
	end)
end

local function showMannequin(outfit: Types.Outfit)
	local mannequins = Workspace:FindFirstChild("Mannequins")
	local mannequin = if mannequins then mannequins:FindFirstChild(outfit.code) else nil
	if mannequin and mannequin:IsA("Model") and mannequin:FindFirstChild("HumanoidRootPart") then
		preview:showCopyOf(mannequin)
		return
	end
	local description = Instance.new("HumanoidDescription")
	Wardrobe.dress(description, outfit)
	preview:showDescription(description)
end

function ViewerController.viewOutfit(code: string)
	local outfit = Catalog.find(code)
	if not outfit then
		Notices.show("no outfit has that code. unlucky")
		return
	end
	reset(outfit, nil)
	window:setTitle("Outfit Viewer", outfit.code)
	task.spawn(showMannequin, outfit)
	task.spawn(showItems, Catalog.itemIds(outfit), {})
	window:open()
end

-- What is shown stays when `player` leaves.
function ViewerController.viewPlayer(player: Player)
	reset(nil, player)
	window:setTitle("Outfit Viewer", player.DisplayName)
	followLook(player)
	window:open()
end

function ViewerController.viewWorn()
	reset(nil, nil)
	window:setTitle("Currently Wearing")
	followLook(Players.LocalPlayer)
	window:open()
end

grid.onOffer = function(offer)
	setOffer(totalOf(offer), offer.assetIds)
end
arrange(window.isCompact)
window.onCompactChanged = arrange
window.onHidden = function()
	preview:clear()
	grid:clear()
end

function ViewerController.start()
	-- Roblox shows one cart at a time, so what didn't fit in the last one follows once that is paid.
	MarketplaceService.PromptBulkPurchaseFinished:Connect(function(_, status)
		if status == Enum.MarketplaceBulkPurchasePromptStatus.Completed then
			offerNextCart()
		else
			unofferedIds = {}
		end
	end)
end

return ViewerController
