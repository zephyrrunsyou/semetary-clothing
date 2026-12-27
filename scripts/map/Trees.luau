--!strict
local roblox = require("@lune/roblox")

local Palette = require("./Palette")
local Parts = require("./Parts")
local Rng = require("./Rng")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local FORKS = 3
local THICKNESS_KEPT = 0.62
local FULL_TURN = 2 * math.pi

local function branch(model: Model, rng: Rng.Rng, foot: CFrame, length: number, thickness: number, forksLeft: number)
	local wood = Parts.detail(
		model,
		"Branch",
		Palette.DeadWood,
		Vector3.new(length, thickness, thickness),
		foot * CFrame.new(0, length / 2, 0) * Parts.UPRIGHT,
		"Cylinder"
	)
	if forksLeft == FORKS then
		wood.Name = "Trunk"
		wood.CanCollide = true
	end
	if forksLeft == 0 then
		return
	end

	local function grow(height: number, turn: number, lean: number)
		branch(
			model,
			rng,
			foot * CFrame.new(0, length * height, 0) * CFrame.Angles(0, turn, 0) * CFrame.Angles(lean, 0, 0),
			length * rng:between(0.62, 0.82),
			thickness * THICKNESS_KEPT,
			forksLeft - 1
		)
	end

	local turn = rng:between(0, FULL_TURN)
	grow(0.97, turn, math.rad(rng:between(6, 20)))
	local sideShoots = if rng:chance(0.5) then 2 else 1
	for shoot = 1, sideShoots do
		local shootTurn = turn + math.pi * (shoot + rng:spread(0.35))
		grow(rng:between(0.62, 0.92), shootTurn, math.rad(rng:between(32, 58)))
	end
end

-- A bare tree about 2.6 times as tall as its trunk.
return function(parent: Instance, foot: CFrame, trunkLength: number, rng: Rng.Rng)
	local model = Parts.model(parent, "DeadTree")
	local settled = foot * CFrame.Angles(math.rad(rng:spread(5)), 0, math.rad(rng:spread(5)))
	branch(model, rng, settled, trunkLength, trunkLength * 0.15, FORKS)
end
