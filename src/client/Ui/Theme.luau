--!strict
local MONTSERRAT = "rbxasset://fonts/families/GothamSSm.json"
local BUILDER_SANS = "rbxasset://fonts/families/BuilderSans.json"

return table.freeze({
	Font = table.freeze({
		Title = Font.new(MONTSERRAT, Enum.FontWeight.ExtraBold),
		Label = Font.new(MONTSERRAT, Enum.FontWeight.Bold),
		Body = Font.new(BUILDER_SANS, Enum.FontWeight.Medium),
		BodyBold = Font.new(BUILDER_SANS, Enum.FontWeight.Bold),
		Wordmark = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold),
	}),
	Color = table.freeze({
		Ink = Color3.fromRGB(0, 0, 0),
		Panel = Color3.fromRGB(14, 14, 16),
		Cell = Color3.fromRGB(62, 62, 66),
		Line = Color3.fromRGB(92, 92, 98),
		Text = Color3.fromRGB(255, 255, 255),
		Muted = Color3.fromRGB(160, 160, 168),
		Robux = Color3.fromRGB(98, 255, 144),
		Buy = Color3.fromRGB(46, 224, 102),
		Try = Color3.fromRGB(28, 124, 58),
	}),
})
