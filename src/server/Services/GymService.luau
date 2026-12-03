--!strict
-- GymService: sit at a station, tap to rep for Throw Power, buy equipment tiers.
-- The server anchors the character in the station pose and sets "Pose"/"PoseT0" attributes that
-- every client turns into the lift animation (PlayerAnim). Rep rate is capped server-side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local PlayerAnim = require(ReplicatedStorage.Shared.PlayerAnim)

-- The server times PERFECT itself (from the lift's PoseT0 + ping), so a client can't claim x2 on every rep.
-- Slightly looser than the client's gold ring (0.85) so honest taps aren't rejected by latency.
local function serverPerfect(p: Player, id: string): boolean
	local char = p.Character
	local t0 = char and char:GetAttribute("PoseT0") :: number?
	if not t0 then
		return false
	end
	local ping = math.clamp(p:GetNetworkPing(), 0, 0.4)
	local period = PlayerAnim.RepPeriod[id] or 1
	local best = 0
	for _, lag in { 0, ping, ping * 2 } do
		local ph = ((workspace:GetServerTimeNow() - lag - t0) / period) % 1
		if id == "Curls" then
			ph = (ph * 2) % 1
		end
		best = math.max(best, 1 - math.min(1, math.abs(ph - 0.5) / 0.5))
	end
	return best >= 0.7
end

local GymService = {}
local S: any

-- nearest free copy of a station (Gym models carry a "Station" attribute; several copies per lift)
local function station(id: string, near: Vector3, busy: { [Instance]: boolean }): Model?
	local gym = workspace:FindFirstChild("Gym")
	local best, bestD = nil, math.huge
	for _, m in (gym and gym:GetChildren() or {}) do
		local pp = m:FindFirstChild("PosePoint") :: BasePart?
		if m:GetAttribute("Station") == id and pp and not busy[m] then
			local dd = (pp.Position - near).Magnitude
			if dd < bestD then
				best, bestD = m, dd
			end
		end
	end
	return best :: Model?
end

local function stop(p: Player)
	local st = S.Player.st(p)
	if not st or not st.gym then
		return
	end
	local id = st.gym
	st.gym = nil
	local char = p.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if char then
		char:SetAttribute("Pose", nil)
		char:SetAttribute("StationName", nil)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.PlatformStand = false
		end
	end
	local m = st.gymStation
	st.gymStation = nil
	local exit = m and m:FindFirstChild("Exit") :: BasePart?
	if hrp then
		hrp.Anchored = false
		if exit then
			hrp.CFrame = exit.CFrame + Vector3.new(0, 3, 0)
		end
	end
	S.Remotes.GymState:FireClient(p, nil)
end

local function start(p: Player, id: any)
	local PS = S.Player
	local d, st = PS.data(p), PS.st(p)
	if not d or not st or typeof(id) ~= "string" or not Config.GymById[id] or PS.limited(p, "GymStart", 0.5) then
		return
	end
	if st.gym then
		stop(p)
		return
	end
	if st.throwing or st.meterT0 then
		return
	end
	if (d.gym[id] or 0) < 1 then
		return PS.notify(p, "Unlock this station first!", "error")
	end
	local char = p.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then
		return
	end
	local busy = {}
	for other, ost in PS.session do
		if other ~= p and ost.gymStation then
			busy[ost.gymStation] = true
		end
	end
	local m = station(id, hrp.Position, busy)
	local pose = m and m:FindFirstChild("PosePoint") :: BasePart?
	if not m or not pose then
		return PS.notify(p, "All of those are busy, try again soon!", "error")
	end
	if (hrp.Position - pose.Position).Magnitude > 22 then
		return PS.notify(p, "Walk up to the station first!", "error")
	end
	st.gym = id
	st.gymStation = m
	st.lastRep = 0
	hum.PlatformStand = id == "BenchPress"
	hrp.Anchored = true
	hrp.CFrame = pose.CFrame
	char:SetAttribute("StationName", m.Name)
	char:SetAttribute("Pose", id)
	char:SetAttribute("PoseT0", workspace:GetServerTimeNow())
	S.Remotes.GymState:FireClient(p, id)
end

local function repOnce(p: Player, perfect: any)
	local PS = S.Player
	local d, st = PS.data(p), PS.st(p)
	if not d or not st or not st.gym then
		return
	end
	local now = os.clock()
	if now - (st.lastRep or 0) < Config.Rep.minInterval then
		return
	end
	st.lastRep = now
	local g = Config.GymById[st.gym]
	local tier = d.gym[g.id] or 0
	if tier < 1 then
		return stop(p)
	end
	perfect = perfect == true and serverPerfect(p, g.id)
	local gain = Util.gymPower(g.index, tier) * (perfect and Config.Rep.perfectMult or 1) * PS.trainMult(p)
	d.power += gain
	d.stats.reps += 1
	if d.stats.reps % 5 == 0 then
		PS.applyMuscle(p)
	end
	S.Remotes.Rep:FireClient(p, gain, perfect)
	if d.stats.reps == 1 then
		S.Analytics.onboarding(p, 3, "FirstRep")
	end
	PS.pushStats(p)
end

local function upgrade(p: Player, id: any)
	local PS = S.Player
	local d = PS.data(p)
	if not d or typeof(id) ~= "string" or not Config.GymById[id] or PS.limited(p, "GymUpgrade", 0.3) then
		return
	end
	local g = Config.GymById[id]
	local tier = d.gym[id] or 0
	if tier >= #Config.GymTiers then
		return PS.notify(p, "Already maxed!", "error")
	end
	local cost = if tier == 0 then g.unlock else g.upgrade[tier]
	if not PS.spend(p, cost) then
		return
	end
	d.gym[id] = tier + 1
	S.Analytics.sink(p, cost, d.cash, "Gym_" .. id .. "_" .. Config.GymTiers[tier + 1])
	PS.notify(p, (tier == 0 and "Unlocked " or "Upgraded ") .. g.name .. " to " .. Config.GymTiers[tier + 1] .. "!", "good")
	PS.pushState(p)
end

function GymService.init(services)
	S = services
end

function GymService.start()
	S.Remotes.GymStart.OnServerEvent:Connect(start)
	S.Remotes.GymStop.OnServerEvent:Connect(stop)
	S.Remotes.GymRep.OnServerEvent:Connect(repOnce)
	S.Remotes.GymUpgrade.OnServerEvent:Connect(upgrade)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		local st = S.Player.st(p)
		if st then
			st.gym = nil
		end
	end)
end

GymService.stop = stop
return GymService
