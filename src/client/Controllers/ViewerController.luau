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

-- nil while the window shows what the player wears.
local shownOutfit: Types.Outfit? = nil
local onSaleIds: { number } = {}
-- What the player asked to buy but hasn't been offered yet.
local unofferedIds: { number } = {}

local function offerNextCart()
	local cart = table.move(unofferedIds, 1, Config.MaxCartSize, 1, {})
	unofferedIds = table.move(unofferedIds, Config.MaxCartSize + 1, #unofferedIds, 1, {})
	if #cart > 0 then
		Net.BuyItems:FireServer(cart)
	end
end

local function buy(assetIds: { number })
	unofferedIds = assetIds
	offerNextCart()
end

local function tryItem(assetId: number)
	Net.TryItem:FireServer(assetId)
end

local window = Window.new("Outfit Viewer", SIZE, COMPACT_SIZE)
local preview = AvatarPreview.new({ Parent = window.body })
local grid = ItemGrid.new(function(assetId)
	buy({ assetId })
end, tryItem, { Parent = window.body })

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
		window:close()
	end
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

local function showItems(assetIds: { number })
	setOffer("Loading...", {})
	local offer = grid:show(assetIds)
	if not offer then
		return
	end
	if #offer.assetIds > 0 then
		setOffer(Format.robux(offer.total), offer.assetIds)
	else
		setOffer(if offer.isComplete then "Off-Sale" else "Unavailable", {})
	end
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
	shownOutfit = outfit
	window:setTitle("Outfit Viewer", outfit.code)
	tryOnButton.Visible = true
	grid.onTry = tryItem
	task.spawn(showMannequin, outfit)
	task.spawn(showItems, Catalog.itemIds(outfit))
	window:open()
end

function ViewerController.viewWorn()
	shownOutfit = nil
	window:setTitle("Currently Wearing")
	tryOnButton.Visible = false
	grid.onTry = nil
	grid:clear()
	setOffer("Loading...", {})
	preview:follow(Players.LocalPlayer, function(description)
		showItems(Wardrobe.assetIds(description))
	end)
	window:open()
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
