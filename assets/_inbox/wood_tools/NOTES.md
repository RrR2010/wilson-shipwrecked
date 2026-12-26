# Batch 4 (wood and tool): notes

Modelled by Muse (Meta), outside the repository, from a self contained prompt. Files renamed on arrival.

| Asset | Triangles | Size X x height x depth (m, glTF y-up) |
|---|---|---|
| hatchet | 452 | 0.29 x 0.11 x 0.62 |
| driftwood | 450 | 1.13 x 0.30 x 0.26 |
| pole | 136 | 0.11 x 0.11 x 1.22 |
| old_stump | 297 | 0.75 x 0.46 x 0.73 (with roots) |
| rotten_log | 384 | 1.62 x 0.44 x 0.50 |

`generate_wood_tools.py` builds all five and writes GLB, blend and previews next to itself; it was not run here.

## Checked on arrival (GLB)
- Names, anchors and sockets as asked; up to four named materials; no texture or animation.
- Lowest point at the ground (within 1 mm).
- All materials are double sided, so the flat bark and moss patches of the log show from both sides.

## To adjust
- `driftwood`: cracks added (states and assembly batch). Its stubs and chips are still open shells, as before.
- `rotten_log` bark and moss are flat patches.
- `pole` is about 11 cm across its bends (7 cm asked for the stick).
- Godot import not tested.
