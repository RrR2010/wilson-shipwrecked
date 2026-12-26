# Landscape batch: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
Detail level follows MODELING_CONVENTIONS.md item 12; the spring was approved first, then the other nine.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| spring | 1884 (body 1624, PART_FILL_WATER 260) | 1.219 x 1.331 x 0.644 | mat_leaf, mat_stone, mat_stone_dark, mat_water | SOCKET_CONTENT, SOCKET_CONTENT_FULL, ANCHOR_REACH, ANCHOR_APPROACH |
| shipwreck_structural_section | 3914 (body 3914) | 7.729 x 3.830 x 3.130 | mat_cloth, mat_fiber, mat_leaf, mat_metal, mat_wood, mat_wood_dark | ANCHOR_APPROACH |
| cave_mouth | 7176 (body 7176) | 6.488 x 3.823 x 3.636 | mat_leaf, mat_leaf_light, mat_leaf_moss, mat_stone, mat_stone_dark, mat_stone_light | ANCHOR_APPROACH |
| ground_cluster_a | 196 (body 196) | 0.949 x 0.930 x 0.517 | mat_leaf, mat_leaf_light | none |
| ground_cluster_b | 216 (body 216) | 1.022 x 0.852 x 0.714 | mat_leaf, mat_leaf_light | none |
| ground_cluster_c | 100 (body 100) | 0.463 x 0.520 x 0.328 | mat_leaf, mat_leaf_light | none |
| berry_bush | 1816 (body 1144, PART_UNIT_01..06 112 each) | 0.953 x 1.004 x 0.811 | mat_flesh, mat_leaf, mat_leaf_light, mat_wood | ANCHOR_REACH, ANCHOR_APPROACH |
| mushroom | 130 (body 130) | 0.110 x 0.109 x 0.139 | mat_fungus, mat_fungus_stem | ANCHOR_GRIP |
| red_mushroom | 170 (body 170) | 0.101 x 0.096 x 0.145 | mat_fungus, mat_fungus_stem | ANCHOR_GRIP |
| fiber_vine | 668 (body 668) | 0.450 x 0.488 x 0.116 | mat_fiber, mat_leaf, mat_leaf_light | ANCHOR_GRIP |

## Common checks (all ten assets, computed by the script)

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
| spring: ring within 15% of 1.2 m, boulder at most 0.7 m | 1.22 x 1.33, boulder 0.644 m | OK |
| spring: front stones at most 0.2 m | highest at y > 0.30: 0.195 m | OK |
| spring: water visible from the front at 32 / 38 degrees | 94% / 95% | OK |
| spring: pool edge closed by stones below the surface | 0 open directions of 360 | OK |
| wreck: supported on the ground along its length | 22 contact vertices over 7.0 m | OK |
| cave: 2.2 x 2.2 m mouth free in its first 0.3 m | 0 blocked rays of 1806 | OK |
| cave: 1.0 x 1.8 m path free down to 0.3 m from the back wall | 0 blocked rays of 693 | OK |
| cave: recess 1.0 to 1.5 m behind the mouth, closed back wall | 1.48 m | OK |
| berry_bush: six identical bunches (saved .blend, vertex by vertex) | 6 units, 1 shape | OK |
| berry_bush: each bunch seen from the front at 35 degrees | 65%, 71%, 66%, 69%, 66%, 66% | OK |
| berry_bush: bunches between 0.3 and 0.8 m | 0.39 to 0.78 m | OK |

## Choices
- Triangles above the brief's references (item 12); the three ground clusters stay under their ceilings (200 / 250 / 100).
- Operator allowances: up to 6 materials on the wreck and the cave; rope only tied; barnacles and algae on the wreck;
  second stone tone and moss on the cave.
- Wreck barnacles use mat_cloth (pale) to stay at 6 materials. Its rope is mat_fiber in a straw tone; the vine's mat_fiber is green.
- The cave's second stone tone is mat_stone_light and its moss is mat_leaf_moss (new slot names).
- mat_stone_dark: cave interior, and the wet bed of the spring.
- cave_mouth (2026-12-26): moss draped on the stone instead of loose plates; uneven lining, fallen stones and hanging
  teeth instead of a smooth box. The mouth stays 2.2 x 2.2 m; stones narrow the deeper part.
- PART_FILL_WATER (spring) and PART_UNIT_01..06 (berry bush) can be hidden without leaving a hole.
- previews/spring_close_color.png and big_close_color.png are close views on top of the brief's lineups.
- Readability at a quarter size, the two mushroom silhouettes in gray: judged by eye on the previews.
- Two separate runs gave byte identical GLBs (compared by SHA-256, outside the script).
