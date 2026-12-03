# Codex job D — "Giant Toy Box" world art + UI pieces

Game: Train & Throw Toys for Animals (read docs/GAME_DESIGN.md). The map is one long lane with 5 zones. We want the
same LEVEL OF DETAIL as the reference screenshots in `references/online-2026-11-19/01-throw-food-for-animals/`
(dense tiled ground with embossed detail on every tile, very tall stepped cliff walls, overhanging caps, props on the
clifftops, clouds) but with our OWN theme: **the whole world is built from giant toys** — foam play-mat floors,
stacked wooden alphabet-block cliffs, crayon fences, toy trees. Do NOT copy the reference's studded voxel look,
dirt/grass blocks, clover, or UI art; take only the density and readability.

Zone palettes: 1 Backyard Meadow (greens, pastel blocks), 2 Whispering Woods (deep greens, craft-paper/cardboard),
3 Sunny Savanna (sand/orange, sandbox), 4 Frosty Tundra (white/ice blue, cotton + ice cubes),
5 Magma Peaks (charcoal + orange play-dough lava).

## Step 1 — improve prompts → `prompts/toybox-world.md` (original brief on top, improved below)

## Step 2 — seamless TILEABLE textures, GRAYSCALE so the game can tint them (Texture.Color3)
512×512 PNG, light values (mostly 170–255) so tints stay bright, `art/exports/textures/`:
- `playmat_a.png`, `playmat_b.png`, `playmat_c.png` — one foam play-mat tile each: interlocking puzzle edges around
  the border, an embossed shape in the middle (a: circle, b: star, c: paw print). Soft bevel shading.
- `block_A.png` … `block_H.png` — wooden toy-block faces: raised rounded border + one big embossed letter
  (A,B,C,D,E,F,G,H). `block_plain.png` — same border, no letter (for block sides).
- `felt.png` — soft felt/fabric cap texture (for the top caps of the cliff blocks).
- `crayon.png` — wax crayon wrapper stripes (for fences).
Open them, tile each 2×2 yourself to check the seams are invisible, fix any that aren't.

## Step 3 — toy props (headless Blender, reuse kitlib.py, never the MCP `look` tool)
Contract as before: 1 BU = 1 stud, +Y up, front −Z, base on Y=0, colours BAKED into one embedded texture per GLB
(see `tools/blender/bake_textures.py`), under 5k tris. Export to `art/exports_tex/props/<Name>.glb` + preview PNG.
Sizes are "giant toys" next to a 5-stud character:
- Shared: `GiantCrayon` (12 tall, lying or standing variants ok), `RubberDuck` (6), `SpinningTop` (5),
  `StackingRings` (8), `ToyBlockStack` (3 blocks, 9 tall), `Marble` (3, glossy), `PegTree` (wooden toy tree, 14 tall),
  `LollipopTree` (12 tall), `Cloud` (flat cartoon cotton cloud, 30 wide), `ZoneGate` (toy-box lid arch, 90 wide,
  30 tall, front panel left blank for a sign).
- Per zone (3 each): Meadow `FlowerPinwheel`, `PicnicBasket`, `WateringCan`; Woods `CardboardPine` (16 tall),
  `ToadstoolStool`, `AcornPlush`; Savanna `SandPail`, `SandCastle`, `CardboardAcacia` (14 tall); Tundra
  `IceCubeStack`, `SnowGlobe`, `CottonPine` (14 tall); Magma `PlayDoughVolcano` (20 tall), `CrayonSpike`,
  `LavaLamp`.
Render a contact sheet `art/exports_tex/props/props_contact.png`; open it and fix anything that reads badly.

## Step 4 — UI pieces (PNG, transparent background, `art/exports/ui/`)
- `banner_lucky.png`, `banner_superlucky.png`, `banner_insane.png`, `banner_legendary.png` — tilted ribbon tags
  with the text baked in, chunky outlined lettering, our own style (from art/concepts/ui_sheet.png), 512×160.
- `lucky_paw.png` — our luck mascot icon (a golden paw with sparkles), 256×256 (replaces any clover idea).
- `header_stripes.png` — 256×64 white diagonal stripes on transparent (used over panel header gradients).
- `meter_frame.png` — 128×512 vertical meter frame with 8 segment ticks, transparent inside.
Open each and check legibility at 50 % size.

Report a table of every file (size, tris for GLBs) in `art/exports_tex/props/report.md`.
Work only in prompts/, art/ and tools/blender/. Do not touch src/ or Roblox Studio.
