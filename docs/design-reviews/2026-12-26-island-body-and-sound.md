Status: OPEN

# The island gains a body and sound

Presentation only. No domain rule changed; nothing here is read back by the simulation.

## What was done

- **Models.** Approved draft models are mapped by entity kind in `content/diorama_look.json`. Scenery with no simulation meaning (tide lines, fallen branches, sea rocks) is strewn by `scatter` rules with a fixed seed; it does not affect walking. Water moves by material or colour name (`water` list), not per object.
- **Creatures.** A look with `"rig": true` keeps the model's named nodes. `idle` moves (look, beat, burst, blink) turn joints within the limits the model declares. Open wings are hidden; no flight yet.
- **Signs.** Points of interest have a screen-space sign. A place he has not visited (read from his `visited` belief) shows `?` and no name, in the signs and in the why panel. A landmark thing is signed once its place is known.
- **Sound.** `content/sound_look.json` maps events, moments, surfaces, materials, weather and daylight to sound groups. Group names with `$material`, `$family` or `$hit` fall back in order, so a new file (for example `hit_wood_01`) is used without code. `CueResolver` is pure; `SoundStage` plays.

## Where the sounds are

The private repository `wilson-shipwrecked-audio`, never this one. The game looks for `--audio=<folder>`, then `WILSON_AUDIO`, then a folder of that name beside the project or beside any folder the project is in. `none` or no folder means silence. It reads `assets/game/manifest.json` (level-adjusted copies, made by `tools/audio/process_sounds.py`), else `assets/audio/manifest.json`.

## Open questions

- Levels, voice frequency and ambience balance were set by measurement, not by ear.
- `split_*`, `tap_*`, `chop_*` and per-material `hit_*` groups do not exist yet; the ground's hit sound stands in.
- The daylight phase is always `day` today, so daylight rules have nothing to do yet.
- Sound prefers the material of an object's first part.
- Volume has keys and a mute button, no slider.
