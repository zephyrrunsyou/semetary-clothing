--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.Ui.Button)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local ItemDetails = require(ReplicatedStorage.Shared.ItemDetails)
local New = require(script.Parent.Parent.Ui.New)
local OutfitCard = require(script.Parent.Parent.Ui.OutfitCard)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(ReplicatedStorage.Shared.Types)
local ViewerController = require(script.Parent.ViewerController)
local Window = require(script.Parent.Parent.Ui.Window)

local TITLE = "All Fits"

-- Two rows of five cards, or one row of four on a phone.
local SIZE = Vector2.new(1420, 920)
local COMPACT_SIZE = Vector2.new(1172, 512)
local COLUMNS = 5
local CARDS_PER_PAGE = 10
local COMPACT_CARDS_PER_PAGE = 4

local TOP_MARGIN = 18
-- Holds an arrow on either side of the cards.
local SIDE_MARGIN = 96
local CARD_GAP = 12
local ARROW_SIZE = UDim2.fromOffset(72, 200)

local FILTERS_WIDTH = 366
local FILTER_GAP = 10
local FILTER_HEIGHT = 64
-- 44 pixels high on a phone of 844 x 390.
local COMPACT_FILTER_HEIGHT = 72

local BUILDS_AT_ONCE = 3

type Filter = { label: string, outfits: { Types.Outfit } }

local FILTERS: { Filter } = {
	{ label = "All", outfits = Catalog.OutfitsAcrossStreet },
	{ label = "White", outfits = Catalog.Outfits.Light },
	{ label = "Black", outfits = Catalog.Outfits.Dark },
}

local BrowseController = {}

local chosenFilter = FILTERS[1]
local page = 1
local cardsPerPage = CARDS_PER_PAGE

local cards: { OutfitCard.OutfitCard } = {}
-- Cards on the page that wait for an avatar because their mannequin hasn't streamed in.
local unbuilt: { OutfitCard.OutfitCard } = {}
local runningBuilds = 0

local window = Window.new(TITLE, SIZE, COMPACT_SIZE)
local filterBar: Frame = New("Frame", {
	Name = "Filters",
	BackgroundTransparency = 1,
	LayoutOrder = 2,
	Parent = window.header,
})
local filterButtons: { [Filter]: TextButton } = {}

local function pageCount(): number
	return math.ceil(#chosenFilter.outfits / cardsPerPage)
end

local function updateHeader()
	window:setTitle(TITLE, `{page} / {pageCount()}`)
	for filter, button in filterButtons do
		local isChosen = filter == chosenFilter
		button.BackgroundColor3 = if isChosen then Theme.Color.Text else Theme.Color.Cell
		button.TextColor3 = if isChosen then Theme.Color.Ink else Theme.Color.Text
	end
end

-- The fit of the day comes first, unless the filter leaves it out.
local function filteredOutfits(fitOfTheDay: Types.Outfit): { Types.Outfit }
	local outfits = table.clone(chosenFilter.outfits)
	local index = table.find(outfits, fitOfTheDay)
	if index then
		table.remove(outfits, index)
		table.insert(outfits, 1, fitOfTheDay)
	end
	return outfits
end

local function view(code: string)
	ViewerController.viewOutfit(code, BrowseController.open)
end

local function createCard(index: number): OutfitCard.OutfitCard
	local column = (index - 1) % COLUMNS
	local row = (index - 1) // COLUMNS
	return OutfitCard.new(view, {
		Parent = window.body,
		Position = UDim2.fromOffset(
			SIDE_MARGIN + column * (OutfitCard.Size.X + CARD_GAP) + OutfitCard.Size.X / 2,
			TOP_MARGIN + row * (OutfitCard.Size.Y + CARD_GAP) + OutfitCard.Size.Y / 2
		),
		-- Gamepads start at the card with the lowest.
		SelectionOrder = if index == 1 then -1 else 0,
	})
end

local function clearCards()
	table.clear(unbuilt)
	for _, card in cards do
		card:clear()
	end
end

local function buildAvatars()
	runningBuilds += 1
	while #unbuilt > 0 do
		local card = table.remove(unbuilt, 1) :: OutfitCard.OutfitCard
		card:buildAvatar()
	end
	runningBuilds -= 1
end

local function distinctItemIds(outfits: { Types.Outfit }): { number }
	local ids: { number } = {}
	local isListed: { [number]: boolean } = {}
	for _, outfit in outfits do
		for _, id in Catalog.itemIds(outfit) do
			if not isListed[id] then
				isListed[id] = true
				table.insert(ids, id)
			end
		end
	end
	return ids
end

-- Yields until the prices are known. The player may have turned the page by then.
local function showPrices(outfits: { Types.Outfit })
	local items = ItemDetails.fetch(distinctItemIds(outfits))
	for index, outfit in outfits do
		if cards[index].outfit == outfit then
			cards[index]:showPrice(items)
		end
	end
end

local function showPage()
	updateHeader()
	clearCards()

	local fitOfTheDay = Catalog.fitOfTheDay(os.time())
	local outfits = filteredOutfits(fitOfTheDay)
	local shown = table.move(outfits, (page - 1) * cardsPerPage + 1, page * cardsPerPage, 1, {})
	for index, outfit in shown do
		local card = cards[index] or createCard(index)
		cards[index] = card
		card:show(outfit, outfit == fitOfTheDay)
		if not card:copyMannequin() then
			table.insert(unbuilt, card)
		end
	end

	for _ = runningBuilds + 1, BUILDS_AT_ONCE do
		task.spawn(buildAvatars)
	end
	task.spawn(showPrices, shown)
end

local function turnPage(step: number)
	page = (page - 1 + step) % pageCount() + 1
	showPage()
end

local function chooseFilter(filter: Filter)
	chosenFilter = filter
	page = 1
	showPage()
end

local function arrange(isCompact: boolean)
	filterBar.Size = UDim2.fromOffset(FILTERS_WIDTH, if isCompact then COMPACT_FILTER_HEIGHT else FILTER_HEIGHT)

	local outfitsBefore = (page - 1) * cardsPerPage
	cardsPerPage = if isCompact then COMPACT_CARDS_PER_PAGE else CARDS_PER_PAGE
	page = outfitsBefore // cardsPerPage + 1
	if window.isOpen then
		showPage()
	end
end

local function createFilterButton(filter: Filter, order: number): TextButton
	return Button.new(filter.label, "Ink", function()
		chooseFilter(filter)
	end, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Parent = filterBar,
		Position = UDim2.fromScale((order - 0.5) / #FILTERS, 0.5),
		Size = UDim2.new(1 / #FILTERS, -FILTER_GAP, 1, 0),
		TextSize = 24,
	})
end

local function createArrow(text: string, x: UDim, step: number)
	Button.new(text, "Ink", function()
		turnPage(step)
	end, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Color.Cell,
		Parent = window.body,
		Position = UDim2.new(x, UDim.new(0.5, 0)),
		Size = ARROW_SIZE,
		TextSize = 48,
	})
end

function BrowseController.open()
	if not window.isOpen then
		showPage()
		window:open()
	end
end

function BrowseController.start()
	for order, filter in FILTERS do
		filterButtons[filter] = createFilterButton(filter, order)
	end
	createArrow("<", UDim.new(0, SIDE_MARGIN / 2), -1)
	createArrow(">", UDim.new(1, -SIDE_MARGIN / 2), 1)

	arrange(window.isCompact)
	window.onCompactChanged = arrange
	window.onHidden = clearCards
end

return BrowseController
