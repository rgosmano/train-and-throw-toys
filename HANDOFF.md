# Handoff — 2026-11-26

## State
Full game loop works in the published place (107800191194357) when Studio's open session is saved:
throw → animal-POV reveal → pen income → gym (4 lifts × 5 tiers, per-player tier visuals) → toys (10) → index +
contrails → sell/lock → Robux shop (Studio test grants) → leaderboards, settings, onboarding nudges, daily gift,
Zone of the Day, friends bonus, throw races, zone ambience, petting. 94 Codex assets uploaded + installed
(`art/uploaded_assets.json`), 9 UI icons uploaded. 92/92 unit tests pass; no console errors in playtests.
Economy (sim): zone 2 at 5 min, zone 5 at 8.8 h, all toys ~21 h.

- Animated UI pass (2026-11-25): UIKit motion helpers (bob, wobble, shine, staggerIn, progressBar, sunburst), panel
  backdrop, unlock slide-in cards, gym tier bar, reveal sunburst. Style rules in `docs/ui-style.md`. Logic checked over
  MCP and on screen (PC + iPhone 7). Panels now sit in a screen-height scaler (floor 0.75) like the HUD; Index cells
  size from the grid width. Client tweens freeze while the Studio window is hidden.

- Genre-video features (2026-11-25): rarity-climb reveal, flight distance counter, PERFECT crack, server goal board
  (EventService + `Config.ServerGoal`), playtime Gifts (`Gift` remote + `Config.Gifts`), themed lane-edge dressing
  (world rebuilt). 95/95 tests. Studio debug: `Debug = "perfect 1"` forces PERFECT throws. Screenshot pass done:
  edge clusters scaled 1.8-2.6x, per-zone sky mood (AmbienceController MOODS), goal board on the hub path.

- Smoother animation + zones 6-8 (2026-11-26): Catmull-Rom throw sampling, pose blend in/out (PlayerAnim.weight),
  real frame times in cutscenes, eased gaits/walkers; Coral Lagoon, Jungle Ruins, Cloud Kingdom (30 animals, 3 toys).
  112/112 tests. Map ~19.9k parts (upper cliff tiers use 2x-wide pixels): test frame rate on a phone. New animals have
  no Codex meshes yet (part-built rigs).

- Biomes 9-11 + throw cutscene (2026-11-26): Bamboo Grove / Crystal Caverns / Starlight Moon (30 animals, toys 14-16),
  Throw.windupShot cutscene, Codex v2 throw (1.5 s, release 0.567). Fixed: RequestStreamAroundAsync for far landings,
  PBR->TextureID for glowing imports. Codex job H (36 models) exported but not uploaded; 5 flagged fixes pending after the
  Codex usage limit resets (Nov 27 00:57). 127/127 tests. Map ~27k parts.

- Polish + checks (2026-11-26, evening): Index tabs scroll, map trimmed to ~22k parts, moods retuned, exclusives scale with
  the furthest area (`exMult`, `rec.ez`). Sims (`docs/sims/late-areas-*.md`) gave: tap skips the run-up for species you own,
  tap speeds up long flights, slow-motion "NEW AREA!" on the first flight into an area (`newZone`), and friends' catches pop
  out beside them with a name tag (`Caught` remote). Security pass (`docs/security-checklist.md`): gift session survives
  quick rejoins (`d.gifts`), RichText names escaped. Phone check (`docs/perf-phone.md`): ~6.3k parts streamed at the pad,
  shadow casters 10k -> 4.2k. 133/133 tests. Not yet seen on screen: the NEW AREA title, friend name tags (needs 2 players).

- Game feel pass (2026-11-26, night): camera glides back after reveals (`handBack`), cutscenes hide touch controls,
  PERFECT streak ladder + flames, flight camera collision, eased walk-to-pen, goal fireworks, gym 3/4 camera + combo +
  fixed ring pulse, station signs hide up close. Fixed: far landings showed void (sequential `RequestStreamAroundAsync`
  loader) and 4,400 m throws landed in the end wall (`landZ` clamp). Layout: meter PERFECT tag above the meter, cards higher,
  touch stats 0.8. Render: ~27k tris / ~20 draw calls. 133/133 tests.

- Models complete (2026-11-27): Codex H2 fixed the 5 flagged zone 9-11 animals; I2 polished the throw (same timing,
  `art/anim/throw_v2a.json` kept). All 36 uploaded + installed; every animal and toy in Config now has a Codex model
  (new test). 134/134 tests.

- Wildlife + landing detail (2026-11-27): `WildlifeController` puts 4 of each area's own animals (r<=3) on the tier-1
  ledges of the 3 nearest areas (2.4x, avoid ledge trees, react to landings, idle hops). Toy shadow, landing shockwave
  ring, spin-keeping bounces, speed-up FOV, pen idle hops. 134/134 tests.

