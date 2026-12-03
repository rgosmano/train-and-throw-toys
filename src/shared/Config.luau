--!strict
-- Single source of truth for every tunable number. See docs/GAME_DESIGN.md.
local Config = {}

Config.SaveKey = "TTTA_v1"
Config.StartCash = 0
Config.MaxInventory = 150
Config.OfflineCapSeconds = 8 * 3600
Config.OfflineRate = 0.5
Config.SellSeconds = 60 -- an animal sells for 60 s of its income

-- World layout (studs). Lane runs along +Z from the throw line.
Config.World = {
	throwLineZ = 60,
	laneWidth = 90,
	zoneLength = 400,
	throwPad = Vector3.new(0, 0, 52), -- where you stand to throw
	throwPadRadius = 14,
}

Config.Zones = {
	{ id = 1, name = "Backyard Meadow", ground = Color3.fromRGB(110, 205, 80), ground2 = Color3.fromRGB(95, 185, 70), wall = Color3.fromRGB(150, 105, 70), sky = Color3.fromRGB(150, 210, 255), trail = "Petal Trail", trailColor = Color3.fromRGB(255, 150, 200) },
	{ id = 2, name = "Whispering Woods", ground = Color3.fromRGB(60, 150, 70), ground2 = Color3.fromRGB(50, 130, 60), wall = Color3.fromRGB(95, 70, 50), sky = Color3.fromRGB(170, 220, 200), trail = "Leaf Trail", trailColor = Color3.fromRGB(90, 200, 90) },
	{ id = 3, name = "Sunny Savanna", ground = Color3.fromRGB(235, 185, 80), ground2 = Color3.fromRGB(220, 165, 65), wall = Color3.fromRGB(200, 120, 70), sky = Color3.fromRGB(255, 215, 160), trail = "Sunbeam Trail", trailColor = Color3.fromRGB(255, 210, 60) },
	{ id = 4, name = "Frosty Tundra", ground = Color3.fromRGB(235, 245, 255), ground2 = Color3.fromRGB(205, 230, 250), wall = Color3.fromRGB(150, 190, 225), sky = Color3.fromRGB(200, 230, 255), trail = "Frost Trail", trailColor = Color3.fromRGB(150, 220, 255) },
	{ id = 5, name = "Magma Peaks", ground = Color3.fromRGB(70, 60, 65), ground2 = Color3.fromRGB(55, 45, 50), wall = Color3.fromRGB(40, 32, 36), sky = Color3.fromRGB(255, 150, 110), trail = "Ember Trail", trailColor = Color3.fromRGB(255, 110, 40) },
	-- added 2026-11-26 ("adding more areas")
	{ id = 6, name = "Coral Lagoon", ground = Color3.fromRGB(245, 225, 170), ground2 = Color3.fromRGB(232, 208, 150), wall = Color3.fromRGB(90, 190, 200), sky = Color3.fromRGB(140, 225, 240), trail = "Bubble Trail", trailColor = Color3.fromRGB(110, 215, 255) },
	{ id = 7, name = "Jungle Ruins", ground = Color3.fromRGB(80, 150, 60), ground2 = Color3.fromRGB(64, 130, 50), wall = Color3.fromRGB(110, 120, 100), sky = Color3.fromRGB(205, 225, 200), trail = "Vine Trail", trailColor = Color3.fromRGB(90, 210, 70) },
	{ id = 8, name = "Cloud Kingdom", ground = Color3.fromRGB(250, 242, 255), ground2 = Color3.fromRGB(232, 222, 250), wall = Color3.fromRGB(200, 190, 240), sky = Color3.fromRGB(225, 205, 255), trail = "Starlight Trail", trailColor = Color3.fromRGB(255, 235, 130) },
	-- added 2026-11-26 (second batch)
	{ id = 9, name = "Bamboo Grove", ground = Color3.fromRGB(150, 200, 95), ground2 = Color3.fromRGB(134, 184, 82), wall = Color3.fromRGB(95, 140, 70), sky = Color3.fromRGB(255, 220, 230), trail = "Blossom Trail", trailColor = Color3.fromRGB(255, 165, 200) },
	{ id = 10, name = "Crystal Caverns", ground = Color3.fromRGB(118, 104, 168), ground2 = Color3.fromRGB(100, 88, 148), wall = Color3.fromRGB(60, 50, 90), sky = Color3.fromRGB(150, 120, 220), trail = "Prism Trail", trailColor = Color3.fromRGB(150, 230, 255) },
	{ id = 11, name = "Starlight Moon", ground = Color3.fromRGB(205, 208, 222), ground2 = Color3.fromRGB(185, 188, 205), wall = Color3.fromRGB(95, 100, 125), sky = Color3.fromRGB(60, 60, 120), trail = "Nebula Trail", trailColor = Color3.fromRGB(255, 120, 230) },
}

Config.Rarities = {
	{ name = "Common", weight = 62, mult = 1, color = Color3.fromRGB(190, 195, 205) },
	{ name = "Uncommon", weight = 24, mult = 2, color = Color3.fromRGB(85, 220, 95) },
	{ name = "Rare", weight = 10, mult = 4, color = Color3.fromRGB(70, 150, 255) },
	{ name = "Epic", weight = 3.5, mult = 10, color = Color3.fromRGB(185, 90, 255) },
	{ name = "Legendary", weight = 0.5, mult = 30, color = Color3.fromRGB(255, 190, 40) },
	{ name = "Exclusive", weight = 0, mult = 1, color = Color3.fromRGB(255, 80, 160) },
}

