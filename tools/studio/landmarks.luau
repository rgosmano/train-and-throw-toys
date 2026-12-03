-- Landmarks: one big blocky set piece per area, standing on the plateau beyond the cliffs so it pokes up over them and
-- reads from the throw camera. Built only from boxes (pixel/voxel style, like the cliffs). Concepts:
-- art/concepts/landmarks/ (Codex job K). Called from build_world.luau inside the zone loop:
--   landmarks.build(zoneFolder, zoneIndex, centre: Vector3 on the plateau top, sx: -1 left / 1 right)
-- Local frame: origin = ground centre, +Y up, -Z faces the lane. Models with a "Spin" attribute (rad/s about their
-- local Z) are turned by the client (WorldController) — windmill sails, radar dish.
local L = {}
L.SCALE = 2.2
local C = Color3.fromRGB

local function newPart(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- B: box by its BOTTOM-centre in the landmark's local frame (x, y = bottom, z)
local function maker(parent: Instance, base: CFrame)
	local function B(name: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, col: Color3, mat: Enum.Material?, rot: CFrame?)
		return newPart(parent, name, Vector3.new(sx, sy, sz), base * CFrame.new(x, y + sy / 2, z) * (rot or CFrame.identity), col, mat)
	end
	-- decoration: no collision, no shadow
	local function D(name: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, col: Color3, mat: Enum.Material?, rot: CFrame?)
		local p = B(name, sx, sy, sz, x, y, z, col, mat, rot)
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		return p
	end
	return B, D
end

-- a gable roof from two tilted slabs along local Z
local function roof(B, w: number, d: number, x: number, y: number, z: number, col: Color3, pitch: number?)
	local a = math.rad(pitch or 32)
	local half = w / 2 / math.cos(a)
	for _, s in { -1, 1 } do
		B("Roof", half + 0.6, 1, d + 1.2, x + s * (w / 4), y + math.tan(a) * w / 4 - 0.5, z, col, nil, CFrame.Angles(0, 0, -s * a))
	end
end

-- a blocky canopy of shaded cubes
local function canopy(D, x: number, y: number, z: number, r: number, col: Color3)
	D("Leaf", r * 2, r * 1.2, r * 2, x, y, z, col)
	D("Leaf", r * 1.4, r, r * 1.4, x + r * 0.4, y + r * 0.9, z - r * 0.3, col:Lerp(Color3.new(1, 1, 1), 0.12))
	D("Leaf", r * 1.2, r * 0.9, r * 1.2, x - r * 0.7, y + r * 0.4, z + r * 0.5, col:Lerp(Color3.new(0, 0, 0), 0.1))
end

local BUILD: { [number]: (Instance, any, any, CFrame) -> () } = {}

-- 1 Backyard Meadow: red barn + windmill with turning sails
BUILD[1] = function(m, B, D, base)
	-- concept 1: red barn with white trim + cream side wing, navy shingle roof, wooden lattice windmill
	local red, white, navy, cream = C(200, 55, 50), C(250, 248, 240), C(45, 60, 95), C(240, 228, 200)
	B("Barn", 14, 12, 18, -8, 0, 0, red)
	B("Wing", 9, 9, 16, 2.5, 0, 1, cream)
	roof(B, 16, 18, -8, 12, 0, navy, 34)
	roof(B, 10, 16, 2.5, 9, 1, navy, 30)
	-- white trim: corners, eave line, roof edge
	for _, x in { -15.1, -0.9 } do
		D("Corner", 0.6, 12, 0.6, x, 0, -9.1, white)
	end
	D("Eave", 14.6, 0.6, 0.5, -8, 11.7, -9.2, white)
	D("RoofEdge", 0.6, 0.6, 19.4, -8, 16.9, 0, white)
	D("Door", 6, 7.5, 0.3, -8, 0, -9.15, C(160, 40, 38))
	D("DoorFrame", 6.8, 0.6, 0.35, -8, 7.5, -9.2, white)
	for _, sgn in { -1, 1 } do
		D("DoorX", 0.6, 9.6, 0.2, -8, -1.1, -9.35, white, nil, CFrame.Angles(0, 0, sgn * math.rad(38)))
		D("DoorSide", 0.6, 7.5, 0.35, -8 + sgn * 3.2, 0, -9.2, white)
	end
	D("Loft", 2.8, 2.8, 0.3, -8, 12.6, -9.15, C(45, 50, 70))
	D("LoftFrame", 3.6, 3.6, 0.25, -8, 12.2, -9.1, white)
	for i = 0, 1 do
		D("WingWin", 1.8, 2, 0.3, 0.5 + i * 4, 4, -7.15, C(70, 110, 150))
	end
	-- flowers by the door
	for i, c in { C(255, 140, 190), C(255, 220, 70), C(255, 255, 255) } do
		D("Flower", 0.9, 0.9, 0.9, -12 + i * 1.3, 0.5, -10.5, c)
		D("Stem", 0.3, 0.6, 0.3, -12 + i * 1.3, 0, -10.5, C(70, 160, 70))
	end
	-- lattice windmill: 4 legs leaning in, cross braces, platform, cap, spinning sails
	local wx, wz, wood = 13, 4, C(135, 90, 55)
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		D("Leg", 0.8, 23, 0.8, wx + c[1] * 2.6, 0, wz + c[2] * 2.6, wood, nil, CFrame.Angles(c[2] * math.rad(-5), 0, c[1] * math.rad(5)))
	end
	for i = 1, 3 do
		local half = 2.6 - i * 0.45
		D("Brace", half * 2 + 0.8, 0.5, 0.5, wx, i * 6, wz - half, wood)
		D("Brace", half * 2 + 0.8, 0.5, 0.5, wx, i * 6, wz + half, wood)
		D("BraceX", 0.5, 0.5, half * 2 + 0.8, wx - half, i * 6, wz, wood)
		D("BraceX", 0.5, 0.5, half * 2 + 0.8, wx + half, i * 6, wz, wood)
	end
	B("MillHouse", 4, 4, 5, wx, 22, wz, C(160, 110, 65))
	B("MillCap", 3, 1.5, 4, wx, 26, wz, red)
	local sails = Instance.new("Model")
	sails.Name = "Sails"
	sails:SetAttribute("Spin", 0.9)
	game:GetService("CollectionService"):AddTag(sails, "Spinner")
	local hubCF = base * CFrame.new(wx, 24, wz - 3)
	newPart(sails, "Hub", Vector3.new(1.6, 1.6, 1), hubCF, red)
	for i = 0, 3 do
		local r = hubCF * CFrame.Angles(0, 0, i * math.pi / 2)
		newPart(sails, "SailArm", Vector3.new(0.5, 10, 0.4), r * CFrame.new(0, 5.5, 0), wood)
		newPart(sails, "Sail", Vector3.new(2.6, 7, 0.25), r * CFrame.new(1.5, 6.5, 0.1), cream)
	end
	sails.WorldPivot = hubCF
	sails.Parent = m
end

-- 2 Whispering Woods: giant tree with a treehouse, ladder, lanterns, rope bridge to a stump platform
BUILD[2] = function(m, B, D, base)
	local bark, wood, leaf = C(110, 75, 45), C(170, 120, 70), C(45, 140, 65)
	B("Trunk", 7, 34, 7, 0, 0, 0, bark)
	B("Root", 11, 3, 11, 0, 0, 0, bark:Lerp(C(0, 0, 0), 0.1))
	for _, r in { { 8, 20, 0, 0.5 }, { -7, 25, 2, -0.6 } } do
		D("Branch", 9, 2, 2, r[1] / 2, r[2], r[3], bark, nil, CFrame.Angles(0, 0, r[4]))
	end
	canopy(D, 0, 32, 0, 12, leaf)
	canopy(D, 9, 24, 2, 7, leaf:Lerp(C(255, 255, 255), 0.08))
	canopy(D, -9, 28, -2, 7, leaf)
	-- treehouse on a deck around the trunk
	B("Deck", 16, 1, 16, 0, 14, 0, wood)
	B("House", 10, 7, 8, 0, 15, -2, C(200, 150, 90))
	roof(B, 12, 9, 0, 22, -2, C(150, 60, 50))
	D("HouseDoor", 2.4, 4, 0.3, 0, 15, -6.15, C(90, 60, 40))
	D("HouseWin", 2, 2, 0.3, 3, 18, -6.15, C(255, 220, 140), Enum.Material.Neon)
	for _, c in { { -7.5, -7.5 }, { 7.5, -7.5 } } do
		D("Rail", 0.5, 2.5, 0.5, c[1], 15, c[2], wood)
		D("Lantern", 1, 1.2, 1, c[1], 17.5, c[2], C(255, 210, 110), Enum.Material.Neon)
	end
	-- ladder down the front
	for i = 0, 6 do
		D("Rung", 3, 0.4, 0.4, 0, 1 + i * 2, -8.5, wood)
	end
	for _, s in { -1, 1 } do
		D("LadderSide", 0.4, 14, 0.4, s * 1.5, 0, -8.5, wood)
	end
	-- red mushrooms at the roots
	for _, c in { { -6, -5 }, { 5, -6 }, { -4, 6 } } do
		D("ShroomStalk", 0.8, 1.2, 0.8, c[1], 0, c[2], C(245, 240, 225))
		D("ShroomCap", 2.2, 1, 2.2, c[1], 1.2, c[2], C(220, 60, 60))
		D("ShroomSpot", 0.5, 0.3, 0.5, c[1] + 0.4, 2.2, c[2], C(255, 255, 255))
	end
	-- rope bridge to a stump platform
	B("Stump", 6, 12, 6, 18, 0, 6, bark)
	B("StumpDeck", 8, 1, 8, 18, 12, 6, wood)
	for i = 0, 5 do
		D("Plank", 2, 0.4, 3, 8 + i * 1.7, 13.2 - math.sin(i / 5 * math.pi) * 1.2, 3, wood)
	end
end

-- 3 Sunny Savanna: mesa arch over a watering hole, acacia tree
BUILD[3] = function(m, B, D, base)
	local rock, rock2 = C(205, 120, 70), C(180, 100, 60)
	for _, s in { -1, 1 } do
		B("Pillar", 7, 10, 8, s * 11, 0, 0, rock)
		B("Pillar", 6, 10, 7, s * 11, 10, 0, rock2)
		B("Pillar", 5, 6, 6, s * 10.5, 20, 0, rock)
	end
	B("Arch", 28, 5, 7, 0, 24, 0, rock2)
	B("ArchTop", 20, 3, 6, 0, 29, 0, rock)
	D("Band", 28.2, 1, 7.2, 0, 23.5, 0, C(230, 160, 100))
	B("Pool", 16, 0.5, 11, 0, 0, -9, C(150, 110, 70))
	D("Water", 14, 0.3, 9, 0, 0.5, -9, C(90, 190, 230), Enum.Material.Glass)
	for i = 1, 4 do
		D("Reed", 0.4, 3, 0.4, -7 + i * 1.2, 0.5, -14, C(120, 170, 70))
	end
	-- acacia: thin trunk, wide flat canopy
	B("AcaciaTrunk", 1.6, 14, 1.6, 19, 0, -6, C(120, 85, 55))
	D("AcaciaBranch", 6, 1, 1, 21, 12, -6, C(120, 85, 55), nil, CFrame.Angles(0, 0, 0.6))
	D("AcaciaTop", 18, 2, 13, 19, 14, -6, C(150, 170, 60))
	D("AcaciaTop", 12, 2, 9, 20, 16, -6, C(165, 185, 70))
end

-- 4 Frosty Tundra: ice castle with two towers + igloo
BUILD[4] = function(m, B, D, base)
	local ice, ice2, snow = C(170, 215, 245), C(140, 190, 230), C(250, 252, 255)
	B("Keep", 18, 14, 12, 0, 0, 2, ice)
	for i = -2, 2 do
		B("Crenel", 2.4, 2, 2.4, i * 4, 14, -3.8, ice2)
	end
	D("Gate", 5, 7, 0.4, 0, 0, -4.2, C(60, 80, 120))
	for _, s in { -1, 1 } do
		B("Tower", 6, 24, 6, s * 11, 0, 0, ice2)
		B("TowerTop", 7, 2, 7, s * 11, 24, 0, ice)
		B("Spire", 4.5, 4, 4.5, s * 11, 26, 0, snow)
		B("Spire", 2.6, 4, 2.6, s * 11, 30, 0, snow)
		B("Spire", 1, 3, 1, s * 11, 34, 0, ice)
		D("TowerWin", 1.6, 2.4, 0.3, s * 11, 16, -3.15, C(120, 220, 255), Enum.Material.Neon)
	end
	D("Flag", 0.3, 4, 0.3, 0, 16, 2, C(120, 120, 140))
	D("FlagCloth", 3, 2, 0.2, 1.6, 18, 2, C(90, 160, 255))
	-- igloo of stepped snow blocks with an entrance tunnel
	local ix, iz = -17, -6
	B("Igloo", 10, 3, 10, ix, 0, iz, snow)
	B("Igloo", 8, 3, 8, ix, 3, iz, snow)
	B("Igloo", 5, 2, 5, ix, 6, iz, snow)
	B("Tunnel", 4, 3, 4, ix, 0, iz - 6, C(235, 242, 250))
	D("TunnelHole", 2.2, 2.2, 0.3, ix, 0, iz - 8.1, C(40, 55, 80))
end

-- 5 Magma Peaks: stepped volcano with lava rivers and a smoke column
BUILD[5] = function(m, B, D, base)
	-- concept 5: dark purple stepped volcano, one lava channel from the crater to a lava ring at the foot, block smoke
	local stone, stone2, lava, lava2 = C(70, 52, 78), C(55, 40, 62), C(255, 120, 30), C(255, 200, 60)
	D("LavaRing", 38, 0.6, 38, 0, 0, 0, lava, Enum.Material.Neon)
	local w = { 34, 28, 22, 17, 12, 8 }
	for i, sz in w do
		B("Volcano", sz, 7, sz, 0, 0.6 + (i - 1) * 7, 0, i % 2 == 0 and stone2 or stone)
	end
	local topY = 0.6 + #w * 7
	D("Crater", 5, 0.6, 5, 0, topY - 0.4, 0, lava2, Enum.Material.Neon)
	-- the channel: on each step a glowing strip down the front face plus a strip across the step
	for i, sz in w do
		local x = (i % 2 == 0) and 1.2 or -0.8
		D("LavaFace", 2.4, 7, 0.4, x, 0.6 + (i - 1) * 7, -sz / 2 - 0.15, lava, Enum.Material.Neon)
		if i < #w then
			D("LavaStep", 2.4, 0.4, (sz - w[i + 1]) / 2 + 0.2, x, 0.6 + i * 7, -(sz + w[i + 1]) / 4, lava2, Enum.Material.Neon)
		end
	end
	-- smoke: a few grey blocks drifting up (static, chunky like the concept) + soft particles
	for i, c in { { 0, 2, 4 }, { 1.5, 6, 3.4 }, { -0.5, 10, 2.8 } } do
		D("Smoke", c[3], c[3] * 0.8, c[3], c[1], topY + c[2], -0.5 * i, C(150, 140, 155))
	end
	local top = D("SmokeSource", 2, 0.2, 2, 0, topY, 0, stone)
	top.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Rate = 5
	pe.Lifetime = NumberRange.new(5, 7)
	pe.Speed = NumberRange.new(4, 7)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 14) })
	pe.Color = ColorSequence.new(C(110, 100, 115), C(170, 165, 175))
	pe.Transparency = NumberSequence.new(0.3, 1)
	pe.Parent = top
