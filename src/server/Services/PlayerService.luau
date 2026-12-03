--!strict
-- PlayerService: join/leave, plots, income tick, boosts, passes cache, state sync and rate limits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PolicyService = game:GetService("PolicyService")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local PlayerService = {}
local S: any
-- per-player session state (not saved)
PlayerService.session = {} :: { [Player]: any }

local function remotes()
	return S.Remotes
end

function PlayerService.data(p: Player): any?
	return S.Data.get(p)
end

function PlayerService.st(p: Player): any?
	return PlayerService.session[p]
end

-- true if `name` was called less than `gap` seconds ago (and records this call otherwise)
function PlayerService.limited(p: Player, name: string, gap: number): boolean
	local st = PlayerService.session[p]
	if not st then
		return true
	end
	local now = os.clock()
	if now - (st.rl[name] or 0) < gap then
		return true
	end
	st.rl[name] = now
	return false
end

function PlayerService.notify(p: Player, text: string, kind: string?)
	remotes().Notify:FireClient(p, text, kind or "info")
end

function PlayerService.hasPass(p: Player, key: string): boolean
	local st = PlayerService.session[p]
	return st ~= nil and st.passes[key] == true
end

-- Friends in the same server: +10 % cash each, up to +30 %. IsFriendsWith is cached per pair.
local friendCache: { [string]: boolean } = {}
local function areFriends(a: Player, b: Player): boolean
	local k = a.UserId < b.UserId and (a.UserId .. ":" .. b.UserId) or (b.UserId .. ":" .. a.UserId)
	if friendCache[k] == nil then
		local ok, res = pcall(a.IsFriendsWith, a, b.UserId)
		friendCache[k] = ok and res == true
	end
	return friendCache[k]
end
function PlayerService.refreshFriends()
	for p, st in PlayerService.session do
		local n = 0
		for o in PlayerService.session do
			if o ~= p and o.Parent and areFriends(p, o) then
				n += 1
			end
		end
		st.friends = math.min(3, n)
	end
end

function PlayerService.cashMult(p: Player): number
	local d = PlayerService.data(p)
	local st = PlayerService.session[p]
	local m = 1 + 0.1 * ((st and st.friends) or 0)
	if PlayerService.hasPass(p, "Cash2x") then
		m *= 2
	end
	if d and d.boosts.cash > 0 then
		m *= 2
	end
	return m
end

function PlayerService.trainMult(p: Player): number
	local d = PlayerService.data(p)
	local m = 1
	if PlayerService.hasPass(p, "Train2x") then
		m *= 2
	end
	if d and d.boosts.train > 0 then
		m *= 2
	end
	return m
end

function PlayerService.baseIncome(d: any): number
	local sum = 0
	for _, r in d.animals do
		if r.eq then
			sum += Util.income(r)
		end
	end
	return sum
end

function PlayerService.addCash(p: Player, amount: number)
	local d = PlayerService.data(p)
	if not d or amount ~= amount then
		return
	end
	d.cash = math.max(0, d.cash + amount)
	if amount > 0 then
		d.earned += amount
	end
	PlayerService.pushStats(p)
end

function PlayerService.spend(p: Player, amount: number): boolean
	local d = PlayerService.data(p)
	if not d or amount < 0 or d.cash < amount then
		if d then
			PlayerService.notify(p, "Not enough cash!", "error")
			if amount > d.cash and S.Shop then
				S.Shop.cashOffer(p, amount - d.cash)
			end
		end
		return false
	end
	d.cash -= amount
	PlayerService.pushStats(p)
	return true
end

