# Coconut batch 2: notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
| green_coconut_a | 80 | 0.279 x 0.271 x 0.276 | mat_husk, mat_husk_rim | ANCHOR_GRIP, ANCHOR_HIT, ANCHOR_CARRY |
| green_coconut_b | 80 | 0.255 x 0.256 x 0.315 | mat_husk, mat_husk_rim | ANCHOR_GRIP, ANCHOR_HIT, ANCHOR_CARRY |
| dry_coconut_a | 80 | 0.279 x 0.271 x 0.276 | mat_husk, mat_husk_rim | ANCHOR_GRIP, ANCHOR_HIT, ANCHOR_CARRY |
| dry_coconut_b | 80 | 0.255 x 0.256 x 0.315 | mat_husk, mat_husk_rim | ANCHOR_GRIP, ANCHOR_HIT, ANCHOR_CARRY |
| coconut_half_a | 212 | 0.259 x 0.259 x 0.144 | mat_flesh, mat_husk, mat_husk_rim, mat_water | ANCHOR_GRIP, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| coconut_half_b | 212 | 0.303 x 0.310 x 0.144 | mat_flesh, mat_husk, mat_husk_rim, mat_water | ANCHOR_GRIP, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| dry_coconut_half_a | 184 | 0.259 x 0.259 x 0.144 | mat_flesh, mat_husk, mat_husk_rim | ANCHOR_GRIP, SOCKET_CONTENT |
| dry_coconut_half_b | 184 | 0.303 x 0.310 x 0.144 | mat_flesh, mat_husk, mat_husk_rim | ANCHOR_GRIP, SOCKET_CONTENT |
| husk_cup_a | 104 | 0.158 x 0.162 x 0.180 | mat_husk, mat_husk_rim, mat_water | ANCHOR_GRIP, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| coconut_palm_a | 932 | 3.457 x 2.657 x 4.500 | mat_leaf, mat_leaf_light, mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, SOCKET_ATTACHMENT_05, SOCKET_ATTACHMENT_06, ANCHOR_FRUIT_01, ANCHOR_FRUIT_02, ANCHOR_FRUIT_03, ANCHOR_APPROACH |
| coconut_palm_b | 812 | 3.269 x 2.730 x 4.500 | mat_leaf, mat_leaf_light, mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, SOCKET_ATTACHMENT_05, ANCHOR_FRUIT_01, ANCHOR_FRUIT_02, ANCHOR_FRUIT_03, ANCHOR_APPROACH |
| coconut_palm_c | 1052 | 3.475 x 2.739 x 4.500 | mat_leaf, mat_leaf_light, mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, SOCKET_ATTACHMENT_05, SOCKET_ATTACHMENT_06, SOCKET_ATTACHMENT_07, ANCHOR_FRUIT_01, ANCHOR_FRUIT_02, ANCHOR_FRUIT_03, ANCHOR_APPROACH |
| frond_palm_a | 1052 | 3.435 x 3.458 x 4.500 | mat_leaf, mat_leaf_light, mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, SOCKET_ATTACHMENT_05, SOCKET_ATTACHMENT_06, SOCKET_ATTACHMENT_07, ANCHOR_DROP_01, ANCHOR_DROP_02, ANCHOR_DROP_03, ANCHOR_APPROACH |
| young_palm_a | 616 | 1.563 x 1.561 x 1.600 | mat_flesh, mat_leaf, mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, ANCHOR_APPROACH, ANCHOR_HIT |
| young_palm_b | 736 | 1.453 x 1.453 x 1.600 | mat_flesh, mat_leaf, mat_wood | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, SOCKET_ATTACHMENT_05, ANCHOR_APPROACH, ANCHOR_HIT |
| palm_frond_a | 120 | 1.200 x 0.450 x 0.077 | mat_leaf, mat_leaf_light | ANCHOR_GRIP, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |
| palm_frond_b | 120 | 1.200 x 0.497 x 0.077 | mat_leaf, mat_leaf_light | ANCHOR_GRIP, SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02 |
| palm_heart_a | 140 | 0.250 x 0.080 x 0.080 | mat_flesh, mat_flesh_shade | ANCHOR_GRIP |
| thatch_bundle_a | 252 | 0.692 x 0.345 x 0.243 | mat_fiber, mat_leaf_straw | ANCHOR_GRIP, SOCKET_ATTACHMENT_01 |

## Checklist (brief section 8)

| Item | How | Result |
|---|---|---|
| 19 .blend and 19 .glb, exact names, script | file list | see table |
| Sizes within range, adult palms 4.5 m | script | OK |
| Triangles within range | script | OK |
| Origin at ground contact centre | script (vertices with Z <= 0.002) | OK |
| Closed meshes, outward normals, no loose faces, no textures or UVs | script (edge pairs, signed volume, GLB JSON) | OK |
| Only table materials, max 3 (4 on coconut_half) | script | OK |
| Required anchors and sockets present | script | OK |
| Hiding any PART_* leaves no hole | every mesh is closed on its own (same edge test) | OK |
| No forbidden suffix or .001, nothing extra in the GLB | script on GLB JSON | OK |
| Two halves of one colour remake the contour | script: rim of husk and pulp, _a vs _b vertex by vertex (green and dry), and husk rim flipped 180 deg; max gap 0.0000 mm; PART_PULP identical in _a and _b | OK |
| 2 of 3 coconuts more than half visible from +Y | script, ray grid per coconut: coconut_palm_a 32 deg: 100%, 100%, 100%; coconut_palm_a 38 deg: 100%, 100%, 100%; coconut_palm_b 32 deg: 100%, 100%, 100%; coconut_palm_b 38 deg: 100%, 100%, 100%; coconut_palm_c 32 deg: 100%, 100%, 100%; coconut_palm_c 38 deg: 100%, 93%, 100% | OK |
| Hung coconuts do not cross the trunk | script: mesh overlap, 0 crossing triangle pairs | OK |
| Running the script twice gives the same geometry | two runs, GLB files compared byte by byte | OK |
| Green vs dry coconut in gray at half size | eye on lineup_gray / lineup_small_gray | Distinct (dry is clearly darker) |
| Half with vs without water in gray at half size | eye on lineup_small_gray | Distinct in lineup_small (mid gray water vs white pulp); weak in the full lineup, where hand pieces are only a few pixels |
| husk_cup vs coconut half | eye on lineup_small | Distinct (tall and narrow, ragged lip); weak in the full lineup at half size |
| Variant silhouettes differ (green = dry on purpose) | eye on the lineups | Palms, coconuts and halves differ; young_palm (4 vs 5 leaves, b leans) and palm_frond (b curved and lopsided) differ more subtly |

## Choices
- Dry coconuts reuse the green mesh of the same letter; dry halves reuse the half shell, with 36 mm pulp instead of 24 mm.
- The cut is an 8 sided contour, tilted 7 degrees, identical on all four halves.
- PART_PULP and PART_FILL_WATER have the same shape in _a and _b (0.229 m wide); only the husk below the rim varies.
- Young palms use mat_wood, mat_leaf and mat_flesh (no second leaf tone, to stay at 3 materials).
- The coconut ANCHOR_HIT is the highest point of the tilted cut line, on the +Y face.
- Previews use EEVEE, Standard view transform; gray images are Rec.709 luminance.
- Coconut palm crowns measure 3.3 to 3.5 m across X but about 2.7 m in Y, because of the +Y gap.

## Pending
- Godot import not tested.
- ANCHOR_FRUIT +Z points from the stem to the fruit (brief), the opposite of the coconut asset +Z, so the game has to turn the fruit.
