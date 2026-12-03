--!strict
-- GymController: the training HUD. Tap LIFT at the top of the rep (ring turns gold) for a PERFECT x2.
-- The server caps the rep rate and decides the gain; this shows it with a pitch-laddered combo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local PlayerAnim = require(ReplicatedStorage.Shared.PlayerAnim)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Gym = {}
Gym.active = nil :: string?
local ctx: any
local UI: any
local player = Players.LocalPlayer
local frame: Frame
local ring: Frame
local infoL: TextLabel
local combo, lastRepAt = 0, 0
local pulseT = 0 -- last PERFECT rep: the ring pulses from here
local comboL: TextLabel

local function effort(): number
	local char = player.Character
	if not char or not Gym.active then
		return 0
	end
	local t0 = char:GetAttribute("PoseT0") :: number? or 0
	local t = workspace:GetServerTimeNow() - t0
	local period = PlayerAnim.RepPeriod[Gym.active] or 1
	local p = (t / period) % 1
	-- matches PlayerAnim.rep: top hold between 0.45 and 0.55, plus a little ramp each side
	if Gym.active == "Curls" then
		p = (p * 2) % 1 -- curls alternate arms twice per period
	end
	return 1 - math.min(1, math.abs(p - 0.5) / 0.5)
end

local function lift()
	if not Gym.active then
		return
	end
	local e = effort()
	Remotes.GymRep:FireServer(e >= 0.85)
end

local function refreshInfo()
	local d = ctx.State.data
	if not d or not Gym.active then
		return
	end
	local g = Config.GymById[Gym.active]
	local tier = d.gym[g.id] or 1
	infoL.Text = string.format("%s  ·  %s  ·  +%s per rep", g.name, Config.GymTiers[tier] or "?", Util.fmt(Util.gymPower(g.index, tier)))
	local cost = g.upgrade[tier]
	if cost then
		if d.cash >= cost then
			Gym.bar.set(1, string.format("%s ready! Tap UPGRADE (%s)", Config.GymTiers[tier + 1], Util.money(cost)))
		else
			Gym.bar.set(d.cash / cost, string.format("Next: %s   %s / %s", Config.GymTiers[tier + 1], Util.money(d.cash), Util.money(cost)))
		end
	else
		Gym.bar.set(1, "MAXED!")
	end
end

function Gym.init(c)
	ctx = c
	UI = c.UI
	frame = UI.new("Frame", { Name = "Training", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = ctx.HUD.root })
	local touch = ctx.HUD.touch
	-- button centre sits 140 px in from the right edge so the pulsing ring (up to ~270 px) stays on screen
	local liftY = touch and -380 or -226
	local btn = UI.button({ Text = "LIFT!", Color = UI.Colors.red, Size = UDim2.fromOffset(170, 170), Position = UDim2.new(1, -225, 1, liftY), Parent = frame }, lift)
	Gym.liftCenterY = liftY + 85
	-- rep combo above the LIFT button (reps less than 1.2 s apart)
	-- PC: left of the LIFT button (STOP/UPGRADE sit above it); touch: above it (STOP/UPGRADE are at the bottom)
	comboL = UI.label({ Text = "", TextColor3 = UI.Colors.yellow, Size = UDim2.fromOffset(200, 44), Position = touch and UDim2.new(1, -240, 1, liftY - 52) or UDim2.new(1, -440, 1, liftY + 63), TextXAlignment = touch and Enum.TextXAlignment.Center or Enum.TextXAlignment.Right, Parent = frame, Stroke = 3.5 })
	btn:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	ring = UI.new("Frame", { Size = UDim2.fromOffset(200, 200), Position = UDim2.new(1, -205, 1, -211), BackgroundTransparency = 1, ZIndex = 0, Parent = frame }, { UI.corner(100), UI.new("UIStroke", { Thickness = 8, Color = Color3.new(1, 1, 1) }) })
	UI.button({ Text = "STOP", Color = UI.Colors.grey, Size = UDim2.fromOffset(150, 56), Position = touch and UDim2.new(1, -380, 1, -120) or UDim2.new(1, -180, 1, -304), Parent = frame }, function()
		Remotes.GymStop:FireServer()
	end)
	UI.button({ Text = "UPGRADE", Color = UI.Colors.green, Size = UDim2.fromOffset(150, 56), Position = touch and UDim2.new(1, -540, 1, -120) or UDim2.new(1, -340, 1, -304), Parent = frame }, function()
		if Gym.active then
			ctx.Panels.open("Station", Gym.active)
		end
	end)
	infoL = UI.label({ Text = "", Size = UDim2.fromOffset(560, 40), Position = UDim2.new(0.5, -280, 1, -60), Parent = frame, Stroke = 3 })
	Gym.bar = UI.progressBar(frame, UDim2.fromOffset(440, 30), UDim2.new(0.5, -220, 1, -140), UI.Colors.orange)
	UI.label({ Text = "Tap LIFT when the ring turns GOLD for PERFECT x2!", TextColor3 = UI.Colors.yellow, Size = UDim2.fromOffset(560, 30), Position = UDim2.new(0.5, -280, 1, -96), Parent = frame, Stroke = 2.5 })
