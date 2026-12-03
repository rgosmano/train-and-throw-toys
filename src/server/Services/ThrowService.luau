--!strict
-- ThrowService: the core verb. The server times the power meter, decides distance, zone, animal and
-- modifiers; the client only plays the show. Every remote is type-checked and rate-limited.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local ThrowService = {}
local S: any
local rng = Random.new()
-- recent throws for "throw races": two players throwing within RACE_WINDOW seconds get a head-to-head result
local RACE_WINDOW = 4
local recent: { { p: Player, t: number, dist: number } } = {}

local function pick(list: { any }, rolls: number): number
	local best = 1
	for _ = 1, math.max(1, rolls) do
		local x, acc = rng:NextNumber(), 0
		local got = #list
		for i, m in list do
			acc += m.chance
			if x <= acc then
				got = i
				break
			end
		end
		best = math.max(best, got)
	end
	return best
end

local function rollAnimal(zone: number, luck: number): any
	local chances = Util.tierChances(luck)
	local x, acc, tier = rng:NextNumber(), 0, 1
	for r = 1, 5 do
		acc += chances[r]
		if x <= acc then
			tier = r
			break
		end
	end
	local pool = {}
	for _, a in Config.AnimalsByZone[zone] do
		if a.r == tier then
			table.insert(pool, a)
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

local function nearPad(p: Player): boolean
	local char = p.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return false
	end
	local pad = Config.World.throwPad
	local d = Vector3.new(hrp.Position.X - pad.X, 0, hrp.Position.Z - pad.Z).Magnitude
	return d <= Config.World.throwPadRadius + 4
end

function ThrowService.init(services)
	S = services
end

local function begin(p: Player)
	local PS = S.Player
	local d, st = PS.data(p), PS.st(p)
	if not d or not st or PS.limited(p, "ThrowBegin", 0.3) then
		return
	end
	local now = os.clock()
	if st.throwing and now - st.throwing < Config.Throw.resolveTimeout then
		return
	end
	if st.gym then
		return PS.notify(p, "Finish your workout first!", "error")
	end
	if now - (st.lastThrow or 0) < Config.Throw.cooldown then
		return
	end
	if not nearPad(p) then
		return PS.notify(p, "Stand on the throw pad to throw!", "error")
	end
	if #d.animals >= Config.MaxInventory then
		return PS.notify(p, "Your animal box is full! Sell some at the Sell Shack.", "error")
	end
	st.meterT0 = workspace:GetServerTimeNow()
	S.Remotes.ThrowBegin:FireClient(p, st.meterT0)
end

