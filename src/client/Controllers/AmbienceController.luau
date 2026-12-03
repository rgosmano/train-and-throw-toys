--!strict
-- AmbienceController: the world reacts.
-- * One particle emitter follows the camera and switches to the current zone's ambience
--   (petals, leaves, dust, snow, embers). Lower rate on touch devices; off with Reduced Motion.
-- * Tap/click a pen animal to pet it: it hops, hearts pop, and the chirp climbs in pitch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Config = require(ReplicatedStorage.Shared.Config)

local Ambience = {}
local ctx: any
local UI: any
local camera = workspace.CurrentCamera

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
-- per zone: colours, texture, size, fall speed (negative = rises), sway, rate
local ZONES = {
	[0] = { col = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 240, 180) }, tex = SPARK, size = 0.35, speed = -1, sway = 1, rate = 6 }, -- hub: soft sparkles
	{ col = { Color3.fromRGB(255, 160, 200), Color3.fromRGB(255, 255, 255) }, tex = SPARK, size = 0.5, speed = 3, sway = 3, rate = 14 }, -- petals
	{ col = { Color3.fromRGB(120, 190, 70), Color3.fromRGB(230, 150, 50) }, tex = SPARK, size = 0.6, speed = 4, sway = 4, rate = 12 }, -- leaves
	{ col = { Color3.fromRGB(255, 220, 150), Color3.fromRGB(240, 180, 100) }, tex = SMOKE, size = 1.2, speed = 0.5, sway = 2, rate = 8 }, -- warm dust
	{ col = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 235, 255) }, tex = SPARK, size = 0.45, speed = 5, sway = 2, rate = 30 }, -- snow
	{ col = { Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 230, 90) }, tex = FIRE, size = 0.4, speed = -6, sway = 2, rate = 18 }, -- embers
	{ col = { Color3.fromRGB(200, 245, 255), Color3.fromRGB(255, 255, 255) }, tex = SPARK, size = 0.45, speed = -2, sway = 2, rate = 14 }, -- rising bubbles
	{ col = { Color3.fromRGB(120, 220, 90), Color3.fromRGB(255, 240, 120) }, tex = SPARK, size = 0.35, speed = -0.6, sway = 5, rate = 16 }, -- fireflies
	{ col = { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 200, 240) }, tex = SPARK, size = 0.5, speed = 1.2, sway = 3, rate = 20 }, -- falling stars
	{ col = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(255, 230, 240) }, tex = SPARK, size = 0.55, speed = 2.5, sway = 4, rate = 16 }, -- blossom petals
	{ col = { Color3.fromRGB(120, 230, 255), Color3.fromRGB(200, 140, 255) }, tex = SPARK, size = 0.4, speed = -1, sway = 2, rate = 18 }, -- glowing motes
	{ col = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 230, 160) }, tex = SPARK, size = 0.3, speed = 0.2, sway = 1, rate = 24 }, -- twinkling stars
}

