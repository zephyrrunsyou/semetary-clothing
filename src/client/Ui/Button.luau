--!strict
local TweenService = game:GetService("TweenService")

local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

export type Style = "White" | "Buy" | "Try" | "Ink"

-- After a press the button reads `label` and ignores more presses for `seconds`.
export type Cooldown = { label: string, seconds: number }

type Look = { background: Color3, text: Color3, border: Color3?, textOutline: Color3? }

local STYLES: { [Style]: Look } = {
	White = { background = Theme.Color.Text, text = Theme.Color.Ink, border = Theme.Color.Ink },
	Buy = {
		background = Theme.Color.Buy,
		text = Theme.Color.Text,
		border = Color3.fromRGB(14, 150, 55),
		textOutline = Color3.fromRGB(8, 66, 28),
	},
	Try = {
		background = Theme.Color.Try,
		text = Theme.Color.Text,
		border = Color3.fromRGB(46, 156, 82),
		textOutline = Color3.fromRGB(6, 40, 18),
	},
	Ink = { background = Theme.Color.Ink, text = Theme.Color.Text },
}
local DISABLED_TRANSPARENCY = 0.65

local SCALE_BY_STATE: { [Enum.GuiState]: number } = {
	[Enum.GuiState.Hover] = 1.03,
	[Enum.GuiState.Press] = 0.96,
}
local RESIZE = TweenInfo.new(0.12, Enum.EasingStyle.Quad)

local Button = {}

-- Grows `visual` a little while `button` is under the pointer or selected, and shrinks it while pressed.
function Button.addFeedback(button: GuiButton, visual: GuiObject)
	local scale: UIScale = New("UIScale", { Parent = visual })
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		TweenService:Create(scale, RESIZE, { Scale = SCALE_BY_STATE[button.GuiState] or 1 }):Play()
	end)
end

local function dimWhileDisabled(button: TextButton)
	button:GetPropertyChangedSignal("Interactable"):Connect(function()
		local transparency = if button.Interactable then 0 else DISABLED_TRANSPARENCY
		button.BackgroundTransparency = transparency
		button.TextTransparency = transparency
	end)
end

-- `properties` override the style; `onActivated` covers mouse, touch and gamepad.
function Button.new(
	text: string,
	style: Style,
	onActivated: () -> (),
	properties: { [string]: any }?,
	cooldown: Cooldown?
): TextButton
	local look = STYLES[style]
	local button: any = New("TextButton", {
		Name = text,
		BackgroundColor3 = look.background,
		FontFace = Theme.Font.Title,
		Size = UDim2.fromOffset(200, 60),
		Text = text,
		TextColor3 = look.text,
		TextSize = 26,
	}, { Shape.corner(14) })
	if look.border then
		Shape.outline(look.border, 3).Parent = button
	end
	if look.textOutline then
		New("UIStroke", { Color = look.textOutline, Parent = button, Thickness = 2.5 })
	end
	Button.addFeedback(button, button)
	dimWhileDisabled(button)
	for property, value in properties or {} do
		button[property] = value
	end

	local isCoolingDown = false
	button.Activated:Connect(function()
		if isCoolingDown then
			return
		end
		if cooldown then
			isCoolingDown = true
			button.Text = cooldown.label
			task.delay(cooldown.seconds, function()
				isCoolingDown = false
				button.Text = text
			end)
		end
		onActivated()
	end)
	return button
end

return table.freeze(Button)
