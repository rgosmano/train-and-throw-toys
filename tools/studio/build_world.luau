-- Builds the whole map in EDIT mode. Run: python tools/studio/sync.py run tools/studio/build_world.luau
-- Re-runnable: destroys and rebuilds Workspace.World, Plots, Gym, ToyShop, SellShack, RobuxShop, IndexBoard.
local RS = game:GetService("ReplicatedStorage")
-- fresh clone: the plugin caches required modules between runs and could hand back a stale Config
local _fresh = RS.Shared.Config:Clone()
_fresh.Parent = game:GetService("ServerStorage")
local Config = require(_fresh)
_fresh:Destroy()
local Lighting = game:GetService("Lighting")

for _, n in { "World", "Plots", "Gym", "ToyShop", "SellShack", "RobuxShop", "IndexBoard", "ThrowPad", "Baseplate", "SpawnLocation" } do
	local x = workspace:FindFirstChild(n)
	if x then
		x:Destroy()
	end
end

-- flat floor/top slabs: their shadows only fall under the floor, so they skip the shadow pass (~5.7k parts, a big
-- saving on phones, no visible change)
local NO_SHADOW = { Mat = true, Top = true, Path = true }
local leafStep = 0
local function P(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	if name == "Leaf" then
		-- stacked canopy cubes of equal width would share faces and flicker: give each a tiny size step
		leafStep = (leafStep + 1) % 7
		size += Vector3.new(1, 0, 1) * leafStep * 0.03
	end
	if NO_SHADOW[name] then
		p.CastShadow = false
	end
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
local function M(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local function F(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local C = Color3.fromRGB
local function sign(parent, text, cf, size, bg, fg)
	local board = P(parent, "Sign", size, cf, bg or C(255, 255, 255))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = fg or C(255, 255, 255)
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Color = C(30, 25, 40)
	st.Parent = t
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = t
	t.Parent = sg
	sg.Parent = board
	return board, t
end
local function prompt(parent: BasePart, action, object, key)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp:SetAttribute("Use", key)
	pp.Parent = parent
	return pp
end

game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor -- lane + meter UI are landscape
-- ------------------------------------------------------------------ pixel style kit
-- Ren 2026-11-25: "get rid of the blocks design for the areas, making more pixely".
-- Everything below is built from square voxels with 3-shade noise: checkered dirt cliffs whose grass (or snow /
-- lava) top drips down the face in pixel steps, cube trees, square fences.
local VOX = 6
local function shade(list, a, b, c)
	-- deterministic 3-shade pick so the pattern looks hand-placed, not striped
	local h = math.floor(math.abs(a * 73856093 + b * 19349663 + (c or 0) * 83492791)) % 997
	return list[h % #list + 1]
end
-- cliff: `cf` sits on the ground at the start of the wall; RightVector runs along the wall, LookVector faces the
-- playfield. Tier t is TIER_DEPTH deep behind the face and t*TIER_HEIGHT tall (stepped back like a staircase).
local TIER_DEPTH, TIER_HEIGHT = 10, 12
local function pixelCliff(parent, cf, len, tiers, pal, seed)
	local rng = Random.new(seed)
	local rot = cf.Rotation
	local function at(a, y, d)
		return CFrame.new(cf:PointToWorldSpace(Vector3.new(a, y, d))) * rot
	end
	for t = 1, tiers do
		local d0 = (t - 1) * TIER_DEPTH
		-- solid core behind the face (only its ends ever show)
		P(parent, "Core", Vector3.new(len, t * TIER_HEIGHT, TIER_DEPTH - 1), at(len / 2, t * TIER_HEIGHT / 2, d0 + 1 + (TIER_DEPTH - 1) / 2), pal.dirt[2])
		local rows = TIER_HEIGHT / VOX
		local band = (t - 1) * TIER_HEIGHT
		-- upper tiers are far from the camera: twice-as-wide pixels there halve the part count
		local cols = math.max(1, math.floor(len / (VOX * (t == 1 and 1 or 2))))
		local vz = len / cols
		for c = 0, cols - 1 do
			-- checkered dirt face
			for r = 0, rows - 1 do
				local v = P(parent, "Vox", Vector3.new(vz, VOX, 1), at(c * vz + vz / 2, band + r * VOX + VOX / 2, d0 + 0.5), shade(pal.dirt, c, r, t + seed))
				v.CastShadow = false
			end
		end
		-- grass lip over the top edge: a 5.4-stud pixel drip on ~40% of columns, otherwise a 2.4-stud lip;
		-- neighbouring straight lips merge into one part (up to 3 columns) to keep the part count down
		local c = 0
		while c < cols do
			local drip = rng:NextNumber() < 0.4
			local n = 1
			if not drip then
				while c + n < cols and n < 3 and rng:NextNumber() >= 0.4 do
					n += 1
				end
			end
			local lip = drip and 5.4 or 2.4
			local g = P(parent, "Lip", Vector3.new(vz * n, lip, 1.2), at((c + n / 2) * vz, band + TIER_HEIGHT - lip / 2 + 1.2, d0 + 0.3), shade(pal.top, c, t), pal.topMat or Enum.Material.SmoothPlastic)
			g.CastShadow = false
			c += n
		end
		-- top surface (grass / snow / lava crust) in 3-column strips, shaded per strip
		for c = 0, cols - 1, 3 do
			local n = math.min(3, cols - c)
			P(parent, "Top", Vector3.new(vz * n, 1.2, TIER_DEPTH), at((c + n / 2) * vz, t * TIER_HEIGHT + 0.6, d0 + TIER_DEPTH / 2), shade(pal.top, c, t, 7), pal.topMat or Enum.Material.SmoothPlastic)
		end
	end
end
-- cube tree: square trunk + stacked shaded canopy cubes (pine = narrowing stack)
local function voxelTree(parent, cf, leaf, trunk, pine, h)
	h = h or 1
	if pine == "bamboo" then
		-- a clump of 3-4 segmented bamboo stalks with leaf tufts near the top
		for k = 0, 3 do
			local off = cf * CFrame.new(math.cos(k * 1.7) * 1.6 * h, 0, math.sin(k * 1.7) * 1.6 * h)
			local tall = (14 + (k % 3) * 3) * h
			for seg = 0, math.floor(tall / 3) - 1 do
				P(parent, "Bamboo", Vector3.new(1.1 * h, 2.8 * h, 1.1 * h), off * CFrame.new(0, seg * 3 * h + 1.4 * h, 0), trunk:Lerp(Color3.new(1, 1, 1), (seg % 2) * 0.12))
			end
			P(parent, "BambooLeaf", Vector3.new(3.5 * h, 0.5 * h, 1.2 * h), off * CFrame.new(1.4 * h, tall - 2 * h, 0) * CFrame.Angles(0, k, -0.3), leaf)
		end
		return
	elseif pine == "spire" then
		-- tall glowing crystal spire cluster
		for k = 0, 2 do
			local hgt = (10 - k * 2.5) * h
			P(parent, "Spire", Vector3.new((2.4 - k * 0.5) * h, hgt, (2.4 - k * 0.5) * h), cf * CFrame.new(k * 1.6 * h - 1.6 * h, hgt / 2, (k % 2) * 1.2 * h) * CFrame.Angles(0.12 * (k - 1), k, 0.1 * (1 - k)), k == 1 and leaf or leaf:Lerp(Color3.fromRGB(190, 130, 255), 0.6), Enum.Material.Neon)
		end
		return
	elseif pine == "starlamp" then
		-- a moon-base star lamp: thin pole, cross-shaped glowing star on top
		P(parent, "Pole", Vector3.new(0.8 * h, 9 * h, 0.8 * h), cf * CFrame.new(0, 4.5 * h, 0), trunk)
		P(parent, "StarH", Vector3.new(3.2 * h, 1 * h, 1 * h), cf * CFrame.new(0, 9.8 * h, 0), leaf, Enum.Material.Neon)
		P(parent, "StarV", Vector3.new(1 * h, 3.2 * h, 1 * h), cf * CFrame.new(0, 9.8 * h, 0), leaf, Enum.Material.Neon)
		return
	end
	if pine == "palm" then
		-- palm: tall leaning segmented trunk + four flat fronds in a cross + a coconut cluster
		for i = 0, 4 do
			P(parent, "Trunk", Vector3.new(1.8, 2.4 * h, 1.8), cf * CFrame.new(i * 0.35 * h, (1.2 + i * 2.4) * h, 0), trunk:Lerp(Color3.new(0, 0, 0), (i % 2) * 0.1))
		end
		local top = cf * CFrame.new(1.75 * h, 12.4 * h, 0)
		for k = 0, 3 do
			P(parent, "Frond", Vector3.new(1.6 * h, 1 * h, 7 * h), top * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, -0.6 * h, -3 * h) * CFrame.Angles(-0.25, 0, 0), leaf:Lerp(Color3.new(1, 1, 1), (k % 2) * 0.1))
		end
		P(parent, "Coconut", Vector3.new(1.4 * h, 1.4 * h, 1.4 * h), top * CFrame.new(0.6 * h, -1.2 * h, 0.4 * h), Color3.fromRGB(120, 80, 45))
		return
	end
	P(parent, "Trunk", Vector3.new(2, 6 * h, 2), cf * CFrame.new(0, 3 * h, 0), trunk)
	if pine then
		for i, w in { 9, 7, 5, 3 } do
			P(parent, "Leaf", Vector3.new(w * h, 3 * h, w * h), cf * CFrame.new(0, (5 + i * 2.6) * h, 0), leaf:Lerp(Color3.new(1, 1, 1), (i % 2) * 0.1))
		end
	else
		P(parent, "Leaf", Vector3.new(8 * h, 6 * h, 8 * h), cf * CFrame.new(0, 9 * h, 0), leaf)
		P(parent, "Leaf", Vector3.new(5 * h, 4 * h, 5 * h), cf * CFrame.new(1.2 * h, 13.5 * h, -0.8 * h), leaf:Lerp(Color3.new(1, 1, 1), 0.12))
		P(parent, "Leaf", Vector3.new(3 * h, 3 * h, 3 * h), cf * CFrame.new(-3.5 * h, 8 * h, 2.5 * h), leaf:Lerp(Color3.new(0, 0, 0), 0.12))
	end
end
local function voxelBush(parent, cf, leaf, accent)
	P(parent, "Bush", Vector3.new(5, 3, 4), cf * CFrame.new(0, 1.5, 0), leaf)
	P(parent, "Bush", Vector3.new(3, 2, 3), cf * CFrame.new(1, 3.8, 0.4), leaf:Lerp(Color3.new(1, 1, 1), 0.12))
	if accent then
		P(parent, "Berry", Vector3.new(1, 1, 1), cf * CFrame.new(-1.6, 3.2, -2), accent)
		P(parent, "Berry", Vector3.new(1, 1, 1), cf * CFrame.new(1.9, 2.2, -2), accent)
	end
end

-- ------------------------------------------------------------------ lighting
Lighting.ClockTime = 13.5
Lighting.Brightness = 2.6
Lighting.OutdoorAmbient = C(150, 150, 160)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.4
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atm.Density = 0.22
atm.Haze = 0.6
atm.Color = C(200, 230, 255)
atm.Decay = C(150, 190, 240)
atm.Parent = Lighting
local cc = Lighting:FindFirstChild("Grade") or Instance.new("ColorCorrectionEffect")
cc.Name = "Grade"
cc.Saturation = 0.18
cc.Contrast = 0.06
cc.Parent = Lighting

local World = F(workspace, "World")
local W = Config.World
local half = W.laneWidth / 2
local laneLen = W.zoneLength * #Config.Zones

-- ------------------------------------------------------------------ hub
local hub = F(World, "Hub")
local hubGround = P(hub, "Ground", Vector3.new(300.4, 4, 240.4), CFrame.new(0, -2, -60), C(110, 205, 80), Enum.Material.Grass)
-- foam play-mat tiles with embossed shapes (same style as the lane)
hubGround.Color = C(70, 150, 60)
for x = -145, 145, 10 do
	for z = -175, 55, 10 do
		local col3 = shade({ C(110, 205, 80), C(96, 188, 70), C(120, 214, 90) }, x / 10, z / 10)
		P(hub, "Mat", Vector3.new(10, 0.3, 10), CFrame.new(x, 0.05, z), col3)
	end
	task.wait()
end
-- alphabet-block walls around the hub (two tiers)
local HUB_BLOCKS = { C(255, 125, 125), C(120, 185, 255), C(255, 210, 90), C(140, 215, 140), C(200, 150, 255) }
local HUB_PAL = {
	dirt = { C(150, 100, 60), C(132, 86, 50), C(165, 112, 68) },
	top = { C(95, 200, 70), C(80, 180, 60), C(110, 215, 85) },
}
local function hubWall(from, to, faceDir)
	-- orient so LookVector = faceDir (pixelCliff faces its LookVector)
	if (to - from).Unit:Cross(Vector3.yAxis):Dot(faceDir) > 0 then
		from, to = to, from
	end
	local dir = (to - from).Unit
	pixelCliff(hub, CFrame.fromMatrix(from, dir, Vector3.yAxis), (to - from).Magnitude, 2, HUB_PAL, math.floor(from.X + from.Z))
end
local function hubWallOld(from, to, faceDir)
	local dir = (to - from).Unit
	local len = (to - from).Magnitude
	local k = 0
	for s = 6, len - 6, 12 do
		k += 1
		for t = 1, 2 do
			local col3 = HUB_BLOCKS[(k + t) % #HUB_BLOCKS + 1]
			local pos = from + dir * s + faceDir * (-(t - 1) * 10) + Vector3.new(0, (t - 1) * 12 + 6, 0)
			local b = P(hub, "Block", Vector3.new(12, 12, 10), CFrame.lookAt(pos, pos + faceDir), col3)
			local hubLetters = (Config.WorldArt and Config.WorldArt.blockLetters) or {}
			if hubLetters[1] and hubLetters[1] ~= "" then
				local tx = Instance.new("Texture")
				tx.Texture = hubLetters[(k + t) % #hubLetters + 1]
				tx.Face = Enum.NormalId.Front
				tx.StudsPerTileU, tx.StudsPerTileV = 12, 12
				tx.Color3 = col3
				tx.Parent = b
				continue
			end
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 8
			sg.MaxDistance = 200
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(0.8, 0.8)
			l.Position = UDim2.fromScale(0.1, 0.1)
			l.BackgroundTransparency = 1
			l.Font = Enum.Font.FredokaOne
			l.TextScaled = true
			l.Text = ("TOYBOX"):sub((k % 6) + 1, (k % 6) + 1)
			l.TextColor3 = col3:Lerp(C(0, 0, 0), 0.25)
			l.Parent = sg
			sg.Parent = b
		end
	end
end
hubWall(Vector3.new(-155, 0, 50), Vector3.new(-155, 0, -180), Vector3.new(1, 0, 0))
hubWall(Vector3.new(155, 0, -180), Vector3.new(155, 0, 50), Vector3.new(-1, 0, 0))
hubWall(Vector3.new(-150, 0, -185), Vector3.new(150, 0, -185), Vector3.new(0, 0, 1))
-- path from spawn to throw pad
for px = -4, 4, 8 do -- pixel path: 8-stud tan checker
	for pz = -66, 46, 8 do
		P(hub, "Path", Vector3.new(8, 0.3, 8), CFrame.new(px, 0.12, pz), shade({ C(235, 215, 160), C(222, 198, 140), C(244, 228, 182) }, px, pz))
	end
end

local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"
spawn.Anchored = true
spawn.Size = Vector3.new(12, 1, 12)
spawn.CFrame = CFrame.new(0, 0.5, 30) * CFrame.Angles(0, math.pi, 0)
spawn.Color = C(255, 220, 90)
spawn.Material = Enum.Material.SmoothPlastic
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = workspace

-- throw pad
local padM = M(workspace, "ThrowPad")
local pad = P(padM, "Pad", Vector3.new(1, W.throwPadRadius * 2, W.throwPadRadius * 2), CFrame.new(W.throwPad.X, 0.3, W.throwPad.Z) * CFrame.Angles(0, 0, math.rad(90)), C(255, 200, 50), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
P(padM, "Ring", Vector3.new(0.8, W.throwPadRadius * 2 + 2, W.throwPadRadius * 2 + 2), CFrame.new(W.throwPad.X, 0.2, W.throwPad.Z) * CFrame.Angles(0, 0, math.rad(90)), C(255, 255, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
pad:SetAttribute("ThrowPad", true)
sign(padM, "THROW HERE!", CFrame.new(0, 14, W.throwLineZ - 2), Vector3.new(26, 5, 0.5), C(255, 120, 40))
-- arrows on the ground pointing down the lane
for i = 0, 3 do
	local a = P(padM, "Arrow", Vector3.new(4, 0.3, 4), CFrame.new(0, 0.4, W.throwLineZ + 8 + i * 10) * CFrame.Angles(0, math.rad(45), 0), C(255, 240, 90), Enum.Material.Neon)
	a.CanCollide = false
end
-- throw line
P(padM, "Line", Vector3.new(W.laneWidth, 0.35, 1.5), CFrame.new(0, 0.2, W.throwLineZ), C(255, 255, 255), Enum.Material.Neon)

-- ------------------------------------------------------------------ lane + zones: "Giant Toy Box"
-- Spliced into build_world.luau. Same density as the genre leaders (every ground tile has detail,
-- tall stepped cliffs with caps, props on top, clouds) but built from giant toys: foam play-mat
-- floor, stacked alphabet blocks, crayon fences, toy trees. Uses Codex art when installed:
--   ReplicatedStorage.Shared.Config.WorldArt (texture ids) and ServerStorage.Props.Props.<Name> (GLB props).
local lane = F(World, "Lane")
local ART = Config.WorldArt or {}
local PropLib = game.ServerStorage:FindFirstChild("Props") and game.ServerStorage.Props:FindFirstChild("Props")
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
local BLOCKS = {
	{ C(255, 125, 125), C(120, 185, 255), C(255, 210, 90), C(140, 215, 140), C(200, 150, 255) },
	{ C(160, 115, 75), C(105, 150, 90), C(205, 165, 115), C(85, 120, 80), C(185, 140, 95) },
	{ C(240, 160, 80), C(250, 200, 110), C(220, 120, 70), C(255, 225, 150), C(200, 140, 90) },
	{ C(165, 210, 255), C(235, 245, 255), C(130, 185, 240), C(205, 230, 255), C(150, 170, 230) },
	{ C(75, 65, 85), C(255, 120, 40), C(55, 48, 60), C(220, 80, 40), C(120, 70, 140) },
	{ C(40, 150, 170), C(250, 225, 170), C(255, 140, 150), C(90, 200, 210), C(245, 245, 235) },
	{ C(70, 110, 60), C(120, 130, 105), C(90, 160, 70), C(150, 140, 110), C(60, 90, 55) },
	{ C(150, 130, 220), C(255, 255, 255), C(255, 200, 235), C(200, 220, 255), C(255, 235, 150) },
	{ C(90, 140, 70), C(255, 170, 200), C(150, 200, 95), C(200, 60, 60), C(245, 235, 210) },
	{ C(60, 50, 90), C(150, 230, 255), C(190, 120, 255), C(84, 74, 118), C(255, 160, 240) },
	{ C(70, 75, 110), C(205, 208, 222), C(255, 230, 140), C(150, 120, 255), C(255, 120, 230) },
}
local CRAYONS = { C(235, 60, 60), C(255, 160, 40), C(255, 220, 60), C(70, 190, 90), C(60, 140, 240), C(160, 90, 230) }
local TILE = 10
local TIER_W, TIER_H, SEG = 10, 12, 12

local function textureOn(part, id, face, studs, tint, transp)
	if not id or id == "" then
		return
	end
	local t = Instance.new("Texture")
	t.Texture = id
	t.Face = face
	t.StudsPerTileU = studs
	t.StudsPerTileV = studs
	t.Color3 = tint
	t.Transparency = transp or 0
	t.Parent = part
end

local function blockFace(part, face, color, letter)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 8
	sg.MaxDistance = 200
	sg.LightInfluence = 1
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -16, 1, -16)
	frame.Position = UDim2.fromOffset(8, 8)
	frame.BackgroundTransparency = 1
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = color:Lerp(Color3.new(1, 1, 1), 0.35)
	st.Parent = frame
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 7)
	cr.Parent = frame
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(0.8, 0.8)
	l.Position = UDim2.fromScale(0.1, 0.1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = letter
	l.TextColor3 = color:Lerp(Color3.new(0, 0, 0), 0.25)
	l.Parent = frame
	frame.Parent = sg
	sg.Parent = part
end

local function propFromLib(parent, name, cf, height)
	local tpl = PropLib and PropLib:FindFirstChild(name)
	if not tpl then
		return false
	end
	local m = tpl:Clone()
	local _, size = m:GetBoundingBox()
	if height then
		m:ScaleTo(height / math.max(size.Y, 0.1))
	end
	local bcf, bsz = m:GetBoundingBox()
	m:PivotTo(cf * CFrame.new(0, bsz.Y / 2, 0) * bcf:ToObjectSpace(m:GetPivot()))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
		end
	end
	m.Parent = parent
	return true
end

-- part-built fallbacks for the toy props (replaced automatically by Codex GLBs of the same name)
local function pegTree(parent, cf, green)
	if propFromLib(parent, "PegTree", cf, 14) then
		return
	end
	P(parent, "Trunk", Vector3.new(1.6, 7, 1.6), cf * CFrame.new(0, 3.5, 0), C(190, 140, 90), Enum.Material.Wood)
	P(parent, "Canopy", Vector3.new(7, 7, 7), cf * CFrame.new(0, 8.5, 0), green, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	P(parent, "Canopy2", Vector3.new(5, 5, 5), cf * CFrame.new(0, 12, 0), green:Lerp(Color3.new(1, 1, 1), 0.15), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
end
local function lollipop(parent, cf, col)
	if propFromLib(parent, "LollipopTree", cf, 12) then
		return
	end
	P(parent, "Stick", Vector3.new(0.8, 8, 0.8), cf * CFrame.new(0, 4, 0), C(250, 250, 245))
	P(parent, "Pop", Vector3.new(1.4, 6, 6), cf * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0), col, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	P(parent, "Swirl", Vector3.new(1.5, 3.4, 3.4), cf * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0), C(255, 255, 255), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
end
local function crayon(parent, cf, col, len)
	if propFromLib(parent, "GiantCrayon", cf, len) then
		return
	end
	P(parent, "Crayon", Vector3.new(len * 0.8, 2.2, 2.2), cf * CFrame.new(0, len * 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	P(parent, "Wrap", Vector3.new(len * 0.35, 2.3, 2.3), cf * CFrame.new(0, len * 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)), C(250, 250, 250), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	P(parent, "Tip", Vector3.new(len * 0.2, 1.3, 1.3), cf * CFrame.new(0, len * 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), col:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
end
local function duck(parent, cf)
	if propFromLib(parent, "RubberDuck", cf, 6) then
		return
	end
	P(parent, "Body", Vector3.new(5, 4, 6), cf * CFrame.new(0, 2, 0), C(255, 215, 50), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	P(parent, "Head", Vector3.new(3.2, 3.2, 3.2), cf * CFrame.new(0, 4.8, -1.6), C(255, 215, 50), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	P(parent, "Beak", Vector3.new(1.6, 0.7, 1.4), cf * CFrame.new(0, 4.6, -3.3), C(255, 140, 30))
end
local function rings(parent, cf)
	if propFromLib(parent, "StackingRings", cf, 8) then
		return
	end
	P(parent, "Pole", Vector3.new(0.8, 8, 0.8), cf * CFrame.new(0, 4, 0), C(240, 220, 180), Enum.Material.Wood)
	for i, col in { C(235, 60, 60), C(255, 160, 40), C(255, 220, 60), C(70, 190, 90), C(60, 140, 240) } do
		local d = 6 - i * 0.8
		P(parent, "Ring", Vector3.new(1.3, d, d), cf * CFrame.new(0, 0.65 + (i - 1) * 1.35, 0) * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
end
local ZONE_PROPS = {
	{ "FlowerPinwheel", "PicnicBasket", "WateringCan" },
	{ "CardboardPine", "ToadstoolStool", "AcornPlush" },
	{ "SandPail", "SandCastle", "CardboardAcacia" },
	{ "IceCubeStack", "SnowGlobe", "CottonPine" },
	{ "PlayDoughVolcano", "CrayonSpike", "LavaLamp" },
	{ "SandPail", "SandCastle", "PicnicBasket" },
	{ "CardboardPine", "ToadstoolStool", "AcornPlush" },
	{ "CottonPine", "SnowGlobe", "FlowerPinwheel" },
	{ "CardboardPine", "FlowerPinwheel", "PicnicBasket" },
	{ "IceCubeStack", "LavaLamp", "SnowGlobe" },
	{ "SnowGlobe", "LavaLamp", "Marble" },
}
local ZONE_TREE = { C(90, 200, 90), C(50, 140, 70), C(160, 190, 70), C(235, 245, 255), C(90, 70, 100), C(60, 190, 110), C(30, 120, 50), C(255, 190, 230), C(110, 190, 80), C(150, 230, 255), C(255, 230, 140) }
local ZONE_PIX = {
	{ dirt = { C(150, 100, 60), C(132, 86, 50), C(165, 112, 68) }, top = { C(95, 200, 70), C(80, 180, 60), C(110, 215, 85) }, trunk = C(120, 80, 50), leaf = C(80, 190, 70), accent = C(255, 110, 150) },
	{ dirt = { C(100, 72, 48), C(86, 60, 40), C(114, 82, 55) }, top = { C(50, 150, 70), C(40, 130, 60), C(62, 165, 80) }, trunk = C(85, 60, 40), leaf = C(40, 125, 60), pine = true, accent = C(230, 60, 60) },
	{ dirt = { C(225, 170, 95), C(205, 150, 80), C(238, 185, 110) }, top = { C(230, 200, 90), C(214, 182, 70), C(244, 214, 110) }, trunk = C(150, 105, 65), leaf = C(150, 180, 70), accent = C(255, 140, 60) },
	{ dirt = { C(150, 185, 225), C(130, 165, 210), C(170, 200, 235) }, top = { C(245, 250, 255), C(228, 238, 252), C(255, 255, 255) }, trunk = C(110, 90, 80), leaf = C(235, 245, 255), pine = true, accent = C(150, 220, 255) },
	{ dirt = { C(62, 52, 62), C(48, 40, 50), C(76, 64, 74) }, top = { C(255, 120, 40), C(240, 90, 30), C(255, 160, 60) }, topMat = Enum.Material.Neon, trunk = C(40, 34, 40), leaf = C(90, 70, 100), accent = C(255, 150, 50) },
	-- 6 Coral Lagoon: pale sandstone, tropical grass, palms
	{ dirt = { C(245, 222, 168), C(230, 205, 150), C(252, 234, 188) }, top = { C(70, 205, 120), C(55, 185, 105), C(90, 220, 140) }, trunk = C(200, 160, 100), leaf = C(60, 190, 110), palm = true, accent = C(255, 140, 150) },
	-- 7 Jungle Ruins: mossy stone, deep jungle canopy
	{ dirt = { C(118, 126, 104), C(100, 108, 90), C(134, 142, 118) }, top = { C(40, 150, 55), C(30, 128, 45), C(55, 170, 70) }, trunk = C(95, 70, 45), leaf = C(30, 120, 50), accent = C(255, 150, 40) },
	-- 8 Cloud Kingdom: cloud cliffs, pastel candy tops
	{ dirt = { C(248, 248, 255), C(232, 230, 252), C(255, 255, 255) }, top = { C(255, 190, 232), C(232, 182, 255), C(255, 214, 240) }, trunk = C(250, 235, 200), leaf = C(255, 190, 230), accent = C(255, 225, 110) },
	-- 9 Bamboo Grove: warm earth, bright grass, bamboo stalks, blossom pinks
	{ dirt = { C(170, 125, 85), C(150, 108, 72), C(185, 140, 98) }, top = { C(120, 200, 80), C(100, 182, 68), C(140, 215, 95) }, trunk = C(120, 180, 70), leaf = C(110, 190, 80), tree = "bamboo", accent = C(255, 165, 200) },
	-- 10 Crystal Caverns: dark violet stone, glowing crystal crust, crystal spires
	{ dirt = { C(72, 62, 104), C(58, 50, 88), C(86, 74, 120) }, top = { C(120, 230, 255), C(190, 130, 255), C(150, 245, 230) }, topMat = Enum.Material.Neon, trunk = C(80, 70, 110), leaf = C(150, 230, 255), tree = "spire", accent = C(255, 160, 240) },
	-- 11 Starlight Moon: grey moon rock, pale dust top, star lamps
	{ dirt = { C(150, 154, 175), C(130, 134, 156), C(168, 172, 192) }, top = { C(220, 224, 238), C(205, 208, 225), C(235, 238, 248) }, trunk = C(110, 115, 140), leaf = C(255, 230, 140), tree = "starlamp", accent = C(255, 120, 230) },
}

-- Small decoration: no collision, no shadow, no queries (keeps physics + lighting cheap at this density).
local function D(parent, name, size, cf, color, mat, shape)
	local q = P(parent, name, size, cf, color, mat) -- pixel style: every decoration is a cube (shape ignored)
	local _ = shape
	q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = false, false, false, false
	return q
end
local function tuft(parent, cf, col)
	for i = 0, 2 do
		D(parent, "Tuft", Vector3.new(0.35, 1.8 + (i % 2) * 0.6, 0.9), cf * CFrame.Angles(0, i * 2.1, math.rad(-12 + i * 12)) * CFrame.new(0, 0.9, 0), col)
	end
end
local function flower(parent, cf, petal)
	D(parent, "Stem", Vector3.new(0.3, 2.4, 0.3), cf * CFrame.new(0, 1.2, 0), C(70, 170, 70))
	D(parent, "Petals", Vector3.new(1.5, 1.5, 1.5), cf * CFrame.new(0, 2.6, 0), petal, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	D(parent, "Middle", Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(0, 2.7, -0.55), C(255, 220, 60), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
end
local function mushroom(parent, cf, capCol, h)
	D(parent, "Stalk", Vector3.new(0.8, h, 0.8), cf * CFrame.new(0, h / 2, 0), C(245, 240, 225))
	D(parent, "Cap", Vector3.new(h * 1.3, h * 0.7, h * 1.3), cf * CFrame.new(0, h, 0), capCol, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	D(parent, "Spot", Vector3.new(0.45, 0.45, 0.45), cf * CFrame.new(h * 0.3, h + h * 0.28, 0), C(255, 255, 255), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
end
local function rock(parent, cf, col, r)
	-- chunky low-poly rock: two tilted blocks (matches the blocky toy style better than a smooth ball)
	D(parent, "Rock", Vector3.new(r * 1.3, r * 0.85, r * 1.1), cf * CFrame.new(0, r * 0.3, 0) * CFrame.Angles(0.25, 0.6, 0.18), col)
	D(parent, "Rock2", Vector3.new(r * 0.8, r * 0.6, r * 0.7), cf * CFrame.new(r * 0.35, r * 0.75, r * 0.1) * CFrame.Angles(-0.2, 1.1, 0.3), col:Lerp(Color3.new(1, 1, 1), 0.12))
end
local function cactus(parent, cf)
	local g = C(80, 170, 80)
	D(parent, "Cactus", Vector3.new(4.2, 1.4, 1.4), cf * CFrame.new(0, 2.1, 0) * CFrame.Angles(0, 0, math.rad(90)), g, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	D(parent, "Arm", Vector3.new(1.6, 0.9, 0.9), cf * CFrame.new(0.9, 2.6, 0) * CFrame.Angles(0, 0, math.rad(90)), g, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	D(parent, "Bloom", Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(0, 4.3, 0), C(255, 110, 170), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
end
local function crystal(parent, cf, col, h, neon)
	D(parent, "Crystal", Vector3.new(0.9, h, 0.9), cf * CFrame.Angles(math.rad(12), 0, math.rad(-10)) * CFrame.new(0, h / 2, 0), col, neon and Enum.Material.Neon or Enum.Material.Glass)
	D(parent, "Crystal2", Vector3.new(0.7, h * 0.6, 0.7), cf * CFrame.new(0.7, 0, 0.2) * CFrame.Angles(math.rad(-8), 0, math.rad(22)) * CFrame.new(0, h * 0.3, 0), col:Lerp(Color3.new(1, 1, 1), 0.2), neon and Enum.Material.Neon or Enum.Material.Glass)
end
local EDGE_PETALS = { C(255, 110, 150), C(255, 220, 70), C(170, 120, 255), C(255, 255, 255), C(255, 150, 60) }
local function edgeKit(parent, zi, cf, rng)
	local pick = rng:NextInteger(1, 4)
	if zi == 1 then -- meadow: flowers + grass
		if pick <= 2 then
			flower(parent, cf, EDGE_PETALS[rng:NextInteger(1, #EDGE_PETALS)])
			flower(parent, cf * CFrame.new(1.4, 0, 0.9), EDGE_PETALS[rng:NextInteger(1, #EDGE_PETALS)])
		end
		tuft(parent, cf * CFrame.new(-1, 0, 0), C(80, 185, 70))
	elseif zi == 2 then -- woods: toadstools, ferns, mossy rocks
		if pick == 1 then
			mushroom(parent, cf, C(230, 60, 60), 2.2)
			mushroom(parent, cf * CFrame.new(1.4, 0, 0.6), C(230, 60, 60), 1.3)
		elseif pick == 2 then
			rock(parent, cf, C(110, 120, 100), 1.8)
		end
		tuft(parent, cf * CFrame.new(-1.2, 0, 0), C(40, 120, 60))
	elseif zi == 3 then -- savanna: cacti, sand rocks, dry grass
		if pick == 1 then
			cactus(parent, cf)
		elseif pick == 2 then
			rock(parent, cf, C(215, 150, 90), 2)
			rock(parent, cf * CFrame.new(1.6, 0, 0.5), C(230, 175, 110), 1.2)
		end
		tuft(parent, cf * CFrame.new(-1, 0, 0), C(215, 190, 90))
	elseif zi == 6 then -- lagoon: coral, starfish, shells, beach grass
		if pick == 1 then
			crystal(parent, cf, C(255, 120, 150), rng:NextNumber(2, 3.2), false)
		elseif pick == 2 then
			D(parent, "Star", Vector3.new(2.4, 0.4, 0.7), cf * CFrame.new(0, 0.2, 0), C(255, 150, 60))
			D(parent, "Star", Vector3.new(0.7, 0.4, 2.4), cf * CFrame.new(0, 0.2, 0), C(255, 150, 60))
			D(parent, "Shell", Vector3.new(1, 0.6, 0.8), cf * CFrame.new(1.6, 0.3, 0.6), C(255, 230, 225))
		else
			rock(parent, cf, C(235, 210, 160), 1.6)
		end
		tuft(parent, cf * CFrame.new(-1.1, 0, 0), C(90, 200, 120))
	elseif zi == 7 then -- jungle: ruin blocks, giant ferns, orange blooms
		if pick == 1 then
			D(parent, "Ruin", Vector3.new(2.4, 2.4, 2.4), cf * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0.3, 0.08), C(125, 132, 110))
			D(parent, "Moss", Vector3.new(2.5, 0.5, 2.5), cf * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0.3, 0.08), C(60, 150, 60))
		elseif pick == 2 then
			flower(parent, cf, C(255, 150, 40))
		end
		tuft(parent, cf * CFrame.new(-1, 0, 0), C(30, 130, 50))
		tuft(parent, cf * CFrame.new(0.8, 0, 0.8), C(45, 150, 60))
	elseif zi == 8 then -- cloud kingdom: cloud puffs, gold star crystals, pastel flowers
		if pick <= 2 then
			D(parent, "Puff", Vector3.new(2.6, 1.6, 2.2), cf * CFrame.new(0, 0.8, 0), C(255, 255, 255))
			D(parent, "Puff", Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(0.9, 1.9, 0.2), C(245, 245, 255))
		elseif pick == 3 then
			crystal(parent, cf, C(255, 225, 110), rng:NextNumber(2, 3), true)
		else
			flower(parent, cf, EDGE_PETALS[rng:NextInteger(1, #EDGE_PETALS)])
		end
		tuft(parent, cf * CFrame.new(-1, 0, 0), C(230, 190, 255))
	elseif zi == 9 then -- bamboo grove: shoots, blossom bushes, stone lanterns
		if pick == 1 then
			D(parent, "Shoot", Vector3.new(0.8, 2.6, 0.8), cf * CFrame.new(0, 1.3, 0), C(120, 190, 70))
			D(parent, "Shoot", Vector3.new(0.7, 1.8, 0.7), cf * CFrame.new(0.9, 0.9, 0.4), C(140, 205, 85))
		elseif pick == 2 then
			D(parent, "Lantern", Vector3.new(1.4, 1.6, 1.4), cf * CFrame.new(0, 0.8, 0), C(160, 160, 165))
			D(parent, "LanternTop", Vector3.new(2, 0.5, 2), cf * CFrame.new(0, 1.85, 0), C(130, 130, 140))
			D(parent, "LanternGlow", Vector3.new(0.8, 0.6, 0.8), cf * CFrame.new(0, 1, -0.4), C(255, 210, 120), Enum.Material.Neon)
		else
			flower(parent, cf, C(255, 165, 200))
		end
		tuft(parent, cf * CFrame.new(-1, 0, 0), C(110, 195, 75))
	elseif zi == 10 then -- crystal caverns: glowing crystals everywhere
		crystal(parent, cf, pick <= 2 and C(120, 230, 255) or C(190, 130, 255), rng:NextNumber(2, 3.6), true)
		rock(parent, cf * CFrame.new(-1.2, 0, 0), C(70, 60, 100), 1.6)
	elseif zi == 11 then -- moon: craters, moon rocks, little star lamps
		if pick <= 2 then
			D(parent, "CraterRim", Vector3.new(3, 0.5, 3), cf * CFrame.new(0, 0.25, 0), C(175, 178, 195))
			D(parent, "CraterPit", Vector3.new(2, 0.55, 2), cf * CFrame.new(0, 0.28, 0), C(120, 124, 145))
		elseif pick == 3 then
			crystal(parent, cf, C(255, 230, 140), rng:NextNumber(1.6, 2.4), true)
		end
		rock(parent, cf * CFrame.new(-1.2, 0, 0), C(150, 154, 175), 1.5)
	elseif zi == 4 then -- tundra: ice crystals + snow mounds
		if pick <= 2 then
			crystal(parent, cf, C(160, 220, 255), rng:NextNumber(2.2, 3.6), false)
		end
		rock(parent, cf * CFrame.new(-1.2, -0.3, 0), C(245, 250, 255), 1.6)
	else -- magma: glowing crystals, dark rocks
		if pick <= 2 then
			crystal(parent, cf, pick == 1 and C(255, 120, 40) or C(190, 90, 255), rng:NextNumber(2, 3.4), true)
		end
		rock(parent, cf * CFrame.new(-1.2, 0, 0), C(55, 45, 55), 1.7)
	end
end

--@include landmarks = landmarks.luau
local half = W.laneWidth / 2
for zi, z in Config.Zones do
	local zf = Instance.new("Folder")
	zf.Name = "Zone" .. zi
	local z0 = W.throwLineZ + (zi - 1) * W.zoneLength
	local palette = BLOCKS[zi]
	local rng = Random.new(zi * 131)
	-- base slab (shows as the dark seams between mat tiles)
	P(zf, "Base", Vector3.new(W.laneWidth, 2, W.zoneLength - 0.2), CFrame.new(0, -1.6, z0 + W.zoneLength / 2), z.ground2:Lerp(Color3.new(0, 0, 0), 0.35), Enum.Material.SmoothPlastic)
	-- foam play-mat tiles: two-tone checker, every tile embossed
	local matIds = ART.playmat or {}
	for row = 0, W.zoneLength / TILE - 1 do
		for col = 0, W.laneWidth / TILE - 1 do
			local x = -half + TILE * (col + 0.5)
			local zz = z0 + TILE * (row + 0.5)
			-- flat pixel checker: two zone tones plus a light third shade sprinkled in
			local col3 = shade({ z.ground, z.ground2, z.ground:Lerp(Color3.new(1, 1, 1), 0.07), (row + col) % 2 == 0 and z.ground or z.ground2 }, row, col, zi)
			P(zf, "Mat", Vector3.new(TILE, 1, TILE), CFrame.new(x, -0.5, zz), col3, Enum.Material.SmoothPlastic)
			local _ = matIds
		end
	end
	-- stepped alphabet-block cliffs (3 tiers), felt caps
	for _, sx in { -1, 1 } do
		local pix = ZONE_PIX[zi]
		local wallCf = sx < 0 and CFrame.fromMatrix(Vector3.new(-half, 0, z0), Vector3.zAxis, Vector3.yAxis) or CFrame.fromMatrix(Vector3.new(half, 0, z0 + W.zoneLength), -Vector3.zAxis, Vector3.yAxis)
		pixelCliff(zf, wallCf, W.zoneLength, 3, pix, zi * 17 + (sx > 0 and 5 or 0))
		local face = sx > 0 and Enum.NormalId.Left or Enum.NormalId.Right
		for t = 1, 0 do -- old alphabet-block cliffs (kept for reference, disabled)
			local cx = sx * (half + TIER_W / 2 + (t - 1) * TIER_W)
			if t > 1 then
				P(zf, "Filler", Vector3.new(TIER_W, (t - 1) * TIER_H, W.zoneLength), CFrame.new(cx, (t - 1) * TIER_H / 2, z0 + W.zoneLength / 2), palette[1]:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.SmoothPlastic)
			end
			local k = 0
			for s = 0, W.zoneLength - SEG, SEG do
				k += 1
				local col3 = palette[(k + t * 2 + (sx > 0 and 1 or 0)) % #palette + 1]
				local y = (t - 1) * TIER_H + TIER_H / 2
				local b = P(zf, "Block", Vector3.new(TIER_W, TIER_H, SEG), CFrame.new(cx, y, z0 + s + SEG / 2), col3, Enum.Material.SmoothPlastic)
				local letterIds = ART.blockLetters or {}
				local li = (k * 5 + t * 3 + zi) % #LETTERS + 1
				if letterIds[1] and letterIds[1] ~= "" then
					textureOn(b, letterIds[(k * 3 + t * 5 + zi + (sx > 0 and 4 or 0)) % #letterIds + 1], face, SEG, col3)
				else
					blockFace(b, face, col3, LETTERS:sub(li, li))
				end
				-- felt cap, overhanging the lane side a little
				local cap = P(zf, "Cap", Vector3.new(TIER_W + 1, 1.2, SEG), CFrame.new(cx - sx * 0.5, (t - 1) * TIER_H + TIER_H + 0.6, z0 + s + SEG / 2), z.ground2, zi == 4 and Enum.Material.Snow or Enum.Material.Fabric)
				textureOn(cap, ART.felt, Enum.NormalId.Top, 8, z.ground2)
			end
		end
		-- plateau beyond the cliffs, level with tier 3
		P(zf, "Plateau", Vector3.new(400, 4, W.zoneLength), CFrame.new(sx * (half + 3 * TIER_W + 200), 3 * TIER_H - 2, z0 + W.zoneLength / 2), pix.top[2], pix.topMat == Enum.Material.Neon and Enum.Material.SmoothPlastic or Enum.Material.SmoothPlastic)
		-- crayon fence along the lane edge
		local ci = 0
		for s = 6, W.zoneLength - 6, 12 do
			ci += 1
			local c = CRAYONS[(ci + zi) % #CRAYONS + 1]
			P(zf, "Post", Vector3.new(1.4, 4, 1.4), CFrame.new(sx * (half - 1), 2, z0 + s), c)
			local _ = c -- (post caps removed for part count)
		end
		P(zf, "FenceRail", Vector3.new(0.5, 0.5, W.zoneLength), CFrame.new(sx * (half - 1), 2.6, z0 + W.zoneLength / 2), C(250, 250, 250))
		-- themed clusters packed just inside the fence (decoration only)
		local edge = F(zf, "Edge" .. (sx > 0 and "R" or "L"))
		for e = 6, W.zoneLength - 6, 12 do
			-- each cluster is built at toy scale, then blown up 1.8-2.6x so it reads from the throw camera
			local k = rng:NextNumber(1.8, 2.6)
			local ex = sx * (half - 2.5 - 1.6 * k - rng:NextNumber(0, 1.2))
			local cf = CFrame.new(ex, 0, z0 + e + rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			local cluster = Instance.new("Model")
			cluster.Name = "Cluster"
			cluster.Parent = edge
			edgeKit(cluster, zi, cf, rng)
			cluster.WorldPivot = cf
			cluster:ScaleTo(k)
		end
		-- props on the tiers and plateau
		local props = F(zf, "Props" .. (sx > 0 and "R" or "L"))
		for s = 11, W.zoneLength - 11, 22 do
			local tier = rng:NextInteger(1, 3)
			local x = sx * (half + TIER_W / 2 + (tier - 1) * TIER_W)
			local base = CFrame.new(x, tier * TIER_H + 1.2, z0 + s + rng:NextNumber(-4, 4)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			local pick = rng:NextInteger(1, 7)
			if pick <= 4 then
				voxelTree(props, base, pix.leaf:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.12)), pix.trunk, pix.tree or (pix.palm and "palm") or pix.pine, rng:NextNumber(0.8, 1.15))
			elseif pick <= 7 then
				voxelBush(props, base, pix.leaf, pix.accent)
			elseif pick <= 2 then
				pegTree(props, base, ZONE_TREE[zi])
			elseif pick == 3 then
				lollipop(props, base, CRAYONS[rng:NextInteger(1, #CRAYONS)])
			elseif pick == 4 then
				crayon(props, base, CRAYONS[rng:NextInteger(1, #CRAYONS)], rng:NextNumber(9, 14))
			elseif pick == 5 then
				local extra = ({ "SpinningTop", "ToyBlockStack", "Marble" })[rng:NextInteger(1, 3)]
				if not propFromLib(props, extra, base, nil) then
					if zi == 1 or zi == 4 then
						duck(props, base)
					else
						rings(props, base)
					end
				end
			else
				local name = ZONE_PROPS[zi][rng:NextInteger(1, 3)]
				if not propFromLib(props, name, base, nil) then
					pegTree(props, base, ZONE_TREE[zi])
				end
			end
		end
		for s = 35, W.zoneLength - 35, 65 do
			local lmSide = zi % 2 == 0 and 1 or -1
			if sx == lmSide and math.abs(s - W.zoneLength * 0.55) < 70 then
				continue -- the area's landmark stands here
			end
			local base = CFrame.new(sx * (half + 3 * TIER_W + rng:NextNumber(8, 60)), 3 * TIER_H, z0 + s) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			voxelTree(props, base, pix.leaf:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.15)), pix.trunk, pix.tree or (pix.palm and "palm") or pix.pine, rng:NextNumber(1.1, 1.6))
		end
	end
	-- the area's landmark on the plateau (alternating sides), a little back from the cliff edge
	do
		local lmSide = zi % 2 == 0 and 1 or -1
		landmarks.build(zf, zi, Vector3.new(lmSide * (half + 3 * TIER_W + 40), 3 * TIER_H, z0 + W.zoneLength * 0.55), lmSide)
	end
	-- zone gate: Codex ZoneGate prop if installed, otherwise Z-O-N-E block pillars + lid beam
	local gateMesh = false
	local gp = ZONE_PIX[zi]
	for _, sx in { -1, 1 } do
		for i = 0, 5 do
			P(zf, "GateVox", Vector3.new(6, 6, 6.3), CFrame.new(sx * (half - 4), 3 + i * 6, z0 + 1), shade(i == 5 and gp.top or gp.dirt, i, sx + 2, zi))
		end
	end
	for i = 0, math.floor(W.laneWidth / 6) - 1 do
		local x = -half + 3 + i * 6
		P(zf, "GateVox", Vector3.new(6, 6, 6), CFrame.new(x, 33, z0 + 1), shade(gp.top, i, zi), gp.topMat or Enum.Material.SmoothPlastic)
		if i % 3 ~= 1 then
			P(zf, "GateDrip", Vector3.new(6, 3, 6), CFrame.new(x, 28.5, z0 + 1), shade(gp.top, i, zi + 3), gp.topMat or Enum.Material.SmoothPlastic)
		end
	end
	-- a few cotton clouds drifting high over the zone
	for _ = 1, 3 do
		propFromLib(zf, "Cloud", CFrame.new(rng:NextNumber(-160, 160), rng:NextNumber(70, 95), z0 + rng:NextNumber(40, W.zoneLength - 40)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), nil)
	end
	sign(zf, "ZONE " .. zi .. ": " .. z.name, CFrame.new(0, 26.5, z0 - (gateMesh and 6 or 1.2)), Vector3.new(gateMesh and 50 or 60, 4.5, 0.4), z.trailColor:Lerp(C(30, 30, 40), 0.25))
	-- flash-card distance markers
	for s = 100, W.zoneLength, 100 do
		local d = (zi - 1) * W.zoneLength + s
		P(zf, "CardPost", Vector3.new(0.6, 5, 0.6), CFrame.new(-half + 3, 2.5, z0 + s), C(250, 250, 250))
		sign(zf, d .. "m", CFrame.new(-half + 3, 6, z0 + s) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(7, 4, 0.4), C(255, 255, 255), palette[1]:Lerp(C(0, 0, 0), 0.3))
	end
	zf.Parent = lane
	task.wait()
end
-- cotton clouds + far ground
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Cover = 0.55
clouds.Density = 0.6
clouds.Color = C(255, 255, 255)
clouds.Parent = workspace.Terrain
P(lane, "FarGround", Vector3.new(1200, 4, 700), CFrame.new(0, 3 * TIER_H - 2.05, W.throwLineZ + laneLen + 345), Config.Zones[#Config.Zones].ground2, Enum.Material.Fabric)
P(lane, "EndWall", Vector3.new(W.laneWidth + 2, 3 * TIER_H, 10), CFrame.new(0, 1.5 * TIER_H, W.throwLineZ + laneLen + 5), ZONE_PIX[#Config.Zones].dirt[2])

-- ------------------------------------------------------------------ plots (pens)
-- hub dressing along the walk to the pad: lamp posts, flower planters, a giant squeaky-ball statue and a fountain
do
	local deco = F(hub, "HubDecor")
	for _, sx in { -1, 1 } do
		for pz = -60, 15, 25 do -- stops before the spawn (and the goal board beside it)
			local base = CFrame.new(sx * 9, 0, pz)
			P(deco, "LampBase", Vector3.new(1.8, 0.8, 1.8), base * CFrame.new(0, 0.4, 0), C(70, 70, 90))
			P(deco, "LampPole", Vector3.new(0.7, 10, 0.7), base * CFrame.new(0, 5.4, 0), C(70, 70, 90))
			D(deco, "LampGlow", Vector3.new(1.8, 1.8, 1.8), base * CFrame.new(0, 11, 0), C(255, 225, 150), Enum.Material.Neon)
			D(deco, "LampCap", Vector3.new(2.4, 0.5, 2.4), base * CFrame.new(0, 12.1, 0), C(70, 70, 90))
			-- planter box between this lamp and the next
			if pz + 12.5 < 20 then -- (none past the spawn: the throw pad needs room)
				local pb = CFrame.new(sx * 10.5, 0, pz + 12.5)
				P(deco, "Planter", Vector3.new(3, 1.4, 9), pb * CFrame.new(0, 0.7, 0), C(150, 105, 70), Enum.Material.Wood)
				D(deco, "Soil", Vector3.new(2.4, 0.3, 8.4), pb * CFrame.new(0, 1.45, 0), C(95, 65, 45))
				for f = -1, 1 do
					flower(deco, pb * CFrame.new(0, 1.5, f * 2.6), CRAYONS[(f + 2 + math.floor(pz / 25) + (sx > 0 and 3 or 0)) % #CRAYONS + 1])
				end
			end
		end
	end
	-- giant squeaky-ball statue (left)
	local st = CFrame.new(-20, 0, -12)
	P(deco, "Pedestal", Vector3.new(8, 3, 8), st * CFrame.new(0, 1.5, 0), C(225, 225, 235))
	P(deco, "PedestalTrim", Vector3.new(8.6, 0.6, 8.6), st * CFrame.new(0, 3.1, 0), C(110, 190, 255))
	P(deco, "StatueBall", Vector3.new(7, 7, 7), st * CFrame.new(0, 6.9, 0) * CFrame.Angles(0.3, 0.5, 0.2), C(235, 70, 70), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	D(deco, "StatueStripe", Vector3.new(7.2, 1.1, 7.2), st * CFrame.new(0, 6.9, 0) * CFrame.Angles(0.3, 0.5, 0.2), C(255, 245, 230))
	-- fountain (right): basin, water, column, top bowl, splashing spray
	local fo = CFrame.new(20, 0, -12)
	P(deco, "Basin", Vector3.new(12, 1.6, 12), fo * CFrame.new(0, 0.8, 0), C(200, 200, 215))
	D(deco, "Water", Vector3.new(10.6, 0.3, 10.6), fo * CFrame.new(0, 1.55, 0), C(110, 200, 255), Enum.Material.Glass)
	P(deco, "Column", Vector3.new(1.6, 5, 1.6), fo * CFrame.new(0, 3.5, 0), C(200, 200, 215))
	P(deco, "TopBowl", Vector3.new(4.5, 0.8, 4.5), fo * CFrame.new(0, 6.2, 0), C(200, 200, 215))
	local spout = D(deco, "TopWater", Vector3.new(3.6, 0.3, 3.6), fo * CFrame.new(0, 6.65, 0), C(140, 215, 255), Enum.Material.Glass)
	local at = Instance.new("Attachment")
	at.Parent = spout
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 40
	pe.Speed = NumberRange.new(9, 12)
	pe.SpreadAngle = Vector2.new(14, 14)
	pe.Acceleration = Vector3.new(0, -30, 0)
	pe.Lifetime = NumberRange.new(0.6, 0.9)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.2) })
	pe.Color = ColorSequence.new(C(200, 240, 255))
	pe.Transparency = NumberSequence.new(0.2, 0.8)
	pe.LightEmission = 0.4
	pe.Parent = at
end

-- Pen decor: the floor is all animal slots, so the homey stuff sits OUTSIDE the fence (kennel behind, water trough and
-- hay at the sides, trees at the back corners); inside only walk-through details (food bowls, grass tufts, flowers).
local function penDecor(plot, cf, i)
	local hx, hz = 22, 17
	local deco = F(plot, "Decor")
	local wall = CRAYONS[(i + 1) % #CRAYONS + 1]
	-- kennel behind the pen, door facing the pen
	local k = cf * CFrame.new(0, 0, hz + 8)
	P(deco, "KennelBase", Vector3.new(10, 0.6, 8), k * CFrame.new(0, 0.3, 0), C(150, 105, 70), Enum.Material.Wood)
	P(deco, "KennelWall", Vector3.new(9, 6, 7), k * CFrame.new(0, 3.6, 0), wall)
	D(deco, "KennelDoor", Vector3.new(3.2, 4, 0.3), k * CFrame.new(0, 2.6, -3.55), C(45, 35, 40))
	D(deco, "KennelDoorTop", Vector3.new(3.4, 0.3, 0.32), k * CFrame.new(0, 4.6, -3.56), wall:Lerp(Color3.new(1, 1, 1), 0.4))
	for _, sx in { -1, 1 } do
		P(deco, "KennelRoof", Vector3.new(6.2, 0.7, 8.6), k * CFrame.new(sx * 2.3, 7.8, 0) * CFrame.Angles(0, 0, -sx * math.rad(32)), C(200, 70, 60))
	end
	D(deco, "KennelRidge", Vector3.new(1, 1, 8.8), k * CFrame.new(0, 9.4, 0), C(170, 55, 50))
	D(deco, "KennelSign", Vector3.new(3.6, 1.2, 0.3), k * CFrame.new(0, 5.6, -3.6), C(255, 240, 200))
	-- water trough on the right side
	local t = cf * CFrame.new(hx + 4.5, 0, 2)
	P(deco, "Trough", Vector3.new(3.4, 2.2, 10), t * CFrame.new(0, 1.1, 0), C(140, 95, 60), Enum.Material.Wood)
	D(deco, "TroughWater", Vector3.new(2.6, 0.3, 9.2), t * CFrame.new(0, 2.15, 0), C(110, 200, 255), Enum.Material.Glass)
	for _, dz in { -4.4, 4.4 } do
		D(deco, "TroughLeg", Vector3.new(3.8, 0.6, 0.6), t * CFrame.new(0, 0.3, dz), C(110, 75, 50))
	end
	-- hay bales on the left side, one tipped over
	for n, off in { Vector3.new(0, 0, -5), Vector3.new(0, 0, -0.6), Vector3.new(0.4, 3.1, -2.8) } do
		local h = cf * CFrame.new(-hx - 4.5 + off.X, 1.5 + off.Y, off.Z) * CFrame.Angles(0, n == 3 and 0.3 or 0, 0)
		P(deco, "Hay", Vector3.new(3.6, 3, 4.2), h, C(240, 205, 95))
		for _, bz in { -1, 1 } do
			D(deco, "HayBand", Vector3.new(3.7, 3.1, 0.25), h * CFrame.new(0, 0, bz * 1.1), C(200, 150, 60))
		end
	end
	-- trees at the back corners
	for _, sx in { -1, 1 } do
		voxelTree(deco, cf * CFrame.new(sx * (hx + 6), 0, hz + 6), C(70, 175, 75), C(120, 85, 55), nil, 0.95)
	end
	-- inside: two food bowls by the gate, grass tufts and flowers scattered (no collision: animals walk through)
	local fl = cf * CFrame.new(0, 1, 0) -- top of the pen floor
	for _, sx in { -1, 1 } do
		local b = fl * CFrame.new(sx * (hx - 3), 0, -hz + 3)
		D(deco, "Bowl", Vector3.new(2.4, 0.8, 2.4), b * CFrame.new(0, 0.4, 0), sx > 0 and C(235, 70, 70) or C(70, 140, 240))
		D(deco, "Kibble", Vector3.new(1.9, 0.3, 1.9), b * CFrame.new(0, 0.85, 0), C(150, 100, 60))
	end
	local rngD = Random.new(i * 31)
	for _ = 1, 10 do
		local at = fl * CFrame.new(rngD:NextNumber(-hx + 2, hx - 2), 0, rngD:NextNumber(-hz + 2, hz - 2))
		if rngD:NextNumber() < 0.6 then
			tuft(deco, at, C(90, 185, 70))
		else
			flower(deco, at, CRAYONS[rngD:NextInteger(1, #CRAYONS)])
		end
	end
end

local plots = F(workspace, "Plots")
local plotSpots = {
	CFrame.new(-100, 0, -10) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-100, 0, -70) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-100, 0, -130) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(100, 0, -10) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(100, 0, -70) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(100, 0, -130) * CFrame.Angles(0, math.rad(90), 0),
}
for i, cf in plotSpots do
	-- local frame: -Z faces the hub centre
	local plot = M(plots, "Plot" .. i)
	plot:SetAttribute("Owner", 0)
	local floor = P(plot, "PenFloor", Vector3.new(44, 1, 34), cf * CFrame.new(0, 0.5, 0), C(150, 220, 110), Enum.Material.Grass)
	plot.PrimaryPart = floor
	-- fence posts + rails
	local fenceTpl = game.ServerStorage:FindFirstChild("Props") and game.ServerStorage.Props:FindFirstChild("Buildings") and game.ServerStorage.Props.Buildings:FindFirstChild("PenFence")
	local function rail(a, b)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		if fenceTpl then
			-- Codex fence segments (8 studs, long axis X), scaled to tile the side exactly
			local _, raw = fenceTpl:GetBoundingBox()
			local n = math.max(1, math.ceil(len / raw.X))
			local dir = (b - a).Unit
			for k = 0, n - 1 do
				local seg = fenceTpl:Clone()
				seg:ScaleTo(len / (n * raw.X))
				local cfb, sz = seg:GetBoundingBox()
				local c = a + dir * (len / n) * (k + 0.5)
				seg:PivotTo(CFrame.lookAt(c + Vector3.new(0, sz.Y / 2 + 1, 0), c + Vector3.new(0, sz.Y / 2 + 1, 0) + dir) * CFrame.Angles(0, math.rad(90), 0) * cfb:ToObjectSpace(seg:GetPivot()))
				seg.Parent = plot
			end
			return
		end
		P(plot, "Rail", Vector3.new(0.8, 0.8, len), CFrame.lookAt(mid + Vector3.new(0, 2.2, 0), b + Vector3.new(0, 2.2, 0)), C(250, 250, 255))
		P(plot, "Rail", Vector3.new(0.8, 0.8, len), CFrame.lookAt(mid + Vector3.new(0, 1.2, 0), b + Vector3.new(0, 1.2, 0)), C(250, 250, 255))
	end
	local hx, hz = 22, 17
	local corners = { cf * Vector3.new(-hx, 0, -hz), cf * Vector3.new(hx, 0, -hz), cf * Vector3.new(hx, 0, hz), cf * Vector3.new(-hx, 0, hz) }
	for k = 1, 4 do
		local a, b = corners[k], corners[k % 4 + 1]
		if k == 1 then
			-- front side has a gate gap in the middle
			local m1 = a:Lerp(b, 0.4)
			local m2 = a:Lerp(b, 0.6)
			rail(a, m1)
			rail(m2, b)
			P(plot, "GatePost", Vector3.new(1.6, 4.5, 1.6), CFrame.new(m1 + Vector3.new(0, 2.25, 0)), C(110, 190, 255))
			P(plot, "GatePost", Vector3.new(1.6, 4.5, 1.6), CFrame.new(m2 + Vector3.new(0, 2.25, 0)), C(110, 190, 255))
		else
			rail(a, b)
		end
		P(plot, "Post", Vector3.new(1.6, 3.5, 1.6), CFrame.new(a + Vector3.new(0, 1.75, 0)), C(110, 190, 255))
	end
	-- sign (billboard text filled in by the client from Owner/Income attributes)
	-- sign post thinner than the board: no shared face (z-fighting)
	local signPost = P(plot, "SignPost", Vector3.new(1, 10, 0.8), cf * CFrame.new(0, 5, -hz - 3), C(140, 95, 60), Enum.Material.Wood)
	local board = P(plot, "SignBoard", Vector3.new(14, 5, 1), cf * CFrame.new(0, 11, -hz - 3), C(255, 200, 60))
	-- paw-print emblem on both faces of the board (the name/income text floats above it)
	for _, face in { -1, 1 } do
		local bf = cf * CFrame.new(0, 11, -hz - 3 + face * 0.55)
		local paw = C(200, 120, 40)
		D(plot, "PawPad", Vector3.new(2.4, 1.9, 0.2), bf * CFrame.new(0, -0.5, 0), paw)
		for _, toe in { Vector2.new(-1.45, 0.75), Vector2.new(-0.5, 1.35), Vector2.new(0.5, 1.35), Vector2.new(1.45, 0.75) } do
			D(plot, "PawToe", Vector3.new(0.9, 0.9, 0.24), bf * CFrame.new(toe.X, toe.Y, 0), paw)
		end
		for _, sx in { -1, 1 } do
			D(plot, "SignStar", Vector3.new(1.2, 1.2, 0.2), bf * CFrame.new(sx * 5, 0, 0) * CFrame.Angles(0, 0, math.rad(45)), C(255, 255, 255))
		end
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "PenSign"
	bb.Size = UDim2.fromScale(18, 6)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	bb.MaxDistance = 260
	bb.LightInfluence = 0
	bb.Parent = board
	local spawnPart = P(plot, "Spawn", Vector3.new(6, 0.4, 6), cf * CFrame.new(0, 0.2, -hz - 8), C(255, 230, 120))
	spawnPart.CanCollide = false
	spawnPart.Transparency = 0.4
	local up = P(plot, "UpgradePad", Vector3.new(6, 0.5, 6), cf * CFrame.new(10, 0.25, -hz - 6), C(90, 220, 120), Enum.Material.Neon)
	prompt(up, "Upgrade Pen", "Pen", "PenUpgrade")
	penDecor(plot, cf, i)
	local _ = signPost
end

-- ------------------------------------------------------------------ gym (2 copies of each lift)
local gym = F(workspace, "Gym")
local gymFloor = P(gym, "GymFloor", Vector3.new(120, 0.6, 70), CFrame.new(0, 0.3, -125), C(90, 90, 110), Enum.Material.Rubber)
local _ = gymFloor
sign(gym, "GYM", CFrame.new(0, 18, -92) * CFrame.Angles(0, math.pi, 0), Vector3.new(30, 7, 0.6), C(255, 90, 90))
for _, sx in { -1, 1 } do
	P(gym, "GymPost", Vector3.new(2, 16, 2), CFrame.new(sx * 16, 8, -92), C(60, 60, 80))
end
local metal = C(170, 175, 190)
local dark = C(50, 50, 60)
local function station(id, x, z)
	local m = M(gym, id .. "_" .. x)
	m:SetAttribute("Station", id)
	local base = CFrame.new(x, 0.6, z)
	local pose, exitCf
	if id == "BenchPress" then
		P(m, "Bench", Vector3.new(3, 1.2, 8), base * CFrame.new(0, 2.2, 0), C(200, 60, 60))
		P(m, "Leg", Vector3.new(2, 2, 1), base * CFrame.new(0, 1, -3), dark)
		P(m, "Leg", Vector3.new(2, 2, 1), base * CFrame.new(0, 1, 3), dark)
		for _, s in { -1, 1 } do
			P(m, "Upright", Vector3.new(0.6, 6, 0.6), base * CFrame.new(s * 2.6, 3, 1.8), metal, Enum.Material.Metal)
		end
		local bar = P(m, "Bar", Vector3.new(9, 0.4, 0.4), base * CFrame.new(0, 6, 1.1), metal, Enum.Material.Metal)
		for _, s in { -1, 1 } do
			local pl = P(m, "Plate", Vector3.new(0.5, 2.4, 2.4), base * CFrame.new(s * 3.8, 6, 1.1), dark, nil, Enum.PartType.Cylinder)
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = bar, pl
			w.Parent = pl
			pl.Anchored = false
			pl.CanCollide = false
		end
		pose = base * CFrame.new(0, 3.4, 0.6) * CFrame.Angles(math.rad(90), 0, 0)
		exitCf = base * CFrame.new(4, 0, 0)
	elseif id == "Curls" then
		P(m, "Rack", Vector3.new(6, 3, 2), base * CFrame.new(0, 1.5, -3), dark)
		for _, s in { -1, 1 } do
			local db = P(m, s < 0 and "DumbbellL" or "DumbbellR", Vector3.new(1.6, 0.5, 0.5), base * CFrame.new(s * 1.5, 3.3, -3), metal, Enum.Material.Metal)
			for _, e in { -1, 1 } do
				local h = P(m, "Bell", Vector3.new(0.5, 1, 1), db.CFrame * CFrame.new(e * 0.8, 0, 0), dark, nil, Enum.PartType.Cylinder)
				h.Anchored = false
				h.CanCollide = false
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = db, h
				w.Parent = h
			end
		end
		P(m, "Mat", Vector3.new(6, 0.2, 6), base * CFrame.new(0, 0.1, 0), C(80, 160, 255))
		pose = base * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi, 0)
		exitCf = base * CFrame.new(0, 0, 4)
	elseif id == "DipBars" then
		for _, s in { -1, 1 } do
			P(m, "Post", Vector3.new(0.6, 5, 0.6), base * CFrame.new(s * 1.7, 2.5, -2), metal, Enum.Material.Metal)
			P(m, "Post", Vector3.new(0.6, 5, 0.6), base * CFrame.new(s * 1.7, 2.5, 2), metal, Enum.Material.Metal)
			P(m, "BarRail", Vector3.new(0.5, 0.5, 5), base * CFrame.new(s * 1.7, 5.1, 0), C(255, 200, 60), Enum.Material.Metal)
		end
		pose = base * CFrame.new(0, 6.4, 0) * CFrame.Angles(0, math.pi, 0)
		exitCf = base * CFrame.new(0, 0, 4)
	else -- ShoulderPress
		P(m, "Seat", Vector3.new(3, 1, 3), base * CFrame.new(0, 2, 0), C(60, 120, 220))
		P(m, "Back", Vector3.new(3, 5, 0.8), base * CFrame.new(0, 4.5, -1.6), C(60, 120, 220))
		P(m, "Base", Vector3.new(1.5, 1.5, 1.5), base * CFrame.new(0, 0.75, 0), dark)
		for _, s in { -1, 1 } do
			P(m, "Frame", Vector3.new(0.6, 9, 0.6), base * CFrame.new(s * 2.4, 4.5, -2.2), metal, Enum.Material.Metal)
		end
		P(m, "Bar", Vector3.new(6.5, 0.4, 0.4), base * CFrame.new(0, 6.5, -0.2), metal, Enum.Material.Metal)
		pose = base * CFrame.new(0, 3.6, -0.6) * CFrame.Angles(0, math.pi, 0)
		exitCf = base * CFrame.new(0, 0, 4)
	end
	local pp = P(m, "PosePoint", Vector3.new(1, 1, 1), pose, C(255, 0, 0))
	pp.Transparency, pp.CanCollide, pp.CanQuery = 1, false, false
	local ex = P(m, "Exit", Vector3.new(1, 1, 1), exitCf, C(0, 255, 0))
	ex.Transparency, ex.CanCollide, ex.CanQuery = 1, false, false
	local promptPart = P(m, "Prompt", Vector3.new(1, 1, 1), base * CFrame.new(0, 3, 1.5), C(0, 0, 255))
	promptPart.Transparency, promptPart.CanCollide, promptPart.CanQuery = 1, false, false
	local g = Config.GymById[id]
	prompt(promptPart, "Train", g.name, "Gym:" .. id)
	local bb = Instance.new("BillboardGui")
	bb.Name = "StationSign"
	bb.Size = UDim2.fromScale(9, 3)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 10, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Parent = promptPart
	return m
end
-- Swap a station's placeholder parts for the Codex mesh (ServerStorage.Props.Gym.<Name>_Wood), then
-- re-aim PosePoint/Exit at the real geometry with raycasts. Bar/DumbbellL/DumbbellR stay named so the
-- client can move them with the hands.
local GymProps = game.ReplicatedStorage:FindFirstChild("GymMeshes")
local MESH = { BenchPress = "BenchPress", Curls = "Dumbbells", DipBars = "DipBars", ShoulderPress = "ShoulderPress" }
local SCALE = { BenchPress = 1.35, Curls = 1.3, DipBars = 1.45, ShoulderPress = 1.4 }
local function meshify(m, id, x, z)
	local tpl = GymProps and GymProps:FindFirstChild(MESH[id] .. "_Wood")
	if not tpl then
		return
	end
	for _, c in m:GetChildren() do
		if c:IsA("BasePart") and c.Name ~= "PosePoint" and c.Name ~= "Exit" and c.Name ~= "Prompt" then
			c:Destroy()
		end
	end
	local v = tpl:Clone()
	v.Name = "Visual"
	v:ScaleTo(SCALE[id])
	local rot = id == "ShoulderPress" and CFrame.Angles(0, math.pi, 0) or CFrame.identity
	local cf, size = v:GetBoundingBox()
	v:PivotTo(CFrame.new(x, 0.6 + size.Y / 2, z) * rot * cf.Rotation:Inverse() * cf:ToObjectSpace(v:GetPivot()))
	v.Parent = m
	cf, size = v:GetBoundingBox()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local solid = {}
	for _, p in v:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			if p.Name ~= "Bar" and p.Name ~= "DumbbellL" and p.Name ~= "DumbbellR" then
				table.insert(solid, p)
			end
		end
	end
	params.FilterDescendantsInstances = solid
	local function topAt(px, pz)
		local hit = workspace:Raycast(Vector3.new(px, 60, pz), Vector3.new(0, -80, 0), params)
		return hit and hit.Position.Y or 0.6
	end
	local pose, exitCf
	if id == "BenchPress" then
		local bar = v:FindFirstChild("Bar", true)
		local barZ = bar and bar.Position.Z or z + 1.5
		local padTop = topAt(x, barZ - 1.2)
		pose = CFrame.new(x, padTop + 0.55, barZ - 0.8) * CFrame.Angles(math.rad(90), 0, 0)
		exitCf = CFrame.new(x + size.X / 2 + 2.5, 0.6, z)
	elseif id == "Curls" then
		pose = CFrame.new(x, 3.6, z + size.Z / 2 + 1.6) * CFrame.Angles(0, math.pi, 0)
		exitCf = CFrame.new(x, 0.6, z + size.Z / 2 + 5)
	elseif id == "DipBars" then
		pose = CFrame.new(x, cf.Position.Y + size.Y / 2 + 0.9, z) * CFrame.Angles(0, math.pi, 0)
		exitCf = CFrame.new(x, 0.6, z + size.Z / 2 + 3)
	else
		local seatTop = topAt(x, z + 0.3)
		pose = CFrame.new(x, seatTop + 1.15, z + 0.2) * CFrame.Angles(0, math.pi, 0)
		exitCf = CFrame.new(x, 0.6, z + size.Z / 2 + 3)
	end
	m.PosePoint.CFrame = pose
	m.Exit.CFrame = exitCf
	m.Prompt.CFrame = CFrame.new(x, 3, z + size.Z / 2 + 1)
end

-- Replace a stall's placeholder parts with a Codex building, keeping an invisible Counter for the prompt.
local BuildProps = game.ServerStorage:FindFirstChild("Props") and game.ServerStorage.Props:FindFirstChild("Buildings")
local function buildingMesh(stallModel, meshName, targetWidth, keepName)
	local tpl = BuildProps and BuildProps:FindFirstChild(meshName)
	if not tpl or not stallModel then
		return
	end
	local counter = stallModel:FindFirstChild(keepName or "Counter")
	local at = counter.Position
	for _, c in stallModel:GetChildren() do
		if c:IsA("BasePart") and c ~= counter then
			c:Destroy()
		end
	end
	counter.Transparency = 1
	counter.CanCollide = false
	local v = tpl:Clone()
	v.Name = "Visual"
	local _, raw = v:GetBoundingBox()
	v:ScaleTo(targetWidth / math.max(raw.X, 0.1))
	local cf, size = v:GetBoundingBox()
	-- buildings face -Z in the GLB; the hub stalls face +Z (toward spawn)
	v:PivotTo(CFrame.new(at.X, size.Y / 2, at.Z - (keepName and 0 or 1)) * CFrame.Angles(0, math.pi, 0) * cf.Rotation:Inverse() * cf:ToObjectSpace(v:GetPivot()))
	for _, p in v:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	v.Parent = stallModel
end

local ids = { "BenchPress", "Curls", "DipBars", "ShoulderPress" }
for i, id in ids do
	local x = -45 + (i - 1) * 30
	meshify(station(id, x - 7, -115), id, x - 7, -115)
	meshify(station(id, x + 7, -140), id, x + 7, -140)
end

-- ------------------------------------------------------------------ shops
local function stall(name, x, z, roof, label, useKey, action)
	local m = M(workspace, name)
	local base = CFrame.new(x, 0, z)
	local counter = P(m, "Counter", Vector3.new(14, 4, 4), base * CFrame.new(0, 2, 0), C(170, 115, 70), Enum.Material.Wood)
	for _, s in { -1, 1 } do
		P(m, "Pole", Vector3.new(1, 12, 1), base * CFrame.new(s * 6.5, 6, 2), C(250, 250, 250))
	end
	for k = 0, 6 do
		P(m, "Awning", Vector3.new(2, 0.6, 7), base * CFrame.new(-6 + k * 2, 12.3, 0.5) * CFrame.Angles(math.rad(-12), 0, 0), k % 2 == 0 and roof or C(255, 255, 255))
	end
	sign(m, label, base * CFrame.new(0, 15, 0) * CFrame.Angles(0, math.pi, 0), Vector3.new(16, 4, 0.5), roof)
	prompt(counter, action, label, useKey)
	return m
end
stall("ToyShop", -40, 15, C(80, 160, 255), "TOY SHOP", "ToyShop", "Shop")
stall("SellShack", 40, 15, C(230, 60, 60), "SELL SHACK", "SellShack", "Sell Animals")
stall("RobuxShop", 40, -40, C(255, 180, 40), "SPECIAL SHOP", "RobuxShop", "Open")
buildingMesh(workspace:FindFirstChild("ToyShop"), "ToyShop", 18)
buildingMesh(workspace:FindFirstChild("SellShack"), "SellShack", 18)
buildingMesh(workspace:FindFirstChild("RobuxShop"), "RobuxStall", 18)
local idx = M(workspace, "IndexBoard")
local board = P(idx, "Board", Vector3.new(16, 10, 1), CFrame.new(-40, 7, -40) * CFrame.Angles(0, math.rad(180), 0), C(150, 90, 255))
sign(idx, "ANIMAL INDEX", CFrame.new(-40, 13.5, -40.6) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(16, 3, 0.4), C(120, 60, 220))
prompt(board, "Open", "Animal Index", "Index")
for _, c in idx:GetChildren() do
	if c.Name == "Sign" then
		c:Destroy()
	end
end
buildingMesh(idx, "IndexBoard", 16, "Board")

-- ------------------------------------------------------------------ leaderboards (filled by LeaderboardService)
do
	local old = workspace:FindFirstChild("Leaderboards")
	if old then
		old:Destroy()
	end
	local lb = F(workspace, "Leaderboards")
	local spots = {
		{ "Earned", "💰 MOST MONEY", CFrame.new(-68, 0, -12) * CFrame.Angles(0, math.rad(-90), 0), C(70, 190, 90) },
		{ "Luck", "⭐ LUCKIEST CATCH", CFrame.new(-68, 0, -48) * CFrame.Angles(0, math.rad(-90), 0), C(255, 180, 40) },
		{ "Power", "💪 STRONGEST", CFrame.new(68, 0, -12) * CFrame.Angles(0, math.rad(90), 0), C(80, 150, 255) },
	}
	for _, sp in spots do
		local m = M(lb, sp[1])
		local base = sp[3]
		for _, sx in { -1, 1 } do
			P(m, "Leg", Vector3.new(1.2, 6, 1.2), base * CFrame.new(sx * 6.5, 3, 0), C(250, 250, 250))
		end
		local board = P(m, "BoardPart", Vector3.new(15, 16, 1), base * CFrame.new(0, 13, 0), sp[4])
		local sg = Instance.new("SurfaceGui")
		sg.Name = "Board"
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 24
		sg.LightInfluence = 0
		sg.MaxDistance = 160
		local bg = Instance.new("Frame")
		bg.Size = UDim2.new(1, -24, 1, -24)
		bg.Position = UDim2.fromOffset(12, 12)
		bg.BackgroundColor3 = C(34, 31, 44)
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 16)
		cr.Parent = bg
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 4)
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = bg
		local function line(name, text, h, order, color)
			local t = Instance.new("TextLabel")
			t.Name = name
			t.Size = UDim2.new(1, -20, 0, h)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = text
			t.TextColor3 = color or C(255, 255, 255)
			t.LayoutOrder = order
			local st = Instance.new("UIStroke")
			st.Thickness = 2
			st.Color = C(20, 16, 30)
			st.Parent = t
			t.Parent = bg
		end
		line("Title", sp[2], 44, 0, sp[4]:Lerp(C(255, 255, 255), 0.4))
		line("Note", "", 18, 1, C(190, 190, 210))
		for i = 1, 10 do
			line("Row" .. i, "", 26, 1 + i, i == 1 and C(255, 215, 60) or i <= 3 and C(220, 225, 240) or C(200, 200, 215))
		end
		bg.Parent = sg
		sg.Parent = board
	end
end

-- ------------------------------------------------------------------ performance pass (phones)
-- Nothing in the world uses Touched, so CanTouch is off everywhere; decorations also skip raycasts,
-- collisions and (for tiny pieces) shadows. Gameplay floors, walls and the gym/shop props keep collisions.
local DECOR = { Emboss = true, Crayon = true, CrayonTip = true, FenceRail = true, Flower = true, CardPost = true, Sign = true,
	Trunk = true, Canopy = true, Canopy2 = true, Stick = true, Pop = true, Swirl = true, Wrap = true, Tip = true, Ring = true,
	Pole = true, Beak = true, Arrow = true, Rail = true, Post = true, GatePost = true, Leaves = true, Pine = true, Cap = false }
local stats = { touchOff = 0, decor = 0 }
for _, root in { workspace:FindFirstChild("World"), workspace:FindFirstChild("Plots"), workspace:FindFirstChild("Gym"),
	workspace:FindFirstChild("ToyShop"), workspace:FindFirstChild("SellShack"), workspace:FindFirstChild("RobuxShop"),
	workspace:FindFirstChild("IndexBoard"), workspace:FindFirstChild("ThrowPad") } do
	if root then
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanTouch = false
				stats.touchOff += 1
				local isProp = p:FindFirstAncestor("PropsL") or p:FindFirstAncestor("PropsR")
				if DECOR[p.Name] or isProp then
					p.CanCollide = false
					p.CanQuery = false
					stats.decor += 1
					if p.Name == "Emboss" or p.Name == "CrayonTip" or p.Size.Magnitude < 3 then
						p.CastShadow = false
					end
				end
			end
		end
	end
end
print("[build_world] perf: CanTouch off on", stats.touchOff, "parts; decor (no collide/query) on", stats.decor)
print("[build_world] done:", #workspace:GetDescendants(), "instances in workspace")
