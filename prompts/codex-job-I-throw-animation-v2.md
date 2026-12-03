# Codex job I — a better, more cinematic throw animation (v2)

Original brief (Renat, 2026-11-26): "improve the animations on the throwing make it into a cutscene same thing with the
throw". Claude is building the cutscene CAMERA in the game; your job is the BODY animation it will frame.

Read first: `prompts/codex-job-F-throw-animation.md` (rig, axes and export contract — unchanged, follow it exactly),
`tools/blender/throw_anim.py`, `tools/blender/throw_anim_check.py`, `art/anim/throw.json`, `art/anim/throw_critique.md`,
and `src/shared/PlayerAnim.luau` (how the game plays it: Catmull-Rom between 30 fps frames, blended in over 0.07 s).

## Permissions
You may READ any repo file. Only WRITE: `tools/blender/throw_anim_v2.py`, `tools/blender/throw_anim_v2_check.py`, and
files under `art/anim/`. Write the new data to `art/anim/throw.json` (keep a copy of the old one as
`art/anim/throw_v1.json` first). Do not touch `src/` or Roblox Studio. Do not stop to ask questions.

## What "better" means (the v1 throw reads as stiff and small in a cutscene close-up)
- Length 1.4–1.6 s at 30 fps; **release at 0.50–0.60 s** (put the exact value in `release`).
- Bigger **anticipation**: a small crouch, a gather step back, the throwing arm winding far back with the elbow high,
  the off arm pointing at the target, torso coiled ~45°, head looking down the lane the whole time.
- **Action**: a real forward stride (left foot plants), hips fire before shoulders (hip-shoulder separation), the arm
  whips with a visible elbow-lead and wrist snap; at release the body is stretched long (a strong line of action).
- **Follow-through**: the arm wraps across to the opposite hip, the back leg swings forward and lands (a little hop is
  fine), the torso bends over, then an energetic **settle with one overshoot** and a tiny celebratory fist pump or nod
  in the last ~0.3 s.
- Overlap and drag: forearm/hand lag the upper arm, head lags the torso by 1–2 frames, nothing hits linear interpolation.
- No foot sliding: planted feet stay planted (Root translation must compensate). Root moves forward ≤ 1.5 studs total
  and returns to ≤ 0.2 studs from the start by the last frame (the game does not move the character).
- Every joint from the contract in every frame; rotations stay in sane ranges (no flips > π between frames).

## Verify (critic loop)
`throw_anim_v2_check.py` rebuilds a second rig ONLY from the new throw.json and renders a contact sheet
`art/anim/throw_v2_contact.png` (side + 3/4, ~10 frames incl. anticipation peak, release, follow-through, settle), and a
side-by-side `art/anim/throw_v1_vs_v2.png` (same frames, v1 top, v2 bottom). Critic pass per frame (balance, arcs,
timing, overlap, interpenetration, foot sliding, settle pop); fix and re-render up to 3 passes. Write the notes to
`art/anim/throw_v2_critique.md` with the final `length` and `release`.
