--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Icon = require("./Icon")
local New = require("./New")
local Responsive = require("./Responsive")
local Shape = require("./Shape")
local Theme = require("./Theme")

local HEADER_HEIGHT = 88
local MAX_SCREEN_SHARE = Vector2.new(0.94, 0.94)
local CLOSE_ACTION = "CloseWindow"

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

local Window = {}
Window.__index = Window

type Fields = {
	-- Everything below the header.
	body: Frame,
	frame: Frame,
	titleLabel: TextLabel,
	isOpen: boolean,
	onClosed: (() -> ())?,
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

local function build(title: string, size: Vector2, onClose: () -> ()): (Frame, Frame, TextLabel)
	local titleLabel: TextLabel = New("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Font.Title,
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -130, 1, 0),
		Text = title,
		TextColor3 = Theme.Color.Text,
		TextSize = 40,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local closeButton: TextButton = New("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.Color.Ink,
		BackgroundTransparency = 0.35,
		FontFace = Theme.Font.Title,
		Position = UDim2.new(1, -24, 0.5, 0),
		Size = UDim2.fromOffset(72, 62),
		Text = if Icon.isSupported() then "" else "X",
		TextColor3 = Theme.Color.Text,
		TextSize = 34,
	}, {
		Shape.corner(12),
		Shape.outline(Theme.Color.Line, 2),
		Icon.new("x", 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }),
	})
	closeButton.Activated:Connect(function()
		onClose()
	end)

	local body: Frame = New("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
		Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
	})
	local frame: Frame = New("Frame", {
		Name = title,
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.18,
		Parent = screen,
		Position = CLOSED_POSITION,
		Size = UDim2.fromOffset(size.X, size.Y),
		Visible = false,
	}, {
		New("Frame", {
			Name = "Header",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		}, {
			titleLabel,
			closeButton,
			New("Frame", {
				Name = "Line",
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Theme.Color.Line,
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 3),
			}),
		}),
		body,
		Shape.corner(12),
		Responsive.scale(size, MAX_SCREEN_SHARE),
	})
	return frame, body, titleLabel
end

-- `size` is in 1080p pixels and includes the header.
function Window.new(title: string, size: Vector2): Window
	local self: Window
	local frame, body, titleLabel = build(title, size, function()
		self:close()
	end)
	self = setmetatable(
		{
			body = body,
			frame = frame,
			titleLabel = titleLabel,
			isOpen = false,
			onClosed = nil,
			slide = nil,
		} :: Fields,
		Window
	)
	return self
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

function Window.open(self: Window)
	if self.isOpen then
		return
	end
	if current then
		current:close()
	end
	self.isOpen = true
	current = self
	self.frame.Visible = true
	slideTo(self, OPEN_POSITION, SLIDE_IN)

	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService:Select(self.body)
	end
	ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, inputState): Enum.ContextActionResult?
		if inputState == Enum.UserInputState.Begin then
			self:close()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	openChanged:Fire(true)
end

function Window.close(self: Window)
	if not self.isOpen then
		return
	end
	self.isOpen = false
	current = nil
	ContextActionService:UnbindAction(CLOSE_ACTION)
	GuiService.SelectedObject = nil

	slideTo(self, CLOSED_POSITION, SLIDE_OUT).Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			self.frame.Visible = false
		end
	end)
	if self.onClosed then
		self.onClosed()
	end
	openChanged:Fire(false)
end

return Window
