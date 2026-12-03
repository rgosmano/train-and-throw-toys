--!strict
-- Builds animal models and animates them procedurally (idle + move) through Motor6D.Transform.
-- Joint names are the Codex mesh contract: Body, Head, LegFL/FR/BL/BR, LegL/R, WingL/R, Tail.
-- If ReplicatedStorage.AnimalMeshes.<Id> exists (imported Codex GLB, parts carry a "Pivot" Vector3
-- attribute in model space) it is used; otherwise a chunky part-built model is made from Config.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)

local AnimalRig = {}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function motor(name: string, p0: BasePart, p1: BasePart, pivotWorld: CFrame)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = p0.CFrame:ToObjectSpace(pivotWorld)
	m.C1 = p1.CFrame:ToObjectSpace(pivotWorld)
	m.Parent = p1
end

local function eyes(head: BasePart, hs: number, color: Color3, front: number, y: number, spread: number)
	for _, sx in { -1, 1 } do
		local e = part(head.Parent :: Instance, "Eye", Vector3.new(hs * 0.2, hs * 0.26, hs * 0.06), head.CFrame * CFrame.new(sx * spread, y, front), color)
		e:SetAttribute("Keep", true)
		weld(head, e)
		local shine = part(head.Parent :: Instance, "Shine", Vector3.new(hs * 0.07, hs * 0.08, hs * 0.03), e.CFrame * CFrame.new(hs * 0.04, hs * 0.06, -hs * 0.035), Color3.new(1, 1, 1))
		shine:SetAttribute("Keep", true)
		weld(head, shine)
	end
end

