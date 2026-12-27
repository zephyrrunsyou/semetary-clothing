--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local New = require(script.Parent.Parent.Ui.New)
local Shape = require(script.Parent.Parent.Ui.Shape)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(ReplicatedStorage.Shared.Types)

type Spender = Types.Spender
type Purchase = Types.Purchase

-- 50 pixels per stud.
local CANVAS = Vector2.new(1400, 800)
local HEADER_HEIGHT = 110
local BODY_HEIGHT = CANVAS.Y - HEADER_HEIGHT
local MARGIN = 56
local ROW_HEIGHT = 130
local PICTURE_SIZE = 98
local SOFT_TEXT = 0.25

local TITLE_STUDS = UDim2.fromScale(20, 4.2)
local TITLE_GAP_STUDS = 0.4
-- Roblox draws text at 100 pixels at most, before any UIScale.
local TITLE_SCALE = 2

local SCROLL_SPEED = 45
local SCROLL_REST_SECONDS = 4
-- How much of the way to its target the list moves per second.
local SCROLL_EASE = 3
local SCROLL_MAX_DISTANCE = 150

local LOAD_ATTEMPTS = 5
local SECONDS_BETWEEN_ATTEMPTS = 3
local COUNTDOWN_STEP_SECONDS = 0.25
local SLIDE_IN = TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

type Board = {
	screen: SurfaceGui,
	header: TextLabel,
	list: Frame,
	layout: UIListLayout,
	emptyNote: TextLabel,
	scrollStartedAt: number,
	scrolled: number,
}

local BoardsController = {}

local function createText(properties: { [string]: any }): TextLabel
	local label: any = New("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Font.Label,
		Size = UDim2.fromScale(1, 1),
		TextColor3 = Theme.Color.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for property, value in properties do
		label[property] = value
	end
	return label
end

-- Diagonal bands that fade between `strength` and nothing. `width` is a share of the frame.
local function createBands(rotation: number, width: number, strength: number): Frame
	return New("Frame", {
		Name = "Bands",
		BackgroundColor3 = Theme.Color.Ink,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, {
		New("UIGradient", {
			Rotation = rotation,
			Scale = width,
			TileMode = Enum.GradientTileMode.Mirror,
			Transparency = NumberSequence.new(1 - strength, 1),
		}),
	})
end

-- `text` may hold rich text tags.
local function createTitle(name: string, text: string): BillboardGui
	return New("BillboardGui", {
		Name = name,
		ExtentsOffsetWorldSpace = Vector3.new(0, 1, 0),
		LightInfluence = 0,
		Parent = playerGui,
		ResetOnSpawn = false,
		Size = TITLE_STUDS,
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, TITLE_GAP_STUDS, 0),
	}, {
		New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1 / TITLE_SCALE, 1 / TITLE_SCALE),
		}, {
			New("UIScale", { Scale = TITLE_SCALE }),
			createText({
				FontFace = Theme.Font.Title,
				RichText = true,
				Text = `{text}\n↓`,
				TextScaled = true,
				TextTruncate = Enum.TextTruncate.None,
			}),
		}),
	})
end

local function createBoard(tag: string, title: string, emptyNote: string): Board
	local layout: UIListLayout = New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder })
	local list: Frame = New("Frame", {
		Name = "List",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, { layout })
	local header = createText({ TextSize = 56 })
	local note = createText({ Text = emptyNote, TextSize = 48, TextTransparency = SOFT_TEXT })

	local screen: SurfaceGui = New("SurfaceGui", {
		Name = tag,
		Active = false,
		CanvasSize = CANVAS,
		LightInfluence = 0,
		Parent = playerGui,
		ResetOnSpawn = false,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		New("Frame", {
			Name = "Header",
			BackgroundColor3 = Theme.Color.Panel,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		}, {
			header,
			New("Frame", {
				Name = "Line",
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Theme.Color.Text,
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 4),
			}),
		}),
		New("Frame", {
			Name = "Body",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(0, HEADER_HEIGHT),
			Size = UDim2.new(1, 0, 0, BODY_HEIGHT),
		}, {
			New("UIGradient", {
				Color = ColorSequence.new(Color3.fromRGB(128, 128, 134), Color3.fromRGB(92, 92, 97)),
				Rotation = 90,
			}),
			createBands(45, 0.005, 0.22),
			createBands(-45, 0.005, 0.22),
			createBands(52, 0.16, 0.3),
			note,
			list,
		}),
	})

	local billboard = createTitle(`{tag}Title`, title)
	local function adorn()
		local part = CollectionService:GetTagged(tag)[1]
		screen.Adornee = part
		billboard.Adornee = part
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(adorn)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(adorn)
	adorn()

	return {
		screen = screen,
		header = header,
		list = list,
		layout = layout,
		emptyNote = note,
		scrollStartedAt = os.clock(),
		scrolled = 0,
	}
