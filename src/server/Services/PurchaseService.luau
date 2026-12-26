--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cart = require(script.Parent.Parent.Cart)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local ItemDetails = require(ReplicatedStorage.Shared.ItemDetails)
local LiveFeedService = require(script.Parent.LiveFeedService)
local Net = require(ReplicatedStorage.Shared.Net)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local SpendService = require(script.Parent.SpendService)
local Types = require(ReplicatedStorage.Shared.Types)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

type Items = { [number]: Types.Item }

-- A new item can take a moment to show up in the buyer's inventory.
local OWNERSHIP_CHECK_DELAYS = { 0, 2, 5, 10 }

local PurchaseService = {}

-- What the last prompt offered each player, without the items they owned already.
local offers: { [Player]: Items } = {}

local mayBuy = RateLimiter.new(4, 1.5)

local function wornIds(player: Player): { number }
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return if humanoid then Wardrobe.assetIds(humanoid:GetAppliedDescription()) else {}
end

local function owns(player: Player, assetId: number): boolean
	local ok, result = pcall(function()
		return MarketplaceService:PlayerOwnsAssetAsync(player, assetId)
	end)
	return ok and result
end

-- Yields until every id has been checked.
local function ownedAmong(player: Player, assetIds: { number }): { [number]: boolean }
	local owned: { [number]: boolean } = {}
	local remaining = #assetIds
	for _, assetId in assetIds do
		task.spawn(function()
			owned[assetId] = owns(player, assetId)
			remaining -= 1
		end)
	end
	while remaining > 0 do
		task.wait()
	end
	return owned
end

local function onBuyItems(player: Player, requested: unknown)
	if not mayBuy(player) then
		return
	end
	local worn = wornIds(player)
	local assetIds = Cart.read(requested, Config.MaxCartSize, function(id)
		return Catalog.slotOf(id) ~= nil or table.find(worn, id) ~= nil
	end)
	if not assetIds then
		return
	end

	local items = ItemDetails.fetch(assetIds)
	local owned = ownedAmong(player, assetIds)
	local offer: Items = {}
	local lineItems = {}
	local isAnyOnSale = false
	for _, assetId in assetIds do
		local item = items[assetId]
		if item and item.price then
			isAnyOnSale = true
			if not owned[assetId] then
				offer[assetId] = item
				table.insert(lineItems, { Type = Enum.MarketplaceProductType.AvatarAsset, Id = tostring(assetId) })
			end
		end
	end

	if #lineItems == 0 then
		Net.Notice:FireClient(player, if isAnyOnSale then "you already own that ig" else "that's off sale. unlucky")
		return
	end
	if player.Parent ~= Players then
		return
	end
	offers[player] = offer
	local ok, problem = pcall(function()
		MarketplaceService:PromptBulkPurchase(player, lineItems, {})
	end)
	if not ok then
		warn(`Couldn't open the purchase prompt: {problem}`)
		Net.Notice:FireClient(player, "the register is broken. try again ig")
	end
end

-- The client says when its prompt closed, but only a change of ownership counts as a sale.
local function onPurchaseFinished(player: Player)
	local offer = offers[player]
	offers[player] = nil
	if not offer then
		return
	end

	for _, delaySeconds in OWNERSHIP_CHECK_DELAYS do
		task.wait(delaySeconds)
		local unsettled: { number } = {}
		for assetId in offer do
			table.insert(unsettled, assetId)
		end
		if #unsettled == 0 or player.Parent ~= Players then
			return
		end
		for assetId, isOwned in ownedAmong(player, unsettled) do
			if isOwned then
				local item = offer[assetId]
				offer[assetId] = nil
				SpendService.record(player, item.price :: number)
				task.spawn(LiveFeedService.announce, {
					userId = player.UserId,
					name = player.Name,
					itemId = assetId,
					itemName = item.name,
					price = item.price :: number,
				})
			end
		end
	end
end

function PurchaseService.start()
	Players.PlayerRemoving:Connect(function(player)
		offers[player] = nil
	end)
	Net.BuyItems.OnServerEvent:Connect(onBuyItems)
	Net.PurchaseFinished.OnServerEvent:Connect(onPurchaseFinished)
end

return PurchaseService