-- ---------------------------------------------------------------- fallback builder
local function buildParts(a: any): Model
	local m = Instance.new("Model")
	m.Name = a.id
	local L = a.len
	local f = a.f or {}
	local c1, c2, c3 = a.c[1], a.c[2], a.c[3]
	local body = a.body
	local tall = (f.tall or 0) * L * 0.3

	local root = part(m, "Root", Vector3.new(0.4, 0.4, 0.4), CFrame.new(), c1)
	root.Transparency = 1
	root.Anchored = true
	m.PrimaryPart = root

	local bw, bh, bl, legH, legW
	if body == "crawler" then
		bw, bh, bl, legH, legW = L * 0.5, L * 0.3, L * 0.75, L * 0.12, L * 0.14
	elseif body == "bird" then
		bw, bh, bl, legH, legW = L * 0.55, L * 0.6, L * 0.55, L * 0.22 + tall * 0.6, L * 0.08
	elseif body == "flyer" then
		bw, bh, bl, legH, legW = L * 0.4, L * 0.4, L * 0.5, L * 0.1, L * 0.07
	elseif body == "hopper" then
		bw, bh, bl, legH, legW = L * 0.45, L * 0.45, L * 0.6, L * 0.18, L * 0.14
	else
		bw, bh, bl, legH, legW = L * 0.42, L * 0.38 * (f.chunky and 1.2 or 1), L * 0.75, L * 0.3 + tall * 0.25, L * 0.14 * (f.chunky and 1.3 or 1)
	end
	local hover = body == "flyer" and L * 0.6 or 0
	local by = legH + bh / 2 + hover
	local bodyP = part(m, "Body", Vector3.new(bw, bh, bl), CFrame.new(0, by, 0), c1, body == "bird" and Enum.PartType.Ball or nil)
	if body == "bird" then
		bodyP.Size = Vector3.new(bh, bh, bh)
	end
	motor("RootJoint", root, bodyP, CFrame.new(0, by, 0))
	-- belly
	local belly = part(m, "Belly", Vector3.new(bw * 0.8, bh * 0.5, bl * 0.7), bodyP.CFrame * CFrame.new(0, -bh * 0.28, 0), c2)
	weld(bodyP, belly)

	-- head
	local hs = (body == "bird" and L * 0.38) or (body == "flyer" and L * 0.34) or L * 0.36 * (f.chunky and 1.1 or 1)
	local neckBase = CFrame.new(0, by + bh * 0.25, -bl / 2 + hs * 0.15)
	local headCF
	if body == "bird" then
		headCF = CFrame.new(0, by + bh / 2 + hs * 0.35 + tall * 0.6, -bh * 0.15)
		neckBase = CFrame.new(0, by + bh * 0.4, -bh * 0.1)
	elseif body == "hopper" then
		headCF = CFrame.new(0, by + bh * 0.45, -bl / 2 - hs * 0.15)
	else
		headCF = CFrame.new(0, by + bh * 0.35 + tall, -bl / 2 - hs * 0.3)
	end
	local head = part(m, "Head", Vector3.new(hs, hs, hs), headCF, c1)
	motor("Neck", bodyP, head, neckBase)
	if tall > 0.2 and body ~= "bird" then
		local nl = (headCF.Position - neckBase.Position).Magnitude
		local mid = (headCF.Position + neckBase.Position) / 2
		local neck = part(m, "NeckPart", Vector3.new(hs * 0.5, nl, hs * 0.5), CFrame.lookAt(mid, headCF.Position) * CFrame.Angles(math.rad(90), 0, 0), c1)
		weld(head, neck)
	end
	-- face
	local front = -hs / 2 - 0.01
	eyes(head, hs, c3, front, hs * 0.1, hs * 0.22)
	if body == "bird" or body == "flyer" and not f.pointEars then
		local beak = part(m, "Beak", Vector3.new(hs * 0.3, hs * 0.18, hs * 0.35), head.CFrame * CFrame.new(0, -hs * 0.08, -hs * 0.6), body == "bird" and Color3.fromRGB(255, 160, 40) or c2)
		weld(head, beak)
	else
		local muzzle = part(m, "Muzzle", Vector3.new(hs * 0.55, hs * 0.38, hs * 0.3), head.CFrame * CFrame.new(0, -hs * 0.2, -hs * 0.6), f.snout and c2 or c2)
		weld(head, muzzle)
		local nose = part(m, "Nose", Vector3.new(hs * 0.2, hs * 0.12, hs * 0.06), muzzle.CFrame * CFrame.new(0, hs * 0.12, -hs * 0.17), Color3.fromRGB(40, 35, 40))
		nose:SetAttribute("Keep", true)
		weld(head, nose)
	end
	local function headAdd(name: string, size: Vector3, off: CFrame, col: Color3)
		local p = part(m, name, size, head.CFrame * off, col)
		weld(head, p)
		return p
	end
	if f.longEars then
		for _, s in { -1, 1 } do
			headAdd("Ear", Vector3.new(hs * 0.22, hs * 1.0, hs * 0.12), CFrame.new(s * hs * 0.22, hs * 0.85, hs * 0.1) * CFrame.Angles(0, 0, -s * 0.15), c1)
			headAdd("EarIn", Vector3.new(hs * 0.12, hs * 0.75, hs * 0.04), CFrame.new(s * hs * 0.24, hs * 0.85, hs * 0.02) * CFrame.Angles(0, 0, -s * 0.15), c2)
		end
	elseif f.floppyEars then
		for _, s in { -1, 1 } do
			headAdd("Ear", Vector3.new(hs * 0.18, hs * 0.6, hs * 0.35), CFrame.new(s * hs * 0.56, 0, 0) * CFrame.Angles(0, 0, s * 0.25), c2)
		end
	elseif f.pointEars then
		for _, s in { -1, 1 } do
			local e = headAdd("Ear", Vector3.new(hs * 0.3, hs * 0.4, hs * 0.12), CFrame.new(s * hs * 0.3, hs * 0.62, 0) * CFrame.Angles(0, 0, -s * 0.2), c1)
			e.Shape = Enum.PartType.Wedge
		end
	elseif f.roundEars or (body == "quad" and not (f.horns or f.antlers or f.horn or f.ossicones)) then
		for _, s in { -1, 1 } do
			headAdd("Ear", Vector3.new(hs * 0.28, hs * 0.28, hs * 0.14), CFrame.new(s * hs * 0.38, hs * 0.55, hs * 0.1), c1)
		end
	end
	if f.horns then
		for _, s in { -1, 1 } do
			headAdd("Horn", Vector3.new(hs * 0.15, hs * 0.55, hs * 0.15), CFrame.new(s * hs * 0.28, hs * 0.7, hs * 0.1) * CFrame.Angles(-0.4, 0, -s * 0.35), Color3.fromRGB(235, 225, 200))
		end
	end
	if f.horn then
		headAdd("Horn", Vector3.new(hs * 0.16, hs * 0.6, hs * 0.16), CFrame.new(0, hs * 0.2, -hs * 0.75) * CFrame.Angles(-0.5, 0, 0), c3)
	end
	if f.antlers then
		for _, s in { -1, 1 } do
			headAdd("Antler", Vector3.new(hs * 0.1, hs * 0.9, hs * 0.1), CFrame.new(s * hs * 0.3, hs * 0.85, 0) * CFrame.Angles(0, 0, -s * 0.4), Color3.fromRGB(200, 170, 120))
			headAdd("Antler", Vector3.new(hs * 0.5, hs * 0.1, hs * 0.1), CFrame.new(s * hs * 0.55, hs * 1.1, 0), Color3.fromRGB(200, 170, 120))
		end
	end
	if f.ossicones then
		for _, s in { -1, 1 } do
			headAdd("Ossicone", Vector3.new(hs * 0.12, hs * 0.35, hs * 0.12), CFrame.new(s * hs * 0.2, hs * 0.65, hs * 0.1), c2)
		end
	end
	if f.tusks then
		for _, s in { -1, 1 } do
			headAdd("Tusk", Vector3.new(hs * 0.1, hs * 0.35, hs * 0.1), CFrame.new(s * hs * 0.22, -hs * 0.35, -hs * 0.7), c3)
		end
	end
	if f.tufts then
		for _, s in { -1, 1 } do
			headAdd("Tuft", Vector3.new(hs * 0.18, hs * 0.3, hs * 0.1), CFrame.new(s * hs * 0.35, hs * 0.6, 0) * CFrame.Angles(0, 0, -s * 0.3), c1)
		end
	end
	if f.crest then
		headAdd("Crest", Vector3.new(hs * 0.1, hs * 0.6, hs * 0.5), CFrame.new(0, hs * 0.7, hs * 0.1) * CFrame.Angles(0.4, 0, 0), c2)
	end
	if f.mask then
		headAdd("Mask", Vector3.new(hs * 1.02, hs * 0.25, hs * 0.2), CFrame.new(0, hs * 0.1, -hs * 0.45), c2)
	end
	if f.bigMane then
		local mane = part(m, "Mane", Vector3.new(hs * 1.6, hs * 1.5, hs * 0.7), head.CFrame * CFrame.new(0, 0, hs * 0.35), c2)
		weld(head, mane)
	end
	if f.mane then
		local mane = part(m, "Mane", Vector3.new(bw * 0.25, bh * 0.35, bl * 0.6), bodyP.CFrame * CFrame.new(0, bh * 0.55, -bl * 0.15), c2)
		weld(bodyP, mane)
	end
	if f.fluffy then
		local fluff = part(m, "Fluff", Vector3.new(bw * 1.15, bh * 1.15, bl * 0.95), bodyP.CFrame, c1)
		fluff.Material = Enum.Material.Sand
		weld(bodyP, fluff)
	end
	if f.spikes then
		for i = -1, 1 do
			local sp = part(m, "Spike", Vector3.new(bw * 0.25, bh * 0.4, bl * 0.18), bodyP.CFrame * CFrame.new(0, bh * 0.6, i * bl * 0.28), c2)
			sp.Shape = Enum.PartType.Wedge
			weld(bodyP, sp)
		end
	end
	if f.shell then
		local sh = part(m, "Shell", Vector3.new(bw * 1.25, bh * 0.9, bl * 1.05), bodyP.CFrame * CFrame.new(0, bh * 0.35, 0), c2)
		sh.Shape = Enum.PartType.Ball
		sh.Size = Vector3.new(bl * 1.1, bl * 1.1, bl * 1.1)
		sh.CFrame = bodyP.CFrame * CFrame.new(0, bh * 0.25, 0)
		weld(bodyP, sh)
	end
	if f.stripes or f.stripe or f.spots then
		for i = -1, 1 do
			local st = part(m, "Mark", Vector3.new(bw * 1.02, bh * (f.spots and 0.25 or 0.18), bl * (f.spots and 0.15 or 0.08)), bodyP.CFrame * CFrame.new(0, bh * 0.15, i * bl * 0.3), c2)
			weld(bodyP, st)
		end
	end
	if f.claws then
		for _, s in { -1, 1 } do
			local cl = part(m, "Claw", Vector3.new(bw * 0.35, bh * 0.45, bl * 0.35), bodyP.CFrame * CFrame.new(s * bw * 0.65, 0, -bl * 0.55), c2)
			weld(bodyP, cl)
		end
	end

	-- legs
	local function leg(name: string, x: number, z: number, h: number, w: number)
		local top = CFrame.new(x, legH + hover, z)
		local p = part(m, name, Vector3.new(w, h, w), top * CFrame.new(0, -h / 2, 0), c1)
		motor(name, bodyP, p, top)
		local foot = part(m, "Foot", Vector3.new(w * 1.05, w * 0.4, w * 1.1), p.CFrame * CFrame.new(0, -h / 2 + w * 0.2, -w * 0.05), c2)
		weld(p, foot)
	end
	if body == "bird" then
		leg("LegL", -bh * 0.2, 0, legH, legW)
		leg("LegR", bh * 0.2, 0, legH, legW)
		for _, p in m:GetChildren() do
			if p.Name == "Foot" and p:IsA("BasePart") then
				p.Color = Color3.fromRGB(255, 160, 40)
			end
		end
	elseif body ~= "flyer" or true then
		local fx, fz = bw / 2 - legW / 2, bl / 2 - legW * 0.8
		local backH = body == "hopper" and legH * 1.2 or legH
		if body == "flyer" then
			leg("LegL", -bw * 0.2, 0, legH, legW)
			leg("LegR", bw * 0.2, 0, legH, legW)
		else
			leg("LegFL", -fx, -fz, legH, legW)
			leg("LegFR", fx, -fz, legH, legW)
			leg("LegBL", -fx, fz, backH, legW * (body == "hopper" and 1.3 or 1))
			leg("LegBR", fx, fz, backH, legW * (body == "hopper" and 1.3 or 1))
		end
	end

	-- tail
	local tailSize = f.bigTail and Vector3.new(bw * 0.4, bh * 0.45, bl * 0.6) or Vector3.new(bw * 0.18, bh * 0.18, bl * 0.35)
	if body == "hopper" and not f.bigTail then
		tailSize = Vector3.new(bw * 0.35, bw * 0.35, bw * 0.35)
	end
	local tailRoot = CFrame.new(0, by + bh * 0.15, bl / 2)
	local tail = part(m, "Tail", tailSize, tailRoot * CFrame.new(0, tailSize.Y * 0.2, tailSize.Z / 2) * CFrame.Angles(f.bigTail and 0.5 or 0.3, 0, 0), f.bigTail and c1 or c1, body == "hopper" and not f.bigTail and Enum.PartType.Ball or nil)
	motor("Tail", bodyP, tail, tailRoot)
	if f.bigTail then
		local tip = part(m, "TailTip", tailSize * Vector3.new(0.9, 0.9, 0.35), tail.CFrame * CFrame.new(0, 0, tailSize.Z * 0.4), c2)
		weld(tail, tip)
	end

	-- wings
	if f.wings or body == "flyer" or f.flippers then
		local ws = f.flippers and Vector3.new(bw * 0.12, bh * 0.6, bl * 0.35) or Vector3.new(L * (body == "flyer" and 0.75 or 0.5), L * 0.06, L * 0.4)
		for _, s in { -1, 1 } do
			local nm = s < 0 and "WingL" or "WingR"
			local pivot = CFrame.new(s * (f.flippers and bh * 0.5 or bw * 0.5), by + bh * 0.25, 0)
			local off = f.flippers and CFrame.new(s * ws.X / 2, -ws.Y * 0.3, 0) or CFrame.new(s * ws.X / 2, 0, 0)
			local w = part(m, nm, ws, pivot * off, f.wings and body ~= "bird" and c2 or c1)
			motor(nm, bodyP, w, pivot)
		end
	end
	if f.glow then
		local light = Instance.new("PointLight")
		light.Color = c2
		light.Range = L * 3
		light.Brightness = 1.5
		light.Parent = bodyP
	end
	return m
