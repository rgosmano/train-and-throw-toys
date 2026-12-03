--!strict
-- Every modal panel. One open at a time; all pop in/out. Buttons only send requests; the server decides.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Panels = {}
local ctx: any
local UI: any
local gui: ScreenGui
local host: Frame -- panels live here: scaled with screen height like the HUD, so phones get the whole layout
local panels: { [string]: any } = {}
local current: string? = nil
local indexZone = 1

local function rarityOf(id: string)
	return Config.Rarities[Config.AnimalById[id].r]
end

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if not c:IsA("UIGridLayout") and not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end

local function scroller(parent: Instance, y: number, grid: Vector2?): ScrollingFrame
	local s = UI.new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -y),
		Position = UDim2.fromOffset(0, y),
		BackgroundTransparency = 1,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		BorderSizePixel = 0,
		Parent = parent,
	})
	if grid then
		UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(grid.X, grid.Y), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	else
		UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	end
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 10), Parent = s })
	return s
end

-- small 3D preview of an animal record inside a ViewportFrame
local function preview(parent: Instance, rec: any, size: UDim2, pos: UDim2, silhouette: boolean?)
	local vp = UI.new("ViewportFrame", { Size = size, Position = pos, BackgroundTransparency = 1, Ambient = silhouette and Color3.new(0, 0, 0) or Color3.fromRGB(200, 200, 200), LightColor = silhouette and Color3.new(0, 0, 0) or Color3.new(1, 1, 1), Parent = parent })
	local m = AnimalRig.build({ id = rec.id, s = 1, d = rec.d })
	if silhouette then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = Color3.fromRGB(20, 18, 26)
				p.Material = Enum.Material.SmoothPlastic
				if p:IsA("MeshPart") then
					p.TextureID = ""
				end
			end
		end
	end
	m.Parent = vp
	local ext = m:GetExtentsSize()
	local r = math.max(ext.X, ext.Y, ext.Z)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local center = Vector3.new(0, ext.Y / 2, 0)
	cam.CFrame = CFrame.lookAt(center + Vector3.new(-r * 1.5, r * 0.8, -r * 1.9), center)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

local function make(name: string, title: string, color: Color3, size: UDim2)
	local f, body, titleL = UI.panel(host, title, color, size, function()
		Panels.close()
	end)
	panels[name] = { frame = f, body = body, title = titleL }
	return panels[name]
end