end

-- 6 Coral Lagoon: striped lighthouse on rocks + a beached ship hull with mast and sail
BUILD[6] = function(m, B, D, base)
	local rock, red, white = C(130, 125, 120), C(220, 60, 60), C(250, 250, 250)
	B("Rocks", 12, 3, 12, 10, 0, 2, rock)
	B("Rocks", 8, 2, 7, 6, 3, 4, rock:Lerp(C(0, 0, 0), 0.1))
	for i = 0, 5 do
		local s = 7 - i * 0.5
		B("Light", s, 5, s, 10, 3 + i * 5, 2, i % 2 == 0 and red or white)
	end
	B("Gallery", 6, 0.6, 6, 10, 33, 2, C(60, 60, 70))
	D("Lamp", 3.2, 3, 3.2, 10, 33.6, 2, C(255, 240, 150), Enum.Material.Neon)
	B("LightCap", 4.4, 1.5, 4.4, 10, 36.6, 2, red)
	B("LightCap", 2, 1.5, 2, 10, 38.1, 2, red)
	-- ship hull lying a little tilted on the sand
	local tilt = CFrame.Angles(0, math.rad(20), math.rad(8))
	local hull, deck = C(130, 85, 50), C(170, 120, 70)
	B("Hull", 7, 5, 22, -11, 0, -2, hull, nil, tilt)
	B("Hull", 5, 2, 18, -11, -1.5, -2, hull:Lerp(C(0, 0, 0), 0.15), nil, tilt)
	B("Stern", 7, 3, 5, -11.5, 5, 6, hull, nil, tilt)
	D("DeckRail", 7.4, 0.6, 22.2, -11, 5, -2, deck, nil, tilt)
	B("Mast", 0.9, 20, 0.9, -11, 4, -2, C(110, 75, 45))
	D("Sail", 0.3, 9, 9, -11, 10, -2, C(245, 240, 225), nil, CFrame.Angles(0, math.rad(20), 0))
	D("SailStripe", 0.35, 1.2, 9.1, -11, 14, -2, red, nil, CFrame.Angles(0, math.rad(20), 0))
	D("Crow", 2, 1.2, 2, -11, 23, -2, C(110, 75, 45))
	D("Flag", 0.2, 2, 3, -11, 24.4, -0.5, C(30, 30, 35))
