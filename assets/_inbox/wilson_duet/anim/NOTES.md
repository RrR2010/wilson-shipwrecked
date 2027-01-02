# Wilson animations: notes

Model: `../generate_wilson.py`, bone names unchanged. Blender 5.2.1 through the `bpy` module; Godot 4.7.2, Linux.
54 clips: the 26 of the first batch, 14 new gestures, 9 variations and the 5 of the third batch. The game loads a copy of the GLB:
`assets/models/characters/wilson/wilson.glb`.

Files: `animate_wilson.py` (solver, first batch, bake, export), `moves.py` (second batch), `render_sheets.py`
(sheets and GIFs), `godot/measure_slide.gd` (foot slide of every clip), `godot/shoot_clips.gd` (150 px sheet),
`glb/wilson_anim.glb`, `blend/wilson_anim.blend`, `previews/`.

## New clips (not played by the game until `content/wilson_look.json` names them)

| Clip | Seconds | Key instant (s) |
|---|---|---|
| shrug ("huh?") | 2.0 | open hands 0.64 |
| laugh_short / laugh_long | 2.0 / 3.5 | knee slaps 2.2 and 2.5 (long) |
| hit_head | 2.0 | blow 0.14 |
| tumble | 2.0 | lands seated 0.56 |
| throw | 1.0 | release 0.50 |
| embarrassed, relief | 2.0 | |
| sniff / touch | 1.5 / 1.0 | three sniffs 0.5 to 1.0 / poke 0.50 |
| slam | 2.0 | hits the ground 1.00 |
| dance (loops) | 2.0 | |
| stand_up / get_up | 1.5 / 3.5 | the lengths of `rises` in `content/catalogue.json` |

Variations `shrug_b`, `idle_neutral_b`, `idle_neutral_c`, `sit_idle_b`, `sit_idle_c`, `look_closer_b`, `drink_b`,
`eat_b`, `shake_b`: same length as the base clip (and same contact instant where it has one). Except `shrug_b`, they
start and end on the base clip's first pose.

Suggested mapping (content/ was not touched):

```json
"acts":    {"throw": {"clip": "throw", "contact": 0.5}, "sniff": {"clip": "sniff", "contact": 0.75},
            "touch": {"clip": "touch", "contact": 0.5, "reach": true}, "slam": {"clip": "slam", "contact": 1.0},
            "dance_at": {"clip": "dance", "cycle": true}},
"moments": {"get_up": {"clip": "get_up"}, "stand_up": {"clip": "stand_up"}, "embarrassment": {"clip": "embarrassed"}}
```

`tests/headless/wilson_figure_test.gd` expects `get_up` to start where `lie_down` ends; change it with the mapping.
Choosing a variation at random needs a small change in `wilson_cues.gd`.

## Third batch (side task 4.1, `moves_extra.py`)

Not played by the game yet: no action or event asks for them.

| Clip | Seconds | Would answer |
|---|---|---|
| pinched | 2.5 | a crab's pinch |
| stumble_carry (starts and ends carrying) | 2.0 | a trip while carrying |
| hug | 3.0 | holding something he is fond of |
| lean | 4.0 | resting against a trunk or a rock on his right |
| crouch_look | 4.0 | watching something at his feet |

`get_up` was also retimed: its wrists crossed more than a quarter turn in one frame at 1.7 s and 2.1 s. Length and
both end poses are unchanged; the other 48 clips are byte identical. All 54 were recorded playing in Godot
(`godot/shoot_motion.gd`, `previews/motion_1.gif` to `motion_3.gif`).

## Changes to the first batch (these show in the game as soon as the GLB is merged)

- Walks: cycle of 24 frames (0.8 s at 1.5 m/s, 1.0 s at the game's 1.2 m/s, was 0.67 / 0.83 s), longer stride, more
  bounce, hips, shoulders and elbow.
- `sit_down` (the game plays it backwards to stand up): weight over the feet, hands to the sand, no hop.
- Every clip: wrists and fingers travel on arcs (no more arm spinning through the shoulder) and a foot that changes
  place is lifted, so nothing drags (`sit_down`, `lie_down`, `shake`, `startled`, `kick`, `dizzy`).
- Import: the animation optimizer is off (it dropped keys and made `walk_low` slide 5.8%); `dance` loops.

## Foot slide, Godot 4.7.2

| Gait | Speed | Max drift per step | Mean slide |
|---|---|---|---|
| walk_neutral | 1.5 m/s | 8.7 mm | 1.7% |
| walk_happy | 1.5 m/s | 9.5 mm | 2.4% |
| walk_low | 1.5 m/s | 7.8 mm | 1.2% |
| walk_carry | 1.5 m/s | 7.9 mm | 1.2% |
| run | 3.0 m/s | 6.8 mm | 2.3% |

Clips in place: every planted sole moves 16 mm or less (worst: tumble 15.6, embarrassed 13.2, get_up 10.7; before this
batch: lie_down 255, kick 279, sit_down 141, startled 111, shake 94).

## Not verified

- Motion seen in real time: judged on still frames, per frame joint turns and contact numbers.
- The new clips driven by the simulation (not mapped), mood blending of the new walks on screen, arm IK on top.
- Hands through head or body: script check only (up to 25 mm on the scalp in `shrug_b` and `hit_head`).
- The "confused face" of the design list: faces live in `content/`, not touched.
- `lie_down` and `sleep` still sink the hair up to 6 cm into the sand, as before.
