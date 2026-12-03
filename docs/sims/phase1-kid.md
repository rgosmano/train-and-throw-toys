# Kid playtest sim — phase 1 (core loop), 2026-11-23

Grounded in the Studio playtests of this session (throw → POV run-up → reveal, bench press, pen, HUD), with money,
odds and rarity labels mentally stripped. Persona: Mia, 8, tablet, skips text, bored after ~20 s of nothing.

| Moment | Rating | Why (Mia) | Fix (mechanic, not reward) |
|---|---|---|---|
| Spawn facing the yellow pad + "THROW HERE" | FUN | "I know what to do!" Big yellow circle, arrows | — |
| Meter, tap to throw | FUN | Timing game, PERFECT feels good | — |
| Toy flies (early game, ~40 studs) | NEUTRAL | Short flight, over fast | Grows naturally with power; bounce + roll on landing already there |
| Animal-eye run-up | FUN | "Who's coming?!" footsteps, mystery | — |
| Reveal: animal pops in, trots, idles | FUN | Cute, sparkles on rare ones | — |
| Back at the pad, new animal gone | CONFUSED | "Where did my bunny go?" Pen is behind her, out of view | **The caught animal trots past you toward your pen** |
| Same common animal for the 5th time, full 10 s show | BORED | "I already have a bunny, let me throw!" | **Short show + tap-to-skip for repeats** |
| Gym: tap LIFT, bar moves | FUN for ~30 s, then NEUTRAL | Ring timing is a little game, but nothing about *me* changes | **Your avatar visibly bulks up as Throw Power grows** |
| Animals menu, many buttons | NEUTRAL | Reads slowly; EQUIP BEST saves her | Auto-equip into free slots already happens |
| Sell Shack prompt + confirm | NEUTRAL | One tap, clear | — |

**Top 3 fixes** (frequency × badness): 1) short, skippable repeat reveals (every throw), 2) new animal walks to your pen
past you (every catch), 3) avatar bulks up with power (every gym session). All three implemented this session.

## Re-run after fixes
| Moment | Rating | Why |
|---|---|---|
| Repeat common catch | NEUTRAL→FUN | ~4 s total, tap skips the run-up; new/rare catches keep the full show |
| After a catch | FUN | "Bunny is following the path to my pen!" — the world reacts |
| Gym | FUN | "My arms got bigger!" visible transformation every few levels |

Still to watch: early-game toy flight length (tune `Config.Throw.baseDist`), and a two-player moment
(see playground-recall-sim, not run yet).
