# Asset and Icon Inventory

Status: derived snapshot of `main` at side-task block 1 (2026-12-28). It is a production aid, not a
catalog source of truth: rows and priorities are owned by [ENTITIES.md](ENTITIES.md) and
[LIVING_WORLD.md](LIVING_WORLD.md).

## How to read the status

| Status | Meaning |
|---|---|
| in game | at least one of its GLBs is listed in `content/diorama_look.json` |
| draft only | a GLB exists (`assets/_inbox/`, `assets/models/`) but the game never shows it |
| missing | no model |
| procedural | built by code (ground, water), no GLB expected |
| no model needed | shown through another thing |

A model marked `*` exists but is not shown by the game. No model is final art: everything in
`assets/models/drafts/` is a draft copy of `assets/_inbox/`. Catalog rows still read `TODO`
even when a draft exists.

## 1.1 Models

### Entity families ([ENTITIES.md](ENTITIES.md)): 29 in game, 28 missing, 8 draft only, 1 no model needed

| Family | Pri | Status | Models | Note |
|---|---|---|---|---|
| `stone_small` | P0 | in game | `pebble_a`, `pebble_b`, `pebble_c` | shown as `round_stone` |
| `rock_medium` | P0 | in game | `boulder_a`, `boulder_b`, `boulder_c`, `coast_rock_a`, `coast_rock_b`, `coast_rock_c` |  |
| `flat_rock` | P0 | in game | `flat_rock_a`, `flat_rock_b`, `flat_stone_a`, `flat_stone_b` |  |
| `branch_small` | P0 | in game | `branch_a`, `branch_b` | scattered scenery |
| `log_short` | P0 | in game | `rotten_log` | only the rotten variant; no sound short log |
| `log_long` | P0 | missing |  |  |
| `stake_wood` | P0 | in game | `stake` |  |
| `post_wood` | P0 | missing |  |  |
| `pole_wood` | P0 | in game | `pole` |  |
| `beam_wood` | P0 | missing |  |  |
| `plank_wood` | P0 | in game | `plank` |  |
| `brace_wood` | P0 | missing |  |  |
| `palm_frond` | P0 | in game | `palm_frond_a`, `palm_frond_b` |  |
| `thatch_bundle` | P0 | in game | `thatch_bundle_a` |  |
| `thatch_panel` | P0 | draft only | `thatch_panel_a`\*, `thatch_panel_b`\* | not copied to `assets/models/drafts/` |
| `fiber_vine` | P0 | in game | `fiber_vine` |  |
| `rope` | P0 | in game | `rope` |  |
| `cloth_sheet` | P0 | in game | `sailcloth`, `cloth_draped_a`\*, `cloth_rolled_a`\*, `blanket_scrap` | draped and rolled states are drafts |
| `tinder_bundle` | P0 | draft only | `coir_tuft`\* | content pack |
| `metal_scrap` | P0 | missing |  |  |
| `coconut_whole` | P0 | in game | `green_coconut_a`, `green_coconut_b`, `dry_coconut_a`, `dry_coconut_b` |  |
| `coconut_shell_half` | P0 | in game | `coconut_half_a`, `coconut_half_b`, `dry_coconut_half_a`, `dry_coconut_half_b` |  |
| `coconut_meat_piece` | P0 | missing |  |  |
| `water_fresh` | P0 | no model needed |  | shown by its container, spring or puddle |
| `fruit_generic` | P0 | draft only | `wild_guava`\* | content pack |
| `mushroom_generic` | P0 | in game | `mushroom`, `red_mushroom` |  |
| `fish_food_small_medium` | P0 | missing |  |  |
| `food_piece_generic` | P0 | missing |  |  |
| `bowl` | P0 | in game | `shell_bowl` |  |
| `cup` | P0 | in game | `husk_cup_a` |  |
| `pot` | P0 | draft only | `clay_pot`\*, `ship_kettle`\* | content pack |
| `spoon_utensil` | P0 | missing |  |  |
| `food_skewer` | P0 | missing |  |  |
| `cooking_grate_support` | P1 | missing |  |  |
| `ship_crate` | P0 | in game | `crate`, `wreck_crate`\* |  |
| `basket_small` | P0 | draft only | `woven_basket`\* | content pack |
| `water_container_basic` | P0 | in game | `gourd` |  |
| `bottle_jar` | P0 | in game | `bottle` |  |
| `sealed_metal_container` | P0 | missing |  |  |
| `barrel_drum` | P1 | draft only | `buoyant_cask`\* | content pack |
| `storage_box_secured` | P1 | draft only | `salvage_chest`\*, `salvage_trunk`\* | chest is used only by the old living scene |
| `bucket` | P1 | missing |  |  |
| `net_salvage` | P1 | draft only | `drift_net`\* | content pack |
| `tool_handle_prepared` | P0 | missing |  |  |
| `tool_head_sharp_stone` | P0 | in game | `flint_flake_a`, `flint_flake_b` | shown as `sharp_flint` |
| `tool_head_heavy_stone` | P0 | missing |  |  |
| `tool_improvised_knife` | P0 | missing |  |  |
| `tool_improvised_hatchet` | P0 | in game | `hatchet` |  |
| `tool_improvised_hammer` | P0 | missing |  |  |
| `digging_stick` | P0 | missing |  |  |
| `shipwreck_structural_section` | P0 | in game | `shipwreck_structural_section` | shown as `wreck_hull` |
| `suitcase_luggage` | P1 | missing |  |  |
| `sign_panel` | P1 | missing |  |  |
| `buoy_life_ring` | P1 | in game | `buoy` | buoy only; no life ring |
| `umbrella_found` | P1 | missing |  |  |
| `sports_ball_generic` | P1 | in game | `leather_ball` |  |
| `pipe_salvage` | P1 | in game | `pipe_salvage` |  |
| `bowling_ball_rare` | P1 | missing |  |  |
| `hatlike_salvage` | P1 | in game | `old_hat` |  |
| `stool_crude` | P0 | missing |  |  |
| `bench_simple` | P1 | missing |  |  |
| `sleeping_mat` | P1 | missing |  |  |
| `hammock` | P1 | missing |  |  |
| `display_shelf` | P1 | missing |  |  |
| `garment_cloth_basic` | P1 | missing |  |  |
| `shell_decorative` | P1 | in game | `conch` |  |

