# Sound lists (side tasks 8.1 to 8.4)

Status: GENERATED (2026-12-28), not listened to. The owner approved the paid set: 124 files from ElevenLabs, one take each, about 1,370 credits. The rows marked local synthesis or CC0 pack were synthesised without credits (86 files, `assets/generators/audio/free_sounds.py`; `amb_wind` comes from side task 8 wind, PR 289). Audio is in the private repository (draft PR 3). The "state" column and the costs below are the plan as it stood before that.

It builds on the [sound design plan](../2026-12-26-sound-design-plan.md) and `assets/generators/audio/elevenlabs_catalogue.json`, and adds what exists today. Wave 1 of the ElevenLabs catalogue is already generated (82 files, 798 credits as reported), kept in the private audio repository.

Priority: **P1** wave 1 and still missing, **P2** wave 2, **P3** wave 3, `-` done. Sources `local synthesis` and `CC0 pack` cost no credits.

## 8.1 Ambience: sea, wind, forest, spring, rain

| id | priority | files | seconds | loop | source | state |
|---|---|---|---|---|---|---|
| `amb_surf_near` | - | 2 | 30 | yes | ElevenLabs SFX | done |
| `amb_surf_far` | P1 | 1 | 30 | yes | local synthesis | missing |
| `amb_wind` | P1 | 2 | 25 | yes | local synthesis | missing |
| `amb_leaves` | - | 2 | 20 | yes | ElevenLabs SFX | done |
| `amb_forest_life` | - | 1 | 30 | yes | ElevenLabs SFX | done |
| `bird_call` | P1 | 8 | 2 | no | CC0 pack | missing |
| `spring_water` | - | 1 | 20 | yes | ElevenLabs SFX | done |
| `rain_base` | P1 | 1 | 30 | yes | local synthesis | missing |
| `rain_heavy` | - | 1 | 20 | yes | ElevenLabs SFX (added after the plan) | done |
| `rain_leaves` | - | 1 | 20 | yes | ElevenLabs SFX | done |
| `thunder_far` | - | 3 | 6 | no | ElevenLabs SFX | done |
| `thunder_close` | P2 | 2 | 5 | no | ElevenLabs SFX | missing |
| `rain_on_cover` | P2 | 1 | 15 | yes | ElevenLabs SFX | missing |
| `waves_rocks` | P2 | 4 | 4 | no | ElevenLabs SFX | missing |
| `tide_pool` | P2 | 1 | 15 | yes | ElevenLabs SFX | missing |
| `cave_air` | P3 | 1 | 20 | yes | ElevenLabs SFX | missing |
| `drip` | P3 | 5 | 1 | no | local synthesis | missing |

The gap that is heard most is the wind (`amb_wind`), then the far sea and the rain bed: all local synthesis, so free.

## 8.2 Actions: steps, impacts, eating, drinking, breaking

| id | priority | files | seconds | loop | source | state |
|---|---|---|---|---|---|---|
| `step_sand` | - | 5 | 0.5 | no | ElevenLabs SFX | done |
| `step_wet_sand` | - | 5 | 0.5 | no | ElevenLabs SFX | done |
| `step_leaves` | - | 5 | 0.5 | no | ElevenLabs SFX | done |
| `step_rock` | - | 5 | 0.5 | no | ElevenLabs SFX | done |
| `step_grass` | P1 | 5 | 0.5 | no | CC0 pack | missing |
| `cloth_move` | P1 | 6 | 0.6 | no | CC0 pack | missing |
| `sit_lie` | P2 | 4 | 1 | no | ElevenLabs SFX | missing |
| `hit_wood` | P1 | 5 | 0.6 | no | CC0 pack | missing |
| `hit_stone` | P1 | 5 | 0.5 | no | local synthesis | missing |
| `hit_husk_hollow` | P1 | 5 | 0.6 | no | local synthesis | missing |
| `hit_soft` | P1 | 5 | 0.5 | no | CC0 pack | missing |
| `hit_sand` | - | 4 | 0.5 | no | ElevenLabs SFX | done |
| `hit_water` | - | 4 | 1 | no | ElevenLabs SFX | done |
| `hit_metal` | P2 | 5 | 1.5 | no | local synthesis | missing |
| `hit_glass` | P2 | 4 | 0.8 | no | local synthesis | missing |
| `hit_shell` | P2 | 4 | 0.6 | no | local synthesis | missing |
| `hit_flesh` | P2 | 3 | 0.5 | no | ElevenLabs SFX | missing |
| `handle_pick` | P1 | 6 | 0.5 | no | CC0 pack | missing |
| `eat_crunch` | - | 5 | 1.5 | no | ElevenLabs SFX | done |
| `drink_sip` | - | 4 | 1.5 | no | ElevenLabs SFX | done |
| `swing_whoosh` | P1 | 4 | 0.5 | no | local synthesis | missing |
| `split_husk` | P2 | 4 | 1 | no | ElevenLabs SFX | missing |
| `break_wood` | P2 | 4 | 1.2 | no | ElevenLabs SFX | missing |
| `shatter_glass` | P2 | 3 | 1.2 | no | ElevenLabs SFX | missing |
| `crack_stone` | P2 | 3 | 1 | no | ElevenLabs SFX | missing |
| `crumble` | P2 | 3 | 1.2 | no | ElevenLabs SFX | missing |
| `tear` | P2 | 3 | 0.8 | no | ElevenLabs SFX | missing |
| `rattle` | P2 | 4 | 0.8 | no | ElevenLabs SFX | missing |
| `tie_cord` | P2 | 4 | 1.5 | no | ElevenLabs SFX | missing |
| `lay_leaves` | P2 | 4 | 1.2 | no | ElevenLabs SFX | missing |
| `drive_stake` | P2 | 4 | 0.6 | no | ElevenLabs SFX | missing |
| `chop_wood` | P2 | 4 | 0.6 | no | ElevenLabs SFX | missing |
| `lick` | P3 | 2 | 0.6 | no | ElevenLabs SFX | missing |
| `fall_rustle` | - | 4 | 1.5 | no | ElevenLabs SFX | done |
| `creak_give` | P2 | 3 | 1.5 | no | ElevenLabs SFX | missing |
| `debris_settle` | P2 | 4 | 1 | no | ElevenLabs SFX | missing |

