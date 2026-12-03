--!strict
-- ShopService: toy shop, pen upgrades, Robux passes/products and the (rare, dismissible) offer popups.
-- Purchases are granted only in ProcessReceipt / pass callbacks. Products with id 0 are not created
-- yet: in Studio they are granted directly for testing, live they say "coming soon".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local ShopService = {}
local S: any
local productByKey = Config.Products
local keyById: { [number]: string } = {}
for k, v in Config.Products do
	if v.id ~= 0 then
		keyById[v.id] = k
	end
end

local function grantProduct(p: Player, key: string): boolean
	local PS = S.Player
	local d = PS.data(p)
	local prod = productByKey[key]
	if not d or not prod then
		return false
	end
	if prod.kind == "luck" then
		if prod.amount >= 100 then
			d.luck.x100 += 1
		else
			d.luck.x10 += 1
		end
		S.Remotes.Purchased:FireClient(p, key)
	elseif prod.kind == "boost" then
		d.boosts[prod.boost] = math.min(Config.MaxBoostSeconds, d.boosts[prod.boost] + prod.seconds)
		S.Remotes.Purchased:FireClient(p, key)
	elseif prod.kind == "cash" then
		local amount = Util.cashPackAmount(prod, PS.baseIncome(d) * PS.cashMult(p))
		PS.addCash(p, amount)
		S.Remotes.Purchased:FireClient(p, key, amount)
	elseif prod.kind == "animal" then
		-- paid animals are always granted, even over the box cap, and start locked
		local rec = { u = "a" .. d.nextUid, id = prod.animal, s = 1, d = 1, lk = true, eq = false, ez = math.max(1, d.stats.maxZone) }
		d.nextUid += 1
		S.Animal.add(p, rec)
		S.Remotes.Purchased:FireClient(p, key)
	end
	PS.pushState(p)
	PS.pushStats(p)
	return true
end

local function grantPass(p: Player, key: string)
	local st = S.Player.st(p)
	if st then
		st.passes[key] = true
		S.Remotes.Purchased:FireClient(p, key)
		S.Player.pushState(p)
		S.Player.pushStats(p)
	end
end

local function buy(p: Player, key: any)
	local PS = S.Player
	local st = PS.st(p)
	if not st or typeof(key) ~= "string" or PS.limited(p, "Buy", 1) then
		return
	end
	local prod, pass = Config.Products[key], Config.Passes[key]
	if not prod and not pass then
		return
	end
	if prod and prod.kind == "luck" and st.noRandom then
		return PS.notify(p, "Luck boosts aren't available in your region.", "error")
	end
	if pass and st.passes[key] then
		return PS.notify(p, "You already own this!", "info")
	end
	local id = (prod or pass).id
	if id == 0 then
		if RunService:IsStudio() then
			if prod then
				grantProduct(p, key)
			else
				grantPass(p, key)
			end
			PS.notify(p, "[Studio test] granted " .. key .. " without Robux.", "info")
		else
			PS.notify(p, "Coming soon!", "info")
		end
		return
	end
	if prod then
		MarketplaceService:PromptProductPurchase(p, id)
	else
		MarketplaceService:PromptGamePassPurchase(p, id)
	end
end

local function processReceipt(info): Enum.ProductPurchaseDecision
	local p = Players:GetPlayerByUserId(info.PlayerId)
	local d = p and S.Player.data(p)
	local key = keyById[info.ProductId]
	if not p or not d or not key then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local rid = tostring(info.PurchaseId)
	if d.receipts[rid] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not grantProduct(p, key) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	d.receipts[rid] = os.time()
	-- keep the receipt list small
	local n, oldestK, oldestT = 0, nil, math.huge
	for k, t in d.receipts do
		n += 1
		if t < oldestT then
			oldestK, oldestT = k, t
		end
	end
	if n > 40 and oldestK then
		d.receipts[oldestK] = nil
	end
	S.Data.save(p)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function buyToy(p: Player, i: any)
	local PS = S.Player
	local d = PS.data(p)
	if not d or typeof(i) ~= "number" or PS.limited(p, "Toy", 0.3) then
		return
	end
	i = math.floor(i)
	local toy = Config.Toys[i]
	if not toy then
		return
	end
	if d.toys[i] then
		d.toy = i
	else
		if not d.toys[i - 1] then
			return PS.notify(p, "Buy the " .. Config.Toys[i - 1].name .. " first!", "error")
		end
		if not PS.spend(p, toy.price) then
			return
		end
		d.toys[i] = true
		d.toy = i
		S.Analytics.sink(p, toy.price, d.cash, "Toy_" .. toy.id)
		if i == 2 then
			S.Analytics.onboarding(p, 4, "FirstToy")
		end
		PS.notify(p, "New toy: " .. toy.name .. "! It flies farther and attracts rarer animals.", "good")
	end
	PS.pushState(p)
