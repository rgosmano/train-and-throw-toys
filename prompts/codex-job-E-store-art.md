# Codex job E — store art (icon + thumbnails)  [run after the usage reset, after job D]

Game: Train & Throw Toys for Animals (docs/GAME_DESIGN.md, docs/LAUNCH_KIT.md). Look at the staged in-game captures in
`art/marketing/draft_thumb_*.jpg` and the model renders in `art/exports/animals/*.png`. Our look: chunky toy-block
animals, Giant Toy Box world (alphabet-block cliffs, foam play-mat floor, crayon fences), bright saturated colours.
ORIGINAL art only — do not imitate any other game's icon, mascot, logo or thumbnails.

1. Improve this brief into `prompts/store-art.md` (original on top, improved below).
2. `art/marketing/icon_512.png` — 512×512, one huge subject readable at 50 px: our Golden Retriever leaping for a red
   Squeaky Ball, toy-block background, strong rim light, no text. Also export at 150×150 and check it still reads.
3. `art/marketing/thumb_1_rare_reveal.png` … `thumb_4_index.png` — 1920×1080, based on the four drafts, each with the
   3–4 overlay words from docs/LAUNCH_KIT.md in chunky outlined lettering, big and readable on a phone.
4. Open every PNG at 25 % size and fix anything that doesn't read instantly. Report the files in
   `art/marketing/report.md`.
Work only in prompts/ and art/. Do not touch src/ or Roblox Studio. Always `--model gpt-6.2-astra --effort high`.
