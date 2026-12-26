--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Format = require(ReplicatedStorage.Shared.Format)
local ItemDetails = require(ReplicatedStorage.Shared.ItemDetails)
local Types = require(ReplicatedStorage.Shared.Types)

local Button = require("./Button")
local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

local CELL_SIZE = Vector2.new(227, 352)
local CELL_GAP = 12
local NAME_MAX_HEIGHT = 46
local VERIFIED_GLYPH = utf8.char(0xE000)

local ItemGrid = {}
ItemGrid.__index = ItemGrid

type Cell = {
	button: ImageButton,
	overlay: Frame,
	creator: TextLabel,
	name: TextLabel,
	price: TextLabel,
}
type Fields = {
	frame: ScrollingFrame,
	onPurchase: (assetId: number) -> (),
	-- Without it the cells only offer Purchase.
	onTry: ((assetId: number) -> ())?,
	cells: { [number]: Cell },
	active: Cell?,
	version: number,
}
export type ItemGrid = typeof(setmetatable({} :: Fields, ItemGrid))

function ItemGrid.new(
	onPurchase: (assetId: number) -> (),
	onTry: ((assetId: number) -> ())?,
	properties: { [string]: any }
): ItemGrid
	local frame: any = New("ScrollingFrame", {
		Name = "Items",
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarImageColor3 = Theme.Color.Line,
		ScrollBarThickness = 8,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		New("UIGridLayout", {
			CellPadding = UDim2.fromOffset(CELL_GAP, CELL_GAP),
			CellSize = UDim2.fromOffset(CELL_SIZE.X, CELL_SIZE.Y),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for property, value in properties do
		frame[property] = value
	end
	return setmetatable(
		{
			frame = frame,
			onPurchase = onPurchase,
			onTry = onTry,
			cells = {},
			active = nil,
			version = 0,
		} :: Fields,
		ItemGrid
	)
end

local function activate(self: ItemGrid, cell: Cell?)
	if self.active then
		self.active.overlay.Visible = false
	end
	self.active = cell
	if cell then
		cell.overlay.Visible = true
	end
end

local function textLine(order: number, properties: { [string]: any }, children: { Instance }?): TextLabel
	local label: any = New("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		Text = "",
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, children)
	for property, value in properties do
		label[property] = value
	end
	return label
end

local function createCell(self: ItemGrid, assetId: number, order: number): Cell
	local actions: { TextButton } = {
		Button.new("Purchase", "Buy", function()
			self.onPurchase(assetId)
		end, { LayoutOrder = 1, Size = UDim2.fromOffset(208, 60) }),
	}
	local onTry = self.onTry
	if onTry then
		table.insert(
			actions,
			Button.new("Try", "Try", function()
				onTry(assetId)
			end, { LayoutOrder = 2, Size = UDim2.fromOffset(208, 60) })
		)
	end

	local overlay: Frame = New("Frame", {
		Name = "Actions",
		BackgroundColor3 = Theme.Color.Ink,
		BackgroundTransparency = 0.45,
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
		Shape.corner(8),
		table.unpack(actions :: { Instance }),
	})
	local button: ImageButton = New("ImageButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Color.Cell,
		BackgroundTransparency = 0.15,
		Image = `rbxthumb://type=Asset&id={assetId}&w=420&h=420`,
		Size = UDim2.fromOffset(CELL_SIZE.X, CELL_SIZE.X),
	}, { overlay, Shape.corner(8) })

	local cell: Cell = {
		button = button,
		overlay = overlay,
		creator = textLine(1, {
			FontFace = Theme.Font.BodyBold,
			TextColor3 = Theme.Color.Muted,
			TextSize = 20,
		}),
		name = textLine(2, {
			FontFace = Theme.Font.Label,
			TextColor3 = Theme.Color.Text,
			TextSize = 19,
			TextWrapped = true,
		}, { New("UISizeConstraint", { MaxSize = Vector2.new(math.huge, NAME_MAX_HEIGHT) }) }),
		price = textLine(3, {
			FontFace = Theme.Font.Title,
			Text = "Loading...",
			TextColor3 = Theme.Color.Robux,
			TextSize = 26,
		}),
	}
	New("Frame", {
		Name = tostring(assetId),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = self.frame,
	}, {
		button,
		New("Frame", {
			Name = "Text",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, CELL_SIZE.X + 10),
			Size = UDim2.new(1, 0, 1, -CELL_SIZE.X - 10),
		}, {
			New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
			cell.creator,
			cell.name,
			cell.price,
		}),
	})

	button.MouseEnter:Connect(function()
		activate(self, cell)
	end)
	button.MouseLeave:Connect(function()
		if self.active == cell and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			activate(self, nil)
		end
	end)
	button.SelectionGained:Connect(function()
		activate(self, cell)
	end)
	button.Activated:Connect(function()
		activate(self, cell)
	end)
	return cell
end

local function describe(cell: Cell, item: Types.Item?)
	if not item then
		cell.price.Text = "Unavailable"
		cell.price.TextColor3 = Theme.Color.Muted
		return
	end
	cell.creator.Text = `By: @{item.creator}{if item.creatorVerified then ` {VERIFIED_GLYPH}` else ""}`
	cell.name.Text = item.name
	cell.price.Text = if item.price then Format.robux(item.price) else "Off-Sale"
end

-- Yields until prices are known, then returns their sum, or nil when nothing is on sale
-- or another `show` replaced this one.
function ItemGrid.show(self: ItemGrid, assetIds: { number }): number?
	self.version += 1
	local version = self.version
	activate(self, nil)
	for _, cell in self.cells do
		(cell.button.Parent :: Instance):Destroy()
	end
	table.clear(self.cells)
	self.frame.CanvasPosition = Vector2.zero
	for order, assetId in assetIds do
		self.cells[assetId] = createCell(self, assetId, order)
	end

	local items = ItemDetails.fetch(assetIds)
	if self.version ~= version then
		return nil
	end
	local total: number? = nil
	for assetId, cell in self.cells do
		local item = items[assetId]
		describe(cell, item)
		if item and item.price then
			total = (total or 0) + item.price
		end
	end
	return total
end

return ItemGrid
