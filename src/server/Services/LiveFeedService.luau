--!strict
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Retry = require(script.Parent.Parent.Retry)
local Types = require(ReplicatedStorage.Shared.Types)

type Purchase = Types.Purchase

local TOPIC = "Purchases"
local HISTORY_NAME = "PurchaseHistory"
local HISTORY_KEY = "Newest"
local HISTORY_SECONDS = 30 * 24 * 60 * 60
local ATTEMPTS = 6

local LiveFeedService = {}

-- Newest first.
local recent: { Purchase } = {}

local function addNewest(purchases: { Purchase }, purchase: Purchase)
	table.insert(purchases, 1, purchase)
	purchases[Config.PurchasesShown + 1] = nil
end

local function show(purchase: Purchase)
	addNewest(recent, purchase)
	Net.PurchaseMade:FireAllClients(purchase)
end

local function listenToOtherServers()
	Retry.call("listen for purchases on other servers", ATTEMPTS, function()
		return MessagingService:SubscribeAsync(TOPIC, function(message)
			if message.Data.server ~= game.JobId then
				show(message.Data.purchase)
			end
		end)
	end)
end

-- Gives a fresh server something to show before its first purchase.
local function loadHistory()
	local history = Retry.call("load the latest purchases", ATTEMPTS, function(): { Purchase }
		return MemoryStoreService:GetHashMap(HISTORY_NAME):GetAsync(HISTORY_KEY) or {}
	end)
	for _, purchase in history or {} do
		if #recent < Config.PurchasesShown then
			table.insert(recent, purchase)
		end
	end
end

-- One entry for all of them: the memory a game may use is small, and one entry per purchase would fill it.
local function remember(purchase: Purchase)
	Retry.call("remember a purchase", ATTEMPTS, function()
		return MemoryStoreService:GetHashMap(HISTORY_NAME):UpdateAsync(HISTORY_KEY, function(saved: { Purchase }?)
			local purchases = saved or {}
			addNewest(purchases, purchase)
			return purchases
		end, HISTORY_SECONDS)
	end)
end

-- Yields.
function LiveFeedService.announce(purchase: Purchase)
	show(purchase)
	task.spawn(remember, purchase)
	Retry.call("tell other servers about a purchase", ATTEMPTS, function()
		MessagingService:PublishAsync(TOPIC, { server = game.JobId, purchase = purchase })
		return true
	end)
end

function LiveFeedService.recent(): { Purchase }
	return recent
end

function LiveFeedService.start()
	task.spawn(listenToOtherServers)
	loadHistory()
end

return LiveFeedService
