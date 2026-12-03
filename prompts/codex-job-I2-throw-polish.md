# Codex job I2 — finish job I: final throw polish + critique

Job I (`prompts/codex-job-I-throw-animation-v2.md`) made the v2 throw (`art/anim/throw.json`, 46 frames, length 1.5 s,
release 0.5667) and the check renders. It was cut off before the final critic pass and the critique file. The game
already uses this v2 data, so only change it if the change is a clear improvement.

## Permissions (read carefully)
You may READ any file in the repo. You may RUN Blender headless (never the Blender MCP `look` tool, never
`--python-expr`). Only WRITE: `tools/blender/throw_anim_v2.py`, `tools/blender/throw_anim_v2_check.py`, and files under
`art/anim/`. Before changing `art/anim/throw.json`, copy the current one to `art/anim/throw_v2a.json`. Do not touch `src/`
or Roblox Studio. Do not stop to ask questions.

## Do
1. Run one critic pass on the current v2 with `throw_anim_v2_check.py` (rebuild a rig ONLY from throw.json, render
   `art/anim/throw_v2_contact.png` and `art/anim/throw_v1_vs_v2.png`). Look frame by frame for: foot sliding on planted
   feet, pops between frames (> π rotation jumps), linear-looking arcs, missing overlap on forearm/hand/head, weak
   follow-through or settle, root drift at the last frame (> 0.2 studs from the start).
2. Fix only the real problems, keeping the same rig, axes, export contract, length 1.4-1.6 s and release 0.50-0.60 s. The game
   frames the wind-up from the front-right at hip height and cuts away at the release frame, so anticipation (crouch,
   arm wind-back, coil) is the part players see most; make sure it reads strongly from that angle.
3. Re-export `art/anim/throw.json` only if you changed something, and re-render the two PNGs.
4. Write `art/anim/throw_v2_critique.md`: the issues found per frame, what you changed (or "no change needed" and why),
   and the final `length` and `release` values.
