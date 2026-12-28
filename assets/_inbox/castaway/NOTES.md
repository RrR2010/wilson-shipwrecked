# Castaway objects (side task 2.1): notes

Models of the objects in docs/asset-catalog/INVENTORY.md that had none, built with the content pack helpers.
Blender 5.2.1 LTS, run through the `bpy` module (Python); the `blender --background --python` command line was NOT
tested. Delivered in batches.

| Asset | Triangles | X x Y x Z (m) | Tier | Materials | Parts besides `body` | Anchors and sockets |
|---|---|---|---|---|---|---|
| suitcase_luggage | 970 | 0.660 x 0.507 x 0.227 | M | mat_brass_light, mat_cloth, mat_leather, mat_wood_dark | PART_LID | SOCKET_LID, SOCKET_CONTENT, ANCHOR_GRIP |
| umbrella_found_a | 636 | 1.105 x 0.873 x 0.816 | M | mat_cloth, mat_metal, mat_paint, mat_wood | - | ANCHOR_GRIP, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04 |
| umbrella_found_b | 466 | 0.909 x 0.226 x 0.185 | M | mat_cloth, mat_metal, mat_paint, mat_wood | - | ANCHOR_GRIP |
| bucket | 724 | 0.384 x 0.351 x 0.479 | M | mat_metal, mat_water, mat_wood, mat_wood_dark | PART_FILL_WATER | ANCHOR_GRIP, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| sealed_metal_container | 408 | 0.387 x 0.434 x 0.476 | M | mat_brass_light, mat_metal, mat_metal_rust_dark, mat_paint | - | ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT |
| sign_panel | 198 | 0.846 x 0.215 x 0.365 | M | mat_paint, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP |
| metal_scrap | 190 | 0.393 x 0.307 x 0.144 | M | mat_metal, mat_metal_edge, mat_metal_rust_dark | - | ANCHOR_GRIP, ANCHOR_HIT |
| garment_cloth_basic | 356 | 0.600 x 0.410 x 0.072 | M | mat_cloth, mat_cloth_patch, mat_paint | - | ANCHOR_GRIP |
| bowling_ball_rare | 260 | 0.215 x 0.216 x 0.218 | S | mat_char, mat_paint, mat_salt | - | ANCHOR_GRIP, ANCHOR_GRIP_02 |
| spoon_utensil | 364 | 0.111 x 0.331 x 0.055 | S | mat_fiber, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP |
| tool_improvised_knife | 384 | 0.078 x 0.333 x 0.072 | S | mat_fiber, mat_metal, mat_metal_edge, mat_wood | - | ANCHOR_GRIP, ANCHOR_HIT |
| hammock | 1576 | 2.328 x 0.740 x 1.034 | L | mat_cloth, mat_cloth_patch, mat_fiber, mat_wood | - | ANCHOR_SIT, ANCHOR_APPROACH, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |

## Checks (computed by the script)

| Item | Result |
|---|---|
| Size inside the S / M / L range | OK |
| Origin at the centre of the ground contact, Z = 0 | OK |
| Closed shells, outward normals, no degenerate face | OK |
| At most 4 materials | OK |
| Required anchors and sockets present | OK |
| GLB: exact nodes, no texture, UV, animation or forbidden suffix | OK |
| Two exports of every asset give the same GLB bytes | OK |

## Choices

- `umbrella_found_a` is open (torn gore, bent rib) and `umbrella_found_b` is the same umbrella furled; the engine
  picks one by state, so no node has to be hidden.
- `suitcase_luggage`: `PART_LID` hangs from `SOCKET_LID` (hinge, axis x, 0 to 105 degrees).
- `bucket`: `PART_FILL_WATER` is a separate node, hidden to show it empty.
- Previews: previews/*.png, game camera and day light copied into Blender (content_pack/contact_sheet.py); they are not
  Godot screenshots.