end

-- 7 Jungle Ruins: stepped temple pyramid with stairs, top shrine, torches and vines
BUILD[7] = function(m, B, D, base)
	-- concept 7: mossy green stone pyramid, railed staircase, open 4-pillar shrine with a torch platform, vines, torches
	local st, st2, light, sand, moss = C(110, 135, 110), C(95, 118, 95), C(150, 170, 140), C(220, 205, 160), C(60, 150, 70)
	local w = { 30, 24, 18, 12 }
	for i, sz in w do
		B("Tier", sz, 6, sz, 0, (i - 1) * 6, 0, i % 2 == 0 and st2 or st)
		D("Trim", sz + 0.3, 0.8, sz + 0.3, 0, i * 6 - 0.8, 0, light)
		-- carved blocks along each tier face
		for k = -1, 1, 2 do
			D("Carve", 2.4, 1.6, 0.3, k * sz * 0.3, (i - 1) * 6 + 2.2, -sz / 2 - 0.15, light)
		end
	end
	-- staircase with side rails up the lane-facing side
	-- 2 up per 1 back, a touch steeper than the tiers (6 up per 3 back), so every step stays in front of the faces
	for i = 0, 11 do
		D("Stair", 5, 2, 2, 0, i * 2, -16 + i, sand)
		for _, sgn in { -1, 1 } do
			D("StairRail", 1, 2.8, 2, sgn * 3, i * 2, -16 + i, st2)
		end
	end
	-- open shrine: 4 pillars, a lintel platform, a gold block and two torches on top
	for _, c in { { -3.5, -3.5 }, { 3.5, -3.5 }, { -3.5, 3.5 }, { 3.5, 3.5 } } do
		B("Pillar", 1.8, 7, 1.8, c[1], 24, c[2], st2)
	end
	B("Lintel", 11, 1.5, 11, 0, 31, 0, st)
	B("Lintel", 8, 1, 8, 0, 32.5, 0, light)
	D("Gold", 2.6, 2, 2.6, 0, 33.5, 0, C(230, 190, 90))
	for _, sgn in { -1, 1 } do
		D("TopTorch", 1, 1.6, 1, sgn * 4.4, 32.5, -4.4, C(255, 160, 40), Enum.Material.Neon)
		D("SideTorchPost", 1.4, 1.2, 1.4, sgn * 7, 12, -9.4, C(100, 70, 45))
		D("SideTorch", 1.3, 1.8, 1.3, sgn * 7, 13.2, -9.4, C(255, 150, 40), Enum.Material.Neon)
	end
	-- vines down the edges
	for i = 1, 6 do
		D("Vine", 1.2, 1.2, 0.6, 13 - i * 1.6, 18 - i * 3, -9 + i * 0.2, moss)
		D("Vine", 1.2, 1.2, 0.6, -10 + i * 0.8, 12 - i * 2, -14.6, moss:Lerp(C(0, 0, 0), 0.1))
	end
