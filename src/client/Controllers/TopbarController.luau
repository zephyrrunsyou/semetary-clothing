--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BrowseController = require(script.Parent.BrowseController)
local ChatController = require(script.Parent.ChatController)
local CommunityController = require(script.Parent.CommunityController)
local CrowdController = require(script.Parent.CrowdController)
local Icon = require(script.Parent.Parent.Ui.Icon)
local MovementController = require(script.Parent.MovementController)
local MusicController = require(script.Parent.MusicController)
local Net = require(ReplicatedStorage.Shared.Net)
local New = require(script.Parent.Parent.Ui.New)
local Notices = require(script.Parent.Parent.Ui.Notices)
local PhotoController = require(script.Parent.PhotoController)
local PoseController = require(script.Parent.PoseController)
local RandomFitController = require(script.Parent.RandomFitController)
local Responsive = require(script.Parent.Parent.Ui.Responsive)
local SaveController = require(script.Parent.SaveController)
local Shape = require(script.Parent.Parent.Ui.Shape)
local Theme = require(script.Parent.Parent.Ui.Theme)
local ViewerController = require(script.Parent.ViewerController)
local Window = require(script.Parent.Parent.Ui.Window)

-- Roblox's own buttons, which the chips sit beside, look like this and don't scale with the screen.
local CHIP_COLOR = Color3.fromRGB(18, 18, 21)
local CHIP_TRANSPARENCY = 0.08
local CHIP_HEIGHT = 44
local CHIP_TOP = 12
local CHIP_GAP = 8
local EDGE_MARGIN = 16

local ICON_SIZE = 22
local LABEL_PADDING = 16
local HIGHLIGHT_INSET = 4
local HIGHLIGHT_TRANSPARENCY = 0.86
local HIGHLIGHT_FADE = TweenInfo.new(0.1)
local PAUSED_TRANSPARENCY = 0.6

-- Leaves room for the longest song name at the largest text size a player can choose.
local MIN_WIDTH_FOR_LABELS = 920

local MENU_TOP = CHIP_TOP + CHIP_HEIGHT + CHIP_GAP
local MENU_WIDTH = 260
local MENU_PADDING = 6
-- On a phone the menu covers the code button, whose text would show through the chips' transparency.
local MENU_TRANSPARENCY = 0.03
local MENU_SLIDE = TweenInfo.new(0.2, Enum.EasingStyle.Quint)
local ROW_HEIGHT = 52
local CLOSE_ACTION = "CloseActionsMenu"

type Look = { icon: string, label: string }
type Item = {
	button: TextButton,
	icon: TextLabel,
	label: TextLabel,
	padding: UIPadding,
	highlight: Frame,
	-- Keeps the highlight on while the item's menu is open.
	isHeld: boolean,
}

local player = Players.LocalPlayer

