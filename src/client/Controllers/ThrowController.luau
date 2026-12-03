--!strict
-- ThrowController: meter -> throw -> toy flight -> animal-POV run-up -> reveal.
-- All outcomes come from the server (ThrowResult); this only stages the show.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local PlayerAnim = require(ReplicatedStorage.Shared.PlayerAnim)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Throw = {}
local ctx: any
local UI: any
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
Throw.skip = false
local stateName = "idle" -- idle | waiting | meter | show
local meterT0 = 0
local meterGui: Frame
local marker: Frame
local cine: ScreenGui
local W = Config.World
-- the lane ends in a wall at the last zone's far edge: toys (visually) land short of it so the run-up and reveal
-- stay inside the lane; the distance shown is still the real one
local LANE_END = W.throwLineZ + W.zoneLength * #Config.Zones
local function landZ(dist: number): number
	return math.min(W.throwLineZ + dist, LANE_END - 45)
end

local HOOVES = { Pony = true, Goat = true, Deer = true, Moose = true, Gazelle = true, Zebra = true, Giraffe = true, Reindeer = true, ObsidianRam = true, CrystalUnicorn = true }
local function stepSound(a: any, scale: number): (string, number)
	if a.body == "flyer" then
		return "stepWings", 0.18
	elseif a.body == "bird" then
		return "stepWaddle", 0.22
	elseif a.len * scale >= 4.5 or (a.f and a.f.chunky) then
		return "stepHeavy", 0.5
	elseif HOOVES[a.id] then
		return "stepHooves", 0.24
	end
	return "stepPaws", 0.17
end

local function nearPad(): boolean
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return false
	end
	return Vector3.new(hrp.Position.X - W.throwPad.X, 0, hrp.Position.Z - W.throwPad.Z).Magnitude <= W.throwPadRadius + 2
end

-- ------------------------------------------------------------------ meter
local function showMeter(v: boolean)
	meterGui.Visible = v
	if v then
		UI.popIn(meterGui)
	end
end

function Throw.press()
	if stateName == "idle" then
		if not nearPad() then
			ctx.HUD.toast("Stand on the pad!", "error")
			return
		end
		stateName = "waiting"
		Remotes.ThrowBegin:FireServer()
		task.delay(2, function()
			if stateName == "waiting" then
				stateName = "idle"
			end
		end)
	elseif stateName == "meter" then
		local phase = Util.meterPhase(workspace:GetServerTimeNow() - meterT0)
		-- face down the lane so the throw animation sends the toy where it lands
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(0, 0, 1))
		end
		Remotes.ThrowRelease:FireServer(phase)
		stateName = "show"
		Throw.windupDone = false
		task.spawn(Throw.windupShot)
		local q = phase >= 1 - Config.Throw.perfectWindow and "PERFECT!" or phase > 0.75 and "GREAT!" or phase > 0.45 and "GOOD" or "BAD"
		local col = q == "PERFECT!" and UI.Colors.yellow or q == "GREAT!" and UI.Colors.green or q == "GOOD" and UI.Colors.blue or UI.Colors.red
		UI.floatText(Throw.layer, q, UDim2.new(0.5, 0, 0.7, 0), col)
		if q == "PERFECT!" then
			UI.play("levelup", 1.2, 0.5)
		end
		task.delay(0.15, function()
			showMeter(false)
		end)
		task.delay(Config.Throw.resolveTimeout, function()
			if stateName == "show" and not Throw.busy then
				stateName = "idle"
			end
		end)
	end
end

-- ------------------------------------------------------------------ toy
local function makeToy(toyIndex: number, trail: number): BasePart
	local t = Config.Toys[toyIndex]
	local toy = Instance.new("Part")
	toy.Name = "Toy"
	toy.Shape = Enum.PartType.Ball
	toy.Size = Vector3.new(1.3, 1.3, 1.3)
	toy.Color = t.color
	toy.Material = toyIndex >= 8 and Enum.Material.Neon or Enum.Material.SmoothPlastic
	toy.Anchored = true
	toy.CanCollide = false
	toy.CanQuery = false
	-- Codex toy mesh (a Model of MeshParts): weld it to an invisible root so moving the root moves the toy
	local meshes = ReplicatedStorage:FindFirstChild("ToyMeshes")
	local tpl = meshes and meshes:FindFirstChild(t.id)
	if tpl and tpl:IsA("Model") then
		local model = tpl:Clone()
		local _, raw = model:GetBoundingBox()
		model:ScaleTo(math.max(1, 1.6 / math.max(raw.X, raw.Y, raw.Z)))
		local cf, size = model:GetBoundingBox()
		toy.Transparency = 1
		toy.Size = size
		toy.CFrame = cf
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = false
				p.CanCollide = false
				p.CanQuery = false
				p.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = toy, p
				w.Parent = p
			end
		end
		model.Parent = toy
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.5, 0)
	a0.Parent = toy
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.5, 0)
	a1.Parent = toy
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = trail > 0 and 0.9 or 0.35
	tr.LightEmission = trail > 0 and 0.8 or 0.2
	tr.Color = ColorSequence.new(trail > 0 and Config.Zones[trail].trailColor or Color3.new(1, 1, 1))
	tr.Transparency = NumberSequence.new(trail > 0 and 0.1 or 0.6, 1)
	tr.WidthScale = NumberSequence.new(1, 0)
	tr.Parent = toy
	if trail > 0 then
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 40
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Speed = NumberRange.new(1, 3)
		pe.Size = NumberSequence.new(0.5, 0)
		pe.Color = ColorSequence.new(Config.Zones[trail].trailColor)
		pe.LightEmission = 1
		pe.Parent = toy
	end
	toy.Parent = workspace
	return toy
end

-- PERFECT streak flames: extra fire on the toy from the 3rd PERFECT in a row
local function flame(toy: BasePart, streak: number)
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 45 + math.min(streak, 10) * 10
	pe.Lifetime = NumberRange.new(0.25, 0.5)
	pe.Speed = NumberRange.new(0.5, 2)
	pe.SpreadAngle = Vector2.new(40, 40)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(0.5, 1.4), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 80, 30))
	pe.LightEmission = 1
	pe.Parent = toy
end

-- Cutscenes own the screen: hide the thumbstick/jump button and stop the character walking off mid-throw.
local controls: any = nil
local function cinematic(on: boolean)
	pcall(function()
		game:GetService("GuiService").TouchControlsEnabled = not on
	end)
	if not controls then
		local ok, pm = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5) :: ModuleScript)
		end)
		controls = ok and pm and pm:GetControls() or false
	end
	if controls then
		if on then
			controls:Disable()
		else
			controls:Enable()
		end
	end
end

-- Back to the gameplay camera without a hard cut: a short eased glide when the camera is close, or a quick dip
-- through the tint when it is far down the lane (gliding 4k studs would fly over unloaded ground).
local function handBack(char: Model?)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local home = Throw.homeCF
	if hrp and home and Throw.homePos then
		local want = home + (hrp.Position - Throw.homePos)
		local far = (camera.CFrame.Position - want.Position).Magnitude > 160
		local tint = cine:FindFirstChild("Tint") :: Frame
		if far then
			tint.BackgroundColor3 = Color3.new(0, 0, 0)
			UI.tween(tint, 0.14, { BackgroundTransparency = 0 })
			task.wait(0.15)
			camera.CFrame = want
			camera.FieldOfView = 70
			UI.tween(tint, 0.3, { BackgroundTransparency = 1 })
		elseif not UI.calmMotion() then
			local from, fov0, t0 = camera.CFrame, camera.FieldOfView, os.clock()
			while true do
				local k = math.min(1, (os.clock() - t0) / 0.45)
				local e = 1 - (1 - k) ^ 3
				camera.CFrame = from:Lerp(want, e)
				camera.FieldOfView = fov0 + (70 - fov0) * e
				if k >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
		end
	end
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
	if hum then
		camera.CameraSubject = hum
	end
	cinematic(false)
end

local function handPos(char: Model?): Vector3
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("HumanoidRootPart")) :: BasePart?
	return hand and hand.Position or Vector3.new(0, 4, W.throwPad.Z)
end

local function arc(a: Vector3, b: Vector3, h: number, t: number): Vector3
	return a:Lerp(b, t) + Vector3.new(0, h * 4 * t * (1 - t), 0)
end

-- How each toy flies: balls roll, discs spin flat, the boomerang curves out and back, the rocket flies nose-first.
local STYLE: { [string]: string } = {
	SqueakyBall = "roll", GalaxyBall = "roll", StarlightBall = "roll", PrismOrb = "roll",
	FlyingDisc = "disc", ChewRing = "disc", RocketDisc = "disc", AuroraRing = "disc",
	BambooBoomerang = "boomerang", MoonRocket = "rocket",
}
local function styleOf(toyIndex: number): string
	local t = Config.Toys[toyIndex]
	return t and STYLE[t.id] or "tumble"
end
-- position along the flight (the boomerang swings 10 studs out to one side and back; it still lands on target)
local function flightPos(style: string, a: Vector3, b: Vector3, h: number, k: number): Vector3
	local p = arc(a, b, h, k)
	if style == "boomerang" then
		p += Vector3.new(math.sin(k * math.pi) * 10, 0, 0)
	end
	return p
end
local function flightCF(style: string, pos: Vector3, vel: Vector3, k: number): CFrame
	if style == "roll" then
		return CFrame.new(pos) * CFrame.Angles(-k * 26, 0, 0) -- forward roll
	elseif style == "disc" then
		return CFrame.new(pos) * CFrame.Angles(0.25, k * 48, 0) -- flat spin, slight tilt
	elseif style == "boomerang" then
		return CFrame.new(pos) * CFrame.Angles(0.15, k * 60, 0)
	elseif style == "rocket" and vel.Magnitude > 1e-3 then
		return CFrame.lookAt(pos, pos + vel) * CFrame.Angles(-math.pi / 2, k * 8, 0) -- nose (+Y) along the path
	end
	return CFrame.new(pos) * CFrame.Angles(k * 20, k * 9, 0) -- tumble