- Polish pass 2 (2026-11-27): block-built flying critters per area (WildlifeController `KINDS`), reveal joy hops (+spin
  for rare/lucky), per-toy flight styles (`STYLE`: roll/disc/boomerang/rocket/tumble). ~36.6k tris / 45 draws at the pad.

- Polish pass 3 (2026-11-27): `penDecor` (kennel/trough/hay/trees outside the fence; bowls/tufts/flowers inside) and hub
  dressing (lamps, planters, ball statue, fountain) in `build_world.luau`; world rebuilt (~22.4k parts). 134/134 tests.

- Admin panel (2026-11-27): `AdminService` + `Admin` remote + `buildAdmin` panel + 🛠️ HUD button (IsAdmin attribute).
  Admins: `Config.AdminIds`, game owner, Studio tests. Commands: cash, power, toys, luck, boost, animal, zone, serverLuck,
  perfect. Also footstep dust and pen sign paw emblems; world rebuilt. 135/135 tests.

- Polish review video fixes (2026-11-27): chevron guide trail + 4-word hints, real shine (gradient glint + sparkle), click
  pop/shake, error toast reaction, z-fighting scan + fixes (`tools/studio/zfight_scan.luau`), all emojis replaced by
  `UI.iconImage` keys. Codex job J made 14 icons in `art/exports/ui/`; uploaded 2026-11-28 and wired into `Config.UIIcons`.

- Reveal escalation (2026-11-27, from the "first throw btw" video): live 1-in-N counter + tier words (TIERS), silhouette
  grows per size step with camera pull-back, mutation tint, spinning rune circle, dark sky + lightning (1K+), light pillars
  (10K+), swirl rings (100K+), confetti (1M+), typewriter name. All FX cleaned with the reveal.

- Money tricks video (2026-11-27): cash packs CashS/M/L (kind "cash", minutes of income, exact amount shown), rare
  "Need cash?" offer after a real failed spend (5 min cooldown), free stay reward (x10 Lucky Throw) on opening the Roblox
  menu after 3+ min, once per session (`Stay` remote). Product ids still 0: Renat creates them on Roblox.

- Area landmarks (2026-11-27, from the map tutorial video): Codex concepts (job K) -> `tools/studio/landmarks.luau` (one
  part-built landmark per area, 2.2x, plateau, alternating sides; `--@include` in build_world). Spinner tag for the windmill
  and the radar dish. World rebuilt (~22.9k parts).

- 3D buttons + shop FX (2026-11-28, videos 5-6): `UI.button` is now a 3D face-over-base button (press sink, highlight, hover
  glint, `UI.burst` click sparkles); shop ribbon headers, ray-backed art squares, BEST VALUE, `UI.slashWipe` on open,
  `Purchased` remote + `Panels.purchased` splash with flying coins. Shop animal previews not yet checked on screen.

## Next, in order
1. **Renat:** save the place in Studio (MCP edits only live in the open session).
2. **Renat:** set Max Players to 6 (6 pens) in Game Settings → Places.
3. ✅ Done 2026-11-25: Codex job D art (14 textures, 25 props, banners, lucky paw, stripes, meter frame) uploaded,
   installed, wired via `tools/wire_art_ids.py`, world rebuilt (SurfaceGuis 1,226 → 30). Job E store art is in
   `art/marketing/` (icon_512/150 + 4 thumbnails) — **Renat uploads these on the experience page himself.**
4. **Renat decides:** create the 2 passes + 7 products (roblox-monetization-setup), put ids in Config.
5. 2-player Local Server test (races, friends bonus, pens, leaderboards) — can't be driven over MCP.
6. Background music (roblox-audio) — needs Renat's OK to upload.

## Known limits
- Roblox only draws so many SurfaceGuis: letters now use Codex Textures (30 SurfaceGuis left); the client culling in
  WorldController stays as a safety net for the gate blocks.
- Studio: DataStores are blocked until "Enable Studio Access to API Services" is on, so saves/leaderboards use
  session data in Studio (by design).
- The Studio plugin caches `require`d modules between runs; tests and the world builder load fresh clones.
- graphify's parser only partly maps Luau files with type annotations (graph in `graphify-out/`, vault copy in
  `RenVault/Graphify/throw a football`).
- Avatars on the published place use **AnimationConstraint** joints, not Motor6D. `PlayerAnim` handles both; any new
  pose code must too. The throw is Codex's Blender animation (`art/anim/throw.json` -> `tools/anim_to_luau.py` ->
  `src/shared/ThrowAnimData.luau`); Studio hook `workspace:SetAttribute("DebugThrowAt", 0.44)` freezes a frame.