end

-- Workout camera: a framed 3/4 view of the lift instead of whatever angle you walked up with (from behind a
-- bench press you only saw shoes). Eases in, and eases back to the saved view when you stop.
local camera = workspace.CurrentCamera
local savedCF: CFrame? = nil
local function glide(to: CFrame, t: number)
	local from, t0 = camera.CFrame, os.clock()
	while os.clock() - t0 < t do
		local k = (os.clock() - t0) / t
		camera.CFrame = from:Lerp(to, 1 - (1 - k) ^ 3)
		RunService.RenderStepped:Wait()
	end
	camera.CFrame = to
end
local function gymCamera(on: boolean)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if on and hrp then
		task.wait(0.1) -- the server has just posed the character on the station
		local cf = hrp.CFrame
		local centre = hrp.Position
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local want: CFrame
		if flat.Magnitude < 0.3 then
			-- lying down (bench): side view, slightly towards the head, from above
			local side = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
			local head = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z)
			head = head.Magnitude > 0.1 and head.Unit or Vector3.zero
			want = CFrame.lookAt(centre + side * 9 + head * 2 + Vector3.new(0, 6, 0), centre + Vector3.new(0, 0.5, 0))
		else
			local fwd = flat.Unit
			local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
			want = CFrame.lookAt(centre + fwd * 9 + right * 6 + Vector3.new(0, 3.5, 0), centre + Vector3.new(0, 1.2, 0))
		end
		savedCF = camera.CFrame
		camera.CameraType = Enum.CameraType.Scriptable
		glide(want, 0.5)
	elseif not on and camera.CameraType == Enum.CameraType.Scriptable then
		if savedCF then
			glide(savedCF, 0.35)
		end
		camera.CameraType = Enum.CameraType.Custom
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
	end
end

function Gym.start()
	Remotes.GymState.OnClientEvent:Connect(function(id)
		local was = Gym.active
		Gym.active = id
		if id and not was then
			task.spawn(gymCamera, true)
		elseif not id and was then
			task.spawn(gymCamera, false)
		end
		frame.Visible = id ~= nil
		for _, b in ctx.HUD.menu do
			b.Visible = id == nil
		end
		if id then
			combo = 0
			refreshInfo()
			UI.popIn(frame)
		end
	end)
	ctx.State.Changed.Event:Connect(refreshInfo)
	ctx.State.StatsChanged.Event:Connect(refreshInfo)
	Remotes.Rep.OnClientEvent:Connect(function(gain: number, perfect: boolean)
		local now = os.clock()
		combo = (now - lastRepAt < 1.2) and combo + 1 or 1
		lastRepAt = now
		UI.play("pop", 0.8 * 1.0595 ^ math.min(combo - 1, 12), 0.5) -- +1 semitone per rep, capped at an octave
		if perfect then
			UI.play("sparkle", 1.2, 0.35)
			pulseT = now -- gold ring pulse on the same frame as the sound (drawn in RenderStepped)
		end
		comboL.Text = combo >= 3 and ("COMBO x" .. combo) or ""
		if combo >= 3 then
			comboL.TextColor3 = combo >= 10 and Color3.fromRGB(255, 120, 60) or UI.Colors.yellow
			UI.pop(comboL, 1.25)
		end
		local x = 0.5 + (math.random() - 0.5) * 0.2
		UI.floatText(ctx.HUD.root, (perfect and "PERFECT +" or "+") .. Util.fmt(gain) .. " POWER", UDim2.new(x, 0, 0.45, 0), perfect and UI.Colors.yellow or Color3.fromRGB(120, 210, 255))
	end)
	RunService.RenderStepped:Connect(function()
		if Gym.active then
			local e = effort()
			local pulse = math.max(0, 1 - (os.clock() - pulseT) / 0.25)
			local s = 182 + 60 * e + 28 * pulse
			ring.Size = UDim2.fromOffset(s, s)
			ring.Position = UDim2.new(1, -140 - s / 2, 1, Gym.liftCenterY - s / 2)
			local st = ring:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = (e >= 0.85 or pulse > 0) and UI.Colors.yellow or Color3.new(1, 1, 1)
			st.Thickness = (e >= 0.85 and 12 or 6) + 10 * pulse
			if os.clock() - lastRepAt > 1.2 and comboL.Text ~= "" then
				comboL.Text = "" -- combo broken
			end
		end
	end)
	ContextActionService:BindAction("GymLift", function(_, st)
		if st == Enum.UserInputState.Begin and Gym.active then
			lift()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
end

return Gym
