--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Button = require(script.Parent.Parent.Ui.Button)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Net = require(ReplicatedStorage.Shared.Net)
local New = require(script.Parent.Parent.Ui.New)
local Notices = require(script.Parent.Parent.Ui.Notices)
local Responsive = require(script.Parent.Parent.Ui.Responsive)
local Shape = require(script.Parent.Parent.Ui.Shape)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(ReplicatedStorage.Shared.Types)
local Window = require(script.Parent.Parent.Ui.Window)

local BAR_WIDTH = 330
local BOTTOM_MARGIN = 26
local TOGGLE_HEIGHT = 78
local PANEL_GAP = 12
local PANEL_PADDING = 8
-- Still a 44 px touch target at the smallest UI scale.
local FIELD_HEIGHT = 72
local PANEL_HEIGHT = 2 * FIELD_HEIGHT + 3 * PANEL_PADDING
local PANEL_BOTTOM = BOTTOM_MARGIN + TOGGLE_HEIGHT + PANEL_GAP
local PANEL_OPEN = UDim2.fromScale(0, 0)
local PANEL_CLOSED = UDim2.fromScale(0, 1)
local PANEL_SLIDE = TweenInfo.new(0.22, Enum.EasingStyle.Quint)
local CLOSE_ACTION = "CloseCodePanel"

local KEYBOARD_GAP = 10
local KEYBOARD_LIFT = TweenInfo.new(0.2, Enum.EasingStyle.Quad)
-- Touching TELEPORT closes the keyboard first. The bar waits, so the button is still there when the finger lifts.
local SECONDS_BEFORE_LOWERING = 0.25

local TELEPORT_TEXT = "TELEPORT"
local PROGRESS_TEXT = "TELEPORTING..."
local PROGRESS_DOTS = 3
local SECONDS_PER_DOT = 0.25

local MAX_CODE_SHOWN = 16
local REFUSALS: { [Types.TeleportResult]: string } = {
	NoCharacter = "you need a body for that",
	TooFast = "slow down. they're not going anywhere",
}

local codeBox: TextBox = New("TextBox", {
	Name = "Code",
	AnchorPoint = Vector2.new(0, 1),
	BackgroundColor3 = Theme.Color.Ink,
	BackgroundTransparency = 0.35,
	ClearTextOnFocus = false,
	ClipsDescendants = true,
	FontFace = Theme.Font.Label,
	PlaceholderColor3 = Theme.Color.Muted,
	PlaceholderText = "Type outfit code...",
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, FIELD_HEIGHT),
	Text = "",
	TextColor3 = Theme.Color.Text,
	TextSize = 28,
}, { Shape.corner(14) })
local panel: Frame = New("Frame", {
	Name = "Panel",
	Active = true,
	BackgroundColor3 = Theme.Color.Ink,
	BackgroundTransparency = 0.5,
	Position = PANEL_CLOSED,
	Size = UDim2.fromScale(1, 1),
}, {
	Shape.corner(20),
	Shape.padding(PANEL_PADDING, PANEL_PADDING),
	codeBox,
})
-- Hides the part of the panel that hasn't slid out yet.
local drawer: Frame = New("Frame", {
	Name = "Drawer",
	AnchorPoint = Vector2.new(0, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	Position = UDim2.new(0, 0, 1, -PANEL_BOTTOM),
	Size = UDim2.new(1, 0, 0, PANEL_HEIGHT),
	Visible = false,
}, { panel })
local scale = Responsive.scale()
local bar: Frame = New("Frame", {
	Name = "Bar",
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromOffset(BAR_WIDTH, PANEL_BOTTOM + PANEL_HEIGHT),
}, { drawer, scale })
local screen: ScreenGui = New("ScreenGui", {
	Name = "CodeBar",
	DisplayOrder = 10,
	Enabled = not Window.isAnyOpen(),
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, { bar })

local teleportButton: TextButton
local isOpen = false
local isTravelling = false

local CodeBarController = {}

local function setOpen(shouldOpen: boolean)
	if isOpen == shouldOpen then
		return
	end
	isOpen = shouldOpen

	drawer.Visible = true
	local slide = TweenService:Create(panel, PANEL_SLIDE, { Position = if isOpen then PANEL_OPEN else PANEL_CLOSED })
	slide.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			drawer.Visible = isOpen
		end
	end)
	slide:Play()

	if not isOpen then
		codeBox:ReleaseFocus()
		ContextActionService:UnbindAction(CLOSE_ACTION)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(drawer) then
			GuiService.SelectedObject = nil
		end
		return
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = codeBox
	else
		codeBox:CaptureFocus()
	end
	ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, inputState): Enum.ContextActionResult?
		if inputState == Enum.UserInputState.Begin then
			setOpen(false)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
