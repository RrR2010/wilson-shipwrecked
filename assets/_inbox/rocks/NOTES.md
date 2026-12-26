# Rock batch 1: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors |
|---|---|---|---|---|
| pebble_a | 36 | 0.145 x 0.108 x 0.090 | mat_stone | ANCHOR_GRIP, ANCHOR_HIT |
| pebble_b | 40 | 0.152 x 0.120 x 0.078 | mat_stone | ANCHOR_GRIP, ANCHOR_HIT |
| pebble_c | 32 | 0.128 x 0.110 x 0.098 | mat_stone | ANCHOR_GRIP, ANCHOR_HIT |
| flint_flake_a | 28 | 0.182 x 0.092 x 0.040 | mat_flint, mat_flint_edge | ANCHOR_GRIP, ANCHOR_HIT, SOCKET_HANDLE |
| flint_flake_b | 38 | 0.172 x 0.096 x 0.041 | mat_flint, mat_flint_edge | ANCHOR_GRIP, ANCHOR_HIT, SOCKET_HANDLE |
| flat_stone_a | 60 | 0.565 x 0.450 x 0.138 | mat_stone | ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_WORK, ANCHOR_HIT |
| flat_stone_b | 60 | 0.530 x 0.475 x 0.146 | mat_stone | ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_WORK, ANCHOR_HIT |
| flat_rock_a | 100 | 1.340 x 0.860 x 0.455 | mat_stone | ANCHOR_SIT, ANCHOR_WORK, ANCHOR_APPROACH |
| flat_rock_b | 100 | 1.480 x 0.750 x 0.430 | mat_stone | ANCHOR_SIT, ANCHOR_WORK, ANCHOR_APPROACH |
| boulder_a | 210 | 2.300 x 1.750 x 1.720 | mat_stone | ANCHOR_APPROACH |
| boulder_b | 210 | 2.080 x 1.660 x 1.880 | mat_stone | ANCHOR_APPROACH |
| boulder_c | 210 | 1.820 x 1.580 x 3.050 | mat_stone | ANCHOR_APPROACH |
| curious_stone_a | 82 | 0.132 x 0.102 x 0.088 | mat_stone, mat_stone_band | ANCHOR_GRIP |
| curious_stone_b | 80 | 0.130 x 0.102 x 0.092 | mat_stone, mat_stone_band | ANCHOR_GRIP |
| curious_stone_c | 90 | 0.132 x 0.100 x 0.092 | mat_crystal, mat_stone | ANCHOR_GRIP |
| mussel_rock_a | 230 | 0.900 x 0.710 x 0.445 | mat_shell, mat_stone | ANCHOR_APPROACH, ANCHOR_REACH |

Choices made (see the approved plan):
- Large rocks reach the minimum triangle count by splitting facets in their own plane, so the shape keeps few broad planes.
- `curious_stone_c` has a crystal face with three crystal points that break the silhouette; material colours follow the brief table.
- The hole of `curious_stone_b` points towards the 3/4 camera.
- Extra previews `lineup_small_*` show the hand-sized stones at a readable size.
- Previews use EEVEE (on Linux without a GPU it needs Mesa's software EGL), the Standard view transform; gray images are Rec.709 luminance.

Pending:
- Engine (Godot) import was not tested.
- `SOCKET_HANDLE` on the flake butt suits a knife or spear; a hatchet mount would need the handle across the flake.
- `ANCHOR_APPROACH` keeps rotation 0 as in the brief; the conventions say Wilson faces the asset root.

Only the `lineup*` previews are kept in the repository; `generate_rocks.py` renders the per-asset ones again.
