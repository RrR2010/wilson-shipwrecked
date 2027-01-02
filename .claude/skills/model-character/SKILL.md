---
name: model-character
description: Use when modelling or changing a character mesh (face, body, clothes).
---

# Model character

Read the character brief in `docs/art/briefs/` and `docs/art/MODELING_CONVENTIONS.md` first; they win over this file.

## Steps

1. A-pose or T-pose, symmetric, feet on the floor. Characters face -Y in Blender (+Z in the GLB), unlike props (+Y).
2. Block out head, torso and limbs; check proportions at 150 px tall.
3. Lay the face loops first, then connect them to the skull.
4. Body in quads, with loops at every joint.
5. Run the `review-asset` skill, then `rig-animate`.

## Face rules

- At least 2 loops around each eye, 2-3 around the mouth plus one inside the lips.
- Nose lines run down into the mouth loops, not out into the cheek.
- No triangles in eyes, mouth or nose fold; no 6-edge vertex where the skin moves.
- Build each loop as a named vertex group so it can be counted.

## Body rules

- 2-3 loops at elbows, knees and fingers; more at shoulders and hips.
- No thin triangle across a joint.
- Spend triangles where the camera looks and where the body bends.

## Test

Render smile, blink, open mouth, arms up, crouch and sit. Count skin vertices poking through clothes in each pose.