end

-- ---------------------------------------------------------------- mesh path (Codex GLBs)
local function buildMesh(template: Model): Model
	local m = template:Clone()
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.4, 0.4, 0.4)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CFrame = CFrame.new()
	root.Parent = m
	m.PrimaryPart = root
	local bodyP = m:FindFirstChild("Body") :: BasePart
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p ~= root then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
		end
	end
	local pv = bodyP:GetAttribute("Pivot") :: Vector3?
	motor("RootJoint", root, bodyP, CFrame.new(pv or bodyP.Position))
	local head = m:FindFirstChild("Head") :: BasePart?
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= root and p ~= bodyP then
			local pivot = p:GetAttribute("Pivot") :: Vector3?
			-- ears ride on the head so they follow head turns; everything else hangs off the body
			local parentPart = (p.Name:sub(1, 3) == "Ear" and head) or bodyP
			motor(p.Name == "Head" and "Neck" or p.Name, parentPart, p, CFrame.new(pivot or p.Position))
		end
	end
	return m
end

-- rec = { id, s = sizeIndex, d = decalIndex }. Returns a Model whose PrimaryPart (Root) sits on the ground at origin.
-- opts.maxLen: cap the displayed length (pens); income is unaffected.
function AnimalRig.build(rec: any, opts: any?): Model
	local a = Config.AnimalById[rec.id]
	local meshes = ReplicatedStorage:FindFirstChild("AnimalMeshes")
	local template = meshes and meshes:FindFirstChild(rec.id)
	local m = if template and template:IsA("Model") then buildMesh(template) else buildParts(a)
	m:SetAttribute("AnimalId", rec.id)
	m:SetAttribute("Body", a.body)
	m:SetAttribute("Len", if template then math.max(m:GetExtentsSize().Z, m:GetExtentsSize().X) else a.len)
	local decal = Config.Decals[rec.d or 1]
	if decal.color then
		for _, p in m:GetDescendants() do
			if p:IsA("MeshPart") then
				-- textured Codex mesh: keep the face/markings, wrap it in a tinted metal/glass shell
				local shell = p:Clone()
				for _, ch in shell:GetChildren() do
					ch:Destroy()
				end
				shell.Name = p.Name .. "Shell"
				shell.TextureID = ""
				local sa = shell:FindFirstChildWhichIsA("SurfaceAppearance")
				if sa then
					sa:Destroy()
				end
				shell.Size = p.Size * 1.04
				shell.CFrame = p.CFrame
				shell.Color = decal.color
				shell.Material = decal.material
				shell.Transparency = decal.material == Enum.Material.Metal and 0.5 or 0.58
				shell.Anchored = false
				shell.Massless = true
				shell:SetAttribute("Pivot", nil)
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = p, shell
				w.Parent = shell
				shell.Parent = m
			elseif p:IsA("BasePart") and p.Name ~= "Root" and not p:GetAttribute("Keep") and not p:IsA("MeshPart") then
				p.Color = decal.color:Lerp(p.Color, 0.15)
				p.Material = decal.material
			end
		end
		if decal.name == "Rainbow" then
			m:SetAttribute("Rainbow", true)
		end
	end
	local scale = Config.Sizes[rec.s or 1].scale
	if opts and opts.maxLen and a.len * scale > opts.maxLen then
		scale = math.max(1, opts.maxLen / a.len)
	end
	if scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:SetAttribute("Scale", scale)
	return m
