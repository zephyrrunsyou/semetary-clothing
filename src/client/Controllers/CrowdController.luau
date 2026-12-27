--!strict
local Players = game:GetService("Players")

type Setting = { property: string, value: any }
-- The setting that each hidden instance had before.
type Originals = { [Instance]: Setting }
type HiddenCharacter = { originals: Originals, connections: { RBXScriptConnection } }

-- The camera scripts use this modifier too, but only on the player's own character.
local TRANSPARENT: Setting = { property = "LocalTransparencyModifier", value = 1 }
local DISABLED: Setting = { property = "Enabled", value = false }

-- What hides an instance, by the class that it is or inherits from.
local HIDING_SETTINGS: { [string]: Setting } = {
	BasePart = TRANSPARENT,
	Beam = TRANSPARENT,
	Decal = TRANSPARENT,
	Fire = TRANSPARENT,
	ForceField = { property = "Visible", value = false },
	Highlight = DISABLED,
	Humanoid = { property = "DisplayDistanceType", value = Enum.HumanoidDisplayDistanceType.None },
	LayerCollector = DISABLED,
	Light = DISABLED,
	ParticleEmitter = TRANSPARENT,
	ProximityPrompt = DISABLED,
	Smoke = TRANSPARENT,
	Sparkles = TRANSPARENT,
	Trail = TRANSPARENT,
}

local localPlayer = Players.LocalPlayer

local isHidden = false
local hiddenCharacters: { [Player]: HiddenCharacter } = {}

local CrowdController = {}

local function hidingSettingOf(instance: Instance): Setting?
	for className, setting in HIDING_SETTINGS do
		if instance:IsA(className) then
			return setting
		end
	end
	return nil
end

local function hideInstance(originals: Originals, instance: Instance)
	local setting = hidingSettingOf(instance)
	if setting and not originals[instance] then
		local target: any = instance
		originals[instance] = { property = setting.property, value = target[setting.property] }
		target[setting.property] = setting.value
	end
end

local function showInstance(originals: Originals, instance: Instance)
	local original = originals[instance]
	if original then
		originals[instance] = nil
		local target: any = instance
		target[original.property] = original.value
	end
end

-- Leaves the character hidden.
local function forget(player: Player)
	local hidden = hiddenCharacters[player]
	if hidden then
		hiddenCharacters[player] = nil
		for _, connection in hidden.connections do
			connection:Disconnect()
		end
	end
end

local function show(player: Player)
	local hidden = hiddenCharacters[player]
	if hidden then
		for instance in hidden.originals do
			showInstance(hidden.originals, instance)
		end
		forget(player)
	end
end

local function hide(player: Player)
	-- Hiding a character twice would take its hidden settings for the original ones.
	show(player)
	local character = player.Character
	if not character then
		return
	end
	local originals: Originals = {}
	hiddenCharacters[player] = {
		originals = originals,
		connections = {
			-- For new clothes and for parts that stream in and out.
			character.DescendantAdded:Connect(function(descendant)
				hideInstance(originals, descendant)
			end),
			character.DescendantRemoving:Connect(function(descendant)
				showInstance(originals, descendant)
			end),
		},
	}
	for _, descendant in character:GetDescendants() do
		hideInstance(originals, descendant)
	end
end

local function onCharacterAdded(character: Model)
	local player = Players:GetPlayerFromCharacter(character)
	if isHidden and player then
		hide(player)
	end
end

local function onPlayerAdded(player: Player)
	if player == localPlayer then
		return
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

-- Returns whether the other players are hidden now.
function CrowdController.toggleHidden(): boolean
	isHidden = not isHidden
	local apply = if isHidden then hide else show
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer then
			apply(player)
		end
	end
	return isHidden
end

function CrowdController.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	-- Not `show`: the character can stay for a moment longer than its player.
	Players.PlayerRemoving:Connect(forget)
end

return CrowdController
