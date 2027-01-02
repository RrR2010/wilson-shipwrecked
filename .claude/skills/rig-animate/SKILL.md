---
name: rig-animate
description: Use when adding or changing a skeleton, skin weights, shape keys or animation clips.
---

# Rig and animate

## Rig rules

- Joints inside the volume at the true pivot; elbows and knees slightly pre-bent.
- Keep the project bone names; left and right mirror exactly.
- At most 4 weights per vertex, summing to 1; no unweighted vertex (`check_mesh.py` verifies this).
- Everything above the jaw is 100% on the head bone.
- Rigid moving parts (lids, tool heads) use node animation, not bones.

## Animation rules

- Block the key poses first and check that each reads as a silhouette.
- Short anticipation, follow-through after the impact, timing that shows weight.
- A loop ends on its first pose.
- A planted foot does not slide or sink into the floor.

## Checks

Stress poses (arms up, crouch, sit, long step), no skin through clothes, a contact sheet of each clip, then the `review-asset` skill. Never make gameplay depend on an animation finishing (see `AGENTS.md`).
