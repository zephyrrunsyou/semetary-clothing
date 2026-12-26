--!strict
local remotes = script.Parent:WaitForChild("Remotes")

return table.freeze({
	-- Client to server.
	TryOutfit = remotes:WaitForChild("TryOutfit") :: RemoteEvent, -- (code: string)
	TryItem = remotes:WaitForChild("TryItem") :: RemoteEvent, -- (assetId: number)
	ResetAvatar = remotes:WaitForChild("ResetAvatar") :: RemoteEvent, -- ()
	BuyItems = remotes:WaitForChild("BuyItems") :: RemoteEvent, -- (assetIds: { number })
	PurchaseFinished = remotes:WaitForChild("PurchaseFinished") :: RemoteEvent, -- ()
	TeleportToOutfit = remotes:WaitForChild("TeleportToOutfit") :: RemoteFunction, -- (code: string) -> TeleportResult
	GetBoards = remotes:WaitForChild("GetBoards") :: RemoteFunction, -- () -> Boards

	-- Server to client.
	SpendersChanged = remotes:WaitForChild("SpendersChanged") :: RemoteEvent, -- (spenders: { Spender }, refreshAt: number)
	PurchaseMade = remotes:WaitForChild("PurchaseMade") :: RemoteEvent, -- (purchase: Purchase)
	Notice = remotes:WaitForChild("Notice") :: RemoteEvent, -- (message: string)
})
