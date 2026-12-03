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
	sg.PixelsPerStud = 16
	sg.MaxDistance = 320
	sg.LightInfluence = 1
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -16, 1, -16)
	frame.Position = UDim2.fromOffset(8, 8)
	frame.BackgroundTransparency = 1
	local st = Instance.new("UIStroke")
	st.Thickness = 10
	st.Color = color:Lerp(Color3.new(1, 1, 1), 0.35)
	st.Parent = frame
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 14)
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
}
local ZONE_TREE = { C(90, 200, 90), C(50, 140, 70), C(160, 190, 70), C(235, 245, 255), C(90, 70, 100) }

local half = W.laneWidth / 2
for zi, z in Config.Zones do
	local zf = Instance.new("Folder")
	zf.Name = "Zone" .. zi
	local z0 = W.throwLineZ + (zi - 1) * W.zoneLength
	local palette = BLOCKS[zi]
	local rng = Random.new(zi * 131)
	-- base slab (shows as the dark seams between mat tiles)
	P(zf, "Base", Vector3.new(W.laneWidth, 2, W.zoneLength), CFrame.new(0, -1.6, z0 + W.zoneLength / 2), z.ground2:Lerp(Color3.new(0, 0, 0), 0.35), Enum.Material.SmoothPlastic)
	-- foam play-mat tiles: two-tone checker, every tile embossed
	local matIds = ART.playmat or {}
	for row = 0, W.zoneLength / TILE - 1 do
		for col = 0, W.laneWidth / TILE - 1 do
			local x = -half + TILE * (col + 0.5)
			local zz = z0 + TILE * (row + 0.5)
			local dark = (row + col) % 2 == 0
			local col3 = dark and z.ground or z.ground2
			local tile = P(zf, "Mat", Vector3.new(TILE - 0.25, 1, TILE - 0.25), CFrame.new(x, -0.5, zz), col3, Enum.Material.SmoothPlastic)
			local id = matIds[(row * 7 + col * 3) % 3 + 1]
			if id and id ~= "" then
				textureOn(tile, id, Enum.NormalId.Top, TILE, col3:Lerp(Color3.new(1, 1, 1), 0.1))
			else
				local shape = (row + col * 2) % 3
				local emb = col3:Lerp(Color3.new(1, 1, 1), 0.16)
				if shape == 0 then
					P(zf, "Emboss", Vector3.new(0.12, 4.5, 4.5), CFrame.new(x, 0.06, zz) * CFrame.Angles(0, 0, math.rad(90)), emb, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
				elseif shape == 1 then
					P(zf, "Emboss", Vector3.new(4, 0.12, 4), CFrame.new(x, 0.06, zz) * CFrame.Angles(0, math.rad(45), 0), emb)
				else
					P(zf, "Emboss", Vector3.new(5, 0.12, 1.6), CFrame.new(x, 0.06, zz), emb)
					P(zf, "Emboss", Vector3.new(1.6, 0.12, 5), CFrame.new(x, 0.06, zz), emb)
				end
			end
		end
	end
	-- stepped alphabet-block cliffs (3 tiers), felt caps
	for _, sx in { -1, 1 } do
		local face = sx > 0 and Enum.NormalId.Left or Enum.NormalId.Right
		for t = 1, 3 do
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
					textureOn(b, letterIds[(li - 1) % #letterIds + 1], face, SEG, col3)
				else
					blockFace(b, face, col3, LETTERS:sub(li, li))
				end
				-- felt cap, overhanging the lane side a little
				local cap = P(zf, "Cap", Vector3.new(TIER_W + 1, 1.2, SEG), CFrame.new(cx - sx * 0.5, (t - 1) * TIER_H + TIER_H + 0.6, z0 + s + SEG / 2), z.ground2, zi == 4 and Enum.Material.Snow or Enum.Material.Fabric)
				textureOn(cap, ART.felt, Enum.NormalId.Top, 8, z.ground2)
			end
		end
		-- plateau beyond the cliffs, level with tier 3
		P(zf, "Plateau", Vector3.new(400, 4, W.zoneLength), CFrame.new(sx * (half + 3 * TIER_W + 200), 3 * TIER_H - 2, z0 + W.zoneLength / 2), z.ground2, zi == 4 and Enum.Material.Snow or Enum.Material.Fabric)
		-- crayon fence along the lane edge
		local ci = 0
		for s = 3, W.zoneLength - 3, 6 do
			ci += 1
			local c = CRAYONS[(ci + zi) % #CRAYONS + 1]
			P(zf, "Crayon", Vector3.new(4, 1.3, 1.3), CFrame.new(sx * (half - 1), 2, z0 + s) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			P(zf, "CrayonTip", Vector3.new(0.9, 0.8, 0.8), CFrame.new(sx * (half - 1), 4.4, z0 + s) * CFrame.Angles(0, 0, math.rad(90)), c:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end
		P(zf, "FenceRail", Vector3.new(0.5, 0.5, W.zoneLength), CFrame.new(sx * (half - 1), 2.6, z0 + W.zoneLength / 2), C(250, 250, 250))
		-- props on the tiers and plateau
		local props = F(zf, "Props" .. (sx > 0 and "R" or "L"))
		for s = 14, W.zoneLength - 14, 26 do
			local tier = rng:NextInteger(1, 3)
			local x = sx * (half + TIER_W / 2 + (tier - 1) * TIER_W)
			local base = CFrame.new(x, tier * TIER_H + 1.2, z0 + s + rng:NextNumber(-4, 4)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			local pick = rng:NextInteger(1, 7)
			if pick <= 2 then
				pegTree(props, base, ZONE_TREE[zi])
			elseif pick == 3 then
				lollipop(props, base, CRAYONS[rng:NextInteger(1, #CRAYONS)])
			elseif pick == 4 then
				crayon(props, base, CRAYONS[rng:NextInteger(1, #CRAYONS)], rng:NextNumber(9, 14))
			elseif pick == 5 then
				if zi == 1 or zi == 4 then
					duck(props, base)
				else
					rings(props, base)
				end
			else
				local name = ZONE_PROPS[zi][rng:NextInteger(1, 3)]
				if not propFromLib(props, name, base, nil) then
					pegTree(props, base, ZONE_TREE[zi])
				end
			end
		end
		for s = 30, W.zoneLength - 30, 45 do
			local base = CFrame.new(sx * (half + 3 * TIER_W + rng:NextNumber(8, 60)), 3 * TIER_H, z0 + s) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			pegTree(props, base, ZONE_TREE[zi]:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.15)))
		end
	end
	-- toy-block zone gate: Z-O-N-E block pillars + lid beam with sign
	for _, sx in { -1, 1 } do
		for i = 0, 3 do
			local col3 = palette[(i + zi) % #palette + 1]
			local b = P(zf, "GateBlock", Vector3.new(6, 6, 6), CFrame.new(sx * (half - 5), 3 + i * 6, z0 + 1), col3)
			blockFace(b, Enum.NormalId.Front, col3, ("ZONE"):sub(i + 1, i + 1))
			blockFace(b, Enum.NormalId.Back, col3, tostring(zi))
		end
	end
	P(zf, "GateLid", Vector3.new(W.laneWidth - 2, 4, 8), CFrame.new(0, 26, z0 + 1), palette[2], Enum.Material.SmoothPlastic)
	sign(zf, "ZONE " .. zi .. ": " .. z.name, CFrame.new(0, 26, z0 - 3.1), Vector3.new(60, 4.5, 0.4), z.trailColor:Lerp(C(30, 30, 40), 0.25))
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
P(lane, "FarGround", Vector3.new(1200, 4, 700), CFrame.new(0, 3 * TIER_H - 2, W.throwLineZ + laneLen + 345), Config.Zones[#Config.Zones].ground2, Enum.Material.Fabric)
P(lane, "EndWall", Vector3.new(W.laneWidth + 2, 3 * TIER_H, 10), CFrame.new(0, 1.5 * TIER_H, W.throwLineZ + laneLen + 5), BLOCKS[5][1])
