--!strict
-- WorldController: everything that lives in the 3D world on the client.
-- * pen animals: idle + little wander walks (AnimalRig) — local visuals only
-- * every character's lift / throw pose from server attributes (PlayerAnim), gym bars follow hands
-- * pen signs ($/s above each pen), station signs, proximity prompt routing, first-throw arrow
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local PlayerAnim = require(ReplicatedStorage.Shared.PlayerAnim)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local World = {}
local ctx: any
local UI: any
local player = Players.LocalPlayer

-- ------------------------------------------------------------------ pen animals
type Walker = { model: Model, home: Vector3, pos: Vector3, target: Vector3, yaw: number, wait: number, moving: number }
local walkers: { [Model]: Walker } = {}

local function addWalker(m: Instance)
	if not m:IsA("Model") or walkers[m] then
		return
	end
	local home = m:GetAttribute("Home") :: Vector3? or (m :: Model):GetPivot().Position
	walkers[m] = { model = m, home = home, pos = home, target = home, yaw = math.pi, wait = math.random() * 3, moving = 0 }
end

local function stepWalkers(dt: number)
	local cam = workspace.CurrentCamera.CFrame.Position
	for m, w in walkers do
		if not m.Parent then
			walkers[m] = nil
			continue
		end
		if (w.pos - cam).Magnitude > 220 then
			continue -- far away: skip work
		end
		local len = (m:GetAttribute("Len") :: number? or 3) * (m:GetAttribute("Scale") :: number? or 1)
		local speed = math.clamp(len * 1.4, 3, 9)
		local to = w.target - w.pos
		if to.Magnitude < 0.2 then
			w.moving = math.max(0, w.moving - dt * 4)
			w.wait -= dt
			if w.wait <= 0 then
				local r = math.random() * 3.2
				local a = math.random() * math.pi * 2
				w.target = w.home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				w.wait = 2 + math.random() * 4
				if math.random() < 0.15 then
					m:SetAttribute("PetT0", os.clock()) -- now and then a happy hop on its own (local only)
				end
			end
		else
			w.moving = math.min(1, w.moving + dt * 3)
			-- accelerate out of a stop and slow down on arrival instead of full speed instantly
			local ease = (0.3 + 0.7 * w.moving) * math.clamp(to.Magnitude / 1.6, 0.3, 1)
			local step = to.Unit * math.min(to.Magnitude, speed * ease * dt)
			w.pos += step
			local want = math.atan2(-to.X, -to.Z)
			local diff = (want - w.yaw + math.pi) % (2 * math.pi) - math.pi
			w.yaw += diff * math.min(1, dt * 6)
		end
		-- petted: a happy hop (AmbienceController sets PetT0)
		local petT = os.clock() - ((m:GetAttribute("PetT0") :: number?) or -10)
		local hop = petT < 0.45 and math.sin(petT / 0.45 * math.pi) * math.clamp(len * 0.35, 0.8, 3) or 0
		m:PivotTo(CFrame.new(w.pos + Vector3.new(0, hop, 0)) * CFrame.Angles(0, w.yaw, 0))
		AnimalRig.animate(m, dt, petT < 0.45 and 1 or w.moving)
	end
end

-- ------------------------------------------------------------------ character poses + gym props
local propHome: { [BasePart]: CFrame } = {}
local function holdProp(m: Model?, name: string, cf: CFrame)
	local src = m and (m:FindFirstChild("LocalVisual") or m)
	local p = src and src:FindFirstChild(name, true) :: BasePart?
	if p then
		if not propHome[p] then
			propHome[p] = p.CFrame
		end
		p.CFrame = cf
	end
end
local function restoreProps(m: Model?)
	if not m then
		return
	end
	local src = m:FindFirstChild("LocalVisual") or m
	for _, n in { "Bar", "DumbbellL", "DumbbellR" } do
		local p = src:FindFirstChild(n, true) :: BasePart?
		if p and propHome[p] then
			p.CFrame = propHome[p]
			propHome[p] = nil
		end
	end
end

