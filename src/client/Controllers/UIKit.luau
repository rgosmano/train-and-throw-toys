--!strict
-- UIKit: one look for every screen. Chunky toy style (thick dark outline, bright fills, Fredoka),
-- every button squashes + clicks, numbers roll, panels pop in. Touch targets are >= 48 px.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")

local UI = {}

UI.Font = Enum.Font.FredokaOne
UI.Ink = Color3.fromRGB(30, 24, 44)
UI.Colors = {
	purple = Color3.fromRGB(155, 70, 235),
	orange = Color3.fromRGB(255, 150, 40),
	green = Color3.fromRGB(70, 205, 90),
	red = Color3.fromRGB(235, 70, 80),
	blue = Color3.fromRGB(70, 150, 255),
	yellow = Color3.fromRGB(255, 205, 50),
	panel = Color3.fromRGB(34, 31, 44),
	card = Color3.fromRGB(52, 48, 66),
	magenta = Color3.fromRGB(225, 70, 215),
	white = Color3.new(1, 1, 1),
	grey = Color3.fromRGB(120, 120, 135),
	pink = Color3.fromRGB(255, 90, 170),
}

UI.Sounds = {
	click = "rbxassetid://87437544236708",
	pop = "rbxassetid://109359226723492",
	cash = "rbxassetid://1319346243",
	whoosh = "rbxassetid://125346857027000",
	levelup = "rbxassetid://112485797063762",
	fanfare = "rbxassetid://81614326929268",
	thud = "rbxassetid://9119999028",
	sparkle = "rbxassetid://117011707307950",
	drumroll = "rbxassetid://4398694764",
	cheer = "rbxassetid://132079977802654",
	-- footsteps: ElevenLabs takes, uploaded 2026-11-24 (see docs/audio-provenance.csv)
	stepPaws = "rbxassetid://94659622743099",
	stepHooves = "rbxassetid://137291537911018",
	stepHeavy = "rbxassetid://112622461556134",
	stepWaddle = "rbxassetid://136723042175998",
	stepWings = "rbxassetid://124161272268742",
}

UI.settings = { sfx = 1, music = 0.6, calm = false }
local soundCache: { [string]: Sound } = {}
function UI.play(name: string, pitch: number?, volume: number?): Sound?
	local id = UI.Sounds[name] or name
	if not id or id == "" then
		return nil
	end
	local base = soundCache[id]
	if not base then
		base = Instance.new("Sound")
		base.SoundId = id
		base.Parent = SoundService
		soundCache[id] = base
	end
	local s = base:Clone()
	s.PlaybackSpeed = (pitch or 1) * (0.96 + math.random() * 0.08)
	s.Volume = (volume or 0.6) * UI.settings.sfx
	s.Parent = SoundService
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(12, function()
		if s.Parent then
			s:Destroy()
		end
	end)
	return s
end

