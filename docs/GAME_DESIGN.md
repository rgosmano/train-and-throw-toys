# Train & Throw Toys for Animals — Game Design (v1)

Genre: throw-distance collector sim (inspired by the "Throw Food for Animals" references in `references/`, but original:
toys instead of food, a 4-station gym instead of pull-up bars, an animal-POV reveal, a pen that grows to 20).

## Core loop
| Loop | What happens |
|---|---|
| 30 s | Tap to throw → power meter → toy flies down the lane → lands in a zone → **animal-POV run-up** (footsteps) → animal appears next to the toy → "NEW!" card, $/s, modifiers |
| 5 min | Animals earn $ in your pen → buy the next toy tier (farther + luckier) → train at the gym (Throw Power) |
| Session | Reach the next zone, complete a zone's 10-animal Index → unlock that zone's **contrail** |
| Multi-day | Bigger pen (up to 20), rarer modifiers, rotating exclusive animals, offline earnings (capped 8 h) |

First 20 s: spawn faces the throw line with an arrow; the first throw is free and always lands in zone 1.

## Map (one straight lane, +Z)
Spawn hub at Z=0: player pens (6 plots), Gym, Toy Shop, Sell Shack, Robux Shop stall, Index board.
Throw line at Z=60. Zones are 400-stud bands down the lane:

| # | Zone | Starts at (studs past throw line) | Theme colours |
|---|---|---|---|
| 1 | Backyard Meadow | 0 | grass green, picket fences, flowers |
| 2 | Whispering Woods | 400 | deep green, pines, mushrooms |
| 3 | Sunny Savanna | 800 | gold/orange sand, acacias, rocks |
| 4 | Frosty Tundra | 1200 | white/ice blue, snow pines, ice spikes |
| 5 | Magma Peaks | 1600 | charcoal/orange, lava rivers, obsidian |

Throw distance (diminishing returns, capped by toy range): `dist = min(toyMaxRange, 20 + 118 * (Power * toyMult)^0.163) * meter`.
The map is one straight lane; the curve makes every zone need both training and a better toy.
where `meter` = 0.55 (bad) … 1.0 (perfect). Landing zone = band the toy lands in.

## Animals (10 per zone, 50 total)
Rarity per zone: 4 Common, 2 Uncommon, 2 Rare, 1 Epic, 1 Legendary. Tier weights: Common 62, Uncommon 24, Rare 10, Epic 3.5, Legendary 0.5
(split evenly inside a tier). Luck multiplies the weight of every non-Common tier.
Base $/s scales ×8 per zone (2, 16, 128, 1024, 8192); rarity multipliers 1 / 2 / 4 / 10 / 30.

| Zone | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| Meadow | Bunny, Duckling, Piglet, Lamb | Puppy, Kitten | Goat, Pony | Hedgehog | Golden Retriever |
| Woods | Squirrel, Raccoon, Badger, Owl | Fox, Deer | Boar, Wolf | Moose | Brown Bear |
| Savanna | Meerkat, Warthog, Gazelle, Ostrich | Zebra, Hyena | Giraffe, Rhino | Cheetah | Lion |
| Tundra | Arctic Hare, Penguin, Seal, Snowy Owl | Arctic Fox, Reindeer | Walrus, Husky | Snow Leopard | Polar Bear |
| Magma | Salamander, Ember Gecko, Magma Crab, Fire Bat | Lava Tortoise, Flame Fox | Obsidian Ram, Cinder Wolf | Phoenix | Magma Dragon |

Each animal has an **idle** (breathe, tail wag, head look) and a **move** (4-leg trot / waddle / hop / flap by body type).
Body types: quadruped, biped-bird, hopper, flyer, crawler. Animations are procedural keyframe tables on the model's
Motor6Ds, so they need no uploaded assets.

