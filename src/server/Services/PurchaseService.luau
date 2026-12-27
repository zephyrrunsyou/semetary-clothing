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
local Stats = require(script.Parent.Parent.Stats)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local WardrobeService = require(script.Parent.WardrobeService)

type Customer = {
	-- Whether they own an item. Missing when Roblox couldn't tell; a sale turns it from false to true.
	owns: { [number]: boolean },
	cart: { number },
	-- Can still be the one being paid: a second prompt doesn't open while the first is showing.
	previousCart: { number },
}

-- A new item can take a moment to show up in the buyer's inventory.
local OWNERSHIP_CHECK_DELAYS = { 0, 2, 5, 10 }
local OWNERSHIP_ATTEMPTS = 2

local BROKEN_NOTICE = "the register is broken. try again ig"

local PurchaseService = {}

local customers: { [Player]: Customer } = {}

local mayBuy = RateLimiter.new(4, 1.5)
local mayReport = RateLimiter.new(4, 1.5)

local function wornIds(wearer: unknown): { number }
	local look = WardrobeService.lookOf(wearer)
	if not look then
		return {}
	end
	local ids = Wardrobe.pieceIds(look)
	for _, id in Wardrobe.bodyIds(look) do
		table.insert(ids, id)
	end
	return ids
end

local function askIfOwned(player: Player, assetId: number): boolean?
	for _ = 1, OWNERSHIP_ATTEMPTS do
		local ok, isOwned = pcall(function()
			return MarketplaceService:PlayerOwnsAssetAsync(player, assetId)
		end)
		if ok then
			return isOwned
		end
	end
	return nil
end

-- Only what the street sells counts. Someone can wear an item of their own and change its price at any time.
local function recordSale(player: Player, assetId: number)
	local item = ItemDetails.peek(assetId)
	if not Catalog.slotOf(assetId) or not item or not item.price then
		return
	end
	SpendService.record(player, item.price)
	Stats.log(player, "ItemSold", item.name, item.price)
	task.spawn(LiveFeedService.announce, {
		userId = player.UserId,
		name = player.Name,
		itemId = assetId,
		itemName = item.name,
		price = item.price,
	})
end

-- Yields until all items have been looked up. Records a sale for each one the player got since the last look.
local function updateOwnership(player: Player, customer: Customer, assetIds: { number })
	local owns = customer.owns
	local unanswered = 0
	for _, assetId in assetIds do
		if owns[assetId] then
			continue
		end
		unanswered += 1
		task.spawn(function()
			local isOwned = askIfOwned(player, assetId)
			local wasOwned = owns[assetId]
			if isOwned ~= nil and not wasOwned then
				owns[assetId] = isOwned
			end
			if isOwned and wasOwned == false then
				recordSale(player, assetId)
			end
			unanswered -= 1
		end)
	end
	while unanswered > 0 do
		task.wait()
	end
end

local function openPrompt(player: Player, assetIds: { number })
	local lineItems = {}
	for _, assetId in assetIds do
		table.insert(lineItems, { Type = Enum.MarketplaceProductType.AvatarAsset, Id = tostring(assetId) })
	end
	local ok, problem = pcall(function()
		MarketplaceService:PromptBulkPurchase(player, lineItems, {})
	end)
	if not ok then
		warn(`Couldn't open the purchase prompt: {problem}`)
		Net.Notice:FireClient(player, BROKEN_NOTICE)
	end
end

-- Sells what is in the catalog and what `wearer` has on, which is the player themselves when it is nil.
local function onBuyItems(player: Player, requested: unknown, wearer: unknown)
	local customer = customers[player]
	if not customer or not mayBuy(player) then
		return
	end
	local worn = wornIds(if wearer == nil then player else wearer)
	local assetIds = Cart.read(requested, Config.MaxCartSize, function(id)
		return Catalog.slotOf(id) ~= nil or table.find(worn, id) ~= nil
	end)
	if not assetIds then
		Net.Notice:FireClient(player, "too late. that fit is gone")
		return
	end

	local items = ItemDetails.fetch(assetIds)
	if next(items) == nil then
		Net.Notice:FireClient(player, BROKEN_NOTICE)
		return
	end
	local onSale: { number } = {}
	for _, assetId in assetIds do
		if items[assetId] and items[assetId].price then
			table.insert(onSale, assetId)
		end
	end
	if #onSale == 0 then
		Net.Notice:FireClient(player, "that's off sale. unlucky")
		return
	end

	updateOwnership(player, customer, onSale)
	local cart: { number } = {}
	for _, assetId in onSale do
		if not customer.owns[assetId] then
			table.insert(cart, assetId)
		end
	end
	if #cart == 0 then
		Net.Notice:FireClient(player, "you already own that ig")
		return
	end
	if customers[player] == customer then
		customer.previousCart = customer.cart
		customer.cart = cart
		openPrompt(player, cart)
	end
end

-- The client says when its prompt closed, but only a change of ownership counts as a sale.
local function onPurchaseFinished(player: Player)
	local customer = customers[player]
	if not customer or not mayReport(player) then
		return
	end
	local cart, previousCart = customer.cart, customer.previousCart
	for _, delaySeconds in OWNERSHIP_CHECK_DELAYS do
		task.wait(delaySeconds)
		if customers[player] ~= customer then
			return
		end
		updateOwnership(player, customer, cart)
		updateOwnership(player, customer, previousCart)
	end
end

local function onPlayerAdded(player: Player)
	customers[player] = { owns = {}, cart = {}, previousCart = {} }
end

local function onPlayerRemoving(player: Player)
	local customer = customers[player]
	customers[player] = nil
	if customer then
		-- Nothing reports a purchase when the player leaves with the prompt still open.
		updateOwnership(player, customer, customer.cart)
	end
end

function PurchaseService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	Net.BuyItems.OnServerEvent:Connect(onBuyItems)
	Net.PurchaseFinished.OnServerEvent:Connect(onPurchaseFinished)
end

return PurchaseService
