--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFeedService = require(script.Parent.LiveFeedService)
local Net = require(ReplicatedStorage.Shared.Net)
local SpendService = require(script.Parent.SpendService)
local Types = require(ReplicatedStorage.Shared.Types)

local BoardsService = {}

function BoardsService.start()
	Net.GetBoards.OnServerInvoke = function(): Types.Boards
		local spenders, refreshAt = SpendService.topSpenders()
		return { spenders = spenders, refreshAt = refreshAt, purchases = LiveFeedService.recent() }
	end
end

return BoardsService
