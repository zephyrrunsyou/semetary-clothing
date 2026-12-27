--!strict
local Cart = {}

-- Turns what a client sent into 1 to `maxSize` distinct ids, or nil if any of it is not allowed.
function Cart.read(value: unknown, maxSize: number, isAllowed: (id: number) -> boolean): { number }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { unknown }
	local size = #list
	if size == 0 or size > maxSize then
		return nil
	end
	local ids: { number } = {}
	for index = 1, size do
		local id = list[index]
		if typeof(id) ~= "number" or not isAllowed(id) then
			return nil
		end
		if not table.find(ids, id) then
			table.insert(ids, id)
		end
	end
	return ids
end

return table.freeze(Cart)
