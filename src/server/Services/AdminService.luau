--!strict
-- AdminService: owner/admin tools for running the game with friends (give cash, power, toys, luck, animals, set the
-- furthest area, start a server luck boost, PERFECT throws for testing).
-- Security: the server alone decides who is an admin (Config.AdminIds, the game's owner, or anyone in a Studio test).
-- Every command re-checks that, is rate-limited, validates and clamps every argument, and is logged to the server output.
-- The client only gets an IsAdmin attribute so it knows whether to show the panel; hiding the panel is not the protection.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local AdminService = {}
local S: any
AdminService.perfect = {} :: { [Player]: boolean }

function AdminService.isAdmin(p: Player): boolean
	if RunService:IsStudio() then
		return true -- Studio playtests: the developer is the only player
	end
	for _, id in Config.AdminIds or {} do
		if p.UserId == id then
			return true
		end
	end
	return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId
end

local function num(x: any, lo: number, hi: number): number?
	if typeof(x) ~= "number" or x ~= x then
		return nil
	end
	return math.clamp(x, lo, hi)
end

-- "me", "all", or the UserId of a player in this server
local function targets(admin: Player, who: any): { Player }
	if who == "all" then
		return Players:GetPlayers()
	end
	if typeof(who) == "number" then
		local p = Players:GetPlayerByUserId(who)
		return p and { p } or {}
	end
	return { admin }
end

local function refresh(p: Player)
	S.Player.pushState(p)
	S.Player.pushStats(p)
end

-- Each command returns the text shown to the target(s); nil means "bad arguments" (nothing changed).
local COMMANDS: { [string]: (admin: Player, p: Player, d: any, a: { [string]: any }) -> string? } = {
	cash = function(_, p, _, a)
		local n = num(a.amount, 0, 1e30)
		if not n then
			return nil
		end
		S.Player.addCash(p, n)
		return "+" .. Util.money(n)
	end,
	power = function(_, _, d, a)
		local n = num(a.amount, 0, 1e30)
		if not n then
			return nil
		end
		d.power = math.min(1e30, d.power + n)
		return "+" .. Util.fmt(n) .. " power"
	end,
	toys = function(_, _, d, _)
		for i = 1, #Config.Toys do
			d.toys[i] = true
		end
		d.toy = #Config.Toys
		return "every toy unlocked"
	end,
	luck = function(_, _, d, a)
		local n = num(a.count, 1, 100)
		if not n or (a.kind ~= "x10" and a.kind ~= "x100") then
			return nil
		end
		n = math.floor(n)
		d.luck[a.kind] = math.min(999, d.luck[a.kind] + n)
		return n .. " " .. a.kind .. " Lucky Throws"
	end,
	boost = function(_, _, d, a)
		local mins = num(a.minutes, 1, 120)
		if not mins or (a.kind ~= "cash" and a.kind ~= "train") then
			return nil
		end
		d.boosts[a.kind] = math.min(Config.MaxBoostSeconds, d.boosts[a.kind] + mins * 60)
		return "x2 " .. (a.kind == "cash" and "money" or "training") .. " for " .. math.floor(mins) .. " min"
	end,
	animal = function(_, p, d, a)
		local an = typeof(a.id) == "string" and Config.AnimalById[a.id]
		local s = num(a.size, 1, #Config.Sizes)
		local dc = num(a.decal, 1, #Config.Decals)
		if not an or not s or not dc then
			return nil
		end
		local rec = { u = "a" .. d.nextUid, id = an.id, s = math.floor(s), d = math.floor(dc), lk = true, eq = false }
		if an.exMult then
			rec.ez = math.max(1, d.stats.maxZone)
		end
		d.nextUid += 1
		d.variants[rec.id .. ":" .. rec.s .. ":" .. rec.d] = true
		S.Animal.add(p, rec)
		return "a " .. Util.displayName(rec)
	end,
	zone = function(_, _, d, a)
		local z = num(a.zone, 1, #Config.Zones)
		if not z then
			return nil
		end
		d.stats.maxZone = math.max(d.stats.maxZone, math.floor(z))
		for _, r in d.animals do
			if r.ez then
				r.ez = d.stats.maxZone
			end
		end
		return "furthest area: " .. Config.Zones[d.stats.maxZone].name
	end,
}

-- server-wide and admin-only switches (no target)
local GLOBAL: { [string]: (admin: Player, a: { [string]: any }) -> string? } = {
	serverLuck = function(_, a)
		local mins = num(a.minutes, 1, 60)
		if not mins then
			return nil
		end
		local now = workspace:GetServerTimeNow()
		local cur = (workspace:GetAttribute("GoalLuckUntil") :: number?) or 0
		workspace:SetAttribute("GoalLuckUntil", math.max(cur, now) + mins * 60)
		for _, p in Players:GetPlayers() do
			S.Player.notify(p, "Server luck boost! x" .. Config.ServerGoal.luck .. " luck for everyone for " .. math.floor(mins) .. " min!", "good")
		end
		return "server luck started"
	end,
	perfect = function(admin, a)
		if typeof(a.on) ~= "boolean" then
			return nil
		end
		AdminService.perfect[admin] = a.on or nil
		return a.on and "PERFECT throws on (just you)" or "PERFECT throws off"
	end,
}

local function run(admin: Player, cmd: any, a: any)
	if not AdminService.isAdmin(admin) then
		warn("[Admin] refused", admin.Name, admin.UserId, tostring(cmd)) -- not an admin: nothing happens
		return
	end
	if typeof(cmd) ~= "string" or typeof(a) ~= "table" or S.Player.limited(admin, "Admin", 0.15) then
		return
	end
	local g = GLOBAL[cmd]
	if g then
		local text = g(admin, a)
		print("[Admin]", admin.Name, cmd, text or "(bad args)")
		if text then
			S.Player.notify(admin, "Admin: " .. text, "good")
		end
		return
	end
	local f = COMMANDS[cmd]
	if not f then
		return
	end
	local list = targets(admin, a.target)
	local done = 0
	for _, p in list do
		local d = S.Player.data(p)
		if d then
			local text = f(admin, p, d, a)
			if text then
				done += 1
				refresh(p)
				if p ~= admin then
					S.Player.notify(p, "An admin gave you " .. text .. "!", "good")
				end
				print("[Admin]", admin.Name, cmd, "->", p.Name, text)
			end
		end
	end
	S.Player.notify(admin, done > 0 and ("Admin: " .. cmd .. " done for " .. done .. " player" .. (done == 1 and "" or "s")) or "Admin: nothing changed (check the values)", done > 0 and "good" or "error")
end

function AdminService.init(services: any)
	S = services
end

function AdminService.start()
	local function join(p: Player)
		p:SetAttribute("IsAdmin", AdminService.isAdmin(p))
	end
	for _, p in Players:GetPlayers() do
		join(p)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(p)
		AdminService.perfect[p] = nil
	end)
	S.Remotes.Admin.OnServerEvent:Connect(run)
end

return AdminService
