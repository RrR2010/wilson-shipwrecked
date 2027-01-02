# Constructions assembled part by part: notes

Four test constructions where the thing does not morph between stages: separate objects appear one by one, each on
its own socket, in an order where every part already rests on something. Wilson carries the part and places it.
Presentation and assets only: nothing in `src/` or `content/` changed.

Blender 5.2.1 LTS through the `bpy` module (Python). Runtime copies of the GLBs and of `recipes.json` are in
`assets/models/drafts/builds/` (Godot ignores `assets/_inbox`). `.import` files are not committed: Godot writes them
on the first open.

| Id (recipes.json) | Name | Parts placed | Game work it could dress |
|---|---|---|---|
| drying_rack | Varal de secagem | 11 | `food_rack` |
| campfire | Fogueira com espeto | 21 | none yet |
| rain_catch | Coletor de chuva | 16 | `rain_catch` |
| hut | Cabana de palha (A frame, 2.9 x 2.5 m, 1.7 m high) | 30 | `rain_shelter` |

## How the engine can use them

1. `glb/site_<id>.glb` is the mark on the ground: scratched outline and pebbles, plus one `SOCKET_<ROLE>_NN` per step
   and one `ANCHOR_APPROACH_NN` where Wilson stops (just outside the finished footprint, behind or beside it).
2. `recipes.json` lists the steps in order: `part` (GLB name), `socket`, `approach`, `needs` (earlier steps the part
   touches), optional `scale`, `slot` (the slot of `content/catalogue.json` it corresponds to) and `with` (small parts
   placed in the same step, like the cord of a fish).
3. A part is placed by giving its origin the socket transform (then `scale`). `needs` allows any order that respects it.
4. Wilson holds a part by its `ANCHOR_GRIP`; the game clips `walk_carry` and `put_down` are enough.

The game today fills 3 or 4 slots per work. These builds have many more placements; how to map them (several parts per
slot, or more slots) is a design decision that was left open.

## New parts (everything else is an existing model, read from the repository)

| Asset | Triangles | Materials | Anchors and sockets |
|---|---|---|---|
| stick_a, stick_long_a, stick_short_a (1.3, 2.1 and 0.56 m) | 174 to 206 | mat_wood* | ANCHOR_GRIP, SOCKET_ATTACHMENT_01/02 |
| stick_fork_a (1.1 m forked stick) | 150 | mat_wood* | ANCHOR_GRIP, SOCKET_ATTACHMENT_01/02 |
| vine_line_a (1.6 m taut vine) | 848 | mat_leaf*, mat_fiber_dark | ANCHOR_GRIP, SOCKET_ATTACHMENT_01/02 |
| cord_tie_a (hanging cord) | 206 | mat_fiber* | ANCHOR_GRIP, SOCKET_ATTACHMENT_01/02 |
| lashing_a (cord around a post; origin at the ring centre) | 292 | mat_fiber | ANCHOR_GRIP |
| cloth_funnel_a (sailcloth tied at four corners) | 604 | mat_cloth*, mat_fiber, mat_water | ANCHOR_GRIP, SOCKET_ATTACHMENT_01/02 |

`cloth_funnel_a` is shaped for the four posts of the rain catcher; it is not a general cloth.

## Going into the hut (`wilson_enter.py`)

He walks to the door, turns, crouches, backs in, sits, lies down and sleeps. Three clips are new and live only in that
script: `crouch_down`, `crouch_walk` (played backwards) and `crouch_sit`. The game's Wilson does not have them.

- Checked: on every film frame (12 per second) his skinned mesh crosses no part of the finished hut; the mat and the
  mounds are what he stands and lies on, and are left out.
- Not checked: foot sliding of the new crouched walk, the joins between clips in Godot, and his eyelids while asleep
  (the preview keeps the face as it is).

## Checks (run by `generate_builds.py`)

- Every step's part touches the ground or a part placed before it (within 2.5 cm): nothing floats and nothing is
  placed before its support.
- The new parts are closed shells with outward normals.
- Not checked: interpenetration depth between parts, Wilson's walking path between parts, reach height of each
  placement, and how it looks in the Godot renderer.

## Run

    python generate_builds.py            # parts, marks, recipes.json
    python render_builds.py film OUT ID  # frames of Wilson building one construction
    python render_builds.py stills OUT   # one picture per step
    python wilson_enter.py check         # does he get into the hut without crossing it
    python wilson_enter.py film OUT      # frames of the way in
