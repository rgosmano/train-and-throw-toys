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

## Improved production brief

Create a store icon and four landscape thumbnails for *Train & Throw Toys for Animals*. Use the staged action in the four `art/marketing/draft_thumb_*.jpg` captures, the models in `art/exports/animals/`, and the new prop renders in `art/exports_tex/props/`. Use the toy and Index board renders in `art/exports_tex/` for construction details. Match the game’s faceted animals, wood grain, painted edges, saturated foam tiles and crayon rails. Build original compositions. Use `docs/GAME_DESIGN.md` for the setting and `docs/LAUNCH_KIT.md` for exact overlay copy.

| Final PNG in art/marketing/ | Composition and final lettering |
|---|---|
| `icon_512.png`, `icon_150.png` | Frame the Golden Retriever reaching for the red Squeaky Ball. Give the dog most of the square and leave a sliver of space between muzzle and ball. Separate the golden fur from the blocks with strong rim light. Keep the icon text-free. Export the same framing at 512 and 150 pixels square. |
| `thumb_1_rare_reveal.png` | Show the Giant Rainbow Hyena from a low angle. Preserve the spotted flanks, round ears, short mane and scale cue from the reveal. Set **1 IN 70,000!** beside the animal. |
| `thumb_2_toybox_lane.png` | Show the yellow throw pad and green lane receding between alphabet blocks. Frame the red toy in flight against the sky. Set **THROW IT FARTHEST!** clear of the arc. |
| `thumb_3_gym.png` | Show a bench-press rep on the wooden station. Keep the player’s face, hands, bar and plates legible as one action. Set **TRAIN TO THROW!** beside the lift. |
| `thumb_4_index.png` | Use the capture’s two rows of five Meadow animals and its rarity-color sequence. Preserve each animal’s shape in silhouette. Set **CATCH ALL 50!** beside the collection. |

Export every thumbnail as an opaque 1920 × 1080 PNG. Use chunky lettering with a strong outline, safe margins, and a consistent style across the set. Clear HUD elements from the staged compositions. Open each finished thumbnail at 480 × 270 and both icons at quarter size. Also check the icon at 150 and 50 pixels. Revise anything that loses its action, subject or wording and record the actual checks in `art/marketing/report.md`. Work only in `prompts/` and `art/`. Use Codex model `gpt-6.2-astra` with high effort.

### Image direction by plate

**icon** · Reference order: models, props.

Square store icon, original polished art for Train & Throw Toys for Animals. Fill the square with one honey-gold faceted Golden Retriever launching diagonally from lower left toward a single scarlet red Squeaky Ball at upper right. Turn the dog to look directly at the ball, with one near eye and the far eye visible, legs tucked behind and forepaws reaching. Precisely preserve the simple block model seen at upper left in reference 1, cream muzzle and paw tips, short floppy ears, huge black bead eyes, plume tail. Ball is the physical red ball with thin cream seam and tiny squeaker from lower left of reference 1, large and visibly separate from its nose. Extreme close foreshortened three-quarter face and lunging silhouette. Strong sunny rim on its ears and back. Quiet contrasting deep turquoise and teal Giant Toy Box background with out-of-focus stacked wooden toy blocks like ToyBlockStack in reference 2. A clean graphic silhouette at 50 pixels. No text, no visible alphabet letters, no logos, no border, no other animals. Full bleed.

**reveal** · Reference order: drafts, models, props.

A 16:9 landscape game-store key art illustration. Stage the Giant Rainbow Hyena reveal from upper left of reference 1 in the original game's Sunny Savanna toy world. Hero is a GIANT single chunky faceted quadruped exactly modeled after top-right hyena in reference 2: rounded ears, big black button eyes, stout cream muzzle, a short row of clumped upright mane tufts, dark spots, four block paws, short tufted tail. Give the faceted coat vibrant broad rainbow color bands running down its body, keep face clear, cheeks and spots distinct. Hero fills the RIGHT 57% of canvas, head near upper right third, whole face and paws visible, looming from low camera. One tiny golden toy by its feet echoes staged capture. Background like amber sand-colored play-mat with cut-cardboard acacia from reference 3 and a few giant toy blocks, distant props small for scale. Strong halo of sunlit cyan and creamy gold around hyena. LEFT 43% deliberately rich darker violet/indigo atmospheric shadow, quiet with no subjects to hold two lines of large overlay lettering later. Slight diagonal energy, clean cut-paper-like facets, physical painted wooden toy world, polished game render. No text, no UI, no lettering, no badges or watermark. Full bleed.