end
local function rocketFlame(toy: BasePart)
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, -toy.Size.Y / 2, 0)
	at.Parent = toy
	local pe = Instance.new("ParticleEmitter")
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Rate = 70
	pe.Lifetime = NumberRange.new(0.2, 0.4)
	pe.Speed = NumberRange.new(4, 8)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 90, 40))
	pe.LightEmission = 1
	pe.Parent = at
end

local function burst(pos: Vector3, color: Color3, n: number)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Speed = NumberRange.new(6, 14)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Size = NumberSequence.new(1.1, 0)
	pe.Color = ColorSequence.new(color)
	pe.Acceleration = Vector3.new(0, -25, 0)
	pe.Parent = p
	pe:Emit(n)
	task.delay(1.5, function()
		p:Destroy()
	end)
end

-- ------------------------------------------------------------------ cinematic UI
local function letterbox(on: boolean, size: number?)
	for _, n in { "Top", "Bottom" } do
		local bar = cine:FindFirstChild(n) :: Frame
		UI.tween(bar, 0.35, { Size = UDim2.new(1, 0, on and (size or 0.1) or 0, 0) })
	end
end

-- Throw cutscene, shot 1 (wind-up): letterbox in, HUD away, camera swings to a low front-side angle on the player
-- and pushes in slowly while the Blender throw winds up. play() takes over at the release frame (Throw.windupDone),
-- whipping the camera from here to chase the toy. If the server never answers, everything is restored.
function Throw.windupShot()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	ctx.HUD.setVisible(false)
	letterbox(true, 0.12)
	-- where the gameplay camera was, relative to the player: the cutscene hands back to exactly this view
	Throw.homeCF, Throw.homePos = camera.CFrame, hrp.Position
	cinematic(true)
	camera.CameraType = Enum.CameraType.Scriptable
	local from = camera.CFrame
	local fov0 = camera.FieldOfView
	local t0 = os.clock()
	local hold = PlayerAnim.ThrowRelease + 0.35
	local last = os.clock()
	local cur = from
	while not Throw.windupDone do
		local e = os.clock() - t0
		if e > 2.5 then
			break -- no result came back: give the camera back below
		end
		local now = os.clock()
		local dt = math.min(0.1, now - last)
		last = now
		local k = math.clamp(e / hold, 0, 1)
		local ease = k * k * (3 - 2 * k)
		-- character faces +Z; camera sits front-right, low, and dollies in as the arm winds back
		local base = hrp.CFrame
		-- wide enough to keep the whole body (stride + wind-up) in frame, aimed at the hips
		local offset = Vector3.new(9.5 - 2 * ease, 1.2 + 0.5 * ease, -(13 - 3 * ease))
		local look = base.Position + Vector3.new(0, 0.3, 0) + base.LookVector * (1.5 + ease)
		local want = CFrame.lookAt(base:PointToWorldSpace(offset), look)
		cur = cur:Lerp(want, 1 - math.exp(-9 * dt)) -- swing in from the gameplay camera, then track
		camera.CFrame = cur
		camera.FieldOfView = fov0 + (58 - fov0) * math.min(1, e / 0.35) - 4 * ease
		RunService.RenderStepped:Wait()
	end
	if not Throw.windupDone and not Throw.busy then
		letterbox(false)
		handBack(char)
		ctx.HUD.setVisible(true)
	end
end

local function banner(res: any)
	local b = Config.Banners[res.banner]
	local f = UI.new("Frame", { Size = UDim2.fromOffset(620, 170), Position = UDim2.new(0.5, 0, 0, -200), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = Throw.layer }, { UI.corner(22), UI.stroke(5), UI.gradient(b.color:Lerp(Color3.new(1, 1, 1), 0.35), b.color:Lerp(Color3.new(0, 0, 0), 0.15)) })
	local clover = UI.icon(f, "LuckyPaw", "⭐", UDim2.fromOffset(130, 130), UDim2.fromOffset(-50, 10))
	local ribbon = Config.UIBanners[res.banner]
	local tier: GuiObject
	if ribbon and ribbon ~= "" then
		tier = UI.new("ImageLabel", { Image = ribbon, BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 94), Position = UDim2.new(1, -260, 0, -50), Rotation = 8, ScaleType = Enum.ScaleType.Fit, Parent = f })
	else
		tier = UI.label({ Text = b.text, TextColor3 = Color3.fromRGB(255, 255, 255), Size = UDim2.fromOffset(330, 44), Position = UDim2.new(1, -300, 0, -24), Rotation = 8, Parent = f, Stroke = 4 })
	end
	UI.label({ Text = "YOU CAUGHT", Size = UDim2.new(1, -120, 0, 34), Position = UDim2.fromOffset(90, 14), Parent = f })
	UI.label({ Text = Util.richName(res.rec, true), RichText = true, Size = UDim2.new(1, -120, 0, 56), Position = UDim2.fromOffset(90, 50), Parent = f, Stroke = 4 })
	UI.label({ Name = "Odds", Text = "1 in " .. Util.fmt(res.odds), Size = UDim2.new(1, -120, 0, 44), Position = UDim2.fromOffset(90, 110), Parent = f, Stroke = 4 })
	UI.tween(f, 0.55, { Position = UDim2.new(0.5, 0, 0.1, 14) }, Enum.EasingStyle.Back)
	UI.wobble(clover, 12, 1.1)
	UI.wobble(tier, 4, 0.7)
	-- the odds line punches in a beat after the banner lands
	local oddsLbl = f:FindFirstChild("Odds") :: TextLabel?
	if oddsLbl then
		UI.pop(oddsLbl, 1.6)
	end
	return f
end

-- ---------------------------------------------------------------- reveal escalation FX
-- Tier words for the live "1 in N" counter (total odds of this catch, rarity x size x mutation).
local TIERS = {
	{ min = 10, text = "LUCKY!", color = Color3.fromRGB(255, 200, 60) },
	{ min = 100, text = "SUPER LUCKY!", color = Color3.fromRGB(110, 230, 90) },
	{ min = 1000, text = "INSANE!", color = Color3.fromRGB(80, 200, 255) },
	{ min = 10000, text = "MYTHICAL!", color = Color3.fromRGB(255, 140, 40) },
	{ min = 100000, text = "DIVINE!", color = Color3.fromRGB(120, 255, 200) },
	{ min = 1000000, text = "COSMIC!", color = Color3.fromRGB(190, 120, 255) },
}
local function tierOf(odds: number): (number, any?)
	local idx, best = 0, nil
	for i, t in TIERS do
		if odds >= t.min then
			idx, best = i, t
		end
	end
	return idx, best
end

-- A glowing rune circle on the ground: an outer ring of neon blocks, an inner ring, and a 5-point star.
-- Returns the folder and a setter for its colour; the caller spins it.
local function runeCircle(center: Vector3, radius: number): (Model, (Color3) -> ())
	local f = Instance.new("Model")
	f.Name = "RuneCircle"
	local parts: { BasePart } = {}
	local function bar(len: number, cf: CFrame, w: number)
		local p = Instance.new("Part")
		p.Size = Vector3.new(w, 0.15, len)
		p.CFrame = cf
		p.Material = Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 0.15
		p.Parent = f
		table.insert(parts, p)
	end
	local base = CFrame.new(center.X, 0.12, center.Z)
	for ring, r in { radius, radius * 0.78 } do
		local n = ring == 1 and 28 or 20
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			bar(2 * math.pi * r / n * 0.82, base * CFrame.Angles(0, a, 0) * CFrame.new(r, 0, 0), ring == 1 and 0.55 or 0.3)
		end
	end
	-- star: lines between every second point of a pentagon
	local pts = {}
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2 - math.pi / 2
		table.insert(pts, Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.78)
	end
	for i = 1, 5 do
		local a, b = pts[i], pts[(i + 1) % 5 + 1]
		local mid = (a + b) / 2
		bar((b - a).Magnitude, base * CFrame.lookAt(mid, b), 0.25)
	end
	f.WorldPivot = base
	f.Parent = workspace
	return f, function(c: Color3)
		for _, p in parts do
			p.Color = c
		end
	end
end

-- A jagged lightning bolt from the sky to near the animal (neon segments), gone in 0.25 s.
local function lightning(at: Vector3, color: Color3)
	local f = Instance.new("Folder")
	f.Name = "Bolt"
	local top = at + Vector3.new(math.random(-12, 12), 90, math.random(-12, 12))
	local prev = top
	for i = 1, 8 do
		local k = i / 8
		local nxt = top:Lerp(at, k) + (i < 8 and Vector3.new(math.random(-4, 4), 0, math.random(-4, 4)) or Vector3.zero)
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.7, 0.7, (nxt - prev).Magnitude)
		p.CFrame = CFrame.lookAt((prev + nxt) / 2, nxt)
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = f
		prev = nxt
	end
	f.Parent = workspace
	UI.play("thud", 0.55, 0.6)
	task.delay(0.25, function()
		f:Destroy()
	end)
end

