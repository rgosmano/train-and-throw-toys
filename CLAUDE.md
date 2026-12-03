# Train & Throw Toys for Animals — Claude Code project instructions

You are building **Train & Throw Toys for Animals** (folder first called "Build a Football"), a Roblox game, in Roblox
Studio through the Roblox Studio MCP. Design: `docs/GAME_DESIGN.md`; tunables: `src/shared/Config.luau`.

## Who does what
| Job | Who | How |
|---|---|---|
| Improve prompts (art, design, feature specs) | Codex | `/codex:rescue` or the `codex:codex-rescue` agent. Save the improved prompt to `prompts/` |
| Concept / reference images for modelling | Codex | Writes PNGs to `art/concepts/` |
| Blender models | Codex | Headless Blender scripts in `tools/blender/` (reuse `kitlib.py`); GLB/FBX to `art/exports/` |
| Roblox implementation (scripts, import, UI, playtest) | Claude Code | Roblox Studio MCP |

Claude stays in charge: write the brief, hand it to Codex, check what comes back (open the PNGs, check mesh numbers),
then put it into Studio.

**Codex model: always GPT-6.2-Astra on high.** `.codex/config.toml` sets this, and every Codex call must also pass
`--model gpt-6.2-astra --effort high` explicitly (the user asked for this; don't drop or change it).

## Folders
- `references/` — the user's reference images (read-only input)
- `prompts/` — prompts as written, then as improved by Codex
- `art/concepts/` — generated concept images; `art/blender/` — .blend files; `art/exports/` — GLB/FBX for Studio
- `src/` — Luau source (`server/Services`, `client`, `shared`), mirrored into Studio
- `tools/blender/` — Blender build scripts

## Lessons from Steal a Peptide (RenVault)
- **Blender:** never call the Blender MCP `look` tool, which freezes the user's Blender 5.4 Alpha. Prefer headless:
  `blender.exe -b --factory-startup -P script.py`. Exe:
  `%USERPROFILE%\Downloads\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender-5.4.0-alpha+main.f9495703eb0b-windows.amd64-release\blender.exe`.
  Check models by numbers (extents, tri counts) and Cycles PNG renders; do final visual checks in Studio.
- **Studio sync:** there's no Rojo. Edit `src/`, then run `python tools/studio/sync.py` (local MCP client, verifies
  length + Adler-32, skips unchanged files). `python tools/studio/sync.py run <file.luau>` runs a Luau file in Edit mode
  (e.g. `tools/studio/build_world.luau` rebuilds the map). Studio-only test hooks: workspace attributes `Debug`, `DebugUI`. MCP edits live only in the open session,
  so offer to save the place after syncing.
- **Studio captures:** a black `screen_capture` means the place window is hidden or behind a start-page window.
  Mouse input y is offset by the 58px top bar. In `execute_luau`, `require` gives a fresh module copy, not the live one.
- **PowerShell:** script execution is disabled. Call `npm.cmd` / `codex.cmd`, not `npm` / `codex`.

## Non-negotiables (carried over)
1. **Server authority.** Currency, ownership and purchases are decided on the server; validate every RemoteEvent.
2. **Monetization honesty.** Show odds for paid random items and respect `PolicyService`. No fake timers or guilt prompts.
3. **No off-platform links in-game.** Social links go on the experience page only.
4. **Fun before rewards; feel before features.** Use `kid-playtest-sim` after each gameplay phase and
   `game-feel-polish` on core actions.
5. **Original game.** Use the user's own designs and references for inspiration, not copies of an existing game's assets or look.

## Definition of done
Works in a 2-player local server test, no console errors, remotes validated, mobile-tappable (44px+ touch targets).
