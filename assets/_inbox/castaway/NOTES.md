# Castaway objects (side tasks 2.1, 2.3, 2.4): notes

Models of the objects in docs/asset-catalog/INVENTORY.md that had none, built with the content pack helpers.
Blender 5.2.1 LTS, run through the `bpy` module (Python); the `blender --background --python` command line was NOT
tested. Delivered in batches.

| Asset | Triangles | X x Y x Z (m) | Tier | Materials | Parts besides `body` | Anchors and sockets |
|---|---|---|---|---|---|---|
| suitcase_luggage | 970 | 0.660 x 0.507 x 0.227 | M | mat_brass_light, mat_cloth, mat_leather, mat_wood_dark | PART_LID | SOCKET_LID, SOCKET_CONTENT, ANCHOR_GRIP |
| umbrella_found_a | 636 | 1.105 x 0.873 x 0.816 | M | mat_cloth, mat_metal, mat_paint, mat_wood | PART_SHAFT, PART_GORE_01, PART_GORE_02, PART_GORE_03, PART_GORE_04, PART_GORE_05, PART_GORE_06, PART_GORE_07, PART_GORE_08 | SOCKET_STAND, SOCKET_RIB_01, SOCKET_RIB_02, SOCKET_RIB_03, SOCKET_RIB_04, SOCKET_RIB_05, SOCKET_RIB_06, SOCKET_RIB_07, SOCKET_RIB_08, ANCHOR_GRIP, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04 |
| umbrella_found_b | 466 | 0.909 x 0.226 x 0.185 | M | mat_cloth, mat_metal, mat_paint, mat_wood | - | ANCHOR_GRIP |
| bucket | 724 | 0.384 x 0.351 x 0.479 | M | mat_metal, mat_water, mat_wood, mat_wood_dark | PART_FILL_WATER, PART_HANDLE | SOCKET_HANDLE, ANCHOR_GRIP, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| sealed_metal_container | 408 | 0.387 x 0.434 x 0.476 | M | mat_brass_light, mat_metal, mat_metal_rust_dark, mat_paint | - | ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT |
| sign_panel | 198 | 0.846 x 0.215 x 0.365 | M | mat_paint, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP |
| metal_scrap | 190 | 0.393 x 0.307 x 0.144 | M | mat_metal, mat_metal_edge, mat_metal_rust_dark | - | ANCHOR_GRIP, ANCHOR_HIT |
| garment_cloth_basic | 356 | 0.600 x 0.410 x 0.072 | M | mat_cloth, mat_cloth_patch, mat_paint | - | ANCHOR_GRIP |
| bowling_ball_rare | 260 | 0.215 x 0.216 x 0.218 | S | mat_char, mat_paint, mat_salt | - | ANCHOR_GRIP, ANCHOR_GRIP_02 |
| spoon_utensil | 364 | 0.111 x 0.331 x 0.055 | S | mat_fiber, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP |
| food_skewer | 136 | 0.345 x 0.092 x 0.087 | S | mat_char, mat_flesh, mat_flesh_core, mat_wood | - | ANCHOR_GRIP |
| cooking_grate_support | 368 | 0.679 x 0.414 x 0.211 | M | mat_metal, mat_metal_rust_dark, mat_stone, mat_stone_dark | - | ANCHOR_APPROACH, ANCHOR_FIRE, SOCKET_CONTENT |
| coconut_meat_piece | 288 | 0.214 x 0.146 x 0.079 | S | mat_fiber, mat_salt | - | ANCHOR_GRIP |
| fish_food_small_medium | 148 | 0.335 x 0.085 x 0.172 | S | mat_char, mat_flesh, mat_salt_shade, mat_wood_paint | - | ANCHOR_GRIP |
| food_piece_generic | 118 | 0.262 x 0.160 x 0.093 | S | mat_char, mat_flesh_core, mat_husk, mat_leaf | - | ANCHOR_GRIP |
| tool_improvised_knife | 384 | 0.078 x 0.333 x 0.072 | S | mat_fiber, mat_metal, mat_metal_edge, mat_wood | - | ANCHOR_GRIP, ANCHOR_HIT |
| tool_improvised_hammer | 592 | 0.485 x 0.255 x 0.152 | M | mat_fiber, mat_stone, mat_stone_dark, mat_wood | - | ANCHOR_GRIP, ANCHOR_HIT |
| tool_handle_prepared | 450 | 0.454 x 0.086 x 0.082 | M | mat_fiber, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP |
| tool_head_heavy_stone | 218 | 0.218 x 0.159 x 0.144 | S | mat_stone, mat_stone_dark | - | ANCHOR_GRIP, ANCHOR_HIT |
| digging_stick | 344 | 1.142 x 0.161 x 0.082 | M | mat_char, mat_fiber, mat_wood, mat_wood_dark | - | ANCHOR_GRIP, ANCHOR_HIT |
| hammock | 1576 | 2.328 x 0.740 x 1.133 | L | mat_cloth, mat_cloth_patch, mat_fiber, mat_wood | PART_SLING, PART_BED | SOCKET_SWING, SOCKET_BED, ANCHOR_SIT, ANCHOR_APPROACH, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |
| sleeping_mat | 3444 | 1.842 x 0.836 x 0.192 | L | mat_fiber, mat_fiber_dark, mat_leaf_moss | - | ANCHOR_APPROACH |
| stool_crude | 466 | 0.503 x 0.528 x 0.466 | M | mat_fiber, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_SIT, ANCHOR_APPROACH |
| bench_simple | 340 | 1.360 x 0.506 x 0.481 | L | mat_fiber, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_SIT, ANCHOR_APPROACH |
| display_shelf | 742 | 1.020 x 0.422 x 1.036 | M | mat_fiber, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_APPROACH, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03 |
| bone_flute | 500 | 0.346 x 0.129 x 0.069 | S | mat_bone, mat_bone_dark, mat_leather | - | ANCHOR_GRIP |
| husk_ball | 1064 | 0.291 x 0.277 x 0.269 | S | mat_fiber, mat_husk, mat_husk_light | - | ANCHOR_GRIP |
| conch_horn | 818 | 0.348 x 0.286 x 0.249 | S | mat_fiber, mat_shell, mat_shell_pink | - | ANCHOR_GRIP |
| log_long | 696 | 2.216 x 0.391 x 0.448 | L | mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP, ANCHOR_GRIP_02, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |
| post_wood | 344 | 1.623 x 0.238 x 0.163 | L | mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP, ANCHOR_GRIP_02, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |
| beam_wood | 354 | 2.113 x 0.173 x 0.166 | L | mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP, ANCHOR_GRIP_02, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |
| brace_wood | 140 | 1.015 x 0.100 x 0.178 | M | mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP, ANCHOR_GRIP_02, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |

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
- Working parts: the sockets carry glTF extras ("motion": hinge, fold, swing or sag, with limits) on
  `suitcase_luggage`, `umbrella_found_a`, `bucket` and `hammock`; diorama_working.gd reads them.
- 2.3 and 2.4: `leather_ball`, `spinning_top`, `rope` and `thatch_panel_a/b` already existed; only the missing
  shapes were modelled.
- Previews: previews/*.png, game camera and day light copied into Blender (content_pack/contact_sheet.py); they are not
  Godot screenshots.
