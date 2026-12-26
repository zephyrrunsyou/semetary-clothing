--!strict
local New = require("./New")
local Shape = require("./Shape")
local Theme = require("./Theme")

export type Style = "White" | "Buy" | "Try" | "Ink"

local STYLES: { [Style]: { background: Color3, text: Color3 } } = {
	White = { background = Theme.Color.Text, text = Theme.Color.Ink },
	Buy = { background = Theme.Color.Buy, text = Theme.Color.Ink },
	Try = { background = Theme.Color.Try, text = Theme.Color.Text },
	Ink = { background = Theme.Color.Ink, text = Theme.Color.Text },
}

local Button = {}

-- `properties` override the style; `onActivated` covers mouse, touch and gamepad.
function Button.new(text: string, style: Style, onActivated: () -> (), properties: { [string]: any }?): TextButton
	local colors = STYLES[style]
	local button: any = New("TextButton", {
		Name = text,
		BackgroundColor3 = colors.background,
		FontFace = Theme.Font.Title,
		Size = UDim2.fromOffset(200, 60),
		Text = text,
		TextColor3 = colors.text,
		TextSize = 26,
	}, { Shape.corner(12) })
	for property, value in properties or {} do
		button[property] = value
	end
	button.Activated:Connect(onActivated)
	return button
end

return table.freeze(Button)
