--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Format)
local ItemDetails = require(ReplicatedStorage.Shared.ItemDetails)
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
local TRY_COOLDOWN: Button.Cooldown = { label = "Trying...", seconds = 1 }

local VERIFIED_BADGE = `<font color="#2E86FF">{utf8.char(0xE000)}</font>`
local RICH_TEXT_ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" }

local ItemGrid = {}
ItemGrid.__index = ItemGrid

type Cell = {
	assetId: number,
	root: TextButton,
	thumbnail: ImageLabel,
	overlay: Frame,
	-- Purchase, then Try when the grid offers it.
	actions: { TextButton },
	creator: TextLabel,
	name: TextLabel,
	price: TextLabel,
}
type Fields = {
	frame: ScrollingFrame,
	onPurchase: (assetId: number) -> (),
	-- Without it the cells only offer Purchase.
	onTry: ((assetId: number) -> ())?,
	-- Of the buttons in cells that are still to be shown.
	buttonHeight: number,
	buttonsAbove: { GuiButton },
	buttonsBelow: { GuiButton },
	cells: { Cell },
	active: Cell?,
	version: number,
}
export type ItemGrid = typeof(setmetatable({} :: Fields, ItemGrid))

export type Offer = {
	-- What can be bought, in the order it is shown.
	assetIds: { number },
	total: number,
	-- False when Roblox said nothing about some of the items.
	isComplete: boolean,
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

function ItemGrid.new(
	onPurchase: (assetId: number) -> (),
	onTry: ((assetId: number) -> ())?,
	properties: { [string]: any }
): ItemGrid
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
			onTry = onTry,
			buttonHeight = 61,
			buttonsAbove = {},
			buttonsBelow = {},
			cells = {},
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

local function createActions(self: ItemGrid, assetId: number): { TextButton }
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
	local onTry = self.onTry
	if onTry then
		table.insert(
			actions,
			Button.new("Try", "Try", function()
				onTry(assetId)
			end, properties, TRY_COOLDOWN)
		)
	end
	for order, action in actions do
		action.LayoutOrder = order
	end
	return actions
end

local function createCell(self: ItemGrid, assetId: number, order: number): Cell
	local actions = createActions(self, assetId)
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
		LayoutOrder = order,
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

local function describe(self: ItemGrid, cell: Cell, item: Types.Item?)
	if not item then
		cell.price.Text = "Unavailable"
		return
	end
	local creator = string.gsub(item.creator, "[&<>]", RICH_TEXT_ESCAPES)
	cell.creator.Text = `By: @{creator}{if item.creatorVerified then ` {VERIFIED_BADGE}` else ""}`
	cell.name.Text = item.name
	if item.price then
		cell.price.Text = if item.price > 0 then Format.robux(item.price) else "Free"
		cell.price.TextColor3 = Theme.Color.Robux
		return
	end
	cell.price.Text = "Off-Sale"
	local purchase = cell.actions[1]
	if GuiService.SelectedObject == purchase then
		GuiService.SelectedObject = cell.root
	end
	purchase.Visible = false
	activate(self, self.active)
end

function ItemGrid.clear(self: ItemGrid)
	self.version += 1
	self.active = nil
	leadNeighboursTo(self, nil)
	for _, cell in self.cells do
		cell.root:Destroy()
	end
	table.clear(self.cells)
	self.frame.CanvasPosition = Vector2.zero
	self.frame.CanvasSize = UDim2.new()
end

-- Yields until prices are known. Returns nil when `clear` or another `show` replaced this one meanwhile.
function ItemGrid.show(self: ItemGrid, assetIds: { number }): Offer?
	local wasSelected = cellAround(self, GuiService.SelectedObject) ~= nil
	self:clear()
	local version = self.version
	for order, assetId in assetIds do
		table.insert(self.cells, createCell(self, assetId, order))
	end
	local rows = math.ceil(#assetIds / COLUMNS)
	self.frame.CanvasSize = UDim2.fromOffset(0, TOP_PADDING + rows * (CELL_SIZE.Y + CELL_GAP))
	local first = self.cells[1]
	leadNeighboursTo(self, first)
	if wasSelected and first then
		GuiService.SelectedObject = first.root
	end

	local items = ItemDetails.fetch(assetIds)
	if self.version ~= version then
		return nil
	end
	local offer: Offer = { assetIds = {}, total = 0, isComplete = true }
	for _, cell in self.cells do
		local item = items[cell.assetId]
		describe(self, cell, item)
		if not item then
			offer.isComplete = false
		elseif item.price then
			table.insert(offer.assetIds, item.id)
			offer.total += item.price
		end
	end
	return offer
end

return ItemGrid
