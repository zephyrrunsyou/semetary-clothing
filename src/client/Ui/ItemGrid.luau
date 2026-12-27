--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Format)
local ItemDetails = require(ReplicatedStorage.Shared.ItemDetails)
local Ownership = require(script.Parent.Parent.Ownership)
local Types = require(ReplicatedStorage.Shared.Types)

local Button = require("./Button")
local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

local COLUMNS = 3
local CELL_SIZE = Vector2.new(227, 344)
local CELL_GAP = 12
local TOP_PADDING = 17

local PICTURE_SHADE = ColorSequence.new(Color3.fromRGB(54, 54, 57), Color3.fromRGB(72, 72, 76))
local DIMMED_TRANSPARENCY = 0.65

local PURCHASE_COOLDOWN: Button.Cooldown = { label = "Opening...", seconds = 1.5 }

local VERIFIED_BADGE = `<font color="#2E86FF">{utf8.char(0xE000)}</font>`
local RICH_TEXT_ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" }

local ItemGrid = {}
ItemGrid.__index = ItemGrid

-- The button below Purchase on clothing and accessories.
export type PieceAction = {
	label: string,
	style: Button.Style,
	cooldown: Button.Cooldown,
	run: (assetId: number) -> (),
}

type Cell = {
	assetId: number,
	root: TextButton,
	thumbnail: ImageLabel,
	overlay: Frame,
	-- Purchase, then the piece action on clothing and accessories.
	actions: { TextButton },
	creator: TextLabel,
	name: TextLabel,
	price: TextLabel,
}
type Fields = {
	frame: ScrollingFrame,
	onPurchase: (assetId: number) -> (),
	-- Runs once prices are known, and again when an item turns out to be owned.
	onOffer: ((offer: Offer) -> ())?,
	-- For cells that are still to be shown, like the height of their buttons.
	pieceAction: PieceAction?,
	buttonHeight: number,
	buttonsAbove: { GuiButton },
	buttonsBelow: { GuiButton },
	cells: { Cell },
	-- nil while the details of what is shown load.
	items: { [number]: Types.Item }?,
	active: Cell?,
	version: number,
}
export type ItemGrid = typeof(setmetatable({} :: Fields, ItemGrid))

export type Offer = {
	-- What the player can still buy, in the order it is shown.
	assetIds: { number },
	total: number,
	-- Counts of the items shown: all of them, those the player owns, and those Roblox said nothing about.
	shownCount: number,
	ownedCount: number,
	unknownCount: number,
}

local function availableAction(cell: Cell): TextButton?
	for _, action in cell.actions do
		if action.Visible then
			return action
		end
	end
	return nil
end

local function setRevealed(cell: Cell, isRevealed: boolean)
	cell.overlay.Visible = isRevealed
	cell.thumbnail.ImageTransparency = if isRevealed then DIMMED_TRANSPARENCY else 0
end

-- Gamepads get to the buttons by pressing A on their cell. Otherwise moving between cells catches on them.
local function setActionsSelectable(cell: Cell, isSelectable: boolean)
	for _, action in cell.actions do
		action.Selectable = isSelectable
	end
end

local function activate(self: ItemGrid, cell: Cell?)
	if self.active then
		setRevealed(self.active, false)
	end
	self.active = cell
	if cell then
		setRevealed(cell, availableAction(cell) ~= nil)
	end
end

local function leadNeighboursTo(self: ItemGrid, cell: Cell?)
	local target: any = if cell then cell.root else nil
	for _, button in self.buttonsAbove do
		button.NextSelectionDown = target
	end
	for _, button in self.buttonsBelow do
		button.NextSelectionUp = target
	end
end

local function cellAround(self: ItemGrid, object: Instance?): Cell?
	for _, cell in self.cells do
		if object and (object == cell.root or object:IsDescendantOf(cell.root)) then
			return cell
		end
	end
	return nil
end

local function priceLine(item: Types.Item?, isOwned: boolean): (string, Color3)
	if isOwned then
		return "Owned", Theme.Color.Muted
	elseif not item then
		return "Unavailable", Theme.Color.Muted
	elseif not item.price then
		return "Off-Sale", Theme.Color.Muted
	elseif item.price == 0 then
		return "Free", Theme.Color.Robux
	end
	return Format.robux(item.price), Theme.Color.Robux
end

