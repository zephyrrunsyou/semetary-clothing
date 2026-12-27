--!strict
-- The MINSTD generator (Park and Miller): the same seed gives the same map on every machine.
local MULTIPLIER = 48271
local MODULUS = 2147483647

local Rng = {}
Rng.__index = Rng

export type Rng = typeof(setmetatable({} :: { state: number }, Rng))

function Rng.new(seed: number): Rng
	return setmetatable({ state = seed }, Rng)
end

function Rng.between(self: Rng, low: number, high: number): number
	self.state = self.state * MULTIPLIER % MODULUS
	return low + (high - low) * self.state / MODULUS
end

-- Between -limit and limit.
function Rng.spread(self: Rng, limit: number): number
	return self:between(-limit, limit)
end

function Rng.chance(self: Rng, probability: number): boolean
	return self:between(0, 1) < probability
end

function Rng.pick<T>(self: Rng, choices: { T }): T
	return choices[1 + math.floor(self:between(0, #choices))]
end

return Rng
