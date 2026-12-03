# Codex job B — props, gym, toys, UI art (prompts → concepts → Blender)

Game: **Train & Throw Toys for Animals** (Roblox). Read `docs/GAME_DESIGN.md` first and the reference screenshots in
`references/online-2026-11-19/01-throw-food-for-animals/` (chunky voxel world, bright saturated UI with thick dark
outlines, purple/orange panel headers, big rounded buttons). Make it ORIGINAL: same energy, our own designs.

## Step 1 — improve the prompts (save to `prompts/`)
Write improved image prompts (original brief at top, improved below) for: `prompts/toys.md`, `prompts/gym.md`,
`prompts/buildings.md` (pen, toy shop, sell shack, robux shop stall, index board), `prompts/zones.md` (props per zone),
`prompts/ui.md` (HUD icons + rarity banner styles + popup frames + logo/thumbnail).

## Step 2 — concept images (PNG, `art/concepts/`)
- `toys_sheet.png` — the 10 toys in GAME_DESIGN.md, each a distinct silhouette, tier colour ramp.
- `gym_sheet.png` — bench press, dumbbell rack, dip bars, shoulder press machine, each in 5 material tiers
  (Wood, Iron, Gold, Diamond, Cosmic).
- `buildings_sheet.png` — animal pen (fence + gate + sign), Toy Shop, Sell Shack, Robux shop stall, Index board.
- `zones_sheet.png` — 3–4 hero props per zone (Meadow, Woods, Savanna, Tundra, Magma).
- `ui_sheet.png` — icon set (Shop, Animals, Index, Gym, Boosts, Gift, Cash, Power, Luck), rarity banner styles
  (Lucky / Super Lucky / Insane / Legendary), popup frame, and a game logo.
Open every PNG yourself; regenerate anything muddy or off-style.

## Step 3 — Blender (headless only, reuse `tools/blender/kitlib.py`)
Exe: `& "%USERPROFILE%\Downloads\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender.exe" -b --factory-startup -P tools/blender/<script>.py`
Never use the Blender MCP `look` tool; never `--python-expr`.
Contract: 1 BU = 1 stud, +Y up, front faces −Z, base on Y=0, vertex-colour attribute `Col`, < 5k tris per object.
- `tools/blender/toy_kit.py` → `art/exports/toys/<ToyId>.glb` (ToyIds: SqueakyBall, RubberBone, RopeTug, FlyingDisc,
  PlushDuck, ChewRing, LaserMouse, GoldenBone, RocketDisc, GalaxyBall), each ~1–1.5 studs.
- `tools/blender/gym_kit.py` → `art/exports/gym/<Station>_<Tier>.glb` (Station: BenchPress, Dumbbells, DipBars,
  ShoulderPress; Tier: Wood, Iron, Gold, Diamond, Cosmic). Bench ~7 studs long, character is ~5 studs tall (R15).
  Make the bar/dumbbell a SEPARATE object named `Bar` / `DumbbellL` / `DumbbellR` so the game can attach it to hands.
- `tools/blender/building_kit.py` → `art/exports/buildings/<Name>.glb` (PenFence segment 8 studs, PenGate, ToyShop,
  SellShack, RobuxStall, IndexBoard).
- UI: render 256×256 transparent PNG icons to `art/exports/ui/` for every icon in the ui sheet (Cycles or 2D, your call).
Render a preview PNG next to each GLB and report bbox + tri count per file in a table.

---

## Improved image prompt

Create a landscape industrial-design board for Train & Throw Toys for Animals. Arrange precisely ten isolated miniatures in two rows of five on warm ivory. Label each figure with its name. Show the rounded front three-quarter view at consistent hand-held scale, with small plain front, side and back drawings along each figure's baseline. Make the silhouettes recognizable in flight at 48 px. Use broad, matte facets, clean seams and one clear feature colour per toy.

In reading order: Squeaky Ball, a coral sphere with a cream seam and recessed squeaker. Rubber Bone, a mint dog bone with four soft knuckles and a ribbed grip. Rope Tug, a golden braided oval with a coral binding and forked tassel. Flying Disc, a sky-blue saucer with a stepped rim and a coral hub. Plush Duck, a butter-yellow, forward-facing stuffed duck with orange bill and wing patches. Chew Ring, a teal open hoop with alternating grip pads. Laser Mouse, a lilac clockwork mouse with round ears, red lens nose and bent cord tail. Golden Bone, a faceted gold bone with a dark plum grip and an inset turquoise jewel. Rocket Disc, a midnight saucer with three coral swept fins and three amber exhaust tips. Galaxy Ball, an indigo planet with a tilted mint orbit and golden stars. Give each a distinct surface treatment that translates into vertex-coloured mesh.
