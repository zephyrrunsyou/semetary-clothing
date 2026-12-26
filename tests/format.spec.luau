--!strict
local Format = require("../src/shared/Format")

local function expect(actual: string, expected: string)
	assert(actual == expected, `expected "{expected}", got "{actual}"`)
end

return {
	["commas group thousands"] = function()
		expect(Format.commas(0), "0")
		expect(Format.commas(999), "999")
		expect(Format.commas(1000), "1,000")
		expect(Format.commas(123456), "123,456")
		expect(Format.commas(1234567), "1,234,567")
	end,

	["countdown shows minutes and seconds and stops at zero"] = function()
		expect(Format.countdown(84), "01:24")
		expect(Format.countdown(59.2), "01:00")
		expect(Format.countdown(-3), "00:00")
	end,
}
