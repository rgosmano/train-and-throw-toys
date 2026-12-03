-- Unit tests for the pure game maths (Util + Config). Run in Edit mode:
--   python tools/studio/sync.py run tools/studio/tests.luau
local RS = game:GetService("ReplicatedStorage")
-- clone the modules so the plugin's module cache can't hand us a stale copy
local fresh = RS.Shared:Clone()
fresh.Name = "SharedTest"
fresh.Parent = game:GetService("ServerStorage")
local Config = require(fresh.Config)
local Util = require(fresh.Util)

local passed, failed, out = 0, 0, {}
local function check(name: string, cond: boolean, detail: string?)
	if cond then
		passed += 1
	else
		failed += 1
		table.insert(out, "FAIL " .. name .. (detail and (" — " .. detail) or ""))
	end
end
local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-9)
end

-- rarity chances: always sum to 1, luck only moves weight away from Common, never negative
for _, luck in { 1, 1.4, 10, 100 } do
	local ch = Util.tierChances(luck)
	local sum = 0
	for r = 1, 5 do
		sum += ch[r]
		check("tier chance >= 0 (luck " .. luck .. ")", ch[r] >= 0)
	end
	check("tier chances sum to 1 (luck " .. luck .. ")", near(sum, 1, 1e-9), tostring(sum))
end
check("more luck = rarer legendary odds better", Util.tierChances(10)[5] > Util.tierChances(1)[5])