-- Size modifiers (index 1 = normal). Independent of decal.
Config.Sizes = {
	-- 10-step chain: each step x1.5 money; the model grows more gently (x1.2 per step) so huge animals stay readable.
	{ name = "", chance = 0.7742, mult = 1, scale = 1, color = Color3.fromRGB(255, 255, 255) },
	{ name = "Big", chance = 0.15, mult = 1.5, scale = 1.2, color = Color3.fromRGB(235, 245, 255) },
	{ name = "Large", chance = 0.045, mult = 2.25, scale = 1.45, color = Color3.fromRGB(255, 190, 90) },
	{ name = "Huge", chance = 0.016, mult = 3.38, scale = 1.75, color = Color3.fromRGB(255, 230, 70) },
	{ name = "Colossal", chance = 0.0095, mult = 5.06, scale = 2.1, color = Color3.fromRGB(255, 110, 80) },
	{ name = "Gigantic", chance = 0.0035, mult = 7.59, scale = 2.5, color = Color3.fromRGB(255, 90, 200) },
	{ name = "Titanic", chance = 0.0012, mult = 11.39, scale = 3, color = Color3.fromRGB(240, 60, 60) },
	{ name = "Monstrous", chance = 0.0004, mult = 17.09, scale = 3.6, color = Color3.fromRGB(170, 90, 255) },
	{ name = "Cosmic", chance = 0.00012, mult = 25.63, scale = 4.3, color = Color3.fromRGB(90, 170, 255) },
	{ name = "Infinite", chance = 0.00008, mult = 38.44, scale = 5.2, color = Color3.fromRGB(120, 255, 220) },
}
Config.PenMaxAnimalLength = 10 -- studs; pen models are shown smaller than this cap (income is unchanged)

Config.Decals = {
	{ name = "", chance = 0.75, mult = 1 },
	{ name = "Silver", chance = 0.12, mult = 2, color = Color3.fromRGB(205, 215, 230), material = Enum.Material.Metal },
	{ name = "Gold", chance = 0.07, mult = 3, color = Color3.fromRGB(255, 200, 40), material = Enum.Material.Metal },
	{ name = "Emerald", chance = 0.03, mult = 5, color = Color3.fromRGB(40, 220, 120), material = Enum.Material.Glass },
	{ name = "Ruby", chance = 0.016, mult = 8, color = Color3.fromRGB(235, 30, 70), material = Enum.Material.Glass },
	{ name = "Diamond", chance = 0.009, mult = 12, color = Color3.fromRGB(150, 235, 255), material = Enum.Material.Glass },
	{ name = "Rainbow", chance = 0.005, mult = 25, color = Color3.fromRGB(255, 255, 255), material = Enum.Material.Neon },
}

-- Banner tiers by combined modifier odds (1 in N). Only shown when N >= 10.
Config.Banners = {
	{ min = 10, text = "LUCKY!", color = Color3.fromRGB(110, 230, 90) },
	{ min = 50, text = "SUPER LUCKY!", color = Color3.fromRGB(255, 90, 90) },
	{ min = 200, text = "INSANE LUCK!", color = Color3.fromRGB(80, 200, 255) },
	{ min = 1000, text = "LEGENDARY LUCK!!", color = Color3.fromRGB(255, 200, 40) },
}

