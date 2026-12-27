--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Placement = require(script.Parent.Parent.Placement)
local Retry = require(script.Parent.Parent.Retry)
local Types = require(ReplicatedStorage.Shared.Types)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

type Outfit = Types.Outfit

local PEDESTAL_TAG = "Pedestal"
local MANNEQUIN_TAG = "Mannequin"

local BUILDS_AT_ONCE = 6
-- Outlasts a minute without Roblox's avatar service.
local BUILD_ATTEMPTS = 6

-- An R6 HumanoidRootPart's centre is this far above the soles.
local ROOT_HEIGHT = 3
local VISITOR_DISTANCE = 7

local MannequinService = {}

local pedestalByCode: { [string]: BasePart } = {}

local function pedestalsOn(side: Types.Side): { BasePart }
	local pedestals: { BasePart } = {}
	for _, pedestal in CollectionService:GetTagged(PEDESTAL_TAG) do
		if pedestal:IsA("BasePart") and pedestal:GetAttribute("Side") == side then
			table.insert(pedestals, pedestal)
		end
	end
	table.sort(pedestals, function(a, b)
		return (a:GetAttribute("Order") :: number) < (b:GetAttribute("Order") :: number)
	end)
	return pedestals
end

-- The top of the pedestal, facing the way its mannequin faces.
local function topOf(pedestal: BasePart): CFrame
	return pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2, 0)
end

local function createModel(outfit: Outfit): Model?
	local description = Instance.new("HumanoidDescription")
	Wardrobe.dress(description, outfit)
	return Retry.call(`build the mannequin {outfit.code}`, BUILD_ATTEMPTS, function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
	end)
end

local function freeze(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		elseif descendant:IsA("LuaSourceContainer") or (descendant:IsA("Decal") and descendant.Name == "face") then
			descendant:Destroy()
		end
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.EvaluateStateMachine = false
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff;
	(model:FindFirstChild("HumanoidRootPart") :: BasePart).Anchored = true
end

local function build(outfit: Outfit, pedestal: BasePart, folder: Folder)
	local model = createModel(outfit)
	if not model then
		return
	end
	freeze(model)

	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ViewOutfit"
	prompt.ActionText = "View Outfit"
	-- Near other players only the prompt the camera points at shows. Theirs is set to this too.
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 9
	prompt.ObjectText = outfit.code
	prompt.RequiresLineOfSight = false
	prompt.Parent = root

	model.Name = outfit.code
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	Placement.moveRootTo(model, topOf(pedestal) * CFrame.new(0, ROOT_HEIGHT, 0))
	model:AddTag(MANNEQUIN_TAG)
	model.Parent = folder
end

-- Where a visitor stands to look at an outfit; nil for codes that aren't on display.
function MannequinService.visitorCFrame(code: string): CFrame?
	local pedestal = pedestalByCode[code]
	if not pedestal then
		return nil
	end
	local top = topOf(pedestal)
	local position = (top * CFrame.new(0, ROOT_HEIGHT, -VISITOR_DISTANCE)).Position
	return CFrame.lookAt(position, position - top.LookVector)
end

function MannequinService.start()
	local folder = Instance.new("Folder")
	folder.Name = "Mannequins"
	folder.Parent = Workspace

	local queue: { Outfit } = {}
	for _, side in { "Light", "Dark" } :: { Types.Side } do
		local outfits = (Catalog.Outfits :: any)[side] :: { Outfit }
		local pedestals = pedestalsOn(side)
		if #pedestals < #outfits then
			warn(`{#outfits - #pedestals} {side} outfits have no pedestal`)
		end
		for index, pedestal in pedestals do
			local outfit = outfits[index]
			if outfit then
				pedestalByCode[outfit.code] = pedestal
				table.insert(queue, outfit)
			else
				pedestal:Destroy()
			end
		end
	end

	local nextIndex = 0
	for _ = 1, BUILDS_AT_ONCE do
		task.spawn(function()
			while nextIndex < #queue do
				nextIndex += 1
				local outfit = queue[nextIndex]
				build(outfit, pedestalByCode[outfit.code], folder)
			end
		end)
	end
end

return MannequinService