Also in the plan, for later: animals and interface.

| id | priority | files | seconds | loop | source | state |
|---|---|---|---|---|---|---|
| `parrot_squawk` | P2 | 6 | 1 | no | ElevenLabs SFX | missing |
| `parrot_chatter` | P2 | 5 | 1.5 | no | ElevenLabs SFX | missing |
| `wing_flap` | P2 | 4 | 1 | no | ElevenLabs SFX | missing |
| `gull_cry` | P2 | 6 | 1.5 | no | CC0 pack | missing |
| `crab_skitter` | P2 | 4 | 1 | no | ElevenLabs SFX | missing |
| `crab_snip` | P3 | 3 | 0.5 | no | ElevenLabs SFX | missing |
| `ui_click` | P2 | 3 | 0.5 | no | local synthesis | missing |
| `balloon_pop` | P2 | 3 | 0.5 | no | local synthesis | missing |
| `ui_speed` | P3 | 3 | 0.5 | no | local synthesis | missing |
| `bell_ring` | P3 | 2 | 3 | no | local synthesis | missing |
| `conch_horn` | P3 | 2 | 3 | no | ElevenLabs SFX | missing |
| `music_discovery` | P3 | 3 | 6 | no | ElevenLabs Music | missing |
| `music_achievement` | P3 | 2 | 10 | no | ElevenLabs Music | missing |
| `music_serenity` | P3 | 2 | 30 | no | ElevenLabs Music | missing |

Two things to settle before wave 2 is generated:

- The game plays breaking as `split_<material>`. `break_wood`, `shatter_glass`, `crack_stone`, `crumble`, `tear` and the other wave 2 work and animal names are not referenced by `content/sound_look.json` yet, so they need a mapping (or the names `split_wood`, `split_glass`, `split_stone`).
- Impacts on wood, stone and husk (`hit_wood`, `hit_stone`, `hit_husk_hollow`) are still missing, so the ground's hit sound stands in. They are free.

## 8.3 Wilson: grunts and thinking aloud

Voice and model approved in the plan (section 3.1). The banks `neutral_short`, `longing_short`, `fear_aloud`, `satisfied_aloud` and `surprise_aloud` are new here: the game already asks for them and the catalogue lacked them.