end

local spendBoard = createBoard(
	"SpendBoard",
	`Most <font weight="regular">{Format.RobuxGlyph}</font> Spent`,
	"nobody has spent anything. respectable."
)
local purchaseBoard = createBoard("PurchaseBoard", "Live Purchases", "nothing yet. someone has to go first.")

-- Rests at the top, drifts through the rows that don't fit, rests, then starts over.
local function scrollTarget(elapsed: number, overflow: number): number
	local phase = elapsed % (overflow / SCROLL_SPEED + 2 * SCROLL_REST_SECONDS)
	return math.clamp((phase - SCROLL_REST_SECONDS) * SCROLL_SPEED, 0, overflow)
end

local function scroll(board: Board, deltaTime: number)
	local part = board.screen.Adornee :: BasePart?
	local camera = Workspace.CurrentCamera
	if not part or (part.Position - camera.CFrame.Position).Magnitude > SCROLL_MAX_DISTANCE then
		return
	end
	local overflow = math.max(0, board.layout.AbsoluteContentSize.Y - BODY_HEIGHT)
	local target = scrollTarget(os.clock() - board.scrollStartedAt, overflow)
	board.scrolled += (target - board.scrolled) * (1 - math.exp(-SCROLL_EASE * deltaTime))
	board.list.Position = UDim2.fromOffset(0, -math.round(board.scrolled))
end

local function createPicture(x: number, image: string, backdrop: Color3, corner: UICorner): ImageLabel
	return New("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = backdrop,
		BorderSizePixel = 0,
		Image = image,
		Position = UDim2.new(0, x, 0.5, 0),
		Size = UDim2.fromOffset(PICTURE_SIZE, PICTURE_SIZE),
	}, { corner })
end

local function headshotOf(userId: number): string
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
end

type SpenderRow = { frame: Frame, headshot: ImageLabel, name: TextLabel, amount: TextLabel }
local spenderRows: { SpenderRow } = {}