-- Name typed out letter by letter with a blinking cursor ("CHICKE_"), then the full name pops.
local function typeName(label: TextLabel, name: string)
	task.spawn(function()
		for i = 1, #name do
			if not label.Parent then
				return
			end
			label.Text = string.sub(name, 1, i) .. (i < #name and "_" or "")
			if string.sub(name, i, i) ~= " " then
				UI.play("pop", 1.2 + i * 0.02, 0.25)
			end
			task.wait(0.045)
		end
		UI.pop(label, 1.25)
	end)
end

local function resultCard(res: any)
	local a = Config.AnimalById[res.rec.id]
	local rar = Config.Rarities[a.r]
	local f = UI.new("Frame", { Size = UDim2.fromOffset(560, 210), Position = UDim2.new(0.5, 0, 1, -24), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Parent = Throw.layer })
	local mods = {}
	local sz, dc = Config.Sizes[res.rec.s], Config.Decals[res.rec.d]
	if sz.name ~= "" then
		table.insert(mods, string.format('<font color="#%s">%s</font>', sz.color:ToHex(), string.upper(sz.name)))
	end
	if dc.name ~= "" then
		table.insert(mods, string.format('<font color="#%s">%s</font>', dc.color:ToHex(), string.upper(dc.name)))
	end
	UI.label({ Text = table.concat(mods, "  ·  "), RichText = true, Size = UDim2.new(1, 0, 0, 36), Parent = f })
	local nameL = UI.label({ Text = "", TextColor3 = rar.color, Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 36), Parent = f, Stroke = 5 })
	typeName(nameL, string.upper(a.name))
	UI.label({ Text = rar.name .. "  ·  " .. Util.money(res.income) .. "/s", Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 112), Parent = f, Stroke = 3 })
	UI.label({ Text = "tap to continue", TextColor3 = Color3.fromRGB(230, 230, 230), Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 162), Parent = f, Stroke = 2 })
	if res.isNew then
		local new = UI.new("Frame", { Size = UDim2.fromOffset(120, 50), Position = UDim2.new(1, -90, 0, 30), Rotation = -12, BackgroundColor3 = UI.Colors.yellow, Parent = f }, { UI.corner(10), UI.stroke(4) })
		UI.label({ Text = "NEW!", TextColor3 = UI.Colors.orange, Size = UDim2.new(1, -10, 1, -8), Position = UDim2.fromOffset(5, 4), Parent = new, Stroke = 3 })
		UI.popIn(new)
		UI.wobble(new, 7, 0.8)
	end
	UI.popIn(f)
	return f
end

-- Glowing aura for rare modifier catches: outline glow, sparkles, light beam and a shockwave ring.
local function aura(model: Model, color: Color3, strength: number): { Instance }
	local made = {}
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.OutlineColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.82
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.OutlineTransparency = 0
	h.Parent = model
	table.insert(made, h)
	local body = model:FindFirstChild("Body") :: BasePart?
	local root = model.PrimaryPart :: BasePart
	local ext = model:GetExtentsSize()
	if body then
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 25 * strength
		pe.Lifetime = NumberRange.new(0.8, 1.4)
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
		pe.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		pe.LightEmission = 1
		pe.Acceleration = Vector3.new(0, 4, 0)
		pe.Parent = body
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 18
		light.Brightness = 3
		light.Parent = body
	end
	local beam = Instance.new("Part")
	beam.Anchored, beam.CanCollide, beam.CanQuery = true, false, false
	beam.Shape = Enum.PartType.Cylinder
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.82
	beam.Size = Vector3.new(80, math.max(ext.X, ext.Z) * 0.55, math.max(ext.X, ext.Z) * 0.55)
	beam.CFrame = CFrame.new(root.Position + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beam.Parent = workspace
	table.insert(made, beam)
	local ring = Instance.new("Part")
	ring.Anchored, ring.CanCollide, ring.CanQuery = true, false, false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(root.Position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	table.insert(made, ring)
	UI.tween(ring, 0.8, { Size = Vector3.new(0.3, 40, 40), Transparency = 1 })
	task.spawn(function()
		while beam.Parent do
			UI.tween(beam, 0.5, { Transparency = 0.92 })
			UI.tween(h, 0.5, { FillTransparency = 0.92 })
			task.wait(0.5)
			if not beam.Parent then
				break
			end
			UI.tween(beam, 0.5, { Transparency = 0.78 })
			UI.tween(h, 0.5, { FillTransparency = 0.75 })
			task.wait(0.5)
		end
	end)
	return made
end

-- one-frame screen flash and a short camera shake (skipped for touch / reduced motion)
-- PERFECT throw: lightning bolts strike the screen centre and the "glass" cracks, then everything fades.
function Throw.crack()
	local layer = Throw.layer
	local holder = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40, Parent = layer })
	local cx, cy = 0.5 + (math.random() - 0.5) * 0.1, 0.42
	local function seg(x0: number, y0: number, x1: number, y1: number, w: number, color: Color3, z: number)
		local vp = (workspace.CurrentCamera :: Camera).ViewportSize
		local ax, ay, bx, by = x0 * vp.X, y0 * vp.Y, x1 * vp.X, y1 * vp.Y
		local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		UI.new("Frame", {
			Size = UDim2.fromOffset(len, w),
			Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = math.deg(math.atan2(by - ay, bx - ax)),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = z,
			Parent = holder,
		})
	end
	-- 3 jagged bolts from the top edge to the impact point
	for b = 1, 3 do
		local x, y = cx + (b - 2) * 0.22 + (math.random() - 0.5) * 0.08, 0
		for i = 1, 6 do
			local k = i / 6
			local nx = (i == 6) and cx or x + (cx - x) * (1 / (7 - i)) + (math.random() - 0.5) * 0.06
			local ny = (i == 6) and cy or cy * k + (math.random() - 0.5) * 0.03
			seg(x, y, nx, ny, 9, Color3.fromRGB(255, 240, 120), 41)
			seg(x, y, nx, ny, 3, Color3.new(1, 1, 1), 42)
			x, y = nx, ny
		end
	end
	-- cracks radiating from the impact point, each with a small branch
	for i = 1, 11 do
		local ang = (i / 11) * math.pi * 2 + (math.random() - 0.5) * 0.4
		local r1 = 0.08 + math.random() * 0.12
		local r2 = r1 + 0.1 + math.random() * 0.25
		local mx, my = cx + math.cos(ang) * r1, cy + math.sin(ang) * r1 * 1.7
		local ex, ey = cx + math.cos(ang + 0.12) * r2, cy + math.sin(ang + 0.12) * r2 * 1.7
		seg(cx, cy, mx, my, 3, Color3.new(1, 1, 1), 43)
		seg(mx, my, ex, ey, 2, Color3.new(1, 1, 1), 43)
		local bang = ang + (math.random() > 0.5 and 0.6 or -0.6)
		seg(mx, my, mx + math.cos(bang) * 0.06, my + math.sin(bang) * 0.1, 2, Color3.new(1, 1, 1), 43)
	end
	UI.play("thud", 1.9, 0.7) -- sharp crack: pitched-up thud + sparkle
	UI.play("sparkle", 0.8, 0.6)
	Throw.flash(Color3.fromRGB(255, 245, 170), 0.35, 0.25)
	Throw.shake(0.3, 0.2)
	task.delay(0.45, function()
		for _, c in holder:GetChildren() do
			UI.tween(c, 0.4, { BackgroundTransparency = 1 })
		end
		task.wait(0.45)
		holder:Destroy()
	end)
end

function Throw.flash(color: Color3, from: number, t: number)
	local tint = cine:FindFirstChild("Tint") :: Frame
	tint.BackgroundColor3 = color
	tint.BackgroundTransparency = from
	UI.tween(tint, t, { BackgroundTransparency = 1 })
end

function Throw.shake(amount: number, t: number)
	if UI.calmMotion() then
		return
	end
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < t do
			local k = 1 - (os.clock() - t0) / t
			camera.CFrame *= CFrame.new((math.random() - 0.5) * 2 * amount * k, (math.random() - 0.5) * 2 * amount * k, 0)
			RunService.RenderStepped:Wait()
		end
	end)
end

-- ------------------------------------------------------------------ the show
-- animate a rig with the real frame time (fixed 1/60 steps made animals speed up/slow down with the frame rate)
local animClock: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local function animStep(m: Model, moving: number)
	local now = os.clock()
	local dt = math.min(0.1, now - (animClock[m] or (now - 1 / 60)))
	animClock[m] = now
	AnimalRig.animate(m, dt, moving)
end

