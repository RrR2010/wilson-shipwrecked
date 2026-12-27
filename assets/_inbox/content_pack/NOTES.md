# Content pack models: notes

33 new objects and 6 work moulds of docs/design-reviews/content-pack/README.md. Blender 5.2.1 LTS, run through the
`bpy` module (Python). The `blender --background --python` command line was NOT tested. The Godot 4.7.2 import is
checked by `tools/content_pack/check_import.gd`.

| Asset | Triangles | X x Y x Z (m) | Tier | Materials | Parts besides `body` | Anchors and sockets |
|---|---|---|---|---|---|---|
| sand_castle | 1192 | 0.902 x 0.908 x 0.727 | M | mat_leaf, mat_sand, mat_sand_dark, mat_shell | - | ANCHOR_APPROACH, ANCHOR_HIT |
| drift_net | 2068 | 1.153 x 0.806 x 0.113 | M | mat_fiber, mat_husk_light, mat_net, mat_shell | - | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, SOCKET_ATTACHMENT_03, SOCKET_ATTACHMENT_04, ANCHOR_GRIP |
| limpets | 572 | 0.292 x 0.248 x 0.092 | S | mat_flesh, mat_shell, mat_shell_grey, mat_stone_dark | PART_UNIT_01, PART_UNIT_02, PART_UNIT_03, PART_UNIT_04, PART_UNIT_05 | ANCHOR_GRIP |
| black_soil | 1052 | 1.566 x 1.370 x 0.450 | L | mat_flesh_core, mat_leaf, mat_soil, mat_soil_dark | - | ANCHOR_APPROACH, ANCHOR_WORK |
| seed_heap | 1126 | 0.234 x 0.215 x 0.070 | S | mat_husk, mat_husk_light | PART_UNIT_01, PART_UNIT_02 | ANCHOR_GRIP |
| wrack_heap | 1976 | 1.430 x 1.281 x 0.357 | L | mat_husk_light, mat_leaf, mat_leaf_wet, mat_shell | - | ANCHOR_APPROACH, ANCHOR_WORK |
| seed_bag | 514 | 0.281 x 0.218 x 0.250 | S | mat_cloth, mat_cloth_patch, mat_fiber, mat_husk_light | - | ANCHOR_GRIP, ANCHOR_OPEN, SOCKET_CONTENT |
| ship_lantern | 988 | 0.294 x 0.320 x 0.469 | M | mat_brass, mat_brass_light, mat_fiber, mat_glass | PART_GLASS | ANCHOR_GRIP, ANCHOR_FIRE |
| ship_kettle | 758 | 0.528 x 0.445 x 0.588 | M | mat_metal, mat_metal_rust_dark, mat_water | PART_FILL_WATER | ANCHOR_GRIP, ANCHOR_HIT, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| salvage_trunk | 1448 | 1.462 x 0.770 x 0.760 | L | mat_fiber, mat_metal, mat_wood, mat_wood_paint | PART_LID, PART_LATCH | SOCKET_LID, ANCHOR_OPEN, ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_APPROACH, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03 |
| buoyant_cask | 578 | 0.558 x 0.560 x 0.700 | M | mat_metal, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_GRIP, ANCHOR_GRIP_02, ANCHOR_HIT |
| iron_hook | 496 | 0.318 x 0.193 x 0.053 | S | mat_metal, mat_metal_rust_dark | - | ANCHOR_GRIP |
| cliff_nest | 4488 | 1.402 x 1.389 x 0.510 | L | mat_feather, mat_fiber, mat_fiber_dark, mat_stone | - | ANCHOR_APPROACH, ANCHOR_REACH, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03 |
| nest_ladder | 1228 | 0.594 x 1.822 x 0.112 | L | mat_fiber, mat_fiber_dark, mat_wood | - | SOCKET_ATTACHMENT_01, SOCKET_ATTACHMENT_02, ANCHOR_GRIP |
| gull_guano | 290 | 0.345 x 0.241 x 0.104 | S | mat_feather, mat_guano, mat_guano_dark | - | ANCHOR_GRIP |
| bone_whistle | 320 | 0.287 x 0.182 x 0.062 | S | mat_bone, mat_bone_dark, mat_leather | - | ANCHOR_GRIP |
| clay_pot | 984 | 0.533 x 0.506 x 0.506 | M | mat_clay, mat_clay_dark, mat_water | PART_FILL_WATER | ANCHOR_GRIP, ANCHOR_REACH, SOCKET_CONTENT, SOCKET_CONTENT_FULL |
| drip_spike | 1028 | 0.994 x 0.944 x 1.425 | L | mat_stone, mat_stone_wet, mat_water | PART_FILL_WATER, PART_UNIT_01 | ANCHOR_REACH, ANCHOR_APPROACH, SOCKET_CONTENT |
| hollow_log | 874 | 2.009 x 0.712 x 0.921 | L | mat_leaf_moss, mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_HIT, ANCHOR_SIT, ANCHOR_APPROACH, SOCKET_CONTENT |
| resin_lump | 256 | 0.316 x 0.207 x 0.135 | S | mat_resin, mat_resin_light, mat_wood_dark | - | ANCHOR_GRIP |
| wild_guava | 342 | 0.180 x 0.126 x 0.153 | S | mat_flesh, mat_flesh_core, mat_leaf, mat_wood | PART_PULP | ANCHOR_GRIP |
| wood_grub | 596 | 0.251 x 0.190 x 0.082 | S | mat_bone_dark, mat_flesh | - | ANCHOR_GRIP |
| orchid | 328 | 0.341 x 0.246 x 0.293 | S | mat_leaf, mat_petal, mat_petal_light, mat_wood_dark | - | ANCHOR_GRIP, ANCHOR_APPROACH |
| coir_tuft | 1500 | 0.264 x 0.249 x 0.181 | S | mat_fiber, mat_husk_light | - | ANCHOR_GRIP |
| woven_basket | 2104 | 0.387 x 0.363 x 0.279 | M | mat_fiber, mat_fiber_dark | - | ANCHOR_GRIP, ANCHOR_GRIP_02, SOCKET_CONTENT_01, SOCKET_CONTENT_02, SOCKET_CONTENT_03 |
| torch | 828 | 0.851 x 0.192 x 0.181 | M | mat_char, mat_fiber, mat_wood | - | ANCHOR_GRIP, ANCHOR_FIRE |
| chopping_block | 744 | 0.750 x 0.714 x 0.458 | M | mat_wood, mat_wood_dark, mat_wood_light | - | ANCHOR_WORK, ANCHOR_SIT, ANCHOR_HIT, ANCHOR_APPROACH |
| sea_salt | 1062 | 0.195 x 0.215 x 0.098 | S | mat_salt, mat_salt_shade | - | ANCHOR_GRIP |
| shell_chime | 866 | 0.917 x 0.415 x 0.058 | M | mat_fiber, mat_shell, mat_shell_pink, mat_wood | - | SOCKET_ATTACHMENT_01, ANCHOR_GRIP |
| coconut_pin | 342 | 0.168 x 0.167 x 0.300 | S | mat_husk, mat_husk_light, mat_paint | - | ANCHOR_GRIP, ANCHOR_HIT |
| clay_figure | 408 | 0.382 x 0.313 x 0.393 | M | mat_clay, mat_clay_dark | - | ANCHOR_GRIP, ANCHOR_APPROACH |
| bone_die | 632 | 0.140 x 0.139 x 0.140 | S | mat_bone, mat_bone_dark | - | ANCHOR_GRIP |
| spinning_top | 480 | 0.169 x 0.192 x 0.163 | S | mat_paint, mat_wood, mat_wood_light | - | ANCHOR_GRIP |
| work_heap | 388 | 1.722 x 1.496 x 0.064 | - | mat_sand_dark, mat_stone, mat_stone_dark, mat_wood_dark | - | ANCHOR_APPROACH, ANCHOR_FIRE, SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, SOCKET_SUPPORT_03, SOCKET_SUPPORT_04, SOCKET_FUEL_01, SOCKET_FUEL_02, SOCKET_FUEL_03, SOCKET_SURFACE_01, SOCKET_COVER_01, SOCKET_VESSEL_01, SOCKET_INSTRUMENT_01, SOCKET_SEAT_01, SOCKET_SEAT_02, SOCKET_STICK_01, SOCKET_STICK_02, SOCKET_DECOR_01, SOCKET_DECOR_02, SOCKET_FOOD_01, SOCKET_BINDING_01 |
| work_platform | 468 | 1.805 x 1.354 x 0.112 | - | mat_sand_dark, mat_stone, mat_wood, mat_wood_dark | - | ANCHOR_APPROACH, ANCHOR_SIT, SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, SOCKET_SUPPORT_03, SOCKET_SUPPORT_04, SOCKET_SUPPORT_05, SOCKET_SUPPORT_06, SOCKET_COVER_01, SOCKET_COVER_02, SOCKET_BINDING_01, SOCKET_BINDING_02, SOCKET_BINDING_03, SOCKET_BINDING_04, SOCKET_SEAT_01, SOCKET_SURFACE_01, SOCKET_VESSEL_01, SOCKET_VESSEL_02, SOCKET_DECOR_01, SOCKET_DECOR_02, SOCKET_BUOYANCY_01, SOCKET_BUOYANCY_02, SOCKET_BUOYANCY_03 |
| work_stake | 358 | 0.849 x 0.771 x 0.095 | - | mat_soil, mat_soil_dark, mat_stone, mat_stone_dark | - | ANCHOR_APPROACH, SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, SOCKET_BINDING_01, SOCKET_BINDING_02, SOCKET_COVER_01, SOCKET_DECOR_01, SOCKET_DECOR_02, SOCKET_DECOR_03, SOCKET_TARGET_01, SOCKET_TARGET_02, SOCKET_TARGET_03, SOCKET_BALL_01, SOCKET_STRIKER_01 |
| work_frame | 430 | 1.511 x 1.070 x 0.173 | - | mat_soil, mat_stone, mat_wood, mat_wood_dark | - | ANCHOR_APPROACH, SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, SOCKET_SUPPORT_03, SOCKET_WALL_01, SOCKET_WALL_02, SOCKET_COVER_01, SOCKET_BINDING_01, SOCKET_BINDING_02, SOCKET_VESSEL_01, SOCKET_FILL_01, SOCKET_FILL_02, SOCKET_PLANT_01, SOCKET_DECOR_01, SOCKET_DECOR_02, SOCKET_DECOR_03 |
| work_lashing | 494 | 1.256 x 0.532 x 0.084 | - | mat_sand_dark, mat_soil, mat_soil_dark, mat_stone | - | ANCHOR_APPROACH, SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, SOCKET_SUPPORT_03, SOCKET_SUPPORT_04, SOCKET_SUPPORT_05, SOCKET_COVER_01, SOCKET_BINDING_01, SOCKET_BINDING_02, SOCKET_DECOR_01 |
| work_pit | 514 | 1.641 x 1.279 x 0.135 | - | mat_soil, mat_soil_dark, mat_stone, mat_stone_dark | - | ANCHOR_APPROACH, ANCHOR_FIRE, SOCKET_SUPPORT_01, SOCKET_SUPPORT_02, SOCKET_SUPPORT_03, SOCKET_FUEL_01, SOCKET_FUEL_02, SOCKET_COVER_01, SOCKET_COVER_02, SOCKET_VESSEL_01, SOCKET_VESSEL_02 |

