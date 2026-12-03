# Codex job G — models for the 30 new animals (zones 6-8)

Original one-line brief (Renat, 2026-11-26): "have codex make models for the new animals"

Game: **Train & Throw Toys for Animals** (Roblox). Three zones were added on 2026-11-26; their 30 animals use crude
part-built fallback rigs in game until these models exist. The world is now a pixel/voxel style (checkered dirt
cliffs with dripping grass, cube trees), so the chunky low-poly "toy block" animals from job A fit it well: keep that
exact style, same proportions logic, same colour treatment. Original designs only.

Read first: `prompts/codex-job-A-animals.md` (rig contract — follow it exactly), `prompts/codex-job-C-bake-textures.md`
(texture baking), `tools/blender/animal_kit.py` (ROSTER line format, PROFILES, `Animal`, `read_spec`, `preview`, `OUT`)
and `tools/blender/exclusive_animals.py` (how to extend the kit with extra animals + custom `markings()`).
The game data for each animal (body type, length in studs, 3 colours, feature flags) is in
`src/shared/Config.luau` under `-- Zone 6 Coral Lagoon`, `-- Zone 7 Jungle Ruins`, `-- Zone 8 Cloud Kingdom`.

## The 30 animals
| Zone | AnimalId (= GLB name) | body | features to show clearly |
|---|---|---|---|
| 6 Coral Lagoon | Crab | crawler | big claws, eye stalks |
| 6 | SeaTurtle | crawler | domed patterned shell, flippers |
| 6 | Pelican | bird | long bill with throat pouch |
| 6 | Flamingo | bird | very long legs and neck, bent bill |
| 6 | Otter | crawler | round ears, thick tail, whiskers |
| 6 | Parrot | bird | red/blue/yellow plumage, crest, hooked beak |
| 6 | SeaLion | crawler | flippers, whiskers, sleek body |
| 6 | Capybara | quad | boxy chunky head, tiny round ears |
| 6 | MantaRay | flyer | wide wing-fins (WingL/WingR), white belly, tail |
| 6 | LagoonSerpent (legendary) | crawler | long segmented sea-serpent, fin crest, glowing accents |
| 7 Jungle Ruins | TreeFrog | hopper | big red eyes, sticky toe pads |
| 7 | Toucan | bird | huge orange beak (must read at 100 studs) |
| 7 | Lemur | quad | ringed black/white tail, round ears |
| 7 | Chameleon | crawler | casque crest, curled tail, turret eyes |
| 7 | Monkey | quad | round ears, light face, long tail |
| 7 | Sloth | crawler | face mask, long claws, sleepy smile |
| 7 | Okapi | quad | striped legs/rump, ossicones, tallish |
| 7 | Gorilla | quad | massive shoulders, silver back |
| 7 | Jaguar | quad | rosette spots |
| 7 | JadeTiger (legendary) | quad | jade green with dark stripes (stripes MUST show), glowing accents |
| 8 Cloud Kingdom | CloudSheep | quad | puffy cloud wool, pastel face |
| 8 | SkyBunny | hopper | long ears, small wings |
| 8 | Hummingbird | bird | tiny, long thin beak, iridescent colours |
| 8 | MoonMoth | flyer | large patterned wings (WingL/WingR), feathery antennae |
| 8 | NimbusFox | quad | pastel fox, big fluffy tail, glowing tips |
| 8 | AuroraOwl | bird | ear tufts, aurora-gradient wings |
| 8 | Griffin | quad | eagle head + beak, lion body, wings |
| 8 | Pegasus | quad | white horse, mane, big feathered wings |
| 8 | Thunderbird | flyer | blue/gold storm bird, crest, lightning marks |
| 8 | CelestialDragon (legendary) | quad | pale lilac dragon, horns, back spikes, wings, star marks |

Lengths and the 3 base colours: take them from Config.Luau (`len`, `c = { main, second, accent }`), scaled like job A
(big animals up to 8 studs, dragon ~10). Legendaries should look clearly more special than commons of the same zone.

## Steps
1. Write `tools/blender/zone678_animals.py`: import from `animal_kit` like `exclusive_animals.py` does, add 30 ROSTER
   lines (with **zone set explicitly to 6/7/8** — `read_spec` derives zone from the line index, so override it), add any
   new PROFILES you need (frog, toucan, flamingo, monkey, sloth, gorilla, griffin, serpent…), and custom `markings()`
   for the features in the table (stripes, spots, rosettes, shell pattern, beaks, wings, crests).
2. Run headless only:
   `& "%USERPROFILE%\Downloads\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender.exe" -b --factory-startup -P tools/blender/zone678_animals.py`
   Never use the Blender MCP `look` tool. Never `--python-expr`.
   Output (vertex-colour, job A contract): `art/exports/animals/<AnimalId>.glb|.json|.png`.
3. Bake textures exactly like job C (reuse `tools/blender/bake_textures.py`; restrict it to these 30 ids) to
   `art/exports_tex/animals/<AnimalId>.glb` with the texture embedded, and copy the `.json` manifests alongside.
4. Contact sheets: `art/exports/animals/zone6_contact.png`, `zone7_contact.png`, `zone8_contact.png` (3/4 view, name
   label under each). **Open each sheet yourself** and fix anything muddy, off-colour, or with a missing feature
   from the table (e.g. Toucan beak, Jade Tiger stripes, Manta wings) before finishing.
5. Verify: re-import 3 of the textured GLBs in a fresh Blender, render them to `art/exports_tex/check_<Id>.png`, open
   them and confirm colours match the vertex-colour previews.

## Constraints
- Rig contract from job A exactly: object names (`Body`, `Head`, `LegFL/FR/BL/BR` or `LegL/LegR`, `WingL/WingR`,
  `Tail`, `EarL/EarR`), 1 BU = 1 stud, +Y up, faces −Z, feet on Y=0, under 3,000 triangles, manifest pivots/colours.
- Do not change the 53 existing animals' files. Work only in `tools/blender/`, `art/` and `prompts/`.
  Do not touch `src/` or Roblox Studio.

## Report back
`art/exports_tex/report_zone678.md`: table of the 30 (id, zone, tris, bbox size, parts list, texture size) and
anything you could not do.
