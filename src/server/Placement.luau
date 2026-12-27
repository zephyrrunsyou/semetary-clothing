--!strict
local Placement = {}

-- R6 models pivot around the head, so characters are placed by their root instead.
function Placement.moveRootTo(character: Model, target: CFrame)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		character:PivotTo(target * root.CFrame:ToObjectSpace(character:GetPivot()))
	end
end

return table.freeze(Placement)
