# Wilds: vegetation, cave and nesting cliff scenery, marks of passage (side tasks 3.2 to 3.4)

Built with the content pack helpers, Blender 5.2.1 LTS through the `bpy` module. Low poly, flat colours, no texture.

| Asset | Triangles | X x Y x Z (m) | Materials |
|---|---|---|---|
| fern_a | 2724 | 1.29 x 1.10 x 0.38 | mat_leaf, mat_leaf_light |
| fern_b | 2060 | 0.70 x 0.65 x 0.35 | mat_leaf, mat_leaf_light |
| flowers_white | 1064 | 0.42 x 0.40 x 0.32 | mat_heart, mat_leaf, mat_petal |
| flowers_coral | 912 | 0.46 x 0.37 x 0.39 | mat_heart, mat_leaf, mat_petal |
| flowers_yellow | 1368 | 0.40 x 0.50 x 0.24 | mat_heart, mat_leaf |
| bush_bloom | 2158 | 0.93 x 0.90 x 0.57 | mat_heart, mat_leaf, mat_leaf_light, mat_petal |
| broadleaf | 630 | 1.24 x 1.23 x 0.78 | mat_leaf, mat_leaf_light |
| mushroom_cluster | 644 | 0.36 x 0.30 x 0.29 | mat_fungus, mat_gill, mat_soil |
| shelf_fungus | 300 | 0.40 x 0.53 x 0.64 | mat_fungus, mat_gill, mat_leaf_moss, mat_wood_dark |
| stalagmites | 412 | 0.86 x 0.79 x 1.03 | mat_stone, mat_stone_wet |
| rock_pillar | 274 | 1.14 x 0.82 x 2.26 | mat_leaf_moss, mat_stone, mat_stone_dark |
| cliff_wall | 680 | 3.21 x 1.26 x 2.25 | mat_leaf_moss, mat_stone, mat_stone_dark |
| glow_fungus | 684 | 0.45 x 0.24 x 0.20 | mat_gill, mat_glow, mat_stone_dark |
| old_bones | 268 | 0.71 x 0.47 x 0.15 | mat_bone, mat_bone_dark |
| sea_stack_a | 824 | 1.43 x 1.16 x 2.72 | mat_fiber, mat_guano, mat_stone, mat_stone_dark |
| sea_stack_b | 828 | 1.43 x 1.11 x 1.86 | mat_fiber, mat_guano, mat_stone, mat_stone_dark |
| nest_ledge | 1232 | 1.33 x 0.81 x 0.46 | mat_feather, mat_fiber, mat_guano, mat_stone |
| guano_rock | 168 | 0.96 x 0.76 x 0.59 | mat_guano, mat_stone, mat_stone_dark |
| feather_litter | 200 | 0.46 x 0.48 x 0.02 | mat_feather, mat_guano |
| ash_ring | 344 | 0.81 x 0.80 x 0.11 | mat_ash, mat_char, mat_stone |
| food_scraps | 832 | 0.45 x 0.32 x 0.08 | mat_bone, mat_flesh, mat_husk, mat_shell |
| sand_scratches | 276 | 1.11 x 0.63 x 0.04 | mat_sand |
| gull_tracks | 324 | 1.14 x 0.23 x 0.01 | mat_sand |
| crab_tracks | 792 | 1.10 x 0.36 x 0.01 | mat_sand |

## Checks (computed by the script)

| Item | Result |
|---|---|
| Origin at the centre of the ground contact, Z = 0 | OK |
| Closed shells, outward normals | OK |
| At most 4 materials | OK |
| GLB: exact nodes, no texture, UV or animation | OK |
| Two exports of every asset give the same GLB bytes | OK |
