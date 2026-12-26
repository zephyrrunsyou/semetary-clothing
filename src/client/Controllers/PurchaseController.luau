--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)

local PurchaseController = {}

-- Only clients can connect to this event. The server checks what was really bought.
function PurchaseController.start()
	MarketplaceService.PromptBulkPurchaseFinished:Connect(function(_, status)
		if status == Enum.MarketplaceBulkPurchasePromptStatus.Completed then
			Net.PurchaseFinished:FireServer()
		end
	end)
end

return PurchaseController
