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

Design a bright recreation-yard hub for Train & Throw Toys for Animals. Use a five-cell landscape model sheet on ivory. Give each cell a large front three-quarter orthographic view with small front, side and rear silhouettes. Ground everything on a common baseline. Use broad bevels, thick structural edges, blocky roofs with generous overhangs and limited vertex colours. Put the counter, opening or primary sign on the front. Leave generous human-scale entrances. Add the exact shop name as simple signage.

Animal Pen: show a modular eight-stud cream fence bay, mint rails, central swinging gate and a hanging paw sign. Toy Shop: open teal kiosk with coral and cream striped awning, a giant ball roof finial and shelf toys. Sell Shack: honey timber shed, sloping green roof, slatted counter, coin-stack trade sign. Robux Stall: plum four-post pavilion, golden canopy edging, jewel finial and three display plinths. Index Board: a freestanding open field guide between a pair of wooden feet with page tabs and animal stamps. Keep outlines distinct from across a plaza. Design original architecture without trademark logos.
