--!strict
local TextService = game:GetService("TextService")

local New = require("./New")

local ICON_FONT =
	Font.new("rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json", Enum.FontWeight.Bold)
local PROBE_SIZE = 40

local Icon = {}

local supported: boolean? = nil

-- Roblox ships this font but doesn't document its path. If it ever moves, the icon's name
-- would show as text, so icons hide instead. Yields on the first call.
function Icon.isSupported(): boolean
	if supported == nil then
		local params: GetTextBoundsParams =
			New("GetTextBoundsParams", { Text = "music-note", Font = ICON_FONT, Size = PROBE_SIZE, Width = 1000 })
		local ok, bounds = pcall(function()
			return TextService:GetTextBoundsAsync(params)
		end)
		supported = ok and bounds.X > 0 and bounds.X < PROBE_SIZE * 2
	end
	return supported :: boolean
end

function Icon.new(name: string, size: number, properties: { [string]: any }?): TextLabel
	local label: any = New("TextLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		FontFace = ICON_FONT,
		Size = UDim2.fromOffset(size, size),
		Text = name,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = size,
		Visible = Icon.isSupported(),
	})
	for property, value in properties or {} do
		label[property] = value
	end
	return label
end

return table.freeze(Icon)
