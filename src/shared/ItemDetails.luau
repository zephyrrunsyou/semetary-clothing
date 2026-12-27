--!strict
local AvatarEditorService = game:GetService("AvatarEditorService")

local Price = require("./Price")
local Types = require("./Types")

type Item = Types.Item

local MAX_IDS_PER_REQUEST = 100
local MAX_CACHED_ITEMS = 2000
local SECONDS_FRESH = 600

local cache: { [number]: { item: Item, fetchedAt: number } } = {}
local cachedCount = 0

local ItemDetails = {}

local function remember(details: any)
	if cachedCount >= MAX_CACHED_ITEMS then
		table.clear(cache)
		cachedCount = 0
	end
	if not cache[details.Id] then
		cachedCount += 1
	end
	cache[details.Id] = {
		item = {
			id = details.Id,
			name = details.Name,
			creator = details.CreatorName,
			creatorVerified = details.CreatorHasVerifiedBadge == true,
			price = Price.of(details),
		},
		fetchedAt = os.clock(),
	}
end

-- nil until a fetch has loaded the item.
function ItemDetails.peek(id: number): Item?
	local entry = cache[id]
	return if entry then entry.item else nil
end

-- Yields. Items that couldn't be loaded are missing from the result.
function ItemDetails.fetch(ids: { number }): { [number]: Item }
	local missing: { number } = {}
	for _, id in ids do
		local entry = cache[id]
		if not entry or os.clock() - entry.fetchedAt > SECONDS_FRESH then
			table.insert(missing, id)
		end
	end

	for first = 1, #missing, MAX_IDS_PER_REQUEST do
		local batch = table.move(missing, first, math.min(first + MAX_IDS_PER_REQUEST - 1, #missing), 1, {})
		local ok, result = pcall(function()
			return AvatarEditorService:GetBatchItemDetailsAsync(batch, Enum.AvatarItemType.Asset)
		end)
		if ok then
			for _, details in result do
				remember(details)
			end
		else
			warn(`Couldn't load details for {#batch} items: {result}`)
		end
	end

	local items: { [number]: Item } = {}
	for _, id in ids do
		items[id] = ItemDetails.peek(id) :: any
	end
	return items
end

return table.freeze(ItemDetails)
