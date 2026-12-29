# Critter animations (side task 3.1, part two)

Four clips per animal as node animations: no skeleton, models and rest poses of `../glb/` unchanged, except that
the puffer's rest pose hides `PART_BODY_PUFFED` by scale. Written by `animate_critters.py`; `shoot_critters.gd`
renders them in Godot with their sounds. `clips.json` says which clips loop, which sound goes with each and when;
most clips have none, as the real animal is quiet there. Walks use Wilson's `step_*` banks of the ground they are
on (`steps`), and `_moods` names the monkey's and the boar's calls per feeling. **Nothing in the game creates or plays these yet**: that needs content and code, outside this asset batch.

Limits: the snake's coil is one mesh, so it sways and does not slither; the hermit's home does not collide with
anything; loop modes have to be set in the engine. Each clip keeps only what it moves once imported: the editor's
default import handles that, but loading with `GLTFDocument.generate_scene` needs `remove_immutable_tracks` off,
or a joint one clip leaves alone drops to zero in it. The sounds are the `critter_*` banks in the private
audio repository, beside Wilson's `step_*` and `crab_snip`.

| asset | clips | largest lift to keep feet out of the ground (m) | child nodes |
|---|---|---|---|
| turtle | idle, walk, startle, happy | 0.009 | 12 |
| hermit | idle, walk, startle, wave | 0.021 | 15 |
| monkey | idle, walk, steal, laugh | 0.030 | 14 |
| boar | idle, walk, grumpy, startle | 0.012 | 12 |
| snake | idle, move, startle, curious | 0.000 | 8 |
| puffer | idle, swim, puff, happy | 0.000 | 11 |
