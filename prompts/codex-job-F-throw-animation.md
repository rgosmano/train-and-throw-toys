# Codex job F — R15 overhand toy throw, authored in Blender, exported as keyframes

The game plays character animations by writing `Motor6D.Transform` every frame (see `src/shared/PlayerAnim.luau`,
read it first). We want the THROW to be a proper hand-keyed animation made in Blender, exported as data that
`PlayerAnim` will play on every client. No Roblox animation upload.

## Rig (build in Blender, headless, `tools/blender/throw_anim.py`; never the Blender MCP `look` tool)
A blocky R15-proportioned armature + box meshes (default Roblox R15 sizes, studs = BU): LowerTorso, UpperTorso, Head,
Upper/Lower arms + hands, Upper/Lower legs + feet. Joints and parents exactly as Roblox R15:
`Root` (HumanoidRootPart→LowerTorso), `Waist` (LowerTorso→UpperTorso), `Neck` (UpperTorso→Head),
`RightShoulder`, `RightElbow`, `RightWrist`, `LeftShoulder`, `LeftElbow`, `LeftWrist`,
`RightHip`, `RightKnee`, `RightAnkle`, `LeftHip`, `LeftKnee`, `LeftAnkle`.
The character faces **Roblox −Z**; +Y up; +X is the character's right.

## The animation (30 fps, ~1.2 s, one-shot, right-handed overhand throw of a small toy)
Key poses (use game-feel timing: anticipation → action → follow-through → settle):
1. 0.00 s neutral stand.
2. 0.00–0.38 s **anticipation**: weight shifts back onto the right leg, left knee lifts slightly, torso twists right
   (~35°), right arm winds back and up (elbow bent ~90°, hand behind the head), left arm reaches forward/up to aim.
3. 0.38–0.50 s **action** (fast!): left foot steps forward, hips then shoulders rotate through (hips lead), right
   elbow leads then the forearm whips over the top; the **release frame is ~0.44 s** (hand highest + forward).
4. 0.50–0.90 s **follow-through**: right arm sweeps down across the body toward the left hip, torso bends forward,
   right heel lifts.
5. 0.90–1.20 s **settle** back toward neutral with one small overshoot.
Use eased F-curves (no linear), arcs on the hand path, overlap (forearm/hand lag the upper arm by 1–2 frames).

## Export contract (this is what the game reads) → `art/anim/throw.json`
```json
{ "fps": 30, "length": 1.2, "release": 0.44,
  "frames": [ { "t": 0.0, "joints": { "RightShoulder": [rx, ry, rz], "Root": [px, py, pz, rx, ry, rz], ... } }, ... ] }
```
- One entry per frame (36–37 frames). Every joint above in every frame.
- Rotations are **radians, applied in Roblox as `CFrame.Angles(rx, ry, rz)`** (X then Y then Z, extrinsic as Roblox
  defines it) **relative to the rest pose, in the joint's parent frame expressed in Roblox axes** (+Y up, −Z forward,
  +X right). Conventions to match the existing code: +X on a shoulder or hip swings the limb FORWARD; +X on an elbow
  folds the forearm forward/up; −X on a knee folds the shin back; +Y on `Waist` twists the torso to the character's left.
- `Root` also carries a translation in studs (weight shift / small dip), still in Roblox axes.
- Convert from Blender (Z-up, −Y forward) to Roblox (Y-up, −Z forward) yourself.

## Verify (Workflow B critic loop from the roblox-game-studio skill)
1. Write `tools/blender/throw_anim_check.py`: rebuild a SECOND rig and pose it **only from throw.json** using the
   contract above, render frames 0,6,12,13,15,18,24,30,36 (Cycles CPU, 512 px, side + 3/4 view) into a contact sheet
   `art/anim/throw_contact.png`. If the rebuilt poses don't match the authored ones, the export is wrong — fix it.
2. Critic pass per frame (stiffness, balance, timing, arcs, interpenetration, loop/settle pop). Fix keys, re-render,
   repeat until approved or 3 passes. Write the critic notes to `art/anim/throw_critique.md`.
Work only in tools/blender/, art/ and prompts/. Do not touch src/ or Roblox Studio.
