# Batch 3 (crate, bottle, map): notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| crate | body 92, PART_LID 60 | 0.800 x 0.800 x 0.840 | mat_wood | SOCKET_LID, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03, ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT, ANCHOR_OPEN |
| bottle | body 124, PART_LID 60, PART_FILL_WATER_HALF 28, PART_FILL_WATER 28 | 0.111 x 0.111 x 0.320 | mat_cork, mat_glass, mat_water | SOCKET_LID, SOCKET_CONTENT, SOCKET_CONTENT_FULL, ANCHOR_GRIP |
| torn_map | body 52, PART_ROLLED 28 | 0.320 x 0.240 x 0.003 | mat_paper | ANCHOR_GRIP |
| shard_of_glass_s | body 64 | 0.220 x 0.155 x 0.034 | mat_glass | ANCHOR_GRIP |
| plank | body 44 | 0.800 x 0.200 x 0.050 | mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, ANCHOR_GRIP |
| stake | body 70 | 0.800 x 0.065 x 0.065 | mat_wood | SOCKET_ATTACHMENT_01, ANCHOR_GRIP |

## Mating and containment checks (read from the saved .blend files)

| Check | Numbers | Result |
|---|---|---|
| crate lid lip vs body inner rim | lip 0.7000 x 0.7000 m, rim 0.7000 x 0.7000 m | OK |
| crate ANCHOR_GRIP / ANCHOR_GRIP_02 symmetry | x +0.4000 / -0.4000, z 0.4000 / 0.4000, error 0.0001 mm | OK |
| bottle cork stem vs inner neck | stem diameter 0.0250 m, neck 0.0250 m, worst vertex gap 0.0000 mm | OK |
| PART_ROLLED vs neck clear span (flat to flat) | roll diameter 0.0220 m < span 0.0231 m (margin 0.55 mm per side) | OK |
| PART_ROLLED inside the bottle | Z 0.020 to 0.200 m (full level 0.200, neck 0.25) | OK |
| PART_FILL_WATER_HALF inside the inner walls | min distance to the walls 1.00 mm, above floor 0.50 mm, top Z 0.110 m | OK |
| PART_FILL_WATER inside the inner walls | min distance to the walls 1.00 mm, above floor 0.50 mm, top Z 0.200 m | OK |

## Checklist (brief section 10)

| Item | How | Result |
|---|---|---|
| 6 .blend and 6 .glb, exact names, script | file list | see table |
| Two runs give the same measures and counts | two exports per run compared byte by byte, and two separate runs compared by SHA-256 | identical |
| Sizes and triangle ranges (body; crate body + lid), plank and stake at most 0.8 m | script | size OK; triangles OK |
| Origin at the centre of the ground contact | script (vertices with Z <= 0.002) | OK |
| Flat shading, outward normals, no loose faces, no texture or UV | script (edge pairs, signed volume, GLB JSON) | OK |
| Only table materials, at most 3 per asset | script | OK |
| Required anchors and sockets (crate also has ANCHOR_GRIP_02) | script | OK |
| Hiding PART_LID, PART_FILL_* or PART_ROLLED leaves no hole | every mesh is closed on its own | OK |
| Mating faces of section 8 | script, table above | OK |
| Interior of crate and bottle visible from the game camera | eye on the lineups | crate: inner walls yes, floor no (accepted by the operator); bottle: water level and rolled map (third bottle in lineup_small) read through the glass, the glass itself is pale on sand |
| No forbidden suffix or .001, nothing extra in the GLB | script on GLB JSON | OK |
| Gray lineup: crate and bottle read as containers, shards unlike plank | eye on lineup_gray and lineup_small_gray | yes |

Shards: 0.125 x 0.056 m; 0.106 x 0.071 m; 0.089 x 0.065 m; crossing triangle pairs between shards: 0.

## Choices
- Triangle ranges count `body` (crate: body and lid); other PART_* meshes are listed apart (operator OK).
- Bottle: thick base with inner floor at Z 0.02, sloped shoulder from 0.20 to 0.25, diameters vertex to vertex.
- Water keeps 1 mm from the walls and 0.5 mm from the floor to avoid z-fighting.
- Glass is alpha blended (alpha 0.45) with backface culling; shard glass is opaque.
- PART_ROLLED stands upright with its base at the asset origin, so it drops onto SOCKET_CONTENT with no rotation.
- Every PART_* is exported visible; the game hides them by name.
- Plank and stake lie along X; the stake point is at +X. The stake origin is the centre of its ground face,
  which is not the middle of its length (the point lifts off the ground).

## Pending
- Godot import not tested.