-- Trimmed snapshot for the client: only what the UI needs.
function PlayerService.snapshot(p: Player): any
	local d = PlayerService.data(p)
	local st = PlayerService.session[p]
	if not d or not st then
		return nil
	end
	local animals = table.create(#d.animals)
	for _, r in d.animals do
		table.insert(animals, { u = r.u, id = r.id, s = r.s, d = r.d, lk = r.lk, eq = r.eq })
	end
	return {
		cash = d.cash,
		power = d.power,
		toys = d.toys,
		toy = d.toy,
		animals = animals,
		pen = d.pen,
		gym = d.gym,
		index = d.index,
		trails = d.trails,
		trail = d.trail,
		boosts = d.boosts,
		luck = d.luck,
		passes = st.passes,
		noRandom = st.noRandom,
		plot = st.plot and st.plot.Name or nil,
		firstThrow = d.firstThrow,
		settings = d.settings,
		reps = d.stats.reps,
		throws = d.stats.throws,
		income = PlayerService.baseIncome(d) * PlayerService.cashMult(p),
	}
end

function PlayerService.pushState(p: Player)
	local st = PlayerService.session[p]
	if not st or st.statePending then
		return
	end
	st.statePending = true
	task.defer(function()
		st.statePending = false
		local snap = PlayerService.snapshot(p)
		if snap and p.Parent then
			remotes().State:FireClient(p, snap)
		end
	end)
	PlayerService.updateSign(p)
end

function PlayerService.pushStats(p: Player)
	local d = PlayerService.data(p)
	if not d then
		return
	end
	remotes().Stats:FireClient(p, {
		cash = d.cash,
		power = d.power,
		income = PlayerService.baseIncome(d) * PlayerService.cashMult(p),
		boosts = d.boosts,
		luck = d.luck,
		friends = (PlayerService.session[p] and PlayerService.session[p].friends) or 0,
	})
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		(ls:FindFirstChild("Cash") :: StringValue).Value = Util.money(d.cash);
		(ls:FindFirstChild("Power") :: StringValue).Value = Util.fmt(d.power)
	end
end

-- Visible transformation: the avatar gets broader as Throw Power grows (log scale, capped).
function PlayerService.applyMuscle(p: Player)
	local d = PlayerService.data(p)
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if not d or not hum then
		return
	end
	local k = 1 + math.clamp(math.log10(math.max(1, d.power)) / 9, 0, 0.55)
	for _, n in { "BodyWidthScale", "BodyDepthScale" } do
		local v = hum:FindFirstChild(n) :: NumberValue?
		if v and math.abs(v.Value - k) > 0.01 then
			v.Value = k
		end
	end
end

-- ------------------------------------------------------------------ daily
local function today(): number
	return os.time() // 86400
end
function PlayerService.zoneOfDay(): number
	return today() % #Config.Zones + 1
end
-- One free Lucky Throw on the first visit of each UTC day. No streaks, no countdowns.
function PlayerService.dailyCheck(p: Player)
	local d = PlayerService.data(p)
	if not d or d.daily.day == today() then
		return
	end
	d.daily.day = today()
	d.luck.x10 += 1
	PlayerService.pushState(p)
	PlayerService.pushStats(p)
	task.delay(6, function()
		if p.Parent then
			PlayerService.notify(p, "Daily gift: a free Lucky Throw! A new one arrives tomorrow.", "good")
		end
	end)
end

-- ------------------------------------------------------------------ plots
local function plotsFolder(): Folder
	return workspace:WaitForChild("Plots") :: Folder
end

function PlayerService.updateSign(p: Player)
	local st = PlayerService.session[p]
	local d = PlayerService.data(p)
	if not st or not st.plot or not d then
		return
	end
	local inc = PlayerService.baseIncome(d) * PlayerService.cashMult(p)
	st.plot:SetAttribute("OwnerName", p.DisplayName)
	st.plot:SetAttribute("Income", inc)
	st.plot:SetAttribute("Slots", d.pen)
end

local function claimPlot(p: Player): Model?
	for _, plot in plotsFolder():GetChildren() do
		if plot:IsA("Model") and (plot:GetAttribute("Owner") or 0) == 0 then
			plot:SetAttribute("Owner", p.UserId)
			return plot
		end
	end
	return nil
end

-- ------------------------------------------------------------------ lifecycle
local function onJoin(p: Player)
	local st = { rl = {}, passes = {}, noRandom = false, plot = nil, joined = os.clock(), lastPopup = os.clock() - Config.Popup.cooldown + Config.Popup.firstDelay }
	PlayerService.session[p] = st
	local d = S.Data.load(p)
	if not d then
		PlayerService.session[p] = nil
		return
	end
	-- passes (cached for the session; purchases update it live)
	for key, pass in Config.Passes do
		if pass.id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, p.UserId, pass.id)
			st.passes[key] = ok and owns == true
		end
	end
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, p)
	st.noRandom = ok and type(info) == "table" and info.ArePaidRandomItemsRestricted == true
	-- leaderstats
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local power = Instance.new("StringValue")
	power.Name = "Power"
	power.Parent = ls
	ls.Parent = p
	st.plot = claimPlot(p)
	-- offline earnings
	if d.lastSeen > 0 then
		local away = math.min(os.time() - d.lastSeen, Config.OfflineCapSeconds)
		local earned = math.floor(PlayerService.baseIncome(d) * away * Config.OfflineRate)
		if away > 60 and earned > 0 then
			d.cash += earned
			d.earned += earned
			S.Analytics.source(p, earned, d.cash, Enum.AnalyticsEconomyTransactionType.TimedReward.Name, "OfflineEarnings")
			task.delay(4, function()
				if p.Parent then
					PlayerService.notify(p, "Your animals earned " .. Util.money(earned) .. " while you were away!", "offline")
				end
			end)
		end
	end
	S.Event.join(p, d) -- before lastSeen is refreshed by the next save
	p:SetAttribute("Loaded", true)
	task.spawn(PlayerService.refreshFriends)
	PlayerService.dailyCheck(p)
	S.Analytics.onboarding(p, 1, "Joined")
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid", 5)
		task.wait(0.5)
		PlayerService.applyMuscle(p)
	end)
	if p.Character then
		task.defer(PlayerService.applyMuscle, p)
	end
	S.Animal.refreshPen(p)
	PlayerService.pushState(p)
	PlayerService.pushStats(p)
