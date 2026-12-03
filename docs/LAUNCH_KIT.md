# Launch kit — Train & Throw Toys for Animals

Everything here is a draft for Renat to review and post himself. Nothing has been published.

## Experience page

**Title:** Train & Throw Toys for Animals

**Description** (what you do in the first sentence, no off-site links here):

> Throw a toy down the Giant Toy Box and see which animal comes running to get it!
>
> 🧸 Throw toys as far as you can. A perfect throw goes farthest.
> 👀 Watch through the animal's eyes as it runs to your toy, then meet it.
> 🐾 Collect 50 animals across 5 zones: Backyard Meadow, Whispering Woods, Sunny Savanna, Frosty Tundra and Magma Peaks.
> ✨ Rare catches can be Big, Huge or Giant, and Silver, Gold, Emerald, Ruby, Diamond or Rainbow.
> 💪 Train at the gym (bench, curls, dips, shoulder press) to throw farther.
> 🏡 Your animals earn money in your pen. Grow it up to 20 animals.
> 🏁 Throw at the same time as a friend to race your toys. Friends in your server give +10 % cash each.
> 🎁 A free Lucky Throw every day, and a new Zone of the Day with extra luck.
>
> All odds are shown in the game (Index → Odds).

**Genre:** Simulation · **Max players:** 6 (one pen each) · **Devices:** phone, tablet, PC, console (landscape).

**Tags / keywords to use in the description:** throw, animals, pets, collect, zoo, toy, simulator, gym, strength, rare, rainbow.

## Thumbnails (16:9, 1920×1080, action moment + 3–4 words)
Drafts staged in Studio are in `art/marketing/`. Re-capture HUD-free at 1920×1080 before upload, or have Codex
paint finals from them (`prompts/codex-job-E-store-art.md`).

| # | Draft | Overlay words |
|---|---|---|
| 1 | `draft_thumb_1_rare_reveal.jpg` — Giant Rainbow Hyena, LEGENDARY LUCK, 1 in 70.8K | "1 IN 70,000!" |
| 2 | `draft_thumb_2_toybox_lane.jpg` — the alphabet-block lane from the throw pad | "THROW IT FARTHEST!" |
| 3 | `draft_thumb_3_gym.jpg` — bench press with the barbell | "TRAIN TO THROW!" |
| 4 | `draft_thumb_4_index.jpg` — Index with 10 silhouettes | "CATCH ALL 50!" |

Lead with #1 (rare reveal moments get the best play-through in this genre). A/B test 1 vs 2 once there's traffic.

## Icon (512×512)
One huge, high-contrast subject readable at 50 px: a Golden Retriever (or the Rainbow Hyena) leaping for a
red Squeaky Ball, toy-block background, no text. Brief for Codex: `prompts/codex-job-E-store-art.md`.

## Before going public (checklist)
- [ ] **Set Max Players to 6** (Game Settings → Places): there are 6 pens; a 7th player would get no pen.
- [ ] Save + publish the place; turn on **Enable Studio Access to API Services** to test saving in Studio first.
- [ ] Create the 2 passes + 7 products (roblox-monetization-setup) and put the ids in `src/shared/Config.luau`.
- [ ] Complete the **Maturity & Compliance Questionnaire** honestly (cartoon animals, no violence, paid luck items
      with disclosed odds, `PolicyService` hides luck items where paid random items are restricted).
- [ ] 2-player Local Server test (pens, races, friends bonus, leaderboards).
- [ ] Friends-only private test → fix bounce and bugs; then public-but-unlisted with testers.
- [ ] Go public when D1 ≥ ~10 % and new players throw within 20 s (the spawn faces the pad, so this should hold).

## Community (only when Renat decides to set it up)
- Discord is **13+**. Link it only in the experience page Social Links. In game, at most: "Join our Community Server —
  link on the game's page." Never show invites, codes or handles in game.
- Blueprint: roles (Owner, Mod, Helper, Tester, Member, Muted; mods with 2FA); rules screen; channels #rules
  #announcements #patch-notes | #general #rare-catches #clips | #bug-reports #suggestions (forums) | #mod-log.
  AutoMod + explicit-media filter, verification Medium+, slowmode 10 s in #general, pinned "never share your Roblox
  password" notice, no real-money trading.

## Update rhythm (weekly)
Small content + one rumour: rotate `Config.ExclusiveRotation`, a new Zone-of-the-Day schedule twist, one new rare
modifier or animal every 2 weeks. Post patch notes from the changelog.
