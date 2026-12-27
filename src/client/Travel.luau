--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Notices = require(script.Parent.Ui.Notices)
local Types = require(ReplicatedStorage.Shared.Types)

local MAX_CODE_SHOWN = 16
local REFUSALS: { [Types.TeleportResult]: string } = {
	NoCharacter = "you need a body for that",
	TooFast = "slow down. they're not going anywhere",
}

local Travel = {}

-- Yields. Takes the player to an outfit's mannequin and returns whether they got there. A notice says why not.
function Travel.toOutfit(code: string): boolean
	local ok, result = pcall(function(): Types.TeleportResult
		return Net.TeleportToOutfit:InvokeServer(code)
	end)
	if ok and result == "Arrived" then
		return true
	elseif ok and result == "UnknownCode" then
		Notices.show(`no outfit called {string.sub(code, 1, MAX_CODE_SHOWN)}. rip`)
	else
		Notices.show(ok and REFUSALS[result] or "the teleport broke. try again")
	end
	return false
end

return table.freeze(Travel)
