# States and assembly batch: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| knot_wrap_a | body 812 | 0.158 x 0.106 x 0.138 | mat_fiber, mat_fiber_dark | none |
| knot_wrap_b | body 870 | 0.242 x 0.110 x 0.136 | mat_fiber, mat_leaf | none |
| post_mound_a | body 442 | 0.350 x 0.354 x 0.084 | mat_soil, mat_soil_dark, mat_stone | none |
| thatch_panel_a | body 970 | 1.000 x 0.736 x 0.096 | mat_leaf, mat_leaf_straw, mat_leaf_straw_dark, mat_wood | ANCHOR_SIT |
| thatch_panel_b | body 970 | 1.000 x 0.737 x 0.096 | mat_leaf, mat_leaf_straw, mat_leaf_straw_dark, mat_wood | ANCHOR_SIT |
| cloth_draped_a | body 896 | 1.403 x 1.025 x 0.303 | mat_cloth, mat_cloth_blue, mat_cloth_shade, mat_fiber | SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, ANCHOR_SIT |
| cloth_rolled_a | body 972 | 0.515 x 0.201 x 0.182 | mat_cloth, mat_cloth_blue, mat_cloth_shade, mat_fiber | ANCHOR_GRIP |
| site_marker_a | body 578 | 0.969 x 0.972 x 0.281 | mat_sand, mat_soil, mat_stone, mat_wood | ANCHOR_APPROACH |
| drained_half_a | body 92, PART_PULP 252 | 0.259 x 0.259 x 0.144 | mat_flesh, mat_flesh_shade, mat_husk, mat_husk_rim | ANCHOR_GRIP, SOCKET_CONTENT |
| drained_half_b | body 92, PART_PULP 252 | 0.303 x 0.310 x 0.144 | mat_flesh, mat_flesh_shade, mat_husk, mat_husk_rim | ANCHOR_GRIP, SOCKET_CONTENT |
| crate_cracked_a | body 1480, PART_LID 236 | 0.916 x 0.889 x 0.850 | mat_fiber, mat_metal, mat_wood, mat_wood_dark | SOCKET_LID, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03, ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT, ANCHOR_OPEN |
| crate_cracked_b | body 2090, PART_LID 396 | 0.916 x 0.876 x 0.850 | mat_fiber, mat_metal, mat_wood, mat_wood_dark | SOCKET_LID, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03, ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT, ANCHOR_OPEN |
| rain_puddle_a | body 252, PART_FILL_WATER 60 | 0.500 x 0.468 x 0.032 | mat_sand, mat_soil, mat_stone, mat_water | SOCKET_CONTENT, SOCKET_CONTENT_FULL, ANCHOR_REACH, ANCHOR_APPROACH |
| rain_puddle_b | body 404, PART_FILL_WATER 76 | 0.800 x 0.910 x 0.036 | mat_sand, mat_soil, mat_stone, mat_water | SOCKET_CONTENT, SOCKET_CONTENT_FULL, ANCHOR_REACH, ANCHOR_APPROACH |
| round_stone_a | body 84 | 0.217 x 0.223 x 0.198 | mat_stone, mat_stone_dark, mat_stone_light | ANCHOR_GRIP, ANCHOR_HIT |
| round_stone_b | body 98 | 0.262 x 0.276 x 0.267 | mat_stone, mat_stone_dark, mat_stone_light | ANCHOR_GRIP, ANCHOR_HIT |

## Common checks (all assets, computed by the script)

| Item | Result |
|---|---|
| origin (knot_wrap: ring centre; others: ground contact centred, Z = 0) | OK |
| closed shells, outward normals, no degenerate face | OK |
| at most 4 materials, same in the GLB | OK |
| anchors and sockets | OK |
| no texture, UV or animation; no forbidden suffix | OK |
| GLB has exactly the asset's nodes | OK |

## Fits, measured by the script

| Item | Numbers | Result |
|---|---|---|
| knot_wrap_a: inner radius against the sticks | 35.7 mm (stick nominal 35 mm) | OK |
| knot_wrap_b: inner radius against the sticks | 35.6 mm (stick nominal 35 mm) | OK |
| post_mound_a: hole radius | 36.0 mm | OK |
| existing pole, for reference: largest section across | 113 mm over its bends | OK |
| thatch: right side of a meets left side of b | 0.0000 mm | OK |
| thatch: right side of b meets left side of a | 0.0000 mm | OK |
| thatch: right side of a meets left side of a | 0.0000 mm | OK |
| thatch: right side of b meets left side of b | 0.0000 mm | OK |
| cloth_draped_a: clear of both support sticks | closest vertex 41.0 mm from a pole axis | OK |
| drained_half_a: husk equals coconut_half_a | 0.0000 mm | OK |
| drained_half_b: husk equals coconut_half_b | 0.0000 mm | OK |
| drained halves: same cut face a vs b | 0.0000 mm | OK |
| crate_cracked_a: lid seat and rim equal to crate | 0.0000 mm | OK |
| crate_cracked_a: same overall size as crate | 0.916 x 0.889 x 0.850 | OK |
| crate_cracked_b: lid seat and rim equal to crate | 0.0000 mm | OK |
| crate_cracked_b: same overall size as crate | 0.916 x 0.876 x 0.850 | OK |
| rain_puddle_a: water above the floor, width | 16/16 points, 0.50 m | OK |
| rain_puddle_b: water above the floor, width | 20/20 points, 0.80 m | OK |

## Choices
- knot_wrap_*: origin at the ring centre, stick along Blender +Y (brief), so it is not ground based.
- cloth_draped_a: sticks run along Y at X = +-0.45, axis 0.25 m high; SOCKET_SUPPORT_01/02 mark them.
  It reads as a low cot or awning; ANCHOR_SIT is on the belly.
- thatch_panel_*: the side faces of the base are identical; leaves stay inside them. ANCHOR_SIT on top.
- drained_half_*: the husk is the intact coconut half; PART_PULP is the scraped remainder and can be hidden.
- crate_cracked_*: built by the crate generator with snapped boards, so lid, sockets and anchors are unchanged.
  Level b also loses the rope turn and one top corner block. The cracks are geometry because the brief asks for them.
- round_stone_*: a small flat facet keeps them still when placed.
- drained_half and crate_cracked carry a state in the name, which convention 1 avoids; the brief names them so.
- The five models the brief asked to adjust are back in their own folders (beach, salvage, wood_tools); the shelter
  test uses the new versions.
- rain_puddle_*, drained_half_*, cloth_rolled_a, site_marker_a and round_stone_*: anchors follow the existing
  pieces of the same kind (the brief only fixes the ones for thatch, draped cloth, knots and post mound).

## Previews
- previews/lineup_color.png, lineup_gray.png: the 16 files at one scale, with a 1.7 m figure.
- previews/lineup_small_color.png, lineup_small_gray.png: the small pieces, closer.
- previews/shelter_test.png: a shelter assembled from existing pieces plus this batch.
