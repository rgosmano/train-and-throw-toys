# Phone performance check — 2026-11-26

Measured in a Studio playtest (client view, standing at the throw pad).

| Measure | Value | Notes |
|---|---|---|
| Map parts (server) | 22,063 | After this afternoon's trim (was 27.3k). |
| Parts streamed in on the client at the pad | **~6,300** | StreamingEnabled, target radius 1,024, min 64, `StreamOutBehavior = Opportunistic`, so a phone holds about a third of the map. Far areas stream in only along a throw (`RequestStreamAroundAsync`). |
| Shadow-casting parts | 10,003 → **4,242** | Flat ground tiles (`Mat`), cliff tops (`Top`) and paths (`Path`) no longer cast shadows; theirs only fell under the floor. Applied to the live map and to `build_world.luau`. |
| Neon parts | 1,026 | Crystals, star lamps, glow bits; cheap. |
| Semi-transparent parts | 6 | Fine. |
| Lights | 0 | Fine. |
| Post effects | Atmosphere, Bloom, DOF, SunRays, ColorCorrection | Roblox scales these down automatically at lower graphics quality on phones. |

## Render cost (measured later with Studio in front, `SceneAnalysisService`)
| View | Triangles | Draw calls |
|---|---|---|
| Pad, looking down the lane | 26.6k | 19 |
| Hub (plots + gym) | 1.3k | 23 |
| High overview over the lane | 25.1k | 14 |
Roblox's rule of thumb is ~800k triangles and ~600 draw calls for 60 fps on most devices, so the plain block map is very
light: Roblox batches identical blocks into very few draw calls. Part count (memory, physics, streaming) matters more than
rendering here.

## Not measured
- **Real frame rate on a phone:** needs a phone. Open the game on one and press Shift+F5, or watch the Roblox menu's performance stats.

## If a phone still struggles
1. The lane floor is 4,680 single tiles. Merging same-colour runs (2-4 tiles per part) would cut ~2,500 parts with a small loss of checker detail.
2. Bamboo stalks are 613 small segments; 2 segments per part halves that.
3. Lower `StreamingTargetRadius` to 768.