local function release(p: Player, phase: any)
	local PS = S.Player
	local d, st = PS.data(p), PS.st(p)
	if not d or not st or not st.meterT0 or typeof(phase) ~= "number" or phase ~= phase then
		return
	end
	local elapsed = workspace:GetServerTimeNow() - st.meterT0
	st.meterT0 = nil
	if elapsed < 0.1 or elapsed > 20 or not nearPad(p) then
		return
	end
	-- Trust the client's meter only if it agrees with the server clock (allowing for ping).
	local ping = math.clamp(p:GetNetworkPing(), 0, 0.5)
	local serverPhase = Util.meterPhase(math.max(0, elapsed - ping))
	phase = math.clamp(phase, 0, 1)
	if math.abs(phase - serverPhase) > 0.22 then
		phase = serverPhase
	end
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("DebugPerfect") then
		phase = 1 -- Studio-only screenshot hook
	end
	if S.Admin and S.Admin.perfect[p] and S.Admin.isAdmin(p) then
		phase = 1 -- admin panel testing switch (server-checked)
	end
	local perfect = phase >= 1 - Config.Throw.perfectWindow
	if perfect then
		phase = 1
	end
	local dist = Util.throwDistance(d.power, d.toy, phase)
	local zone = Util.zoneAt(dist)
	local depth = (dist - (zone - 1) * Config.World.zoneLength) / Config.World.zoneLength
	local toy = Config.Toys[d.toy]
	local charge = 1
	if d.luck.x100 > 0 then
		d.luck.x100 -= 1
		charge = 100
	elseif d.luck.x10 > 0 then
		d.luck.x10 -= 1
		charge = 10
	end
	local luck = toy.luck * (1 + Config.Throw.zoneLuckDepth * math.clamp(depth, 0, 1)) * charge
	if zone == S.Player.zoneOfDay() then
		luck *= Config.Daily.zoneLuck
	end
	luck *= S.Event.luckMult() -- server goal reward: everyone in the server shares it
	local animal = rollAnimal(zone, luck)
	local rec = {
		u = "a" .. d.nextUid,
		id = animal.id,
		s = pick(Config.Sizes, charge),
		d = pick(Config.Decals, charge),
		lk = false,
		eq = false,
	}
	d.nextUid += 1
	local forced = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("DebugSize") :: number?
	if forced and Config.Sizes[forced] then
		rec.s = forced
	end
	local isNew = not d.index[animal.id]
	local newZone = zone > d.stats.maxZone and zone > 1 -- first toy ever to land in this area
	local variantKey = rec.id .. ":" .. rec.s .. ":" .. rec.d
	local seenVariant = d.variants[variantKey] == true
	d.variants[variantKey] = true
	S.Animal.add(p, rec)
	local odds, modOdds = Util.catchOdds(rec, luck)
	local banner = 0
	for i, b in Config.Banners do
		if modOdds >= b.min then
			banner = i
		end
	end
	if d.firstThrow then
		S.Analytics.onboarding(p, 2, "FirstThrow")
	end
	if zone > d.stats.maxZone then
		d.stats.maxZone = zone
		for _, r in d.animals do
			if r.ez then
				r.ez = zone -- exclusives grow with the furthest area reached
			end
		end
		S.Analytics.custom(p, "ZoneReached", zone)
		if zone == 2 then
			S.Analytics.onboarding(p, 5, "ReachedZone2")
		end
	end
	if banner >= 1 then
		S.Analytics.custom(p, "RareCatch", odds, { Tier = Config.Banners[banner].text, Animal = rec.id })
	end
	d.firstThrow = false
	d.stats.throws += 1
	d.stats.caught += 1
	d.stats.bestOdds = math.max(d.stats.bestOdds, odds)
	st.throwing = os.clock()
	st.lastThrow = os.clock()
	local landX = rng:NextNumber(-12, 12)
	local result = {
		dist = dist,
		zone = zone,
		landX = landX,
		phase = phase,
		perfect = perfect,
		rec = { u = rec.u, id = rec.id, s = rec.s, d = rec.d },
		isNew = isNew,
		newZone = newZone,
		seenVariant = seenVariant,
		odds = odds,
		modOdds = modOdds,
		banner = banner,
		income = Util.income(rec),
		charge = charge,
		toy = d.toy,
		trail = d.trail,
	}
	local char = p.Character
	if char then
		char:SetAttribute("ThrowT0", workspace:GetServerTimeNow())
	end
	S.Remotes.ThrowResult:FireClient(p, result)
	st.lastRec = result.rec
	for _, other in game:GetService("Players"):GetPlayers() do
		if other ~= p then
			S.Remotes.ThrowFx:FireClient(other, p.UserId, dist, landX, d.toy, d.trail)
		end
	end
	S.Event.addCatch()
	-- throw race: the closest other throw within the window
	local now = os.clock()
	for i = #recent, 1, -1 do
		if now - recent[i].t > RACE_WINDOW or not recent[i].p.Parent then
			table.remove(recent, i)
		end
	end
	for _, r in recent do
		if r.p ~= p then
			S.Remotes.Race:FireClient(p, r.p.DisplayName, dist, r.dist)
			S.Remotes.Race:FireClient(r.p, p.DisplayName, r.dist, dist)
			break
		end
	end
	table.insert(recent, { p = p, t = now, dist = dist })
	-- lucky catch shout-out: everyone else sees the name, the odds, and the animal glowing where it landed
	if banner >= 2 then
		for _, other in game:GetService("Players"):GetPlayers() do
			if other ~= p then
				S.Remotes.Announce:FireClient(other, p.DisplayName, result.rec, odds, banner, Vector3.new(landX, 0, Config.World.throwLineZ + dist))
			end
		end
	end
	PS.pushState(p)
	PS.pushStats(p)
end

local function done(p: Player)
	local PS = S.Player
	local st = PS.st(p)
	if not st or not st.throwing or PS.limited(p, "ThrowDone", 0.5) then
		return
	end
	st.throwing = nil
	-- friends see the new animal pop out beside you and trot to your pen (only the 3 public fields, never data)
	local rec = st.lastRec
	st.lastRec = nil
	if rec then
		for _, other in game:GetService("Players"):GetPlayers() do
			if other ~= p then
				S.Remotes.Caught:FireClient(other, p.UserId, rec)
			end
		end
	end
	S.Shop.maybePopup(p)
end

function ThrowService.start()
	S.Remotes.ThrowBegin.OnServerEvent:Connect(begin)
	S.Remotes.ThrowRelease.OnServerEvent:Connect(release)
	S.Remotes.ThrowDone.OnServerEvent:Connect(done)
end

return ThrowService