-- every zone has exactly 4/2/2/1/1 animals by rarity, and per-animal chances sum to 1 per zone
for z = 1, #Config.Zones do
	local counts, total = { 0, 0, 0, 0, 0 }, 0
	for _, a in Config.AnimalsByZone[z] do
		counts[a.r] += 1
		total += Util.animalChance(a, 1)
	end
	check("zone " .. z .. " has 10 animals", #Config.AnimalsByZone[z] == 10)
	check("zone " .. z .. " rarity split 4/2/2/1/1", counts[1] == 4 and counts[2] == 2 and counts[3] == 2 and counts[4] == 1 and counts[5] == 1)
	check("zone " .. z .. " animal chances sum to 1", near(total, 1, 1e-9), tostring(total))
end

-- modifier lists: chances sum to 1, best-of-N distribution sums to 1 and shifts toward rarer results
for name, list in { Sizes = Config.Sizes, Decals = Config.Decals } do
	local s = 0
	for _, m in list do
		s += m.chance
	end
	check(name .. " chances sum to 1", near(s, 1, 1e-9), tostring(s))
	for _, rolls in { 1, 10, 100 } do
		local t = 0
		for i = 1, #list do
			t += Util.modChance(list, i, rolls)
		end
		check(name .. " best-of-" .. rolls .. " sums to 1", near(t, 1, 1e-9), tostring(t))
	end
	check(name .. " x100 makes the rarest likelier", Util.modChance(list, #list, 100) > Util.modChance(list, #list, 1))
end

-- odds and income
local plain = { id = "Bunny", s = 1, d = 1 }
local fancy = { id = "Bunny", s = 4, d = 7 }
local oddsPlain, modPlain = Util.catchOdds(plain, 1)
local oddsFancy, modFancy = Util.catchOdds(fancy, 1)
check("plain catch has no modifier banner", Util.bannerFor(modPlain) == nil, tostring(modPlain))
check("giant rainbow gets the top banner", Util.bannerFor(modFancy) == Config.Banners[#Config.Banners])
check("rarer catch has bigger odds", oddsFancy > oddsPlain)
check("income multiplies size x decal", near(Util.income(fancy), Util.income(plain) * Config.Sizes[4].mult * Config.Decals[7].mult, 1e-6))
check("exclusive animals are never rolled", Util.animalChance(Config.AnimalById.ThunderPup, 1) == 0)

-- throw distance: grows with power and toy, capped by toy range, meter scales it, zones map correctly
local d1 = Util.throwDistance(10, 1, 1)
local d2 = Util.throwDistance(1000, 1, 1)
check("more power throws farther", d2 > d1)
check("better toy throws farther", Util.throwDistance(1000, 3, 1) > Util.throwDistance(1000, 2, 1))
check("toy range cap holds", Util.throwDistance(1e30, 1, 1) <= Config.Toys[1].range + 1e-6)
check("bad meter throws shorter", Util.throwDistance(1000, 2, 0) < Util.throwDistance(1000, 2, 1))
check("first throw lands in zone 1", Util.zoneAt(Util.throwDistance(1, 1, 1)) == 1)
check("zone boundaries", Util.zoneAt(399.9) == 1 and Util.zoneAt(400) == 2 and Util.zoneAt(1999) == 5 and Util.zoneAt(2000) == 6 and Util.zoneAt(99999) == #Config.Zones)
check("last toy reaches the last zone", Util.zoneAt(Config.Toys[#Config.Toys].range) == #Config.Zones)
check("every zone has 10 animals", (function() local n = {} for _, a in Config.Animals do if a.z > 0 then n[a.z] = (n[a.z] or 0) + 1 end end for z = 1, #Config.Zones do if n[z] ~= 10 then return false end end return true end)())
for _, e in { 0, 0.3, 0.55, 1.1, 7.77 } do
	local ph = Util.meterPhase(e)
	check("meter phase in [0,1] at " .. e, ph >= 0 and ph <= 1, tostring(ph))
end
check("meter peaks mid-sweep", near(Util.meterPhase(Config.Throw.meterPeriod / 2), 1, 1e-9))

-- costs only go up
for i = 2, #Config.Toys do
	check("toy " .. i .. " costs more than toy " .. (i - 1), Config.Toys[i].price > Config.Toys[i - 1].price)
	check("toy " .. i .. " reaches at least as far", Config.Toys[i].range >= Config.Toys[i - 1].range)
end
check("pen slot cost grows", Config.penSlotCost(10) > Config.penSlotCost(9))

-- number formatting
check("fmt 999", Util.fmt(999) == "999", Util.fmt(999))
check("fmt 1500", Util.fmt(1500) == "1.5K", Util.fmt(1500))
check("fmt 25000", Util.fmt(25000) == "25K", Util.fmt(25000))
check("fmt 1e6", Util.fmt(1e6) == "1M", Util.fmt(1e6))
check("money", Util.money(2.5e9) == "$2.5B", Util.money(2.5e9))
check("time", Util.time(3725) == "1h 02m" and Util.time(65) == "1:05", Util.time(3725) .. " " .. Util.time(65))

-- events: playtime gifts + server goal; reveal climb odds
do
	local kinds = { cash = true, luck10 = true, train = true, cashBoost = true }
	local ok, last = true, 0
	for _, g in Config.Gifts do
		ok = ok and kinds[g.kind] == true and g.min > last and (g.kind == "luck10" or (g.secs or 0) > 0)
		last = g.min
	end
	check("gifts unlock in order with known rewards", ok)
	local t = Config.ServerGoal.targets
	local up = true
	for i = 2, #t do
		up = up and t[i] > t[i - 1]
	end
	check("server goals get harder", up and Config.ServerGoal.after > 0 and Config.ServerGoal.luck > 1)
	local w = 0
	for i = 1, 5 do
		w += Config.Rarities[i].weight
	end
	check("rarity weights sum to 100 (climb shows 1 in 100/weight)", math.abs(w - 100) < 1e-6, tostring(w))
end

-- exclusives: never below their listed income, grow with the furthest area
do
	local early = Util.income({ id = "CosmicCat", s = 1, d = 1, ez = 1 })
	local late = Util.income({ id = "CosmicCat", s = 1, d = 1, ez = #Config.Zones })
	local legendLate = Config.ZoneBaseIncome[#Config.Zones] * Config.Rarities[5].mult
	check("exclusive keeps its listed floor", early == Config.AnimalById.CosmicCat.income, tostring(early))
	check("exclusive grows with furthest area", late > early * 1000, tostring(late))
	check("Cosmic Cat matches a Legendary late", math.abs(late - legendLate) < 1, tostring(late) .. " vs " .. tostring(legendLate))
	check("old saves without ez still work", Util.income({ id = "ThunderPup", s = 1, d = 1 }) == 60000)
end

-- security: player text in RichText is escaped; gift bits fit the saved mask
check("escape strips rich text tags", Util.escape("<b>x</b> & 'y'") == "&lt;b&gt;x&lt;/b&gt; &amp; &apos;y&apos;", Util.escape("<b>x</b>"))
check("all gifts fit in a 16-bit claimed mask", #Config.Gifts <= 16)

-- admin: the allowlist is plain user ids
do
	local ok = type(Config.AdminIds) == "table" and #Config.AdminIds >= 1
	for _, id in Config.AdminIds or {} do
		ok = ok and type(id) == "number" and id > 0 and id % 1 == 0
	end
	check("admin ids are whole positive numbers", ok)
end

-- art: every animal and toy in Config has an installed Codex model
do
	local AM, TM = game.ReplicatedStorage:FindFirstChild("AnimalMeshes"), game.ReplicatedStorage:FindFirstChild("ToyMeshes")
	local missing = {}
	for _, an in Config.Animals do
		if not (AM and AM:FindFirstChild(an.id)) then
			table.insert(missing, an.id)
		end
	end
	for _, t in Config.Toys do
		if not (TM and TM:FindFirstChild(t.id)) then
			table.insert(missing, t.id)
		end
	end
	check("every animal and toy has a model", #missing == 0, table.concat(missing, ","))
end

fresh:Destroy()
table.insert(out, 1, string.format("%d passed, %d failed", passed, failed))
return table.concat(out, "\n")
