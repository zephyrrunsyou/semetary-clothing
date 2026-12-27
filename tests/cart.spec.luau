--!strict
local Cart = require("../src/server/Cart")

local MAX_SIZE = 3

local function isSold(id: number): boolean
	return id == 10 or id == 20 or id == 30
end

local function read(value: unknown): { number }?
	return Cart.read(value, MAX_SIZE, isSold)
end

return {
	["accepts items the store sells"] = function()
		local ids = read({ 20, 10 })
		assert(ids and #ids == 2 and ids[1] == 20 and ids[2] == 10)
	end,

	["drops duplicates"] = function()
		local ids = read({ 10, 10, 10 })
		assert(ids and #ids == 1)
	end,

	["rejects anything that isn't a list of 1 to the maximum size"] = function()
		for _, value in { "10", 10, true, {}, { 10, 20, 30, 10 }, { first = 10 } } :: { unknown } do
			assert(read(value) == nil)
		end
		assert(read(nil) == nil)
	end,

	["rejects the whole cart when one entry isn't sold here"] = function()
		assert(read({ 10, 99 }) == nil)
		assert(read({ 10, "20" }) == nil)
		assert(read({ 10, 0 / 0 }) == nil)
		assert(read({ 10, math.huge }) == nil)
		assert(read({ { 10 } }) == nil)
	end,
}
