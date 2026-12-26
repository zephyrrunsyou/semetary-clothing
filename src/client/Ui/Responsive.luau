--!strict
local Workspace = game:GetService("Workspace")

local New = require("./New")

-- Every size in the UI is in pixels of a 1080p screen.
local DESIGN_HEIGHT = 1080
local MIN_SCALE = 0.62
local MAX_SCALE = 2

local Responsive = {}

function Responsive.viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1920, DESIGN_HEIGHT)
end

-- Runs `apply` now and whenever the screen size changes.
function Responsive.observe(apply: (viewport: Vector2) -> ())
	local sizeChanged: RBXScriptConnection? = nil
	local function watchCamera()
		if sizeChanged then
			sizeChanged:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if camera then
			sizeChanged = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				apply(camera.ViewportSize)
			end)
		end
		apply(Responsive.viewport())
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	watchCamera()
end

-- A UIScale that follows the screen height, but never lets `size` cover more than `share` of the screen.
function Responsive.scale(size: Vector2?, share: Vector2?): UIScale
	local uiScale: UIScale = New("UIScale", {})
	Responsive.observe(function(viewport)
		local scale = math.clamp(viewport.Y / DESIGN_HEIGHT, MIN_SCALE, MAX_SCALE)
		if size then
			local limit = viewport * (share or Vector2.one)
			scale = math.min(scale, limit.X / size.X, limit.Y / size.Y)
		end
		uiScale.Scale = scale
	end)
	return uiScale
end

return table.freeze(Responsive)
