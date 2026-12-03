--!strict
-- HUD: <= 3 always-visible menu buttons (Shop, Animals, Index), Power + Cash bottom-left,
-- the THROW button bottom-right (only on the throw pad), active boost timers, toasts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(ReplicatedStorage.Shared.Util)

local HUD = {}
local ctx: any
local UI: any
local player = Players.LocalPlayer

function HUD.init(c)
	ctx = c
	UI = c.UI
	local gui = UI.new("ScreenGui", { Name = "HUD", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Parent = player:WaitForChild("PlayerGui") })
	HUD.gui = gui
	local root = UI.responsiveRoot(gui, "Root")
	HUD.root = root

	-- menu tiles: Index + Shop on the left, Animals on the right (genre convention), label overlapping the bottom edge
	local function tile(name: string, key: string, emoji: string, pos: UDim2, open: () -> ())
		local b = UI.button({ Text = "", Color = Color3.fromRGB(44, 40, 58), Size = UDim2.fromOffset(96, 96), Position = pos, Parent = root }, open)
		b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 20)
		local ic = UI.icon(b, key, emoji, UDim2.fromOffset(72, 72), UDim2.fromOffset(12, 4))
		UI.bob(ic, 3, 2.4, #root:GetChildren() * 0.37)
		UI.label({ Text = name, Size = UDim2.new(1, 16, 0, 32), Position = UDim2.new(0, -8, 1, -26), Parent = b, Stroke = 3.5, ZIndex = 3 })
		return b
	end
	HUD.indexBtn = tile("Index", "Index", "📖", UDim2.new(0, 14, 0.5, -152), function()
		ctx.Panels.toggle("Index")
	end)
	HUD.shopBtn = tile("Shop", "Shop", "🛒", UDim2.new(0, 14, 0.5, -32), function()
		ctx.Panels.toggle("Special")
	end)
	HUD.animalsBtn = tile("Animals", "Animals", "🐾", UDim2.new(1, -110, 0.5, -112), function()
		ctx.Panels.toggle("Animals")
	end)
	HUD.giftsBtn = tile("Gifts", "Gifts", "🎁", UDim2.new(0, 14, 0.5, 88), function()
		ctx.Panels.toggle("Gifts")
	end)
	-- red badge: how many playtime gifts are ready to claim
	local badge = UI.new("Frame", { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -22, 0, -10), BackgroundColor3 = UI.Colors.red, Visible = false, ZIndex = 5, Parent = HUD.giftsBtn }, { UI.corner(17), UI.stroke(3) })
	local badgeL = UI.label({ Text = "", Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), ZIndex = 6, Parent = badge, Stroke = 2 })
	task.spawn(function()
		local Cfg = require(ReplicatedStorage.Shared.Config)
		local lastN = 0
		while true do
			local start = player:GetAttribute("SessionStart") :: number?
			local n = 0
			if start then
				local mins = (workspace:GetServerTimeNow() - start) / 60
				local done = {}
				for id in string.gmatch(tostring(player:GetAttribute("GiftsClaimed") or ""), "%d+") do
					done[tonumber(id) :: number] = true
				end
				for i, g in Cfg.Gifts do
					if mins >= g.min and not done[i] then
						n += 1
					end
				end
			end
			badge.Visible = n > 0
			badgeL.Text = tostring(n)
			if n > lastN then
				UI.pop(badge, 1.6)
				UI.play("sparkle", 1.3, 0.4)
			end
			lastN = n
			task.wait(1)
		end
	end)
	HUD.menu = { HUD.indexBtn, HUD.shopBtn, HUD.animalsBtn, HUD.giftsBtn }
	local gear = UI.button({ Text = "", Color = Color3.fromRGB(44, 40, 58), Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -180, 0, 4), Parent = root }, function()
		ctx.Panels.toggle("Settings")
	end)
	if not UI.iconImage(gear, "Settings", UDim2.fromOffset(40, 40), UDim2.fromOffset(6, 6)) then
		(gear:FindFirstChild("Label") :: TextLabel).Text = "SET"
	end
	table.insert(HUD.menu, gear)
	-- admin panel button: only for players the server marked IsAdmin (the server re-checks every command anyway)
	local adminBtn = UI.button({ Text = "", Color = Color3.fromRGB(150, 50, 60), Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -240, 0, 4), Visible = false, Parent = root }, function()
		ctx.Panels.toggle("Admin")
	end)
	if not UI.iconImage(adminBtn, "Admin", UDim2.fromOffset(40, 40), UDim2.fromOffset(6, 6)) then
		(adminBtn:FindFirstChild("Label") :: TextLabel).Text = "ADM"
	end
	local function adminVis()
		adminBtn.Visible = player:GetAttribute("IsAdmin") == true
	end
	player:GetAttributeChangedSignal("IsAdmin"):Connect(adminVis)
	adminVis()

	-- stats bottom-left: big icon + number
	local stats = UI.new("Frame", { Name = "Stats", Size = UDim2.fromOffset(320, 130), Position = UDim2.new(0, 14, 1, -138), BackgroundTransparency = 1, Parent = root })
	local function statRow(key: string, emoji: string, y: number, color: Color3)
		UI.icon(stats, key, emoji, UDim2.fromOffset(48, 48), UDim2.fromOffset(0, y))
		return UI.label({ Text = "0", TextColor3 = color, Size = UDim2.fromOffset(260, 48), Position = UDim2.fromOffset(56, y), TextXAlignment = Enum.TextXAlignment.Left, Parent = stats, Stroke = 3.5 })
	end
	local powerL = statRow("Power", "💪", 0, Color3.fromRGB(110, 200, 255))
	local cashL = statRow("Cash", "💵", 50, Color3.fromRGB(120, 255, 110))
	HUD.cashLabel = cashL
	local incomeL = UI.label({ Text = "", TextColor3 = Color3.fromRGB(200, 255, 200), Size = UDim2.fromOffset(220, 26), Position = UDim2.fromOffset(58, 100), TextXAlignment = Enum.TextXAlignment.Left, Parent = stats, Stroke = 2.5 })

	-- context hint, top centre ("Throw a toy!", "Buy a new toy!", ...)
	local hintPill = UI.new("Frame", { Name = "HintPill", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 46), Position = UDim2.new(0.5, 0, 0, 52), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(28, 24, 40), BackgroundTransparency = 0.3, Visible = false, Parent = root }, {
		UI.corner(23),
		UI.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
	})
	HUD.hint = UI.label({ Name = "Hint", Text = "", TextScaled = false, TextSize = 28, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 46), Parent = hintPill, Stroke = 3 })
	HUD.hint:GetPropertyChangedSignal("Text"):Connect(function()
		hintPill.Visible = HUD.hint.Text ~= ""
	end)
	local powerR = UI.roller(powerL, Util.fmt)
	local cashR = UI.roller(cashL, Util.money)
	local lastCash = 0
	local lastPower = 0

	-- boosts strip (top-centre) — real server timers only
	local boosts = UI.new("Frame", { Name = "Boosts", Size = UDim2.fromOffset(420, 40), Position = UDim2.new(0.5, -210, 0, 8), BackgroundTransparency = 1, Parent = root }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }),
	})
	local function chip(key: string, text: string, color: Color3)
		local f = UI.new("Frame", { Size = UDim2.fromOffset(190, 36), BackgroundColor3 = color, Parent = boosts }, { UI.corner(10), UI.stroke(2.5) })
		local img = UI.iconImage(f, key, UDim2.fromOffset(30, 30), UDim2.fromOffset(4, 3))
		local x = img and 36 or 5
		UI.label({ Text = text, Size = UDim2.new(1, -x - 5, 1, -6), Position = UDim2.fromOffset(x, 3), Parent = f })
	end

	ctx.State.StatsChanged.Event:Connect(function(s)
		powerR.set(s.power)
		cashR.set(s.cash)
		if lastPower > 0 and s.power > lastPower then
			UI.pop(powerL, 1.25)
		end
		lastPower = s.power
		if lastCash > 0 and s.cash - lastCash > s.income * 1.5 then
			UI.pop(cashL, 1.35)
		end
		if s.cash > lastCash and lastCash > 0 and s.cash - lastCash > s.income * 1.5 then
			UI.floatText(root, "+" .. Util.money(s.cash - lastCash), UDim2.new(0, 180, 1, -120), Color3.fromRGB(120, 255, 120))
		end
		lastCash = s.cash
		incomeL.Text = s.income > 0 and ("+" .. Util.money(s.income) .. "/s") or ""
		for _, c in boosts:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		if s.boosts.cash > 0 then
			chip("Cash", "x2  " .. Util.time(s.boosts.cash), Color3.fromRGB(60, 170, 80))
		end
		if s.boosts.train > 0 then
			chip("Power", "x2  " .. Util.time(s.boosts.train), Color3.fromRGB(60, 130, 220))
		end
		if (s.friends or 0) > 0 then
			chip("Friends", "+" .. (s.friends * 10) .. "% friends", Color3.fromRGB(200, 90, 200))
		end
		local goalUntil = (workspace:GetAttribute("GoalLuckUntil") :: number?) or 0
		local goalLeft = goalUntil - workspace:GetServerTimeNow()
		if goalLeft > 0 then
			chip("Luck", "x2 Luck  " .. Util.time(goalLeft), Color3.fromRGB(40, 170, 120))
		end
		if s.luck.x100 > 0 then
			chip("Star", "x100 Lucky Throw", Color3.fromRGB(200, 150, 40))
		elseif s.luck.x10 > 0 then
			chip("Star", "x10 Lucky Throw", Color3.fromRGB(70, 170, 70))
		end
	end)

	-- THROW button (bottom-right thumb zone)
	local tb = UI.button({ Text = "THROW!", Color = UI.Colors.orange, Size = UDim2.fromOffset(170, 170), Position = UDim2.new(1, -190, 1, -196), Visible = false, Parent = root }, function()
		ctx.Throw.press()
	end)
	tb:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	HUD.throwBtn = tb

	-- Touch layout: keep clear of Roblox's own thumbstick (bottom-left) and Jump button (bottom-right)
	HUD.touch = game:GetService("UserInputService").TouchEnabled
	if HUD.touch then
		stats.Position = UDim2.new(0, 14, 0, 58)
		-- a touch smaller so the income line clears the Index tile on small phones
		UI.new("UIScale", { Scale = 0.8, Parent = stats })
		tb.Position = UDim2.new(1, -190, 1, -380)
		HUD.animalsBtn.Position = UDim2.new(1, -110, 0, 58)
		HUD.giftsBtn.Position = UDim2.new(1, -110, 0, 178)
		HUD.indexBtn.Position = UDim2.new(0, 14, 0.5, -112)
		HUD.shopBtn.Position = UDim2.new(0, 14, 0.5, 8)
	end

	-- toasts
	HUD.toasts = UI.new("Frame", { Name = "Toasts", Size = UDim2.fromOffset(560, 300), Position = UDim2.new(0.5, -280, 0, 56), BackgroundTransparency = 1, Parent = root }, {
		UI.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }),
	})
	-- unlock cards: the first time something new becomes affordable, slide in a card with a button
	local Config = require(ReplicatedStorage.Shared.Config)
	local Remotes = ReplicatedStorage:WaitForChild("Remotes")
	local announced: { [string]: boolean } = {}
	local cardOpen = false
	local function unlockCard(title: string, desc: string, btnText: string, color: Color3, onClick: () -> ())
		cardOpen = true
		local f = UI.new("Frame", { Size = UDim2.fromOffset(440, 104), Position = UDim2.new(0.5, 0, 0, -140), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.Colors.panel, Parent = root }, { UI.corner(16), UI.stroke(4) })
		local head = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.new(1, 1, 1), Parent = f }, { UI.corner(16), UI.gradient(color:Lerp(Color3.new(1, 1, 1), 0.25), color) })
		UI.stripes(head)
		UI.label({ Text = title, Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 3), Parent = head, Stroke = 3 })
		UI.label({ Text = desc, Size = UDim2.new(1, -190, 0, 52), Position = UDim2.fromOffset(14, 44), TextXAlignment = Enum.TextXAlignment.Left, Parent = f, Stroke = 2.5 })
		local function hide()
			UI.tween(f, 0.3, { Position = UDim2.new(0.5, 0, 0, -140) }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Once(function()
				f:Destroy()
				cardOpen = false
			end)
		end
		UI.button({ Text = btnText, Color = UI.Colors.green, Size = UDim2.fromOffset(160, 52), Position = UDim2.new(1, -172, 0, 46), Parent = f }, function()
			onClick()
			hide()
		end)
		UI.shine(f, 2.5)
		UI.play("levelup", 1.1, 0.5)
		-- just under the hint pill, clear of the character's head
		UI.tween(f, 0.45, { Position = UDim2.new(0.5, 0, 0, 178) }, Enum.EasingStyle.Back)
		task.delay(6, function()
			if f.Parent then
				hide()
			end
		end)
	end
	ctx.State.StatsChanged.Event:Connect(function(s)
		local d = ctx.State.data
		if not d or cardOpen or (ctx.Throw and ctx.Throw.busy) or (ctx.Gym and ctx.Gym.active) then
			return
		end
		local nt = Config.Toys[d.toy + 1]
		if nt and not d.toys[d.toy + 1] and s.cash >= nt.price and not announced["toy" .. (d.toy + 1)] then
			announced["toy" .. (d.toy + 1)] = true
			local idx = d.toy + 1
			unlockCard("NEW TOY!", "You can buy the " .. nt.name .. "  ·  " .. Util.money(nt.price), "BUY", UI.Colors.blue, function()
				Remotes.ToyBuy:FireServer(idx)
			end)
			return
		end
		for _, g in Config.Gym do
			local tier = d.gym[g.id] or 0
			local cost = tier == 0 and g.unlock or g.upgrade[tier]
			local key = g.id .. tier
			if cost and tier < #Config.GymTiers and s.cash >= cost and not announced[key] then
				announced[key] = true
				local label = tier == 0 and (g.name .. " unlocked") or (g.name .. ": " .. Config.GymTiers[tier + 1])
				unlockCard("NEW EQUIPMENT!", label .. "  ·  " .. Util.money(cost), tier == 0 and "UNLOCK" or "UPGRADE", UI.Colors.red, function()
					Remotes.GymUpgrade:FireServer(g.id)
				end)
				return
			end
		end
		if d.pen < Config.Pen.maxSlots and s.cash >= Config.penSlotCost(d.pen) and not announced["pen" .. d.pen] then
			announced["pen" .. d.pen] = true
			unlockCard("BIGGER PEN!", "Room for " .. (d.pen + 1) .. " animals  ·  " .. Util.money(Config.penSlotCost(d.pen)), "UPGRADE", UI.Colors.green, function()
				Remotes.PenUpgrade:FireServer()
			end)
		end
	end)
	ReplicatedStorage:WaitForChild("Remotes").Notify.OnClientEvent:Connect(function(text, kind)
		HUD.toast(text, kind)
	end)
end

local KIND_COLOR = {
	info = Color3.fromRGB(70, 90, 140),
	good = Color3.fromRGB(60, 170, 80),
	error = Color3.fromRGB(210, 60, 70),
	offline = Color3.fromRGB(230, 160, 40),
	trail = Color3.fromRGB(170, 80, 240),
}
function HUD.toast(text: string, kind: string?)
	local f = UI.new("Frame", { Size = UDim2.fromOffset(540, 52), BackgroundColor3 = KIND_COLOR[kind or "info"] or KIND_COLOR.info, Parent = HUD.toasts }, { UI.corner(12), UI.stroke(3) })
	local KIND_ICON = { good = "Sparkle", offline = "Cash", trail = "Star", error = "Lock" }
	local img = KIND_ICON[kind or ""] and UI.iconImage(f, KIND_ICON[kind or ""], UDim2.fromOffset(40, 40), UDim2.fromOffset(8, 6))
	local x = img and 52 or 10
	UI.label({ Text = text, Size = UDim2.new(1, -x - 10, 1, -12), Position = UDim2.fromOffset(x, 6), Parent = f })
	UI.popIn(f)
	if kind == "good" or kind == "offline" then
		UI.play("cash", 1, 0.5)
	elseif kind == "trail" then
		UI.play("fanfare", 1, 0.6)
	elseif kind == "error" then
		-- a gentle "nope": low soft pop and a quick side-to-side shake (never a harsh buzzer)
		UI.play("pop", 0.62, 0.45)
		if not UI.calmMotion() then
			task.spawn(function()
				for _, r in { -3, 3, -2, 0 } do
					UI.tween(f, 0.05, { Rotation = r })
					task.wait(0.05)
				end
			end)
		end
	end
	task.delay(kind == "offline" and 6 or 3.2, function()
		UI.popOut(f, function()
			f:Destroy()
		end)
	end)
end

function HUD.setVisible(v: boolean)
	HUD.root.Visible = v
end

return HUD
