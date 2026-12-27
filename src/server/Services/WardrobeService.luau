--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Net = require(ReplicatedStorage.Shared.Net)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local Stats = require(script.Parent.Parent.Stats)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

local GONE_NOTICE = "too late. that fit is gone"

local WardrobeService = {}

-- What each player is trying on; nil while they wear their own avatar.
local looks: { [Player]: HumanoidDescription } = {}
local isApplying: { [Player]: boolean } = {}

local mayChange = RateLimiter.new(6, 0.5)

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- What someone in this server has on. `wearer` is what a client sent: anything, or nil for a player who left.
function WardrobeService.lookOf(wearer: unknown): HumanoidDescription?
	if typeof(wearer) ~= "Instance" or not wearer:IsA("Player") or wearer.Parent ~= Players then
		return nil
	end
	local humanoid = humanoidOf(wearer)
	return if humanoid and humanoid.Health > 0 then humanoid:GetAppliedDescription() else nil
end

-- Applying takes a moment. The loop already running picks up a newer look or a respawn.
local function applyLook(player: Player)
	if isApplying[player] then
		return
	end
	isApplying[player] = true
	local applied: HumanoidDescription? = nil
	local wearer: Humanoid? = nil
	while looks[player] ~= applied or humanoidOf(player) ~= wearer do
		applied = looks[player]
		wearer = humanoidOf(player)
		if applied and wearer then
			local description, humanoid = applied, wearer
			local ok, problem = pcall(function()
				humanoid:ApplyDescriptionAsync(description)
			end)
			if not ok then
				warn(`Couldn't dress {player.Name}: {problem}`)
			end
		end
	end
	isApplying[player] = nil
end

local function change(player: Player, edit: (description: HumanoidDescription) -> ())
	local current = looks[player]
	if not current then
		local humanoid = humanoidOf(player)
		if not humanoid then
			return
		end
		current = humanoid:GetAppliedDescription()
	end
	local description = current:Clone()
	edit(description)
	looks[player] = description
	applyLook(player)
end

local function onTryOutfit(player: Player, code: unknown)
	if not mayChange(player) or typeof(code) ~= "string" then
		return
	end
	local outfit = Catalog.find(code)
	if outfit then
		Stats.log(player, "OutfitTried", outfit.code)
		change(player, function(description)
			Wardrobe.dress(description, outfit)
		end)
	end
end

local function onTryItem(player: Player, assetId: unknown, wearer: unknown)
	if not mayChange(player) or typeof(assetId) ~= "number" then
		return
	end
	local slot = Catalog.slotOf(assetId)
	if slot then
		change(player, function(description)
			Wardrobe.wear(description, assetId, slot)
		end)
		return
	end
	local look = WardrobeService.lookOf(wearer)
	if look and table.find(Wardrobe.pieceIds(look), assetId) then
		change(player, function(description)
			Wardrobe.copyPiece(look, description, assetId)
		end)
	else
		Net.Notice:FireClient(player, GONE_NOTICE)
	end
end

local function onCopyLook(player: Player, wearer: unknown)
	if not mayChange(player) then
		return
	end
	local look = WardrobeService.lookOf(wearer)
	if look then
		change(player, function(description)
			Wardrobe.copyLook(look, description)
		end)
	else
		Net.Notice:FireClient(player, GONE_NOTICE)
	end
end

local function onTakeOff(player: Player, assetId: unknown)
	if not mayChange(player) or typeof(assetId) ~= "number" then
		return
	end
	change(player, function(description)
		Wardrobe.takeOff(description, assetId)
	end)
end

local function onResetAvatar(player: Player)
	if not mayChange(player) or not looks[player] then
		return
	end
	local ok, ownDescription = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
	end)
	if not ok then
		warn(`Couldn't load {player.Name}'s avatar: {ownDescription}`)
		Net.Notice:FireClient(player, "roblox lost your avatar. try again ig")
		return
	end
	if looks[player] then
		looks[player] = ownDescription
		applyLook(player)
	end
end

local function onPlayerAdded(player: Player)
	-- Roblox dresses every new character in the player's own avatar first.
	player.CharacterAppearanceLoaded:Connect(function()
		applyLook(player)
	end)
end

function WardrobeService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		looks[player] = nil
	end)
	Net.TryOutfit.OnServerEvent:Connect(onTryOutfit)
	Net.TryItem.OnServerEvent:Connect(onTryItem)
	Net.CopyLook.OnServerEvent:Connect(onCopyLook)
	Net.TakeOff.OnServerEvent:Connect(onTakeOff)
	Net.ResetAvatar.OnServerEvent:Connect(onResetAvatar)
end

return WardrobeService
