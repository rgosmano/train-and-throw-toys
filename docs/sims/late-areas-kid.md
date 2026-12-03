# Kid playtest sim: areas 9-11 + throw cutscene (rewards stripped) — 2026-11-26

**Grounding:** real build. A Studio playtest ran two throws (one to 319 m, then one crossing into a new area), and the
timings are read from `ThrowController.luau`. Studio's 3D view was covered during this run, so the visuals of areas 9-11
and the wind-up shot come from today's earlier play-mode screenshots (see the vault note "Biomes 9-11 and throw cutscene").

**Persona:** Mia, 8, tablet. She skips text and gets bored after ~20 s of nothing. She is a late-game Mia: her throws now reach
Bamboo Grove, Crystal Caverns and the Moon, and she has thrown a few hundred times.

## One throw, moment by moment (late game, ~13 s total)
| Moment | Time | Rating | Why (kid terms) | Fix (mechanic, not reward) |
|---|---|---|---|---|
| Walk on pad, meter starts by itself | 0 s | FUN | "It just goes, I don't have to find a button." | — |
| Tap in the gold, PERFECT lightning | ~1 s | FUN | A timing game, and the screen cracks. | — |
| Wind-up shot: bars slide in, camera swings to the front, big throw | 0.6 s | FUN | "My guy actually throws it now." Short enough to never get old. A skip isn't needed. | — |
| Flight over 11 areas, names pop as it crosses | 3.0–3.4 s | FUN at first, **BORED** after ~50 throws | Same long flight every time; she can't do anything during it. | **Tap to speed up** (×2.5) |
| First toy ever into a new area | once per area | NEUTRAL → should be the best moment | The name pops like any other crossing; nothing says "you've never been here". | **Slow-motion border crossing + "NEW AREA!"** |
| Landing thud + bounce | 0.8 s | FUN | Physical comedy. | — |
| Animal run-up (approach, sniff, sprint, heartbeat) | 3.7 s | FUN for a new species; **BORED** for one she already has in another size or mutation | Exact repeats could already be skipped; "same animal, different size" couldn't, and that's most late catches. | **Tap skips the run-up for any species she already owns** (the reveal still plays) |
| Silhouette "???" then reveal pop | 1–3 s | FUN | Surprise. | — |
| Reveal card, tap to continue | ≥1.2 s | NEUTRAL | Fine, she taps through. | — |
| Animal trots to her pen | 1–2 s | FUN | "It's going home!" | — |
| Dark areas (Caverns, Moon) | — | OK | Retuned earlier today; the crystals and star lamps glow. | — |

## Top 3 fixes (frequency × badness) — all implemented
1. **Tap to skip the run-up for known species** (every late throw): `known = not res.isNew` breaks the run-up loop on tap.
   The reveal is protected by `Throw.skip = false`.
2. **Tap to speed up long flights** (every throw with T ≥ 2 s): progress-based flight, ×2.5 while tapping, with a "Tap to speed up" hint.
3. **New-area moment** (11 times per player, but it's the moment she'd tell people about): the server sends `newZone`; the flight
   drops to 0.3× for 0.9 s at the border, with "NEW AREA!" + area name, a coloured flash and a fanfare.

## Re-run after fixes
| Moment | Before | After |
|---|---|---|
| Long flight, repeat | BORED | FUN: "I can make it go zoom." The zone pops still show, just faster. |
| Run-up, known species | BORED | NEUTRAL→FUN: one tap and she's at the reveal. |
| First flight into a new area | NEUTRAL | FUN: slow motion plus a giant title. |
No high-frequency moment is BORED or CONFUSED. The core verb (tap in the gold → throw → see what comes) is fun without numbers.
