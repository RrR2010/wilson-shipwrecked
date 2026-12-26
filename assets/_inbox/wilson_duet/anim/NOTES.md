# Wilson animations, first batch: notes

Brief: docs/art/briefs/BRIEF_WILSON_ANIMACOES.md. Model: `../generate_wilson.py` (the proportions already merged), bone
names unchanged. Blender 5.2.1 LTS through the `bpy` module; Godot 4.7.2 stable, headless, Linux.

Files: `animate_wilson.py` (poses, gaits, bake, export), `render_sheets.py` (sheets and GIF),
`godot/measure_slide.gd` (foot slide test), `glb/wilson_anim.glb` (character + 26 clips), `blend/wilson_anim.blend`,
`previews/keyframes_1..3*.png` (six key frames per clip), `previews/gaits.gif`.

## Clips

| Clip | Seconds | Loops | Contact / footfalls (s) |
|---|---|---|---|
| idle_neutral, idle_happy, idle_low | 4.0 | yes | feet planted |
| walk_neutral, walk_happy, walk_low, walk_carry | 0.667 | yes | left heel 0.000, right heel 0.333 |
| run | 0.533 | yes | left 0.000, right 0.267 |
| take | 1.0 | no | 0.50 |
| put_down | 0.5 | no | 0.25 |
| strike | 2.0 | no | 1.00 |
| kick (right foot) | 1.5 | no | 0.75 |
| shake | 1.5 | no | 0.75 |
| drink, eat | 2.0 | no | 1.00 |
| look_closer | 2.0 | no | |
| balance_on_head | 2.0 | yes | |
| sit_down, sit_idle, lie_down, sleep | 1.5, 4.0, 2.0, 4.0 | sit_idle, sleep | |
| cheer, frustrated, startled, dizzy, nauseous | 2.4, 2.6, 2.0, 3.0, 3.0 | no | |

Chains: `sit_down` ends where `sit_idle` starts; `lie_down` starts sitting and ends where `sleep` starts; `take` ends
holding the object at the chest and `put_down` starts there.

Contact points (Godot coordinates, metres from the origin, +Z forward; the engine IK corrects them):
right hand socket: take/put_down (-0.02, 0.26, 0.41), strike (0.00, 0.57, 0.51), eat (-0.01, 1.15, 0.26);
both hand sockets: shake (+0.12 / -0.06, 0.95, 0.44), drink (+/-0.08, 1.32, 0.11); kick right toe joint (-0.10, 0.26, 0.59).

## Foot slide, measured in Godot 4.7.2

Method (`godot/measure_slide.gd`): import the GLB, play each clip on its AnimationPlayer, skin the 272 sole vertices
from the Skeleton3D poses at 120 Hz, move the character forward at the clip speed and follow every vertex while it is
below 6 mm.

| Clip | Speed | Max drift per step, L / R | Mean slide speed | Lowest sole |
|---|---|---|---|---|
| walk_neutral | 1.5 m/s | 7.7 / 8.0 mm | 0.017 m/s (1.2 %) | -2.4 mm |
| walk_happy | 1.5 m/s | 8.3 / 8.7 mm | 0.033 m/s (2.2 %) | -2.6 mm |
| walk_low | 1.5 m/s | 9.8 / 10.0 mm | 0.025 m/s (1.7 %) | -2.0 mm |
| walk_carry | 1.5 m/s | 8.1 / 8.3 mm | 0.018 m/s (1.2 %) | -2.1 mm |
| run | 3.0 m/s | 6.8 / 6.8 mm | 0.070 m/s (2.3 %) | -7.8 mm |

Stride: the speeds of the brief work, with short quick steps (180 per minute walking, 225 running), because the legs
are about 0.60 m long. A calmer natural walk for these legs would be about 1.1 to 1.2 m/s (estimate from leg length,
not tested).

## Godot import

Imported headless with default settings: 49 bones, 26 clips, the four mouth shape keys at 0.
- Godot prints `UVs are required to generate tangents` (48 times): the model has no UVs. Harmless; turn off
  "Generate Tangents" in the import dock to silence it.
- Clips do not import as looping (glTF has no loop flag and no name ends in `loop`): set the loop mode of the clips
  marked "yes" above.
- `../glb/wilson.glb` (the model without clips) stores the four mouth shape keys with default weight 1. Godot ignores it
  (they load at 0), other tools may show the mouth open. The animation GLB stores 0.

## Checks by script

- Channels in the GLB: rotations of body bones and the Hips translation only. No face bones, no shape keys, no scale.
- No root motion: the hips sway, or move at most about 0.11 m back or forward inside a clip, and never travel.
- Skin poking through clothes (every second frame, vertices): at most 3 of 57 under the shorts (sit_down), 2 of 92
  under the shirt (lie_down).
- Largest turn of one bone between two frames: 76 degrees (the blow of `strike`) and 68 (`cheer`).

## Not verified

- The clips inside the game: AnimationTree blending, mood mixing, IK corrections and the face layer on top.
- Motion in real time: every clip was judged on still frames only; `previews/gaits.gif` shows the gaits moving.
- Arms, hands and head passing through the body: checked by eye on the key frames only.
- Sitting and lying on uneven terrain; Mixamo clips; `blender --background --python`.
