--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local New = require(script.Parent.Parent.Ui.New)
local Responsive = require(script.Parent.Parent.Ui.Responsive)
local Shape = require(script.Parent.Parent.Ui.Shape)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Window = require(script.Parent.Parent.Ui.Window)

local LEAVE_ACTION = "LeavePhotoMode"
-- The tap that picks photo mode from the menu can be reported after the mode has started.
local SECONDS_BEFORE_PRESSES_COUNT = 0.3

-- Roblox's control script shows and hides this one by GuiService.TouchControlsEnabled.
local TOUCH_CONTROLS_NAME = "TouchGui"

local TOP_BAR_ATTEMPTS = 20
local SECONDS_BETWEEN_ATTEMPTS = 0.25

local HINT_TRANSPARENCY = 0.15
local HINT_MARGIN = 40
local HINT_SECONDS = 2.1
local HINT_FADE = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, HINT_SECONDS)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local hint: TextLabel = New("TextLabel", {
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = Theme.Color.Ink,
	FontFace = Theme.Font.Label,
	TextColor3 = Theme.Color.Text,
	TextSize = 24,
}, { Shape.corner(12), Shape.padding(22, 14) })
local hintScreen: ScreenGui = New("ScreenGui", {
	Name = "PhotoHint",
	Enabled = false,
	Parent = playerGui,
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
}, {
	New("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 1, -HINT_MARGIN),
	}, { Responsive.scale(), hint }),
})
local hintFade = TweenService:Create(hint, HINT_FADE, { BackgroundTransparency = 1, TextTransparency = 1 })

local isActive = false
local enteredAt = 0
-- Only what was visible before, so that nothing else comes back.
local hiddenScreens: { ScreenGui } = {}
local hiddenCoreGuis: { Enum.CoreGuiType } = {}

local PhotoController = {}

local function hintFor(input: Enum.PreferredInput): string
	if input == Enum.PreferredInput.Touch then
		return "tap anywhere to come back"
	elseif input == Enum.PreferredInput.KeyboardAndMouse then
		return "click anywhere to come back"
	end
	-- "ButtonB" on an Xbox controller, "ButtonCircle" on a PlayStation one.
	local button = string.gsub(UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonB), "Button", "")
	return `press {button} to come back`
end

local function showHint()
	hint.Text = hintFor(UserInputService.PreferredInput)
	hint.BackgroundTransparency = HINT_TRANSPARENCY
	hint.TextTransparency = 0
	hintScreen.Enabled = true
	hintFade:Play()
end

local function hideHint()
	hintFade:Cancel()
	hintScreen.Enabled = false
end

local function hideScreen(instance: Instance)
	if instance:IsA("ScreenGui") and instance.Enabled and instance.Name ~= TOUCH_CONTROLS_NAME then
		instance.Enabled = false
		table.insert(hiddenScreens, instance)
	end
end

local function hideCoreGuis()
	for _, coreGui in Enum.CoreGuiType:GetEnumItems() do
		-- Without SelfView Roblox turns the player's camera off, and nothing turns it on again.
		local isHideable = coreGui ~= Enum.CoreGuiType.All and coreGui ~= Enum.CoreGuiType.SelfView
		if isHideable and StarterGui:GetCoreGuiEnabled(coreGui) then
			StarterGui:SetCoreGuiEnabled(coreGui, false)
			table.insert(hiddenCoreGuis, coreGui)
		end
	end
end

-- Yields. Roblox refuses this until its own scripts have loaded, and photo mode can be over by then.
local function updateTopBar()
	for _ = 1, TOP_BAR_ATTEMPTS do
		local isSet = pcall(function()
			StarterGui:SetCore("TopbarEnabled", not isActive)
		end)
		if isSet then
			return
		end
		task.wait(SECONDS_BETWEEN_ATTEMPTS)
	end
end

local function leave()
	if not isActive then
		return
	end
	isActive = false
	ContextActionService:UnbindAction(LEAVE_ACTION)
	hideHint()

	for _, screen in hiddenScreens do
		screen.Enabled = true
	end
	table.clear(hiddenScreens)
	UserInputService.MouseIconEnabled = true
	-- An open window keeps these two away.
	ProximityPromptService.Enabled = not Window.isAnyOpen()
	GuiService.TouchControlsEnabled = not Window.isAnyOpen()

	for _, coreGui in hiddenCoreGuis do
		StarterGui:SetCoreGuiEnabled(coreGui, true)
	end
	table.clear(hiddenCoreGuis)
	task.spawn(updateTopBar)
end

local function leaveByPress()
	if os.clock() - enteredAt > SECONDS_BEFORE_PRESSES_COUNT then
		leave()
	end
end

-- Clears the screen until the next click, tap or press of a back button. The player can walk and look around.
function PhotoController.enter()
	if isActive then
		return
	end
	isActive = true
	enteredAt = os.clock()
	ContextActionService:BindActionAtPriority(LEAVE_ACTION, function(_, inputState): Enum.ContextActionResult?
		if inputState == Enum.UserInputState.Begin then
			leave()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)

	GuiService.TouchControlsEnabled = false
	ProximityPromptService.Enabled = false
	UserInputService.MouseIconEnabled = false
	for _, child in playerGui:GetChildren() do
		hideScreen(child)
	end
	showHint()

	hideCoreGuis()
	task.spawn(updateTopBar)
end

function PhotoController.start()
	playerGui.ChildAdded:Connect(function(child)
		if isActive then
			hideScreen(child)
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			leaveByPress()
		end
	end)
	UserInputService.TouchTap:Connect(leaveByPress)
	-- Escape can't be bound, but it opens Roblox's menu.
	GuiService.MenuOpened:Connect(leave)
	-- A window must never open or close out of sight.
	Window.OpenChanged:Connect(leave)
end

return PhotoController