-- body: quad | hopper | bird | flyer | crawler. f = feature flags for the part-built fallback model.
-- c = { main, second, accent } colours. len = body length in studs at size 1.
local C = Color3.fromRGB
Config.Animals = {
	-- Zone 1 Backyard Meadow
	{ id = "Bunny", z = 1, r = 1, body = "hopper", len = 2.4, c = { C(245, 245, 250), C(255, 180, 200), C(40, 40, 50) }, f = { longEars = true } },
	{ id = "Duckling", z = 1, r = 1, body = "bird", len = 2.0, c = { C(255, 220, 60), C(255, 150, 40), C(40, 40, 50) }, f = {} },
	{ id = "Piglet", z = 1, r = 1, body = "quad", len = 2.6, c = { C(255, 170, 190), C(240, 130, 160), C(40, 40, 50) }, f = { snout = true } },
	{ id = "Lamb", z = 1, r = 1, body = "quad", len = 2.6, c = { C(250, 250, 245), C(60, 55, 60), C(40, 40, 50) }, f = { fluffy = true } },
	{ id = "Puppy", z = 1, r = 2, body = "quad", len = 2.6, c = { C(215, 165, 110), C(140, 95, 60), C(40, 40, 50) }, f = { floppyEars = true } },
	{ id = "Kitten", z = 1, r = 2, body = "quad", len = 2.4, c = { C(255, 165, 70), C(255, 240, 225), C(40, 40, 50) }, f = { pointEars = true } },
	{ id = "Goat", z = 1, r = 3, body = "quad", len = 3.0, c = { C(235, 235, 230), C(160, 150, 140), C(40, 40, 50) }, f = { horns = true } },
	{ id = "Pony", z = 1, r = 3, body = "quad", len = 3.6, c = { C(170, 110, 70), C(80, 50, 35), C(40, 40, 50) }, f = { mane = true, tall = 0.4 } },
	{ id = "Hedgehog", z = 1, r = 4, body = "crawler", len = 2.2, c = { C(130, 90, 60), C(240, 215, 180), C(40, 40, 50) }, f = { spikes = true } },
	{ id = "GoldenRetriever", name = "Golden Retriever", z = 1, r = 5, body = "quad", len = 3.4, c = { C(245, 190, 90), C(255, 225, 160), C(40, 40, 50) }, f = { floppyEars = true } },
	-- Zone 2 Whispering Woods
	{ id = "Squirrel", z = 2, r = 1, body = "hopper", len = 2.0, c = { C(200, 100, 50), C(245, 210, 170), C(40, 40, 50) }, f = { bigTail = true, pointEars = true } },
	{ id = "Raccoon", z = 2, r = 1, body = "quad", len = 2.6, c = { C(140, 140, 150), C(50, 50, 60), C(240, 240, 240) }, f = { mask = true, pointEars = true } },
	{ id = "Badger", z = 2, r = 1, body = "crawler", len = 2.8, c = { C(70, 70, 80), C(245, 245, 245), C(40, 40, 50) }, f = { stripe = true } },
	{ id = "Owl", z = 2, r = 1, body = "bird", len = 2.0, c = { C(150, 105, 70), C(240, 220, 180), C(255, 190, 40) }, f = { wings = true, tufts = true } },
	{ id = "Fox", z = 2, r = 2, body = "quad", len = 3.0, c = { C(240, 120, 40), C(255, 245, 235), C(40, 40, 50) }, f = { pointEars = true, bigTail = true } },
	{ id = "Deer", z = 2, r = 2, body = "quad", len = 3.4, c = { C(175, 120, 75), C(245, 225, 200), C(40, 40, 50) }, f = { antlers = true, tall = 0.5 } },
	{ id = "Boar", z = 2, r = 3, body = "quad", len = 3.2, c = { C(95, 65, 50), C(60, 40, 30), C(245, 240, 225) }, f = { tusks = true, snout = true } },
	{ id = "Wolf", z = 2, r = 3, body = "quad", len = 3.4, c = { C(130, 135, 150), C(220, 225, 235), C(40, 40, 50) }, f = { pointEars = true, bigTail = true } },
	{ id = "Moose", z = 2, r = 4, body = "quad", len = 4.6, c = { C(90, 60, 40), C(200, 170, 120), C(40, 40, 50) }, f = { antlers = true, tall = 0.8 } },
	{ id = "BrownBear", name = "Brown Bear", z = 2, r = 5, body = "quad", len = 4.8, c = { C(120, 80, 50), C(175, 130, 90), C(40, 40, 50) }, f = { roundEars = true, chunky = true } },
	-- Zone 3 Sunny Savanna
	{ id = "Meerkat", z = 3, r = 1, body = "hopper", len = 1.8, c = { C(215, 175, 120), C(120, 90, 60), C(40, 40, 50) }, f = {} },
	{ id = "Warthog", z = 3, r = 1, body = "quad", len = 2.8, c = { C(150, 120, 110), C(100, 75, 65), C(245, 240, 225) }, f = { tusks = true, snout = true } },
	{ id = "Gazelle", z = 3, r = 1, body = "quad", len = 3.0, c = { C(215, 150, 90), C(250, 240, 225), C(40, 40, 50) }, f = { horns = true, tall = 0.4 } },
	{ id = "Ostrich", z = 3, r = 1, body = "bird", len = 2.6, c = { C(50, 45, 50), C(245, 240, 235), C(255, 170, 150) }, f = { tall = 1.4 } },
	{ id = "Zebra", z = 3, r = 2, body = "quad", len = 3.6, c = { C(245, 245, 245), C(30, 30, 35), C(40, 40, 50) }, f = { mane = true, stripes = true, tall = 0.4 } },
	{ id = "Hyena", z = 3, r = 2, body = "quad", len = 3.0, c = { C(190, 160, 110), C(100, 80, 60), C(40, 40, 50) }, f = { roundEars = true, spots = true } },
	{ id = "Giraffe", z = 3, r = 3, body = "quad", len = 3.6, c = { C(245, 200, 90), C(170, 100, 45), C(40, 40, 50) }, f = { tall = 3.2, spots = true, ossicones = true } },
	{ id = "Rhino", z = 3, r = 3, body = "quad", len = 4.6, c = { C(150, 150, 160), C(120, 120, 130), C(240, 235, 220) }, f = { horn = true, chunky = true } },
	{ id = "Cheetah", z = 3, r = 4, body = "quad", len = 3.6, c = { C(245, 195, 90), C(40, 35, 35), C(40, 40, 50) }, f = { spots = true, roundEars = true } },
	{ id = "Lion", z = 3, r = 5, body = "quad", len = 4.2, c = { C(230, 170, 80), C(160, 85, 35), C(40, 40, 50) }, f = { bigMane = true } },
	-- Zone 4 Frosty Tundra
	{ id = "ArcticHare", name = "Arctic Hare", z = 4, r = 1, body = "hopper", len = 2.4, c = { C(250, 252, 255), C(200, 215, 235), C(40, 40, 50) }, f = { longEars = true } },
	{ id = "Penguin", z = 4, r = 1, body = "bird", len = 2.2, c = { C(35, 40, 55), C(250, 250, 250), C(255, 170, 40) }, f = { flippers = true } },
	{ id = "Seal", z = 4, r = 1, body = "crawler", len = 3.0, c = { C(170, 180, 195), C(220, 225, 235), C(40, 40, 50) }, f = {} },
	{ id = "SnowyOwl", name = "Snowy Owl", z = 4, r = 1, body = "bird", len = 2.0, c = { C(250, 250, 255), C(60, 60, 70), C(255, 200, 40) }, f = { wings = true } },
	{ id = "ArcticFox", name = "Arctic Fox", z = 4, r = 2, body = "quad", len = 2.8, c = { C(245, 248, 255), C(200, 215, 235), C(40, 40, 50) }, f = { pointEars = true, bigTail = true } },
	{ id = "Reindeer", z = 4, r = 2, body = "quad", len = 3.6, c = { C(150, 110, 80), C(240, 235, 225), C(230, 40, 40) }, f = { antlers = true, tall = 0.5 } },
	{ id = "Walrus", z = 4, r = 3, body = "crawler", len = 4.0, c = { C(165, 115, 95), C(130, 90, 75), C(250, 245, 230) }, f = { tusks = true } },
	{ id = "Husky", z = 4, r = 3, body = "quad", len = 3.2, c = { C(110, 120, 140), C(245, 245, 250), C(80, 170, 255) }, f = { pointEars = true, bigTail = true } },
	{ id = "SnowLeopard", name = "Snow Leopard", z = 4, r = 4, body = "quad", len = 3.8, c = { C(225, 230, 235), C(90, 95, 105), C(40, 40, 50) }, f = { spots = true, bigTail = true } },
	{ id = "PolarBear", name = "Polar Bear", z = 4, r = 5, body = "quad", len = 5.0, c = { C(250, 250, 245), C(220, 225, 230), C(40, 40, 50) }, f = { roundEars = true, chunky = true } },
	-- Zone 5 Magma Peaks
	{ id = "Salamander", z = 5, r = 1, body = "crawler", len = 2.6, c = { C(255, 110, 40), C(255, 220, 60), C(40, 40, 50) }, f = {} },
	{ id = "EmberGecko", name = "Ember Gecko", z = 5, r = 1, body = "crawler", len = 2.2, c = { C(230, 60, 50), C(255, 170, 60), C(40, 40, 50) }, f = { spots = true } },
	{ id = "MagmaCrab", name = "Magma Crab", z = 5, r = 1, body = "crawler", len = 2.4, c = { C(200, 50, 40), C(255, 140, 40), C(40, 40, 50) }, f = { claws = true } },
	{ id = "FireBat", name = "Fire Bat", z = 5, r = 1, body = "flyer", len = 1.8, c = { C(70, 40, 50), C(255, 100, 40), C(255, 220, 60) }, f = { wings = true, pointEars = true } },
	{ id = "LavaTortoise", name = "Lava Tortoise", z = 5, r = 2, body = "crawler", len = 3.0, c = { C(90, 80, 75), C(255, 110, 30), C(40, 40, 50) }, f = { shell = true } },
	{ id = "FlameFox", name = "Flame Fox", z = 5, r = 2, body = "quad", len = 3.0, c = { C(255, 90, 30), C(255, 210, 60), C(40, 40, 50) }, f = { pointEars = true, bigTail = true, glow = true } },
	{ id = "ObsidianRam", name = "Obsidian Ram", z = 5, r = 3, body = "quad", len = 3.6, c = { C(45, 40, 55), C(140, 80, 200), C(255, 120, 40) }, f = { horns = true, fluffy = true } },
	{ id = "CinderWolf", name = "Cinder Wolf", z = 5, r = 3, body = "quad", len = 3.6, c = { C(60, 55, 60), C(255, 110, 40), C(255, 220, 60) }, f = { pointEars = true, bigTail = true, glow = true } },
	{ id = "Phoenix", z = 5, r = 4, body = "flyer", len = 3.0, c = { C(255, 80, 40), C(255, 200, 50), C(255, 250, 200) }, f = { wings = true, crest = true, glow = true } },
	{ id = "MagmaDragon", name = "Magma Dragon", z = 5, r = 5, body = "quad", len = 6.5, c = { C(150, 30, 35), C(255, 140, 30), C(255, 230, 120) }, f = { wings = true, horns = true, spikes = true, glow = true, tall = 0.6 } },
	-- Zone 6 Coral Lagoon
	{ id = "Crab", z = 6, r = 1, body = "crawler", len = 2.0, c = { C(240, 80, 60), C(255, 170, 120), C(40, 40, 50) }, f = { claws = true } },
	{ id = "SeaTurtle", name = "Sea Turtle", z = 6, r = 1, body = "crawler", len = 2.8, c = { C(90, 170, 110), C(150, 120, 80), C(40, 40, 50) }, f = { shell = true, flippers = true } },
	{ id = "Pelican", z = 6, r = 1, body = "bird", len = 2.6, c = { C(250, 250, 245), C(255, 200, 70), C(40, 40, 50) }, f = { wings = true } },
	{ id = "Flamingo", z = 6, r = 1, body = "bird", len = 2.4, c = { C(255, 140, 180), C(255, 200, 215), C(40, 40, 50) }, f = { tall = 1.2 } },
	{ id = "Otter", z = 6, r = 2, body = "crawler", len = 2.6, c = { C(140, 95, 65), C(215, 185, 150), C(40, 40, 50) }, f = { roundEars = true, bigTail = true } },
	{ id = "Parrot", z = 6, r = 2, body = "bird", len = 2.0, c = { C(230, 50, 50), C(60, 120, 240), C(255, 220, 60) }, f = { wings = true, crest = true } },
	{ id = "SeaLion", name = "Sea Lion", z = 6, r = 3, body = "crawler", len = 3.6, c = { C(120, 95, 75), C(170, 140, 110), C(40, 40, 50) }, f = { flippers = true } },
	{ id = "Capybara", z = 6, r = 3, body = "quad", len = 3.2, c = { C(165, 120, 80), C(130, 95, 65), C(40, 40, 50) }, f = { roundEars = true, chunky = true } },
	{ id = "MantaRay", name = "Manta Ray", z = 6, r = 4, body = "flyer", len = 3.2, c = { C(40, 60, 100), C(235, 240, 250), C(120, 220, 255) }, f = { wings = true } },
	{ id = "LagoonSerpent", name = "Lagoon Serpent", z = 6, r = 5, body = "crawler", len = 6.0, c = { C(40, 170, 190), C(120, 240, 220), C(255, 230, 120) }, f = { spikes = true, crest = true, glow = true } },
	-- Zone 7 Jungle Ruins
	{ id = "TreeFrog", name = "Tree Frog", z = 7, r = 1, body = "hopper", len = 1.6, c = { C(80, 210, 70), C(255, 140, 40), C(230, 40, 40) }, f = {} },
	{ id = "Toucan", z = 7, r = 1, body = "bird", len = 2.0, c = { C(30, 30, 35), C(255, 150, 30), C(255, 240, 200) }, f = { wings = true } },
	{ id = "Lemur", z = 7, r = 1, body = "quad", len = 2.4, c = { C(150, 150, 160), C(245, 245, 245), C(255, 170, 40) }, f = { bigTail = true, stripes = true, roundEars = true } },
	{ id = "Chameleon", z = 7, r = 1, body = "crawler", len = 2.2, c = { C(90, 200, 90), C(255, 210, 60), C(40, 40, 50) }, f = { crest = true } },
	{ id = "Monkey", z = 7, r = 2, body = "quad", len = 2.6, c = { C(140, 95, 60), C(240, 210, 170), C(40, 40, 50) }, f = { roundEars = true } },
	{ id = "Sloth", z = 7, r = 2, body = "crawler", len = 2.8, c = { C(170, 140, 105), C(110, 85, 60), C(40, 40, 50) }, f = { claws = true, mask = true } },
	{ id = "Okapi", z = 7, r = 3, body = "quad", len = 3.6, c = { C(90, 50, 40), C(245, 240, 230), C(40, 40, 50) }, f = { stripes = true, ossicones = true, tall = 0.6 } },
	{ id = "Gorilla", z = 7, r = 3, body = "quad", len = 4.2, c = { C(50, 50, 55), C(110, 105, 110), C(40, 40, 50) }, f = { chunky = true, roundEars = true } },
	{ id = "Jaguar", z = 7, r = 4, body = "quad", len = 3.8, c = { C(240, 180, 70), C(50, 40, 35), C(40, 40, 50) }, f = { spots = true, roundEars = true } },
	{ id = "JadeTiger", name = "Jade Tiger", z = 7, r = 5, body = "quad", len = 4.6, c = { C(70, 200, 140), C(20, 60, 45), C(255, 240, 160) }, f = { stripes = true, roundEars = true, glow = true } },
	-- Zone 8 Cloud Kingdom
	{ id = "CloudSheep", name = "Cloud Sheep", z = 8, r = 1, body = "quad", len = 2.6, c = { C(255, 255, 255), C(200, 190, 240), C(40, 40, 50) }, f = { fluffy = true } },
	{ id = "SkyBunny", name = "Sky Bunny", z = 8, r = 1, body = "hopper", len = 2.2, c = { C(200, 225, 255), C(255, 255, 255), C(40, 40, 50) }, f = { longEars = true, wings = true } },
	{ id = "Hummingbird", z = 8, r = 1, body = "bird", len = 1.4, c = { C(60, 200, 180), C(255, 90, 140), C(40, 40, 50) }, f = { wings = true } },
	{ id = "MoonMoth", name = "Moon Moth", z = 8, r = 1, body = "flyer", len = 1.8, c = { C(190, 240, 200), C(255, 250, 220), C(120, 160, 255) }, f = { wings = true } },
	{ id = "NimbusFox", name = "Nimbus Fox", z = 8, r = 2, body = "quad", len = 2.8, c = { C(235, 230, 255), C(170, 150, 255), C(40, 40, 50) }, f = { pointEars = true, bigTail = true, glow = true } },
	{ id = "AuroraOwl", name = "Aurora Owl", z = 8, r = 2, body = "bird", len = 2.0, c = { C(150, 200, 255), C(230, 160, 255), C(255, 230, 120) }, f = { wings = true, tufts = true } },
	{ id = "Griffin", z = 8, r = 3, body = "quad", len = 3.8, c = { C(220, 180, 90), C(250, 250, 245), C(255, 200, 40) }, f = { wings = true, crest = true } },
	{ id = "Pegasus", z = 8, r = 3, body = "quad", len = 4.0, c = { C(250, 250, 255), C(190, 210, 255), C(255, 230, 150) }, f = { wings = true, mane = true, tall = 0.5 } },
	{ id = "Thunderbird", z = 8, r = 4, body = "flyer", len = 3.2, c = { C(60, 80, 170), C(255, 230, 60), C(255, 255, 255) }, f = { wings = true, crest = true, glow = true } },
	{ id = "CelestialDragon", name = "Celestial Dragon", z = 8, r = 5, body = "quad", len = 6.8, c = { C(240, 235, 255), C(170, 140, 255), C(255, 225, 120) }, f = { wings = true, horns = true, spikes = true, glow = true, tall = 0.6 } },
	-- Zone 9 Bamboo Grove
	{ id = "RedPanda", name = "Red Panda", z = 9, r = 1, body = "quad", len = 2.6, c = { C(200, 90, 45), C(255, 240, 225), C(60, 35, 30) }, f = { roundEars = true, bigTail = true, stripes = true } },
	{ id = "Crane", z = 9, r = 1, body = "bird", len = 2.6, c = { C(250, 250, 250), C(30, 30, 35), C(230, 40, 50) }, f = { tall = 1.2, wings = true } },
	{ id = "Tanuki", z = 9, r = 1, body = "quad", len = 2.6, c = { C(150, 115, 80), C(60, 45, 40), C(245, 230, 210) }, f = { mask = true, roundEars = true, bigTail = true } },
	{ id = "Pangolin", z = 9, r = 1, body = "crawler", len = 2.8, c = { C(170, 125, 80), C(120, 85, 55), C(40, 40, 50) }, f = { shell = true } },
	{ id = "GiantPanda", name = "Giant Panda", z = 9, r = 2, body = "quad", len = 4.0, c = { C(250, 250, 250), C(30, 30, 35), C(40, 40, 50) }, f = { roundEars = true, chunky = true, mask = true } },
	{ id = "SnowMonkey", name = "Snow Monkey", z = 9, r = 2, body = "quad", len = 2.6, c = { C(200, 190, 180), C(255, 150, 150), C(40, 40, 50) }, f = { roundEars = true, fluffy = true } },
	{ id = "Peacock", z = 9, r = 3, body = "bird", len = 2.8, c = { C(40, 90, 200), C(40, 180, 120), C(255, 210, 60) }, f = { crest = true, wings = true } },
	{ id = "GoldenTakin", name = "Golden Takin", z = 9, r = 3, body = "quad", len = 4.0, c = { C(240, 190, 80), C(120, 90, 60), C(40, 40, 50) }, f = { horns = true, chunky = true } },
	{ id = "Kirin", z = 9, r = 4, body = "quad", len = 4.2, c = { C(255, 215, 90), C(70, 170, 150), C(255, 120, 80) }, f = { horn = true, mane = true, glow = true, tall = 0.5 } },
	{ id = "NineTailedFox", name = "Nine-Tailed Fox", z = 9, r = 5, body = "quad", len = 4.4, c = { C(255, 245, 235), C(255, 140, 180), C(255, 200, 80) }, f = { pointEars = true, bigTail = true, glow = true } },
	-- Zone 10 Crystal Caverns
	{ id = "GemBeetle", name = "Gem Beetle", z = 10, r = 1, body = "crawler", len = 2.0, c = { C(60, 200, 180), C(30, 60, 80), C(200, 255, 250) }, f = { shell = true } },
	{ id = "CaveMole", name = "Cave Mole", z = 10, r = 1, body = "crawler", len = 2.2, c = { C(80, 70, 80), C(255, 170, 190), C(40, 40, 50) }, f = { claws = true } },
	{ id = "CaveBat", name = "Cave Bat", z = 10, r = 1, body = "flyer", len = 1.8, c = { C(70, 60, 110), C(170, 140, 255), C(255, 240, 150) }, f = { wings = true, pointEars = true } },
	{ id = "Axolotl", z = 10, r = 1, body = "crawler", len = 2.4, c = { C(255, 168, 200), C(255, 214, 228), C(224, 64, 122) }, f = {} },
	{ id = "QuartzTortoise", name = "Quartz Tortoise", z = 10, r = 2, body = "crawler", len = 3.0, c = { C(120, 110, 100), C(230, 220, 255), C(150, 230, 255) }, f = { shell = true, glow = true } },
	{ id = "CrystalFox", name = "Crystal Fox", z = 10, r = 2, body = "quad", len = 2.8, c = { C(150, 220, 255), C(230, 245, 255), C(40, 40, 50) }, f = { pointEars = true, bigTail = true, glow = true } },
	{ id = "AmethystRam", name = "Amethyst Ram", z = 10, r = 3, body = "quad", len = 3.6, c = { C(170, 110, 220), C(240, 230, 250), C(255, 220, 255) }, f = { horns = true, fluffy = true, glow = true } },
	{ id = "GlowSalamander", name = "Glow Salamander", z = 10, r = 3, body = "crawler", len = 3.0, c = { C(40, 60, 110), C(90, 255, 220), C(255, 255, 255) }, f = { spots = true, glow = true } },
	{ id = "GeodeBear", name = "Geode Bear", z = 10, r = 4, body = "quad", len = 4.8, c = { C(90, 80, 100), C(190, 120, 255), C(150, 240, 255) }, f = { roundEars = true, chunky = true, spikes = true, glow = true } },
	{ id = "PrismStag", name = "Prism Stag", z = 10, r = 5, body = "quad", len = 4.8, c = { C(235, 245, 255), C(150, 230, 255), C(255, 160, 240) }, f = { antlers = true, glow = true, tall = 0.6 } },
	-- Zone 11 Starlight Moon
	{ id = "MoonRabbit", name = "Moon Rabbit", z = 11, r = 1, body = "hopper", len = 2.2, c = { C(245, 245, 255), C(200, 205, 230), C(255, 220, 120) }, f = { longEars = true } },
	{ id = "StardustKitten", name = "Stardust Kitten", z = 11, r = 1, body = "quad", len = 2.4, c = { C(60, 60, 110), C(255, 230, 140), C(40, 40, 50) }, f = { pointEars = true, spots = true } },
	{ id = "AstroPup", name = "Astro Pup", z = 11, r = 1, body = "quad", len = 2.6, c = { C(240, 240, 245), C(255, 140, 60), C(120, 200, 255) }, f = { floppyEars = true } },
	{ id = "CometChick", name = "Comet Chick", z = 11, r = 1, body = "bird", len = 1.8, c = { C(255, 220, 90), C(255, 140, 60), C(120, 200, 255) }, f = { crest = true } },
	{ id = "OrbitOwl", name = "Orbit Owl", z = 11, r = 2, body = "bird", len = 2.2, c = { C(90, 80, 160), C(255, 230, 140), C(255, 255, 255) }, f = { wings = true, tufts = true } },
	{ id = "NebulaJelly", name = "Nebula Jelly", z = 11, r = 2, body = "flyer", len = 2.2, c = { C(200, 120, 255), C(120, 220, 255), C(255, 255, 255) }, f = { glow = true } },
	{ id = "CometFox", name = "Comet Fox", z = 11, r = 3, body = "quad", len = 3.2, c = { C(80, 140, 255), C(255, 255, 255), C(255, 220, 100) }, f = { pointEars = true, bigTail = true, glow = true } },
	{ id = "LunarDeer", name = "Lunar Deer", z = 11, r = 3, body = "quad", len = 3.8, c = { C(210, 215, 235), C(140, 145, 180), C(255, 240, 170) }, f = { antlers = true, tall = 0.5 } },
	{ id = "GalaxyWolf", name = "Galaxy Wolf", z = 11, r = 4, body = "quad", len = 4.0, c = { C(40, 30, 90), C(180, 100, 255), C(255, 255, 255) }, f = { pointEars = true, bigTail = true, glow = true, spots = true } },
	{ id = "CosmicWhale", name = "Cosmic Whale", z = 11, r = 5, body = "flyer", len = 7.5, c = { C(50, 50, 130), C(150, 120, 255), C(255, 240, 180) }, f = { glow = true, spots = true } },
	-- Exclusives (Robux shop rotation; never rolled)
	{ id = "CrystalUnicorn", name = "Crystal Unicorn", z = 0, r = 6, body = "quad", len = 3.8, c = { C(220, 240, 255), C(255, 150, 230), C(150, 220, 255) }, f = { horn = true, mane = true, glow = true, tall = 0.5 }, income = 8000, exMult = 15 },
	{ id = "CosmicCat", name = "Cosmic Cat", z = 0, r = 6, body = "quad", len = 2.8, c = { C(60, 40, 120), C(150, 110, 255), C(255, 255, 200) }, f = { pointEars = true, glow = true }, income = 25000, exMult = 30 },
	{ id = "ThunderPup", name = "Thunder Pup", z = 0, r = 6, body = "quad", len = 2.8, c = { C(255, 225, 60), C(70, 90, 160), C(255, 255, 255) }, f = { floppyEars = true, glow = true }, income = 60000, exMult = 50 },
}

