# Wilson (Duet): notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). **Not verified:** `blender --background --python`, the Godot
import, Mixamo retargeting in Godot, and any animation beyond the still test poses.
Brief: docs/art/briefs/BRIEF_WILSON.md. Concept: docs/art/reference/wilson/wilson_concept.webp.

Files: `generate_wilson.py` (model, rig, export), `face_shapes.py` (face shape keys), `faces.json` (expressions),
`face_sheets.py` (renders them as the interface face camera sees them), `review_wilson.py` (poses, sheets),
`check_wilson.py` (checklist), `glb/wilson.glb`, `blend/wilson.blend`, `previews/` (`wilson_150px.png`: figure 150 px
high; `faces_*.png`: before and after and new expressions).

## Checklist (measured by the script)

| Item | Numbers | Result |
|---|---|---|
| Mixamo bones without prefix + face bones | 49 bones, missing: none | OK |
| Face bones are children of Head | Jaw, LeftEye, LeftLidUpper, LeftLidLower, LeftBrow, RightEye, RightLidUpper, RightLidLower, RightBrow | OK |
| Triangles (reference 6 000) | 6974: body 4066, PART_HAIR 1124, PART_SCARF 136, PART_SHIRT 736, PART_SHORTS 912 | OK |
| Materials, at most 9 | 9: mat_cloth_cream, mat_cloth_khaki, mat_cloth_red, mat_dark, mat_eye_white, mat_hair, mat_mouth, mat_skin, mat_tooth | OK |
| Shape keys (largest move, m) | mouth_open 0.053, mouth_smile 0.043, mouth_frown 0.032, mouth_o 0.054, mouth_wide 0.024, mouth_press 0.015, mouth_smirk_l 0.040, mouth_smirk_r 0.040, mouth_side 0.023, tongue_out 0.069, blink_l 0.046, blink_r 0.046, eye_wide 0.015, eye_half 0.025, eye_smile 0.037, lid_angry 0.031, lid_sad 0.028, look_left 0.021, look_right 0.021, look_up 0.016, look_down 0.018, brow_knit 0.017, brow_up_l 0.025, brow_up_r 0.025, cheek_puff 0.024, nose_wrinkle 0.015, tear 0.176, sweat 0.263, blush 0.165 | OK |
| Sockets on bones | SOCKET_HAND_L -> LeftHand, SOCKET_HAND_R -> RightHand, SOCKET_HEAD -> Head, SOCKET_MOUTH -> Head | OK |
| Weights: at most 4 per vertex, every vertex sums to 1 | max 3, worst sum error 3.0e-08 | OK |
| Closed meshes (edges without exactly 2 faces) | {'body': 0, 'PART_HAIR': 0, 'PART_SCARF': 0, 'PART_SHIRT': 0, 'PART_SHORTS': 0} | OK |
| Height 1.70 m to the top of the head, feet on Z = 0 | skull 1.700, hair 1.809, lowest 0.0000 | OK |
| Jaw bone opens the mouth (15 degrees, largest move, m) | 0.040 | OK |
| Blink shuts the eyes (front rays that reach anything but skin, of 162) | 0 | OK |
| Skin poking through clothes in the 5 test poses (vertices) | covered 92 shirt / 57 shorts; andando 0/0, sentado 0/0, agachado 0/0, bracos_para_cima 2/0, bebendo 0/0 | OK |
| Lowest point in each test pose (m, floor = 0) | andando -0.001, sentado -0.025, agachado +0.002, bracos_para_cima +0.000, bebendo +0.000 | OK |
| GLB: skin, shape keys, no animation | 1 skin, 49 joints, targets ['mouth_open', 'mouth_smile', 'mouth_frown', 'mouth_o', 'mouth_wide', 'mouth_press', 'mouth_smirk_l', 'mouth_smirk_r', 'mouth_side', 'tongue_out', 'blink_l', 'blink_r', 'eye_wide', 'eye_half', 'eye_smile', 'lid_angry', 'lid_sad', 'look_left', 'look_right', 'look_up', 'look_down', 'brow_knit', 'brow_up_l', 'brow_up_r', 'cheek_puff', 'nose_wrinkle', 'tear', 'sweat', 'blush'], animations 0 | OK |
| GLB: faces +Z and Left is +X | LeftToeBase z 0.138 > LeftFoot z -0.004; LeftHand x 0.645 | OK |
| No Godot import suffixes or .001 names | none | OK |
| GLB nodes | wilson, rig, body, PART_HAIR, PART_SCARF, PART_SHIRT, PART_SHORTS, SOCKET_HAND_L, SOCKET_HEAD, SOCKET_MOUTH, SOCKET_HAND_R | OK |

## Choices
- Proportions for small screens (operator's review): head 15 % bigger, limbs 40 % thicker, hands and feet 15 %
  bigger, thicker brows, mouth 25 % wider. The body below the chin is scaled by 0.949 so the skull top stays at 1.70 m.
  Limbs thicken less right at the shoulders and hips, so they still fit the torso.
- Front is **-Y in Blender** so that Wilson looks to +Z in the GLB (the brief), unlike the +Y front of the props.
- Hands are in T pose, palms down, thumbs forward. Ring and little fingers follow the `Middle` bones.
- Body is one closed surface under the clothes (neck, torso, arms, legs); head, fingers, feet and face parts are
  closed shells overlapping it.
- Eyes, lids and brows are inside `body`, skinned 100% to their own bones. Lids close by turning about X.
- Expressions are shape keys plus the two brow bones; the values are in `faces.json` (the test poses of
  `review_wilson.py` still use the bones). Eyes, mouth, brows and cheeks are separate keys, so faces can be mixed.
- Tear, sweat drop and blush strokes are tiny meshes that wait inside the head until their key brings them out.
- The greenish tone of the sick face is an engine effect and is not modelled.
- The coconut in the drinking pose is a preview prop taken from the coconut batch; it is not part of the asset.

## What the game still needs (not done: waits for the operator to pick the expressions)

1. Game model: `assets/models/characters/wilson/wilson.glb` is the animated export. Re-run `anim/animate_wilson.py`
   on top of PR 280 (same file) and copy the result. Until then the game shows the old face.
2. `wilson_body.gd`: `FACE_SHAPES` lists four keys; add the new ones (or read every blend shape of the mesh).
3. `content/wilson_look.json`, `faces`: take `current` from `faces.json`. `intensity` and `new` also need rules that
   choose them (strength of the feeling, energy need, sleeping, eating, working).
4. Blinking: a short timed `blink_l` + `blink_r` in `wilson_figure.gd` (none exists today), not over closed eyes.
5. Performance: 29 shape keys on the body mesh, not measured on web or phone. `glb/wilson.glb` went from 0.96 to
   2.35 MB; moving the head to its own mesh would shrink it if that matters.

Checked here: `anim/animate_wilson.py` still bakes its 49 clips on the new model (output discarded). On a figure
150 px high the big changes read (laugh, fright, bared teeth, tears, shut eyes, wink); soft intensities and gaze do not.