| bank | wave | files | lines (copy exactly) | state |
|---|---|---|---|---|
| `voice_curious_aloud` | 1 | 2 | `[curious] Hmm? ... Mabo ru tikela? Noma peru... ti lu?` · `[curious] Ketiba... mabo lomi? Ru, ru... ti lu.` | done |
| `voice_frustrated_aloud` | 1 | 2 | `[frustrated] [groans] Arrgh! Mabo, mabo, MABO! Ti ka nu... brruh pelata. [sighs]` · `[grumbling] Noma ka nu, ka nu... mabo pelu. [sighs]` | done |
| `voice_joy_aloud` | 1 | 2 | `[excited] Ha! HA! Tikela! Noma tikela, ba-ru! [laughs] Wee hoo!` · `[proud] Noma ru tipa! Tikela, tikela. [chuckles]` | done |
| `voice_curious_short` | 1 | 4 | `[curious] Hmm?` · `[curious] Mabo?` · `[curious] Oh? Tikanu?` · `[curious] Mm... ketiba?` | done |
| `voice_surprise_short` | 1 | 4 | `[surprised] Oh!` · `[gasps] Mabo!` · `[surprised] Wha-ta?!` · `[gasps] Baruke?!` | done |
| `voice_frustrated_short` | 1 | 4 | `[frustrated] [sighs] Mm.` · `[annoyed] Ka nu!` · `[groans] Pelata...` · `[annoyed] Tsk. Tikanu.` | done |
| `voice_joy_short` | 1 | 4 | `[excited] Ha-ha!` · `[happy] Tikela!` · `[chuckles] Ba-ru.` · `[excited] Wee! Mabolu!` | done |
| `voice_effort_short` | 1 | 4 | `[straining] Hnnng.` · `[exhales] Hup!` · `[grunts] Mmf!` · `[straining] Ru... ti... HUP!` | done |
| `voice_satisfied_short` | 1 | 4 | `[satisfied] Mmm.` · `[exhales] Haa...` · `[happy] Mm, tikela.` · `[satisfied] Lomi, lomi.` | done |
| `voice_object_aloud` | 2 | 2 | `[mumbling to himself] Mm... peru noma... ti lu, ti lu... [hums softly] ...mabo ke? Nah. Ru tipa... mm-hm.` · `[whispers] Ti lu, mabo... noma ka nu pelata. Ru? Ru.` | 1/2 |
| `voice_disgust_short` | 2 | 3 | `[disgusted] Bleh!` · `[groans] Uugh, ka nu...` · `[disgusted] Pff! Pelata!` | missing |
| `voice_fear_short` | 2 | 3 | `[scared] Ah!` · `[nervous] Mabo... mabo?` · `[scared] Ka nu, ka nu!` | missing |
| `voice_tired_short` | 2 | 3 | `[tired] [yawns] Hmaa...` · `[tired] [sighs] Lomi...` · `[yawns] Ru tipa...` | missing |
| `voice_tired_aloud` | 2 | 1 | `[tired] Noma... ti lu... [yawns] ru tipa.` | missing |
| `voice_serene_short` | 2 | 2 | `[softly] [sighs] Haaah.` · `[hums softly] Mm-mm...` | missing |
| `voice_serene_aloud` | 2 | 1 | `[softly] Mm... lomi noma... ti lu... [hums softly]` | missing |
| `voice_object_short` | 2 | 2 | `[friendly] Mabo!` · `[friendly] Noma, mabolu?` | missing |
| `voice_sad_short` | 3 | 2 | `[sad] [sighs] Mm.` · `[sad] Lomi...` | missing |
| `voice_sad_aloud` | 3 | 1 | `[sad] Noma... mabo ru... ka nu. [sighs]` | missing |
| `voice_neutral_short` | 2 | 4 | `[calm] Mm. Ru.` · `[calm] Noma...` · `[calm] Hm, mabo.` · `[calm] Ti lu.` | missing |
| `voice_longing_short` | 2 | 2 | `[wistful] [sighs] Noma...` · `[wistful] Mabo ru...` | missing |
| `voice_fear_aloud` | 2 | 1 | `[scared] Ka nu, ka nu! Mabo... mabo ke?! [gasps]` | missing |
| `voice_satisfied_aloud` | 2 | 1 | `[satisfied] [sighs] Tikela... noma ru tipa. Mmm.` | missing |
| `voice_surprise_aloud` | 2 | 1 | `[surprised] Oh! Mabo?! Noma... tikanu ru pelu?` | missing |

## 8.4 Cost in credits

| wave | files left | seconds of effects and music | one try each, expected | with spare tries, expected | with spare tries, worst case |
|---|---|---|---|---|---|
| 1 | 0 | 0 | 0 | 0 | 0 |
| 2 | 106 | 132 | 552 | 1,025 | 1,739 |
| 3 | 18 | 127 | 1,308 | 2,035 | 2,210 |
| **total** | **124** | **259** | **1,860** | **3,060** | **3,949** |

- **Expected** uses what wave 1 was charged: speech 0.5 per character (tags count), effects about 1.7 per second. **Worst case** uses what `estimate_only` answered on 2026-12-26 (effects 5 per second). Music has no measurement: 12.5 per second.
- Both figures include the connector's 50% launch discount, which has no announced end; without it, double them.
- Suggested order to approve: wave 2 voice first (cheapest, most noticed), then wave 2 effects, then wave 3 with the music apart.
- Free work that needs no approval of credits: the P1 rows with local synthesis or CC0 packs.

Run `python assets/generators/audio/estimate_cost.py` for the catalogue's own table; files marked `already_generated` are left out.
