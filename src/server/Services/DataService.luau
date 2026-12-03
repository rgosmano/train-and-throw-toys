--!strict
-- DataService: session-locked saves on plain DataStores (pattern from Steal a Peptide).
-- * load() claims {job, t}. A fresh lock held by another server -> wait and retry, take over after ~60 s.
-- * Saves only happen while this server owns the lock, so rejoining can't duplicate animals or cash.
-- * No DataStore access (Studio without API access) -> fresh in-memory data, never saved.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}
local store: DataStore? = nil
local profiles: { [Player]: { data: any, noSave: boolean, released: boolean } } = {}
local LOCK_STALE = 90

local function default()
	return {
		v = 2,
		cash = Config.StartCash,
		earned = 0,
		power = 1,
		toys = { true },
		toy = 1,
		animals = {},
		nextUid = 1,
		pen = Config.Pen.startSlots,
		gym = { BenchPress = 1, Curls = 0, DipBars = 0, ShoulderPress = 0 },
		index = {},
		trails = {},
		trail = 0,
		boosts = { cash = 0, train = 0 },
		luck = { x10 = 0, x100 = 0 },
		lastSeen = 0,
		receipts = {},
		firstThrow = true,
		stats = { throws = 0, reps = 0, caught = 0, bestOdds = 0, maxZone = 0 },
		settings = { sfx = 1, music = 0.6, calm = false },
		daily = { day = 0 },
		gifts = { start = 0, mask = 0 }, -- playtime gifts: session start (unix) + claimed bits, kept across quick rejoins
		variants = {}, -- "Id:size:decal" -> true for every exact variant ever caught (enables tap-to-skip)
	}
end

local function num(x: any, lo: number, hi: number, def: number): number
	local n = tonumber(x)
	if not n or n ~= n then
		return def
	end
	return math.clamp(n, lo, hi)
end

