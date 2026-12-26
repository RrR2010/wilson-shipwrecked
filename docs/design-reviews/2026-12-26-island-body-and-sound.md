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

## Polish after the first playtest with sound

- **Levels** are set by measured loudness in `tools/audio/process_sounds.py` (one-shots by their loudest 400 ms, loops by integrated loudness, with a limiter); `content/sound_look.json` holds the mix.
- **Voice follows the picture.** The feeling shown by the balloon or the pose (`reactions`) is always voiced and cuts off a voice that sounds like something else. An act that is itself a sound (`fits`) is heard only when it can carry that feeling. Looking at something quietly (`quiet`) may murmur.
- **Positional sound** no longer has a distance filter, and a layer is heard from a point that moves smoothly with the listener.
- **Balloons** show the signs of the points of interest. **Acts with something on his head** (`on_head`) hang it on the figure's `head_top` node, which a character model must offer.
- Missing voice lines: a neutral murmur (`voice_neutral_short`; curious lines stand in), sadness and longing (`voice_sad_short`; silent).

## Second round

- Footsteps lowered; rain raised, with a second, lower-pitched copy of the loop for body. A real heavy-rain loop (`rain_heavy`) would be used by name.
- Long voice lines are for what weighs (`weight`): a very strongly raised feeling, or a fairly strong one new about that kind of thing; an act the first time. Short otherwise.
- **Tuning panel** (key T): sliders from `content/tunables.json` over values of the look files. A new value needs a row there and to be read live (or a hook for its file). "Copiar" gives the blocks to paste back; "Salvar" keeps them in `user://tuning.json`. Balloon duration is not there: it belongs to the thought service, outside the presentation.
