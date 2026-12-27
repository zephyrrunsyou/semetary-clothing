--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Retry = require(script.Parent.Parent.Retry)

local LOOKUP_ATTEMPTS = 4

local CommunityService = {}

-- Clients read the attribute to tag members in the chat.
local function markAsMember(player: Player)
	player:SetAttribute("IsMember", true)
end

local function onPlayerAdded(player: Player)
	local isMember = Retry.call(`look up {player.Name} in the community`, LOOKUP_ATTEMPTS, function(): boolean
		return player:IsInGroupAsync(Config.GroupId)
	end)
	if isMember then
		markAsMember(player)
	end
end

function CommunityService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	-- The client's word is enough for a chat tag. Right after someone joins, a server can still get the old answer.
	Net.JoinedCommunity.OnServerEvent:Connect(markAsMember)
end

return CommunityService
