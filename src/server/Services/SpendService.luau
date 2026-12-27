--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Retry = require(script.Parent.Parent.Retry)
local Types = require(ReplicatedStorage.Shared.Types)

-- Nothing bought in Studio is paid for, so it must not reach the live board.
local STORE_NAME = if RunService:IsStudio() then "RobuxSpentStudio" else "RobuxSpent"
local STAT_NAME = `{Format.RobuxGlyph} Spent`
local LOAD_ATTEMPTS = 4

local SpendService = {}

local topSpenders: { Types.Spender } = {}
local refreshAt = 0

-- What each user spent since their last successful save.
local unsaved: { [number]: number } = {}
local savesRunning = 0

-- nil in a place that isn't published or has no API access.
local store: OrderedDataStore? = nil

local function openStore(): OrderedDataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(STORE_NAME)
	end)
	if ok then
		return result
	end
	warn(`Spending won't be saved: {result}`)
	return nil
end

local function statOf(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	return if leaderstats then leaderstats:FindFirstChild(STAT_NAME) :: IntValue? else nil
end

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local stat = Instance.new("IntValue")
	stat.Name = STAT_NAME
	stat.Parent = leaderstats
	leaderstats.Parent = player

	local openedStore = store
	if not openedStore then
		return
	end
	local saved = Retry.call(`load what {player.Name} spent`, LOAD_ATTEMPTS, function(): number
		return openedStore:GetAsync(tostring(player.UserId)) or 0
	end)
	-- Added, not assigned: a purchase may have landed while this was loading.
	stat.Value += saved or 0
end

-- What fails to save goes back to `unsaved` for the next refresh.
local function save(userId: number)
	local openedStore = store
	local amount = unsaved[userId]
	if not openedStore or not amount then
		return
	end
	unsaved[userId] = nil
	savesRunning += 1
	local ok, problem = pcall(function()
		openedStore:IncrementAsync(tostring(userId), amount)
	end)
	savesRunning -= 1
	if not ok then
		warn(`Couldn't save {amount} spent by {userId}: {problem}`)
		unsaved[userId] = (unsaved[userId] or 0) + amount
	end
end

local function saveAll()
	for userId in table.clone(unsaved) do
		task.spawn(save, userId)
	end
end

local function loadTopSpenders(from: OrderedDataStore): { Types.Spender }
	local entries = from:GetSortedAsync(false, Config.SpendersShown, 1):GetCurrentPage()
	local userIds: { number } = {}
	for _, entry in entries do
		table.insert(userIds, tonumber(entry.key) :: number)
	end
	if #userIds == 0 then
		return {}
	end

	local nameById: { [number]: string } = {}
	for _, info in UserService:GetUserInfosByUserIdsAsync(userIds) do
		nameById[info.Id] = info.Username
	end
	local spenders: { Types.Spender } = {}
	for index, entry in entries do
		local userId = userIds[index]
		table.insert(spenders, { userId = userId, name = nameById[userId] or "?", spent = entry.value })
	end
	return spenders
end

local function refresh()
	local openedStore = store
	if openedStore then
		local ok, result = pcall(loadTopSpenders, openedStore)
		if ok then
			topSpenders = result
		else
			warn(`Couldn't refresh the top spenders: {result}`)
		end
	end
	refreshAt = Workspace:GetServerTimeNow() + Config.SpendersRefreshSeconds
	Net.SpendersChanged:FireAllClients(topSpenders, refreshAt)
end

function SpendService.record(player: Player, amount: number)
	local stat = statOf(player)
	if stat then
		stat.Value += amount
	end
	if store then
		unsaved[player.UserId] = (unsaved[player.UserId] or 0) + amount
		task.spawn(save, player.UserId)
	end
end

function SpendService.topSpenders(): ({ Types.Spender }, number)
	return topSpenders, refreshAt
end

function SpendService.start()
	store = openStore()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	game:BindToClose(function()
		saveAll()
		while savesRunning > 0 do
			task.wait()
		end
	end)
	while true do
		saveAll()
		refresh()
		task.wait(Config.SpendersRefreshSeconds)
	end
end

return SpendService