local lastStation: { [Model]: Model? } = {}
local throwing: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- pose blending: every pose fades in and out instead of snapping (weight 0..1 per character)
local blend: { [Model]: { w: number, pose: string?, t: number } } = setmetatable({}, { __mode = "k" }) :: any
local function applyBlended(char: Model, pose: string?, t: number, dt: number)
	local b = blend[char]
	if not b then
		b = { w = 0, pose = nil, t = 0 }
		blend[char] = b
	end
	if pose then
		b.w = math.min(1, b.w + dt / (pose == "Throw" and 0.07 or 0.2))
		b.pose, b.t = pose, t
	elseif b.w > 0 then
		b.w = math.max(0, b.w - dt / 0.22)
		b.t += dt
		if b.w == 0 then
			PlayerAnim.clear(char)
			b.pose = nil
			return 0
		end
	end
	if b.pose and b.w > 0 then
		local w = b.w * b.w * (3 - 2 * b.w)
		PlayerAnim.weight = w
		local r = PlayerAnim.apply(char, b.pose, b.t)
		PlayerAnim.weight = 1
		return r
	end
	return 0
end
local function stepPoses(dt: number)
	local now = workspace:GetServerTimeNow()
	for _, p in Players:GetPlayers() do
		local char = p.Character
		if not char then
			continue
		end
		local pose = char:GetAttribute("Pose") :: string?
		local gym = workspace:FindFirstChild("Gym")
		local stName = char:GetAttribute("StationName") :: string?
		local station = (pose and stName and gym) and gym:FindFirstChild(stName) :: Model? or nil
		if lastStation[char] ~= station then
			restoreProps(lastStation[char])
			lastStation[char] = station
		end
		if pose then
			applyBlended(char, pose, now - (char:GetAttribute("PoseT0") :: number? or now), dt)
			local lh = char:FindFirstChild("LeftHand") :: BasePart?
			local rh = char:FindFirstChild("RightHand") :: BasePart?
			if station and lh and rh then
				if pose == "Curls" then
					holdProp(station, "DumbbellL", lh.CFrame * CFrame.new(0, -0.3, 0))
					holdProp(station, "DumbbellR", rh.CFrame * CFrame.new(0, -0.3, 0))
				elseif pose == "BenchPress" or pose == "ShoulderPress" then
					local mid = (lh.Position + rh.Position) / 2
					holdProp(station, "Bar", CFrame.lookAt(mid, mid + (rh.Position - lh.Position).Unit) * CFrame.Angles(0, math.rad(90), 0))
				end
			end
		else
			local t0 = char:GetAttribute("ThrowT0") :: number?
			-- Studio-only: workspace:SetAttribute("DebugThrowAt", 0.44) freezes everyone's throw at that time (screenshots)
			local frozen = RunService:IsStudio() and workspace:GetAttribute("DebugThrowAt") :: number?
			if frozen then
				PlayerAnim.apply(char, "Throw", frozen)
				throwing[char] = true
			elseif t0 and now - t0 < PlayerAnim.ThrowLength then
				applyBlended(char, "Throw", now - t0, dt)
				throwing[char] = true
			else
				-- fades the last pose (throw or gym) out, then clears leftover offsets (e.g. Root)
				applyBlended(char, nil, 0, dt)
				throwing[char] = nil
			end
		end
	end
end

-- ------------------------------------------------------------------ signs
local function penSign(plot: Model)
	local board = plot:FindFirstChild("SignBoard")
	local bb = board and board:FindFirstChild("PenSign") :: BillboardGui?
	if not bb then
		return
	end
	local nameL = bb:FindFirstChild("Name") :: TextLabel?
	local incL = bb:FindFirstChild("Income") :: TextLabel?
	if not nameL then
		nameL = UI.label({ Name = "Name", Size = UDim2.new(1, 0, 0.45, 0), Parent = bb, Stroke = 3 })
		incL = UI.label({ Name = "Income", TextColor3 = Color3.fromRGB(120, 255, 120), Size = UDim2.new(1, 0, 0.55, 0), Position = UDim2.fromScale(0, 0.45), Parent = bb, Stroke = 3 })
	end
	local owner = plot:GetAttribute("Owner") :: number? or 0
	if owner == 0 then
		(nameL :: TextLabel).Text = "Empty Pen";
		(incL :: TextLabel).Text = ""
	else
		local mine = owner == player.UserId;
		(nameL :: TextLabel).Text = (mine and "YOUR PEN" or ((plot:GetAttribute("OwnerName") :: string? or "?") .. "'s Pen"));
		(incL :: TextLabel).Text = Util.money(plot:GetAttribute("Income") :: number? or 0) .. "/s"
	end
