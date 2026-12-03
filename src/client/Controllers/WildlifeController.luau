--!strict
-- WildlifeController: each area's own animals (common to rare: legendaries stay a surprise) roam the first cliff ledge
-- beside the lane, so the world feels lived-in and you can see what lives in an area before you can throw that far.
-- When a toy lands nearby they stop, turn to look at it and hop.
-- Client-only decoration: nothing here touches data. Built only for the areas nearest the camera (max 3 areas,
-- 12 animals), all parts non-colliding and non-queryable so they never block the player or camera raycasts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)

local Wild = {}
local W = Config.World
local HALF = W.laneWidth / 2
local LEDGE_X = HALF + 5 -- middle of cliff tier 1 (10 studs deep, starts at the lane wall)
local LEDGE_Y = 13.2 -- tier 1 top (12) + its top strip (1.2)
local PER_ZONE = 4
local MAX_ZONES = 3
local SCALE = 2.4 -- the ledges are 40+ studs from the camera; pen-size animals were specks

type Roamer = {
	model: Model,
	home: Vector3,
	pos: Vector3,
	target: Vector3,
	yaw: number,
	wait: number,
	moving: number,
	speed: number,
	fly: boolean,
	reactT: number,
	lookAt: Vector3?,
	calm: boolean?, -- a look-around without the hop
}
local zones: { [number]: { Roamer } } = {}
local folder: Folder

-- trees and props also stand on the ledges: only stand or walk where nothing is above the ledge top
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
local function free(at: Vector3): boolean
	overlap.FilterDescendantsInstances = { folder }
	local box = CFrame.new(Vector3.new(at.X, LEDGE_Y + 5, at.Z))
	return #workspace:GetPartBoundsInBox(box, Vector3.new(7, 8, 9), overlap) == 0
end

-- ------------------------------------------------------------------ flying critters
-- Each area's own little flyers loop above the lane edges: butterflies, birds, embers, fireflies. Built from 3 blocks
-- (body + 2 wings) so they cost almost nothing; wings flap every frame, the path is a slow lazy loop.
type CritterKind = { kind: string, cols: { Color3 }, neon: boolean? }
local KINDS: { [number]: CritterKind } = {
	[1] = { kind = "butterfly", cols = { Color3.fromRGB(255, 140, 200), Color3.fromRGB(255, 220, 90), Color3.fromRGB(120, 190, 255) } },
	[2] = { kind = "butterfly", cols = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 235, 120) } },
	[3] = { kind = "bird", cols = { Color3.fromRGB(255, 200, 70), Color3.fromRGB(240, 120, 60) } },
	[4] = { kind = "bird", cols = { Color3.fromRGB(245, 250, 255), Color3.fromRGB(180, 210, 240) } },
	[5] = { kind = "firefly", cols = { Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 200, 60) }, neon = true },
	[6] = { kind = "bird", cols = { Color3.fromRGB(250, 250, 250), Color3.fromRGB(200, 210, 220) } },
	[7] = { kind = "bird", cols = { Color3.fromRGB(235, 60, 60), Color3.fromRGB(60, 190, 90), Color3.fromRGB(60, 120, 230) } },
	[8] = { kind = "butterfly", cols = { Color3.fromRGB(255, 200, 240), Color3.fromRGB(200, 220, 255), Color3.fromRGB(255, 245, 190) } },
	[9] = { kind = "butterfly", cols = { Color3.fromRGB(255, 170, 205), Color3.fromRGB(255, 230, 240) } },
	[10] = { kind = "firefly", cols = { Color3.fromRGB(120, 230, 255), Color3.fromRGB(200, 140, 255) }, neon = true },
	[11] = { kind = "firefly", cols = { Color3.fromRGB(255, 235, 150), Color3.fromRGB(255, 255, 255) }, neon = true },
}
local CRITTERS = 6
type Critter = { body: BasePart, wl: BasePart, wr: BasePart, anchor: Vector3, t: number, rate: number, kind: string, size: number, last: Vector3 }
local critters: { [number]: { Critter } } = {}