end

local function onLeave(p: Player)
	local st = PlayerService.session[p]
	if st and st.plot then
		st.plot:SetAttribute("Owner", 0)
		st.plot:SetAttribute("OwnerName", "")
		st.plot:SetAttribute("Income", 0)
		S.Animal.clearPen(st.plot)
	end
	S.Data.release(p)
	PlayerService.session[p] = nil
	task.spawn(PlayerService.refreshFriends)
end

function PlayerService.init(services)
	S = services
end

function PlayerService.start()
	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	game:BindToClose(function()
		local n = 0
		for _, p in Players:GetPlayers() do
			n += 1
			task.spawn(function()
				S.Data.release(p)
				n -= 1
			end)
		end
		local t = os.clock()
		while n > 0 and os.clock() - t < 25 do
			task.wait(0.2)
		end
	end)
	-- player settings (volume, reduced motion): type-checked and clamped
	S.Remotes.Settings.OnServerEvent:Connect(function(p, t)
		local d = PlayerService.data(p)
		if not d or typeof(t) ~= "table" or PlayerService.limited(p, "Settings", 0.5) then
			return
		end
		if typeof(t.sfx) == "number" and t.sfx == t.sfx then
			d.settings.sfx = math.clamp(t.sfx, 0, 1)
		end
		if typeof(t.music) == "number" and t.music == t.music then
			d.settings.music = math.clamp(t.music, 0, 1)
		end
		if typeof(t.calm) == "boolean" then
			d.settings.calm = t.calm
		end
	end)
	-- income + boost tick
	task.spawn(function()
		while true do
			task.wait(1)
			for p, st in PlayerService.session do
				local d = PlayerService.data(p)
				if d then
					local inc = PlayerService.baseIncome(d) * PlayerService.cashMult(p)
					if inc > 0 then
						d.cash += inc
						d.earned += inc
					end
					local changed = false
					for k, v in d.boosts do
						if v > 0 then
							d.boosts[k] = math.max(0, v - 1)
							changed = changed or d.boosts[k] == 0
						end
					end
					PlayerService.pushStats(p)
					PlayerService.updateSign(p)
					if changed then
						PlayerService.pushState(p)
					end
				end
			end
		end
	end)
	-- new day: rotate the Zone of the Day and hand out daily gifts to anyone online
	workspace:SetAttribute("ZoneOfDay", PlayerService.zoneOfDay())
	task.spawn(function()
		while true do
			task.wait(60)
			workspace:SetAttribute("ZoneOfDay", PlayerService.zoneOfDay())
			for p in PlayerService.session do
				PlayerService.dailyCheck(p)
			end
		end
	end)
	-- autosave
	task.spawn(function()
		while true do
			task.wait(120)
			for p in PlayerService.session do
				task.spawn(S.Data.save, p)
			end
		end
	end)
end

return PlayerService
