# Codex job H — 30 animals for zones 9-11 + 6 toy models

Original brief (Renat, 2026-11-26): "have codex make models for the 15 new toys, 3 more new biomes" — clarified to the
6 toys that have no model (3 from the last batch + 3 for the new biomes) and the 30 animals of the 3 new biomes.

Use exactly the same style and pipeline as job G (`prompts/codex-job-G-zone678-animals.md` — read it, and the job A/C
briefs it references). The world is pixel/voxel; the chunky low-poly toy-block animals fit it. Original designs only.

## Permissions (read carefully)
You may READ any file in the repo and import any existing script in `tools/blender/` (e.g. `animal_kit.py`,
`zone678_animals.py`, `toy_kit.py`, `prop_kit_common.py`, `bake_textures.py`). Only WRITE: new scripts in
`tools/blender/` named in this brief, and new files under `art/`. Do not modify existing exported models, `src/`, or
Roblox Studio. Do not stop to ask questions; make sensible choices and note them in the report.

## Part 1 — 30 animals (`tools/blender/zone911_animals.py`, zone set explicitly to 9/10/11)
Data (body type, `len`, 3 colours `c`, feature flags `f`) is in `src/shared/Config.luau` under `-- Zone 9 Bamboo Grove`,
`-- Zone 10 Crystal Caverns`, `-- Zone 11 Starlight Moon`.
| Zone | AnimalId | must read at 100 studs |
|---|---|---|
| 9 Bamboo Grove | RedPanda | rust fur, ringed tail, white face marks |
| 9 | Crane | white body, black neck, red crown, long legs |
| 9 | Tanuki | raccoon-dog mask, round belly, bushy tail |
| 9 | Pangolin | overlapping scale plates |
| 9 | GiantPanda | black eye patches, ears, legs; chunky |
| 9 | SnowMonkey | fluffy grey fur, pink face |
| 9 | Peacock | huge fanned tail with eye spots (Tail part) |
| 9 | GoldenTakin | golden shaggy coat, curved horns |
| 9 | Kirin (epic) | golden scaled deer-dragon, single horn, teal mane, glow |
| 9 | NineTailedFox (legendary) | white fox, pink tips, a fan of 9 tails (one Tail part), glow |
| 10 Crystal Caverns | GemBeetle | jewel shell |
| 10 | CaveMole | pink star nose, big digging claws |
| 10 | CaveBat | purple, big ears, wings |
| 10 | Axolotl | pink, 3 gill fronds per side, paddle tail (a test version exists at `art/compare/astra/` — you may reuse its design) |
| 10 | QuartzTortoise | shell of crystal points |
| 10 | CrystalFox | ice-blue faceted fox |
| 10 | AmethystRam | purple crystal curled horns, wool |
| 10 | GlowSalamander | dark body with glowing spots |
| 10 | GeodeBear (epic) | rocky bear with crystal spikes on back |
| 10 | PrismStag (legendary) | pale stag with big crystal antlers, glow |
| 11 Starlight Moon | MoonRabbit | white rabbit, long ears, crescent mark |
| 11 | StardustKitten | navy kitten with gold star specks |
| 11 | AstroPup | puppy in a little space helmet / suit |
| 11 | CometChick | yellow chick with a comet-tail crest |
| 11 | OrbitOwl | purple owl with a ring/halo around it |
| 11 | NebulaJelly | floating jellyfish-like flyer, tentacles |
| 11 | CometFox | blue fox with a comet-flame tail |
| 11 | LunarDeer | silver deer, crescent antlers |
| 11 | GalaxyWolf (epic) | dark wolf, galaxy specks, glow |
| 11 | CosmicWhale (legendary) | big flying whale, star specks, glowing fins (WingL/WingR) |

Outputs exactly like job G: `art/exports/animals/<Id>.glb|.json|.png`, textured `art/exports_tex/animals/<Id>.glb`
(+ `.json`), contact sheets `art/exports/animals/zone9_contact.png`, `zone10_contact.png`, `zone11_contact.png`.
Open each sheet yourself and fix anything weak before finishing.

## Part 2 — 6 toy models (`tools/blender/toys_extra.py`, reuse `toy_kit.py` / `prop_kit_common.py` conventions)
Match the existing toy GLBs in `art/exports/toys/` (scale, pivot, orientation, colour treatment, ~hand-sized).
Toy ids/colours from Config.Toys:
| ToyId | design |
|---|---|
| CometBone | a dog bone made of icy-blue comet rock with a little sparkle trail fin |
| AuroraRing | a chew ring with a green-to-purple aurora gradient band |
| StarlightBall | a golden ball with star cut-outs / star studs |
| BambooBoomerang | a bamboo-segment boomerang with a pink blossom |
| PrismOrb | a faceted crystal orb, purple/cyan |
| MoonRocket | a small toy rocket, pink/white with a crescent-moon fin |
Export `art/exports/toys/<ToyId>.glb` + preview PNG, then bake to `art/exports_tex/toys/<ToyId>.glb` exactly like the
other toys, and a contact sheet `art/exports/toys/extra_contact.png`.

## Constraints
- Rig contract from job A for animals (object names, 1 BU = 1 stud, +Y up, faces −Z, feet on Y=0, < 3,000 tris).
- Toys < 1,500 tris each.
- Run Blender headless only (exe path in job A brief). Never the Blender MCP `look` tool. Never `--python-expr`.

## Report
`art/exports_tex/report_zone911.md`: tables for animals (id, zone, tris, bbox, parts, texture) and toys (id, tris,
bbox, texture), plus anything you could not do.
