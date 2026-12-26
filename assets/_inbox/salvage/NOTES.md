# Batch 6 (wreck finds): notes

Modelled by Muse (Meta), outside the repository, from a self contained prompt, in one pass. Files renamed on arrival.

| Asset | Triangles | Size X x height x depth (m, glTF y-up) |
|---|---|---|
| leather_ball | 1696 | 0.30 x 0.28 x 0.31 |
| ship_bell | 778 | 0.31 x 0.35 x 0.31 |
| buoy | 768 | 0.37 x 0.57 x 0.36 |
| old_boot | 565 | 0.15 x 0.27 x 0.36 |
| old_hat | 552 | 0.43 x 0.15 x 0.43 |
| broken_mirror | 153 | 0.36 x 0.05 x 0.28 |
| old_coin | 325 | 0.12 x 0.03 x 0.12 |
| pipe_salvage | 462 | 0.91 x 0.14 x 0.15 |

`generate_salvage.py` builds all eight; it was not run here.

## Checked on arrival (GLB)
- Names, parts, anchors and sockets as asked; up to three named materials; no texture or animation; lowest point at the ground.

## Adjusted (states and assembly batch)
- `leather_ball`: closed ball with sunk seams, cross stitches and a stitched patch that follow the surface.

## To adjust (seen in close renders)
- Some meshes have open edges (hat, boot, mirror); materials are double sided.
- Godot import not tested.