local function describe(cell: Cell, item: Types.Item?, isOwned: boolean)
	if item then
		local creator = string.gsub(item.creator, "[&<>]", RICH_TEXT_ESCAPES)
		cell.creator.Text = `By: @{creator}{if item.creatorVerified then ` {VERIFIED_BADGE}` else ""}`
		cell.name.Text = item.name
	end
	cell.price.Text, cell.price.TextColor3 = priceLine(item, isOwned)

	local purchase = cell.actions[1]
	local canBuy = not isOwned and item ~= nil and item.price ~= nil
	if not canBuy and GuiService.SelectedObject == purchase then
		GuiService.SelectedObject = cell.root
	end
	purchase.Visible = canBuy
end

local function refresh(self: ItemGrid)
	local items = self.items
	if not items then
		return
	end
	local offer: Offer = { assetIds = {}, total = 0, shownCount = #self.cells, ownedCount = 0, unknownCount = 0 }
	for _, cell in self.cells do
		local item = items[cell.assetId]
		local isOwned = Ownership.isOwned(cell.assetId)
		describe(cell, item, isOwned)
		if isOwned then
			offer.ownedCount += 1
		elseif not item then
			offer.unknownCount += 1
		elseif item.price then
			table.insert(offer.assetIds, item.id)
			offer.total += item.price
		end
	end
	activate(self, self.active)
	if self.onOffer then
		self.onOffer(offer)
	end
end

function ItemGrid.new(onPurchase: (assetId: number) -> (), properties: { [string]: any }): ItemGrid
	local frame: any = New("ScrollingFrame", {
		Name = "Items",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarImageColor3 = Theme.Color.Line,
		ScrollBarThickness = 10,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		-- Gamepads skip the grid on their way from the buttons around it while either of these is on.
		Selectable = false,
		SelectionGroup = false,
	}, {
		New("UIGridLayout", {
			CellPadding = UDim2.fromOffset(CELL_GAP, CELL_GAP),
			CellSize = UDim2.fromOffset(CELL_SIZE.X, CELL_SIZE.Y),
			FillDirectionMaxCells = COLUMNS,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		New("UIPadding", { PaddingTop = UDim.new(0, TOP_PADDING) }),
	})
	for property, value in properties do
		frame[property] = value
	end
	local self = setmetatable(
		{
			frame = frame,
			onPurchase = onPurchase,
			onOffer = nil,
			pieceAction = nil,
			buttonHeight = 61,
			buttonsAbove = {},
			buttonsBelow = {},
			cells = {},
			items = nil,
			active = nil,
			version = 0,
		} :: Fields,
		ItemGrid
	)
	frame.SelectionChanged:Connect(function(_, _, selected: GuiObject?)
		local cell = cellAround(self, selected)
		activate(self, cell)
		if cell then
			leadNeighboursTo(self, cell)
			if cell.root == selected then
				setActionsSelectable(cell, false)
			end
		end
	end)
	Ownership.Changed:Connect(function()
		refresh(self)
	end)
	return self
end

-- Gamepads return from these buttons to the cell they were on last.
function ItemGrid.setNeighbours(self: ItemGrid, above: { GuiButton }, below: { GuiButton })
	leadNeighboursTo(self, nil)
	self.buttonsAbove = above
	self.buttonsBelow = below
	leadNeighboursTo(self, self.cells[1])
end

local function createLine(top: number, height: number, properties: { [string]: any }): TextLabel
	local label: any = New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 0, height),
		Text = "",
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for property, value in properties do
		label[property] = value
	end
	return label
end

local function createOverlay(actions: { TextButton }): Frame
	return New("Frame", {
		Name = "Actions",
		BackgroundColor3 = Theme.Color.Ink,
		BackgroundTransparency = 0.8,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 2,
	}, {
		New("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
		Shape.corner(10),
		table.unpack(actions :: { Instance }),
	})
end

local function createPicture(thumbnail: ImageLabel, overlay: Frame): Frame
	return New("Frame", {
		Name = "Picture",
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, 0, 0, CELL_SIZE.X),
	}, {
		New("UIGradient", { Color = PICTURE_SHADE, Rotation = 45 }),
		Shape.corner(10),
		thumbnail,
		overlay,
	})
end

local function connectReveal(self: ItemGrid, cell: Cell)
	local root = cell.root
	root.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			activate(self, cell)
		end
	end)
	root.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement and self.active == cell then
			activate(self, nil)
		end
	end)
	root.Activated:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			activate(self, if self.active == cell then nil else cell)
		elseif GuiService.SelectedObject == root then
			setActionsSelectable(cell, true)
			GuiService.SelectedObject = (availableAction(cell) or root) :: any
		end
	end)
end