local function createSpenderRow(rank: number): SpenderRow
	local headshot = createPicture(176, "", Theme.Color.Panel, Shape.pill())
	Shape.outline(Theme.Color.Text, 4).Parent = headshot
	local name = createText({
		Position = UDim2.fromOffset(312, 0),
		Size = UDim2.new(0, 640, 1, 0),
		TextSize = 50,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local amount = createText({
		FontFace = Theme.Font.Title,
		Position = UDim2.new(1, -MARGIN - 380, 0, 0),
		Size = UDim2.new(0, 380, 1, 0),
		TextSize = 50,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local frame = New("Frame", {
		Name = `Rank {rank}`,
		BackgroundTransparency = 1,
		LayoutOrder = rank,
		Parent = spendBoard.list,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
	}, {
		createText({
			Position = UDim2.fromOffset(MARGIN, 0),
			Size = UDim2.new(0, 110, 1, 0),
			Text = `#{rank}`,
			TextSize = 44,
			TextTransparency = SOFT_TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		headshot,
		name,
		amount,
	})
	return { frame = frame, headshot = headshot, name = name, amount = amount }
end

-- Rows are reused, so a refresh doesn't disturb the scrolling.
local function showSpenders(spenders: { Spender })
	for rank, spender in spenders do
		local row = spenderRows[rank]
		if not row then
			row = createSpenderRow(rank)
			spenderRows[rank] = row
		end
		row.headshot.Image = headshotOf(spender.userId)
		row.name.Text = spender.name
		row.amount.Text = Format.robux(spender.spent)
	end
	for rank = #spenderRows, #spenders + 1, -1 do
		spenderRows[rank].frame:Destroy()
		spenderRows[rank] = nil
	end
	spendBoard.emptyNote.Visible = #spenders == 0
end

-- Newest first.
local purchaseRows: { Frame } = {}
local purchasesAdded = 0

local function addPurchase(purchase: Purchase): Frame
	purchasesAdded += 1
	local headshot = createPicture(MARGIN, headshotOf(purchase.userId), Theme.Color.Panel, Shape.pill())
	Shape.outline(Theme.Color.Text, 4).Parent = headshot

	local row: Frame = New("Frame", {
		Name = `Purchase {purchasesAdded}`,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = -purchasesAdded,
		Parent = purchaseBoard.list,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
	}, {
		-- Hangs from the bottom edge, so it slides down while the row opens.
		New("Frame", {
			Name = "Content",
			AnchorPoint = Vector2.new(0, 1),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		}, {
			headshot,
			createText({
				Position = UDim2.fromOffset(192, 16),
				Size = UDim2.fromOffset(780, 54),
				Text = purchase.name,
				TextSize = 46,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			createText({
				Position = UDim2.fromOffset(192, 66),
				Size = UDim2.fromOffset(780, 44),
				Text = `got {purchase.itemName}`,
				TextSize = 36,
				TextTransparency = SOFT_TEXT,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			createPicture(
				1000,
				`rbxthumb://type=Asset&id={purchase.itemId}&w=150&h=150`,
				Theme.Color.Muted,
				Shape.corner(16)
			),
			createText({
				FontFace = Theme.Font.Title,
				Position = UDim2.new(1, -MARGIN - 220, 0, 0),
				Size = UDim2.new(0, 220, 1, 0),
				Text = Format.robux(purchase.price),
				TextSize = 50,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
		}),
	})

	table.insert(purchaseRows, 1, row)
	local oldest = purchaseRows[Config.PurchasesShown + 1]
	if oldest then
		oldest:Destroy()
		purchaseRows[Config.PurchasesShown + 1] = nil
	end
	purchaseBoard.emptyNote.Visible = false
	return row
end

local function showPurchases(purchases: { Purchase })
	for _, row in purchaseRows do
		row:Destroy()
	end
	table.clear(purchaseRows)
	purchaseBoard.emptyNote.Visible = true
	for index = #purchases, 1, -1 do
		addPurchase(purchases[index])
	end
end

local function slideInPurchase(purchase: Purchase)
	local row = addPurchase(purchase)
	local open = row.Size
	row.Size = UDim2.fromScale(1, 0)
	TweenService:Create(row, SLIDE_IN, { Size = open }):Play()
	-- Back to the top, where the new row is.
	purchaseBoard.scrollStartedAt = os.clock()
end

-- Yields. nil when the server kept failing; the live events still fill the boards then.
local function loadBoards(): Types.Boards?
	for attempt = 1, LOAD_ATTEMPTS do
		local ok, result = pcall(function(): Types.Boards
			return Net.GetBoards:InvokeServer()
		end)
		if ok then
			return result
		end
		warn(`Couldn't load the boards, attempt {attempt}: {result}`)
		task.wait(SECONDS_BETWEEN_ATTEMPTS)
	end
	return nil
end

function BoardsController.start()
	purchaseBoard.header.Text = "everything goes straight to your inventory"

	local refreshAt = 0
	task.spawn(function()
		while true do
			spendBoard.header.Text = `Updates in: {Format.countdown(refreshAt - Workspace:GetServerTimeNow())}`
			task.wait(COUNTDOWN_STEP_SECONDS)
		end
	end)
	RunService.PreRender:Connect(function(deltaTime)
		scroll(spendBoard, deltaTime)
		scroll(purchaseBoard, deltaTime)
	end)

	Net.SpendersChanged.OnClientEvent:Connect(function(spenders: { Spender }, nextRefreshAt: number)
		refreshAt = nextRefreshAt
		showSpenders(spenders)
	end)
	Net.PurchaseMade.OnClientEvent:Connect(slideInPurchase)

	local boards = loadBoards()
	if boards then
		refreshAt = boards.refreshAt
		showSpenders(boards.spenders)
		showPurchases(boards.purchases)
	end
end

return BoardsController