function UI.tween(obj: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function UI.new(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for k, v in props do
		(o :: any)[k] = v
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end

function UI.corner(r: number?): UICorner
	return UI.new("UICorner", { CornerRadius = UDim.new(0, r or 14) })
end

function UI.stroke(th: number?, color: Color3?): UIStroke
	return UI.new("UIStroke", { Thickness = th or 3, Color = color or UI.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function UI.gradient(top: Color3, bottom: Color3): UIGradient
	return UI.new("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 })
end

function UI.label(props: { [string]: any }): TextLabel
	local stroke = props.Stroke
	props.Stroke = nil
	local l = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextColor3 = UI.Colors.white,
		TextScaled = true,
	})
	for k, v in props do
		(l :: any)[k] = v
	end
	if stroke ~= false then
		UI.new("UIStroke", { Thickness = stroke or 2.5, Color = UI.Ink, Parent = l })
	end
	return l
end

-- 3D button (after the "your button vs mine" video): a darker BASE (the button itself) with a lighter FACE on top.
-- Pressing pushes the face down onto the base; a soft highlight sits on the face's top; hovering sweeps a glint
-- across it; clicking throws a little burst of sparkles out of the button. Callers still get a TextButton with a
-- "Label" child and a UICorner they may change (the face copies it).
local SPARKLE_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local DEPTH = 5
local function faceColors(color: Color3): (ColorSequence, Color3)
	return ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.2), color:Lerp(Color3.new(0, 0, 0), 0.05)), color:Lerp(Color3.new(0, 0, 0), 0.42)
end

-- A small sparkle burst out of a GUI object (used by buttons; reusable for any "pop").
function UI.burst(g: GuiObject, color: Color3?, count: number?)
	if UI.calmMotion() then
		return
	end
	local n = count or 7
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.6
		local d = 34 + math.random() * 30
		local sz = 14 + math.random() * 12
		local sp = UI.new("ImageLabel", {
			Image = SPARKLE_TEX,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(sz, sz),
			ImageColor3 = (color or Color3.fromRGB(255, 240, 160)):Lerp(Color3.new(1, 1, 1), math.random() * 0.5),
			ZIndex = (g.ZIndex or 1) + 5,
			Parent = g,
		})
		UI.tween(sp, 0.38, { Position = UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d), Size = UDim2.fromOffset(0, 0), Rotation = math.random(-120, 120) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.4, function()
			sp:Destroy()
		end)
	end
end

function UI.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local color = props.Color or UI.Colors.green
	props.Color = nil
	local text = props.Text or ""
	props.Text = nil
	local seq, baseCol = faceColors(color)
	local b = UI.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = baseCol, -- the base / depth
		Text = "",
		Size = UDim2.fromOffset(160, 52),
	})
	for k, v in props do
		(b :: any)[k] = v
	end
	local corner = UI.corner(12)
	corner.Parent = b
	UI.stroke(3).Parent = b
	local face = UI.new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -DEPTH), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = b.ZIndex, Parent = b })
	local faceCorner = UI.new("UICorner", { CornerRadius = corner.CornerRadius, Parent = face })
	corner:GetPropertyChangedSignal("CornerRadius"):Connect(function()
		faceCorner.CornerRadius = corner.CornerRadius
	end)
	UI.new("UIGradient", { Name = "FaceGradient", Color = seq, Rotation = 90, Parent = face })
	-- soft highlight on the top of the face
	local hi = UI.new("Frame", { Name = "Highlight", Size = UDim2.new(1, -10, 0.42, 0), Position = UDim2.fromOffset(5, 3), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = b.ZIndex, Parent = face }, {
		UI.new("UICorner", { CornerRadius = UDim.new(0, 8) }),
		UI.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local _ = hi
	local scale = UI.new("UIScale", { Parent = b })
	local lbl = UI.label({ Name = "Label", Text = text, Size = UDim2.new(1, -12, 1, -10 - DEPTH), Position = UDim2.fromOffset(6, 5), ZIndex = b.ZIndex + 1, Parent = b })
	local pressed = false
	local function press(on: boolean)
		pressed = on
		-- the face (and its text) sinks onto the base
		UI.tween(face, on and 0.05 or 0.16, { Position = UDim2.fromOffset(0, on and DEPTH - 1 or 0) }, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back)
		UI.tween(lbl, on and 0.05 or 0.16, { Position = UDim2.fromOffset(6, on and 5 + DEPTH - 1 or 5) }, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back)
		UI.tween(scale, on and 0.06 or 0.18, { Scale = on and 0.95 or 1 }, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back)
	end
	local glinting = false
	b.MouseEnter:Connect(function()
		UI.tween(scale, 0.12, { Scale = 1.05 }, Enum.EasingStyle.Back)
		-- one glint across the face per hover
		if not glinting and not UI.calmMotion() then
			glinting = true
			local gl = UI.new("Frame", { Name = "Glint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = b.ZIndex, Parent = face }, {
				UI.new("UICorner", { CornerRadius = corner.CornerRadius }),
			})
			local gg = UI.new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = gl })
			UI.tween(gg, 0.5, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			task.delay(0.55, function()
				gl:Destroy()
				glinting = false
			end)
		end
	end)
	b.MouseLeave:Connect(function()
		if pressed then
			press(false)
		end
		UI.tween(scale, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		press(true)
	end)
	b.MouseButton1Up:Connect(function()
		press(false)
	end)
	b.Activated:Connect(function()
		UI.play("click", 0.95 + math.random() * 0.1, 0.5) -- small pitch jitter so repeated clicks never sound identical
		if pressed then
			press(false) -- touch taps may not send MouseButton1Up
		end
		-- every click reacts: a sparkle burst and a little shake
		UI.burst(b, color:Lerp(Color3.new(1, 1, 1), 0.4), 6)
		if not UI.calmMotion() then
			task.spawn(function()
				UI.tween(b, 0.05, { Rotation = -4 })
				task.wait(0.05)
				UI.tween(b, 0.06, { Rotation = 3 })
				task.wait(0.06)
				UI.tween(b, 0.08, { Rotation = 0 }, Enum.EasingStyle.Back)
			end)
		end
		onClick()
	end)
	b:SetAttribute("Kit", true)
	return b
end

function UI.setButtonColor(b: TextButton, color: Color3)
	local seq, baseCol = faceColors(color)
	local face = b:FindFirstChild("Face")
	local g = face and face:FindFirstChild("FaceGradient") :: UIGradient?
	if g then
		g.Color = seq
		b.BackgroundColor3 = baseCol
	end
end

function UI.setText(b: Instance, text: string)
	local l = b:FindFirstChild("Label") :: TextLabel?
	if l then
		l.Text = text
	end
end

-- Full-screen root that scales its contents with screen height (designed at 800 px tall).
-- The frame is enlarged by 1/scale so that, after UIScale, it still exactly covers the screen and
-- right/bottom-anchored elements stay in their corners. Floor 0.6 keeps 96 px tiles >= 58 px and
-- 170 px THROW/LIFT buttons >= 100 px on the smallest phones (touch targets >= 44 px).
function UI.responsiveRoot(gui: ScreenGui, name: string, minScale: number?): Frame
	local root = UI.new("Frame", { Name = name, BackgroundTransparency = 1, Parent = gui })
	local sc = UI.new("UIScale", { Parent = root })
	local cam = workspace.CurrentCamera :: Camera
	local function fit()
		local k = math.clamp(cam.ViewportSize.Y / 800, minScale or 0.6, 1.15)
		sc.Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	fit()
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return root
end

-- Number pop: 130% -> 100% with a spring (used when a stat goes up).
function UI.pop(g: GuiObject, from: number?)
	local sc = g:FindFirstChildOfClass("UIScale") or UI.new("UIScale", { Parent = g })
	sc.Scale = from or 1.3
	UI.tween(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Shake and FOV pulses are skipped on touch devices and when the player asked for reduced motion.
function UI.calmMotion(): boolean
	local ok, reduced = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return UI.settings.calm or (ok and reduced == true) or game:GetService("UserInputService").TouchEnabled
end

-- Pop a GuiObject in (scale overshoot) — used by every panel/popup.
function UI.popIn(g: GuiObject)
	local sc = g:FindFirstChildOfClass("UIScale") or UI.new("UIScale", { Parent = g })
	sc.Scale = 0.6
	g.Visible = true
	UI.tween(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	UI.play("pop", 1.1, 0.45)
end

function UI.popOut(g: GuiObject, cb: (() -> ())?)
	local sc = g:FindFirstChildOfClass("UIScale") or UI.new("UIScale", { Parent = g })
	local tw = UI.tween(sc, 0.14, { Scale = 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tw.Completed:Once(function()
		g.Visible = false
		sc.Scale = 1
		if cb then
			cb()
		end
	end)
end

-- A modal panel with a coloured header and a close X. Returns frame, body.
function UI.panel(parent: Instance, title: string, color: Color3, size: UDim2, onClose: () -> ()): (Frame, Frame, TextLabel)
	local f = UI.new("Frame", {
		Name = title,
		Size = size,
		Position = UDim2.fromScale(0.5, 0.52),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = UI.Colors.panel,
		Visible = false,
		Parent = parent,
	}, { UI.corner(18), UI.stroke(4) })
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(size.X.Offset > 0 and size.X.Offset or 900, size.Y.Offset > 0 and size.Y.Offset or 640), Parent = f })
	local header = UI.new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = f,
	}, { UI.corner(18), UI.gradient(color:Lerp(Color3.new(1, 1, 1), 0.2), color) })
	UI.new("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), BackgroundColor3 = color, BorderSizePixel = 0, Parent = header })
	UI.stripes(header)
	local titleL = UI.label({ Text = title, Size = UDim2.new(1, -140, 0, 42), Position = UDim2.fromOffset(18, 8), TextXAlignment = Enum.TextXAlignment.Left, Parent = header, Stroke = 3 })
	local close = UI.button({ Text = "X", Color = UI.Colors.red, Size = UDim2.fromOffset(56, 56), Position = UDim2.new(1, -62, 0, 1), Parent = header }, onClose)
	local _ = close
	local body = UI.new("Frame", {
		Name = "Body",
		Size = UDim2.new(1, -24, 1, -76),
		Position = UDim2.fromOffset(12, 66),
		BackgroundTransparency = 1,
		Parent = f,
	})
	return f, body, titleL
end

-- Diagonal light stripes across a header (the chunky "candy" header look).
function UI.stripes(parent: GuiObject)
	local clip = UI.new("Frame", { Name = "Stripes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = parent.ZIndex, Parent = parent }, { UI.corner(18) })
	local art = require(game:GetService("ReplicatedStorage").Shared.Config).UIArt
	if art and art.headerStripes ~= "" then
		local img = UI.new("ImageLabel", { Image = art.headerStripes, BackgroundTransparency = 1, ImageTransparency = 0.6, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(256, 64), Size = UDim2.new(1, 256, 1, 0), Parent = clip })
		TweenService:Create(img, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromOffset(-256, 0) }):Play()
		return clip
	end
	for i = 0, 30 do
		UI.new("Frame", { Size = UDim2.new(0, 16, 3, 0), Position = UDim2.new(0, i * 44 - 40, -1, 0), Rotation = 30, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = clip })
	end
	return clip
end

-- ------------------------------------------------------------------ looping motion helpers
-- Gentle idle bob (pixels), phase-offset so a row of icons doesn't move in lockstep.
function UI.bob(g: GuiObject, amp: number?, period: number?, phase: number?)
	local base = g.Position
	task.delay(phase or 0, function()
		if g.Parent then
			TweenService:Create(g, TweenInfo.new((period or 2.4) / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = base - UDim2.fromOffset(0, amp or 3) }):Play()
		end
	end)
end

-- Looping wobble (rotation), e.g. NEW! stickers and the lucky paw.
function UI.wobble(g: GuiObject, deg: number?, period: number?)
	local r0 = g.Rotation
	g.Rotation = r0 - (deg or 6)
	TweenService:Create(g, TweenInfo.new((period or 0.9) / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = r0 + (deg or 6) }):Play()
end

-- A light sweep across a card every `every` seconds while it exists.
-- Light glint: a soft-edged gradient band sweeps across (UIGradient on a full overlay, rounded like its parent, so it
-- reads as light on the surface, not a white rectangle), then a real sparkle twinkles in the corner.
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
function UI.shine(g: GuiObject, every: number?)
	local corner = g:FindFirstChildOfClass("UICorner")
	local glint = UI.new("Frame", { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 8, Parent = g })
	if corner then
		UI.new("UICorner", { CornerRadius = corner.CornerRadius, Parent = glint })
	end
	local grad = UI.new("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.47, 0.75),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.53, 0.75),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-1, 0),
		Parent = glint,
	})
	local star = UI.new("ImageLabel", { Name = "Twinkle", Image = SPARKLE, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(0, 0), ImageColor3 = Color3.fromRGB(255, 250, 220), ZIndex = 9, Parent = g })
	task.spawn(function()
		while glint.Parent do
			grad.Offset = Vector2.new(-1, 0)
			UI.tween(grad, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			task.wait(0.55)
			if not star.Parent then
				break
			end
			-- twinkle: grow while turning, then shrink away
			star.Rotation = 0
			UI.tween(star, 0.18, { Size = UDim2.fromOffset(30, 30), Rotation = 45 }, Enum.EasingStyle.Back)
			task.wait(0.22)
			UI.tween(star, 0.25, { Size = UDim2.fromOffset(0, 0), Rotation = 90 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(math.max(0.3, (every or 3) - 0.47))
		end
	end)
end

-- Cards pop in one after another (call right after building a list).
function UI.staggerIn(container: Instance, step: number?)
	local items = {}
	for _, c in container:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			table.insert(items, c)
		end
	end
	table.sort(items, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i, c in items do
		local sc = c:FindFirstChildOfClass("UIScale") or UI.new("UIScale", { Parent = c })
		sc.Scale = 0.55
		task.delay((i - 1) * (step or 0.025), function()
			if sc.Parent then
				UI.tween(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	end
end

-- Progress bar with an animated fill: returns { frame, set(k, text?) }.
function UI.progressBar(parent: Instance, size: UDim2, pos: UDim2, color: Color3)
	local f = UI.new("Frame", { Size = size, Position = pos, BackgroundColor3 = Color3.fromRGB(28, 24, 40), Parent = parent }, { UI.corner(10), UI.stroke(3) })
	local fill = UI.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = f }, { UI.corner(10), UI.gradient(color:Lerp(Color3.new(1, 1, 1), 0.25), color) })
	local lbl = UI.label({ Text = "", Size = UDim2.new(1, -12, 1, -4), Position = UDim2.fromOffset(6, 2), ZIndex = 3, Parent = f, Stroke = 2.5 })
	local self = { frame = f }
	function self.set(k: number, text: string?)
		UI.tween(fill, 0.4, { Size = UDim2.fromScale(math.clamp(k, 0, 1), 1) })
		if text then
			lbl.Text = text
		end
	end
	return self
end

-- Rotating light rays drawn in the 3D world behind something (depth-tested, so the animal stays in front).
function UI.sunburst(adornee: BasePart, color: Color3, studs: number): BillboardGui
	local bb = UI.new("BillboardGui", { Size = UDim2.fromScale(studs, studs), AlwaysOnTop = false, LightInfluence = 0, Adornee = adornee, Parent = adornee })
	local spin = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = bb })
	for i = 0, 11 do
		local ray = UI.new("Frame", { Size = UDim2.new(0.09, 0, 0.5, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 1), Rotation = i * 30, BackgroundColor3 = color, BorderSizePixel = 0, Parent = spin })
		UI.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.25), Parent = ray })
		-- rotate the ray around the centre by pivoting a holder
		local holder = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = i * 30, Parent = spin })
		ray.Rotation = 0
		ray.Parent = holder
	end
	TweenService:Create(spin, TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	return bb
end

-- An icon: Codex image if uploaded (Config.UIIcons), otherwise the emoji fallback.
function UI.icon(parent: Instance, key: string, emoji: string, size: UDim2, pos: UDim2): GuiObject
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
	local id = Config.UIIcons[key]
	if id and id ~= "" then
		return UI.new("ImageLabel", { Image = id, BackgroundTransparency = 1, Size = size, Position = pos, ScaleType = Enum.ScaleType.Fit, Parent = parent })
	end
	return UI.label({ Text = emoji, Size = size, Position = pos, Parent = parent, Stroke = false })
end

-- Spinning light rays behind something (shop cards, reward splash). Thin frames with a fading gradient, rotating.
function UI.rays(parent: Instance, color: Color3, n: number?, speed: number?): Frame
	local holder = UI.new("Frame", { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.6, 1.6), BackgroundTransparency = 1, ZIndex = 0, Parent = parent })
	UI.new("UIAspectRatioConstraint", { Parent = holder })
	local count = n or 10
	for i = 1, count do
		local r = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.13, 0, 1, 0), Rotation = i / count * 180, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 0, Parent = holder })
		UI.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.65, 0.55), NumberSequenceKeypoint.new(1, 1) }), Parent = r })
	end
	task.spawn(function()
		local rs = game:GetService("RunService")
		while holder.Parent do
			holder.Rotation += (speed or 12) * rs.RenderStepped:Wait()
		end
	end)
	return holder