end

-- ---------------------------------------------------------------- animation
type AnimState = { t: number, joints: { [string]: Motor6D }, len: number, body: string, parts: { BasePart }? }
local cache: { [Model]: AnimState } = setmetatable({}, { __mode = "k" }) :: any

local function state(m: Model): AnimState
	local s = cache[m]
	if not s then
		local joints = {}
		for _, d in m:GetDescendants() do
			if d:IsA("Motor6D") then
				joints[d.Name] = d
			end
		end
		s = { t = math.random() * 10, joints = joints, len = (m:GetAttribute("Len") :: number? or 3) * (m:GetAttribute("Scale") :: number? or 1), body = m:GetAttribute("Body") :: string? or "quad" }
		if m:GetAttribute("Rainbow") then
			local list = {}
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Name ~= "Root" and not p:GetAttribute("Keep") then
					table.insert(list, p)
				end
			end
			s.parts = list
		end
		cache[m] = s
	end
	return s
end

local sin, cos, abs = math.sin, math.cos, math.abs
local function set(j: { [string]: Motor6D }, name: string, cf: CFrame)
	local mo = j[name]
	if mo then
		mo.Transform = cf
	end
end

-- moving: 0 = idle, 1 = full trot (blend in between). Call every frame (client, PreSimulation).
function AnimalRig.animate(m: Model, dt: number, moving: number)
	local s = state(m)
	dt = math.clamp(dt, 0, 0.1) -- a hitch never makes legs teleport
	s.t += dt
	local t, j, L = s.t, s.joints, s.len
	-- ease between idle and walk instead of snapping (callers pass 0/1 flags)
	local target = math.clamp(moving, 0, 1)
	s.mv = (s.mv or target) + (target - (s.mv or target)) * (1 - math.exp(-7 * dt))
	local mv = s.mv
	local idle = 1 - mv
	if s.body == "quad" or s.body == "crawler" then
		local w = s.body == "crawler" and 14 or 10
		local a = sin(t * w) * 0.6 * mv
		set(j, "LegFL", CFrame.Angles(a, 0, 0))
		set(j, "LegBR", CFrame.Angles(a, 0, 0))
		set(j, "LegFR", CFrame.Angles(-a, 0, 0))
		set(j, "LegBL", CFrame.Angles(-a, 0, 0))
		local bob = abs(sin(t * w)) * 0.06 * L * mv + sin(t * 2) * 0.012 * L * idle
		set(j, "RootJoint", CFrame.new(0, bob, 0) * CFrame.Angles(0, s.body == "crawler" and sin(t * w * 0.5) * 0.12 * mv or 0, 0))
		set(j, "Neck", CFrame.Angles(sin(t * w) * 0.06 * mv + sin(t * 1.3) * 0.05 * idle, sin(t * 0.6) * 0.35 * idle, 0))
		set(j, "Tail", CFrame.Angles(0, sin(t * (6 + 6 * mv)) * 0.45, 0))
		set(j, "WingL", CFrame.Angles(0, 0, sin(t * 3) * 0.25 - 0.1))
		set(j, "WingR", CFrame.Angles(0, 0, -sin(t * 3) * 0.25 + 0.1))
	elseif s.body == "hopper" then
		local p = (t * 2.2) % 1
		local hop = sin(p * math.pi)
		-- nose up on take-off, down on landing; continuous across the hop loop (no pop at the wrap)
		set(j, "RootJoint", CFrame.new(0, hop * 0.35 * L * mv + sin(t * 2.5) * 0.01 * L * idle, 0) * CFrame.Angles(-sin(p * math.pi * 2) * 0.2 * mv, 0, 0))
		set(j, "LegBL", CFrame.Angles(hop * 0.9 * mv, 0, 0))
		set(j, "LegBR", CFrame.Angles(hop * 0.9 * mv, 0, 0))
		set(j, "LegFL", CFrame.Angles(-hop * 0.6 * mv, 0, 0))
		set(j, "LegFR", CFrame.Angles(-hop * 0.6 * mv, 0, 0))
		set(j, "Neck", CFrame.Angles(sin(t * 7) * 0.05 * idle, sin(t * 0.8) * 0.3 * idle, 0))
		set(j, "Tail", CFrame.Angles(0, sin(t * 9) * 0.2, 0))
	elseif s.body == "bird" then
		local w = 9
		local a = sin(t * w) * 0.55 * mv
		set(j, "LegL", CFrame.Angles(a, 0, 0))
		set(j, "LegR", CFrame.Angles(-a, 0, 0))
		set(j, "RootJoint", CFrame.new(0, abs(sin(t * w)) * 0.05 * L * mv, 0) * CFrame.Angles(0, 0, sin(t * w) * 0.15 * mv + sin(t * 1.5) * 0.03 * idle))
		set(j, "Neck", CFrame.new(0, 0, -abs(sin(t * w)) * 0.1 * L * mv) * CFrame.Angles(0, sin(t * 0.9) * 0.5 * idle, sin(t * 0.7) * 0.25 * idle))
		local burst = math.clamp((sin(t * 1.7) - 0.86) / 0.08, 0, 1)
		burst = burst * burst * (3 - 2 * burst)
		local flap = (0.05 + 0.55 * burst) * idle + 0.2 * mv
		set(j, "WingL", CFrame.Angles(0, 0, -sin(t * 20) * flap))
		set(j, "WingR", CFrame.Angles(0, 0, sin(t * 20) * flap))
		set(j, "Tail", CFrame.Angles(sin(t * 6) * 0.15, 0, 0))
	else -- flyer
		local fl = sin(t * (10 + 6 * mv))
		set(j, "RootJoint", CFrame.new(0, sin(t * 3) * 0.1 * L, 0) * CFrame.Angles(-0.25 * mv, 0, sin(t * 1.4) * 0.06))
		set(j, "WingL", CFrame.Angles(0, 0, -fl * 0.8))
		set(j, "WingR", CFrame.Angles(0, 0, fl * 0.8))
		set(j, "Neck", CFrame.Angles(0, sin(t * 0.8) * 0.3 * idle, 0))
		set(j, "LegL", CFrame.Angles(0.4, 0, 0))
		set(j, "LegR", CFrame.Angles(0.4, 0, 0))
		set(j, "Tail", CFrame.Angles(sin(t * 4) * 0.2, 0, 0))
	end
	local tw = math.max(0, math.sin(t * 1.3) - 0.85) * 3
	set(j, "EarL", CFrame.Angles(0, 0, tw * 0.4 + mv * math.sin(t * 10) * 0.1))
	set(j, "EarR", CFrame.Angles(0, 0, -tw * 0.4 - mv * math.sin(t * 10) * 0.1))
	if s.parts then
		local c = Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
		for _, p in s.parts do
			p.Color = c
		end
	end
end

return AnimalRig