-- ------------------------------------------------------------------ Animals
local function buildAnimals()
	local p = panels.Animals
	local d = ctx.State.data
	if not d then
		return
	end
	local eq = 0
	for _, r in d.animals do
		if r.eq then
			eq += 1
		end
	end
	p.title.Text = string.format("My Animals   %d/%d in pen   ·   %d/%d total", eq, d.pen, #d.animals, Config.MaxInventory)
	clear(p.top)
	UI.button({ Text = "EQUIP BEST", Color = UI.Colors.orange, Size = UDim2.new(0.46, 0, 0, 56), Parent = p.top }, function()
		Remotes.Animal:FireServer("equipBest")
	end)
	if d.pen < Config.Pen.maxSlots then
		UI.button({ Text = "+1 PEN SLOT  " .. Util.money(Config.penSlotCost(d.pen)), Color = UI.Colors.green, Size = UDim2.new(0.46, 0, 0, 56), Parent = p.top }, function()
			Remotes.PenUpgrade:FireServer()
		end)
	else
		UI.label({ Text = "Pen maxed (20)!", Size = UDim2.new(0.46, 0, 0, 44), Parent = p.top })
	end
	clear(p.list)
	local list = table.clone(d.animals)
	table.sort(list, function(a, b)
		if a.eq ~= b.eq then
			return a.eq
		end
		return Util.income(a) > Util.income(b)
	end)
	for i, r in list do
		local rar = rarityOf(r.id)
		local card = UI.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i, Parent = p.list }, { UI.corner(12), UI.stroke(r.eq and 5 or 3, r.eq and UI.Colors.yellow or UI.Ink) })
		UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rar.color:Lerp(Color3.new(1, 1, 1), 0.15), rar.color:Lerp(Color3.new(0, 0, 0), 0.45)), Parent = card })
		UI.new("Frame", { Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = rar.color, BorderSizePixel = 0, Parent = card }, { UI.corner(4) })
		if i <= 36 then
			preview(card, r, UDim2.fromOffset(80, 80), UDim2.fromOffset(4, 12))
		end
		UI.label({ Text = Util.richName(r), RichText = true, Size = UDim2.new(1, -92, 0, 34), Position = UDim2.fromOffset(88, 12), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		UI.label({ Text = rar.name, Size = UDim2.new(1, -92, 0, 20), Position = UDim2.fromOffset(88, 46), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		UI.label({ Text = Util.money(Util.income(r)) .. "/s", TextColor3 = Color3.fromRGB(120, 255, 120), Size = UDim2.new(1, -92, 0, 24), Position = UDim2.fromOffset(88, 68), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 50), Position = UDim2.new(0, 6, 1, -56), BackgroundTransparency = 1, Parent = card }, {
			UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }),
		})
		UI.button({ Text = r.eq and "UNEQUIP" or "EQUIP", Color = r.eq and UI.Colors.grey or UI.Colors.green, Size = UDim2.fromOffset(104, 48), Parent = row }, function()
			Remotes.Animal:FireServer(r.eq and "unequip" or "equip", r.u)
		end)
		local lockB = UI.button({ Text = "", Color = r.lk and UI.Colors.yellow or UI.Colors.grey, Size = UDim2.fromOffset(52, 48), Parent = row }, function()
			Remotes.Animal:FireServer("lock", r.u)
		end)
		if not UI.iconImage(lockB, r.lk and "Lock" or "Unlock", UDim2.fromOffset(36, 36), UDim2.fromOffset(8, 6)) then
			(lockB:FindFirstChild("Label") :: TextLabel).Text = r.lk and "ON" or "OFF"
		end
		UI.button({ Text = "SELL", Color = r.lk and UI.Colors.grey or UI.Colors.red, Size = UDim2.fromOffset(72, 48), Parent = row }, function()
			if r.lk then
				ctx.HUD.toast("Unlock it first to sell.", "error")
				return
			end
			Remotes.Animal:FireServer("sell", r.u)
		end)
	end
	-- empty state sits over the grid (inside it, the grid would squeeze it into one big card)
	local old = p.body:FindFirstChild("Empty")
	if old then
		old:Destroy()
	end
	if #list == 0 then
		UI.label({ Name = "Empty", Text = "No animals yet! Throw a toy from the yellow pad.", Size = UDim2.new(0.8, 0, 0, 36), Position = UDim2.new(0.1, 0, 0.3, 0), Parent = p.body, Stroke = 3 })
	end
end

-- ------------------------------------------------------------------ Toys
local function buildToys()
	local p = panels.Toys
	local d = ctx.State.data
	if not d then
		return
	end
	clear(p.list)
	for i, t in Config.Toys do
		local row = UI.new("Frame", { Size = UDim2.new(1, -8, 0, 82), BackgroundColor3 = UI.Colors.card, LayoutOrder = i, Parent = p.list }, { UI.corner(12), UI.stroke(3, d.toy == i and UI.Colors.yellow or UI.Ink) })
		local dot = UI.new("Frame", { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = t.color:Lerp(Color3.new(1, 1, 1), 0.55), Parent = row }, { UI.corner(31), UI.stroke(3) })
		local tpl = ReplicatedStorage:FindFirstChild("ToyMeshes") and ReplicatedStorage.ToyMeshes:FindFirstChild(t.id)
		if tpl then
			local vp = UI.new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), Parent = dot })
			local m = tpl:Clone()
			m.Parent = vp
			local cf, size = m:GetBoundingBox()
			local r = math.max(size.X, size.Y, size.Z)
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(r * 1.2, r * 0.9, -r * 1.6), cf.Position)
			cam.Parent = vp
			vp.CurrentCamera = cam
		end
		UI.label({ Text = "Tier " .. i .. "  " .. t.name, Size = UDim2.new(1, -330, 0, 36), Position = UDim2.fromOffset(84, 8), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		UI.label({ Text = string.format("Throw x%.1f  ·  Range %dm  ·  Luck x%.2g", t.mult, t.range, t.luck), TextColor3 = Color3.fromRGB(200, 200, 230), Size = UDim2.new(1, -330, 0, 26), Position = UDim2.fromOffset(84, 46), TextXAlignment = Enum.TextXAlignment.Left, Parent = row, Stroke = 2 })
		local text, color
		if d.toy == i then
			text, color = "EQUIPPED", UI.Colors.grey
		elseif d.toys[i] then
			text, color = "EQUIP", UI.Colors.blue
		elseif d.toys[i - 1] then
			text, color = Util.money(t.price), d.cash >= t.price and UI.Colors.green or UI.Colors.red
		else
			text, color = "LOCKED  " .. Util.money(t.price), UI.Colors.grey
		end
		UI.button({ Text = text, Color = color, Size = UDim2.fromOffset(200, 56), Position = UDim2.new(1, -214, 0, 13), Parent = row }, function()
			if d.toy ~= i then
				Remotes.ToyBuy:FireServer(i)
			end
		end)
	end
end

-- ------------------------------------------------------------------ Index
local function buildIndex()
	local p = panels.Index
	local d = ctx.State.data
	if not d then
		return
	end
	local total = 0
	for _ in d.index do
		total += 1
	end
	p.title.Text = "Animal Index"
	p.progress.set(total / (#Config.Animals - 3), "Unlocked: " .. total .. "/" .. (#Config.Animals - 3))
	clear(p.tabs)
	for zi, z in Config.Zones do
		-- fixed-width tabs in a sideways-scrolling row: stays readable and tappable however many areas exist
		local b = UI.button({ Text = zi .. ". " .. z.name:match("%S+$"), Color = zi == indexZone and z.trailColor or UI.Colors.grey, Size = UDim2.fromOffset(150, 46), LayoutOrder = zi, Parent = p.tabs }, function()
			indexZone = zi
			buildIndex()
		end)
		if zi == indexZone then
			-- keep the selected tab in view
			task.defer(function()
				local x = (zi - 1) * 156 - (p.tabs.AbsoluteSize.X / 2) + 75
				p.tabs.CanvasPosition = Vector2.new(math.max(0, x), 0)
			end)
		end
		local _ = b
	end
	clear(p.grid)
	local found = 0
	for i, a in Config.AnimalsByZone[indexZone] do
		local rar = Config.Rarities[a.r]
		local has = d.index[a.id] == true
		if has then
			found += 1
		end
		local slot = UI.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i, Parent = p.grid }, { UI.corner(12), UI.stroke(3) })
		UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rar.color:Lerp(Color3.new(1, 1, 1), 0.25), rar.color:Lerp(Color3.new(0, 0, 0), 0.35)), Parent = slot })
		preview(slot, { id = a.id, s = 1, d = 1 }, UDim2.new(1, -10, 1, -50), UDim2.fromOffset(5, 4), not has)
		UI.label({ Text = has and a.name or "???", Size = UDim2.new(1, -8, 0, 24), Position = UDim2.new(0, 4, 1, -48), Parent = slot })
		UI.label({ Text = rar.name, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0, 4, 1, -24), Parent = slot, Stroke = 2.5 })
	end
	clear(p.foot)
	local z = Config.Zones[indexZone]
	UI.label({ Text = string.format("%s  %d/10   Reward: %s", z.name, found, z.trail), Size = UDim2.new(1, -230, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = p.foot })
	local unlocked = d.trails[indexZone]
	UI.button({
		Text = not unlocked and "LOCKED" or (d.trail == indexZone and "EQUIPPED" or "EQUIP TRAIL"),
		Color = not unlocked and UI.Colors.grey or (d.trail == indexZone and UI.Colors.grey or z.trailColor),
		Size = UDim2.fromOffset(210, 50),
		Position = UDim2.new(1, -212, 0, 2),
		Parent = p.foot,
	}, function()
		if unlocked then
			Remotes.Trail:FireServer(d.trail == indexZone and 0 or indexZone)
		end
	end)
end

-- ------------------------------------------------------------------ Odds (always available, honest)
local function buildOdds()
	local p = panels.Odds
	local d = ctx.State.data
	clear(p.list)
	local toyLuck = d and Config.Toys[d.toy].luck or 1
	local function row(text: string, color: Color3?)
		UI.label({ Text = text, TextColor3 = color or UI.Colors.white, Size = UDim2.new(1, -10, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Parent = p.list, Stroke = 2 })
	end
	row(string.format("ANIMAL RARITY (your toy: luck x%.2g, more luck deeper in a zone)", toyLuck), UI.Colors.yellow)
	local ch = Util.tierChances(toyLuck)
	for r = 1, 5 do
		row(string.format("   %s   %.2f%%", Config.Rarities[r].name, ch[r] * 100), Config.Rarities[r].color)
	end
	row("SIZE (rolled on every catch)", UI.Colors.yellow)
	for i, s in Config.Sizes do
		row(string.format("   %s   %s%%   x%g money   (1 in %s)", s.name == "" and "Normal" or s.name, string.format("%.3g", s.chance * 100), s.mult, Util.fmt(math.floor(1 / s.chance + 0.5))), s.color)
	end
	row("MUTATION (rolled on every catch)", UI.Colors.yellow)
	for _, m in Config.Decals do
		row(string.format("   %s   %s%%   x%g money   (1 in %s)", m.name == "" and "None" or m.name, string.format("%.3g", m.chance * 100), m.mult, Util.fmt(math.floor(1 / m.chance + 0.5))), m.color)
	end
	local zod = workspace:GetAttribute("ZoneOfDay") :: number?
	if zod and Config.Zones[zod] then
		row(string.format("Zone of the Day: %s gives x%.1f luck today", Config.Zones[zod].name, Config.Daily.zoneLuck), UI.Colors.yellow)
	end
	row("Lucky Throw x10 / x100: next throw's rarity luck x10 / x100, and size + mutation", UI.Colors.yellow)
	row("   are rolled 10 / 100 times with the best kept.")
end

-- ------------------------------------------------------------------ Special (Robux) shop
local function buildSpecial()
	local p = panels.Special
	local d = ctx.State.data
	if not d then
		return
	end
	clear(p.list)
	local order = 0
	-- section headers as ribbons (a banner strip with folded tails), like a themed shop
	local function header(text: string)
		order += 1
		local row = UI.new("Frame", { Size = UDim2.new(1, -8, 0, 46), BackgroundTransparency = 1, LayoutOrder = order, Parent = p.list })
		for _, sx in { -1, 1 } do
			UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, sx * 168, 0.5, 5), Size = UDim2.fromOffset(40, 28), BackgroundColor3 = UI.Colors.orange:Lerp(Color3.new(0, 0, 0), 0.35), Parent = row }, { UI.corner(4), UI.stroke(2.5) })
		end
		local band = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 38), BackgroundColor3 = Color3.new(1, 1, 1), Parent = row }, { UI.corner(8), UI.stroke(3), UI.gradient(UI.Colors.yellow, UI.Colors.orange) })
		UI.label({ Text = string.upper(text), Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Parent = band, Stroke = 2.5 })
	end
	local RIBBON = { CashL = "BEST VALUE", Luck100 = "MOST LUCK PER R$", ExclusiveA = "THIS UPDATE", ExclusiveB = "THIS UPDATE", ExclusiveC = "THIS UPDATE", Cash2x = "FOREVER", Train2x = "FOREVER" }
	local function card(key: string, item: any, owned: boolean, color: Color3)
		order += 1
		local f = UI.new("Frame", { Size = UDim2.new(1, -8, 0, 86), BackgroundColor3 = UI.Colors.card, LayoutOrder = order, Parent = p.list }, { UI.corner(12), UI.stroke(3) })
		UI.new("Frame", { Size = UDim2.new(0, 10, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = color, Parent = f }, { UI.corner(5) })
		-- every card gets an art square on spinning rays: the animal itself, or the item's icon
		local bg = UI.new("Frame", { Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(24, 6), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = f }, { UI.corner(10), UI.stroke(2.5), UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3), color:Lerp(Color3.new(0, 0, 0), 0.3)) }) })
		local rays = UI.rays(bg, Color3.new(1, 1, 1), 8, 10)
		for _, r in rays:GetChildren() do
			if r:IsA("Frame") then
				r.BackgroundTransparency = 0.45 -- soft, behind the art
			end
		end
		if item.kind == "animal" then
			preview(bg, { id = item.animal, s = 1, d = 1 }, UDim2.fromScale(1, 1), UDim2.new()).ZIndex = 3
		else
			local iconKey = item.kind == "luck" and "Luck" or item.kind == "cash" and "Cash" or (item.boost == "train" or key == "Train2x") and "Power" or (key == "Cash2x" or item.boost == "cash") and "Cash" or "Boosts"
			UI.iconImage(bg, iconKey, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.1), { ZIndex = 2 })
		end
		local tx = 108
		UI.label({ Text = item.name, Size = UDim2.new(1, -240 - tx, 0, 36), Position = UDim2.fromOffset(tx, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
		UI.label({ Text = item.desc, TextColor3 = Color3.fromRGB(210, 210, 235), Size = UDim2.new(1, -240 - tx, 0, 28), Position = UDim2.fromOffset(tx, 46), TextXAlignment = Enum.TextXAlignment.Left, Parent = f, Stroke = 2 })
		if RIBBON[key] then
			local rib = UI.new("Frame", { Size = UDim2.fromOffset(170, 26), Position = UDim2.new(1, -196, 0, -10), Rotation = 4, BackgroundColor3 = color, ZIndex = 5, Parent = f }, { UI.corner(8), UI.stroke(2.5) })
			UI.label({ Text = RIBBON[key], Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), ZIndex = 6, Parent = rib, Stroke = 2 })
		end
		if item.kind == "animal" then
			UI.shine(f, 3)
		end
		UI.button({ Text = owned and "OWNED" or ("R$ " .. item.price), Color = owned and UI.Colors.grey or UI.Colors.green, Size = UDim2.fromOffset(200, 58), Position = UDim2.new(1, -214, 0, 14), Parent = f }, function()
			if not owned then
				Remotes.Buy:FireServer(key)
			end
		end)
	end
	header("This update's exclusive animals")
	for _, key in Config.ExclusiveRotation do
		local item = Config.Products[key]
		card(key, item, false, Config.Rarities[6].color)
	end
	if not d.noRandom then
		header("Luck for your next throw")
		card("Luck10", Config.Products.Luck10, false, UI.Colors.green)
		card("Luck100", Config.Products.Luck100, false, UI.Colors.yellow)
		order += 1
		UI.button({ Text = "SEE THE ODDS", Color = UI.Colors.blue, Size = UDim2.fromOffset(220, 48), LayoutOrder = order, Parent = p.list }, function()
			Panels.open("Odds")
		end)
	end
	header("Cash packs (amount grows with your income)")
	for _, key in Config.CashPacks do
		local item = table.clone(Config.Products[key])
		item.desc = "+" .. Util.money(Util.cashPackAmount(item, d.income or 0)) .. " right now  ·  " .. item.minutes .. " min of income"
		card(key, item, false, UI.Colors.green)
	end
	header("Boosts (real timers, time stacks)")
	card("Cash15", Config.Products.Cash15, false, UI.Colors.green)
	card("Train15", Config.Products.Train15, false, UI.Colors.blue)
	header("Forever passes")
	card("Cash2x", Config.Passes.Cash2x, d.passes.Cash2x == true, UI.Colors.green)
	card("Train2x", Config.Passes.Train2x, d.passes.Train2x == true, UI.Colors.blue)
end

-- ------------------------------------------------------------------ Gym station (unlock / upgrade / train)
local stationId = "BenchPress"
local function buildStation()
	local p = panels.Station
	local d = ctx.State.data
	if not d then
		return
	end
	local g = Config.GymById[stationId]
	local tier = d.gym[stationId] or 0
	p.title.Text = g.name
	clear(p.body)
	local tierName = tier > 0 and Config.GymTiers[tier] or "Locked"
	UI.label({ Text = "Equipment: " .. tierName, TextColor3 = tier > 0 and Config.GymTierColors[tier] or UI.Colors.grey, Size = UDim2.new(1, 0, 0, 40), Parent = p.body })
	UI.label({ Text = tier > 0 and ("+" .. Util.fmt(Util.gymPower(g.index, tier)) .. " Throw Power per rep (x2 on a PERFECT tap)") or "Unlock to start training here", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 44), Parent = p.body, Stroke = 2 })
	if tier >= 1 then
		UI.button({ Text = "TRAIN!", Color = UI.Colors.orange, Size = UDim2.fromOffset(220, 64), Position = UDim2.new(0.5, -230, 0, 96), Parent = p.body }, function()
			Panels.close()
			Remotes.GymStart:FireServer(stationId)
		end)
	end
	if tier < #Config.GymTiers then
		local cost = tier == 0 and g.unlock or g.upgrade[tier]
		local nextName = Config.GymTiers[tier + 1]
		UI.button({ Text = (tier == 0 and "UNLOCK " or "UPGRADE TO " .. nextName .. " ") .. Util.money(cost), Color = d.cash >= cost and UI.Colors.green or UI.Colors.red, Size = UDim2.fromOffset(tier >= 1 and 300 or 360, 64), Position = tier >= 1 and UDim2.new(0.5, 0, 0, 96) or UDim2.new(0.5, -180, 0, 96), Parent = p.body }, function()
			Remotes.GymUpgrade:FireServer(stationId)
		end)
	else
		UI.label({ Text = "MAXED!", TextColor3 = UI.Colors.yellow, Size = UDim2.fromOffset(240, 50), Position = UDim2.new(0.5, 10, 0, 104), Parent = p.body })
	end
end

-- ------------------------------------------------------------------ Settings
local settingsSent = 0
local function buildSettings()
	local p = panels.Settings
	clear(p.body)
	local st = UI.settings
	local function save()
		settingsSent += 1
		local n = settingsSent
		task.delay(0.6, function()
			if n == settingsSent then
				Remotes.Settings:FireServer({ sfx = st.sfx, music = st.music, calm = st.calm })
			end
		end)
		local music = game:GetService("SoundService"):FindFirstChild("Music")
		if music and music:IsA("SoundGroup") then
			music.Volume = st.music
		end
		buildSettings()
	end
	local function row(y: number, title: string, options: { any }, current: any, set: (any) -> ())
		local l = UI.label({ Text = title, Size = UDim2.fromOffset(200, 44), Position = UDim2.fromOffset(4, y), TextXAlignment = Enum.TextXAlignment.Left, Parent = p.body })
		UI.new("UITextSizeConstraint", { MaxTextSize = 28, Parent = l })
		for i, o in options do
			local on = math.abs((o.v :: any) == current and 0 or 1) == 0
			UI.button({ Text = o.t, Color = on and UI.Colors.green or UI.Colors.grey, Size = UDim2.fromOffset(86, 48), Position = UDim2.fromOffset(210 + (i - 1) * 94, y - 2), Parent = p.body }, function()
				set(o.v)
				save()
			end)
		end
	end
	local vol = { { t = "Off", v = 0 }, { t = "25%", v = 0.25 }, { t = "50%", v = 0.5 }, { t = "100%", v = 1 } }
	local function nearest(x: number): number
		local best = 0
		for _, o in vol do
			if math.abs(o.v - x) < math.abs(best - x) then
				best = o.v
			end
		end
		return best
	end
	row(4, "Sound effects", vol, nearest(st.sfx), function(v) st.sfx = v end)
	row(64, "Music", vol, nearest(st.music), function(v) st.music = v end)
	row(124, "Reduced motion", { { t = "Off", v = false }, { t = "On", v = true } }, st.calm, function(v) st.calm = v end)
	UI.label({ Text = "Reduced motion turns off screen shake and zoom kicks.", TextColor3 = Color3.fromRGB(190, 190, 210), Size = UDim2.new(1, -8, 0, 26), Position = UDim2.fromOffset(4, 184), Parent = p.body, Stroke = 2 })
end

-- ------------------------------------------------------------------ Gifts (playtime rewards, once per session)
local function giftText(g: any): string
	if g.kind == "cash" then
		local inc = ctx.State.stats and ctx.State.stats.income or 0
		return Util.money(math.max(inc * g.secs, g.floor or 100))
	elseif g.kind == "luck10" then
		return "x10 Lucky Throw"
	elseif g.kind == "train" then
		return "x2 Training " .. math.floor(g.secs / 60) .. "m"
	else
		return "x2 Money " .. math.floor(g.secs / 60) .. "m"
	end
end
local GIFT_ICON = { cash = "Cash", luck10 = "Luck", train = "Power", cashBoost = "Boosts" }

local function buildGifts()
	local p = panels.Gifts
	clear(p.list)
	p.cards = {}
	for i, g in Config.Gifts do
		local f = UI.new("Frame", { LayoutOrder = i, BackgroundColor3 = UI.Colors.card, Parent = p.list }, { UI.corner(14), UI.stroke(3) })
		UI.iconImage(f, GIFT_ICON[g.kind] or "Gift", UDim2.fromOffset(56, 56), UDim2.new(0.5, -28, 0, 6))
		UI.label({ Text = giftText(g), Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 64), Parent = f, Stroke = 2.5 })
		local btn = UI.button({ Text = "", Color = UI.Colors.grey, Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 1, -56), Parent = f }, function()
			Remotes.Gift:FireServer(i)
		end)
		p.cards[i] = { frame = f, btn = btn, min = g.min }
	end
	Panels.tickGifts()
