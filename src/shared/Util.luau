--!strict
-- Pure helpers shared by server and client: number formatting, odds, income.
local Config = require(script.Parent.Config)

local Util = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function Util.fmt(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFFIX do
		n /= 1000
		i += 1
	end
	local s
	if i == 1 then
		s = tostring(math.floor(n))
	elseif n >= 100 then
		s = string.format("%d", math.floor(n)) .. SUFFIX[i]
	elseif n >= 10 then
		s = string.format("%.1f", math.floor(n * 10) / 10):gsub("%.0$", "") .. SUFFIX[i]
	else
		s = string.format("%.2f", math.floor(n * 100) / 100):gsub("0+$", ""):gsub("%.$", "") .. SUFFIX[i]
	end
	return (neg and "-" or "") .. s
end

function Util.money(n: number): string
	return "$" .. Util.fmt(n)
end

function Util.time(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then
		return string.format("%dh %02dm", sec // 3600, (sec % 3600) // 60)
	end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

-- Tier probabilities for a given luck (luck multiplies every non-Common tier).
function Util.tierChances(luck: number): { number }
	local w, total = {}, 0
	for r = 1, 5 do
		local x = Config.Rarities[r].weight * (r > 1 and luck or 1)
		w[r] = x
		total += x
	end
	for r = 1, 5 do
		w[r] /= total
	end
	return w
end

function Util.animalChance(animal: any, luck: number): number
	if animal.z == 0 then
		return 0
	end
	local count = 0
	for _, a in Config.AnimalsByZone[animal.z] do
		if a.r == animal.r then
			count += 1
		end
	end
	return Util.tierChances(luck)[animal.r] / count
end

-- Chance that `rolls` independent rolls of a modifier list give exactly index i as the best (highest) one.
function Util.modChance(list: { any }, i: number, rolls: number): number
	local function cdf(k: number): number
		local s = 0
		for j = 1, k do
			s += list[j].chance
		end
		return s
	end
	rolls = math.max(1, math.floor(rolls))
	return cdf(i) ^ rolls - (i > 1 and cdf(i - 1) ^ rolls or 0)
end

-- 1-in-N odds of a whole catch (animal + both modifiers) and of just its modifiers.
function Util.catchOdds(rec: any, luck: number): (number, number)
	local a = Config.AnimalById[rec.id]
	local p = Util.modChance(Config.Sizes, rec.s, 1) * Util.modChance(Config.Decals, rec.d, 1)
	local pa = a and a.z > 0 and Util.animalChance(a, luck) or 1
	return math.floor(1 / math.max(p * pa, 1e-12) + 0.5), math.floor(1 / math.max(p, 1e-12) + 0.5)
end

function Util.income(rec: any): number
	local a = Config.AnimalById[rec.id]
	if not a then
		return 0
	end
	local base = a.income
	if a.exMult then
		-- exclusives keep their listed income as a floor and scale with the owner's furthest area (rec.ez,
		-- kept up to date by the server), so a purchase never goes stale as the game grows
		local zb = Config.ZoneBaseIncome[math.clamp(rec.ez or 1, 1, #Config.ZoneBaseIncome)]
		base = math.max(base, zb * a.exMult)
	end
	return base * Config.Sizes[rec.s].mult * Config.Decals[rec.d].mult
end

function Util.displayName(rec: any): string
	local a = Config.AnimalById[rec.id]
	local parts = {}
	local s = Config.Sizes[rec.s].name
	local d = Config.Decals[rec.d].name
	if s ~= "" then
		table.insert(parts, s)
	end
	if d ~= "" then
		table.insert(parts, d)
	end
	table.insert(parts, a and a.name or rec.id)
	return table.concat(parts, " ")
end

-- "TITANIC RUBY WOLF" with the size and mutation words in their own colours (for RichText labels).
local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
function Util.richName(rec: any, upper: boolean?): string
	local a = Config.AnimalById[rec.id]
	local parts = {}
	local sz, dc = Config.Sizes[rec.s or 1], Config.Decals[rec.d or 1]
	local function word(t: string): string
		return upper and string.upper(t) or t
	end
	if sz.name ~= "" then
		table.insert(parts, string.format('<font color="%s">%s</font>', hex(sz.color), word(sz.name)))
	end
	if dc.name ~= "" then
		table.insert(parts, string.format('<font color="%s">%s</font>', hex(dc.color), word(dc.name)))
	end
	table.insert(parts, word(a and a.name or rec.id))
	return table.concat(parts, " ")
end

function Util.bannerFor(modOdds: number): any?
	local best = nil
	for _, b in Config.Banners do
		if modOdds >= b.min then
			best = b
		end
	end
	return best
end

-- Landing distance (studs past the throw line) for power, toy and meter factor (0..1 phase).
-- Instant cash from a cash pack for this income (per second): minutes of income, at least the pack's floor.
function Util.cashPackAmount(pack: any, incomePerSec: number): number
	return math.floor(math.max(pack.floor or 0, math.max(0, incomePerSec) * pack.minutes * 60))
end

-- Escape text from players (display names) before it goes into a RichText label.
function Util.escape(text: string): string
	return (string.gsub(text, "[&<>\"']", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }))
end

function Util.throwDistance(power: number, toyIndex: number, phase: number): number
	local toy = Config.Toys[toyIndex]
	local T = Config.Throw
	local q = T.meterMin + (1 - T.meterMin) * math.clamp(phase, 0, 1)
	local raw = T.baseDist + T.powerScale * (math.max(1, power) * toy.mult) ^ T.powerExp
	return math.min(toy.range, raw) * q
end

function Util.zoneAt(dist: number): number
	return math.clamp(math.floor(dist / Config.World.zoneLength) + 1, 1, #Config.Zones)
end

-- Meter phase in [0,1] for elapsed seconds since the meter started (triangle wave).
function Util.meterPhase(elapsed: number): number
	local p = (elapsed / Config.Throw.meterPeriod) % 1
	return 1 - math.abs(1 - 2 * p)
end

function Util.gymPower(stationIndex: number, tier: number): number
	local g = Config.Gym[stationIndex]
	return g.power * Config.GymTierMult ^ (tier - 1)
end

return Util