end

-- Brush-slash wipe: two strokes cross the screen in an X, then fade (opening a big panel).
function UI.slashWipe(parent: Instance)
	if UI.calmMotion() then
		return
	end
	for i, rot in { -32, 32 } do
		local f = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 0, 26), Rotation = rot, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 60, Parent = parent }, {
			UI.new("UIStroke", { Thickness = 5, Color = UI.Ink }),
			UI.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0), NumberSequenceKeypoint.new(0.88, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		task.delay((i - 1) * 0.07, function()
			UI.play("whoosh", 1.3 + i * 0.1, 0.35)
			UI.tween(f, 0.16, { Size = UDim2.new(1.6, 0, 0, 26) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.wait(0.22)
			UI.tween(f, 0.2, { Size = UDim2.new(1.6, 0, 0, 0), BackgroundTransparency = 1 })
			task.wait(0.22)
			f:Destroy()
		end)
	end
end

-- An image icon if it has been uploaded (Config.UIIcons), otherwise nothing: emojis are never shown as icons.
function UI.iconImage(parent: Instance, key: string, size: UDim2, pos: UDim2, props: { [string]: any }?): ImageLabel?
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
	local id = Config.UIIcons[key]
	if not id or id == "" then
		return nil
	end
	local img = UI.new("ImageLabel", { Name = "Icon", Image = id, BackgroundTransparency = 1, Size = size, Position = pos, ScaleType = Enum.ScaleType.Fit, Parent = parent })
	for k, v in props or {} do
		(img :: any)[k] = v
	end
	return img
end

-- Number that rolls toward its target instead of jumping.
function UI.roller(label: TextLabel, fmt: (number) -> string)
	local shown, target = 0, 0
	local conn
	local self = {}
	function self.set(v: number, instant: boolean?)
		target = v
		if instant or shown == 0 then
			shown = v
			label.Text = fmt(v)
			return
		end
		if not conn then
			conn = RunService.RenderStepped:Connect(function(dt)
				shown += (target - shown) * math.min(1, dt * 10)
				if math.abs(target - shown) <= math.max(1, math.abs(target) * 0.001) then
					shown = target
					conn:Disconnect()
					conn = nil
				end
				label.Text = fmt(shown)
			end)
		end
	end
	return self
end

-- Floating "+N" text that drifts up and fades (screen position in pixels).
function UI.floatText(parent: Instance, text: string, pos: UDim2, color: Color3)
	local l = UI.label({ Text = text, TextColor3 = color, Size = UDim2.fromOffset(220, 46), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Parent = parent, Stroke = 3 })
	local sc = UI.new("UIScale", { Scale = 0.4, Parent = l })
	UI.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	UI.tween(l, 0.9, { Position = pos - UDim2.fromOffset(0, 70) })
	task.delay(0.5, function()
		UI.tween(l, 0.4, { TextTransparency = 1 })
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then
			UI.tween(st, 0.4, { Transparency = 1 })
		end
	end)
	task.delay(1, function()
		l:Destroy()
	end)
end

return UI