end

local function penUpgrade(p: Player)
	local PS = S.Player
	local d = PS.data(p)
	if not d or PS.limited(p, "Pen", 0.4) then
		return
	end
	if d.pen >= Config.Pen.maxSlots then
		return PS.notify(p, "Your pen is at the max of " .. Config.Pen.maxSlots .. "!", "info")
	end
	if not PS.spend(p, Config.penSlotCost(d.pen)) then
		return
	end
	S.Analytics.sink(p, Config.penSlotCost(d.pen), d.cash, "PenSlot_" .. (d.pen + 1))
	d.pen += 1
	PS.notify(p, "Pen upgraded to " .. d.pen .. " slots!", "good")
	PS.pushState(p)
end

-- Offer popup: at most once per cooldown, never mid-throw, skipped for policy-restricted items.
function ShopService.maybePopup(p: Player)
	local st = S.Player.st(p)
	local d = S.Player.data(p)
	if not st or not d or os.clock() - st.lastPopup < Config.Popup.cooldown then
		return
	end
	st.lastPopup = os.clock()
	local pool = { "Cash15", "Train15", Config.ExclusiveRotation[1 + (os.time() // 86400) % #Config.ExclusiveRotation] }
	if not st.noRandom then
		table.insert(pool, "Luck10")
		table.insert(pool, "Luck100")
	end
	S.Remotes.Popup:FireClient(p, pool[math.random(1, #pool)])
end

-- Called when a purchase fails for lack of cash: suggest the smallest pack that covers the gap. Rare on purpose
-- (Config.CashOfferCooldown), and never while another offer popup was just shown.
function ShopService.cashOffer(p: Player, short: number)
	local st = S.Player.st(p)
	local d = S.Player.data(p)
	if not st or not d or short <= 0 then
		return
	end
	local now = os.clock()
	if now - (st.lastCashOffer or -1e9) < Config.CashOfferCooldown or now - st.lastPopup < 30 then
		return
	end
	st.lastCashOffer = now
	local income = S.Player.baseIncome(d) * S.Player.cashMult(p)
	local pick = Config.CashPacks[#Config.CashPacks]
	for _, key in Config.CashPacks do
		if Util.cashPackAmount(Config.Products[key], income) >= short then
			pick = key
			break
		end
	end
	S.Remotes.Popup:FireClient(p, pick)
end

-- Free x10 Lucky Throw when you open the Roblox menu (to leave) after 3+ minutes: once per session, server-checked.
local stayClaimed: { [Player]: boolean } = {}
local function stayReward(p: Player)
	local PS = S.Player
	local d = PS.data(p)
	local start = p:GetAttribute("SessionStart") :: number?
	if not d or stayClaimed[p] or not start or PS.limited(p, "Stay", 1) then
		return
	end
	if workspace:GetServerTimeNow() - start < Config.StayReward.minSeconds then
		return
	end
	stayClaimed[p] = true
	p:SetAttribute("StayClaimed", true)
	d.luck.x10 = math.min(999, d.luck.x10 + 1)
	PS.pushState(p)
	PS.pushStats(p)
	PS.notify(p, "Free x10 Lucky Throw added! Your next throw uses it.", "good")
end

function ShopService.init(services)
	S = services
end

function ShopService.start()
	S.Remotes.Buy.OnServerEvent:Connect(buy)
	S.Remotes.ToyBuy.OnServerEvent:Connect(buyToy)
	S.Remotes.PenUpgrade.OnServerEvent:Connect(penUpgrade)
	S.Remotes.Stay.OnServerEvent:Connect(stayReward)
	Players.PlayerRemoving:Connect(function(p)
		stayClaimed[p] = nil
	end)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(p, passId, bought)
		if not bought then
			return
		end
		for k, v in Config.Passes do
			if v.id == passId then
				grantPass(p, k)
			end
		end
	end)
end

ShopService.util = Util
return ShopService
