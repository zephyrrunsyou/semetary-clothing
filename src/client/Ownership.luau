--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

type PurchasedItem = {
	type: Enum.MarketplaceProductType,
	id: string,
	status: Enum.MarketplaceItemPurchaseStatus,
}

local player = Players.LocalPlayer

local owned: { [number]: true } = {}
local changed: BindableEvent = Instance.new("BindableEvent")

local Ownership = {}

-- Fires for every item that turns out to be owned.
Ownership.Changed = changed.Event

local function remember(assetId: number)
	if not owned[assetId] then
		owned[assetId] = true
		changed:Fire()
	end
end

-- False as well while an item is being looked up, and when that failed.
function Ownership.isOwned(assetId: number): boolean
	return owned[assetId] ~= nil
end

-- Doesn't yield. Changed fires for those that are owned, once Roblox has answered.
function Ownership.lookUp(assetIds: { number })
	for _, assetId in assetIds do
		if owned[assetId] then
			continue
		end
		task.spawn(function()
			local ok, isOwned = pcall(function()
				return MarketplaceService:PlayerOwnsAssetAsync(player, assetId)
			end)
			if ok and isOwned then
				remember(assetId)
			end
		end)
	end
end

local function isInInventory(item: PurchasedItem): boolean
	return item.type == Enum.MarketplaceProductType.AvatarAsset
		and (
			item.status == Enum.MarketplaceItemPurchaseStatus.Success
			or item.status == Enum.MarketplaceItemPurchaseStatus.AlreadyOwned
		)
end

-- A lookup can miss new items for a few seconds, so this goes by what the purchase prompt says it sold.
MarketplaceService.PromptBulkPurchaseFinished:Connect(function(_, status, results)
	if status ~= Enum.MarketplaceBulkPurchasePromptStatus.Completed then
		return
	end
	for _, item in results.Items :: { PurchasedItem } do
		local assetId = tonumber(item.id)
		if assetId and isInInventory(item) then
			remember(assetId)
		end
	end
end)

return table.freeze(Ownership)
