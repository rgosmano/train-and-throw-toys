# Codex job K — landmark concept sheet for the 11 areas

The game's lane runs through 11 areas. Each side of the lane is a 3-step pixel/voxel cliff (tiers 12 studs tall, 10 deep)
with a flat plateau on top. We want ONE big themed landmark per area standing on that plateau, ~40-70 studs tall, so it
pokes up over the cliffs and reads from the throw camera. Read `docs/GAME_DESIGN.md` and the zone palettes in
`tools/studio/build_world.luau` (`ZONE_PIX`) and `src/shared/Config.luau` (`Config.Zones`) for colours.

Style: chunky voxel / pixel blocks (like our cliffs and trees: flat-shaded cubes, 2-6 stud blocks, bright saturated
colours, no textures, no text, no characters). Original designs only. Each landmark must be buildable from boxes
(and a few wedges), so keep silhouettes blocky and stepped.

## Permissions
You may READ any repo file. Only WRITE: `art/concepts/landmarks/<n>_<Name>.png` (one per area) and a contact sheet
`art/concepts/landmarks/landmarks_contact.png`, plus helper scripts in `tools/blender/` whose names start with
`landmark_concept`. Do not touch `src/`, Studio, or anything else. Do not stop to ask questions.

## Landmarks (render each as a 3/4 isometric view on a small patch of its area's plateau ground, 1024x1024 PNG)
| # | Area | Landmark |
|---|---|---|
| 1 | Backyard Meadow | red barn with a white-trim roof + a tall windmill with 4 sails |
| 2 | Whispering Woods | a giant hollow tree with a treehouse, rope bridge and lanterns |
| 3 | Sunny Savanna | a rocky mesa arch over a watering hole, one big acacia tree |
| 4 | Frosty Tundra | an ice castle with two towers and an igloo beside it |
| 5 | Magma Peaks | a stepped volcano with glowing lava rivers and a smoke column |
| 6 | Coral Lagoon | a striped lighthouse on rocks + a beached pirate-style ship hull |
| 7 | Jungle Ruins | a stepped temple pyramid with stairs, torches and vines |
| 8 | Cloud Kingdom | a floating castle on a cloud island with a waterfall dropping off it |
| 9 | Bamboo Grove | a 4-tier pagoda with curled roofs and a red bridge |
| 10 | Crystal Caverns | a giant cracked geode with huge glowing crystals bursting out |
| 11 | Starlight Moon | a moon base: dome, radio dish and a rocket on a launch tower |

Then render the contact sheet (all 11, labelled with the area name under each tile). Open it yourself and redo any
landmark that is not blocky, not readable as its object, or off-palette. Report the file list.