local function play(res: any)
	Throw.busy = true
	-- Streaming only loads ~1,024 studs around the character (at the pad), but toys land up to 4.4k studs away:
	-- ask for the landing spot first, then points along the flight path, so the flight and reveal never show void.
	local landAt = Vector3.new(res.landX, 0, landZ(res.dist))
	local fromAt = Vector3.new(0, 0, W.throwLineZ)
	-- One request only loads ~150 studs around its point and parallel requests override each other, so a single
	-- sequential loader runs for the whole show: landing first, then the path in 200-stud steps kept ahead of the
	-- toy, then the landing spot again every 0.3 s until the reveal is over (so stream-out can't drop it).
	local token = {}
	Throw.streamToken, Throw.streamToyZ = token, fromAt.Z
	task.spawn(function()
		local function req(at: Vector3)
			pcall(player.RequestStreamAroundAsync, player, at, 2)
		end
		req(landAt)
		local z = fromAt.Z + 150
		while Throw.streamToken == token do
			z = math.max(z, (Throw.streamToyZ or fromAt.Z) + 150) -- never spend a request behind the toy
			if z < landAt.Z - 100 then
				req(Vector3.new(0, 0, z))
				z += 200
			else
				req(landAt)
				task.wait(0.3)
			end
		end
	end)
	stateName = "show"
	showMeter(false)
	local char = player.Character
	ctx.HUD.setVisible(false)
	ctx.Panels.close()
	-- 1. throw animation (WorldController plays the pose from ThrowT0); wait for the release frame
	task.wait(PlayerAnim.ThrowRelease)
	UI.play("whoosh", 1, 0.7)
	Throw.streak = res.perfect and (Throw.streak or 0) + 1 or 0
	if res.perfect then
		Throw.crack()
		if Throw.streak >= 2 then
			-- the ladder: each PERFECT in a row rings a step higher and says how many
			UI.play("levelup", 1.1 + 0.07 * math.min(Throw.streak, 10), 0.55)
			UI.floatText(Throw.layer, "x" .. Throw.streak .. " PERFECT STREAK!", UDim2.new(0.5, 0, 0.6, 0), Throw.streak >= 3 and Color3.fromRGB(255, 140, 40) or UI.Colors.yellow)
		end
	end
	if not UI.calmMotion() then
		camera.FieldOfView = 73
		UI.tween(camera, 0.35, { FieldOfView = 70 })
	end
	Throw.windupDone = true
	Throw.flash(Color3.new(1, 1, 1), 0.7, 0.12)
	if not UI.calmMotion() then
		camera.FieldOfView = 50
		UI.tween(camera, 0.4, { FieldOfView = 70 }, Enum.EasingStyle.Back)
	end
	local start = handPos(char)
	local target = Vector3.new(res.landX, 0.7, landZ(res.dist))
	local height = math.clamp(res.dist * 0.18, 8, 70)
	local T = math.clamp(res.dist / 160, 0.9, 3.4)
	local toy = makeToy(res.toy, res.trail)
	local style = styleOf(res.toy)
	if style == "rocket" then
		rocketFlame(toy)
	end
	local lastPos = start
	local flightRay = RaycastParams.new()
	flightRay.FilterType = Enum.RaycastFilterType.Exclude
	flightRay.FilterDescendantsInstances = { toy, char }
	if Throw.streak >= 3 then
		flame(toy, Throw.streak)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local camCF = camera.CFrame
	local lastF = os.clock()
	-- live distance counter + the zone the toy is flying over (pops when it crosses into a new zone)
	local distL = UI.label({ Text = "0 m", Size = UDim2.fromOffset(420, 70), Position = UDim2.new(0.5, -210, 0, 64), Parent = Throw.layer, Stroke = 5 })
	local zoneL = UI.label({ Text = "", Size = UDim2.fromOffset(420, 34), Position = UDim2.new(0.5, -210, 0, 132), Parent = Throw.layer, Stroke = 3 })
	local shownZone = 0
	-- long throws: tap to speed the flight up (kids watch the same 3 s flight hundreds of times)
	local hurryL: TextLabel? = nil
	if T >= 2 then
		hurryL = UI.label({ Text = "Tap to speed up", Size = UDim2.fromOffset(360, 30), Position = UDim2.new(0.5, -180, 1, -60), Parent = Throw.layer, Stroke = 3 })
	end
	Throw.skip = false
	local prog, slowUntil = 0, 0
	local flightT0 = os.clock()
	-- soft round shadow under the toy: shows how high it is and grounds the arc
	local shadow = Instance.new("Part")
	shadow.Name = "ToyShadow"
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Anchored, shadow.CanCollide, shadow.CanQuery, shadow.CanTouch, shadow.CastShadow = true, false, false, false, false
	shadow.Color = Color3.new(0, 0, 0)
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.Parent = workspace
	local function shade(at: Vector3)
		local h = math.max(0, at.Y)
		local d = math.clamp(2.6 - h * 0.025, 0.9, 2.6)
		shadow.Size = Vector3.new(0.05, d, d)
		shadow.Transparency = math.clamp(0.45 + h * 0.008, 0.45, 0.9)
		shadow.CFrame = CFrame.new(at.X, 0.08, at.Z) * CFrame.Angles(0, 0, math.pi / 2)
	end
	flightRay.FilterDescendantsInstances = { toy, char, shadow }
	while true do
		local nowF = os.clock()
		local dt = math.min(0.1, nowF - lastF)
		lastF = nowF
		local speed = nowF < slowUntil and 0.3 or (Throw.skip and 2.5 or 1)
		prog = math.min(1, prog + dt / T * speed)
		local k = prog
		local pos = flightPos(style, start, target, height, k)
		local vel = pos - lastPos
		lastPos = pos
		Throw.streamToyZ = pos.Z
		local flown = math.max(0, pos.Z - W.throwLineZ)
		distL.Text = Util.fmt(math.floor(flown)) .. " m"
		local zi = Util.zoneAt(flown)
		if zi ~= shownZone then
			shownZone = zi
			local z = Config.Zones[zi]
			zoneL.Text = "▼ " .. z.name .. " ▼"
			zoneL.TextColor3 = z.trailColor
			if zi > 1 then
				UI.pop(distL, 1.45)
				UI.pop(zoneL, 1.3)
				UI.play("pop", 0.9 + zi * 0.08, 0.5)
			end
			if res.newZone and zi == res.zone then
				-- first toy ever into this area: slow-motion over the border, big title, coloured flash
				slowUntil = nowF + 0.9
				Throw.newArea(z)
			end
		end
		toy.CFrame = flightCF(style, pos, vel, k)
		shade(pos)
		if nowF - flightT0 > 0.45 then
			-- holding "speed up" widens the lens a little: you feel the speed (after the release FOV kick settles)
			local fovWant = (Throw.skip and nowF >= slowUntil) and 80 or 70
			camera.FieldOfView += (fovWant - camera.FieldOfView) * (1 - math.exp(-6 * dt))
		end
		local want = CFrame.lookAt(pos + Vector3.new(0, 9, -20), pos + Vector3.new(0, -7, 26))
		camCF = camCF:Lerp(want, 1 - math.exp(-12 * dt)) -- same feel at any frame rate
		-- camera collision: if a gate arch or cliff sits between the toy and the lens, slide the lens in front of it
		local back = camCF.Position - pos
		local hit = workspace:Raycast(pos, back, flightRay)
		if hit then
			camera.CFrame = CFrame.new(hit.Position - back.Unit * 0.8) * camCF.Rotation
		else
			camera.CFrame = camCF
		end
		if k >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if hurryL then
		hurryL:Destroy()
	end
	camera.FieldOfView = 70
	-- 2. landing: impact frame (sound + flash + puff together), 60 ms freeze, tiny shake
	distL.Text = Util.fmt(math.floor(res.dist)) .. " m"
	UI.pop(distL, 1.3)
	task.delay(1.1, function()
		UI.tween(distL, 0.3, { TextTransparency = 1 })
		UI.tween(zoneL, 0.3, { TextTransparency = 1 })
		task.wait(0.35)
		distL:Destroy()
		zoneL:Destroy()
	end)
	UI.play("thud", 1, 0.8)
	burst(target, Config.Zones[res.zone].ground:Lerp(Color3.new(1, 1, 1), 0.3), 10)
	if ctx.Wildlife then
		ctx.Wildlife.react(target) -- the area's animals on the ledges turn to look
	end
	Throw.flash(Color3.new(1, 1, 1), 0.55, 0.1)
	Throw.shake(0.18, 0.12)
	-- dust shockwave: a flat ring that races out from the impact and fades
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = Config.Zones[res.zone].ground:Lerp(Color3.new(1, 1, 1), 0.55)
	ring.Size = Vector3.new(0.12, 2, 2)
	ring.Transparency = 0.25
	ring.CFrame = CFrame.new(target.X, 0.12, target.Z) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = workspace
	UI.tween(ring, 0.45, { Size = Vector3.new(0.12, 16, 16), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(0.5, function()
		ring:Destroy()
	end)
	task.wait(0.06)
	-- bounces keep the flight's spin and let it die out (snapping upright here was a visible pop)
	local spin = toy.CFrame.Rotation
	local bounceFrom = target
	for i, hop in { { 2.2, 0.28 }, { 0.8, 0.16 } } do
		local b0 = os.clock()
		while os.clock() - b0 < hop[2] do
			local k = (os.clock() - b0) / hop[2]
			local at = bounceFrom + Vector3.new(0, hop[1] * 4 * k * (1 - k), k * 1.2)
			spin = spin * CFrame.Angles((i == 1 and 0.25 or 0.08) * (1 - k * 0.5), 0, 0)
			toy.CFrame = CFrame.new(at) * spin
			shade(at)
			RunService.RenderStepped:Wait()
		end
		bounceFrom += Vector3.new(0, 0, 1.2)
	end
	-- roll to rest: settle the spin to an upright-ish rest pose over a few frames instead of snapping
	local s0 = os.clock()
	local restCF = CFrame.new(bounceFrom)
	while os.clock() - s0 < 0.18 do
		local k = (os.clock() - s0) / 0.18
		toy.CFrame = (CFrame.new(bounceFrom) * spin):Lerp(restCF, k * k * (3 - 2 * k))
		RunService.RenderStepped:Wait()
	end
	toy.CFrame = restCF
	shadow:Destroy()
	local toyPos = bounceFrom
	task.wait(0.25)

	-- 3. animal POV run-up: slow approach -> sniff pause -> sprint, heartbeat speeding up the whole way
	local a = Config.AnimalById[res.rec.id]
	local scale = Config.Sizes[res.rec.s].scale
	local eye = math.clamp(a.len * scale * 0.42 + (a.body == "flyer" and 3 or 0) + ((a.f and a.f.tall) or 0) * a.len * 0.3, 1.4, 12)
	local ang = math.rad(math.random(-55, 55))
	local from = toyPos + Vector3.new(math.sin(ang), 0, math.cos(ang)) * 40
	from = Vector3.new(math.clamp(from.X, -W.laneWidth / 2 + 6, W.laneWidth / 2 - 6), 0, math.min(from.Z, LANE_END - 8))
	local stopAt = toyPos + (from - toyPos).Unit * (a.len * scale * 0.7 + 2)
	local mid = from:Lerp(stopAt, 0.55)
	local rare = res.banner > 0
	-- exact same animal + size + mutation caught before: the whole show can be skipped
	local seen = res.seenVariant == true
	-- same species but a new size/mutation: the run-up can be skipped, the reveal still plays
	local known = not res.isNew
	Throw.skip = false
	local skipLbl: TextLabel? = nil
	if seen then
		skipLbl = UI.label({ Text = "You have caught this one before: tap to skip", Size = UDim2.fromOffset(580, 34), Position = UDim2.new(0.5, -290, 1, -64), Parent = Throw.layer, Stroke = 3 })
	elseif known then
		skipLbl = UI.label({ Text = "Tap to skip to the reveal", Size = UDim2.fromOffset(580, 34), Position = UDim2.new(0.5, -290, 1, -64), Parent = Throw.layer, Stroke = 3 })
	end
	local function skipping(): boolean
		return seen and Throw.skip
	end
	letterbox(true, 0.14)
	local tint = cine:FindFirstChild("Tint") :: Frame
	tint.BackgroundColor3 = Color3.new(0, 0, 0)
	UI.tween(tint, 0.6, { BackgroundTransparency = 0.82 })
	local stepName, stepGap = stepSound(a, scale)
	local approachT, sniffT, sprintT = 1.8, 0.85, 1.05
	if seen then
		approachT, sniffT, sprintT = 1.0, 0, 0.6
	end
	local total = approachT + sniffT + sprintT
	local r0 = os.clock()
	local lastStep, nextBeat = 0, 0
	local sniffed, sprinted = false, false
	local roll: Sound? = nil
	while true do
		local e = os.clock() - r0
		local pos, yaw, gap, fov
		if e < approachT then -- slow, careful approach
			local k = e / approachT
			pos = from:Lerp(mid, k * k * (3 - 2 * k))
			yaw, gap, fov = 0, stepGap * 1.7, 74
		elseif e < approachT + sniffT then -- stops... sniffs left and right
			if not sniffed then
				sniffed = true
				UI.play("rbxassetid://9113702967", 1.3, 0.5)
			end
			local k = (e - approachT) / sniffT
			pos = mid
			yaw, gap, fov = math.sin(k * math.pi * 2) * 0.16, math.huge, 74
		else -- sprint for the toy
			if not sprinted then
				sprinted = true
				UI.play("rbxassetid://124533678673427", 1, 0.45)
				if rare then
					roll = UI.play("drumroll", 1, 0.7)
				end
			end
			local k = math.min(1, (e - approachT - sniffT) / sprintT)
			pos = mid:Lerp(stopAt, k ^ 1.3)
			yaw, gap, fov = 0, stepGap * 0.6, 74 - 18 * k
			if rare then
				tint.BackgroundColor3 = Config.Banners[res.banner].color
				tint.BackgroundTransparency = 0.82 - 0.12 * math.abs(math.sin(e * 10))
			end
		end
		local moving = gap ~= math.huge
		local bob = moving and math.abs(math.sin(e * math.pi / gap)) * math.clamp(eye * 0.07, 0.08, 0.5) or 0
		camera.CFrame = CFrame.lookAt(pos + Vector3.new(0, eye + bob, 0), toyPos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, yaw, moving and math.sin(e * math.pi / gap) * 0.025 or 0)
		camera.FieldOfView = fov
		if moving and e - lastStep >= gap then
			lastStep = e
			UI.play(stepName, 0.85 + 0.35 * (e / total), 0.3 + 0.5 * (e / total))
		end
		if e >= nextBeat then -- heartbeat: ~1.4 beats/s rising to ~3 beats/s
			UI.play("rbxassetid://139481207162657", 1, 0.35 + 0.4 * (e / total))
			nextBeat = e + math.max(0.32, 0.72 - 0.4 * (e / total))
		end
		if e >= total or skipping() or (known and Throw.skip) then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if roll then
		roll:Stop()
	end
	camera.FieldOfView = 70

	if skipping() then
		-- skipped repeat: no reveal, just a quick note of what came
		if skipLbl then
			skipLbl:Destroy()
		end
		Throw.skip = false
		tint.BackgroundTransparency = 1
		letterbox(false)
		toy:Destroy()
		Throw.streamToken = nil
		handBack(char)
		ctx.HUD.setVisible(true)
		ctx.HUD.toast("Caught again: " .. Util.displayName(res.rec) .. "  +" .. Util.money(res.income) .. "/s", "good")
		Remotes.ThrowDone:FireServer()
		task.spawn(Throw.walkToPen, res.rec)
		Throw.busy = false
		Throw.lastEnd = os.clock()
		stateName = "idle"
		return
	end

	Throw.skip = false -- a run-up skip must not also skip the reveal
	if skipLbl and not seen then
		skipLbl.Text = "" -- the run-up is over; "Tap to continue" comes back with the reveal card
	end
	-- 4. reveal: cut to a front view; the animal shows as a black silhouette first ("???"), then a flash
	local fwd = (toyPos - stopAt) * Vector3.new(1, 0, 1)
	fwd = fwd.Magnitude > 0.01 and fwd.Unit or Vector3.new(0, 0, -1)
	local spot = Vector3.new(stopAt.X, 0, stopAt.Z)
	local model = AnimalRig.build(res.rec)
	local look = CFrame.lookAt(spot, spot + fwd) -- model faces -Z = forward
	model:PivotTo(look)
	model.Parent = workspace
	local ext = model:GetExtentsSize()
	local size = math.max(ext.X, ext.Y, ext.Z)
	local right = fwd:Cross(Vector3.yAxis)
	local camPos = spot + fwd * (size * 1.25 + 4) + Vector3.new(0, ext.Y * 0.5 + 1.5, 0) + right * (size * 0.6)
	-- keep the camera inside the lane walls so big animals never reveal against the void
	local lim = W.laneWidth / 2 - 3
	camPos = Vector3.new(math.clamp(camPos.X, -lim, lim), camPos.Y, math.min(camPos.Z, LANE_END - 4))
	-- the toy rolls to the animal's side so it never blocks the reveal
	toy.CFrame = CFrame.new(spot + fwd * (ext.Z * 0.45) - right * (ext.X * 0.5 + 1) + Vector3.new(0, 0.65, 0))
	camera.CFrame = CFrame.lookAt(camPos, spot + Vector3.new(0, ext.Y * 0.45, 0))
	local shadow = Instance.new("Highlight")
	shadow.FillColor = Color3.new(0, 0, 0)
	shadow.FillTransparency = 0
	shadow.OutlineColor = Color3.new(1, 1, 1)
	shadow.OutlineTransparency = 0.6
	shadow.DepthMode = Enum.HighlightDepthMode.Occluded
	shadow.Parent = model
	local q = UI.label({ Text = "???", Size = UDim2.fromOffset(300, 90), Position = UDim2.new(0.5, -150, 0.62, 0), Parent = Throw.layer, Stroke = 5 })
	UI.popIn(q)
	UI.play("rbxassetid://139481207162657", 0.9, 0.8)
	local function hold(t: number)
		local h0 = os.clock()
		while os.clock() - h0 < t and not skipping() do
			animStep(model, 0)
			RunService.RenderStepped:Wait()
		end
	end
	hold(0.75)
	-- rarity climb: the silhouette's tier steps up rung by rung (rarity, then size, then mutation) and stops at
	-- what the server actually rolled. It only paces the reveal; it never shows a tier you didn't get.
	local steps = {}
	if a.r >= 3 and a.r <= 5 then
		for i = 2, a.r do
			local rr = Config.Rarities[i]
			table.insert(steps, { text = string.upper(rr.name), sub = "1 in " .. Util.fmt(100 / rr.weight), color = rr.color })
		end
	end
	if res.rec.s >= 3 then
		for i = 2, res.rec.s do
			local sz = Config.Sizes[i]
			table.insert(steps, { text = string.upper(sz.name) .. "!", sub = "size  ·  1 in " .. Util.fmt(1 / sz.chance), color = sz.color })
		end
	end
	if res.rec.d >= 2 then
		for i = 2, res.rec.d do
			local dc = Config.Decals[i]
			table.insert(steps, { text = string.upper(dc.name) .. "!", sub = "mutation  ·  1 in " .. Util.fmt(1 / dc.chance), color = dc.color or Color3.new(1, 1, 1) })
		end
	end
	-- tag each step with what it is (size steps physically grow the silhouette, mutation steps recolour it)
	do
		local r0 = (a.r >= 3 and a.r <= 5) and (a.r - 1) or 0
		local s0 = res.rec.s >= 3 and (res.rec.s - 1) or 0
		for i, st in steps do
			st.kind = i <= r0 and "rarity" or (i <= r0 + s0 and "size" or "decal")
		end
		local si = 1
		for _, st in steps do
			if st.kind == "size" then
				si += 1
				st.sizeIdx = si
			end
		end
	end
	-- live odds counter: climbs geometrically, step by step, and lands exactly on this catch's real odds
	local finalOdds = math.max(1, res.odds or 1)
	local finalTier = tierOf(finalOdds)
	local oddsTop = UI.label({ Text = "", TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(700, 64), Position = UDim2.new(0.5, -350, 0, 70), Parent = Throw.layer, Stroke = 5 })
	local tierTop = UI.label({ Text = "", Size = UDim2.fromOffset(500, 34), Position = UDim2.new(0.5, -250, 0, 40), Parent = Throw.layer, Stroke = 3 })
	local oddsShown = 1
	local function setOdds(v: number)
		oddsShown = v
		oddsTop.Text = "1 in " .. Util.fmt(math.floor(v + 0.5))
		local _, t = tierOf(v)
		if t and tierTop.Text ~= t.text then
			tierTop.Text = t.text
			tierTop.TextColor3 = t.color
			UI.pop(tierTop, 1.4)
		end
	end
	local function rollTo(v: number, t: number)
		local from, r0 = oddsShown, os.clock()
		task.spawn(function()
			while os.clock() - r0 < t and oddsTop.Parent do
				local k = (os.clock() - r0) / t
				setOdds(from * (v / from) ^ (1 - (1 - k) ^ 3))
				RunService.RenderStepped:Wait()
			end
			if oddsTop.Parent then
				setOdds(v)
			end
		end)
	end
	-- the rune circle under the silhouette, and the sky / pillars / rings for the big tiers
	local fx: { Instance } = {}
	local circle, circleColor = runeCircle(spot, math.max(ext.X, ext.Z) * 0.75 + 3)
	circleColor(Color3.fromRGB(235, 235, 255))
	table.insert(fx, circle)
	local Lighting = game:GetService("Lighting")
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "RevealSky"
	cc.Parent = Lighting
	table.insert(fx, cc)
	local pillars: { BasePart } = {}
	local spin = 0
	-- size steps grow the silhouette for real; start it at the plain size and let the camera ride out with it
	local finalScale = scale
	local curScale = Config.Sizes[1].scale
	local hasSize = res.rec.s >= 3
	if hasSize then
		model:ScaleTo(curScale)
	end
	local camBase = camPos
	local function camFor(k: number): Vector3
		-- k = current size / final size: the camera starts close and pulls back as the animal grows
		local c = spot + fwd * (size * k * 1.25 + 4) + Vector3.new(0, ext.Y * k * 0.5 + 1.5, 0) + right * (size * k * 0.6)
		return Vector3.new(math.clamp(c.X, -lim, lim), c.Y, math.min(c.Z, LANE_END - 4))
	end
	local camCur = hasSize and camFor(curScale / finalScale) or camBase
	-- the toy waits out of shot while the animal grows (it sits beside the FINAL size, filling the screen early)
	local toyHome = toy.CFrame
	if hasSize then
		toy.CFrame = toyHome + Vector3.new(0, -60, 0)
	end
	camera.CFrame = CFrame.lookAt(camCur, spot + Vector3.new(0, ext.Y * 0.45 * (hasSize and curScale / finalScale or 1), 0))
	local function holdFx(t: number)
		local h0 = os.clock()
		local last = os.clock()
		while os.clock() - h0 < t and not skipping() do
			local now = os.clock()
			local dt = math.min(0.1, now - last)
			last = now
			spin += dt * (0.6 + 0.25 * #pillars)
			circle:PivotTo(CFrame.new(spot.X, 0.12, spot.Z) * CFrame.Angles(0, spin, 0))
			for i, pl in pillars do
				local ang = spin * 1.4 + i / #pillars * math.pi * 2
				local rr = math.max(ext.X, ext.Z) * 0.9 + 5
				pl.CFrame = CFrame.new(spot + Vector3.new(math.cos(ang) * rr, pl.Size.Y / 2, math.sin(ang) * rr)) * CFrame.Angles(0, 0, math.sin(now * 2 + i) * 0.15)
			end
			local k = curScale / finalScale
			local want = hasSize and camFor(k) or camBase
			camCur = camCur:Lerp(want, 1 - math.exp(-6 * dt))
			camera.CFrame = CFrame.lookAt(camCur, spot + Vector3.new(0, ext.Y * 0.45 * k, 0))
			animStep(model, 0)
			RunService.RenderStepped:Wait()
		end
	end
	if #steps > 0 then
		local small = UI.label({ Text = "", TextColor3 = Color3.fromRGB(230, 230, 240), Size = UDim2.fromOffset(300, 28), Position = UDim2.new(0.5, -150, 0.62, -26), Parent = Throw.layer, Stroke = 2.5 })
		local sub = UI.label({ Text = "", Size = UDim2.fromOffset(420, 36), Position = UDim2.new(0.5, -210, 0.62, 92), Parent = Throw.layer, Stroke = 3 })
		local dur = math.clamp(4.5 / #steps, 0.22, 0.55) + (finalTier >= 3 and 0.12 or 0)
		-- each step's share of the climb: proportional to how much rarer it makes the catch
		local logs, total = {}, 0
		for i, st in steps do
			local m = st.kind == "rarity" and 100 / Config.Rarities[i + 1].weight / (i > 1 and 100 / Config.Rarities[i].weight or 1)
				or st.kind == "size" and 1 / Config.Sizes[st.sizeIdx].chance
				or 2
			logs[i] = math.log(math.max(1.01, m))
			total += logs[i]
		end
		local acc = 0
		for i, st in steps do
			if skipping() then
				break
			end
			acc += logs[i]
			local target = finalOdds ^ (acc / total)
			rollTo(target, dur * 0.8)
			q.Text = st.text
			q.TextColor3 = st.color
			sub.Text = st.sub
			small.Text = st.kind == "size" and "GROWING..." or st.kind == "decal" and "MUTATION..." or "RARITY..."
			tint.BackgroundColor3 = st.color
			tint.BackgroundTransparency = 0.62
			circleColor(st.color)
			if st.kind == "size" then
				curScale = Config.Sizes[st.sizeIdx].scale
				model:ScaleTo(curScale)
				UI.play("pop", 0.7 + st.sizeIdx * 0.05, 0.7)
			elseif st.kind == "decal" then
				shadow.FillColor = st.color:Lerp(Color3.new(0, 0, 0), 0.35)
			end
			-- big tiers: darken the sky, strike lightning, raise light pillars
			local ti, t = tierOf(target)
			if ti >= 3 then
				UI.tween(cc, 0.4, { Brightness = -0.18, Saturation = -0.25, TintColor = Color3.fromRGB(190, 190, 235) })
				lightning(spot + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)), t.color)
			end
			if ti >= 4 and #pillars < math.min(6, (ti - 3) * 2) then
				for _ = 1, 2 do
					local pl = Instance.new("Part")
					pl.Size = Vector3.new(0.8, 80, 0.8)
					pl.Material = Enum.Material.Neon
					pl.Color = TIERS[math.random(3, #TIERS)].color
					pl.Transparency = 0.55
					pl.Anchored, pl.CanCollide, pl.CanQuery, pl.CanTouch, pl.CastShadow = true, false, false, false, false
					pl.Parent = workspace
					table.insert(pillars, pl)
					table.insert(fx, pl)
				end
			end
			UI.pop(q, 1.5)
			UI.play("pop", 0.8 + i * 0.07, 0.55)
			if i == #steps then
				UI.play("sparkle", 1.2, 0.6)
			end
			holdFx(i == #steps and dur * 2 or dur)
		end
		small:Destroy()
		sub:Destroy()
	else
		setOdds(finalOdds)
		holdFx(0.2)
	end
	if hasSize then
		curScale = finalScale
		model:ScaleTo(finalScale)
		toy.CFrame = toyHome
	end
	setOdds(finalOdds)
	camera.CFrame = CFrame.lookAt(camBase, spot + Vector3.new(0, ext.Y * 0.45, 0))
	-- swirling rings around the animal for the top tiers (they stay through the reveal)
	if finalTier >= 5 then
		for r = 1, 3 do
			-- a hollow ring of small glowing blocks (a cylinder part would be a solid disc)
			local ring = Instance.new("Model")
			ring.Name = "SwirlRing"
			local rad = math.max(ext.X, ext.Z) * 0.75 + 1.5 + r * 1.2
			local n = 26
			for i = 0, n - 1 do
				local ang = i / n * math.pi * 2
				local b = Instance.new("Part")
				b.Size = Vector3.new(0.35, 0.35, 2 * math.pi * rad / n * 0.7)
				b.CFrame = CFrame.Angles(0, ang, 0) * CFrame.new(rad, 0, 0)
				b.Material = Enum.Material.Neon
				b.Color = Color3.fromRGB(240, 240, 255):Lerp(TIERS[finalTier].color, 0.3)
				b.Transparency = 0.2 + (i % 3) * 0.2
				b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
				b.Parent = ring
			end
			ring.WorldPivot = CFrame.new()
			ring.Parent = workspace
			table.insert(fx, ring)
			task.spawn(function()
				local t0 = os.clock()
				while ring.Parent do
					local e = os.clock() - t0
					ring:PivotTo(CFrame.new(spot + Vector3.new(0, ext.Y * (0.2 + 0.3 * r) + math.sin(e * 2 + r) * 1.5, 0)) * CFrame.Angles(0.3 * math.sin(e + r), e * (1 + r * 0.4), 0.2 * math.cos(e * 0.8 + r)))
					RunService.RenderStepped:Wait()
				end
			end)
		end
	end
	-- confetti burst for the very top: lucky-colour sparkles raining around the animal
	if finalTier >= 6 then
		local c = Instance.new("Part")
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Transparency = true, false, false, false, 1
		c.Size = Vector3.new(size * 2, 0.2, size * 2)
		c.Position = spot + Vector3.new(0, ext.Y + 12, 0)
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 60
		pe.Lifetime = NumberRange.new(2, 3)
		pe.Speed = NumberRange.new(2, 5)
		pe.Acceleration = Vector3.new(0, -6, 0)
		pe.RotSpeed = NumberRange.new(-180, 180)
		pe.Size = NumberSequence.new(1.2, 0.6)
		pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 80)), ColorSequenceKeypoint.new(0.66, Color3.fromRGB(90, 230, 140)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 110, 255)) })
		pe.LightEmission = 0.6
		pe.Parent = c
		c.Parent = workspace
		pe:Emit(80)
		table.insert(fx, c)
	end
	Throw.revealFx = fx
	UI.tween(cc, 0.6, { Brightness = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	q:Destroy()
	shadow:Destroy()
	-- the catch banner (rare catches) takes the top of the screen and shows the odds itself: hand over to it
	task.delay(rare and 0.15 or 2.5, function()
		UI.tween(oddsTop, 0.4, { TextTransparency = 1 })
		UI.tween(tierTop, 0.4, { TextTransparency = 1 })
		task.wait(0.45)
		oddsTop:Destroy()
		tierTop:Destroy()
	end)
	tint.BackgroundTransparency = 1
	if skipLbl then
		skipLbl.Text = "Tap to continue"
	end
	local made = {}
	-- reveal impact scales with rarity: longer freeze + coloured flash for rarer catches
	local tierN = res.banner > 0 and res.banner or 0
	Throw.flash(rare and Config.Banners[res.banner].color or Color3.new(1, 1, 1), rare and 0.25 or 0.45, 0.16 + tierN * 0.03)
	task.wait(rare and (0.08 + tierN * 0.02) or 0.03)
	if rare then
		UI.play("sparkle", 1, 0.8)
		UI.play(res.banner >= 3 and "fanfare" or "cheer", 1, 0.7)
		made = aura(model, Config.Decals[res.rec.d].color or Config.Banners[res.banner].color, res.banner)
	else
		UI.play("pop", 0.9, 0.7)
		UI.play("levelup", 1, 0.45)
	end
	burst(spot + Vector3.new(0, 1, 0), Config.Rarities[a.r].color, 24)
	-- rotating light rays behind the animal (depth-tested, so the animal stays in front)
	local rayAnchor = Instance.new("Part")
	rayAnchor.Anchored, rayAnchor.CanCollide, rayAnchor.CanQuery, rayAnchor.CanTouch, rayAnchor.Transparency = true, false, false, false, 1
	rayAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
	rayAnchor.Position = spot - fwd * (math.max(ext.X, ext.Z) * 0.8 + 2) + Vector3.new(0, ext.Y * 0.5, 0)
	rayAnchor.Parent = workspace
	UI.sunburst(rayAnchor, rare and Config.Banners[res.banner].color or Config.Rarities[a.r].color, size * 3.4 + 8)
	table.insert(made, rayAnchor)
	local cards = { resultCard(res) }
	if rare then
		table.insert(cards, banner(res))
	end
	-- pop-in scale + animate until tapped
	local tap = UI.new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 50, Parent = cine })
	local tapped = false
	tap.Activated:Connect(function()
		tapped = true
	end)
	local base = scale
	local s0 = os.clock()
	model:ScaleTo(base * 0.35)
	local orbit = 0
	-- joy: after the pop the animal hops; rare species or a lucky modifier get a second hop with a full spin
	local hops = (a.r >= 3 or rare) and 2 or 1
	while true do
		local e = os.clock() - s0
		if e < 0.4 then
			local k = e / 0.4
			local over = 1 + math.sin(k * math.pi) * 0.25
			model:ScaleTo(base * (0.35 + 0.65 * k) * over)
		elseif e < 0.45 then
			model:ScaleTo(base)
		end
		local hy, spinA = 0, 0
		for i = 1, hops do
			local st = 0.5 + (i - 1) * 0.55
			if e >= st and e < st + 0.42 then
				local k = (e - st) / 0.42
				hy = math.sin(k * math.pi) * ext.Y * (i == 1 and 0.22 or 0.32)
				if i == 2 then
					spinA = k * k * (3 - 2 * k) * math.pi * 2
				end
			end
		end
		model:PivotTo(look * CFrame.new(0, hy, 0) * CFrame.Angles(0, spinA, 0))
		animStep(model, hy > 0 and 1 or (e < 1 and 1 - e or 0))
		orbit = e * 0.08
		local rot = CFrame.Angles(0, orbit, 0)
		local cp = spot + rot:VectorToWorldSpace(camPos - spot)
		cp = Vector3.new(math.clamp(cp.X, -lim, lim), cp.Y, math.min(cp.Z, LANE_END - 4))
		camera.CFrame = CFrame.lookAt(cp, spot + Vector3.new(0, ext.Y * 0.45, 0))
		if (tapped and e > (seen and 0.4 or 1.2)) or e > (seen and 3.5 or 7) then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if skipLbl then
		skipLbl:Destroy()
	end
	-- 5. back to the game
	tap:Destroy()
	for _, c in cards do
		UI.popOut(c, function()
			c:Destroy()
		end)
	end
	for _, m in made do
		m:Destroy()
	end
	for _, m in Throw.revealFx or {} do
		m:Destroy()
	end
	Throw.revealFx = nil
	letterbox(false)
	Throw.streamToken = nil
	handBack(char)
	model:Destroy()
	toy:Destroy()
	ctx.HUD.setVisible(true)
	Remotes.ThrowDone:FireServer()
	task.spawn(Throw.walkToPen, res.rec)
	Throw.busy = false
	Throw.lastEnd = os.clock()
	stateName = "idle"
end

-- After a catch, a copy of the new animal pops out beside you and trots to your pen, so you see where it went.
-- Friends' catches do the same beside them, with a name tag, so you see what they got.
function Throw.walkToPen(rec: any, who: Player?)
	local owner: Player = who or player
	local plot: Instance? = nil
	local plots = workspace:FindFirstChild("Plots")
	if owner == player then
		local d = ctx.State.data
		plot = d and d.plot and plots and plots:FindFirstChild(d.plot)
	elseif plots then
		for _, pl in plots:GetChildren() do
			if pl:GetAttribute("Owner") == owner.UserId then
				plot = pl
			end
		end
	end
	local floor = plot and plot:FindFirstChild("PenFloor") :: BasePart?
	local hrp = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not floor or not hrp or not Config.AnimalById[rec.id] or not Config.Decals[rec.d] then
		return
	end
	if owner ~= player and (hrp.Position - camera.CFrame.Position).Magnitude > 260 then
		return -- too far away to see: don't build it
	end
	local m = AnimalRig.build({ id = rec.id, s = 1, d = rec.d })
	if owner ~= player then
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(280, 44)
		tag.StudsOffsetWorldSpace = Vector3.new(0, m:GetExtentsSize().Y + 1.5, 0)
		tag.AlwaysOnTop = true
		tag.Adornee = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
		local lbl = UI.label({ Text = owner.DisplayName .. " got a " .. Util.displayName(rec) .. "!", Size = UDim2.fromScale(1, 1), Parent = tag, Stroke = 3 })
		lbl.TextColor3 = Config.Rarities[Config.AnimalById[rec.id].r].color
		tag.Parent = m
	end
	local from = hrp.Position * Vector3.new(1, 0, 1) + hrp.CFrame.RightVector * 4 -- beside its owner
	local to = floor.Position * Vector3.new(1, 0, 1)
	m:PivotTo(CFrame.lookAt(from, to))
	m.Parent = workspace
	burst(from + Vector3.new(0, 1, 0), Color3.new(1, 1, 1), 12)
	UI.play("pop", 1.2, 0.5)
	local dist = (to - from).Magnitude
	local speed = 22
	local base = m:GetScale()
	-- pop in with a little overshoot
	local p0 = os.clock()
	while os.clock() - p0 < 0.28 do
		local k = (os.clock() - p0) / 0.28
		m:ScaleTo(base * (0.3 + 0.7 * k + math.sin(k * math.pi) * 0.25))
		animStep(m, 0)
		RunService.RenderStepped:Wait()
	end
	m:ScaleTo(base)
	local dur = math.max(0.6, dist / speed)
	local t0 = os.clock()
	while m.Parent do
		local k = math.min(1, (os.clock() - t0) / dur)
		local e = k * k * (3 - 2 * k) -- ease out of the start, ease into the pen
		local pos = from:Lerp(to, e)
		local hop = math.abs(math.sin((os.clock() - t0) * 9)) * 0.6 * (1 - k * 0.5)
		if k > 0.85 then
			hop = math.sin((k - 0.85) / 0.15 * math.pi) * 2.2 -- the jump over the pen fence
		end
		m:PivotTo(CFrame.lookAt(pos, to + (to - from).Unit) + Vector3.new(0, hop, 0))
		animStep(m, 1)
		if k >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	burst(to + Vector3.new(0, 1, 0), Color3.fromRGB(120, 255, 120), 16)
	m:Destroy()
end

-- First toy ever into an area: big title over the slow-motion border crossing.
function Throw.newArea(z: any)
	local f = UI.label({ Text = "NEW AREA!", Size = UDim2.fromOffset(600, 90), Position = UDim2.new(0.5, -300, 0.3, 0), Parent = Throw.layer, Stroke = 6 })
	f.TextColor3 = z.trailColor
	local sub = UI.label({ Text = z.name, Size = UDim2.fromOffset(600, 50), Position = UDim2.new(0.5, -300, 0.3, 88), Parent = Throw.layer, Stroke = 4 })
	UI.popIn(f)
	UI.popIn(sub)
	UI.play("fanfare", 1, 0.6)
	Throw.flash(z.trailColor, 0.6, 0.25)
	task.delay(1.8, function()
		UI.tween(f, 0.3, { TextTransparency = 1 })
		UI.tween(sub, 0.3, { TextTransparency = 1 })
		task.wait(0.35)
		f:Destroy()
		sub:Destroy()
	end)
end

-- other players' throws: just the toy arc, no camera
local function otherThrow(userId: number, dist: number, landX: number, toyIndex: number, trail: number)
	local p = Players:GetPlayerByUserId(userId)
	if not p or not p.Character then
		return
	end
	task.wait(PlayerAnim.ThrowRelease)
	local start = handPos(p.Character)
	local target = Vector3.new(landX, 0.7, landZ(dist))
	local toy = makeToy(toyIndex, trail)
	local style = styleOf(toyIndex)
	if style == "rocket" then
		rocketFlame(toy)
	end
	local T = math.clamp(dist / 160, 0.9, 3.4)
	local h = math.clamp(dist * 0.18, 8, 70)
	local t0 = os.clock()
	local last = start
	while os.clock() - t0 < T do
		local k = (os.clock() - t0) / T
		local pos = flightPos(style, start, target, h, k)
		toy.CFrame = flightCF(style, pos, pos - last, k)
		last = pos
		RunService.RenderStepped:Wait()
	end
	burst(target, Color3.new(1, 1, 1), 10)
	task.delay(2, function()
		toy:Destroy()
	end)
end

-- Another player's lucky catch: small banner for everyone + the animal glowing in the lane for 10 s.
local function announce(name: string, rec: any, odds: number, bannerIdx: number, at: Vector3)
	local b = Config.Banners[bannerIdx]
	local f = UI.new("Frame", { Size = UDim2.fromOffset(560, 74), Position = UDim2.new(0.5, 0, 0, -90), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = Throw.layer }, { UI.corner(16), UI.stroke(4), UI.gradient(b.color:Lerp(Color3.new(1, 1, 1), 0.35), b.color) })
	UI.label({ Text = Util.escape(string.upper(name)) .. " caught a " .. Util.richName(rec, true), RichText = true, Size = UDim2.new(1, -20, 0, 38), Position = UDim2.fromOffset(10, 4), Parent = f, Stroke = 3 })
	UI.label({ Text = b.text .. "  ·  1 in " .. Util.fmt(odds), Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 42), Parent = f, Stroke = 2.5 })
	UI.tween(f, 0.5, { Position = UDim2.new(0.5, 0, 0, 70) }, Enum.EasingStyle.Back)
	UI.play("sparkle", 1.1, 0.5)
	local m = AnimalRig.build(rec)
	m:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.pi, 0))
	m.Parent = workspace
	local made = aura(m, Config.Decals[rec.d].color or b.color, bannerIdx)
	local conn = RunService.RenderStepped:Connect(function(dt)
		AnimalRig.animate(m, dt, 0)
	end)
	task.delay(5, function()
		UI.tween(f, 0.3, { Position = UDim2.new(0.5, 0, 0, -90) }).Completed:Once(function()
			f:Destroy()
		end)
	end)
	task.delay(10, function()
		conn:Disconnect()
		for _, x in made do
			x:Destroy()
		end
		m:Destroy()
	end)
