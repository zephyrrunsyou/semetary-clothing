--!strict
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)

type Purchase = Types.Purchase

local TOPIC = "Purchases"
local HISTORY_NAME = "RecentPurchases"
local HISTORY_SECONDS = 30 * 24 * 60 * 60

local LiveFeedService = {}

-- Newest first.
local recent: { Purchase } = {}

local function show(purchase: Purchase)
	table.insert(recent, 1, purchase)
	recent[Config.PurchasesShown + 1] = nil
	Net.PurchaseMade:FireAllClients(purchase)
end

local function attempt(what: string, action: () -> ())
	local ok, problem = pcall(action)
	if not ok then
		warn(`Live purchases: couldn't {what}: {problem}`)
	end
end

local function listenToOtherServers()
	attempt("listen to other servers", function()
		MessagingService:SubscribeAsync(TOPIC, function(message)
			if message.Data.server ~= game.JobId then
				show(message.Data.purchase)
			end
		end)
	end)
end

-- Gives a fresh server something to show before its first purchase.
local function loadHistory()
	attempt("load the history", function()
		local history = MemoryStoreService:GetSortedMap(HISTORY_NAME)
		local entries = history:GetRangeAsync(Enum.SortDirection.Descending, Config.PurchasesShown)
		for _, entry in entries do
			if #recent < Config.PurchasesShown then
				table.insert(recent, entry.value)
			end
		end
	end)
end

-- Yields.
function LiveFeedService.announce(purchase: Purchase)
	show(purchase)
	attempt("tell other servers", function()
		MessagingService:PublishAsync(TOPIC, { server = game.JobId, purchase = purchase })
	end)
	attempt("remember a purchase", function()
		local key = string.format("%015d_%d_%d", DateTime.now().UnixTimestampMillis, purchase.userId, purchase.itemId)
		MemoryStoreService:GetSortedMap(HISTORY_NAME):SetAsync(key, purchase, HISTORY_SECONDS)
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
