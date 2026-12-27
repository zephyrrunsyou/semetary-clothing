--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Parent.Ui.Theme)

local MEMBER_TAG = `<font color="#{Theme.Color.Muted:ToHex()}">[{Config.GroupName}]</font>`
local CHAT_PARTS = { "ChatWindowConfiguration", "ChatInputBarConfiguration" }

local ChatController = {}

local function tagMembers(message: TextChatMessage): TextChatMessageProperties?
	local source = message.TextSource
	local speaker = if source then Players:GetPlayerByUserId(source.UserId) else nil
	if not speaker or not speaker:GetAttribute("IsMember") then
		return nil
	end
	local properties = Instance.new("TextChatMessageProperties")
	properties.PrefixText = `{MEMBER_TAG} {message.PrefixText}`
	return properties
end

-- SetCore("ChatActive") would do this too, but Roblox remembers that for every game the player joins.
function ChatController.setVisible(isVisible: boolean)
	for _, className in CHAT_PARTS do
		local part: any = TextChatService:FindFirstChildOfClass(className)
		if part then
			part.Enabled = isVisible
		end
	end
end

function ChatController.start()
	TextChatService.OnIncomingMessage = tagMembers
end

return ChatController
