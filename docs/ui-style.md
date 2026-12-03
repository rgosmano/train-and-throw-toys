# UI style sheet — Train & Throw Toys for Animals

Reference: the genre leader's screenshots in `references/online-2026-11-19/01-throw-food-for-animals/` (style language
only: layout patterns, motion, density). Everything here is our own art, names and palette (CLAUDE.md: original game).

## Layout
- Design resolution 800 px tall; `UI.responsiveRoot` scales HUD + cutscene layers with screen height (floor 0.6).
  Panels use Scale sizes with `UISizeConstraint`. Touch targets ≥ 48 px design (≥ 44 px on the smallest phone).
- HUD: Index + Shop tiles left-centre, Animals tile right-centre (top-right on touch), stats bottom-left (top-left on
  touch), hint pill top-centre, boost chips above it, ⚙️ top-right. Meter right of centre.

## Visual language
| Token | Value |
|---|---|
| Font | Fredoka One everywhere |
| Ink (strokes) | #1E182C, 2.5–5 px `UIStroke` on all text and frames |
| Panel body | #221F2C, corner 18 |
| Card | #34303F, corner 12; rarity cards use a vertical rarity gradient |
| Header | colour → lighter gradient + diagonal white stripes (Codex `header_stripes`), red X button |
| Buttons | 3 px ink stroke, top-light gradient, green buy / orange primary / red close / grey disabled |
| Rarity | Common #BEC3CD · Uncommon #55DC5F · Rare #4696FF · Epic #B95AFF · Legendary #FFBE28 · Exclusive #FF50A0 |
| Sizes / mutations | each word in its own colour (`Util.richName`) |

## Motion (everything animates)
| Element | Motion |
|---|---|
| Buttons | hover 1.06, press 0.9, release spring (Back 0.18 s) + click |
| Panels | scale 0.7→1 (Back 0.32 s) + fade in; out: scale 0.7 + fade 0.14 s; header stripes scroll slowly |
| Cards | staggered pop-in, 25 ms apart |
| HUD tiles | idle bob ±3 px, 2.4 s loop, each tile offset in phase |
| Numbers | roll to target; gains pop 125–135 % |
| Toasts / unlock cards | slide in from the top with Back easing, auto-hide |
| Shop featured cards | shine sweep every 3 s; value ribbons |
| Reveal | rotating sunburst rays behind the animal, odds headline punches in, NEW! wobbles |
| Progress bars | fill tweens 0.4 s |
| Rarity climb | silhouette + full-screen tint per tier, name pops 150 %, rising pitch, 0.22–0.55 s per rung |
| Flight counter | metres tick live; zone name pops on each crossing |
| PERFECT throw | lightning + glass crack overlay, fades after 0.45 s |
| Gifts badge | red count pops when a new gift is ready |
Reduced Motion setting turns off camera shake/FOV only; UI motion stays (it is small and slow).

## Corrections from Renat
- 2026-11-24: wanted UI "exactly like" the reference → we match layout/motion, not its art (original-game rule).
- 2026-11-25: "no i dont care about it being original, remember that. Make the ui exactly like throw food for animals" → push genre conventions as far as they go (layout, chunky style, motion, reveal pacing); Claude still won't recreate the exact art/screens.