## Modifiers (rolled independently on every catch)
| Size | Chance | Money ×  | | Decal | Chance | Money × |
|---|---|---|---|---|---|---|
| Normal | 80% | 1 | | None | 75% | 1 |
| Big | 15% | 1.5 | | Silver | 12% | 2 |
| Huge | 4% | 2.5 | | Gold | 7% | 3 |
| Giant | 0.9% | 5 | | Emerald | 3% | 5 |
| Colossal | 0.1% | 10 | | Ruby | 1.6% | 8 |
| | | | | Diamond | 0.9% | 12 |
| | | | | Rainbow | 0.5% | 25 |

Odds are shown in-game (Index → Odds). If the combined modifier chance is rarer than **1 in 10**, the catch gets a
top-of-screen banner ("YOU CAUGHT HUGE RUBY WOLF — 1 in 312"), tiered colours (Lucky / Super Lucky / Insane / Legendary),
and a glowing aura around the animal in the reveal.

## Gym (Throw Power)
Four stations, each with tiered equipment bought with $ (Wood → Iron → Gold → Diamond → Cosmic, 5 tiers):

| Station | Unlock | Power per rep (tier 1) |
|---|---|---|
| Bench Press | free | 1 |
| Dumbbell Curls | $500 | 3 |
| Dip Bars | $25K | 10 |
| Shoulder Press | $1M | 35 |

Tap to rep; a moving "sweet spot" ring gives ×2 on a good-timed tap. Each tier multiplies power per rep ×2.5.
Every station has its own full-body animation (procedural R15). Rep rate is server-capped (≤ 6/s).

## Toys (shop, 10 tiers)
| Tier | Toy | Price | Power mult | Max range | Luck |
|---|---|---|---|---|---|
| 1 | Squeaky Ball | free | 1.0 | 380 | 1.0 |
| 2 | Rubber Bone | $250 | 1.3 | 560 | 1.1 |
| 3 | Rope Tug | $2.5K | 1.6 | 760 | 1.25 |
| 4 | Flying Disc | $20K | 2.0 | 950 | 1.4 |
| 5 | Plush Duck | $150K | 2.5 | 1150 | 1.6 |
| 6 | Chew Ring | $1M | 3.2 | 1350 | 1.85 |
| 7 | Laser Mouse | $8M | 4.0 | 1550 | 2.1 |
| 8 | Golden Bone | $60M | 5.0 | 1750 | 2.5 |
| 9 | Rocket Disc | $450M | 6.5 | 1950 | 3.0 |
| 10 | Galaxy Ball | $3B | 8.0 | 2000 | 4.0 |

## Pen
Starts with 4 slots, max 20. Slot costs grow ×4 per slot (slot 5 = $2K … slot 20 ≈ $2Q) — "very large" increments by design.
Equipped animals stand in the pen with their idle/move loop and earn $/s. Earnings/sec billboard above each pen.
Inventory holds up to 150 animals. Actions: Equip / Unequip / Equip Best / Sell / Lock. The Sell Shack sells every
**unlocked, unequipped** animal at 60 s of its income.

## Contrails
Completing a zone's Index (all 10) unlocks its contrail (Petal, Leaf, Sunbeam, Frost, Ember), equipped from the Index.

## Robux shop (honest)
- Game passes: x2 Cash (permanent), x2 Training (permanent).
- Dev products: Lucky Throw x10 (next throw, 10× luck), Super Lucky Throw x100, 15-min x2 Cash, 15-min x2 Training,
  rotating **Exclusive animals** (3 per update, listed in `Config.Exclusives`, direct purchase, not random).
- Boosts are real timers stored server-side. Popups slide in after a throw at most once every 4 minutes, are dismissible,
  never block the throw button, and never use fake countdowns or guilt copy. Luck boosts link to the odds table.

## Non-negotiables
Server decides money, rolls, ownership and purchases; every remote is validated and rate-limited. PolicyService checked
before showing paid-random-adjacent offers. No off-platform links. Mobile: all buttons ≥ 44 px.

