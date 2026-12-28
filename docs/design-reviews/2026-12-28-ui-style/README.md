# Interface style proposal (side task 6.1)

Mock-ups only. Nothing in the game changes until the owner picks a style.

The backgrounds are real captures of the game, the portraits are the real Wilson model with its own face shapes, and the icons are the ones already in `assets/icons/`. The interface drawn over them, the day number, the need levels and the log entries are illustrative.

## Main proposal: "Vela remendada" (patched sail)

Everything on screen is something a castaway could have made from what washed ashore, drawn with the same thick ink outline as the game's icons.

| piece | what it is | backlog item it prepares |
| --- | --- | --- |
| Bottom bar | sail cloth with hem stitches and patches: current action, short reason | 6.2 |
| Portrait | Wilson's face in a life buoy, with an emotion badge | 6.3 |
| Needs | five corked bottles showing **what is left** (today's bars show the deficit); red when low | 6.2, 7.2 |
| Time speed | sailors' knots: anchor pauses, 1, 2 and 4 knots | 6.4 |
| Day | tally marks on drift wood, with sun or moon over the sea | 6.4 |
| Balloons | sea foam (think), taped photo (remember), splash (feel) | 6.5 |
| Why? | the note from a message in a bottle | 6.2 |
| Title and pause | a sail hoisted on a mast | 6.4 |
| Statistics | the ship's log book, ribbon tabs | 6.4 |

| | |
| --- | --- |
| ![playing](1_jogando.jpg) | ![dusk](2_entardecer.jpg) |
| ![why](3_por_que.jpg) | ![title](4_inicial.jpg) |
| ![pause](5_pausa.jpg) | ![log book](6_diario.jpg) |
| ![phone](7_celular.jpg) | ![lookout mode](8_modo_vigia.jpg) |

![pieces](9_pecas.jpg)

`8_modo_vigia.jpg` (the island in a porthole at the corner of the desktop) is an extra idea that is not in the backlog: it needs a borderless always-on-top window, desktop only.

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
python3 $S/screens.py && python3 $S/alts.py   # writes $WILSON_MOCKUP_WORK/out/
```
