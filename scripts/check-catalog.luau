--!strict
-- Usage: lune run scripts/check-catalog
-- Lists every item the outfits use that players can't buy in the game.
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Catalog = require("../src/shared/Catalog")

local DETAILS_URL = "https://catalog.roblox.com/v1/catalog/items/details"
local MAX_IDS_PER_REQUEST = 100
-- Creators can also sell an item only on the website or only in games they list.
local SOLD_IN_EVERY_GAME = { ShopAndAllExperiences = true, ExperiencesDevApiOnly = true }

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

local function problemWith(item: any): string?
	if item.price == nil or item.isOffSale == true then
		return "off sale"
	elseif not SOLD_IN_EVERY_GAME[item.saleLocationType] then
		return "not sold in other games"
	end
	return nil
end

local problems: { [number]: string } = {}
for _, id in ids do
	problems[id] = "gone"
end
for first = 1, #ids, MAX_IDS_PER_REQUEST do
	local last = math.min(first + MAX_IDS_PER_REQUEST - 1, #ids)
	for _, item in fetchDetails(table.move(ids, first, last, 1, {})) do
		problems[item.id] = problemWith(item) :: any
	end
end

local problemCount = 0
for _, id in ids do
	local problem = problems[id]
	if problem then
		problemCount += 1
		print(`{problem}: {id} in {table.concat(outfitsByItem[id], ", ")}`)
	end
end
print(`{#ids} items checked, {problemCount} can't be bought`)
process.exit(if problemCount == 0 then 0 else 1)