local function createActions(self: ItemGrid, assetId: number, pieceAction: PieceAction?): { TextButton }
	local properties = {
		-- A darkened Purchase would look like Try.
		AutoButtonColor = false,
		Size = UDim2.new(1, -11, 0, self.buttonHeight),
		TextSize = 24,
	}
	local actions = {
		Button.new("Purchase", "Buy", function()
			self.onPurchase(assetId)
		end, properties, PURCHASE_COOLDOWN),
	}
	if pieceAction then
		table.insert(
			actions,
			Button.new(pieceAction.label, pieceAction.style, function()
				pieceAction.run(assetId)
			end, properties, pieceAction.cooldown)
		)
	end
	for order, action in actions do
		action.LayoutOrder = order
	end
	return actions
end

local function createCell(self: ItemGrid, assetId: number, pieceAction: PieceAction?): Cell
	local actions = createActions(self, assetId, pieceAction)
	local overlay = createOverlay(actions)
	local thumbnail: ImageLabel = New("ImageLabel", {
		Name = "Thumbnail",
		BackgroundTransparency = 1,
		Image = `rbxthumb://type=Asset&id={assetId}&w=420&h=420`,
		Size = UDim2.fromScale(1, 1),
	}, { Shape.corner(10) })
	local creator = createLine(236, 22, {
		FontFace = Theme.Font.BodyBold,
		RichText = true,
		TextColor3 = Theme.Color.Muted,
		TextSize = 20,
	})
	local name = createLine(258, 46, {
		FontFace = Theme.Font.Label,
		TextColor3 = Theme.Color.Text,
		TextSize = 20,
		TextWrapped = true,
	})
	local price = createLine(306, 30, {
		FontFace = Theme.Font.Title,
		Text = "...",
		TextColor3 = Theme.Color.Muted,
		TextSize = 26,
	})
	local root: TextButton = New("TextButton", {
		Name = tostring(assetId),
		BackgroundTransparency = 1,
		Parent = self.frame,
		Text = "",
	}, { createPicture(thumbnail, overlay), creator, name, price })

	local cell: Cell = {
		assetId = assetId,
		root = root,
		thumbnail = thumbnail,
		overlay = overlay,
		actions = actions,
		creator = creator,
		name = name,
		price = price,
	}
	connectReveal(self, cell)
	return cell
end

local function cellOf(self: ItemGrid, assetId: number): Cell?
	for _, cell in self.cells do
		if cell.assetId == assetId then
			return cell
		end
	end
	return nil
end

-- A gamepad on a cell that isn't among the new ones goes to the cell that takes its place.
local function replaceCells(self: ItemGrid, cells: { Cell })
	local before = self.cells
	local selected = cellAround(self, GuiService.SelectedObject)
	local focus: Cell? = cells[1]
	if selected then
		local place = table.find(before, selected) :: number
		focus = if table.find(cells, selected) then selected else cells[math.min(place, #cells)]
	end

	self.cells = cells
	for order, cell in cells do
		cell.root.LayoutOrder = order
	end
	local rows = math.ceil(#cells / COLUMNS)
	self.frame.CanvasSize = UDim2.fromOffset(0, TOP_PADDING + rows * (CELL_SIZE.Y + CELL_GAP))
	leadNeighboursTo(self, focus)
	if selected and selected ~= focus then
		GuiService.SelectedObject = (if focus then focus.root else nil) :: any
	end

	for _, cell in before do
		if not table.find(cells, cell) then
			if self.active == cell then
				self.active = nil
			end
			cell.root:Destroy()
		end
	end
end

function ItemGrid.clear(self: ItemGrid)
	self.version += 1
	self.items = nil
	self.active = nil
	leadNeighboursTo(self, nil)
	for _, cell in self.cells do
		cell.root:Destroy()
	end
	table.clear(self.cells)
	self.frame.CanvasPosition = Vector2.zero
	self.frame.CanvasSize = UDim2.new()
end

-- Yields until prices are known. `pieceIds` are clothing and accessories, `bodyIds` can only be bought. Items
-- that were on show already keep their cells, so a changed look doesn't scroll the grid back to the top.
function ItemGrid.show(self: ItemGrid, pieceIds: { number }, bodyIds: { number })
	self.version += 1
	self.items = nil
	local version = self.version

	local assetIds = table.move(bodyIds, 1, #bodyIds, #pieceIds + 1, table.clone(pieceIds))
	local cells: { Cell } = {}
	local newIds: { number } = {}
	for order, assetId in assetIds do
		local shown = cellOf(self, assetId)
		if not shown then
			table.insert(newIds, assetId)
		end
		cells[order] = shown or createCell(self, assetId, if order <= #pieceIds then self.pieceAction else nil)
	end
	replaceCells(self, cells)

	Ownership.lookUp(newIds)
	local items = ItemDetails.fetch(assetIds)
	if self.version == version then
		self.items = items
		refresh(self)
	end
end

return ItemGrid