end

function Throw.init(c)
	ctx = c
	UI = c.UI
	-- meter (right side, next to the throw button)
	local root = ctx.HUD.root
	meterGui = UI.new("Frame", { Name = "Meter", Size = UDim2.fromOffset(64, 290), Position = UDim2.new(1, -270, 1, ctx.HUD.touch and -380 or -340), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, Parent = root }, {
		UI.corner(18),
		UI.stroke(4),
		UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 230, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 210, 50)), ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 70, 60)) }) }),
	})
	-- the zones you click in: GOLD = PERFECT (max distance), light band = GREAT
	UI.new("Frame", { Name = "Great", Size = UDim2.new(1, 0, 0.25 - Config.Throw.perfectWindow, 0), Position = UDim2.new(0, 0, Config.Throw.perfectWindow, 0), BackgroundColor3 = Color3.fromRGB(190, 255, 190), BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = meterGui })
	local gold = UI.new("Frame", { Name = "Perfect", Size = UDim2.new(1, 0, Config.Throw.perfectWindow, 0), BackgroundColor3 = Color3.fromRGB(255, 210, 40), BorderSizePixel = 0, ZIndex = 3, Parent = meterGui }, { UI.corner(10), UI.stroke(2, Color3.fromRGB(255, 250, 200)) })
	-- the PERFECT tag sits centred above the meter: beside it, it ran into the Animals tile on phones
	UI.label({ Text = "PERFECT", TextColor3 = Color3.fromRGB(255, 220, 70), Size = UDim2.fromOffset(130, 28), Position = UDim2.new(0.5, -65, 0, -34), Parent = gold, Stroke = 3 })
	local frameArt = Config.UIArt and Config.UIArt.meterFrame or ""
	if frameArt ~= "" then
		UI.new("ImageLabel", { Image = frameArt, BackgroundTransparency = 1, Size = UDim2.new(1, 16, 1, 16), Position = UDim2.fromOffset(-8, -8), ScaleType = Enum.ScaleType.Stretch, ZIndex = 2, Parent = meterGui })
	else
		for i = 1, 7 do
			UI.new("Frame", { Size = UDim2.new(1, -8, 0, 3), Position = UDim2.new(0, 4, i / 8, -1), BackgroundColor3 = Color3.fromRGB(30, 24, 44), BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = meterGui })
		end
	end
	marker = UI.new("Frame", { Size = UDim2.new(1, 24, 0, 12), Position = UDim2.new(0, -12, 1, -6), BackgroundColor3 = Color3.new(1, 1, 1), Parent = meterGui }, { UI.corner(6), UI.stroke(3) })
	Throw.distL = UI.label({ Text = "", Size = UDim2.fromOffset(160, 40), Position = UDim2.new(0, -168, 0, -20), TextXAlignment = Enum.TextXAlignment.Right, Parent = marker, Stroke = 3 })
	local touch = game:GetService("UserInputService").TouchEnabled
	UI.label({ Text = (touch and "TAP" or "CLICK") .. " in the GOLD!", Size = UDim2.fromOffset(280, 44), Position = UDim2.new(0.5, -140, 1, 10), Parent = meterGui, Stroke = 3 })
	-- cinematic layer
	cine = UI.new("ScreenGui", { Name = "Cinematic", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10, Parent = player:WaitForChild("PlayerGui") })
	UI.new("Frame", { Name = "Tint", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = cine })
	UI.new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = cine })
	UI.new("Frame", { Name = "Bottom", Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = cine })
	Throw.layer = UI.responsiveRoot(cine, "Layer")