end

-- 8 Cloud Kingdom: castle on a floating cloud island with a waterfall dropping off it
BUILD[8] = function(m, B, D, base)
	local cloud, pink, white = C(250, 248, 255), C(255, 190, 225), C(255, 255, 255)
	local y0 = 12
	B("Cloud", 26, 5, 20, 0, y0, 0, C(255, 215, 240))
	B("Cloud", 18, 3, 14, 2, y0 - 3, 1, cloud:Lerp(C(200, 210, 255), 0.2))
	B("Cloud", 10, 2, 8, 0, y0 - 5, 0, cloud:Lerp(C(200, 210, 255), 0.35))
	for _, c in { { -12, 4 }, { 12, -3 }, { 6, 9 } } do
		D("Puff", 6, 4, 6, c[1], y0 + 2, c[2], white)
	end
	B("Castle", 14, 9, 10, 0, y0 + 5, 3, white)
	roof(B, 15, 11, 0, y0 + 14, 3, C(160, 120, 220))
	for _, s in { -1, 1 } do
		B("Tower", 5, 15, 5, s * 8, y0 + 5, -1, pink)
		B("Spire", 6, 2, 6, s * 8, y0 + 20, -1, C(160, 120, 220))
		B("Spire", 3, 4, 3, s * 8, y0 + 22, -1, C(160, 120, 220))
		D("SpireGold", 1, 1.4, 1, s * 8, y0 + 26, -1, C(240, 200, 90))
		D("Win", 1.4, 2, 0.3, s * 8, y0 + 13, -3.65, C(255, 230, 140), Enum.Material.Neon)
	end
	D("CastleDoor", 3, 5, 0.3, 0, y0 + 5, -2.15, C(200, 140, 190))
	-- waterfall: a glowing ribbon from the island edge to a splash pool on the plateau
	D("Fall", 4, y0 + 4, 0.6, -9, 0, -10.3, C(150, 215, 255), Enum.Material.Neon).Transparency = 0.35
	D("Splash", 8, 0.6, 6, -9, 0, -12, C(190, 235, 255), Enum.Material.Glass)
