# Scenery batch: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
Rules: MODELING_CONVENTIONS.md section 9. The cave_mouth adjustment of the same request lives in `../landscape/`.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| tree_a | 2440 (body 424, PART_CANOPY 2016) | 4.790 x 4.088 x 4.683 | mat_leaf, mat_leaf_dark, mat_leaf_light, mat_wood | none |
| tree_b | 1582 (body 440, PART_CANOPY 1142) | 3.642 x 3.001 x 5.463 | mat_leaf, mat_leaf_dark, mat_wood | none |
| tree_c | 1596 (body 452, PART_CANOPY 1144) | 5.463 x 2.975 x 5.084 | mat_leaf, mat_leaf_light, mat_wood | none |
| shrub_a | 920 (body 920) | 1.057 x 1.038 x 0.801 | mat_leaf, mat_leaf_dark, mat_leaf_light | none |
| shrub_b | 1170 (body 1170) | 1.187 x 1.066 x 0.878 | mat_leaf, mat_leaf_dark, mat_leaf_light, mat_wood | none |
| sea_rock | 3460 (body 3460) | 4.817 x 4.628 x 2.279 | mat_leaf, mat_shell, mat_stone, mat_stone_dark | ANCHOR_SIT, ANCHOR_APPROACH |
| tide_pool | 3396 (body 3240, PART_FILL_WATER 156) | 4.771 x 5.092 x 0.617 | mat_leaf, mat_shell, mat_stone, mat_water | ANCHOR_APPROACH |
| coast_rock_a | 1240 (body 1240) | 2.341 x 2.228 x 3.037 | mat_leaf, mat_stone, mat_stone_dark, mat_stone_light | none |
| coast_rock_b | 1176 (body 1176) | 2.636 x 2.384 x 2.412 | mat_leaf, mat_stone, mat_stone_dark, mat_stone_light | none |
| coast_rock_c | 1154 (body 1154) | 2.051 x 2.331 x 1.559 | mat_leaf, mat_stone, mat_stone_dark, mat_stone_light | none |
| tideline_a | 1030 (body 1030) | 1.449 x 0.655 x 0.087 | mat_leaf, mat_shell, mat_stone, mat_wood | none |
| tideline_b | 1076 (body 1076) | 1.502 x 0.539 x 0.080 | mat_leaf, mat_shell, mat_stone, mat_wood | none |
| branch_a | 410 (body 410) | 1.641 x 0.757 x 0.227 | mat_leaf, mat_leaf_dark, mat_wood, mat_wood_light | none |
| branch_b | 344 (body 344) | 1.217 x 0.844 x 0.219 | mat_leaf, mat_leaf_dark, mat_wood, mat_wood_light | none |

## Common checks (computed by the script)

| Item | Result |
|---|---|
| size | OK |
| ceiling | OK |
| origin | OK |
| closed | OK |
| parts_hidden | OK |
| materials | OK |
| anchors | OK |
| names_and_glb | OK |

## Checks per asset

| Item | Numbers | Result |
|---|---|---|
| tree_a: height 4 to 5.5 m | 4.68 m | OK |
| tree_a: trunk radius up to 0.4 m | 0.25 m at 0.75 m | OK |
| tree_a: canopy is its own node, clear of Wilson (1.7 m) | pivot 2.60 m, lowest leaf 2.57 m | OK |
| tree_b: height 4 to 5.5 m | 5.46 m | OK |
| tree_b: trunk radius up to 0.4 m | 0.26 m at 0.75 m | OK |
| tree_b: canopy is its own node, clear of Wilson (1.7 m) | pivot 2.20 m, lowest leaf 2.08 m | OK |
| tree_c: height 4 to 5.5 m | 5.08 m | OK |
| tree_c: trunk radius up to 0.4 m | 0.25 m at 0.75 m | OK |
| tree_c: canopy is its own node, clear of Wilson (1.7 m) | pivot 2.40 m, lowest leaf 2.48 m | OK |
| sea_rock: radius 2.4 m | 2.57 m | OK |
| sea_rock: flat seat of 0.45 x 0.40 m | height varies 0.000 m | OK |
| sea_rock: stair up to the seat | 0.55, 1.10, 1.65, seat 2.20 m | OK |
| tide_pool: radius 2.6 m | 2.63 m | OK |
| tide_pool: rim closed below the water level | 0 open directions of 360 | OK |
| coast_rock_a: 1.5 to 3 m tall | 3.04 m | OK |
| coast_rock_b: 1.5 to 3 m tall | 2.41 m | OK |
| coast_rock_c: 1.5 to 3 m tall | 1.56 m | OK |
| tideline_a: low and 1 to 1.6 m long | 1.45 m long, 0.09 m high | OK |
| tideline_b: low and 1 to 1.6 m long | 1.50 m long, 0.08 m high | OK |
| branch_a: low and 1 to 1.6 m long | 1.64 m long, 0.23 m high | OK |
| branch_b: low and 1 to 1.6 m long | 1.22 m long, 0.22 m high | OK |

## Choices
- Trees: `PART_CANOPY` pivots at the base of the foliage, for sway and fade; roots spread up to 0.85 m, flat on the ground.
- sea_rock: the step became a stair of three treads, because the seat is 2.2 m up. ANCHOR_SIT +Y looks away from the stair.
- Tide pool colour is the `tide_water` of content/diorama_look.json, in the `mat_water` slot.
- Shrubs, coast rocks, tide lines and branches are pure scenery: no anchors.
- Previews: lineups only (section 9, item 9).
- Weak point: in the gray lineup the tide pool water is close to the stone value; the colour render reads well.
