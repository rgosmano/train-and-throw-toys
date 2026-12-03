--!strict
-- EventService: the shared server goal ("catch N animals together -> everyone gets x2 luck for a few minutes")
-- and playtime gifts (claim a small reward after N minutes in this session).
-- Clients only read workspace / player attributes; every claim is checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local EventService = {}
local S: any

-- ------------------------------------------------------------------ server goal
local goalIndex, goalCount = 1, 0

local function target(i: number): number
	local g = Config.ServerGoal
	return g.targets[i] or (g.targets[#g.targets] + g.after * (i - #g.targets))
end

local function publishGoal()
	workspace:SetAttribute("GoalCount", goalCount)
	workspace:SetAttribute("GoalTarget", target(goalIndex))
end

function EventService.luckMult(): number
	local untilT = workspace:GetAttribute("GoalLuckUntil") :: number?
	return (untilT and untilT > workspace:GetServerTimeNow()) and Config.ServerGoal.luck or 1
end

-- Called by ThrowService once per completed catch.
function EventService.addCatch()
	goalCount += 1
	if goalCount >= target(goalIndex) then
		goalCount = 0
		goalIndex += 1
		local now = workspace:GetServerTimeNow()
		local untilT = workspace:GetAttribute("GoalLuckUntil") :: number?
		local from = (untilT and untilT > now) and untilT or now
		workspace:SetAttribute("GoalLuckUntil", from + Config.ServerGoal.seconds)
		for _, p in Players:GetPlayers() do
			S.Player.notify(p, "Server goal reached! x" .. Config.ServerGoal.luck .. " luck for everyone for " .. math.floor(Config.ServerGoal.seconds / 60) .. " minutes!", "good")
		end
	end
	publishGoal()
end

-- ------------------------------------------------------------------ playtime gifts
local claimed: { [Player]: { [number]: boolean } } = {}

local function publishClaimed(p: Player)
	local list = {}
	for i in claimed[p] or {} do
		table.insert(list, tostring(i))
	end
	p:SetAttribute("GiftsClaimed", table.concat(list, ","))
end

local function claim(p: Player, i: any)
	local PS = S.Player
	local d = PS.data(p)
	if not d or typeof(i) ~= "number" or PS.limited(p, "Gift", 0.4) then
		return
	end
	i = math.floor(i)
	local gift = Config.Gifts[i]
	local start = p:GetAttribute("SessionStart") :: number?
	if not gift or not start or not claimed[p] or claimed[p][i] then
		return
	end
	if workspace:GetServerTimeNow() - start < gift.min * 60 - 1 then
		return PS.notify(p, "That gift isn't ready yet!", "error")
	end
	claimed[p][i] = true
	d.gifts.mask = bit32.bor(d.gifts.mask, bit32.lshift(1, i - 1))
	local text
	if gift.kind == "cash" then
		local amount = math.max(PS.baseIncome(d) * PS.cashMult(p) * gift.secs, gift.floor or 100)
		PS.addCash(p, amount)
		text = "Gift: +" .. require(ReplicatedStorage.Shared.Util).money(amount)
	elseif gift.kind == "luck10" then
		d.luck.x10 = math.min(999, d.luck.x10 + 1)
		text = "Gift: a free x10 Lucky Throw!"
	elseif gift.kind == "train" or gift.kind == "cashBoost" then
		local key = gift.kind == "train" and "train" or "cash"
		d.boosts[key] = math.min(Config.MaxBoostSeconds, d.boosts[key] + gift.secs)
		text = "Gift: x2 " .. (key == "train" and "training" or "money") .. " for " .. math.floor(gift.secs / 60) .. " min!"
	end
	publishClaimed(p)
	PS.pushState(p)
	PS.pushStats(p)
	PS.notify(p, text, "good")
end

-- Called by PlayerService once the save is loaded. A rejoin within RESUME seconds continues the same gift session
-- (same timer, same claimed gifts), so leaving and rejoining can't farm the early gifts.
local RESUME = 15 * 60
function EventService.join(p: Player, d: any)
	local now = os.time()
	local g = d.gifts
	if not (g.start > 0 and d.lastSeen > 0 and now - d.lastSeen < RESUME and now - g.start < 6 * 3600) then
		g.start, g.mask = now, 0
	end
	claimed[p] = {}
	for i in Config.Gifts do
		if bit32.btest(g.mask, bit32.lshift(1, i - 1)) then
			claimed[p][i] = true
		end
	end
	p:SetAttribute("SessionStart", workspace:GetServerTimeNow() - math.max(0, now - g.start))
	publishClaimed(p)
end

function EventService.init(services: any)
	S = services
end

function EventService.start()
	publishGoal()
	workspace:SetAttribute("GoalLuckUntil", 0)
	Players.PlayerRemoving:Connect(function(p)
		claimed[p] = nil
	end)
	S.Remotes.Gift.OnServerEvent:Connect(claim)
end

return EventService
