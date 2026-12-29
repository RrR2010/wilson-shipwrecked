# Critter animations (side task 3.1, part two)

Four clips per animal as node animations: no skeleton, models and rest poses of `../glb/` unchanged, except that
the puffer's rest pose hides `PART_BODY_PUFFED` by scale. **The snake is different**: a skinned body on a bone chain
(`animate_snake.py`), with six clips: coiled `idle`, `startle`, `curious`; stretched out `move` (slithering);
`uncoil` from coiled to stretched and `coil` back. It is about 1.9 m long stretched; both states are centred on
the origin, so the engine can swap clips without moving the node. Written by `animate_critters.py`; `shoot_critters.gd`
renders them in Godot with their sounds. `clips.json` says which clips loop, which sound goes with each and when;
most clips have none, as the real animal is quiet there. Walks use Wilson's `step_*` banks of the ground they are
on (`steps`; the hermit's `bank` is `soft_step`, faded copies made by `soft_steps.py`), and `_moods` names the monkey's and the boar's calls per feeling. **Nothing in the game creates or plays these yet**: that needs content and code, outside this asset batch.

Limits: the snake's lids and tongue are bones, not `PART_*` nodes; the hermit's home does not collide with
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
| snake | move, uncoil, coil, startle, curious, idle | 0.000 | 39 |
| puffer | idle, swim, puff, happy | 0.000 | 11 |
