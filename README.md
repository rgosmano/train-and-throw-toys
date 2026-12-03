# Train & Throw Toys for Animals (Roblox)

Throw toys down a Giant Toy Box lane, watch through the animal's eyes as it runs to your toy, collect 50 animals across
5 zones, train at the gym to throw farther, and grow a pen of earners. Published place: **107800191194357**
(universe 10778788260).

- Design + balance: [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) · Launch drafts: [docs/LAUNCH_KIT.md](docs/LAUNCH_KIT.md)
- Playtest sims: [docs/sims/](docs/sims/) · Audio provenance: [docs/audio-provenance.csv](docs/audio-provenance.csv)
- Where things stand / what's next: [HANDOFF.md](HANDOFF.md)
- Agent rules: [CLAUDE.md](CLAUDE.md) (Claude Code), [AGENTS.md](AGENTS.md) (Codex — always gpt-6.2-astra, high effort)

## Layout
| Path | What |
|---|---|
| `src/shared/` | `Config` (every tunable number), `Util` (odds, income, distance, formatting), `AnimalRig` (build + animate animals), `PlayerAnim` (procedural R15 throw + lifts) |
| `src/server/` | `init.server.luau` (remotes + wiring) and `Services/`: Data (session-locked saves), Player (plots, income, boosts, friends, daily), Throw, Gym, Animal (pen, sell, index, trails), Shop (toys, pen, Robux), Leaderboard, Analytics |
| `src/client/` | `init.client.luau` and `Controllers/`: UIKit, State, HUD, Panels, ThrowController (meter → flight → animal POV → reveal), GymController, WorldController (pen animals, poses, signs, prompts, nudges, gym tiers, letter culling), AmbienceController (zone particles, petting) |
| `tools/studio/` | `sync.py` (src → Studio), `build_world.luau` (rebuilds the whole map), `upload_assets.py` / `install_assets.py` (Open Cloud upload + clean templates), `tests.luau` (92 unit checks) |
| `tools/econ_sim.py` | Economy simulation that reads Config and prints milestone times |
| `tools/blender/` | Codex's headless Blender kits (animals, toys, gym, buildings, texture bake) |
| `art/` | `concepts/` (Codex sheets), `exports/` (vertex-colour GLBs + renders), `exports_tex/` (textured GLBs that were uploaded), `audio/`, `marketing/`, `uploaded_assets.json` (asset-id ledger) |

## Everyday commands (run from the repo root, Studio open in **Edit** mode)
```powershell
python tools/studio/sync.py
```
```powershell
python tools/studio/sync.py run tools/studio/build_world.luau
```
```powershell
python tools/studio/sync.py run tools/studio/tests.luau
```
```powershell
python tools/econ_sim.py --minutes 1500 --runs 12
```
`sync.py` talks to Studio through `StudioMCP.exe` (no Rojo) and verifies every file by length + Adler-32.
Studio-only test hooks: `workspace:SetAttribute("Debug", "cash 1e6" | "power 5000" | "toy 5" | "luck100")` and
`workspace:SetAttribute("DebugUI", "Index" | "Special" | "Settings" | "Offer Luck10")`.

## Art pipeline
Codex writes prompts → concept sheets → headless Blender GLBs (rig contract in `prompts/codex-job-A-animals.md`),
bakes colours to textures (job C). `upload_assets.py` uploads to Roblox (ledger prevents duplicates; uploads need
the owner's OK), `install_assets.py` inserts each model and fixes the importer's 180° mesh turn. Gotchas are recorded in
the author's private notes.

## Rules that hold everywhere
Server decides money, rolls, ownership and purchases; every remote is type-checked and rate-limited. Odds are always
visible; luck products respect `PolicyService`. No off-platform links in game. Touch targets ≥ 44 px.

## Assets

Binary art (Blender sources, GLB exports, concept renders, audio) is not included in this repository. docs/audio-provenance.csv records how the audio was generated.
