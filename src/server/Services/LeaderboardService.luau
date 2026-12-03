--!strict
-- LeaderboardService: three in-world boards (Most Money earned, Strongest, Luckiest Catch).
-- Global top 10 from OrderedDataStores; when those are unavailable (Studio without API access)
-- the boards show the players in this server instead, so they still work in testing.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(ReplicatedStorage.Shared.Util)

local LeaderboardService = {}
local S: any

local BOARDS = {
	{ key = "Earned", title = "MOST MONEY", field = function(d) return d.earned end, fmt = Util.money },
	{ key = "Power", title = "STRONGEST", field = function(d) return d.power end, fmt = Util.fmt },
	{ key = "Luck", title = "LUCKIEST CATCH", field = function(d) return d.stats.bestOdds end, fmt = function(n) return "1 in " .. Util.fmt(n) end },
}
local stores: { [string]: OrderedDataStore } = {}
local globalOk = true
local names: { [number]: string } = {}

-- Ordered stores hold integers; store log-compressed values so huge numbers (1e30) still fit and sort.
local function encode(n: number): number
	return math.floor(math.log10(math.max(1, n)) * 1e6)
end
local function decode(v: number): number
	return 10 ^ (v / 1e6)
end

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = ok and n or ("Player " .. userId)
	return names[userId]
end

local function render(boardKey: string, rows: { { name: string, value: string } })
	local folder = workspace:FindFirstChild("Leaderboards")
	local board = folder and folder:FindFirstChild(boardKey)
	local gui = board and board:FindFirstChild("Board", true)
	if not gui then
		return
	end
	for i = 1, 10 do
		local row = gui:FindFirstChild("Row" .. i, true) :: TextLabel?
		if row then
			local r = rows[i]
			row.Text = r and string.format("%d. %s  —  %s", i, r.name, r.value) or ""
		end
	end
	local note = gui:FindFirstChild("Note", true) :: TextLabel?
	if note then
		note.Text = globalOk and "Top 10 of all players" or "Players in this server"
	end
end

local function writeScores()
	for _, p in Players:GetPlayers() do
		local d = S.Data.get(p)
		if d and globalOk then
			for _, b in BOARDS do
				local store = stores[b.key]
				if store then
					local ok = pcall(store.SetAsync, store, tostring(p.UserId), encode(b.field(d)))
					if not ok then
						globalOk = false
					end
				end
			end
		end
	end
end

local function refresh()
	for _, b in BOARDS do
		local rows = {}
		local store = stores[b.key]
		if globalOk and store then
			local ok, pages = pcall(store.GetSortedAsync, store, false, 10)
			if ok and pages then
				for _, e in pages:GetCurrentPage() do
					table.insert(rows, { name = nameOf(tonumber(e.key) or 0), value = b.fmt(decode(e.value)) })
				end
			else
				globalOk = false
			end
		end
		if not globalOk then
			local list = {}
			for _, p in Players:GetPlayers() do
				local d = S.Data.get(p)
				if d then
					table.insert(list, { name = p.DisplayName, n = b.field(d) })
				end
			end
			table.sort(list, function(x, y)
				return x.n > y.n
			end)
			rows = {}
			for i = 1, math.min(10, #list) do
				rows[i] = { name = list[i].name, value = b.fmt(list[i].n) }
			end
		end
		render(b.key, rows)
	end
end

function LeaderboardService.init(services)
	S = services
	for _, b in BOARDS do
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "TTTA_LB_" .. b.key)
		if ok then
			stores[b.key] = store
		else
			globalOk = false
		end
	end
end

function LeaderboardService.start()
	task.spawn(function()
		task.wait(8)
		while true do
			writeScores()
			refresh()
			task.wait(globalOk and 120 or 15)
		end
	end)
end

return LeaderboardService