### Living world ([LIVING_WORLD.md](LIVING_WORLD.md)): 13 in game, 7 missing, 3 procedural, 3 draft only

| Family | Pri | Status | Models | Note |
|---|---|---|---|---|
| `terrain.sand` | P0 | procedural |  | island ground mesh |
| `terrain.mud_patch` | P0 | missing |  |  |
| `terrain.puddle` | P0 | draft only | `rain_puddle_a`\*, `rain_puddle_b`\* | the game draws flat discs instead |
| `shoreline.shallow_water_edge` | P0 | procedural |  | island coast and water |
| `place.tide_pool` | P0 | in game | `tide_pool` |  |
| `terrain.soil_plot` | P1 | draft only | `black_soil`\* | content pack |
| `terrain.path_worn` | P1 | procedural |  | trail colour on the ground mesh |
| `terrain.dig_site` | P1 | missing |  |  |
| `terrain.shallow_hole` | P1 | missing |  |  |
| `plant.palm_coconut` | P0 | in game | `coconut_palm_a`, `coconut_palm_b`, `coconut_palm_c`, `frond_palm_a` |  |
| `plant.ground_cluster` | P0 | in game | `ground_cluster_a`, `ground_cluster_b`, `ground_cluster_c` |  |
| `plant.fruit_bush` | P1 | in game | `berry_bush` |  |
| `plant.fiber_patch` | P1 | in game | `fiber_vine` | single vine, no patch states |
| `plant.seaweed` | P1 | draft only | `wrack_heap`\* | content pack |
| `plant.sapling_generic` | P1 | in game | `young_palm_a`, `young_palm_b` | palm only |
| `animal.crab_generic` | P0 | in game | `crab` |  |
| `animal.bird_recurring` | P0 | in game | `gerald` |  |
| `animal.bird_simple` | P0 | in game | `gull` |  |
| `animal.fish_small` | P1 | missing |  |  |
| `animal.shellfish_generic` | P1 | in game | `mussel_rock_a`, `limpets`\* | limpets are a draft |
| `habitat.crab_burrow` | P0 | missing |  |  |
| `habitat.bird_nest` | P1 | in game | `egg_nest`, `cliff_nest`\* | cliff nest is a draft |
| `habitat.rock_crevice` | P1 | in game | `cave_mouth` | only the cave mouth |
| `habitat.forage_patch` | P1 | in game | `root_patch` |  |
| `directed.distant_human_contact` | P0 | missing |  | ship or smoke on the horizon |
| `place.neighbor_islet` | P2 | missing |  | deferred |

### Projects ([PROJECTS.md](PROJECTS.md))