Config.ZoneBaseIncome = { 2, 16, 128, 1024, 8192, 65536, 524288, 4194304, 33554432, 268435456, 2147483648 }

Config.AnimalById = {} :: { [string]: any }
Config.AnimalsByZone = {} :: { [number]: { any } }
do
	local commonIdx: { [number]: number } = {}
	for _, a in Config.Animals do
		a.name = a.name or a.id
		Config.AnimalById[a.id] = a
		if a.z > 0 then
			Config.AnimalsByZone[a.z] = Config.AnimalsByZone[a.z] or {}
			table.insert(Config.AnimalsByZone[a.z], a)
			local spread = 1
			if a.r == 1 then
				commonIdx[a.z] = (commonIdx[a.z] or 0) + 1
				spread = 1 + 0.15 * (commonIdx[a.z] - 1)
			end
			a.income = a.income or Config.ZoneBaseIncome[a.z] * Config.Rarities[a.r].mult * spread
		end
	end
end

-- Toys. range = max landing distance past the throw line. luck multiplies non-Common tier weights.
Config.Toys = {
	{ id = "SqueakyBall", name = "Squeaky Ball", price = 0, mult = 1.0, range = 380, luck = 1.0, color = C(255, 80, 80) },
	{ id = "RubberBone", name = "Rubber Bone", price = 500, mult = 1.3, range = 560, luck = 1.1, color = C(245, 240, 225) },
	{ id = "RopeTug", name = "Rope Tug", price = 12000, mult = 1.6, range = 760, luck = 1.25, color = C(80, 160, 255) },
	{ id = "FlyingDisc", name = "Flying Disc", price = 400000, mult = 2.0, range = 950, luck = 1.4, color = C(255, 170, 40) },
	{ id = "PlushDuck", name = "Plush Duck", price = 2e6, mult = 2.5, range = 1150, luck = 1.6, color = C(255, 225, 60) },
	{ id = "ChewRing", name = "Chew Ring", price = 1e8, mult = 3.2, range = 1350, luck = 1.85, color = C(90, 220, 120) },
	{ id = "LaserMouse", name = "Laser Mouse", price = 5e8, mult = 4.0, range = 1550, luck = 2.1, color = C(200, 80, 255) },
	{ id = "GoldenBone", name = "Golden Bone", price = 8e9, mult = 5.0, range = 1750, luck = 2.5, color = C(255, 200, 40) },
	{ id = "RocketDisc", name = "Rocket Disc", price = 6e10, mult = 6.5, range = 1950, luck = 3.0, color = C(255, 90, 40) },
	{ id = "GalaxyBall", name = "Galaxy Ball", price = 1.2e11, mult = 8.0, range = 1990, luck = 4.0, color = C(90, 60, 200) },
	-- for zones 6-8 (2026-11-26)
	{ id = "CometBone", name = "Comet Bone", price = 4e11, mult = 10.0, range = 2400, luck = 5.0, color = C(120, 220, 255) },
	{ id = "AuroraRing", name = "Aurora Ring", price = 4e12, mult = 13.0, range = 2800, luck = 6.5, color = C(150, 255, 190) },
	{ id = "StarlightBall", name = "Starlight Ball", price = 4e13, mult = 17.0, range = 3200, luck = 8.0, color = C(255, 235, 130) },
	-- for zones 9-11 (2026-11-26, second batch)
	{ id = "BambooBoomerang", name = "Bamboo Boomerang", price = 4e14, mult = 22.0, range = 3600, luck = 10.0, color = C(150, 210, 90) },
	{ id = "PrismOrb", name = "Prism Orb", price = 4e15, mult = 28.0, range = 4000, luck = 12.5, color = C(170, 140, 255) },
	{ id = "MoonRocket", name = "Moon Rocket", price = 4e16, mult = 36.0, range = 4400, luck = 15.0, color = C(255, 120, 230) },
}

