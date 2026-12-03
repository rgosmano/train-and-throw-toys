# Train & Throw Toys for Animals — notes for Codex

Claude Code is the lead on this Roblox game and hands you three kinds of work:

1. **Prompt improvement.** Rewrite the brief you're given into a sharper, more specific prompt. Save it to `prompts/<name>.md`,
   keeping the original at the top and the improved version below it.
2. **Concept images.** Generate detailed images for modelling (front/side/back views on plain backgrounds, clear
   silhouettes, Roblox-friendly low-poly stylised look). Save PNGs to `art/concepts/`.
3. **Blender models.** Write a Python script in `tools/blender/` (reuse `tools/blender/kitlib.py`) and run Blender headless:
   `& "%USERPROFILE%\Downloads\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender.exe" -b --factory-startup -P tools/blender/<script>.py`
   Export GLB/FBX to `art/exports/`, save the .blend to `art/blender/`, and render a preview PNG next to the export.
   Report bounding-box size and triangle count. Keep meshes under 10k tris per part (Roblox MeshPart limit is 20k).

Rules:
- Don't touch `src/` or Roblox Studio; Claude Code handles implementation.
- Never use the Blender MCP `look` tool (it freezes this Blender build). Use `-P script.py`, not `--python-expr`.
- PowerShell script execution is disabled here: call `npm.cmd` / `codex.cmd`.
- `references/` holds the user's reference images: read them, don't modify them.
- Make it original: take inspiration from the references, don't copy another game's assets or look.
