--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Notices = require(script.Parent.Parent.Ui.Notices)

local PurchaseController = {}

function PurchaseController.start()
	Net.Notice.OnClientEvent:Connect(Notices.show)
	-- Only clients can connect to this event. The server checks what was really bought.
	MarketplaceService.PromptBulkPurchaseFinished:Connect(function(_, status)
		if status == Enum.MarketplaceBulkPurchasePromptStatus.Completed then
			Net.PurchaseFinished:FireServer()
		end
	end)
end

return PurchaseController
