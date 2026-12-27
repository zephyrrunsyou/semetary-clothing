--!strict
local Players = game:GetService("Players")

type Bucket = { tokens: number, refilledAt: number }

local RateLimiter = {}

-- The returned function says whether `player` may act now: `burst` times at once,
-- then once more every `secondsPerToken`.
function RateLimiter.new(burst: number, secondsPerToken: number): (player: Player) -> boolean
	local buckets: { [Player]: Bucket } = {}
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)

	return function(player)
		local now = os.clock()
		local bucket = buckets[player] or { tokens = burst, refilledAt = now }
		bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.refilledAt) / secondsPerToken)
		bucket.refilledAt = now
		buckets[player] = bucket
		if bucket.tokens < 1 then
			return false
		end
		bucket.tokens -= 1
		return true
	end
end

return table.freeze(RateLimiter)