**lane** · Reference order: drafts, props, models.

Landscape 16:9 store key art for original chunky toy-block game. Faithfully use upper RIGHT staging in reference 1: camera right on the yellow launch pad looking straight down a long straight vivid green foam play-mat lane. Tall colorful alphabet-block cliffs, crayon fence rails on both sides, center yellow diamond markers shrink into distance. Use the beveled natural wood blocks with painted letter faces, coral star-labeled crayons and tiny flower pinwheels of reference 2, rich but ordered masses. Vanishing point at 64% across, 47% down. A single glossy red rubber Squeaky Ball with one ivory seam like lower-left of reference 3 streaks away from camera on an arc from lower center into the cyan sky at upper right, a tapered curved cream swoosh behind. Make the ball bold and readable against blue sky. Soft high cloud masses, toy-world sunlight with real occlusion shadows, big simplified shapes, original stylized low-poly painted wood, endearing vibrant toy photoshoot. Keep upper left 43% open blue sky with little detail so we can add a bold title. No signage, no gameplay UI, no headline text, no people, no watermark or branding. Full bleed.

**gym** · Reference order: drafts, props.

Landscape 16:9 game-store key art for an original toy-block world. Using the LOWER LEFT staged screenshot in reference 1, and wooden toy construction in reference 2: a blocky avatar with swept chestnut hair, simple smiling toy face, bright blue shirt, dark pants, white sneakers lies flat on a teal padded wooden bench, actually bench pressing a single straight horizontal honey-wood bar with matching stacked large circular wooden weight plates on each end. Show both hands clearly wrapped around the SAME bar, one at each shoulder width, shoulder-elbow-wrist geometry convincing, pressing the bar up above chest, happy determined face visible below. 3/4 side view looking along bench, use foreshortening without hiding face. Scene clustered on RIGHT 65%, including the large near plate. LEFT upper 40% calm deep teal environment shaded by block cliff, left free for later two-line lettering. Stage on indigo gym mat, green foam floor behind, colorful block wall, subtle distant toy crayon fence as in new props. Warm edge light, handcrafted soft bevels, dimensional cut edges, appealing physically grounded toy-game illustration, energetic but uncluttered. No headline, no legible signage, no UI, no badge, no words or watermark. Full bleed.

**index** · Reference order: drafts, props, models.

Create a clean full-bleed 16:9 widescreen background plate for a toy collection catalog thumbnail. Reference 1 lower RIGHT shows the staged in-game collection experience in the green playmat lane. Reference 2 shows original wooden alphabet blocks, coral crayons and pinwheels. Make a richly textured original physical toy-box diorama in warm painterly low-poly 3D, looking into this lane, soft depth of field. At upper right and far right edge are a couple oversized close-up stacked blonde toy blocks with teal and coral inset faces, bottom-right small crayon, soft green interlocking foam play mat at bottom. On left side deeper jewel teal wall shadow with a few diagonal sunlight shafts across the top. Make middle and right simple because a large physical Index display panel with 10 silhouettes will be composited on top; on the left chunky outlined lettering will be composited. Make this image environment ONLY. No board, no book, no animals, no people, no cards, no text or watermark. Full bleed.

**Index board refinement.** Place a wide ivory-faced collection board on two wooden feet at the right of the lane. Use the green enamel cover, golden wood edge and colored tabs from the project board render. Leave the face clear for two rows of five silhouettes composited from the Meadow animal renders.