end

local function stationSigns()
	local d = ctx.State.data
	local gym = workspace:FindFirstChild("Gym")
	if not d or not gym then
		return
	end
	for _, m in gym:GetChildren() do
		local id = m:GetAttribute("Station")
		local pp = m:FindFirstChild("Prompt")
		local bb = pp and pp:FindFirstChild("StationSign") :: BillboardGui?
		if id and bb then
			local g = Config.GymById[id]
			local tier = d.gym[id] or 0
			local l = bb:FindFirstChild("L") :: TextLabel? or UI.label({ Name = "L", Size = UDim2.fromScale(1, 1), Parent = bb, Stroke = 3 })
			if tier == 0 then
				l.Text = g.name .. "\nLOCKED · " .. Util.money(g.unlock)
				l.TextColor3 = Color3.fromRGB(255, 140, 140)
			else
				l.Text = g.name .. "\n" .. Config.GymTiers[tier] .. " · +" .. Util.fmt(Util.gymPower(g.index, tier)) .. "/rep"
				l.TextColor3 = Config.GymTierColors[tier]:Lerp(Color3.new(1, 1, 1), 0.3)
			end
		end
	end
end

-- ------------------------------------------------------------------ per-player gym tiers
-- Every station is drawn in YOUR equipment tier: the server's Wood "Visual" is hidden locally and a
-- clone of <Station>_<Tier> from ReplicatedStorage.GymMeshes takes its place (same footprint, all
-- tiers share one layout). Upgrading swaps it on the spot with a burst.
local MESH = { BenchPress = "BenchPress", Curls = "Dumbbells", DipBars = "DipBars", ShoulderPress = "ShoulderPress" }
local shownTier: { [Model]: number } = {}
local function setLocalHidden(model: Instance, hidden: boolean)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end
local function refreshGymTiers()
	local d = ctx.State.data
	local gym = workspace:FindFirstChild("Gym")
	local meshes = ReplicatedStorage:FindFirstChild("GymMeshes")
	if not d or not gym or not meshes then
		return
	end
	for _, m in gym:GetChildren() do
		local id = m:GetAttribute("Station")
		local visual = m:FindFirstChild("Visual") :: Model?
		if not id or not visual then
			continue
		end
		local tier = math.max(1, d.gym[id] or 0)
		if shownTier[m] == tier then
			continue
		end
		local upgraded = shownTier[m] ~= nil and tier > shownTier[m]
		shownTier[m] = tier
		restoreProps(m)
		local old = m:FindFirstChild("LocalVisual")
		if old then
			old:Destroy()
		end
		local tpl = meshes:FindFirstChild(MESH[id] .. "_" .. Config.GymTiers[tier])
		if tier == 1 or not tpl then
			setLocalHidden(visual, false)
		else
			local c = tpl:Clone()
			c.Name = "LocalVisual"
			c:ScaleTo(visual:GetScale())
			local cf1 = visual:GetBoundingBox()
			local cf2 = c:GetBoundingBox()
			c:PivotTo(cf1 * cf2:ToObjectSpace(c:GetPivot()))
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored = true
				end
			end
			c.Parent = m
			setLocalHidden(visual, true)
		end
		if upgraded then
			local at = (visual:GetBoundingBox()).Position
			UI.play("levelup", 1.1, 0.6)
			local fx = Instance.new("Part")
			fx.Anchored, fx.CanCollide, fx.CanQuery, fx.Transparency = true, false, false, 1
			fx.Position = at
			fx.Parent = workspace
			local pe = Instance.new("ParticleEmitter")
			pe.Rate = 0
			pe.Speed = NumberRange.new(8, 16)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Size = NumberSequence.new(0.9, 0)
			pe.LightEmission = 1
			pe.Color = ColorSequence.new(Config.GymTierColors[tier])
			pe.Parent = fx
			pe:Emit(40)
			task.delay(2, function()
				fx:Destroy()
			end)
		end
	end