end

-- 9 Bamboo Grove: 4-tier pagoda with upturned roof corners + a red arched bridge
BUILD[9] = function(m, B, D, base)
	local red, roofC, gold = C(205, 50, 45), C(40, 110, 100), C(240, 190, 60)
	B("Base", 16, 2, 16, 0, 0, 0, C(160, 150, 140))
	local y = 2
	for i, s in { 12, 10, 8, 6 } do
		B("Floor", s, 5, s, 0, y, 0, red)
		D("Window", s * 0.4, 2, 0.3, 0, y + 1.5, -s / 2 - 0.15, C(255, 220, 150), Enum.Material.Neon)
		B("Eave", s + 5, 1, s + 5, 0, y + 5, 0, roofC)
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			D("Curl", 1.4, 1.2, 1.4, c[1] * (s + 4) / 2, y + 5.8, c[2] * (s + 4) / 2, roofC)
		end
		y += 6
		local _ = i
	end
	B("Spire", 1, 5, 1, 0, y, 0, gold)
	D("SpireBall", 1.8, 1.8, 1.8, 0, y + 2, 0, gold)
	-- red arched bridge in front
	for i = -3, 3 do
		local h = (9 - i * i) * 0.35
		D("Bridge", 2.2, 0.8, 4, i * 2, h, -14, red)
		if i % 2 == 0 then
			D("BridgePost", 0.5, 2, 0.5, i * 2, h + 0.8, -15.8, red)
			D("BridgePost", 0.5, 2, 0.5, i * 2, h + 0.8, -12.2, red)
		end
	end
	D("Stream", 4, 0.3, 10, 0, 0, -14, C(110, 190, 230), Enum.Material.Glass)
	for _, sgn in { -1, 1 } do
		for k = 0, 2 do
			local bx, bz = sgn * (11 + k * 1.6), -3 + k * 2.5
			for seg = 0, 4 + k do
				D("Bamboo", 1, 2.8, 1, bx, seg * 3, bz, C(120, 180, 70):Lerp(C(255, 255, 255), (seg % 2) * 0.12))
			end
			D("BambooLeaf", 3, 0.4, 1, bx + sgn, (5 + k) * 3, bz, C(110, 190, 80))
		end
	end
