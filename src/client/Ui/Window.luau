--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Button = require("./Button")
local Icon = require("./Icon")
local New = require("./New")
local Responsive = require("./Responsive")
local Shape = require("./Shape")
local Theme = require("./Theme")

local HEADER_HEIGHT = 88
local TITLE_SIZE = 40
local CLOSE_ACTION = "CloseWindow"

local SCREEN_MARGIN = 8
-- A window that would have to shrink further than this uses its compact size.
local SMALLEST_READABLE_SCALE = 0.62

local OPEN_POSITION = UDim2.fromScale(0.5, 0.5)
local CLOSED_POSITION = UDim2.fromScale(0.5, 1.6)
local SLIDE_IN = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local SLIDE_OUT = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local screen: ScreenGui = New("ScreenGui", {
	Name = "Windows",
	DisplayOrder = 20,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local designScale = Responsive.scale()

local Window = {}
Window.__index = Window

type Fields = {
	-- Everything below the header.
	body: Frame,
	-- Lays its children out in a row between the title and the close button.
	header: Frame,
	closeButton: TextButton,
	frame: Frame,
	titleLabel: TextLabel,
	scale: UIScale,
	size: Vector2,
	compactSize: Vector2?,
	isCompact: boolean,
	onCompactChanged: ((isCompact: boolean) -> ())?,
	isOpen: boolean,
	-- What the close button and B do instead of closing the window.
	onDismissed: (() -> ())?,
	-- Runs once a closed window has left the screen.
	onHidden: (() -> ())?,
	slide: Tween?,
}
export type Window = typeof(setmetatable({} :: Fields, Window))

-- Opening a window closes the one before it.
local current: Window? = nil
local openChanged: BindableEvent = Instance.new("BindableEvent")

-- Fires with whether any window is open.
Window.OpenChanged = openChanged.Event

function Window.isAnyOpen(): boolean
	return current ~= nil
end

local function selectForGamepad()
	if current and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService:Select(current.body)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(selectForGamepad)

local function createTitle(title: string): TextLabel
	return New("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		FontFace = Theme.Font.Title,
		LayoutOrder = 1,
		RichText = true,
		Size = UDim2.fromOffset(0, TITLE_SIZE + 8),
		Text = title,
		TextColor3 = Theme.Color.Text,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, {
		New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }),
		New("UITextSizeConstraint", { MaxTextSize = TITLE_SIZE }),
	})
end

-- The button covers more than its visible square, so it is easy to hit on a phone.
local function createCloseButton(): TextButton
	local square: TextLabel = New("TextLabel", {
		Name = "Square",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Color.Ink,
		BackgroundTransparency = 0.35,
		FontFace = Theme.Font.Title,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(74, 64),
		Text = if Icon.isSupported() then "" else "X",
		TextColor3 = Theme.Color.Text,
		TextSize = 34,
	}, {
		Shape.corner(14),
		Shape.outline(Theme.Color.Line, 2),
		Icon.new("x", 48, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }),
	})
	local button: TextButton = New("TextButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		LayoutOrder = 3,
		-- Frees the mouse in first person and shift lock.
		Modal = true,
		Size = UDim2.new(0, 100, 1, 0),
		Text = "",
	}, { square })
	Button.addFeedback(button, square)
	return button
end

local function fill(size: Vector2): number
	local room = (screen.AbsoluteSize - Vector2.one * 2 * SCREEN_MARGIN):Max(Vector2.one)
	return math.min(room.X / size.X, room.Y / size.Y)
end

local function fit(self: Window)
	local size = self.size
	local scale = math.min(fill(size), designScale.Scale)
	local compactSize = self.compactSize
	local isCompact = compactSize ~= nil and scale < SMALLEST_READABLE_SCALE
	if compactSize and isCompact then
		size = compactSize
		scale = fill(compactSize)
	end
	self.frame.Size = UDim2.fromOffset(size.X, size.Y)
	self.scale.Scale = scale
	if isCompact ~= self.isCompact then
		self.isCompact = isCompact
		if self.onCompactChanged then
			self.onCompactChanged(isCompact)
		end
	end
end

local function dismiss(self: Window)
	if self.onDismissed then
		self.onDismissed()
	else
		self:close()
	end
end

-- Sizes are in 1080p pixels and include the header. Phones get `compactSize`, if there is one.
function Window.new(title: string, size: Vector2, compactSize: Vector2?): Window
	local titleLabel = createTitle(title)
	local closeButton = createCloseButton()
	local header: Frame = New("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
	}, {
		New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
		New("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 10) }),
		titleLabel,
		closeButton,
	})
	local body: Frame = New("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
		Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
	})
	local scale: UIScale = New("UIScale", {})
	local frame: Frame = New("Frame", {
		Name = title,
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.16,
		Parent = screen,
		Position = CLOSED_POSITION,
		-- Gamepads stay inside until the window closes.
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionGroup = true,
		Visible = false,
	}, {
		header,
		New("Frame", {
			Name = "Line",
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = Theme.Color.Line,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, HEADER_HEIGHT),
			Size = UDim2.new(1, 0, 0, 3),
		}),
		body,
		scale,
		Shape.corner(12),
	})

	local self: Window = setmetatable(
		{
			body = body,
			header = header,
			closeButton = closeButton,
			frame = frame,
			titleLabel = titleLabel,
			scale = scale,
			size = size,
			compactSize = compactSize,
			isCompact = false,
			onCompactChanged = nil,
			isOpen = false,
			onDismissed = nil,
			onHidden = nil,
			slide = nil,
		} :: Fields,
		Window
	)
	closeButton.Activated:Connect(function()
		dismiss(self)
	end)

	local function refit()
		fit(self)
	end
	refit()
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	designScale:GetPropertyChangedSignal("Scale"):Connect(refit)
	return self
end

-- `detail` follows the title in a quieter colour.
function Window.setTitle(self: Window, title: string, detail: string?)
	self.titleLabel.Text = if detail
		then `{title}  <font color="#{Theme.Color.Muted:ToHex()}">{detail}</font>`
		else title
end

local function slideTo(self: Window, position: UDim2, info: TweenInfo): Tween
	if self.slide then
		self.slide:Cancel()
	end
	local slide = TweenService:Create(self.frame, info, { Position = position })
	self.slide = slide
	slide:Play()
	return slide
end

local function leave(self: Window)
	self.isOpen = false
	slideTo(self, CLOSED_POSITION, SLIDE_OUT).Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			self.frame.Visible = false
			if self.onHidden then
				self.onHidden()
			end
		end
	end)
end

function Window.open(self: Window)
	if self.isOpen then
		return
	end
	local previous = current
	current = self
	if previous then
		leave(previous)
	end
	self.isOpen = true
	self.frame.Visible = true
	slideTo(self, OPEN_POSITION, SLIDE_IN).Completed:Once(function(state)
		-- Only things on the screen can be selected.
		if state == Enum.PlaybackState.Completed then
			selectForGamepad()
		end
	end)
	ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, inputState): Enum.ContextActionResult?
		if inputState == Enum.UserInputState.Begin then
			dismiss(self)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	if not previous then
		-- The thumbstick and jump button would show through the window.
		GuiService.TouchControlsEnabled = false
		openChanged:Fire(true)
	end
end

function Window.close(self: Window)
	if not self.isOpen then
		return
	end
	current = nil
	ContextActionService:UnbindAction(CLOSE_ACTION)
	GuiService.SelectedObject = nil
	GuiService.TouchControlsEnabled = true
	leave(self)
	openChanged:Fire(false)
end

return Window
