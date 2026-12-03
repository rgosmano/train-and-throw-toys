# Codex job C — bake colours into textures for Roblox import + 3 exclusive animals

Roblox's GLB importer does not keep vertex colours, so every model you exported (art/exports/animals, toys, gym,
buildings) would arrive grey. Re-export them with the colours baked into an embedded texture:

1. Write `tools/blender/bake_textures.py` (headless, reuse kitlib.py; never use the Blender MCP `look` tool).
   For each GLB in art/exports/{animals,toys,gym,buildings}: import it, give every mesh a UV map (Smart UV Project or
   a per-face flat-colour atlas — flat colours are fine, keep it simple), bake/paint the `Col` vertex colours into ONE
   256×256 (animals, toys) or 512×512 (gym, buildings) PNG per model, assign it as the Base Color of one Principled
   material per model, and export GLB with the texture EMBEDDED to `art/exports_tex/<same subfolder>/<same name>.glb`.
   Keep object names, pivots/origins, scale (1 BU = 1 stud), +Y up, front −Z exactly as they are now.
   Copy each `<Animal>.json` manifest alongside unchanged.
2. Model the 3 exclusive animals from docs/GAME_DESIGN.md / src/shared/Config.luau using the same rig contract as job A
   (`prompts/codex-job-A-animals.md`): CrystalUnicorn (crystal-blue unicorn, pink mane, glowing horn), CosmicCat
   (deep purple cat with star speckles), ThunderPup (yellow puppy with navy lightning marks). Export both the
   vertex-colour version to art/exports/animals/ and the textured one to art/exports_tex/animals/, with JSON manifests
   and preview PNGs, plus `art/exports/animals/exclusives_contact.png`.
3. Verify: re-import 3 random textured GLBs in a fresh Blender and render them (Cycles, material preview of the
   texture) to `art/exports_tex/check_*.png`; open them and confirm the colours match the vertex-colour previews.
4. Report a table (file, tris, texture size, bbox) in `art/exports_tex/report.md`.
Work only in tools/blender/, art/ and prompts/. Do not touch src/ or Roblox Studio.