end

-- ------------------------------------------------------------------ prompts
local function onPrompt(prompt: ProximityPrompt)
	local use = prompt:GetAttribute("Use") :: string?
	if not use or ctx.Throw.busy then
		return
	end
	if use == "ToyShop" then
		ctx.Panels.open("Toys")
	elseif use == "RobuxShop" then
		ctx.Panels.open("Special")
	elseif use == "Index" then
		ctx.Panels.open("Index")
	elseif use == "PenUpgrade" then
		ctx.Panels.open("Animals")
	elseif use == "SellShack" then
		local d = ctx.State.data
		local n, total = 0, 0
		for _, r in (d and d.animals or {}) do
			if not r.lk and not r.eq then
				n += 1
				total += Util.income(r) * Config.SellSeconds
			end
		end
		if n == 0 then
			ctx.HUD.toast("Nothing to sell! Penned and locked animals are kept.", "info")
		else
			ctx.Panels.confirm(string.format("Sell %d animal%s for %s?\n(penned and locked ones are kept)", n, n == 1 and "" or "s", Util.money(total)), "SELL", function()
				Remotes.SellShack:FireServer()
			end)
		end
	elseif use:sub(1, 4) == "Gym:" then
		local id = use:sub(5)
		local d = ctx.State.data
		if d and (d.gym[id] or 0) >= 1 and not ctx.Gym.active then
			Remotes.GymStart:FireServer(id)
		else
			ctx.Panels.open("Station", id)
		end
	end
end

-- Onboarding nudges: after the first throw, point at the next useful thing (one at a time).
World.nudge = nil :: { text: string, part: BasePart }?
local function pickNudge(): any
	local d = ctx.State.data
	if not d or ctx.Throw.busy or ctx.Gym.active then
		return nil
	end
	if d.firstThrow then
		local pad = workspace:FindFirstChild("ThrowPad")
		local base = pad and (pad:IsA("BasePart") and pad or pad:FindFirstChildWhichIsA("BasePart", true))
		return base and { text = "Go to the pad!", part = base } or nil
	end
	local gym = workspace:FindFirstChild("Gym")
	if (d.reps or 0) == 0 and (d.throws or 0) >= 3 and gym then
		for _, m in gym:GetChildren() do
			if m:GetAttribute("Station") == "BenchPress" and m:FindFirstChild("Prompt") then
				return { text = "Train at the GYM!", part = m.Prompt }
			end
		end
	end
	local nextToy = Config.Toys[d.toy + 1]
	local shop = workspace:FindFirstChild("ToyShop")
	if nextToy and not d.toys[d.toy + 1] and d.cash >= nextToy.price and shop and shop:FindFirstChild("Counter") then
		return { text = "Buy the " .. nextToy.name .. "!", part = shop.Counter }
	end
	local spare = 0
	for _, r in d.animals do
		if not r.eq and not r.lk then
			spare += 1
		end
	end
	local shack = workspace:FindFirstChild("SellShack")
	if spare >= 25 and shack and shack:FindFirstChild("Counter") then
		return { text = "Sell extra animals!", part = shack.Counter }
	end
	local eq = 0
	for _, r in d.animals do
		if r.eq then
			eq += 1
		end
	end
	local plot = d.plot and workspace:FindFirstChild("Plots") and workspace.Plots:FindFirstChild(d.plot)
	local pad = plot and plot:FindFirstChild("UpgradePad") :: BasePart?
	if pad and eq >= d.pen and #d.animals > d.pen and d.pen < Config.Pen.maxSlots and d.cash >= Config.penSlotCost(d.pen) then
		return { text = "Upgrade your pen!", part = pad }
	end
	return nil
end

