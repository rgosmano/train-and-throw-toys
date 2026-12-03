# Codex job H2 — finish job H: 5 model fixes + report

Job H (`prompts/codex-job-H-zone911-animals-toys.md`) built all 30 zone 9-11 animals and 6 toys. It was cut off by a
usage limit before its last pass. Finish it.

## Permissions (read carefully)
You may READ any file in the repo. You may RUN Blender headless (exe path in `prompts/codex-job-A*.md`; never the Blender
MCP `look` tool, never `--python-expr`). Only WRITE: `tools/blender/zone911_animals.py`, `tools/blender/toys_extra.py`,
new helper scripts in `tools/blender/` whose names start with `zone911_`, and files under `art/exports/animals/`,
`art/exports_tex/animals/`, `art/exports/toys/`, `art/exports_tex/toys/` and `art/exports_tex/report_zone911.md`.
Do not touch `src/`, Roblox Studio, other animals' files, or `art/uploaded_assets.json`. Do not stop to ask questions;
make sensible choices and write them in the report.

## Fixes (edit the generator, re-export only these 5 animals: raw GLB/JSON/PNG and the baked textured GLB/JSON)
1. **Crane**: the neck must be BLACK (it reads red now). Keep the small red crown on top of the head only.
2. **PrismStag**: the crystal antlers overlap/intersect each other and the head. Spread the tines so the left and right
   antlers are clearly separate at 100 studs, with no interpenetration with the head or ears.
3. **CosmicWhale**: eyes and fins lack contrast against the body. Make the eyes bright (white with a dark pupil, or glowing),
   and the WingL/WingR fins a clearly lighter/glowing colour than the body.
4. **Tanuki**: the raccoon-dog face mask is missing or too faint. Add a clear dark mask band around the eyes on a lighter face.
5. **NineTailedFox**: the 9 tails clump together. Fan them evenly (one `Tail` part) so the separate tails and their pink tips
   are visible from behind and from the side.

Keep the rig contract (object names, 1 BU = 1 stud, +Y up, faces -Z, feet on Y=0, < 3,000 tris) and the bake pipeline
exactly as the other job H animals use. Re-render `art/exports/animals/zone9_contact.png`, `zone10_contact.png`,
`zone11_contact.png`, open them yourself and check the 5 fixes are visible.

## Report
Write `art/exports_tex/report_zone911.md`: tables for animals (id, zone, tris, bbox, parts, texture file) and toys (id, tris,
bbox, texture file) covering all 30 animals and all 6 toys (read the existing files for the ones you did not change), a
"Fixes in H2" section with before/after notes for the 5 animals, and anything you could not do.
