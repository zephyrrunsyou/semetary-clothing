--!strict
export type AccessorySlot = "Hair" | "Hat" | "Face" | "Neck" | "Shoulders" | "Front" | "Back" | "Waist"
export type ItemSlot = "Shirt" | "Pants" | AccessorySlot

export type Side = "Light" | "Dark"
export type Skin = "White" | "Pale" | "Grey" | "Black"

export type Outfit = {
	code: string,
	skin: Skin,
	Shirt: number,
	Pants: number,
	Hair: { number }?,
	Hat: { number }?,
	Face: { number }?,
	Neck: { number }?,
	Shoulders: { number }?,
	Front: { number }?,
	Back: { number }?,
	Waist: { number }?,
}

export type Item = {
	id: number,
	name: string,
	creator: string,
	creatorVerified: boolean,
	-- nil while the item is off sale.
	price: number?,
}

export type Spender = {
	userId: number,
	name: string,
	spent: number,
}

export type Purchase = {
	userId: number,
	name: string,
	itemId: number,
	itemName: string,
	price: number,
}

export type Boards = {
	spenders: { Spender },
	-- workspace:GetServerTimeNow() of the next leaderboard refresh.
	refreshAt: number,
	purchases: { Purchase },
}

export type TeleportResult = "Arrived" | "UnknownCode" | "NoCharacter" | "TooFast"

return nil