end

function Throw.start()
	Remotes.ThrowBegin.OnClientEvent:Connect(function(t0)
		meterT0 = t0
		stateName = "meter"
		showMeter(true)
	end)
	Remotes.ThrowResult.OnClientEvent:Connect(function(res)
		task.spawn(play, res)
	end)
	-- throw race result, shown once your own reveal is over
	Remotes.Race.OnClientEvent:Connect(function(other: string, mine: number, theirs: number)
		task.spawn(function()
			task.wait(0.5)
			while Throw.busy do
				task.wait(0.25)
			end
			local won = mine >= theirs
			local diff = math.floor(math.abs(mine - theirs) + 0.5)
			local f = UI.new("Frame", { Size = UDim2.fromOffset(520, 96), Position = UDim2.new(0.5, 0, 0, -120), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = Throw.layer }, { UI.corner(16), UI.stroke(4), UI.gradient(won and Color3.fromRGB(120, 230, 120) or Color3.fromRGB(150, 170, 255), won and Color3.fromRGB(40, 160, 70) or Color3.fromRGB(80, 90, 200)) })
			UI.iconImage(f, "RaceFlag", UDim2.fromOffset(40, 40), UDim2.fromOffset(12, 6))
			UI.label({ Text = "RACE vs " .. other .. "!", Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 6), Parent = f, Stroke = 3 })
			UI.label({ Text = won and ("You won by " .. diff .. "m!") or (other .. " won by " .. diff .. "m"), Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 50), Parent = f, Stroke = 3 })
			UI.play(won and "fanfare" or "pop", 1, 0.5)
			UI.tween(f, 0.45, { Position = UDim2.new(0.5, 0, 0, 90) }, Enum.EasingStyle.Back)
			task.delay(4, function()
				UI.tween(f, 0.3, { Position = UDim2.new(0.5, 0, 0, -120) }).Completed:Once(function()
					f:Destroy()
				end)
			end)
		end)
	end)
	Remotes.Announce.OnClientEvent:Connect(function(...)
		task.spawn(announce, ...)
	end)
	Remotes.ThrowFx.OnClientEvent:Connect(function(...)
		task.spawn(otherThrow, ...)
	end)
	Remotes.Caught.OnClientEvent:Connect(function(userId: number, rec: any)
		local who = Players:GetPlayerByUserId(userId)
		if who and who ~= player and typeof(rec) == "table" then
			task.spawn(Throw.walkToPen, rec, who)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if stateName == "meter" then
			local ph = Util.meterPhase(workspace:GetServerTimeNow() - meterT0)
			marker.Position = UDim2.new(0, -12, 1 - ph, -6)
			local d = ctx.State.data
			if d then
				Throw.distL.Text = "+" .. math.floor(Util.throwDistance(d.power, d.toy, ph)) .. "m"
			end
		end
	end)
	-- show the THROW button only on the pad
	task.spawn(function()
		while true do
			task.wait(0.2)
			ctx.HUD.throwBtn.Visible = false
			local onPad = nearPad()
			if onPad and stateName == "idle" and not Throw.busy and not ctx.Gym.active and os.clock() - (Throw.lastEnd or 0) > 1.7 then
				Throw.press() -- auto-start the strength meter
			elseif not onPad and stateName == "meter" then
				stateName = "idle"
				showMeter(false)
			end
			local d = ctx.State.data
			local hint = ""
			if d and not Throw.busy and not ctx.Gym.active then
				local nextToy = Config.Toys[d.toy + 1]
				if stateName == "meter" then
					hint = (game:GetService("UserInputService").TouchEnabled and "Tap" or "Click") .. " in the GOLD!"
				elseif d.firstThrow then
					hint = nearPad() and "" or "Go to the pad!"
				elseif ctx.World.nudge then
					hint = ctx.World.nudge.text
				else
					hint = "Throw again"
				end
			end
			ctx.HUD.hint.Text = hint
		end
	end)
	-- click / tap anywhere releases the throw while the meter is running
	game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
		if processed or stateName ~= "meter" then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Throw.press()
		end
	end)
	-- tap anywhere skips the run-up of a repeat catch
	game:GetService("UserInputService").InputBegan:Connect(function(input)
		if Throw.busy and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			Throw.skip = true
		end
	end)
	ContextActionService:BindAction("ThrowToy", function(_, st)
		if st == Enum.UserInputState.Begin and (nearPad() or stateName == "meter") then
			Throw.press()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
end

return Throw