local screen: ScreenGui = New("ScreenGui", {
	Name = "Topbar",
	-- Above the windows, so the menu never opens behind one.
	DisplayOrder = 25,
	Parent = player:WaitForChild("PlayerGui"),
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local rows: ScrollingFrame = New("ScrollingFrame", {
	Name = "Rows",
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(),
	Position = UDim2.fromOffset(MENU_PADDING, MENU_PADDING),
	ScrollBarImageColor3 = Theme.Color.Line,
	ScrollBarThickness = 4,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Selectable = false,
}, { New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
local menu: Frame = New("Frame", {
	Name = "ActionsMenu",
	Active = true,
	BackgroundColor3 = CHIP_COLOR,
	BackgroundTransparency = MENU_TRANSPARENCY,
	ClipsDescendants = true,
	Parent = screen,
	Position = UDim2.fromOffset(CHIP_GAP, MENU_TOP),
	Size = UDim2.fromOffset(MENU_WIDTH, 0),
	Visible = false,
}, { Shape.corner(14), rows })

local actionsChip: Item
local rowCount = 0
local menuHeight = 0
local isMenuOpen = false

local TopbarController = {}

local function updateHighlight(item: Item)
	local isLit = item.isHeld or item.button.GuiState ~= Enum.GuiState.Idle
	local transparency = if isLit then HIGHLIGHT_TRANSPARENCY else 1
	TweenService:Create(item.highlight, HIGHLIGHT_FADE, { BackgroundTransparency = transparency }):Play()
end

local function createInset(name: string, cornerRadius: UDim): Frame
	return New("Frame", {
		Name = name,
		BackgroundColor3 = Theme.Color.Text,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(HIGHLIGHT_INSET, HIGHLIGHT_INSET),
		Size = UDim2.new(1, -2 * HIGHLIGHT_INSET, 1, -2 * HIGHLIGHT_INSET),
	}, { New("UICorner", { CornerRadius = cornerRadius }) })
end

local function createItem(
	look: Look,
	textSize: number,
	cornerRadius: UDim,
	onActivated: () -> (),
	properties: { [string]: any }
): Item
	local icon = Icon.new(look.icon, ICON_SIZE, { LayoutOrder = 1 })
	local label: TextLabel = New("TextLabel", {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = Theme.Font.BodyBold,
		LayoutOrder = 2,
		Size = UDim2.fromScale(0, 1),
		Text = look.label,
		TextColor3 = Theme.Color.Text,
		TextSize = textSize,
	})
	local padding = Shape.padding(LABEL_PADDING, 0)
	local highlight = createInset("Highlight", cornerRadius)
	local selection = createInset("Selection", cornerRadius)
	Shape.outline(Theme.Color.Text, 2).Parent = selection
	local button: any = New("TextButton", {
		Name = look.label,
		AutoButtonColor = false,
		SelectionImageObject = selection,
		Text = "",
	}, {
		New("UICorner", { CornerRadius = cornerRadius }),
		highlight,
		New("Frame", {
			Name = "Content",
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 1),
		}, {
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
			padding,
			icon,
			label,
		}),
	})
	for property, value in properties do
		button[property] = value
	end

	local item: Item = {
		button = button,
		icon = icon,
		label = label,
		padding = padding,
		highlight = highlight,
		isHeld = false,
	}
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		updateHighlight(item)
	end)
	button.Activated:Connect(onActivated)
	return item
end

local function createChip(look: Look, onActivated: () -> (), properties: { [string]: any }): Item
	local chip = createItem(look, 16, UDim.new(0.5, 0), onActivated, properties)
	chip.button.AutomaticSize = Enum.AutomaticSize.X
	chip.button.BackgroundColor3 = CHIP_COLOR
	chip.button.BackgroundTransparency = CHIP_TRANSPARENCY
	chip.button.Size = UDim2.fromOffset(0, CHIP_HEIGHT)
	return chip
end

-- Roblox draws its chat over everything in the game. It would cover the menu, which opens in the same corner, and
-- the top of a window.
local function updateChat()
	ChatController.setVisible(not isMenuOpen and not Window.isAnyOpen())
end

local function setMenuOpen(isOpen: boolean)
	if isMenuOpen == isOpen then
		return
	end
	isMenuOpen = isOpen
	actionsChip.isHeld = isOpen
	updateHighlight(actionsChip)
	updateChat()

	menu.Visible = true
	local height = if isOpen then menuHeight else 0
	local slide = TweenService:Create(menu, MENU_SLIDE, { Size = UDim2.fromOffset(MENU_WIDTH, height) })
	slide.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			menu.Visible = isMenuOpen
		end
	end)
	slide:Play()

	if isOpen then
		rows.CanvasPosition = Vector2.zero
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService:Select(rows)
		end
		ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, inputState): Enum.ContextActionResult?
			if inputState == Enum.UserInputState.Begin then
				setMenuOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	else
		ContextActionService:UnbindAction(CLOSE_ACTION)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(menu) then
			GuiService.SelectedObject = nil
		end
	end
end

local function fitMenu(viewport: Vector2)
	local contentHeight = rowCount * ROW_HEIGHT + 2 * MENU_PADDING
	menuHeight = math.min(contentHeight, viewport.Y - MENU_TOP - EDGE_MARGIN)
	rows.Size = UDim2.new(1, -2 * MENU_PADDING, 0, menuHeight - 2 * MENU_PADDING)
	if isMenuOpen then
		menu.Size = UDim2.fromOffset(MENU_WIDTH, menuHeight)
	end
end

local function addRow(look: Look, onActivated: () -> ()): Item
	rowCount += 1
	return createItem(look, 18, UDim.new(0, 10), onActivated, {
		BackgroundTransparency = 1,
		LayoutOrder = rowCount,
		Parent = rows,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
	})
end

local function addToggle(off: Look, on: Look, toggle: () -> boolean)
	local row: Item
	row = addRow(off, function()
		local look = if toggle() then on else off
		row.icon.Text = look.icon
		row.label.Text = look.label
	end)
end

local function addAction(look: Look, run: () -> ())
	addRow(look, function()
		setMenuOpen(false)
		run()
	end)
end

