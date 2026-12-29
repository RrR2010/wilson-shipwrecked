# Pilot batch: bucket (test of the asset skills)

Draft only: nothing in the game references it. Built with `review-asset`, `model-hard-surface` and
`model-composite`, by the same agent that wrote those skills, so it is not a blind test.

Run: `python generate_bucket.py` with the `bpy` module 5.2.1. The `blender --background` command line was not tested.

| Item | Value |
|---|---|
| Parts | `body`, `PART_HANDLE` (under `SOCKET_HANDLE`), `PART_FILL_WATER` |
| Anchors and sockets | `ANCHOR_GRIP`, `ANCHOR_APPROACH`, `SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`, `SOCKET_HANDLE` |
| Size (m) | about 0.47 x 0.40 x 0.70 with the handle up |
| Materials | `mat_wood`, `mat_wood_dark`, `mat_iron`, `mat_water` |
| Triangles | 1220 (guardrail for common objects is 1000: the bevelled staves take most of it) |

## Choices to confirm
- Catalog row `bucket`; shape from Reference 10.
- The handle swings -90 to 90 degrees. `SOCKET_HANDLE` reuses the tool-assembly name with hinge extras,
  because the conventions have no name for a swinging handle.

## Checked
- `check_mesh.py --class common --require ANCHOR_GRIP,SOCKET_CONTENT,SOCKET_CONTENT_FULL`: no errors, one warning (triangles).
- Handle sweep in 5 degree steps: nothing crossed. A narrower handle was rejected by the same check.
- `review_asset.py` views looked at; two runs of the generator gave the same GLB (SHA-256).

## Not checked
- Godot import, behaviour in game, how Wilson holds it.
