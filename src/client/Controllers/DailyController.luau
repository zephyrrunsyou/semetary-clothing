--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local New = require(script.Parent.Parent.Ui.New)
local Notices = require(script.Parent.Parent.Ui.Notices)
local Theme = require(script.Parent.Parent.Ui.Theme)

local MANNEQUIN_TAG = "Mannequin"
local SECONDS_PER_DAY = 24 * 60 * 60

-- The part in pixels keeps the text readable from across the street, about 50 studs from the camera.
local SIGN_SIZE = UDim2.new(5, 64, 1.2, 16)
local SIGN_MAX_DISTANCE = 70
-- From the HumanoidRootPart to the lower edge of the sign, clear of the tallest hat.
local SIGN_HEIGHT_STUDS = 3.5

local SECONDS_FOR_PARTS_TO_ARRIVE = 5
local SECONDS_BEFORE_ANNOUNCING = 1

local player = Players.LocalPlayer

local codeOfTheDay = ""
local sign: BillboardGui = New("BillboardGui", {
	Name = "FitOfTheDay",
	LightInfluence = 0,
	MaxDistance = SIGN_MAX_DISTANCE,
	Parent = player:WaitForChild("PlayerGui"),
	ResetOnSpawn = false,
	Size = SIGN_SIZE,
	SizeOffset = Vector2.new(0, 0.5),
	StudsOffsetWorldSpace = Vector3.new(0, SIGN_HEIGHT_STUDS, 0),
}, {
	New("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Font.Wordmark,
		Size = UDim2.fromScale(1, 1),
		Text = "fit of the day",
		TextColor3 = Theme.Color.Text,
		TextScaled = true,
	}),
})

local DailyController = {}

local function hangSign(part: Instance?)
	sign.Adornee = part :: any
end

-- Yields until the mannequin's parts have streamed in.
local function markIfChosen(mannequin: Instance)
	if mannequin.Name ~= codeOfTheDay then
		return
	end
	local root = mannequin:WaitForChild("HumanoidRootPart", SECONDS_FOR_PARTS_TO_ARRIVE)
	if root and root:IsDescendantOf(Workspace) and mannequin.Name == codeOfTheDay then
		hangSign(root)
	end
end

local function unmark(mannequin: Instance)
	if mannequin.Name == codeOfTheDay then
		hangSign(nil)
	end
end

local function startDay()
	codeOfTheDay = Catalog.fitOfTheDay(os.time()).code
	hangSign(nil)
	for _, mannequin in CollectionService:GetTagged(MANNEQUIN_TAG) do
		task.spawn(markIfChosen, mannequin)
	end
end

local function announce()
	local _ = player.Character or player.CharacterAdded:Wait()
	-- The loading screen would cover the notice.
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	task.wait(SECONDS_BEFORE_ANNOUNCING)
	Notices.show(`fit of the day: {codeOfTheDay}. nobody voted`)
end

function DailyController.start()
	startDay()
	CollectionService:GetInstanceAddedSignal(MANNEQUIN_TAG):Connect(markIfChosen)
	CollectionService:GetInstanceRemovedSignal(MANNEQUIN_TAG):Connect(unmark)
	task.spawn(announce)
	while true do
		task.wait(SECONDS_PER_DAY - os.time() % SECONDS_PER_DAY)
		startDay()
	end
end

return DailyController