local function nudges()
	local arrow = UI.new("BillboardGui", { Size = UDim2.fromOffset(120, 120), StudsOffsetWorldSpace = Vector3.new(0, 9, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
	-- bouncing guide marker over the target: the chevron icon if uploaded, else a drawn down-arrow (never an emoji)
	local icon: GuiObject = UI.iconImage(arrow, "Chevron", UDim2.fromScale(1, 1), UDim2.new()) or UI.label({ Text = "V", TextColor3 = Color3.fromRGB(255, 215, 60), Size = UDim2.fromScale(1, 1), Parent = arrow, Stroke = 5 })
	-- Chevron trail: glowing chevrons leave the player's chest, drop to the ground and scroll toward the target.
	-- Kids don't read; "go there" has to be shown. Two neon arms per chevron; client-only, no collisions.
	local trail = Instance.new("Folder")
	trail.Name = "GuideChevrons"
	trail.Parent = workspace
	local SPACING, COUNT = 4.5, 16
	local chevrons: { { a: BasePart, b: BasePart } } = {}
	for _ = 1, COUNT do
		local arms = {}
		for _ = 1, 2 do
			local p = Instance.new("Part")
			p.Size = Vector3.new(0.7, 0.25, 2.6)
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 215, 60)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Transparency = 1
			p.Parent = trail
			table.insert(arms, p)
		end
		table.insert(chevrons, { a = arms[1], b = arms[2] })
	end
	local guide: { to: Vector3 }? = nil
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local g = nil
		if guide and hrp then
			-- start point follows the player every frame (the picker only runs twice a second)
			g = { from = hrp.Position + Vector3.new(0, 0.6, 0), to = guide.to, feetY = hrp.Position.Y - hrp.Size.Y / 2 - (hum and hum.HipHeight or 2) }
		end
		for i, c in chevrons do
			local shown = false
			if g then
				local flat = Vector3.new(g.to.X - g.from.X, 0, g.to.Z - g.from.Z)
				local len = flat.Magnitude
				local dist = (now * 6) % SPACING + (i - 1) * SPACING + 1.5
				if len > 8 and dist < len - 3 then
					local dir = flat.Unit
					-- from chest height down to just above the ground over the first 7 studs
					local y = g.from.Y + (g.feetY + 0.45 - g.from.Y) * math.min(1, dist / 7)
					local at = Vector3.new(g.from.X, 0, g.from.Z) + dir * dist + Vector3.new(0, y, 0)
					local cf = CFrame.lookAt(at, at + dir)
					-- arms meet at the front (tip toward the target), spread out behind: a ">" pointing the way
					c.a.CFrame = cf * CFrame.new(0.78, 0, 0.78) * CFrame.Angles(0, math.rad(45), 0)
					c.b.CFrame = cf * CFrame.new(-0.78, 0, 0.78) * CFrame.Angles(0, math.rad(-45), 0)
					-- fade in near the player, out near the target, gentle pulse along the trail
					local fade = math.min(1, (dist - 1.5) / 3, (len - 3 - dist) / 4)
					local tr = 1 - math.clamp(fade, 0, 1) * (0.92 + 0.08 * math.sin(now * 6 - dist * 0.5))
					c.a.Transparency, c.b.Transparency = tr, tr
					shown = true
				end
			end
			if not shown and c.a.Transparency < 1 then
				c.a.Transparency, c.b.Transparency = 1, 1
			end
		end
	end)
	local t = 0
	while true do
		task.wait(0.5)
		t += 1
		local n = pickNudge()
		World.nudge = n
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if n and hrp then
			arrow.Adornee = n.part
			local far = (hrp.Position - n.part.Position).Magnitude > 14
			arrow.Enabled = far
			-- chevrons from the chest to the target; gone once you're standing there
			guide = far and { to = n.part.Position } or nil
			UI.tween(icon, 0.25, { Position = UDim2.fromOffset(0, t % 2 == 0 and 14 or 0) }, Enum.EasingStyle.Sine)
		else
			arrow.Enabled = false
			guide = nil
		end
	end
end

-- Letter-block culling: Roblox only draws so many SurfaceGuis, and the map has ~1,200 letter faces.
-- Keep only the nearest ones (<= MAX_ON within RADIUS of the camera) enabled so the budget goes to what
-- the player can actually see (without this the hub's TOYBOX walls never got drawn).
local function letterCulling()
	local RADIUS, MAX_ON = 140, 220
	local list: { { sg: SurfaceGui, part: BasePart } } = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("SurfaceGui") and d.Parent and d.Parent:IsA("BasePart") and (d.Parent.Name == "Block" or d.Parent.Name == "GateBlock") then
			table.insert(list, { sg = d, part = d.Parent :: BasePart })
		end
	end
	while true do
		local cam = workspace.CurrentCamera.CFrame.Position
		local near = {}
		for _, e in list do
			local dist = (e.part.Position - cam).Magnitude
			if dist < RADIUS then
				table.insert(near, { e = e, d = dist })
			end
		end
		table.sort(near, function(a, b)
			return a.d < b.d
		end)
		local want = {}
		for i = 1, math.min(MAX_ON, #near) do
			want[near[i].e] = true
		end
		for _, e in list do
			local on = want[e] == true
			if e.sg.Enabled ~= on then
				e.sg.Enabled = on
			end
		end
		task.wait(0.4)
	end
end

-- Server goal board (client-built, decorative): progress toward the next shared x2 luck reward.
local function goalBoard()
	local old = workspace:FindFirstChild("GoalBoard")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "GoalBoard"
	-- on the walk from the hub to the throw pad: the goal is about catching, so it lives where you throw
	local pad = Config.World.throwPad
	local base = CFrame.lookAt(Vector3.new(22, 0, pad.Z - 20), Vector3.new(0, 0, pad.Z - 52)) -- faces the hub path to the pad
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Anchored, p.Material = name, size, cf, color, true, Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	for _, sx in { -1, 1 } do
		part("Leg", Vector3.new(1.2, 6, 1.2), base * CFrame.new(sx * 6.5, 3, 0), Color3.fromRGB(250, 250, 250))
	end
	local board = part("BoardPart", Vector3.new(15, 16, 1), base * CFrame.new(0, 13, 0), Color3.fromRGB(40, 170, 120))
	m.Parent = workspace
	local sg = UI.new("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 24, LightInfluence = 0, MaxDistance = 160, Parent = board })
	local bg = UI.new("Frame", { Size = UDim2.new(1, -24, 1, -24), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = UI.Colors.panel, Parent = sg }, { UI.corner(18), UI.stroke(5) })
	local head = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bg }, { UI.corner(18), UI.gradient(Color3.fromRGB(90, 230, 160), Color3.fromRGB(30, 150, 100)) })
	UI.stripes(head)
	UI.iconImage(head, "Luck", UDim2.fromOffset(56, 56), UDim2.fromOffset(12, 7))
	UI.label({ Text = "SERVER GOAL", Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Parent = head, Stroke = 4 })
	local what = UI.label({ Text = "", Size = UDim2.new(1, -30, 0, 90), Position = UDim2.fromOffset(15, 84), Parent = bg, Stroke = 3 })
	local bar = UI.progressBar(bg, UDim2.new(1, -40, 0, 46), UDim2.fromOffset(20, 186), Color3.fromRGB(60, 210, 140))
	local reward = UI.label({ Text = "", TextColor3 = UI.Colors.yellow, Size = UDim2.new(1, -30, 0, 70), Position = UDim2.fromOffset(15, 246), Parent = bg, Stroke = 3 })
	local active = UI.label({ Text = "", TextColor3 = Color3.fromRGB(120, 255, 180), Size = UDim2.new(1, -30, 0, 60), Position = UDim2.fromOffset(15, 316), Parent = bg, Stroke = 3 })
	local function update()
		local n = (workspace:GetAttribute("GoalCount") :: number?) or 0
		local t = (workspace:GetAttribute("GoalTarget") :: number?) or Config.ServerGoal.targets[1]
		what.Text = "Catch " .. t .. " animals together!"
		bar.set(n / t, n .. " / " .. t)
		reward.Text = "Reward: x" .. Config.ServerGoal.luck .. " luck for EVERYONE, " .. math.floor(Config.ServerGoal.seconds / 60) .. " min"
		local left = ((workspace:GetAttribute("GoalLuckUntil") :: number?) or 0) - workspace:GetServerTimeNow()
		active.Text = left > 0 and ("ACTIVE NOW!  " .. Util.time(left)) or ""
	end
	update()
	-- goal reached: fireworks over the pad and the hub for everyone, so the shared goal is something you SEE happen
	local lastUntil = (workspace:GetAttribute("GoalLuckUntil") :: number?) or 0
	workspace:GetAttributeChangedSignal("GoalLuckUntil"):Connect(function()
		local u = (workspace:GetAttribute("GoalLuckUntil") :: number?) or 0
		local fresh = u > lastUntil and u > workspace:GetServerTimeNow()
		lastUntil = u
		if not fresh then
			return
		end
		UI.play("fanfare", 1, 0.6)
		local cols = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 220, 80), Color3.fromRGB(90, 220, 255), Color3.fromRGB(150, 255, 120), Color3.fromRGB(220, 120, 255) }
		for i = 1, 8 do
			task.delay(i * 0.28, function()
				-- most bursts go off over the lane ahead of the pad (where everyone throwing is looking), a few over the hub
				local at = i <= 5 and Vector3.new(math.random(-28, 28), math.random(16, 28), pad.Z + math.random(35, 85))
					or Vector3.new(math.random(-45, 45), math.random(28, 42), pad.Z + math.random(-110, -50))
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
				p.Size = Vector3.new(0.2, 0.2, 0.2)
				p.Position = at
				local c = cols[(i - 1) % #cols + 1]
				local pe = Instance.new("ParticleEmitter")
				pe.Rate = 0
				pe.Speed = NumberRange.new(26, 40)
				pe.SpreadAngle = Vector2.new(180, 180)
				pe.Drag = 3
				pe.Acceleration = Vector3.new(0, -8, 0)
				pe.Lifetime = NumberRange.new(1, 1.6)
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.2), NumberSequenceKeypoint.new(0.6, 2), NumberSequenceKeypoint.new(1, 0) })
				pe.Color = ColorSequence.new(c, c:Lerp(Color3.new(1, 1, 1), 0.6))
				pe.LightEmission = 1
				pe.Parent = p
				p.Parent = workspace
				pe:Emit(90)
				UI.play("pop", 0.8 + i * 0.06, 0.45)
				task.delay(2, function()
					p:Destroy()
				end)
			end)
		end
		UI.pop(active, 1.4)
		update()
	end)
	workspace:GetAttributeChangedSignal("GoalCount"):Connect(update)
	workspace:GetAttributeChangedSignal("GoalTarget"):Connect(update)
	task.spawn(function()
		while board.Parent do
			task.wait(1)
			update()
		end
	end)
