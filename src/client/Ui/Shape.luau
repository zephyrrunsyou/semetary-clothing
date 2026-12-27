--!strict
local New = require("./New")

local Shape = {}

function Shape.corner(pixels: number): UICorner
	return New("UICorner", { CornerRadius = UDim.new(0, pixels) })
end

function Shape.pill(): UICorner
	return New("UICorner", { CornerRadius = UDim.new(0.5, 0) })
end

function Shape.outline(color: Color3, thickness: number): UIStroke
	return New("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Shape.padding(horizontal: number, vertical: number): UIPadding
	return New("UIPadding", {
		PaddingLeft = UDim.new(0, horizontal),
		PaddingRight = UDim.new(0, horizontal),
		PaddingTop = UDim.new(0, vertical),
		PaddingBottom = UDim.new(0, vertical),
	})
end

return table.freeze(Shape)