Config.Throw = {
	baseDist = 20,
	powerScale = 118, -- distance = baseDist + powerScale * (Power x toy)^powerExp
	powerExp = 0.163, -- diminishing returns, so every zone needs both training and better toys
	meterMin = 0.55, -- distance factor at the worst meter
	meterPeriod = 1.1, -- seconds for one full up-and-down sweep
	perfectWindow = 0.08, -- |phase - 1| below this counts as PERFECT
	cooldown = 1.5,
	resolveTimeout = 14,
	zoneLuckDepth = 0.5, -- landing deep in a zone gives up to +50 % luck
}

Config.GymTiers = { "Wood", "Iron", "Gold", "Diamond", "Cosmic" }
Config.GymTierColors = { C(170, 120, 75), C(150, 155, 165), C(255, 200, 40), C(140, 230, 255), C(170, 90, 255) }
Config.GymTierMult = 2.0
Config.Gym = {
	{ id = "BenchPress", name = "Bench Press", unlock = 0, power = 1, upgrade = { 400, 6000, 90000, 1.5e6 } },
	{ id = "Curls", name = "Dumbbell Curls", unlock = 3000, power = 3, upgrade = { 40000, 6e5, 9e6, 1.5e8 } },
	{ id = "DipBars", name = "Dip Bars", unlock = 1.5e5, power = 10, upgrade = { 2e6, 3e7, 5e8, 8e9 } },
	{ id = "ShoulderPress", name = "Shoulder Press", unlock = 1e7, power = 35, upgrade = { 1.5e8, 2.5e9, 4e10, 6e11 } },
}
Config.GymById = {} :: { [string]: any }
for i, g in Config.Gym do
	g.index = i
	Config.GymById[g.id] = g
