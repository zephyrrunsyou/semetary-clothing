--!strict
-- Usage: lune run scripts/build-map
-- Builds the whole world into assets/Map.rbxm. The result is the same on every run.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Boards = require("./map/Boards")
local Bounds = require("./map/Bounds")
local Chapel = require("./map/Chapel")
local Gate = require("./map/Gate")
local Lamps = require("./map/Lamps")
local Lots = require("./map/Lots")
local Pavements = require("./map/Pavements")
local Pedestals = require("./map/Pedestals")
local Plaza = require("./map/Plaza")
local Signposts = require("./map/Signposts")
local Streets = require("./map/Streets")

local OUTPUT = "assets/Map.rbxm"
local MAX_PARTS = 3500
local MAX_LIGHTS = 60

local map = roblox.Instance.new("Folder")
map.Name = "Map"

for _, build in { Streets, Pavements, Plaza, Gate, Pedestals, Lamps, Signposts, Lots, Chapel, Boards, Bounds } do
	build(map)
end

local function count(root: Instance, class: string): number
	local total = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA(class) then
			total += 1
		end
	end
	return total
end

for _, section in map:GetChildren() do
	print(
		string.format("%-10s %5d parts %3d lights", section.Name, count(section, "BasePart"), count(section, "Light"))
	)
end
local parts, lights = count(map, "BasePart"), count(map, "Light")
print(`{parts} of {MAX_PARTS} parts, {lights} of {MAX_LIGHTS} lights`)
assert(parts <= MAX_PARTS, "The map has too many parts for phones")
assert(lights <= MAX_LIGHTS, "The map has too many lights for phones")

fs.writeFile(OUTPUT, roblox.serializeModel({ map }))
print(`Wrote {OUTPUT}`)