end

local function animateProgress()
	teleportButton.Text = PROGRESS_TEXT
	while true do
		for dots = 0, PROGRESS_DOTS do
			teleportButton.MaxVisibleGraphemes = #PROGRESS_TEXT - PROGRESS_DOTS + dots
			task.wait(SECONDS_PER_DOT)
		end
	end
end

-- Yields. Returns nil when the server couldn't be reached.
local function requestTeleport(code: string): Types.TeleportResult?
	isTravelling = true
	local progress = task.spawn(animateProgress)
	local ok, result = pcall(function()
		return Net.TeleportToOutfit:InvokeServer(code)
	end)
	task.cancel(progress)
	teleportButton.MaxVisibleGraphemes = -1
	teleportButton.Text = TELEPORT_TEXT
	isTravelling = false
	return if ok then result else nil
end

local function submit(code: string)
	if isTravelling or code == "" then
		return
	end
	local result = requestTeleport(code)
	if result == "Arrived" then
		codeBox.Text = ""
		setOpen(false)
	elseif result == "UnknownCode" then
		Notices.show(`no outfit called {string.sub(code, 1, MAX_CODE_SHOWN)}. rip`)
	else
		Notices.show(if result then REFUSALS[result] else "the teleport broke. try again")
	end
end

local function onTeleportActivated()
	local code = Catalog.normalizeCode(codeBox.Text)
	if code == "" then
		codeBox:CaptureFocus()
	end
	submit(code)
end

local function liftAboveKeyboard()
	local keyboardHeight = if codeBox:IsFocused() then UserInputService.OnScreenKeyboardSize.Y else 0
	local safeAreaBelow = Responsive.viewport().Y - screen.AbsoluteSize.Y
	local lift = keyboardHeight - safeAreaBelow + KEYBOARD_GAP - PANEL_BOTTOM * scale.Scale
	TweenService:Create(bar, KEYBOARD_LIFT, { Position = UDim2.new(0.5, 0, 1, -math.max(0, lift)) }):Play()
end

function CodeBarController.start()
	teleportButton = Button.new(TELEPORT_TEXT, "Ink", onTeleportActivated, {
		AnchorPoint = Vector2.one / 2,
		Parent = panel,
		Position = UDim2.new(0.5, 0, 0, FIELD_HEIGHT / 2),
		Size = UDim2.new(1, 0, 0, FIELD_HEIGHT),
		TextSize = 32,
	})
	Button.new("OUTFIT CODE", "Ink", function()
		setOpen(not isOpen)
	end, {
		AnchorPoint = Vector2.one / 2,
		Parent = bar,
		Position = UDim2.new(0.5, 0, 1, -BOTTOM_MARGIN - TOGGLE_HEIGHT / 2),
		Size = UDim2.new(1, 0, 0, TOGGLE_HEIGHT),
		TextSize = 42,
	})

	codeBox.Focused:Connect(liftAboveKeyboard)
	codeBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			task.spawn(submit, Catalog.normalizeCode(codeBox.Text))
		end
		task.wait(SECONDS_BEFORE_LOWERING)
		liftAboveKeyboard()
	end)
	UserInputService:GetPropertyChangedSignal("OnScreenKeyboardSize"):Connect(function()
		if codeBox:IsFocused() then
			liftAboveKeyboard()
		end
	end)
	Window.OpenChanged:Connect(function(isWindowOpen)
		setOpen(false)
		screen.Enabled = not isWindowOpen
	end)
end

return CodeBarController
