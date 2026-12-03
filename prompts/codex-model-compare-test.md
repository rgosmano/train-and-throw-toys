# Codex model comparison test — one animal, two models

Original request (Renat, 2026-11-26): "as a test can you build a model later with 6.2 sol high and one with 6.2 astra
high and show me the differences"

The same brief is given to two Codex runs (gpt-6.2-sol high and gpt-6.2-astra high). Each run writes ONLY into its own
folder, given in the task message as `<OUT>` (e.g. `art/compare/sol/`) and its own script `<SCRIPT>`
(e.g. `tools/blender/compare_sol.py`). Do not read or edit the other run's folder or script, and do not change any
other file in the repo.

## Make this animal: **Axolotl** (test only, not in the game yet)
- Body type `crawler`, ~3 studs long. Chunky low-poly "toy block" style exactly like the job A animals (see
  `prompts/codex-job-A-animals.md` and `tools/blender/animal_kit.py`); original design.
- Colours: soft pink body `FFA8C8`, lighter belly `FFD6E4`, magenta gills `E0407A`, dark eyes `302838`.
- Must read clearly at 100 studs: three feathery gill stalks on each side of the head, wide smiling face, small
  stubby legs, a flat paddle tail with a fin ridge.

## Steps
1. Write `<SCRIPT>` that reuses `tools/blender/animal_kit.py` (import `Animal`, `read_spec`, etc. as
   `tools/blender/exclusive_animals.py` does; do not modify animal_kit.py). Add the Axolotl with custom `markings()`.
2. Run headless only:
   `& "%USERPROFILE%\Downloads\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender.exe" -b --factory-startup -P <SCRIPT>`
   Never use the Blender MCP `look` tool.
3. Export to `<OUT>`: `Axolotl.glb` (job A rig contract: object names `Body`, `Head`, `LegFL/FR/BL/BR`, `Tail`, …;
   1 BU = 1 stud, +Y up, faces −Z, feet on Y=0, under 3,000 tris, vertex colour `Col`), `Axolotl.json` manifest,
   and renders `Axolotl_34.png` (3/4 front view), `Axolotl_side.png`, `Axolotl_top.png` — Cycles CPU, 768px,
   same camera distance for all, plain light-grey background.
4. Open your renders yourself and improve the model until it looks good, but stop after at most 3 rounds.
5. Write `<OUT>/notes.md`: triangle count, bounding box, part list, number of revision rounds, what you changed each
   round, and one paragraph on design choices.
