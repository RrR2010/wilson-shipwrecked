# Animals batch: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
Brief: docs/art/briefs/BRIEF_LOTE_ANIMAIS.md and MODELING_CONVENTIONS.md section 9. No skeleton, no baked animation.

| Asset | Triangles (folded) | X x Y x Z (m, folded) | Moving nodes | Materials |
|---|---|---|---|---|
| gerald | 2256 (+608 open wings) | 0.238 x 0.564 x 0.438 | 15 | mat_dark, mat_eye, mat_feather, mat_feather_wing, mat_feather_yellow |
| gull | 1818 (+608 open wings) | 0.226 x 0.550 x 0.350 | 14 | mat_beak, mat_dark, mat_feather, mat_feather_gray |
| crab | 2086 (+0 open wings) | 0.398 x 0.332 x 0.184 | 18 | mat_dark, mat_eye, mat_shell, mat_shell_light |

## Checks (computed by the script)

| Item | Numbers | Result |
|---|---|---|
| gerald: size within 15% of the brief | 0.238 x 0.564 x 0.438 | OK |
| gerald: origin at the middle of the ground contact | min z 0.0000, centre (+0.0000, +0.0000), 45 contact vertices | OK |
| gerald: every mesh closed, outward, no degenerate triangle | 16 meshes | OK |
| gerald: joints inside part and parent | 11/11  | OK |
| gerald: eyes seated in their carrier | both | OK |
| gerald: lids concentric with the eye | 0.0363/0.0396, 0.0363/0.0396 | OK |
| gerald: GLB hierarchy and joint extras | 18 child nodes | OK |
| gerald: anchors and sockets | SOCKET_ATTACHMENT_01, ANCHOR_SIT | OK |
| gerald: materials, names and clean GLB | 5: mat_dark, mat_eye, mat_feather, mat_feather_wing, mat_feather_yellow | OK |
| gull: size within 15% of the brief | 0.226 x 0.550 x 0.350 | OK |
| gull: origin at the middle of the ground contact | min z 0.0000, centre (+0.0000, +0.0000), 8 contact vertices | OK |
| gull: every mesh closed, outward, no degenerate triangle | 15 meshes | OK |
| gull: joints inside part and parent | 10/10  | OK |
| gull: eyes seated in their carrier | both | OK |
| gull: lids concentric with the eye | 0.0258/0.0282, 0.0258/0.0282 | OK |
| gull: GLB hierarchy and joint extras | 17 child nodes | OK |
| gull: anchors and sockets | SOCKET_ATTACHMENT_01, ANCHOR_SIT | OK |
| gull: materials, names and clean GLB | 4: mat_beak, mat_dark, mat_feather, mat_feather_gray | OK |
| crab: size within 15% of the brief | 0.398 x 0.332 x 0.184 | OK |
| crab: origin at the middle of the ground contact | min z 0.0000, centre (+0.0000, +0.0000), 30 contact vertices | OK |
| crab: every mesh closed, outward, no degenerate triangle | 19 meshes | OK |
| crab: joints inside part and parent | 14/14  | OK |
| crab: eyes seated in their carrier | both | OK |
| crab: lids concentric with the eye | 0.0242/0.0264, 0.0242/0.0264 | OK |
| crab: GLB hierarchy and joint extras | 20 child nodes | OK |
| crab: anchors and sockets | SOCKET_ATTACHMENT_01 | OK |
| crab: materials, names and clean GLB | 4: mat_dark, mat_eye, mat_shell, mat_shell_light | OK |

## Joints (node extras)
- `motion: hinge`, `axis: x`: rotate about the node's own local X, on top of its rest rotation. Positive means:
  beak opens, lid closes, wing / crest / tail / arm / claw / leg raises, pincer opens; bird legs swing forward.
- `motion: ball`: head, eyes and crab stalks; ranges as `pitch_deg`, `yaw_deg`, `roll_deg`.
- Lids also carry `half_deg` and `closed_deg`; each lid has its own, because the rest pose differs per eye.
- `PART_WING_OPEN_*` carry `shown: flight`: the engine shows one pair of wings at a time (both are in the GLB).

## Choices
- Bird legs hang from the root, not from `body`, so a lean of the body keeps the feet planted.
- `SOCKET_ATTACHMENT_01` of the birds is a child of `PART_HEAD`, between the two halves of the beak.
- Crab: arm -> claw -> pincer on each side; six legs, one node each. The right claw is the big one.
- Gerald uses 5 materials (green, dark green, yellow, white, dark): the brief's colours plus eye white and pupil do not fit in 4.
- Previews: lineups (colour and gray), the pose sheet, a profile close-up, a size sheet beside a 1.7 m figure
  and an eyelid sheet (shut, half, rest).