local function zoneAtCamera(): number
	local z = camera.CFrame.Position.Z - Config.World.throwLineZ
	if z < 0 then
		return 0
	end
	return math.clamp(math.floor(z / Config.World.zoneLength) + 1, 1, #Config.Zones)
end

-- Per-zone sky mood (client-only Lighting tweaks): each zone gets its own air colour and light, so a screenshot
-- tells you where you are. Zone 0 (hub) and zone 1 use the place's own settings.
local MOODS = {
	[2] = { tint = Color3.fromRGB(235, 255, 235), clock = 12.5, haze = 1.2 },
	[3] = { tint = Color3.fromRGB(255, 240, 215), clock = 15.8, haze = 1.6 },
	[4] = { tint = Color3.fromRGB(225, 240, 255), clock = 11, haze = 2.2 },
	[5] = { tint = Color3.fromRGB(255, 210, 190), clock = 17.25, haze = 2.2 },
	[6] = { tint = Color3.fromRGB(235, 250, 255), clock = 13, haze = 0.8 },
	[7] = { tint = Color3.fromRGB(240, 255, 232), clock = 10.5, haze = 1.6 },
	[8] = { tint = Color3.fromRGB(255, 238, 255), clock = 15, haze = 1.4 },
	[9] = { tint = Color3.fromRGB(255, 238, 235), clock = 16.3, haze = 1.6 },
	[10] = { tint = Color3.fromRGB(235, 228, 255), clock = 17.4, haze = 1.8 },
	[11] = { tint = Color3.fromRGB(225, 230, 255), clock = 19.6, haze = 0.4 },
}
local Lighting = game:GetService("Lighting")
local baseMood: any = nil
local function zoneMood(z: number)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not baseMood then
		baseMood = { clock = Lighting.ClockTime, tint = grade and grade.TintColor, haze = atm and atm.Haze, color = atm and atm.Color }
	end
	local m = MOODS[z]
	local info = TweenInfo.new(1.2, Enum.EasingStyle.Sine)
	local TS = game:GetService("TweenService")
	TS:Create(Lighting, info, { ClockTime = m and m.clock or baseMood.clock }):Play()
	if grade then
		TS:Create(grade, info, { TintColor = m and m.tint or baseMood.tint }):Play()
	end
	if atm then
		local zc = z >= 1 and Config.Zones[z] and Config.Zones[z].sky or baseMood.color
		TS:Create(atm, info, { Haze = m and m.haze or baseMood.haze, Color = m and zc or baseMood.color }):Play()
	end
end

local function startAmbience()
	local anchor = Instance.new("Part")
	anchor.Name = "AmbienceAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(90, 1, 90)
	anchor.Parent = camera
	local pe = Instance.new("ParticleEmitter")
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Lifetime = NumberRange.new(5, 8)
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.Rotation = NumberRange.new(0, 360)
	pe.LightEmission = 0.4
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.15), NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = anchor
	local current = -1
	local touchScale = UserInputService.TouchEnabled and 0.5 or 1
	RunService.RenderStepped:Connect(function()
		local cf = camera.CFrame
		anchor.CFrame = CFrame.new(cf.Position + cf.LookVector * 25 + Vector3.new(0, 18, 0))
		local z = zoneAtCamera()
		local calm = UI.settings.calm
		pe.Enabled = not calm
		if z ~= current then
			current = z
			zoneMood(z)
			local a = ZONES[z]
			pe.Texture = a.tex
			pe.Color = ColorSequence.new(a.col[1], a.col[2])
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, a.size), NumberSequenceKeypoint.new(1, a.size * 0.6) })
			pe.Speed = NumberRange.new(0.5, 1.5)
			pe.EmissionDirection = Enum.NormalId.Bottom
			pe.Acceleration = Vector3.new(0, -a.speed, 0)
			pe.SpreadAngle = Vector2.new(30, 30)
			pe.Drag = 0.6
			pe.Rate = a.rate * touchScale
			pe.LightEmission = z == 5 and 1 or 0.4
		end
		-- gentle sway
		local t = os.clock()
		pe.Acceleration = Vector3.new(math.sin(t * 0.7) * ZONES[current].sway, -ZONES[current].speed, math.cos(t * 0.5) * ZONES[current].sway * 0.5)
	end)
end

-- ------------------------------------------------------------------ petting
local petStreak, lastPet = 0, 0
local function hearts(at: Vector3)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = at
	p.Parent = workspace
	for i = 1, 3 do
		local bb = UI.new("BillboardGui", { Size = UDim2.fromOffset(44, 44), StudsOffsetWorldSpace = Vector3.new((i - 2) * 0.8, 0, 0), AlwaysOnTop = true, LightInfluence = 0, Parent = p })
		local l = UI.iconImage(bb, "Heart", UDim2.fromScale(1, 1), UDim2.new()) or UI.label({ Text = "<3", TextColor3 = Color3.fromRGB(255, 90, 130), Size = UDim2.fromScale(1, 1), Parent = bb })
		task.delay((i - 1) * 0.08, function()
			UI.tween(bb, 0.9, { StudsOffsetWorldSpace = Vector3.new((i - 2) * 1.2, 4 + i * 0.6, 0) }, Enum.EasingStyle.Quad)
			UI.tween(l, 0.9, l:IsA("ImageLabel") and { ImageTransparency = 1 } or { TextTransparency = 1 })
		end)
	end
	task.delay(1.2, function()
		p:Destroy()
	end)