local function blockPart(name: string, size: Vector3, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

local function spawnCritters(zi: number)
	local k = KINDS[zi] or KINDS[1]
	local rng = Random.new(zi * 104729)
	local z0 = W.throwLineZ + (zi - 1) * W.zoneLength
	local list = {}
	for i = 1, CRITTERS do
		local col = k.cols[rng:NextInteger(1, #k.cols)]
		local sz = k.kind == "bird" and 2.4 or (k.kind == "butterfly" and 2.2 or 1.5)
		local body, wl, wr
		if k.kind == "bird" then
			body = blockPart("CritterBody", Vector3.new(0.7, 0.6, 1.4) * sz, col)
			wl = blockPart("CritterWing", Vector3.new(1.6, 0.12, 0.7) * sz, col:Lerp(Color3.new(0, 0, 0), 0.15))
		elseif k.kind == "butterfly" then
			body = blockPart("CritterBody", Vector3.new(0.25, 0.25, 0.9) * sz, Color3.fromRGB(60, 45, 55))
			wl = blockPart("CritterWing", Vector3.new(1.2, 0.06, 1.1) * sz, col)
		else
			body = blockPart("CritterBody", Vector3.new(0.5, 0.5, 0.5) * sz, col, true)
			wl = blockPart("CritterWing", Vector3.new(0.7, 0.05, 0.4) * sz, Color3.new(1, 1, 1))
			wl.Transparency = 0.5
		end
		wr = wl:Clone()
		wr.Parent = folder
		local side = i % 2 == 0 and 1 or -1
		local anchor = Vector3.new(side * rng:NextNumber(10, 34), rng:NextNumber(5, 14), z0 + (i - 0.5) * (W.zoneLength / CRITTERS))
		-- start in place (far critters skip updates, so they must never be left at the origin)
		body.CFrame = CFrame.new(anchor)
		wl.CFrame, wr.CFrame = CFrame.new(anchor), CFrame.new(anchor)
		table.insert(list, {
			body = body,
			wl = wl,
			wr = wr,
			anchor = anchor,
			t = rng:NextNumber(0, 50),
			rate = rng:NextNumber(0.7, 1.2),
			kind = k.kind,
			size = sz,
			last = anchor,
		})
	end
	critters[zi] = list
end

local function stepCritters(dt: number, cam: Vector3)
	for _, list in critters do
		for _, c in list do
			if (c.anchor - cam).Magnitude > 260 then
				continue
			end
			c.t += dt * c.rate
			local t = c.t
			-- lazy figure-eight loop around the anchor; birds swing wider, fireflies drift tighter
			local w = c.kind == "bird" and 14 or (c.kind == "butterfly" and 7 or 4)
			local pos = c.anchor + Vector3.new(math.sin(t * 0.6) * w, math.sin(t * 1.3) * (c.kind == "firefly" and 1.5 or 2.5), math.sin(t * 0.3) * w * 1.6)
			local vel = pos - c.last
			c.last = pos
			local cf = vel.Magnitude > 1e-3 and CFrame.lookAt(pos, pos + vel) or CFrame.new(pos)
			-- wing flap: butterflies fast and wide, birds slower with glides, fireflies a quick buzz
			local flap
			if c.kind == "bird" then
				local glide = math.sin(t * 0.9) > 0.6
				flap = glide and 0.15 or math.sin(t * 11) * 0.7
			elseif c.kind == "butterfly" then
				flap = math.abs(math.sin(t * 9)) * 1.2
			else
				flap = math.sin(t * 30) * 0.5
			end
			local half = c.wl.Size.X / 2
			c.body.CFrame = cf
			c.wl.CFrame = cf * CFrame.new(-c.body.Size.X / 2, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-half, 0, 0)
			c.wr.CFrame = cf * CFrame.new(c.body.Size.X / 2, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(half, 0, 0)
		end
	end
end

local function zoneCentreZ(zi: number): number
	return W.throwLineZ + (zi - 0.5) * W.zoneLength
end

local function spawnZone(zi: number)
	local pool = {}
	for _, a in Config.AnimalsByZone[zi] or {} do
		if a.r <= 3 then
			table.insert(pool, a)
		end
	end
	if #pool == 0 then
		return
	end
	local rng = Random.new(zi * 7919) -- same animals in the same spots every visit
	local list = {}
	local z0 = W.throwLineZ + (zi - 1) * W.zoneLength
	for i = 1, PER_ZONE do
		local a = pool[rng:NextInteger(1, #pool)]
		local side = i % 2 == 0 and 1 or -1
		local z = z0 + (i - 0.5) * (W.zoneLength / PER_ZONE) + rng:NextNumber(-25, 25)
		local fly = a.body == "flyer"
		local home = Vector3.new(side * (LEDGE_X + rng:NextNumber(-1, 1)), LEDGE_Y + (fly and 6 or 0), z)
		for k = 1, 8 do -- slide along the ledge to the nearest clear spot
			if free(home) then
				break
			end
			home += Vector3.new(0, 0, (k % 2 == 0 and 1 or -1) * k * 6)
		end
		local ok, m = pcall(AnimalRig.build, { id = a.id, s = 1, d = 1 })
		if ok and m then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
				end
			end
			m:ScaleTo(m:GetScale() * SCALE)
			m:SetAttribute("Scale", (m:GetAttribute("Scale") :: number? or 1) * SCALE) -- gait length follows the size
			local yaw = side > 0 and math.pi / 2 or -math.pi / 2 -- face the lane
			m:PivotTo(CFrame.new(home) * CFrame.Angles(0, yaw, 0))
			m.Parent = folder
			table.insert(list, {
				model = m,
				home = home,
				pos = home,
				target = home,
				yaw = yaw,
				wait = rng:NextNumber(0.5, 4),
				moving = 0,
				speed = math.clamp(a.len * SCALE * 1.1, 5, 14),
				fly = fly,
				reactT = -10,
				lookAt = nil,
			})
		end
	end
	zones[zi] = list
	spawnCritters(zi)
end

local function despawnZone(zi: number)
	for _, r in zones[zi] or {} do
		r.model:Destroy()
	end
	zones[zi] = nil
	for _, c in critters[zi] or {} do
		c.body:Destroy()
		c.wl:Destroy()
		c.wr:Destroy()
	end
	critters[zi] = nil
end

-- A toy landed: animals within 110 studs stop, turn to look and hop once.
function Wild.react(at: Vector3)
	for _, list in zones do
		for _, r in list do
			if (r.pos - at).Magnitude < 110 then
				r.reactT = os.clock() + math.random() * 0.25 -- small stagger so they don't move as one
				r.lookAt = at
				r.target = r.pos
			end
		end
	end
end

local function turnTo(r: Roamer, dir: Vector3, dt: number, rate: number)
	if dir.Magnitude < 0.01 then
		return
	end
	local want = math.atan2(-dir.X, -dir.Z)
	local diff = (want - r.yaw + math.pi) % (2 * math.pi) - math.pi
	r.yaw += diff * math.min(1, dt * rate)
end

local function step(dt: number)
	local cam = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	stepCritters(math.min(dt, 0.1), cam)
	for _, list in zones do
		for _, r in list do
			if (r.pos - cam).Magnitude > 320 then
				continue -- too far to notice: skip the work
			end
			local hop = 0
			local since = now - r.reactT
			if since >= 0 and since < 2.2 and r.lookAt then
				-- reaction: turn to the toy, one hop, a moment of staring
				r.moving = math.max(0, r.moving - dt * 5)
				turnTo(r, (r.lookAt - r.pos) * Vector3.new(1, 0, 1), dt, 8)
				if since > 0.15 and since < 0.55 and not r.calm then
					hop = math.sin((since - 0.15) / 0.4 * math.pi) * 1.6
				end
				if since > 2.1 then
					r.lookAt = nil
					r.calm = nil
					r.wait = 1 + math.random() * 2
				end
			else
				local to = r.target - r.pos
				if to.Magnitude < 0.2 then
					r.moving = math.max(0, r.moving - dt * 4)
					r.wait -= dt
					local roll = math.random()
					if r.wait <= 0 and roll < 0.3 then
						-- idle flourish instead of a walk: a happy hop, or a slow look to one side
						local a = math.random() * math.pi * 2
						r.lookAt = r.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * 10
						r.reactT = now
						r.calm = roll >= 0.15
					elseif r.wait <= 0 then
						-- next stroll: along the ledge, staying on it
						for _ = 1, 4 do
							local dz = (math.random() - 0.5) * 36
							local dx = (math.random() - 0.5) * 2
							local t = Vector3.new(r.home.X + dx, r.home.Y, math.clamp(r.pos.Z + dz, r.home.Z - 30, r.home.Z + 30))
							-- the whole walk must be clear, not just the end (sample the middle too)
							if r.fly or (free(t) and free(r.pos:Lerp(t, 0.5))) then
								r.target = t
								break
							end
						end
						r.wait = 2 + math.random() * 5
					end
				else
					r.moving = math.min(1, r.moving + dt * 3)
					local ease = (0.3 + 0.7 * r.moving) * math.clamp(to.Magnitude / 1.6, 0.3, 1)
					r.pos += to.Unit * math.min(to.Magnitude, r.speed * ease * dt)
					turnTo(r, to, dt, 6)
				end
			end
			local bob = r.fly and math.sin(now * 2.2 + r.home.Z) * 0.6 or 0
			r.model:PivotTo(CFrame.new(r.pos + Vector3.new(0, hop + bob, 0)) * CFrame.Angles(0, r.yaw, 0))
			AnimalRig.animate(r.model, dt, (r.fly or hop > 0) and 1 or r.moving)
		end
	end
end

function Wild.init(c)
	local _ = c
	folder = Instance.new("Folder")
	folder.Name = "Wildlife"
	folder.Parent = workspace
end

function Wild.start()
	-- which areas get animals: the ones nearest the camera (the pad at rest, the toy during a throw)
	task.spawn(function()
		while true do
			task.wait(0.4)
			local camZ = workspace.CurrentCamera.CFrame.Position.Z
			local want: { number } = {}
			for zi = 1, #Config.Zones do
				if math.abs(zoneCentreZ(zi) - camZ) < 520 then
					table.insert(want, zi)
				end
			end
			table.sort(want, function(a, b)
				return math.abs(zoneCentreZ(a) - camZ) < math.abs(zoneCentreZ(b) - camZ)
			end)
			local keep: { [number]: boolean } = {}
			for i = 1, math.min(MAX_ZONES, #want) do
				keep[want[i]] = true
			end
			for zi in zones do
				if not keep[zi] then
					despawnZone(zi)
				end
			end
			for zi in keep do
				if not zones[zi] then
					spawnZone(zi)
					task.wait() -- spread building over frames
				end
			end
		end
	end)
	RunService.RenderStepped:Connect(step)
	local _ = Players
end

return Wild
