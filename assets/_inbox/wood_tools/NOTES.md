# Batch 4 (wood and tool): notes

Modelled by Muse (Meta), outside the repository, from a self contained prompt. Files renamed on arrival.

| Asset | State | Triangles | Size X x Y x Z (m) |
|---|---|---|---|
| hatchet | approved by the operator as the first piece | 457 | 0.286 x 0.616 x 0.107 |
| driftwood, pole, old_stump, rotten_log | not delivered yet | | |

`generate_hatchet.py` writes `hatchet.glb`, `hatchet.blend` and a preview next to itself; it was read here but not run.

## Checked on arrival (GLB)
- Names, parts and the four anchors and sockets as asked; four named materials; no texture or animation.
- Lowest point 1 mm above Z = 0.

## To adjust
- The knot of `PART_BINDING` floats a little off the rope loops.
- The origin is on the handle axis, about 4 cm from the centre of the ground contact.
- The small branch stub on the handle has an open base, hidden inside the handle.
- Godot import not tested.