end
Config.Rep = { minInterval = 0.16, perfectMult = 2 }

Config.Pen = { startSlots = 4, maxSlots = 20, firstCost = 2000, growth = 4 }
function Config.penSlotCost(currentSlots: number): number
	return Config.Pen.firstCost * Config.Pen.growth ^ (currentSlots - Config.Pen.startSlots)
end

-- Robux. Ids are 0 until the place is published and products are created (roblox-monetization-setup).
-- In Studio, id 0 products are granted directly so the flow can be tested.
Config.Passes = {
	Cash2x = { id = 0, name = "x2 Cash", desc = "Double cash from every animal, forever.", price = 199 },
	Train2x = { id = 0, name = "x2 Training", desc = "Double Throw Power from every rep, forever.", price = 149 },
}
Config.Products = {
	Luck10 = { id = 0, name = "Lucky Throw", desc = "Your next throw has 10x luck.", price = 29, kind = "luck", amount = 10 },
	Luck100 = { id = 0, name = "Super Lucky Throw", desc = "Your next throw has 100x luck: modifiers rolled 100 times, best kept.", price = 99, kind = "luck", amount = 100 },
	Cash15 = { id = 0, name = "x2 Cash (15 min)", desc = "Double cash for 15 minutes. Stacks time.", price = 39, kind = "boost", boost = "cash", seconds = 900 },
	Train15 = { id = 0, name = "x2 Training (15 min)", desc = "Double Throw Power for 15 minutes. Stacks time.", price = 29, kind = "boost", boost = "train", seconds = 900 },
	ExclusiveA = { id = 0, name = "Crystal Unicorn", desc = "Exclusive animal. Earns $8K/s, and grows with the furthest area you reach (half a Legendary there).", price = 149, kind = "animal", animal = "CrystalUnicorn" },
	ExclusiveB = { id = 0, name = "Cosmic Cat", desc = "Exclusive animal. Earns $25K/s, and grows with the furthest area you reach (like a Legendary there).", price = 299, kind = "animal", animal = "CosmicCat" },
	ExclusiveC = { id = 0, name = "Thunder Pup", desc = "Exclusive animal. Earns $60K/s, and grows with the furthest area you reach (about 1.7 Legendaries there).", price = 499, kind = "animal", animal = "ThunderPup" },
}
-- Cash packs: instant cash worth N minutes of your current animal income (the exact amount is shown before you buy).
Config.CashPacks = { "CashS", "CashM", "CashL" }
Config.Products.CashS = { id = 0, name = "Cash Pack", desc = "Instant cash: 10 minutes of your animals' income.", price = 25, kind = "cash", minutes = 10, floor = 500 }
Config.Products.CashM = { id = 0, name = "Big Cash Pack", desc = "Instant cash: 1 hour of your animals' income.", price = 99, kind = "cash", minutes = 60, floor = 5000 }
Config.Products.CashL = { id = 0, name = "Huge Cash Pack", desc = "Instant cash: 5 hours of your animals' income.", price = 299, kind = "cash", minutes = 300, floor = 50000 }
-- "Not enough cash" may suggest a cash pack, but at most once every 5 minutes (never on every failed purchase).
Config.CashOfferCooldown = 300
-- Leaving: the first time the Roblox menu opens after 3 minutes of play, a free x10 Lucky Throw can be claimed (once per session).
Config.StayReward = { minSeconds = 180 }
Config.ExclusiveRotation = { "ExclusiveA", "ExclusiveB", "ExclusiveC" } -- change each update
Config.Popup = { cooldown = 240, firstDelay = 120 }
-- Server goal: every catch in this server counts; reaching a goal gives everyone x2 luck for 5 minutes.
Config.ServerGoal = { targets = { 25, 60, 120, 200, 300 }, after = 150, luck = 2, seconds = 300 }
-- Playtime gifts: claim each once per session after `min` minutes. cash = income x secs (at least `floor`).
Config.Gifts = {
	{ min = 1, kind = "cash", secs = 60, floor = 150 },
	{ min = 3, kind = "luck10" },
	{ min = 5, kind = "cash", secs = 180, floor = 600 },
	{ min = 8, kind = "train", secs = 300 },
	{ min = 12, kind = "cash", secs = 420, floor = 2500 },
	{ min = 16, kind = "luck10" },
	{ min = 22, kind = "cashBoost", secs = 600 },
	{ min = 30, kind = "luck10" },
}
-- Admin panel: these Roblox UserIds get it (the game's owner always does, and everyone in a Studio test).
Config.AdminIds = { 11971893706 }
Config.Daily = { zoneLuck = 1.5 } -- Zone of the Day luck bonus; the daily gift is one free Lucky Throw (x10)
Config.MaxBoostSeconds = 24 * 3600

-- Codex "Giant Toy Box" texture ids (rbxassetid://...). Empty = part-built detail is used instead.
Config.WorldArt = {
	playmat = { "rbxassetid://117967221898694", "rbxassetid://120968853773093", "rbxassetid://135221990190382" }, -- 3 tile variants
	blockLetters = { "rbxassetid://123358852283684", "rbxassetid://123055507081149", "rbxassetid://101633609950667", "rbxassetid://120154506466291", "rbxassetid://108438914569762", "rbxassetid://84137918415081", "rbxassetid://110099874343977", "rbxassetid://132549294483652" }, -- A..H block faces
	felt = "rbxassetid://135558815738300",
	crayon = "rbxassetid://98320587282735",
}

-- Codex UI icons (rbxassetid://...). Empty = emoji fallback.
Config.UIIcons = { Index = "rbxassetid://131108498462987", Shop = "rbxassetid://104235077402789", Animals = "rbxassetid://105420275927585", Power = "rbxassetid://102562052570925", Cash = "rbxassetid://109905210785185", Luck = "rbxassetid://119910097971147", Gym = "rbxassetid://88455855565202", Boosts = "rbxassetid://140061277872248", Gift = "rbxassetid://108062392706448", LuckyPaw = "rbxassetid://92072167989634", Admin = "rbxassetid://139343679553161", Check = "rbxassetid://90753336560712", Chevron = "rbxassetid://100174528694590", Crate = "rbxassetid://72088287435574", Friends = "rbxassetid://85365729200780", Heart = "rbxassetid://82763940262985", Lock = "rbxassetid://84304266526777", Party = "rbxassetid://75849121091997", RaceFlag = "rbxassetid://129601250094694", Settings = "rbxassetid://109562553294117", Sparkle = "rbxassetid://75705333511037", Star = "rbxassetid://131489074821356", Trophy = "rbxassetid://103520990022570", Unlock = "rbxassetid://120839018991521" }
Config.UIBanners = { "rbxassetid://106686569369234", "rbxassetid://92798646084271", "rbxassetid://71410062807337", "rbxassetid://80563146857571" } -- banner_lucky / superlucky / insane / legendary

Config.UIArt = { headerStripes = "rbxassetid://139486682441524", meterFrame = "rbxassetid://136513464686062" }

return Config
