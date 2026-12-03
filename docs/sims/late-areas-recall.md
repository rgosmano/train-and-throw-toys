# Playground recall sim: areas 9-11, cutscene, server goal — 2026-11-26

**Grounding:** code and today's Studio runs. A real 2-player test is still to do (Renat + a friend), so this is simulated.
Sam (8, competitive, shows off) and Leo (9, explorer, secrets) play 40 minutes in one private server, both late-game.

## Logged moments (approx. per 40 min)
| Moment | Times | Involves the other kid? |
|---|---|---|
| Own throw + wind-up shot | ~150 | no |
| Throw race result (both threw within 4 s) | ~25 | yes |
| Lucky-catch banner + glowing animal in the lane (banner ≥ 2) | ~3 | yes (seen by the other) |
| Friend's toy arc flying past | ~150 | yes, but only a toy |
| Friend's ordinary catch | ~150 | **invisible to the other kid** |
| Server goal reached → x2 luck for everyone | ~2 | shared, abstract |
| First toy into Starlight Moon | 1 | no |
| Playtime gifts | ~6 | no |

## Next day at school (kid voice)
**Sam:** "I got a Rainbow GIANT Nine-Tailed Fox and it was glowing in the middle of the field and Leo saw it!"
**Leo:** "Yeah, and we did a race and I won by like 300 metres." **Sam:** "No, you won ONE time."
**Leo:** "When my toy went to the moon for the first time it went all slow-mo and said NEW AREA. The moon is all dark with star lamps."
**Sam:** "Your Moon Rabbit came out next to you and walked to your pen, and it said 'Leo got a Moon Rabbit'. I want one."
**Leo:** "And the lightning thing when you hit perfect."

## Remembered vs forgotten
- **Remembered:** the lucky catch seen by the friend (person + surprise + nameable), throw races (person + reversal), the
  first flight to the Moon (surprise + nameable place, after the new-area fix), the friend's catch walking beside them
  (after the fix), the PERFECT lightning.
- **Forgotten:** the server goal (abstract, no visible change in the world), playtime gifts (solo, routine), the wind-up shot
  (routine; it's feel, not story), Index tabs.

## Upgrades
1. **Friend's catches were invisible** (highest frequency, ~150 per session). Now, when a player's reveal ends, everyone nearby sees
   the new animal pop out beside them with a name tag ("Leo got a Moon Rabbit!") and trot to their pen.
   This uses the new `Caught` remote, sends only id/size/mutation, and skips building the model if it's more than 260 studs away. Implemented.
2. **First flight into a new area** got the slow-motion "NEW AREA!" moment (from the kid sim). Implemented.
3. **Server goal** is still forgotten. Idea for later: when it's reached, fireworks over the lane and every pen's animals hop for
   2 s, so the world visibly changes. Not built yet (low frequency).

## Clip candidates (for roblox-shorts-factory)
1. The slow-motion first flight into Starlight Moon with "NEW AREA!".
2. A Rainbow Giant legendary glowing in the lane while the friend runs over to look.
3. A throw race lost by 2 metres.