end

-- Zone of the Day sign above the throw pad (server sets workspace.ZoneOfDay)
local function zoneOfDaySign()
	local pad = workspace:WaitForChild("ThrowPad", 10)
	local part = pad and pad:FindFirstChild("Pad") :: BasePart?
	if not part then
		return
	end
	local bb = UI.new("BillboardGui", { Size = UDim2.fromScale(26, 3.2), StudsOffsetWorldSpace = Vector3.new(0, 18.2, 5.6), LightInfluence = 0, MaxDistance = 220, Parent = part })
	local l = UI.label({ Text = "", TextColor3 = UI.Colors.yellow, Size = UDim2.fromScale(1, 1), Parent = bb, Stroke = 3 })
	local function update()
		local z = workspace:GetAttribute("ZoneOfDay") :: number?
		l.Text = z and Config.Zones[z] and ("Zone of the Day: " .. Config.Zones[z].name .. " (+" .. math.floor((Config.Daily.zoneLuck - 1) * 100) .. "% luck)") or ""
	end
	update()
	workspace:GetAttributeChangedSignal("ZoneOfDay"):Connect(update)
end

-- first-throw guide: a bouncing arrow over the pad until the first throw
local function guide()
	local pad = workspace:WaitForChild("ThrowPad", 10)
	local part = pad and pad:FindFirstChild("Pad") :: BasePart?
	if not part then
		return
	end
	local bb = UI.new("BillboardGui", { Size = UDim2.fromOffset(160, 160), StudsOffsetWorldSpace = Vector3.new(0, 9, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, Parent = part })
	local arrow: GuiObject = UI.iconImage(bb, "Chevron", UDim2.fromScale(1, 0.7), UDim2.new()) or UI.label({ Text = "V", TextColor3 = Color3.fromRGB(255, 215, 60), Size = UDim2.fromScale(1, 0.7), Parent = bb, Stroke = 5 })
	UI.label({ Text = "THROW HERE!", TextColor3 = UI.Colors.yellow, Size = UDim2.fromScale(1, 0.3), Position = UDim2.fromScale(0, 0.7), Parent = bb })
	task.spawn(function()
		while bb.Parent do
			local d = ctx.State.data
			bb.Enabled = d ~= nil and d.firstThrow == true
			UI.tween(arrow, 0.4, { Position = UDim2.fromOffset(0, 18) }, Enum.EasingStyle.Sine)
			task.wait(0.4)
			UI.tween(arrow, 0.4, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Sine)
			task.wait(0.4)
		end
	end)
end

function World.init(c)
	ctx = c
	UI = c.UI
end

function World.start()
	for _, m in CollectionService:GetTagged("PenAnimal") do
		addWalker(m)
	end
	CollectionService:GetInstanceAddedSignal("PenAnimal"):Connect(addWalker)
	RunService.PreSimulation:Connect(function(dt)
		stepPoses(dt)
		stepWalkers(dt)
	end)
	ProximityPromptService.PromptTriggered:Connect(onPrompt)
	ctx.State.Changed.Event:Connect(refreshGymTiers)
	task.spawn(function()
		local plots = workspace:WaitForChild("Plots")
		while true do
			for _, plot in plots:GetChildren() do
				if plot:IsA("Model") then
					penSign(plot)
				end
			end
			stationSigns()
			task.wait(1)
		end
	end)
	task.spawn(guide)
	task.spawn(zoneOfDaySign)
	task.spawn(goalBoard)
	-- landmark moving parts (windmill sails, radar dish): models with a Spin attribute (rad/s) turn about their pivot's
	-- Z axis (or Y with SpinAxis = "Y"); list refreshed every few seconds because the map streams in and out
	task.spawn(function()
		local spinners: { Model } = {}
		local lastScan = -100
		RunService.Heartbeat:Connect(function(dt)
			if os.clock() - lastScan > 3 then
				lastScan = os.clock()
				spinners = CollectionService:GetTagged("Spinner") :: any -- streamed-in ones only
			end
			local cam = workspace.CurrentCamera.CFrame.Position
			for _, mdl in spinners do
				if mdl.Parent and (mdl.WorldPivot.Position - cam).Magnitude < 500 then
					local rate = (mdl:GetAttribute("Spin") :: number) * math.min(dt, 0.1)
					local axis = mdl:GetAttribute("SpinAxis") == "Y" and CFrame.Angles(0, rate, 0) or CFrame.Angles(0, 0, rate)
					mdl:PivotTo(mdl:GetPivot() * axis)
				end
			end
		end)
	end)
	-- station signs float 10 studs up: right under one (training, or walking past) it covers the top of the
	-- screen, so a sign hides while the camera is within 16 studs of its station
	task.spawn(function()
		local cam = workspace.CurrentCamera
		while true do
			task.wait(0.25)
			local gym = workspace:FindFirstChild("Gym")
			if gym then
				for _, m in gym:GetChildren() do
					local pp = m:FindFirstChild("Prompt") :: BasePart?
					local bb = pp and pp:FindFirstChild("StationSign") :: BillboardGui?
					if pp and bb then
						bb.Enabled = (cam.CFrame.Position - pp.Position).Magnitude > 16
					end
				end
			end
		end
	end)
	task.spawn(letterCulling)
	task.spawn(nudges)
end

return World
