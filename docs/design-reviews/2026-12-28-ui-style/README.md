# Interface style proposal (side task 6.1)

Mock-ups only. Nothing in the game changes until the owner approves the look.

The backgrounds are real captures of the game, the face camera and portraits are the real Wilson model with its own face shapes, and the balloon icons are the ones already in `assets/icons/`. The interface drawn over them, the day number, the need levels and the log entries are illustrative.

## Chosen style: "Vela remendada" (patched sail)

The owner picked it on 2026-12-28 and asked for three changes, all in the pictures below; the look still waits for their approval.

| piece | what it is | backlog item it prepares |
| --- | --- | --- |
| Bottom strip | sail cloth flush with the screen edge: current action, short reason, needs, "why" and speed | 6.2 |
| Avatar | a **second camera on Wilson's face**, inside the game: face shapes, light and place are live | 6.3 |
| Needs | each one is what it measures: fish (turns into bones), coconut shell (dries and cracks), eye (lid comes down), shelter (loses colour and leaves), ball (deflates) | 6.2, 7.2 |
| Urgency | below a quarter it grows, shakes, sends out rings and says what is wrong | 6.2 |
| Time speed | sailors' knots: anchor pauses, 1, 2 and 4 knots | 6.4 |
| Day and buttons | tally marks on drift wood and round buttons, glued to the top corners | 6.4 |
| Balloons | sea foam (think), taped photo (remember), splash (feel) | 6.5 |
| Title, pause, statistics | a sail hoisted on a mast; the ship's log book | 6.4 |

What is coloured in a need is **what is left** (today's bars show the deficit).

![hunger running out](urgencia.gif)

| | |
| --- | --- |
| ![playing](1_jogando.jpg) | ![dusk](2_entardecer.jpg) |
| ![why](3_por_que.jpg) | ![title](4_inicial.jpg) |
| ![pause](5_pausa.jpg) | ![log book](6_diario.jpg) |
| ![phone](7_celular.jpg) | ![lookout mode](8_modo_vigia.jpg) |

![needs](9_status.jpg)

![face camera](10_camera.jpg)

Notes for implementation: the face camera is a `SubViewport` sharing the game's `World3D`, its near plane just before his head so that whatever stands in between is cut away (`src/facecam.gd`). The spoken lines shown are examples. `8_modo_vigia.jpg` is an extra idea outside the backlog: it needs a borderless always-on-top window, desktop only.

## Alternative A: "Caderno de campo" (field notebook)

The player studies a specimen: a taped notebook page, a pencil portrait, hatched circles for needs. More room for text, but it takes a tall strip of the picture.

![field notebook](A_caderno.jpg)

## Alternative B: "Vidro do mar" (sea glass)

Almost nothing on screen: pieces of sea glass that only grow and speak when something is wrong. The best for watching, the least charming.

![sea glass](B_vidro_do_mar.jpg)

## Rebuilding the pictures

Fonts are Shantell Sans, Patrick Hand and Fredoka (all OFL), as TTF files in `$WILSON_MOCKUP_WORK/fonts/ttf/`; renderer is `resvg_py`.

```sh
export WILSON_REPO=$PWD WILSON_MOCKUP_WORK=/tmp/mockups S=$PWD/docs/design-reviews/2026-12-28-ui-style/src
godot --path . --import
godot --path . --rendering-driver opengl3 --script $S/capture.gd -- --out=$WILSON_MOCKUP_WORK/shots
godot --path . --rendering-driver opengl3 --script $S/facecam.gd -- --out=$WILSON_MOCKUP_WORK/shots
python3 $S/screens.py && python3 $S/alts.py   # writes $WILSON_MOCKUP_WORK/out/
```