end

function Panels.tickGifts()
	local p = panels.Gifts
	if not p or not p.cards then
		return
	end
	local start = Players.LocalPlayer:GetAttribute("SessionStart") :: number?
	local elapsed = start and (workspace:GetServerTimeNow() - start) or 0
	local done = {}
	for id in string.gmatch(tostring(Players.LocalPlayer:GetAttribute("GiftsClaimed") or ""), "%d+") do
		done[tonumber(id) :: number] = true
	end
	for i, c in p.cards do
		local label = c.btn:FindFirstChild("Label") :: TextLabel
		if done[i] then
			label.Text = "CLAIMED"
			UI.setButtonColor(c.btn, UI.Colors.grey)
		elseif elapsed >= c.min * 60 then
			if label.Text ~= "CLAIM!" then
				UI.pop(c.btn, 1.25)
			end
			label.Text = "CLAIM!"
			UI.setButtonColor(c.btn, UI.Colors.green)
		else
			label.Text = Util.time(c.min * 60 - elapsed)
			UI.setButtonColor(c.btn, UI.Colors.grey)
		end
	end
end

-- ------------------------------------------------------------------ public

-- ------------------------------------------------------------------ Admin (only shown to admins; the server re-checks every command)
local admin = { target = "me" :: any, zone = 1, animal = 1, size = 1, decal = 1, perfect = false }
local function buildAdmin()
	local p = panels.Admin
	clear(p.body)
	local list = UI.new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, Parent = p.body }, {
		UI.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }),
	})
	local order = 0
	local function send(cmd: string, args: { [string]: any })
		args.target = admin.target
		Remotes.Admin:FireServer(cmd, args)
		UI.play("pop", 1.1, 0.5)
	end
	local function section(title: string)
		order += 1
		local l = UI.label({ Text = title, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -12, 0, 32), LayoutOrder = order, Parent = list, Stroke = 3 })
		UI.new("UITextSizeConstraint", { MaxTextSize = 26, Parent = l })
	end
	local function row(): Frame
		order += 1
		return UI.new("Frame", { Size = UDim2.new(1, -12, 0, 52), BackgroundTransparency = 1, LayoutOrder = order, Parent = list }, {
			UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
	end
	-- items in a row keep the order they're added (equal LayoutOrders made the layout reshuffle them)
	local slot = 0
	local function btn(parent: Instance, text: string, color: Color3, w: number, fn: () -> ())
		slot += 1
		UI.button({ Text = text, Color = color, Size = UDim2.fromOffset(w, 48), LayoutOrder = slot, Parent = parent }, fn)
	end
	local function value(parent: Instance, text: string, w: number)
		slot += 1
		local l = UI.label({ Text = text, Size = UDim2.fromOffset(w, 48), LayoutOrder = slot, Parent = parent, Stroke = 2.5 })
		UI.new("UITextSizeConstraint", { MaxTextSize = 24, Parent = l })
	end

	-- who it's for
	section("Give to")
	local r = row()
	btn(r, "Me", admin.target == "me" and UI.Colors.green or UI.Colors.grey, 90, function()
		admin.target = "me"
		buildAdmin()
	end)
	btn(r, "Everyone", admin.target == "all" and UI.Colors.green or UI.Colors.grey, 140, function()
		admin.target = "all"
		buildAdmin()
	end)
	for _, pl in Players:GetPlayers() do
		if pl ~= Players.LocalPlayer then
			btn(r, pl.DisplayName, admin.target == pl.UserId and UI.Colors.green or UI.Colors.grey, 150, function()
				admin.target = pl.UserId
				buildAdmin()
			end)
		end
	end

	section("Money")
	r = row()
	for _, n in { 1e3, 1e6, 1e9, 1e12, 1e15, 1e18 } do
		btn(r, "+" .. Util.money(n), UI.Colors.green, 104, function()
			send("cash", { amount = n })
		end)
	end
	section("Power")
	r = row()
	for _, n in { 100, 1e4, 1e6, 1e9, 1e12 } do
		btn(r, "+" .. Util.fmt(n), UI.Colors.blue, 104, function()
			send("power", { amount = n })
		end)
	end
	section("Toys, luck and boosts")
	r = row()
	btn(r, "All toys", UI.Colors.orange, 130, function()
		send("toys", {})
	end)
	btn(r, "+5 x10 luck", UI.Colors.yellow, 150, function()
		send("luck", { kind = "x10", count = 5 })
	end)
	btn(r, "+5 x100 luck", UI.Colors.yellow, 160, function()
		send("luck", { kind = "x100", count = 5 })
	end)
	r = row()
	btn(r, "x2 money 30m", UI.Colors.green, 180, function()
		send("boost", { kind = "cash", minutes = 30 })
	end)
	btn(r, "x2 training 30m", UI.Colors.blue, 200, function()
		send("boost", { kind = "train", minutes = 30 })
	end)

	section("Furthest area (unlocks exclusive scaling, never lowers)")
	r = row()
	btn(r, "<", UI.Colors.grey, 56, function()
		admin.zone = (admin.zone - 2) % #Config.Zones + 1
		buildAdmin()
	end)
	value(r, admin.zone .. ". " .. Config.Zones[admin.zone].name, 260)
	btn(r, ">", UI.Colors.grey, 56, function()
		admin.zone = admin.zone % #Config.Zones + 1
		buildAdmin()
	end)
	btn(r, "Set", UI.Colors.purple, 90, function()
		send("zone", { zone = admin.zone })
	end)

	-- pick an animal: the area above chooses the list, then animal / size / mutation
	section("Give an animal (from the area above)")
	local pool = Config.AnimalsByZone[admin.zone] or {}
	admin.animal = math.clamp(admin.animal, 1, math.max(1, #pool))
	local a = pool[admin.animal]
	r = row()
	btn(r, "<", UI.Colors.grey, 56, function()
		admin.animal = (admin.animal - 2) % math.max(1, #pool) + 1
		buildAdmin()
	end)
	value(r, a and (a.name .. " (" .. Config.Rarities[a.r].name .. ")") or "-", 300)
	btn(r, ">", UI.Colors.grey, 56, function()
		admin.animal = admin.animal % math.max(1, #pool) + 1
		buildAdmin()
	end)
	r = row()
	btn(r, "<", UI.Colors.grey, 56, function()
		admin.size = (admin.size - 2) % #Config.Sizes + 1
		buildAdmin()
	end)
	value(r, "Size: " .. (Config.Sizes[admin.size].name ~= "" and Config.Sizes[admin.size].name or "Normal"), 200)
	btn(r, ">", UI.Colors.grey, 56, function()
		admin.size = admin.size % #Config.Sizes + 1
		buildAdmin()
	end)
	btn(r, "<", UI.Colors.grey, 56, function()
		admin.decal = (admin.decal - 2) % #Config.Decals + 1
		buildAdmin()
	end)
	value(r, "Mutation: " .. (Config.Decals[admin.decal].name ~= "" and Config.Decals[admin.decal].name or "None"), 230)
	btn(r, ">", UI.Colors.grey, 56, function()
		admin.decal = admin.decal % #Config.Decals + 1
		buildAdmin()
	end)
	r = row()
	btn(r, "GIVE ANIMAL", UI.Colors.purple, 220, function()
		if a then
			send("animal", { id = a.id, size = admin.size, decal = admin.decal })
		end
	end)

	section("Server")
	r = row()
	btn(r, "Server luck 5 min", UI.Colors.yellow, 220, function()
		send("serverLuck", { minutes = 5 })
	end)
	btn(r, "15 min", UI.Colors.yellow, 110, function()
		send("serverLuck", { minutes = 15 })
	end)
	btn(r, admin.perfect and "PERFECT throws: ON" or "PERFECT throws: OFF", admin.perfect and UI.Colors.green or UI.Colors.grey, 260, function()
		admin.perfect = not admin.perfect
		send("perfect", { on = admin.perfect })
		buildAdmin()
	end)
end

local builders = { Admin = buildAdmin, Animals = buildAnimals, Toys = buildToys, Index = buildIndex, Odds = buildOdds, Special = buildSpecial, Station = buildStation, Settings = buildSettings, Gifts = buildGifts }

function Panels.open(name: string, arg: any?)
	if name == "Station" and arg then
		stationId = arg
	end
	if name == "Special" and current ~= "Special" then
		UI.slashWipe(gui) -- the shop opens with a brush-slash
	end
	if current and current ~= name then
		panels[current].frame.Visible = false
	end
	current = name
	builders[name]()
	UI.popIn(panels[name].frame)
	local target = panels[name].list or panels[name].grid
	if target then
		UI.staggerIn(target)
	end
	local bd = gui:FindFirstChild("Backdrop") :: GuiObject
	bd.Visible = true
	UI.tween(bd, 0.25, { BackgroundTransparency = 0.5 })
end

function Panels.close()
	if current then
		local p = panels[current]
		current = nil
		UI.popOut(p.frame)
		local bd = gui:FindFirstChild("Backdrop") :: GuiObject
		UI.tween(bd, 0.18, { BackgroundTransparency = 1 }).Completed:Once(function()
			if not current then
				bd.Visible = false
			end
		end)
	end
end

function Panels.toggle(name: string)
	if current == name then
		Panels.close()
	else
		Panels.open(name)
	end
end

function Panels.isOpen(): boolean
	return current ~= nil
end

-- Yes/No dialog.
function Panels.confirm(text: string, yes: string, onYes: () -> ())
	local f = UI.new("Frame", { Size = UDim2.fromOffset(460, 210), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = UI.Colors.panel, ZIndex = 20, Parent = host }, { UI.corner(18), UI.stroke(4) })
	UI.label({ Text = text, Size = UDim2.new(1, -30, 0, 90), Position = UDim2.fromOffset(15, 16), Parent = f })
	UI.button({ Text = yes, Color = UI.Colors.green, Size = UDim2.fromOffset(190, 60), Position = UDim2.new(0.5, -200, 1, -78), Parent = f }, function()
		f:Destroy()
		onYes()
	end)
	UI.button({ Text = "Cancel", Color = UI.Colors.grey, Size = UDim2.fromOffset(190, 60), Position = UDim2.new(0.5, 10, 1, -78), Parent = f }, function()
		f:Destroy()
	end)
	UI.popIn(f)
end

-- Animated offer card (slides in from the right). Dismissible, no countdown, never over the throw button.
function Panels.offer(key: string)
	local item = Config.Products[key] or Config.Passes[key]
	if not item then
		return
	end
	if item.kind == "cash" then
		-- say exactly how much it gives at the player's income right now
		local d = ctx.State.data
		item = table.clone(item)
		item.name = "Need cash?"
		item.desc = Config.Products[key].name .. ": +" .. Util.money(Util.cashPackAmount(item, d and d.income or 0)) .. " instantly."
	end
	local f = UI.new("Frame", { Size = UDim2.fromOffset(340, 210), Position = UDim2.new(1, 40, 0.32, 0), BackgroundColor3 = UI.Colors.panel, Parent = host, ClipsDescendants = true }, { UI.corner(18), UI.stroke(4) })
	local header = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = Color3.new(1, 1, 1), Parent = f }, { UI.corner(18), UI.gradient(UI.Colors.orange:Lerp(Color3.new(1, 1, 1), 0.2), UI.Colors.pink) })
	local icon = UI.iconImage(header, item.kind == "luck" and "Luck" or item.kind == "animal" and "Sparkle" or item.kind == "cash" and "Cash" or "Boosts", UDim2.fromOffset(46, 46), UDim2.fromOffset(8, 2))
	UI.label({ Text = item.name, Size = UDim2.new(1, -70, 0, 38), Position = UDim2.fromOffset(60, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	UI.label({ Text = item.desc, TextColor3 = Color3.fromRGB(220, 220, 240), Size = UDim2.new(1, -24, 0, 56), Position = UDim2.fromOffset(12, 58), Parent = f, Stroke = 2 })
	local function dismiss()
		UI.tween(f, 0.3, { Position = UDim2.new(1, 40, 0.32, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Once(function()
			f:Destroy()
		end)
	end
	UI.button({ Text = "R$ " .. item.price, Color = UI.Colors.green, Size = UDim2.fromOffset(150, 56), Position = UDim2.new(0, 12, 1, -68), Parent = f }, function()
		Remotes.Buy:FireServer(key)
		dismiss()
	end)
	UI.button({ Text = "Not now", Color = UI.Colors.grey, Size = UDim2.fromOffset(150, 56), Position = UDim2.new(1, -162, 1, -68), Parent = f }, dismiss)
	UI.shine(f, 3) -- real glint + sparkle (not a white bar)
	UI.play("pop", 0.9, 0.6)
	UI.tween(f, 0.5, { Position = UDim2.new(1, -360, 0.32, 0) }, Enum.EasingStyle.Back)
	task.delay(0.45, function()
		for i = 1, 3 do
			UI.tween(icon, 0.12, { Rotation = (i % 2 == 0) and 12 or -12 })
			task.wait(0.12)
		end
		UI.tween(icon, 0.12, { Rotation = 0 })
	end)
	task.delay(12, function()
		if f.Parent then
			dismiss()
		end
	end)
end

-- Opening the Roblox menu (Esc / the Roblox button) after 3+ minutes: a free x10 Lucky Throw to claim, once per
-- session. Plain thanks, no guilt copy; the server checks the time and that it wasn't claimed yet.
function Panels.stayOffer()
	local lp = Players.LocalPlayer
	local start = lp:GetAttribute("SessionStart") :: number?
	if lp:GetAttribute("StayClaimed") or Panels.stayShown or not start or workspace:GetServerTimeNow() - start < Config.StayReward.minSeconds then
		return
	end
	Panels.stayShown = true
	local f = UI.new("Frame", { Size = UDim2.fromOffset(420, 230), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = UI.Colors.panel, ZIndex = 20, Parent = host }, { UI.corner(18), UI.stroke(4) })
	local head = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 20, Parent = f }, { UI.corner(18), UI.gradient(UI.Colors.green:Lerp(Color3.new(1, 1, 1), 0.2), UI.Colors.green:Lerp(Color3.new(0, 0, 0), 0.2)) })
	UI.iconImage(head, "Luck", UDim2.fromOffset(46, 46), UDim2.fromOffset(10, 4))
	UI.label({ Text = "Thanks for playing!", Size = UDim2.new(1, -80, 0, 40), Position = UDim2.fromOffset(64, 7), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21, Parent = head })
	UI.label({ Text = "Here's a free x10 Lucky Throw for your next throw.", TextColor3 = Color3.fromRGB(225, 225, 240), Size = UDim2.new(1, -30, 0, 64), Position = UDim2.fromOffset(15, 66), ZIndex = 21, Parent = f, Stroke = 2 })
	local function close()
		UI.popOut(f, function()
			f:Destroy()
		end)
	end
	UI.button({ Text = "CLAIM", Color = UI.Colors.green, Size = UDim2.fromOffset(180, 58), Position = UDim2.new(0, 18, 1, -74), ZIndex = 21, Parent = f }, function()
		Remotes.Stay:FireServer()
		close()
	end)
	UI.button({ Text = "Close", Color = UI.Colors.grey, Size = UDim2.fromOffset(160, 58), Position = UDim2.new(1, -178, 1, -74), ZIndex = 21, Parent = f }, close)
	UI.shine(f, 2.5)
	UI.popIn(f)
	UI.play("sparkle", 1.1, 0.6)
end

-- Purchase splash (server confirms a grant): big title, the item's icon on spinning rays, falling sparkle petals,
-- tap to continue. Cash packs also send coins flying into the cash counter.
function Panels.purchased(key: string, amount: number?)
	local item = Config.Products[key] or Config.Passes[key]
	if not item then
		return
	end
	local layer = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 40, Parent = host })
	UI.tween(layer, 0.25, { BackgroundTransparency = 0.45 })
	local badge = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(240, 240), BackgroundTransparency = 1, ZIndex = 41, Parent = layer })
	UI.rays(badge, UI.Colors.yellow, 12, 20)
	local disc = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 42, Parent = badge }, { UI.corner(999), UI.stroke(5), UI.gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 210, 255)) })
	local key2 = item.kind == "luck" and "Luck" or item.kind == "cash" and "Cash" or item.kind == "animal" and "Sparkle" or (item.boost == "train" or key == "Train2x") and "Power" or "Cash"
	if item.kind == "animal" then
		preview(disc, { id = item.animal, s = 1, d = 1 }, UDim2.fromScale(1, 1), UDim2.new()).ZIndex = 43
	else
		UI.iconImage(disc, key2, UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.15), { ZIndex = 43 })
	end
	local title = item.kind == "cash" and ("+" .. Util.money(amount or 0) .. "!") or (string.upper(item.name) .. (Config.Passes[key] and " UNLOCKED!" or "!"))
	local t = UI.label({ Text = title, TextColor3 = UI.Colors.yellow, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(620, 64), Position = UDim2.new(0.5, 0, 0.47, -190), ZIndex = 44, Parent = layer, Stroke = 5 })
	UI.label({ Text = "TAP TO CONTINUE", TextColor3 = Color3.fromRGB(230, 230, 240), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(360, 30), Position = UDim2.new(0.5, 0, 0.47, 140), ZIndex = 44, Parent = layer, Stroke = 2.5 })
	UI.popIn(badge)
	UI.popIn(t)
	UI.play("fanfare", 1, 0.6)
	-- falling sparkle petals
	local alive = true
	task.spawn(function()
		while alive do
			local pt = UI.new("ImageLabel", { Image = "rbxasset://textures/particles/sparkles_main.dds", BackgroundTransparency = 1, Size = UDim2.fromOffset(18, 18), Position = UDim2.new(math.random(), 0, 0, -20), ImageColor3 = Color3.fromRGB(255, 190, 220), ZIndex = 45, Parent = layer })
			UI.tween(pt, 2.2, { Position = UDim2.new(pt.Position.X.Scale + (math.random() - 0.5) * 0.15, 0, 1, 20), Rotation = math.random(-200, 200) }, Enum.EasingStyle.Linear)
			task.delay(2.3, function()
				pt:Destroy()
			end)
			task.wait(0.12)
		end
	end)
	-- coins fly into the cash counter
	local cashL = ctx.HUD.cashLabel :: TextLabel?
	if item.kind == "cash" and cashL and Config.UIIcons.Cash ~= "" then
		local from = badge.AbsolutePosition + badge.AbsoluteSize / 2
		local to = cashL.AbsolutePosition + Vector2.new(20, cashL.AbsoluteSize.Y / 2)
		for i = 1, 10 do
			task.delay(0.3 + i * 0.05, function()
				local c = UI.new("ImageLabel", { Image = Config.UIIcons.Cash, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(from.X + math.random(-40, 40), from.Y + math.random(-40, 40)), ZIndex = 50, Parent = Panels.gui })
				UI.tween(c, 0.55, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(0.56, function()
					c:Destroy()
					UI.pop(cashL, 1.2)
					UI.play("cash", 1 + i * 0.03, 0.25)
				end)
			end)
		end
	end
	local tap = UI.new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 46, Parent = layer })
	local function close()
		alive = false
		UI.tween(layer, 0.2, { BackgroundTransparency = 1 })
		UI.popOut(badge, function()
			layer:Destroy()
		end)
	end
	task.delay(0.6, function()
		tap.Activated:Connect(close)
	end)
	task.delay(6, function()
		if layer.Parent then
			close()
		end
	end)