end

-- 10 Crystal Caverns: giant cracked geode with huge glowing crystals bursting out
BUILD[10] = function(m, B, D, base)
	local rock, rock2 = C(85, 72, 110), C(65, 55, 90)
	local rows = { { 18, 6 }, { 24, 7 }, { 24, 7 }, { 18, 6 }, { 10, 4 } }
	local y = 0
	for i, r in rows do
		B("Geode", r[1], r[2], r[1], 0, y, 0, i % 2 == 0 and rock2 or rock)
		y += r[2]
	end
	-- the crack: a glowing slot in the front, crystals bursting out of it at angles
	D("Crack", 8, 18, 0.5, 0, 6, -12.2, C(200, 150, 255), Enum.Material.Neon)
	local cols = { C(120, 230, 255), C(190, 130, 255), C(255, 150, 230) }
	local spikes = { { -3, 8, -12, 0.4, 0.5, 14 }, { 3, 10, -12, -0.3, -0.4, 17 }, { 0, 16, -11, 0.1, 0.6, 12 }, { -6, 12, -10, 0.5, 0.2, 10 }, { 6, 6, -10, -0.5, 0.1, 11 }, { 0, 30, 0, 0, 0.3, 14 }, { 4, 28, 3, -0.4, 0, 10 } }
	for i, s in spikes do
		local col = cols[i % #cols + 1]
		D("Crystal", 3, s[6], 3, s[1], s[2], s[3], col, Enum.Material.Neon, CFrame.Angles(-0.6 + s[4] * 0.3, s[5], s[4]))
		D("CrystalTip", 1.6, 2.5, 1.6, s[1], s[2] + s[6], s[3], col:Lerp(C(255, 255, 255), 0.3), Enum.Material.Neon, CFrame.Angles(-0.6 + s[4] * 0.3, s[5], s[4]))
	end
end

-- 11 Starlight Moon: moon base dome, radar dish (spinning), rocket on a launch tower
BUILD[11] = function(m, B, D, base)
	local white, grey, red = C(235, 238, 245), C(150, 155, 170), C(220, 70, 80)
	-- dome from stepped boxes
	B("Dome", 14, 3, 14, -10, 0, 2, white)
	B("Dome", 11, 3, 11, -10, 3, 2, white)
	B("Dome", 7, 2.5, 7, -10, 6, 2, white)
	D("DomeWin", 6, 1.2, 0.3, -10, 4, -3.65, C(120, 200, 255), Enum.Material.Neon)
	D("Airlock", 3, 3, 3, -10, 0, -6.5, grey)
	-- radar dish on a mast (the dish model spins)
	B("DishMast", 1, 10, 1, -19, 0, -4, grey)
	local dish = Instance.new("Model")
	dish.Name = "Dish"
	dish:SetAttribute("Spin", 0.4)
	dish:SetAttribute("SpinAxis", "Y")
	game:GetService("CollectionService"):AddTag(dish, "Spinner")
	local dcf = base * CFrame.new(-19, 10.5, -4)
	newPart(dish, "DishHub", Vector3.new(1.6, 1.6, 1.6), dcf, grey)
	newPart(dish, "DishPlate", Vector3.new(7, 0.6, 7), dcf * CFrame.new(0, 1.5, -1) * CFrame.Angles(math.rad(-50), 0, 0), white)
	newPart(dish, "DishHorn", Vector3.new(0.5, 3, 0.5), dcf * CFrame.new(0, 2.5, -3) * CFrame.Angles(math.rad(-50), 0, 0), red)
	dish.WorldPivot = dcf
	dish.Parent = m
	-- launch tower lattice + rocket
	B("Pad", 14, 1.5, 14, 10, 0, 2, grey)
	for i = 0, 7 do
		D("Tower", 1, 5, 1, 16, 1.5 + i * 5, -2, C(200, 80, 60))
		D("Tower", 1, 5, 1, 16, 1.5 + i * 5, 4, C(200, 80, 60))
		D("Brace", 1, 0.6, 6, 16, 1.5 + i * 5 + 4.4, 1, C(200, 80, 60))
	end
	B("Rocket", 5, 22, 5, 10, 1.5, 1, white)
	B("Nose", 3.6, 4, 3.6, 10, 23.5, 1, C(235, 100, 150))
	B("Nose", 2, 3, 2, 10, 27.5, 1, C(235, 100, 150))
	for _, f in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
		B("Fin", f[1] ~= 0 and 3 or 0.8, 6, f[2] ~= 0 and 3 or 0.8, 10 + f[1] * 3, 1.5, 1 + f[2] * 3, red)
	end
	D("Porthole", 1.8, 1.8, 0.3, 10, 16, -1.65, C(120, 220, 255), Enum.Material.Neon)
	D("Stripe", 5.2, 1, 5.2, 10, 10, 1, red)
end

function L.build(parent: Instance, zi: number, centre: Vector3, sx: number)
	local f = BUILD[zi]
	if not f then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Landmark" .. zi
	-- face the lane: local -Z points toward x = 0
	local base = CFrame.lookAt(centre, centre + Vector3.new(-sx, 0, 0))
	local B, D = maker(m, base)
	f(m, B, D, base)
	m.WorldPivot = base
	-- built at "toy" scale, then blown up so they tower over the cliffs (pivot = ground centre, so they stay grounded)
	m:ScaleTo(L.SCALE)
	m.Parent = parent
	return m
end

return L
