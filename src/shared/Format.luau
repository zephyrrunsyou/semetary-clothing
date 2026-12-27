--!strict
local Format = {}

Format.RobuxGlyph = utf8.char(0xE002)

function Format.robux(amount: number): string
	return `{Format.RobuxGlyph}{Format.commas(amount)}`
end

function Format.commas(amount: number): string
	local digits = string.format("%d", amount)
	local grouped = string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(grouped), "^,", ""))
end

function Format.countdown(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d", whole // 60, whole % 60)
end

return table.freeze(Format)