end

function Panels.init(c)
	ctx = c
	UI = c.UI
	gui = UI.new("ScreenGui", { Name = "Panels", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	Panels.gui = gui
	-- dimmed backdrop behind open panels; tapping it closes the panel
	local bd = UI.new("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 80), Position = UDim2.fromOffset(0, -80), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 0, Parent = gui })
	bd.Activated:Connect(function()
		Panels.close()
	end)
	host = UI.responsiveRoot(gui, "Root", 0.75) -- 0.75 floor keeps buttons near 44 px on small phones
	local a = make("Animals", "My Animals", UI.Colors.purple, UDim2.new(0.8, 0, 0.8, 0))
	a.top = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 58), Position = UDim2.new(0, 0, 1, -58), BackgroundTransparency = 1, Parent = a.body }, { UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12) }) })
	a.list = scroller(a.body, 0, Vector2.new(270, 160))
	a.list.Size = UDim2.new(1, 0, 1, -66)
	local t = make("Toys", "Toy Shop", UI.Colors.blue, UDim2.new(0.7, 0, 0.8, 0))
	t.list = scroller(t.body, 0)
	local i = make("Index", "Animal Index", UI.Colors.purple, UDim2.new(0.8, 0, 0.82, 0))
	i.tabs = UI.new("ScrollingFrame", { Size = UDim2.new(1, -128, 0, 54), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ScrollBarThickness = 5, ElasticBehavior = Enum.ElasticBehavior.Always, Parent = i.body }, { UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }) })
	UI.button({ Text = "ODDS", Color = UI.Colors.yellow, Size = UDim2.fromOffset(118, 46), Position = UDim2.new(1, -120, 0, 0), Parent = i.body }, function()
		Panels.open("Odds")
	end)
	i.progress = UI.progressBar(i.body, UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 56), UI.Colors.purple)
	i.grid = scroller(i.body, 84, Vector2.new(150, 150))
	i.grid.Size = UDim2.new(1, 0, 1, -142)
	-- 5 square cards per row at any screen size (fixed 150 px cells left a phone with half a row)
	local gl = i.grid:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
	local function fitCells()
		-- AbsoluteSize is after any ancestor UIScale; CellSize is before it
		local k = 1
		local a: Instance? = i.grid
		while a do
			local sc = a:FindFirstChildOfClass("UIScale")
			if sc then
				k *= sc.Scale
			end
			a = a.Parent
		end
		local w = i.grid.AbsoluteSize.X / k - 24
		local cell = math.max(60, math.floor((w - 4 * 8) / 5))
		gl.CellSize = UDim2.fromOffset(cell, cell)
	end
	gl.CellPadding = UDim2.fromOffset(8, 8)
	i.grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCells)
	fitCells()
	i.foot = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 54), Position = UDim2.new(0, 0, 1, -54), BackgroundTransparency = 1, Parent = i.body })
	local o = make("Odds", "Odds", UI.Colors.yellow, UDim2.new(0.6, 0, 0.8, 0))
	o.list = scroller(o.body, 0)
	local s = make("Special", "Special Shop", UI.Colors.orange, UDim2.new(0.7, 0, 0.82, 0))
	s.list = scroller(s.body, 0)
	make("Station", "Gym", UI.Colors.red, UDim2.fromOffset(620, 260))
	make("Settings", "Settings", UI.Colors.blue, UDim2.fromOffset(620, 300))
	make("Admin", "Admin Panel", UI.Colors.red, UDim2.new(0.74, 0, 0.86, 0))
	local gp = make("Gifts", "Playtime Gifts", UI.Colors.green, UDim2.new(0.62, 0, 0.78, 0))
	UI.label({ Text = "Stay and play to unlock gifts. They reset when you rejoin.", TextColor3 = Color3.fromRGB(200, 200, 220), Size = UDim2.new(1, -8, 0, 28), Position = UDim2.fromOffset(4, 0), Parent = gp.body, Stroke = 2 })
	gp.list = scroller(gp.body, 34, Vector2.new(150, 170))
	task.spawn(function()
		while true do
			task.wait(1)
			if current == "Gifts" then
				Panels.tickGifts()
			end
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("GiftsClaimed"):Connect(function()
		if current == "Gifts" then
			Panels.tickGifts()
		end
	end)
	-- apply saved settings once they arrive
	local applied = false
	ctx.State.Changed.Event:Connect(function(snap)
		if not applied and snap.settings then
			applied = true
			UI.settings.sfx, UI.settings.music, UI.settings.calm = snap.settings.sfx, snap.settings.music, snap.settings.calm
		end
	end)

	ctx.State.Changed.Event:Connect(function()
		if current and builders[current] then
			builders[current]()
		end
	end)
	-- Studio-only: workspace:SetAttribute("DebugUI", "Animals") opens a panel for screenshots
	if game:GetService("RunService"):IsStudio() then
		workspace:GetAttributeChangedSignal("DebugUI"):Connect(function()
			local v = tostring(workspace:GetAttribute("DebugUI") or "")
			local name, arg = v:match("^(%a+)%s*(%S*)")
			if name == "Offer" then
				Panels.offer(arg)
			elseif name and builders[name] then
				Panels.open(name, arg ~= "" and arg or nil)
			else
				Panels.close()
			end
		end)
	end
	Remotes.Popup.OnClientEvent:Connect(function(key)
		if not current then
			Panels.offer(key)
		end
	end)
	game:GetService("GuiService").MenuOpened:Connect(Panels.stayOffer)
	Remotes.Purchased.OnClientEvent:Connect(function(key, amount)
		if typeof(key) == "string" then
			Panels.purchased(key, typeof(amount) == "number" and amount or nil)
		end
	end)
end

return Panels
