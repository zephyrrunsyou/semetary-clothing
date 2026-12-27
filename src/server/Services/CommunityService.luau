--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Retry = require(script.Parent.Parent.Retry)

local LOOKUP_ATTEMPTS = 4

local CommunityService = {}

-- Clients read the attribute to tag members in the chat.
local function onPlayerAdded(player: Player)
	local isMember = Retry.call(`look up {player.Name} in the community`, LOOKUP_ATTEMPTS, function(): boolean
		return player:IsInGroupAsync(Config.GroupId)
	end)
	player:SetAttribute("IsMember", isMember == true)
end

function CommunityService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return CommunityService
