Status: OPEN

# Duet assets: integration status (branch `integration/duet-assets`)

"In game" means the island scene uses it today. "Present" means the files are in the branch and nothing in the game creates or plays them yet. The owner approved the visual side of all assets and the interface style.

| Asset group (PR) | State | What wiring still needs |
|---|---|---|
| Interface "patched sail": strip, need gauges, face camera, day board, menu, statistics, balloon frames, fonts (279, 283) | In game | Not tried on phone or web. Two-page log book and "watch mode" window from the mockups are not built. |
| Wilson faces, 45 expressions (285) | In game | `shy` only shows as a passing face. |
| Creature gaits, leaf fall, floating things, wind by weather (280, inside 285) | In game | - |
| Five new gestures: pinched, stumble_carry, hug, lean, crouch_look (280) | Present | An action or reaction has to ask for each clip. |
| Surface layer wet and rotten (282) | In game | - |
| Surface layer dirty, burnt, worn (282) | Present | Content needs a state and a rule for each. |
| 25 castaway object models, play things, construction pieces (282) | Present | Content kinds, placement and a look entry per object. |
| Moving parts: suitcase, umbrella, bucket, hammock (284) | Present (code wired) | No content produces these four kinds. |
| Forest plants, cave and cliff scenery, footprints and scraps (286) | In game | New plants have no collision. |
| Six critters and their 26 clips (286, 292) | Present | Actors in content, spawning, a player for `clips.json`, sounds from the private repository. |
| Waves, leaves, breeze, discovery / idea / fright marks, change effects (281) | In game | Performance on phone or web not measured. |
| Fireflies, butterflies, fish (294) | In game | Calibration knobs in `effects/small_life.json`. |
| Wind layers and volume slider (289) | In game | Silent without the private audio repository. |
| Sound lists, catalogue, free sound synthesiser (287) | Present | `content/sound_look.json` does not ask for most of the new sounds. |
| Wilson's 284 lines, speech and thought captions (290, 291) | In game | Audio comes from the private repository; without it only the text shows. |
| Place icons and castaway object icons (278) | Present | Marker and thought icon mapping, when the places and objects exist. |
| Four test builds assembled piece by piece (293) | Present | Projects still use the generic parts; needs a reader for `recipes.json`. |
| Island kit: rod, spear, shovel, knife, leaf bed, oar, guitar, float; fishing prototype (296) | Present | Content kinds, reading `ANCHOR_GRIP`, a fishing action (the prototype is a separate Godot project). |
| Inventory document, asset check screen, object inspector (277, 288) | Developer tools | Run from `tools/`; not part of the game. |
| Agent modelling skills and mesh check (295) | Left out | Agent tooling, not a game asset; merge on its own. |
| Camp props (79) | Left out | Excluded from this integration. |

## Adaptations made on integration

- Speech captions (291) and the sail interface (283) both wrote text about Wilson. The spoken line stays above his head, drawn on sail paper; the short word beside the face camera gives way to it.
- Main's coconut falling on Wilson's head is kept next to the new leaf flutter and creature flight.
- Object inspector: translation table moved to `titles_pt.json` and the content id default removed, for the architecture guard.
- Statistics test fixture: added the face `grades` that the new faces require.