## Checks (computed by the script)

| Item | Result |
|---|---|
| Size inside the S / M / L range of the sheet | OK |
| Origin at the centre of the ground contact, Z = 0 | OK |
| Closed shells, outward normals, no degenerate face | OK |
| At most 4 materials | OK |
| Required anchors and sockets present | OK |
| GLB: exact nodes, no texture, UV, animation or forbidden suffix | OK |
| Two exports of every asset give the same GLB bytes | OK |

## How the engine is expected to use them

- `PART_UNIT_nn` (limpets, seed_heap, drip_spike), `PART_PULP` (wild_guava) and `PART_FILL_WATER` (ship_kettle,
  clay_pot, drip_spike) are separate nodes: hide them to show eaten or empty. Hiding leaves no hole.
- salvage_trunk: `PART_LID` and `PART_LATCH` hang from `SOCKET_LID` (hinge, axis x, 0 to 105 degrees).
- ship_lantern: `PART_GLASS` is apart so it can break or glow. `ANCHOR_FIRE` (lantern, torch, moulds heap and pit) is
  where the engine puts flame and light; no flame is modelled.
- Moulds: put a part's origin on the socket and turn its longest horizontal axis to the socket +X. Socket names follow
  the slot role (see moulds.py). One layout per mould serves all its works, so some works sit better than others.

