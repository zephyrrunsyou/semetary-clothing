--!strict
-- Usage: lune run scripts/check-catalog
-- Lists every item the outfits use that is off sale or gone.
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Catalog = require("../src/shared/Catalog")

local DETAILS_URL = "https://catalog.roblox.com/v1/catalog/items/details"
local MAX_IDS_PER_REQUEST = 100

local outfitsByItem: { [number]: { string } } = {}
local ids: { number } = {}
for _, side in { Catalog.Outfits.Light, Catalog.Outfits.Dark } do
	for _, outfit in side do
		for _, id in Catalog.itemIds(outfit) do
			if not outfitsByItem[id] then
				outfitsByItem[id] = {}
				table.insert(ids, id)
			end
			table.insert(outfitsByItem[id], outfit.code)
		end
	end
end

local csrfToken = ""
local function fetchDetails(batch: { number }): { any }
	local items = {}
	for _, id in batch do
		table.insert(items, { itemType = "Asset", id = id })
	end
	local function post()
		return net.request({
			url = DETAILS_URL,
			method = "POST",
			headers = { ["Content-Type"] = "application/json", ["X-CSRF-TOKEN"] = csrfToken },
			body = serde.encode("json", { items = items }),
		})
	end
	local response = post()
	if response.statusCode == 403 then
		csrfToken = response.headers["x-csrf-token"]
		response = post()
	end
	assert(response.ok, `Roblox answered {response.statusCode} {response.statusMessage}`)
	return serde.decode("json", response.body).data
end

local onSale: { [number]: boolean } = {}
for first = 1, #ids, MAX_IDS_PER_REQUEST do
	local last = math.min(first + MAX_IDS_PER_REQUEST - 1, #ids)
	for _, item in fetchDetails(table.move(ids, first, last, 1, {})) do
		onSale[item.id] = item.price ~= nil and item.isOffSale ~= true
	end
end

local problems = 0
for _, id in ids do
	if not onSale[id] then
		problems += 1
		print(`off sale: {id} in {table.concat(outfitsByItem[id], ", ")}`)
	end
end
print(`{#ids} items checked, {problems} off sale`)
process.exit(if problems == 0 then 0 else 1)
