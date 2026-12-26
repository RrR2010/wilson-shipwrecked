# Landscape batch: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
So far only `spring` (first piece, waiting for the operator's OK). Detail level follows MODELING_CONVENTIONS.md item 12.

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| spring | body 1624, PART_FILL_WATER 260 | 1.219 x 1.331 x 0.644 | mat_leaf, mat_stone, mat_stone_dark, mat_water | SOCKET_CONTENT, SOCKET_CONTENT_FULL, ANCHOR_REACH, ANCHOR_APPROACH |

## Checklist (computed by the script)

| Item | Numbers | Result |
|---|---|---|
| Size within 15% of 1.2 m ring, boulder at most 0.7 m | 1.219 x 1.331 x 0.644 | OK |
| Front stones at most 0.2 m | highest at y > 0.30: 0.195 m | OK |
| Origin at the centre of the ground contact | centre +0.0000, +0.0000 m | OK |
| Closed outward shells, flat shading, no degenerate face | edge pairs and signed volume | OK |
| At most 4 materials | mat_leaf, mat_stone, mat_stone_dark, mat_water | OK |
| Water visible from the front at 32 / 38 degrees | 94% / 95% | OK |
| Pool edge closed by stones below the surface | 0 open directions of 360 | OK |
| Hiding PART_FILL_WATER leaves a dry closed pool | bed is one closed solid | OK |
| Names, no forbidden suffix, nothing extra in the GLB | ANCHOR_APPROACH, ANCHOR_REACH, body, PART_FILL_WATER, SOCKET_CONTENT, SOCKET_CONTENT_FULL, spring | OK |

## Choices
- Triangles above the brief's 200-600 reference (item 12), as in the approved plan.
- mat_stone_dark (listed in the brief for the cave) is used for the wet bed and the core of the boulder crack.
- PART_FILL_WATER holds the pool, the trickle from the spout and the splash drops, so hiding it leaves a dry spring.
- previews/spring_close_color.png is a close view requested by the operator, on top of the lineups.
- Two separate runs gave a byte identical GLB (compared by SHA-256, outside the script).