-- Defensive cleanup of anything loaded from the store.
local function reconcile(d: any)
	local def = default()
	if type(d) ~= "table" then
		return def
	end
	for k, v in def do
		if type(d[k]) ~= type(v) then
			d[k] = v
		end
	end
	d.cash = num(d.cash, 0, 1e30, 0)
	d.earned = num(d.earned, 0, 1e30, 0)
	d.power = num(d.power, 1, 1e30, 1)
	d.pen = math.floor(num(d.pen, Config.Pen.startSlots, Config.Pen.maxSlots, Config.Pen.startSlots))
	local toys = { true }
	for i = 2, #Config.Toys do
		toys[i] = d.toys[i] == true
	end
	d.toys = toys
	d.toy = math.floor(num(d.toy, 1, #Config.Toys, 1))
	if not d.toys[d.toy] then
		d.toy = 1
	end
	for _, g in Config.Gym do
		d.gym[g.id] = math.floor(num(d.gym[g.id], 0, #Config.GymTiers, g.unlock == 0 and 1 or 0))
	end
	d.gym.BenchPress = math.max(1, d.gym.BenchPress)
	-- v1 -> v2: the 5-step size list became a 10-step chain. Old Huge/Giant/Colossal map to the nearest new step.
	local SIZE_V1_TO_V2 = { [1] = 1, [2] = 2, [3] = 4, [4] = 5, [5] = 7 }
	local migrateSizes = (tonumber(d.v) or 1) < 2
	d.v = 2
	local clean, seen, eqCount = {}, {}, 0
	for _, r in d.animals do
		if type(r) == "table" and Config.AnimalById[r.id] and type(r.u) == "string" and not seen[r.u] and #clean < Config.MaxInventory then
			seen[r.u] = true
			local rec = {
				u = r.u,
				id = r.id,
				s = math.floor(num(migrateSizes and (SIZE_V1_TO_V2[tonumber(r.s) or 1] or 1) or r.s, 1, #Config.Sizes, 1)),
				d = math.floor(num(r.d, 1, #Config.Decals, 1)),
				lk = r.lk == true,
				eq = r.eq == true and eqCount < d.pen,
			}
			if Config.AnimalById[r.id].exMult then
				-- exclusives scale with the furthest area reached (never more than the saved maxZone)
				rec.ez = math.floor(num(r.ez, 1, #Config.Zones, 1))
			end
			if rec.eq then
				eqCount += 1
			end
			table.insert(clean, rec)
		end
	end
	d.animals = clean
	d.nextUid = math.floor(num(d.nextUid, 1, 1e12, 1))
	local idx = {}
	for k, v in d.index do
		if type(k) == "string" and Config.AnimalById[k] and v == true then
			idx[k] = true
		end
	end
	d.index = idx
	local trails = {}
	for i = 1, #Config.Zones do
		trails[i] = d.trails[i] == true
	end
	d.trails = trails
	d.trail = math.floor(num(d.trail, 0, #Config.Zones, 0))
	if d.trail > 0 and not trails[d.trail] then
		d.trail = 0
	end
	d.boosts = { cash = num(d.boosts.cash, 0, Config.MaxBoostSeconds, 0), train = num(d.boosts.train, 0, Config.MaxBoostSeconds, 0) }
	d.luck = { x10 = math.floor(num(d.luck.x10, 0, 999, 0)), x100 = math.floor(num(d.luck.x100, 0, 999, 0)) }
	local rc = {}
	local n = 0
	for k, v in d.receipts do
		if type(k) == "string" and n < 50 then
			rc[k] = v
			n += 1
		end
	end
	d.receipts = rc
	d.daily = { day = math.floor(num(d.daily.day, 0, 1e9, 0)) }
	d.gifts = { start = math.floor(num(d.gifts.start, 0, 4e9, 0)), mask = math.floor(num(d.gifts.mask, 0, 65535, 0)) }
	local vars, vn = {}, 0
	for k, v in d.variants do
		if type(k) == "string" and #k <= 40 and v == true and vn < 5000 then
			vars[k] = true
			vn += 1
		end
	end
	-- older saves: everything currently owned counts as seen
	-- exclusives always match the furthest area reached (stats are sanitized later, so read defensively)
	local best = math.max(1, math.floor(num(type(d.stats) == "table" and d.stats.maxZone or 0, 0, #Config.Zones, 0)))
	for _, r in d.animals do
		if r.ez then
			r.ez = best
		end
	end
	for _, r in d.animals do
		vars[r.id .. ":" .. r.s .. ":" .. r.d] = true
	end
	d.variants = vars
	d.settings = {
		sfx = num(d.settings.sfx, 0, 1, 1),
		music = num(d.settings.music, 0, 1, 0.6),
		calm = d.settings.calm == true,
	}
	for k, v in def.stats do
		d.stats[k] = num(d.stats[k], 0, 1e30, v)
	end
	return d
end

local function key(p: Player): string
	return "u_" .. p.UserId
end

function DataService.init()
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(Config.SaveKey)
	end)
	if ok then
		store = res
	else
		warn("[DataService] no DataStore access, playing without saves:", res)
	end
end

function DataService.load(player: Player): any?
	local prof = { data = default(), noSave = true, released = false }
	if store then
		local job = game.JobId
		local loaded, gotLock = nil, false
		for attempt = 1, 8 do
			local ok, err = pcall(function()
				(store :: DataStore):UpdateAsync(key(player), function(old)
					old = old or {}
					local lock = old.lock
					if type(lock) == "table" and lock.job ~= job and os.time() - (tonumber(lock.t) or 0) < LOCK_STALE and attempt < 8 then
						gotLock = false
						return nil
					end
					gotLock = true
					loaded = old.data
					old.lock = { job = job, t = os.time() }
					return old
				end)
			end)
			if not ok then
				warn("[DataService] load failed:", err)
				break
			end
			if gotLock then
				prof.data = reconcile(loaded)
				prof.noSave = false
				break
			end
			if not player.Parent then
				return nil
			end
			task.wait(6)
		end
	end
	if not player.Parent then
		return nil
	end
	profiles[player] = prof
	return prof.data
end

function DataService.get(player: Player): any?
	local p = profiles[player]
	return p and p.data
end

function DataService.save(player: Player, release: boolean?)
	local prof = profiles[player]
	if not prof or prof.noSave or prof.released or not store then
		return
	end
	prof.data.lastSeen = os.time()
	local job = game.JobId
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(key(player), function(old)
			old = old or {}
			if type(old.lock) == "table" and old.lock.job ~= job then
				return nil -- another server owns this profile now; never clobber it
			end
			old.data = prof.data
			old.lock = if release then nil else { job = job, t = os.time() }
			return old
		end)
	end)
	if not ok then
		warn("[DataService] save failed:", err)
	end
	if release then
		prof.released = true
	end
end

function DataService.release(player: Player)
	DataService.save(player, true)
	profiles[player] = nil
end

function DataService.all(): { Player }
	local list = {}
	for p in profiles do
		table.insert(list, p)
	end
	return list
end

return DataService
