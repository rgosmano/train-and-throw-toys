# Codex job A — animal art (prompts → concept sheets → Blender models)

Game: **Train & Throw Toys for Animals** (Roblox). Read `docs/GAME_DESIGN.md` first, then look at the reference
screenshots in `references/online-2026-11-19/01-throw-food-for-animals/` (blocky, chunky, bright, toy-like voxel animals;
saturated colours; readable silhouettes). Make it ORIGINAL: same chunky-toy feel, but our own designs, no copying.

## Step 1 — improve the prompts (save to `prompts/`)
For each of the 5 zones write an image prompt for a model-sheet of its 10 animals (see the table in GAME_DESIGN.md).
Save the original one-line brief at the top of `prompts/animals-<zone>.md` and your improved prompt below it.
Style keywords to keep: chunky low-poly "toy block" animals, 1-2 stud bevels, flat colours (3-5 per animal), big heads
(~35% of body), big friendly eyes, readable from 100 studs away, front + side + back views, plain light-grey background.

## Step 2 — concept images (PNG, `art/concepts/animals/`)
One model sheet per zone: `zone1_meadow_sheet.png` … `zone5_magma_sheet.png` (all 10 animals, each with front + side view,
name label under each). Open each PNG yourself and regenerate any that are muddy, cropped or off-style.
If you cannot generate images, render the Step-3 Blender models into these sheets instead (Cycles, 3/4 view + side view).

## Step 3 — Blender models (headless only)
Write `tools/blender/animal_kit.py` (reuse `tools/blender/kitlib.py`; parametric builder + a data table of 50 animals)
and run it headless:
`& "%USERPROFILE%\Downloads\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender.exe" -b --factory-startup -P tools/blender/animal_kit.py`
Never use the Blender MCP `look` tool. Never `--python-expr`.

**Rig contract (Claude assembles these in Roblox with Motor6Ds, so follow it exactly):**
- 1 Blender unit = 1 Roblox stud. +Y up in the exported GLB (Roblox), animal faces −Z (Roblox forward). Feet on Y=0.
- Size: common critters 2.5–4 studs long, big animals (bear, giraffe, elephant-size) up to 8 studs, dragon 10.
- One GLB per animal: `art/exports/animals/<AnimalId>.glb` (AnimalId = PascalCase, no spaces, e.g. `GoldenRetriever`).
- Separate rigid mesh objects, named exactly: `Body`, `Head`, `LegFL`, `LegFR`, `LegBL`, `LegBR` (quadrupeds),
  `LegL`, `LegR` (birds/bipeds), `WingL`, `WingR` (flyers/birds), `Tail` (if any), `EarL`, `EarR` (if floppy/separate).
  No armature, no modifiers left unapplied, no materials needed.
- Colour: give every mesh a vertex-colour attribute named `Col` (flat colours per face). ALSO write the per-part main
  colour into the manifest so the game can tint/override (gold, silver, rainbow decals recolour everything).
- Each animal gets `art/exports/animals/<AnimalId>.json`:
  `{ "id":"Bunny", "zone":1, "bodyType":"hopper|quad|bird|flyer|crawler", "size":[x,y,z],
     "parts": { "Head": {"pivot":[x,y,z], "color":[r,g,b]}, "LegFL": {"pivot":[x,y,z], ...}, ... } }`
  where `pivot` is the joint position in studs (hip for legs, neck for head, tail root, shoulder for wings).
- Under 3,000 triangles per animal total.
- Render a preview PNG next to each GLB (`<AnimalId>.png`, Cycles CPU, 512px, 3/4 view) and a contact sheet per zone
  `art/exports/animals/zone<N>_contact.png`. Open the contact sheets yourself and fix anything that reads badly.

## Report back
Table of the 50 animals: id, tri count, bbox size, parts list. List anything you could not do.
