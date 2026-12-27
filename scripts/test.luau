--!strict
-- Usage: lune run scripts/test
local fs = require("@lune/fs")
local process = require("@lune/process")

local SUFFIX = ".spec.luau"

local passed, failed = 0, 0
for _, file in fs.readDir("tests") do
	if string.sub(file, -#SUFFIX) ~= SUFFIX then
		continue
	end
	local name = string.sub(file, 1, -#".luau" - 1)
	local cases: { [string]: () -> () } = (require :: any)(`../tests/{name}`)
	for case, run in cases do
		local ok, problem = pcall(run)
		if ok then
			passed += 1
		else
			failed += 1
			print(`FAIL {file}: {case}\n     {problem}`)
		end
	end
end

print(`{passed} passed, {failed} failed`)
process.exit(if failed == 0 then 0 else 1)
