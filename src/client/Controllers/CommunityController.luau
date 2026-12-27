--!strict
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Notices = require(script.Parent.Parent.Ui.Notices)

local SECONDS_BEFORE_ASKING = 3

local player = Players.LocalPlayer

local CommunityController = {}

local function isMember(): boolean
	local ok, result = pcall(function()
		return player:IsInGroupAsync(Config.GroupId)
	end)
	return ok and result
end

-- Yields until the player answers.
function CommunityController.askToJoin()
	if isMember() then
		Notices.show(`you're already in {Config.GroupName} ig`)
		return
	end
	local ok, status = pcall(function()
		return GroupService:PromptJoinAsync(Config.GroupId)
	end)
	if not ok then
		warn(`Couldn't show the community prompt: {status}`)
	elseif status == Enum.GroupMembershipStatus.Joined then
		Net.JoinedCommunity:FireServer()
		Notices.show(`welcome to {Config.GroupName} ig`)
	end
end

function CommunityController.start()
	local _ = player.Character or player.CharacterAdded:Wait()
	task.wait(SECONDS_BEFORE_ASKING)
	if not isMember() then
		CommunityController.askToJoin()
	end
end

return CommunityController