local function inviteFriends()
	local ok, canInvite = pcall(function()
		local isAllowed = SocialService:CanSendGameInviteAsync(player)
		if isAllowed then
			SocialService:PromptGameInvite(player)
		end
		return isAllowed
	end)
	if not (ok and canInvite) then
		Notices.show("roblox won't let you invite anyone. tragic")
	end
end

local function isInside(object: GuiObject, input: InputObject): boolean
	local point = Vector2.new(input.Position.X, input.Position.Y)
	local topLeft = object.AbsolutePosition
	return point:Max(topLeft) == point and point:Min(topLeft + object.AbsoluteSize) == point
end

local function closeMenuOnOutsidePress(input: InputObject)
	local isPress = input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
	if isPress and not isInside(menu, input) and not isInside(actionsChip.button, input) then
		setMenuOpen(false)
	end
end

local function fillMenu()
	addToggle(
		{ icon = "person-running", label = "Sprint" },
		{ icon = "person-walking", label = "Walk" },
		MovementController.toggleSprint
	)
	addAction({ icon = "floppy-disk", label = "Save To Roblox" }, SaveController.open)
	addAction({ icon = "person-standing-arrow-reverse", label = "Reset Avatar" }, function()
		Net.ResetAvatar:FireServer()
	end)
	addAction({ icon = "two-stacked-dice", label = "Random Fit" }, RandomFitController.visit)
	addAction({ icon = "photo-camera", label = "Photo Mode" }, PhotoController.enter)
	addToggle(
		{ icon = "pause-large", label = "Stop Animations" },
		{ icon = "play-large", label = "Play Animations" },
		PoseController.toggleFrozen
	)
	addToggle(
		{ icon = "eye-slash", label = "Hide Players" },
		{ icon = "eye", label = "Show Players" },
		CrowdController.toggleHidden
	)
	addAction({ icon = "person-plus", label = "Invite Friends" }, inviteFriends)
	addAction({ icon = "three-people", label = "Join Community" }, CommunityController.askToJoin)
	addAction({ icon = "skip-next-large", label = "Next Song" }, MusicController.skip)
end

local function createChips(): { Item }
	local left: Frame = New("Frame", {
		Name = "Left",
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = screen,
		Position = UDim2.fromOffset(CHIP_GAP, CHIP_TOP),
		Size = UDim2.fromOffset(0, CHIP_HEIGHT),
	}, {
		New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, CHIP_GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	actionsChip = createChip({ icon = "three-bars-horizontal", label = "Actions" }, function()
		setMenuOpen(not isMenuOpen)
	end, { LayoutOrder = 1, Parent = left })
	local wearing = createChip(
		{ icon = "person-standing", label = "Currently Wearing" },
		ViewerController.viewWorn,
		{ LayoutOrder = 2, Parent = left }
	)
	local browse = createChip(
		{ icon = "four-squares-grid", label = "All Fits" },
		BrowseController.open,
		{ LayoutOrder = 3, Parent = left }
	)
	local music = createChip({ icon = "music-note", label = "Music" }, MusicController.toggle, {
		AnchorPoint = Vector2.new(1, 0),
		Parent = screen,
		Position = UDim2.new(1, -EDGE_MARGIN, 0, CHIP_TOP),
	})

	local function showSong(name: string, isPlaying: boolean)
		music.label.Text = if isPlaying then `Currently Playing: {name}` else "Music Paused"
		music.icon.TextTransparency = if isPlaying then 0 else PAUSED_TRANSPARENCY
	end
	MusicController.Changed:Connect(showSong)
	showSong(MusicController.current())

	return { actionsChip, wearing, browse, music }
end

function TopbarController.start()
	local chips = createChips()
	local function fitLabels()
		local hasLabels = screen.AbsoluteSize.X >= MIN_WIDTH_FOR_LABELS or not Icon.isSupported()
		local padding = UDim.new(0, if hasLabels then LABEL_PADDING else (CHIP_HEIGHT - ICON_SIZE) / 2)
		for _, chip in chips do
			chip.label.Visible = hasLabels
			chip.padding.PaddingLeft = padding
			chip.padding.PaddingRight = padding
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitLabels)
	fitLabels()

	fillMenu()
	Responsive.observe(fitMenu)
	UserInputService.InputBegan:Connect(closeMenuOnOutsidePress)
	Window.OpenChanged:Connect(function(isWindowOpen)
		if isWindowOpen then
			setMenuOpen(false)
		end
		updateChat()
	end)
end

return TopbarController
