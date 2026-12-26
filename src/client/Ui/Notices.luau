--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local New = require("./New")
local Responsive = require("./Responsive")
local Shape = require("./Shape")
local Theme = require("./Theme")

local MAX_SHOWN = 3
local SECONDS_SHOWN = 3.5
local FADE = TweenInfo.new(0.25, Enum.EasingStyle.Quad)

local list: Frame = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
	Position = UDim2.new(0.5, 0, 0, 12),
}, {
	New("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	Responsive.scale(),
})

New("ScreenGui", {
	Name = "Notices",
	DisplayOrder = 30,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, { list })

local shown: { TextLabel } = {}
local nextOrder = 0

local Notices = {}

local function dismiss(label: TextLabel)
	local index = table.find(shown, label)
	if not index then
		return
	end
	table.remove(shown, index)
	local fade = TweenService:Create(label, FADE, { BackgroundTransparency = 1, TextTransparency = 1 })
	fade.Completed:Once(function()
		label:Destroy()
	end)
	fade:Play()
end

function Notices.show(message: string)
	if #shown >= MAX_SHOWN then
		dismiss(shown[1])
	end
	nextOrder += 1
	local label: TextLabel = New("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Theme.Color.Ink,
		BackgroundTransparency = 0.15,
		FontFace = Theme.Font.Label,
		LayoutOrder = nextOrder,
		Parent = list,
		Text = message,
		TextColor3 = Theme.Color.Text,
		TextSize = 22,
	}, { Shape.corner(12), Shape.padding(22, 14) })
	table.insert(shown, label)
	task.delay(SECONDS_SHOWN, dismiss, label)
end

return table.freeze(Notices)
