--!strict
local FIRST_WAIT_SECONDS = 2

local Retry = {}

-- Yields until `action` works, waiting twice as long after every failure. Returns nil once `attempts` are used up.
function Retry.call<T>(what: string, attempts: number, action: () -> T): T?
	for attempt = 1, attempts do
		local ok, result = pcall(action)
		if ok then
			return result
		end
		warn(`Couldn't {what}, attempt {attempt} of {attempts}: {result}`)
		if attempt < attempts then
			task.wait(FIRST_WAIT_SECONDS * 2 ^ (attempt - 1))
		end
	end
	return nil
end

return table.freeze(Retry)
