# Fishing prototype (draft)

Isolated Godot 4.7 project: presentation only, no simulation, no game rules. The game project skips this folder.

```
python make_clips.py                      # rebuilds models/wilson_fishing.glb (needs bpy)
godot --path prototypes/fishing           # play the loop
godot --path prototypes/fishing --write-movie fishing.avi --fixed-fps 30 --quit-after 330
```

- `fishing.gd`: clips on a clock, pole on the hand through `ANCHOR_GRIP`, line rebuilt each frame between the
  `SOCKET_ATTACHMENT_01` of the pole and of the float, float cast, bob, dip and pull.
- `make_clips.py`: `fish_cast`, `fish_wait`, `fish_bite`, `fish_pull` (none of Wilson's 49 game clips fished).
- `models/`: copies of the island kit pole and float; `sea.gdshader` is a copy of the game's sea shader.
- Not done: no fish is caught, no sound, Wilson does not turn or walk, not wired into the game.