Projects are assembled from part models on a site, so they need no model of their own. The game
has 6 built projects (`rain_shelter`, `rain_catch`, `sleeping_place`, `food_rack`, `beach_guardian`, `shiny_ornament`), whose sites are drawn as a ring of stones.
`assets/models/structures/diorama_shelter` is used only by the old living scene, and the
content-pack work moulds (`work_frame`, `work_heap`, `work_lashing`, `work_pit`, `work_platform`, `work_stake`) are drafts.

### Game kinds without a GLB (7 of 65)

`rain_puddle`, `shelter_site`, `collector_site`, `bed_site`, `rack_site`, `scarecrow_site`, `ornament_site`

The `*_site` kinds and `rain_puddle` are drawn from primitive shapes declared in
`content/diorama_look.json`.

### Models with no catalog row

`broken_mirror`, `curious_stone_a`, `curious_stone_b`, `curious_stone_c`, `dew_leaf`, `diorama_shelter`, `driftwood`, `feather`, `old_boot`, `old_coin`, `old_stump`, `palm_heart_a`, `salvage_spyglass`, `sea_rock`, `shard_of_glass_s`, `ship_bell`, `shrub_a`, `shrub_b`, `spring`, `tideline_a`, `tideline_b`, `torn_map`, `tree_a`, `tree_b`, `tree_c`

### Content pack ([README](../design-reviews/content-pack/README.md)): 99 objects, not yet in the game

| Group | Count | State |
|---|---|---|
| ask for a new model | 33 | 33 have a draft GLB; missing: none |
| reuse an existing model with another surface | 66 | every base model or kind exists: yes; the surface variants do not exist yet |
| other | 0 | none |

## 1.2 Icons

### Objects

| Check | Result |
|---|---|
| Object icons in `assets/icons/objects/` | 99 |
| Icons with no object (neither in game nor in the content pack) | none |
| Content-pack objects with no icon | none |
| Game kinds with a drawn icon | 0 of 65 |
| Game kinds pictured by their 3D model in thought balloons | 22 |
| Game kinds that fall back to a plain shape | 43 |

The drawn icons cover only the content pack; none of them is read by the game yet.

- **Pictured by model:** `mussel_rock`, `green_coconut`, `dry_coconut`, `coconut_half`, `dry_coconut_half`, `husk_cup`, `bottle`, `crate`, `plank`, `stake`, `palm_frond`, `thatch_bundle`, `flat_stone`, `round_stone`, `torn_map`, `coconut_palm`, `frond_palm`, `sharp_flint`, `hatchet`, `young_palm`, `palm_heart`, `big_palm`
- **No icon and no model picture:** `berry_bush`, `egg_nest`, `root_patch`, `mushroom`, `red_mushroom`, `drained_half`, `spring`, `rain_puddle`, `dew_leaf`, `shell_bowl`, `gourd`, `driftwood`, `pole`, `fiber_vine`, `rope`, `sailcloth`, `blanket_scrap`, `buoy`, `ship_bell`, `broken_mirror`, `old_boot`, `old_hat`, `pipe_salvage`, `old_coin`, `leather_ball`, `conch`, `feather`, `rotten_log`, `old_stump`, `tideline`, `shelter_site`, `collector_site`, `bed_site`, `rack_site`, `scarecrow_site`, `ornament_site`, `gull`, `gerald`, `crab`, `wreck_hull`, `cave_mouth`, `tide_pool`, `sea_rock`

### Works

| Check | Result |
|---|---|
| Work icons in `assets/icons/works/` | 30 |
| Content-pack works with no icon | none |
| Icons with no work | none |
| Game projects with no icon | `rain_shelter`, `rain_catch`, `sleeping_place`, `food_rack`, `beach_guardian`, `shiny_ornament` |

### Places

| Check | Result |
|---|---|
| Place icons in `assets/icons/places/` | `beach`, `cave`, `palm`, `pool`, `rock`, `spring`, `unknown`, `wreck` |
| Game places without a marker icon | none |
| Places and landmarks with a map marker | `beach`, `grove`, `spring_wood`, `rocky_coast`, `cave_mouth`, `tide_pool`, `wreck_hull` |
| Landmarks with no icon | none |
| Icons nothing uses | none |

Every place the game has today is covered. The gap is in places that the catalog or the design
reviews already name but the island does not have yet, so they have no marker icon: the camp
(where works are built), the cliff nest (`habitat.bird_nest`, side task 3.3), the cave forest
(side task 3.3), the garden plot (`terrain.soil_plot`), the crab burrow (`habitat.crab_burrow`)
and the puddle (`terrain.puddle`).
