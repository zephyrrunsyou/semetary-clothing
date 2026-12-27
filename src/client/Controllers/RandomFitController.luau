--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Travel = require(script.Parent.Parent.Travel)
local ViewerController = require(script.Parent.ViewerController)

local outfits = Catalog.OutfitsAcrossStreet
local random = Random.new()

-- A random place on the street until the first visit.
local lastVisited = random:NextInteger(1, #outfits)
local isTravelling = false

local RandomFitController = {}

-- Moves on by less than a full round, so it never ends at the last outfit again.
local function pickNext(): number
	return (lastVisited - 1 + random:NextInteger(1, #outfits - 1)) % #outfits + 1
end

-- Yields until the player has arrived.
function RandomFitController.visit()
	if isTravelling then
		return
	end
	isTravelling = true
	local destination = pickNext()
	local code = outfits[destination].code
	local hasArrived = Travel.toOutfit(code)
	isTravelling = false

	if hasArrived then
		lastVisited = destination
		ViewerController.viewOutfit(code)
	end
end

function RandomFitController.start() end

return RandomFitController
