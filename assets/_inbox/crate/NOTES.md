# Batch 3 (crate, bottle, map): notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

Second version: the operator replaced the brief where they conflict (one face bevels, corner pieces, nails, diagonal,
uneven boards, carved faces, mat_wood_dark and mat_metal, up to 4 materials, new triangle references).

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| crate | body 1260, PART_LID 204 | 0.916 x 0.889 x 0.850 | mat_fiber, mat_metal, mat_wood, mat_wood_dark | SOCKET_LID, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03, ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT, ANCHOR_OPEN |
| bottle | body 300, PART_LID 60, PART_FILL_WATER_HALF 28, PART_FILL_WATER 28 | 0.122 x 0.125 x 0.320 | mat_cork, mat_glass, mat_water | SOCKET_LID, SOCKET_CONTENT, SOCKET_CONTENT_FULL, ANCHOR_GRIP |
| torn_map | body 148, PART_ROLLED 100 | 0.320 x 0.240 x 0.033 | mat_paper, mat_paper_ink | ANCHOR_GRIP |
| shard_of_glass_s | body 138 | 0.204 x 0.120 x 0.043 | mat_glass | ANCHOR_GRIP |
| plank | body 154 | 0.800 x 0.196 x 0.057 | mat_metal, mat_wood, mat_wood_dark | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, ANCHOR_GRIP |
| stake | body 140 | 0.800 x 0.072 x 0.076 | mat_metal, mat_wood, mat_wood_dark | SOCKET_ATTACHMENT_01, ANCHOR_GRIP |

## Mating and containment checks (read from the saved .blend files)

| Check | Numbers | Result |
|---|---|---|
| crate lid lip vs body inner rim | lip 0.7000 x 0.7000 m, rim 0.7000 x 0.7000 m | OK |
| crate cavity stays free above the floor | closest body vertex to the axis at 0.3500 m (inner face 0.35 m) | OK |
| crate ANCHOR_HIT on the surface | distance 0.0004 mm | OK |
| crate ANCHOR_OPEN on the lid | distance 0.0001 mm | OK |
| crate ANCHOR_GRIP and _02 inside the handle grips | distance to the grip surface 19.1 / 19.1 mm (grip radius 30 mm) | OK |
| crate ANCHOR_GRIP / ANCHOR_GRIP_02 symmetry | x +0.4300 / -0.4300, z 0.4750 / 0.4750, error 0.0001 mm | OK |
| bottle cork stem vs inner neck | stem diameter 0.0250 m, neck 0.0250 m, worst vertex gap 0.0000 mm | OK |
| PART_ROLLED vs neck clear span (flat to flat) | roll diameter 0.0220 m < span 0.0231 m (margin 0.55 mm per side) | OK |
| PART_ROLLED inside the bottle | Z 0.020 to 0.200 m (full level 0.200, neck 0.25) | OK |
| PART_FILL_WATER_HALF inside the inner walls | min distance to the walls 1.00 mm, above floor 0.50 mm, top Z 0.110 m | OK |
| PART_FILL_WATER inside the inner walls | min distance to the walls 1.00 mm, above floor 0.50 mm, top Z 0.200 m | OK |

## Checklist

| Item | How | Result |
|---|---|---|
| 6 .blend and 6 .glb, exact names, script | file list | see table |
| Two runs give the same measures and counts | two exports per run compared byte by byte, and two separate runs compared by SHA-256 | identical |
| Sizes within 15% (map height excluded), plank and stake at most 0.8 m | script | OK |
| Triangles within the operator's reference | script | above or below the reference (not a hard limit): crate |
| Origin at the centre of the ground contact | script (vertices with Z <= 0.002) | OK |
| Flat shading, closed outward shells, no degenerate face, no texture or UV | script (edge pairs, signed volume, GLB JSON) | OK |
| Named materials only, at most 4 per asset | script | OK |
| Required anchors and sockets | script | OK |
| Hiding PART_LID, PART_FILL_* or PART_ROLLED leaves no hole | every mesh is a set of closed shells | OK |
| Mating faces | script, table above | OK |
| Interior of crate and bottle visible from the game camera | eye on the lineups | crate: inner walls yes, floor no; bottle: water level and rolled map read through the glass |
| No forbidden suffix or .001, nothing extra in the GLB | script on GLB JSON | OK |
| Gray lineup: crate and bottle read as containers, shards unlike plank | eye on lineup_gray and lineup_small_gray | yes |

Shards: 0.129 x 0.021 m; 0.106 x 0.071 m; 0.058 x 0.043 m; 0.042 x 0.027 m; crossing triangle pairs between shards: 0.

## Choices
- Crate: closed core (no gap crosses a wall), uprights and corner blocks, crooked rails, uneven boards (two snapped),
  diagonals on front and back, nails, one rope lashing with a knot, rope handles with wooden grips, plank lid with
  battens and a compass mark. Lid lip, cavity, sockets and ANCHOR_HIT / ANCHOR_OPEN are unchanged.
- ANCHOR_GRIP and _02 are at (+-0.430, 0, 0.475), the centre of the wooden grips (were +-0.400, 0, 0.400).
- Bottle: irregular facets on the outside only; the inside, the neck and the cork stem stay exact octagons.
- Plank sockets moved in to x = +-0.30 because the ends are splintered; stake SOCKET_ATTACHMENT_01 to x = -0.375 + origin shift.
- PART_ROLLED stands upright with its base at the asset origin; every PART_* is exported visible.
- Map ink uses mat_paper_ink; nails use mat_metal; ropes use mat_fiber.

## Pending
- Godot import not tested.
