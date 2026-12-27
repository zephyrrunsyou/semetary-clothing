--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local MannequinService = require(script.Parent.MannequinService)
local Net = require(ReplicatedStorage.Shared.Net)
local Placement = require(script.Parent.Parent.Placement)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local Stats = require(script.Parent.Parent.Stats)
local Types = require(ReplicatedStorage.Shared.Types)

local STREAM_TIMEOUT_SECONDS = 4

local TravelService = {}

local mayTravel = RateLimiter.new(3, 2)

local function livingCharacter(player: Player): Model?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return if humanoid and humanoid.Health > 0 then character else nil
end

local function onTeleportToOutfit(player: Player, code: unknown): Types.TeleportResult
	if not mayTravel(player) then
		return "TooFast"
	end
	local outfit = if typeof(code) == "string" then Catalog.find(code) else nil
	local destination = if outfit then MannequinService.visitorCFrame(outfit.code) else nil
	if not outfit or not destination then
		return "UnknownCode"
	end

	-- Arriving before the ground has streamed in would drop the player through it.
	pcall(function()
		player:RequestStreamAroundAsync(destination.Position, STREAM_TIMEOUT_SECONDS)
	end)
	local character = livingCharacter(player)
	if not character then
		return "NoCharacter"
	end
	Placement.moveRootTo(character, destination)
	Stats.log(player, "OutfitVisited", outfit.code)
	return "Arrived"
end

function TravelService.start()
	Net.TeleportToOutfit.OnServerInvoke = onTeleportToOutfit
end

return TravelService