## Previews (contact_sheet.py, the game camera: 55 degree lens, 38 degree tilt, day light)

- previews/catalogue.png: the 39 models, each framed up close, with name and size.
- previews/works.png: the 30 works assembled on the moulds with a model per slot (proves every slot has a socket).
- previews/camp.png: a camp at the game's starting framing (17 m high, 1920 x 1080); previews/in_hand.png: the small
  pieces beside Wilson. The camera and light are copied from the code into Blender: not a Godot screenshot.

## In Godot (previews/godot/)

- catalogue.png, works.png, game.png and game_near.png come from `tools/content_pack/shots.gd`: the game's camera, day
  light and paint. works_before.png is the same before the hand placements.
- One arrangement per mould does not serve every work, so the ones that read badly are placed by hand in
  `assets/models/drafts/content_pack/work_layouts.json`; the others stay on the mould's sockets.
- campfire, smudge_pit, signal_pyre have no flame until the engine adds one at ANCHOR_FIRE.
- Origin: a lone pebble or clod a hair below the rest used to count as the whole ground contact, which left 12 GLBs up
  to 0.64 m off their middle. The generator is fixed (`common.origin_of`) and those GLBs had their node positions
  moved without Blender and their .blend files were regenerated afterwards: in the .blend the shift is baked into the
  `body` vertices, in those GLBs it is the `body` node position (same world geometry). nest_ladder sits on the 3 cm
  threshold of `origin_of`: a fresh generator run moves it 3 cm.

## Choices

- Ids are the ones in the list, without variant suffix.
- chopping_block uses mat_wood tones; woven_basket is 0.39 m wide, a little above the S tier, to read at game size.
- torch, nest_ladder, shell_chime and iron_hook rest lying, as loose objects do; the ladder and the chime hang when a
  work or the engine turns them.
- cliff_nest rim stones carry their splatter in mat_feather to stay within 4 materials.
- The 66 recolour variations of the list reuse these and earlier models; no new mesh was made for them.
