--!strict
-- AnimalService: the animal box (inventory), pen (equipped animals that earn), selling, locking,
-- the Index and zone contrails. Pen models are built on the server so everyone sees them;
-- clients animate anything tagged "PenAnimal".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)

local AnimalService = {}
local S: any

local function find(d: any, uid: any): (any?, number?)
	if typeof(uid) ~= "string" or #uid > 24 then
		return nil, nil
	end
	for i, r in d.animals do
		if r.u == uid then
			return r, i
		end
	end
	return nil, nil
end

local function equippedCount(d: any): number
	local n = 0
	for _, r in d.animals do
		if r.eq then
			n += 1
		end
	end
	return n
end

local function checkZoneComplete(p: Player, d: any, zone: number)
	if zone < 1 or d.trails[zone] then
		return
	end
	for _, a in Config.AnimalsByZone[zone] do
		if not d.index[a.id] then
			return
		end
	end
	d.trails[zone] = true
	if d.trail == 0 then
		d.trail = zone
	end
	S.Player.notify(p, Config.Zones[zone].name .. " complete! " .. Config.Zones[zone].trail .. " unlocked!", "trail")
end

-- Called by ThrowService / ShopService. Auto-equips into a free pen slot.
function AnimalService.add(p: Player, rec: any)
	local d = S.Player.data(p)
	if not d then
		return
	end
	if equippedCount(d) < d.pen then
		rec.eq = true
	end
	table.insert(d.animals, rec)
	local a = Config.AnimalById[rec.id]
	if not d.index[rec.id] then
		d.index[rec.id] = true
		checkZoneComplete(p, d, a.z)
	end
	AnimalService.refreshPen(p)
end

-- ------------------------------------------------------------------ pen models
local function penSlot(floor: BasePart, i: number): CFrame
	local cols, rows = 5, 4
	local col = (i - 1) % cols
	local row = (i - 1) // cols
	local sx, sz = floor.Size.X / cols, floor.Size.Z / rows
	local x = -floor.Size.X / 2 + sx * (col + 0.5)
	local z = -floor.Size.Z / 2 + sz * (row + 0.5)
	return floor.CFrame * CFrame.new(x, floor.Size.Y / 2, z)
end

local function label(model: Model, rec: any)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag"
	bb.Size = UDim2.fromScale(5, 1.4)
	bb.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y + 1.2, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(120, 255, 120)
	t.Text = Util.money(Util.income(rec)) .. "/s"
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = t
	t.Parent = bb
	bb.Parent = model.PrimaryPart
end

function AnimalService.clearPen(plot: Model)
	local f = plot:FindFirstChild("Animals")
	if f then
		f:ClearAllChildren()
	end
end

function AnimalService.refreshPen(p: Player)
	local st = S.Player.st(p)
	local d = S.Player.data(p)
	if not st or not st.plot or not d then
		return
	end
	local plot = st.plot :: Model
	local floor = plot:FindFirstChild("PenFloor") :: BasePart?
	if not floor then
		return
	end
	local folder = plot:FindFirstChild("Animals")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Animals"
		folder.Parent = plot
	end
	local want = {}
	for _, r in d.animals do
		if r.eq then
			want[r.u] = r
		end
	end
	local used = {}
	for _, m in (folder :: Folder):GetChildren() do
		if not want[m.Name] then
			m:Destroy()
		else
			used[m:GetAttribute("Slot") :: number] = true
		end
	end
	for uid, r in want do
		if not (folder :: Folder):FindFirstChild(uid) then
			local slot = 1
			while used[slot] do
				slot += 1
			end
			used[slot] = true
			local m = AnimalRig.build(r, { maxLen = Config.PenMaxAnimalLength })
			m.Name = uid
			m:SetAttribute("Slot", slot)
			local home = penSlot(floor, slot) * CFrame.Angles(0, math.pi, 0)
			m:SetAttribute("Home", home.Position)
			m:PivotTo(home)
			label(m, r)
			m.Parent = folder
			CollectionService:AddTag(m, "PenAnimal")
		end
	end
	S.Player.updateSign(p)
end

-- ------------------------------------------------------------------ actions
local function equipBest(d: any)
	local list = table.clone(d.animals)
	table.sort(list, function(a, b)
		return Util.income(a) > Util.income(b)
	end)
	for _, r in d.animals do
		r.eq = false
	end
	for i = 1, math.min(d.pen, #list) do
		list[i].eq = true
	end
end

local function action(p: Player, what: any, uid: any)
	local PS = S.Player
	local d = PS.data(p)
	if not d or typeof(what) ~= "string" or PS.limited(p, "Animal", 0.08) then
		return
	end
	if what == "equipBest" then
		equipBest(d)
	elseif what == "equip" then
		local r = find(d, uid)
		if not r or r.eq then
			return
		end
		if equippedCount(d) >= d.pen then
			return PS.notify(p, "Your pen is full! Upgrade it or unequip an animal.", "error")
		end
		r.eq = true
	elseif what == "unequip" then
		local r = find(d, uid)
		if not r then
			return
		end
		r.eq = false
	elseif what == "lock" then
		local r = find(d, uid)
		if not r then
			return
		end
		r.lk = not r.lk
	elseif what == "sell" then
		local r, i = find(d, uid)
		if not r or not i then
			return
		end
		if r.lk then
			return PS.notify(p, "That animal is locked. Unlock it to sell.", "error")
		end
		table.remove(d.animals, i)
		PS.addCash(p, Util.income(r) * Config.SellSeconds)
	else
		return
	end
	AnimalService.refreshPen(p)
	PS.pushState(p)
	PS.pushStats(p)
end

local function sellShack(p: Player)
	local PS = S.Player
	local d = PS.data(p)
	if not d or PS.limited(p, "SellShack", 1) then
		return
	end
	local shack = workspace:FindFirstChild("SellShack")
	local counter = shack and shack:FindFirstChild("Counter") :: BasePart?
	local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not counter or not hrp or (hrp.Position - counter.Position).Magnitude > 25 then
		return
	end
	local keep, total, n = {}, 0, 0
	for _, r in d.animals do
		if r.lk or r.eq then
			table.insert(keep, r)
		else
			total += Util.income(r) * Config.SellSeconds
			n += 1
		end
	end
	if n == 0 then
		return PS.notify(p, "Nothing to sell! Locked and penned animals are kept.", "info")
	end
	d.animals = keep
	PS.addCash(p, total)
	S.Analytics.source(p, total, d.cash, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "SellShack")
	PS.notify(p, "Sold " .. n .. " animal" .. (n == 1 and "" or "s") .. " for " .. Util.money(total) .. "!", "good")
	PS.pushState(p)
end

local function setTrail(p: Player, zone: any)
	local PS = S.Player
	local d = PS.data(p)
	if not d or typeof(zone) ~= "number" or PS.limited(p, "Trail", 0.3) then
		return
	end
	zone = math.floor(zone)
	if zone == 0 or (zone >= 1 and zone <= #Config.Zones and d.trails[zone]) then
		d.trail = zone
		PS.pushState(p)
	end
end

function AnimalService.init(services)
	S = services
end

function AnimalService.start()
	S.Remotes.Animal.OnServerEvent:Connect(action)
	S.Remotes.SellShack.OnServerEvent:Connect(sellShack)
	S.Remotes.Trail.OnServerEvent:Connect(setTrail)
end

return AnimalService