end

local function pet(model: Model)
	local now = os.clock()
	petStreak = (now - lastPet < 1.5) and petStreak + 1 or 1
	lastPet = now
	UI.play("pop", 1.1 * 1.0595 ^ math.min(petStreak - 1, 12), 0.6)
	local cf = model:GetPivot()
	local ext = model:GetExtentsSize()
	hearts(cf.Position + Vector3.new(0, ext.Y + 0.5, 0))
	model:SetAttribute("PetT0", os.clock()) -- WorldController's walker turns this into a hop
	model:SetAttribute("Pets", ((model:GetAttribute("Pets") :: number?) or 0) + 1)
end

local function tryPet(screenPos: Vector2)
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	-- pen animal parts are CanQuery=false (AnimalRig), so test the ray against each animal's bounding box
	local best, bestT = nil, math.huge
	for _, m in CollectionService:GetTagged("PenAnimal") do
		if m:IsA("Model") then
			local cf, size = m:GetBoundingBox()
			local rel = cf:PointToObjectSpace(ray.Origin)
			local dir = cf:VectorToObjectSpace(ray.Direction)
			local h = size / 2 + Vector3.new(0.5, 0.5, 0.5)
			local tmin, tmax = -math.huge, math.huge
			local hit = true
			for _, ax in { "X", "Y", "Z" } do
				local o, d, e = (rel :: any)[ax], (dir :: any)[ax], (h :: any)[ax]
				if math.abs(d) < 1e-6 then
					if math.abs(o) > e then
						hit = false
						break
					end
				else
					local t1, t2 = (-e - o) / d, (e - o) / d
					tmin = math.max(tmin, math.min(t1, t2))
					tmax = math.min(tmax, math.max(t1, t2))
				end
			end
			if hit and tmax >= math.max(tmin, 0) and tmin < bestT and tmin < 200 then
				best, bestT = m, tmin
			end
		end
	end
	if best then
		pet(best)
	end
end

function Ambience.init(c)
	ctx = c
	UI = c.UI
end

-- Footstep dust: little puffs at your feet while you run, tinted to the floor you're on (a step every ~0.28 s).
local function footDust()
	local player = Players.LocalPlayer
	local emitter: ParticleEmitter? = nil
	local last = 0
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not hrp or (ctx.Throw and ctx.Throw.busy) then
			return
		end
		if not emitter or emitter.Parent == nil or emitter.Parent.Parent ~= hrp then
			local at = Instance.new("Attachment")
			at.Name = "FootDust"
			at.Position = Vector3.new(0, -hrp.Size.Y / 2 - hum.HipHeight + 0.2, 0)
			at.Parent = hrp
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = SMOKE
			pe.Rate = 0
			pe.Lifetime = NumberRange.new(0.35, 0.6)
			pe.Speed = NumberRange.new(1.5, 3)
			pe.SpreadAngle = Vector2.new(60, 20)
			pe.EmissionDirection = Enum.NormalId.Top
			pe.Acceleration = Vector3.new(0, -2, 0)
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1.6) })
			pe.Transparency = NumberSequence.new(0.15, 1)
			pe.Parent = at
			emitter = pe
		end
		local now = os.clock()
		local v = hrp.AssemblyLinearVelocity
		local moving = Vector2.new(v.X, v.Z).Magnitude > 6 and hum.FloorMaterial ~= Enum.Material.Air -- actually running, on the ground
		if moving and now - last > 0.28 then
			last = now
			local floorCol = Color3.fromRGB(200, 190, 160)
			local ray = workspace:Raycast(hrp.Position, Vector3.new(0, -8, 0), (function()
				local rp = RaycastParams.new()
				rp.FilterDescendantsInstances = { char }
				return rp
			end)())
			if ray and ray.Instance then
				floorCol = ray.Instance.Color:Lerp(Color3.new(1, 1, 1), 0.45)
			end
			local e = emitter :: ParticleEmitter
			e.Color = ColorSequence.new(floorCol)
			e:Emit(3)
		end
	end)
end

function Ambience.start()
	startAmbience()
	footDust()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or ctx.Throw.busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tryPet(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
end

return Ambience
