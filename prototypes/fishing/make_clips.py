"""Author the prototype's four fishing clips on Wilson's rig and write models/wilson_fishing.glb.

Run with the bpy module (or Blender):  python make_clips.py
Wilson's game GLB and clips are not touched.

How it works and how it was kept compact (step by step):
1. rig, solver, key pose interpolation and baking come from wilson_duet/anim/animate_wilson.py;
2. holding the pole uses the grip helper of island_kit/hold_test.py: one (hand point, pole elevation) pair per key;
3. ``clips`` is only a table of those pairs plus how the body leans; the export mirrors the one of the game clips.

Example of one key: hand in front of the hip with the pole 40 degrees up
    key((-0.22, -0.28, 0.90), 40)
"""
from __future__ import annotations

import sys
from math import cos, radians, sin
from pathlib import Path

sys.dont_write_bytecode = True
HERE: Path = Path(__file__).resolve().parent
KIT: Path = HERE.parents[1] / "assets" / "_inbox" / "island_kit"
sys.path.insert(0, str(KIT))
import hold_test as hands  # noqa: E402  (adds the Wilson folders to the path and imports bpy)
import animate_wilson as anim  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector as V  # noqa: E402


def clips(rig: anim.Rig) -> dict:
    """name -> (seconds, loops, pose function, unused preview instants), the table ``anim.bake`` expects."""

    def key(point: tuple, elevation: float, lean: float = 3.0, both: bool = False, nod: float = 4.0) -> anim.Pose:
        """Standing pose with the pole ``elevation`` degrees above the horizon (over 90 points back)."""
        pose = anim.stand(spine=V((lean, 0, 0)), head=V((nod, 0, 0)), footL=V((0.11, -0.10, 0.081)), footR=V((-0.11, 0.08, 0.081)))
        up, at = radians(elevation), V(point)
        pole, fingers = V((0, -cos(up), sin(up))), V((0, -sin(up), -cos(up)))
        hands.grip(rig, pose, "R", at, pole, fingers)
        if both:
            # The left hand joins just behind the right one, on the butt end.
            hands.grip(rig, pose, "L", at - pole * 0.11 + V((0.03, 0, 0)), pole, fingers)
        return pose

    hold = key((-0.20, -0.28, 0.90), 42)
    wait = key((-0.18, -0.30, 0.88), 32, 4)
    back = key((-0.34, 0.02, 1.30), 118, -8)
    flick = key((-0.22, -0.40, 1.08), 22, 14)
    tense = key((-0.16, -0.34, 0.90), 24, 16, True, 10)
    heave = key((-0.14, -0.16, 1.08), 72, -14, True)
    give = key((-0.15, -0.24, 0.98), 52, -2, True)
    table = {
        "fish_cast": (1.6, False, [(0, "smooth", hold), (0.34, "smooth", back), (0.54, "in", flick), (0.70, "out", flick),
                                   (1.0, "smooth", wait)]),
        "fish_wait": (2.4, True, [(0, "smooth", wait), (0.5, "smooth", key((-0.18, -0.30, 0.892), 34, 5.5)), (1.0, "smooth", wait)]),
        "fish_bite": (0.6, False, [(0, "smooth", wait), (0.4, "out", tense), (1.0, "smooth", tense)]),
        "fish_pull": (2.4, False, [(0, "smooth", tense), (0.18, "out", heave), (0.36, "smooth", give), (0.52, "out", heave),
                                   (0.72, "smooth", heave), (1.0, "smooth", hold)])}
    return {name: (seconds, loops, anim.keyed(rig, keys), ()) for name, (seconds, loops, keys) in table.items()}


def main() -> None:
    """Build Wilson, bake the clips and export him with only those."""
    armature, parts = anim.model.build()
    for block in parts["body"].data.shape_keys.key_blocks:
        block.value = 0.0
    bpy.context.scene.render.fps = anim.FPS
    # The real palm sockets, as hold_test reads them.
    bpy.context.view_layer.update()
    for side in ("R", "L"):
        hands.PALM[side] = bpy.data.objects[f"SOCKET_HAND_{side}"].matrix_world.translation.copy()
    rig = anim.Rig(armature, parts)
    for name, s in anim.bake(rig, clips(rig)).items():
        print(f"{name}: frames {s['frames']:.0f}, lowest {s['lowest']:+.3f} m, leg miss {s['leg_miss'] * 1000:.0f} mm, "
              f"max turn per frame {s['jump']:.0f} deg")
    out = HERE / "models" / "wilson_fishing.glb"
    bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB", export_yup=True, export_extras=True, export_skins=True,
                              export_morph=True, export_morph_animation=False, export_apply=False, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=False,
                              export_optimize_animation_size=False)
    anim.strip_channels(out)


if __name__ == "__main__":
    main()
