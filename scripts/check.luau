--!strict
-- Usage: lune run scripts/check
-- Runs the formatter, linter, type checker and tests at the same time.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local task = require("@lune/task")

local ROBLOX_TYPES = "globalTypes.d.luau"
local ROBLOX_TYPES_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau"

if not fs.isFile(ROBLOX_TYPES) then
	fs.writeFile(ROBLOX_TYPES, net.request(ROBLOX_TYPES_URL).body)
end
process.exec("rojo", { "sourcemap", "default.project.json", "-o", "sourcemap.json" })

local CHECKS = {
	{ name = "format", program = "stylua", args = { "--check", "src", "scripts", "tests" } },
	{ name = "lint", program = "selene", args = { "src" } },
	{
		name = "types",
		program = "luau-lsp",
		args = {
			"analyze",
			`--definitions=@roblox={ROBLOX_TYPES}`,
			"--sourcemap=sourcemap.json",
			"--base-luaurc=.luaurc",
			"src",
		},
	},
	{ name = "tests", program = "lune", args = { "run", "scripts/test" } },
}

local running, allPassed = #CHECKS, true
for _, check in CHECKS do
	task.spawn(function()
		local result = process.exec(check.program, check.args)
		print(`{if result.ok then "ok  " else "FAIL"} {check.name}`)
		if not result.ok then
			print(result.stdout, result.stderr)
			allPassed = false
		end
		running -= 1
	end)
end
while running > 0 do
	task.wait(0.05)
end
process.exit(if allPassed then 0 else 1)