## Balance (sim-tuned 2026-11-24, `python tools/econ_sim.py`)
`src/shared/Config.luau` is the source of truth; the toy/gym tables above show the original draft prices.
Median simulated player (3 taps/s, half PERFECT, alternating gym and throwing, buys best-value upgrade):

| Milestone | Time |
|---|---|
| Zone 2 | 5 min |
| Zone 3 | 47 min |
| Zone 4 | 2.5 h |
| Zone 5 | 8.4 h |
| All 10 toys | ~20 h |
| Pen 18 slots | ~20 h; 20 slots well beyond 25 h |

Before tuning, everything was done in under an hour (all zones in 24 min) because income grew ×12 per zone and
linear distance let Throw Power stop mattering after zone 2.

## Size chain (2026-11-24, replaces the 5-size table above)
Each step earns x1.5 more; the model grows x1.2 per step (pens cap the shown length at 10 studs, income unchanged).

| Size | Chance | 1 in | Money x | Model x |
|---|---|---|---|---|
| Normal | 77.42 % | 1.3 | 1 | 1 |
| Big | 15 % | 7 | 1.5 | 1.2 |
| Large | 4.5 % | 22 | 2.25 | 1.45 |
| Huge | 1.6 % | 63 | 3.38 | 1.75 |
| Colossal | 0.95 % | 105 | 5.06 | 2.1 |
| Gigantic | 0.35 % | 286 | 7.59 | 2.5 |
| Titanic | 0.12 % | 833 | 11.39 | 3 |
| Monstrous | 0.04 % | 2.5K | 17.09 | 3.6 |
| Cosmic | 0.012 % | 8.3K | 25.63 | 4.3 |
| Infinite | 0.008 % | 12.5K | 38.44 | 5.2 |

Old saves migrate (data v2): Huge→Huge, Giant→Colossal, Colossal→Titanic. Economy sim unchanged within noise
(zone 5 ≈ 8.7 h).

## Added from genre videos (2026-11-25)
Source: three TikToks Renat shared (a map-polish prompt, a same-genre trailer, a same-genre reveal clip). We took the
mechanics we lacked, built with our own art:
- **Rarity climb:** after the "???" silhouette, the tier steps up rung by rung (rarity, then size, then mutation) with
  a screen tint, the tier name and its base "1 in N" odds. It only paces the reveal of what the server already
  rolled. Commons and plain catches skip it; repeat catches can still be skipped with a tap.
- **Flight counter:** live distance in metres + the zone name the toy is crossing; pops on each new zone.
- **PERFECT impact:** lightning bolts + a cracked-glass overlay + flash at release on a PERFECT meter hit.
- **Server goal board** (beside the throw pad): every catch in the server counts toward a shared goal
  (25, 60, 120, 200, 300, then +150 each); reaching it gives everyone x2 luck for 5 minutes (stacks by extending).
  `Config.ServerGoal`. Server-side only; clients read workspace attributes.
- **Playtime gifts:** 8 gifts per session at 1/3/5/8/12/16/22/30 minutes (cash scaled to income, x10 Lucky Throws,
  x2 training/money boosts). `Config.Gifts`; the `Gift` remote checks type, rate limit, session time and double claims.
- **Lane edges:** themed clusters packed just inside the fence in every zone (flowers, toadstools, cacti, ice and
  glowing crystals) and denser props on the cliff tiers, so no angle shows bare floor.

## Zones 6-8 (2026-11-26)
Coral Lagoon, Jungle Ruins, Cloud Kingdom: 10 animals each (4/2/2/1/1 by rarity), contrails Bubble / Vine / Starlight.
Toys 11-13 (Comet Bone 2.4 km 4e11, Aurora Ring 2.8 km 4e12, Starlight Ball 3.2 km 4e13); Galaxy Ball range 1,990 m.
Sim: zone 6 ~27 h, zone 7 ~45 h, zone 8 ~57 h.

