"""Put every holdable island kit model in Wilson's hands by its grip anchors: render it and measure it.

Run after generate_island_kit.py:  python hold_test.py   (needs bpy and Pillow)
Writes previews/hold.png (whole body and hands), previews/hold_small.png (figure about 150 px tall) and prints numbers.

How it works and how it was kept compact (step by step):
1. scene, camera and grid come from content_pack/contact_sheet.py; Wilson's rig and pose solver from animate_wilson.py;
2. a hand holding a shaft is three directions (grip point, thumb = shaft, fingers); ``grip`` turns them into the wrist
   target of the solver, so one table of numbers (``HOLDS``) describes all six poses;
3. the model is the exported GLB, moved so that ANCHOR_GRIP lands on the hand (anchor +Z on the thumb, +Y on fingers);
4. numbers: how far the second hand stays from ANCHOR_GRIP_02, how much each wrist bends and which body parts other
   than hands the model cuts through.

Example, one tool only:
    python -c "import hold_test as t; t.hold('spear')"
"""
from __future__ import annotations

import sys
from math import degrees, radians
from pathlib import Path

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
ANIM: Path = ROOT.parent / "wilson_duet" / "anim"
sys.path[:0] = [str(ROOT), str(ROOT.parent / "content_pack"), str(ANIM)]
import contact_sheet as cs  # noqa: E402  (bpy is imported in there)
import animate_wilson as anim  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector as V  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

# Palm centre of each hand in the rest pose, read by ``scene`` from the model's own SOCKET_HAND_R / _L.
PALM: dict[str, V] = {}
# Thumb direction of both hands in the rest pose (fingers point away from the body along X).
THUMB = V((0, -1, 0))
# id -> (label, view turn, right hand (grip point, thumb, fingers), left hand or None, extra pose values).
# Wilson faces -Y; his right is -X. A left hand grip point is read from ANCHOR_GRIP_02.
HOLDS: dict[str, tuple] = {
    "spear": ("lança", 35, ((-0.36, -0.20, 0.84), (0, 0, 1), (0, -1, 0)), None, {}),
    "fishing_rod": ("vara de pesca", -65, ((-0.27, -0.27, 0.82), (0, -0.64, 0.77), (0, -0.77, -0.64)), None, {}),
    "stone_knife": ("faca de pedra", -40, ((-0.27, -0.27, 0.86), (0, -0.50, 0.87), (0, -0.87, -0.50)), None, {}),
    "broken_guitar": ("violão quebrado", 55, ((-0.34, -0.04, 0.62), (0, -0.98, -0.18), (0, 0.18, -0.98)), None, {}),
    "shovel": ("pá (duas mãos)", -55, ((-0.20, -0.22, 1.02), (0.35, -0.60, -0.70), (0.3, -0.68, 0.67)),
               (None, (0.35, -0.60, -0.70), (-0.95, -0.2, 0.05)), {"spine": V((16, 0, 0))}),
    "oar": ("remo (duas mãos)", 15, ((-0.25, -0.30, 0.86), (1, 0, 0), (0, -1, 0)), (None, (1, 0, 0), (0, -1, 0)), {}),
}


def hand_turn(side: str, thumb: V, fingers: V) -> Matrix:
    """World rotation of a hand whose thumb and fingers point as given (fingers are squared against the thumb)."""
    rest = anim.frame(V((1 if side == "L" else -1, 0, 0)), THUMB)
    return anim.frame(fingers - thumb * fingers.dot(thumb) / thumb.length_squared, thumb) @ rest.transposed()


def grip(rig: anim.Rig, pose: dict, side: str, point: V, thumb: V, fingers: V) -> Matrix:
    """Write into ``pose`` the wrist target and hand direction that put the palm centre on ``point``."""
    name = ("Left" if side == "L" else "Right") + "Hand"
    turn = hand_turn(side, thumb, fingers)
    pose["hand" + side] = point - turn @ (PALM[side] - rig.head[name])
    pose["elb" + side] = V((0.8 if side == "L" else -0.8, 0.7, -0.4))
    pose["hdir" + side] = turn @ V((1 if side == "L" else -1, 0, 0))
    pose["palm" + side] = turn @ V((0, 0, -1))
    pose["curl" + side] = 62.0
    return turn


def scene() -> anim.Rig:
    """Game light and sand plus Wilson appended from his animation .blend, at rest."""
    cs.new_scene()
    with bpy.data.libraries.load(str(ANIM / "blend" / "wilson_anim.blend")) as (src, dst):
        dst.objects = src.objects
    objects = [o for o in dst.objects if o and o.type in ("EMPTY", "ARMATURE", "MESH") and not o.name.startswith("Icosphere")]
    for obj in objects:
        bpy.context.scene.collection.objects.link(obj)
    rig = next(o for o in objects if o.type == "ARMATURE")
    rig.animation_data_clear()
    parts = {o.name: o for o in objects if o.type == "MESH"}
    bpy.context.view_layer.update()
    for side in ("R", "L"):
        PALM[side] = next(o for o in objects if o.name.startswith(f"SOCKET_HAND_{side}")).matrix_world.translation.copy()
    for block in parts["body"].data.shape_keys.key_blocks:
        block.value = 0.0
    return anim.Rig(rig, parts)


def apply(rig: anim.Rig, q: dict, p: dict) -> None:
    """Set the solved world rotations on the pose bones (the face keeps its rest)."""
    for name in (n for n in rig.order if n not in anim.FACE):
        parent, bone = rig.parent[name], rig.obj.pose.bones[name]
        local = q[parent].transposed() @ q[name] if parent else q[name]
        bone.rotation_mode = "QUATERNION"
        bone.rotation_quaternion = (rig.rest[name].transposed() @ local @ rig.rest[name]).to_quaternion()
        if not parent:
            bone.location = rig.rest[name].transposed() @ (p[name] - rig.head[name])
    bpy.context.view_layer.update()


def cuts(tool: list) -> dict[str, int]:
    """Wilson faces the model crosses, counted by the bone that moves them (hands and fingers left out)."""
    graph = bpy.context.evaluated_depsgraph_get()

    def tree(obj) -> tuple[BVHTree, object]:
        mesh = obj.evaluated_get(graph).to_mesh()
        return BVHTree.FromPolygons([obj.matrix_world @ v.co for v in mesh.vertices], [list(f.vertices) for f in mesh.polygons]), mesh

    found: dict[str, int] = {}
    mine = [tree(o)[0] for o in tool if o.type == "MESH"]
    for obj in (o for o in bpy.context.scene.objects if o.type == "MESH" and o.find_armature()):
        theirs, mesh = tree(obj)
        names = [g.name for g in obj.vertex_groups]
        for face in {b for t in mine for _, b in t.overlap(theirs)}:
            weights = obj.data.vertices[mesh.polygons[face].vertices[0]].groups
            bone = names[max(weights, key=lambda g: g.weight).group]
            if "Hand" not in bone:
                found[bone] = found.get(bone, 0) + 1
    return found


def hold(name: str) -> list[tuple[Path, str, str]]:
    """Pose, place, measure and render one model; returns its cells (whole, hands, small)."""
    label, view, right, left, extra = HOLDS[name]
    rig = scene()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "glb" / f"{name}.glb"))
    tool = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    anchors = {o.name.split(".")[0]: o.matrix_world.copy() for o in tool if o.name.startswith("ANCHOR_")}
    pose = anim.stand(**extra)
    point, thumb, fingers = (V(v) for v in right)
    turn = grip(rig, pose, "R", point, thumb, fingers)
    # The model's anchor frame goes exactly onto the hand frame (Y = fingers, Z = thumb).
    y, z = turn @ V((-1, 0, 0)), turn @ THUMB
    target = Matrix((y.cross(z), y, z)).transposed().to_4x4()
    target.translation = point
    move = target @ anchors["ANCHOR_GRIP"].inverted()
    second = move @ anchors["ANCHOR_GRIP_02"].translation if left else None
    if left:
        grip(rig, pose, "L", second, V(left[1]), V(left[2]))
    q, p = rig.solve(pose)
    apply(rig, q, p)
    for obj in (o for o in tool if o.parent is None):
        obj.matrix_world = move @ obj.matrix_world
    bpy.context.view_layer.update()
    note = []
    for side, long in (("R", "Right"), ("L", "Left"))[: 2 if left else 1]:
        palm = p[long + "Hand"] + q[long + "Hand"] @ (PALM[side] - rig.head[long + "Hand"])
        wanted = point if side == "R" else second
        bend = degrees((q[long + "ForeArm"] @ V((1 if side == "L" else -1, 0, 0))).angle(q[long + "Hand"] @ V((1 if side == "L" else -1, 0, 0))))
        note.append(f"{side}: miss {(palm - wanted).length * 1000:.0f} mm, wrist {bend:.0f} deg")
    low = min(p_.z for p_ in cs.corners(tool))
    print(f"{name:14s} {' | '.join(note)} | lowest {low:+.2f} m | cuts {cuts(tool) or 'none'}")
    # The whole group turns for the camera.
    spin = Matrix.Rotation(radians(view), 4, "Z")
    for obj in (o for o in bpy.context.scene.objects if o.parent is None and o.name != "ground" and o.type != "LIGHT"):
        obj.matrix_world = spin @ obj.matrix_world
    bpy.context.view_layer.update()
    body = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name != "ground" and o not in tool]
    whole, hands, small = (cs.TMP / f"hold_{name}_{kind}.png" for kind in ("whole", "hands", "small"))
    cs.shot(cs.corners(body) + cs.corners(tool), whole, (440, 440), 0.92)
    focus = spin @ (point if not left else (point + second) / 2)
    cs.shot([focus], hands, (440, 440), height=0.55 if not left else 1.0, focus=focus)
    # Wilson is 1.81 m with his hair: 3.1 m of picture height in 260 px shows him about 150 px tall.
    cs.shot([focus], small, (420, 260), height=3.1, focus=spin @ V((0, -0.2, 0.9)))
    size = f"{name}"
    return [(whole, label, size), (hands, f"{label}: mãos", size), (small, label, size)]


def main() -> None:
    """All poses, then the two sheets."""
    cs.TMP.mkdir(exist_ok=True)
    cells = [hold(name) for name in HOLDS]
    cs.grid([c for row in cells for c in row[:2]], 2, "Teste de pega: corpo e mãos", ROOT / "previews" / "hold.png")
    cs.grid([row[2] for row in cells], 2, "Pequeno: Wilson com ~150 px", ROOT / "previews" / "hold_small.png")


if __name__ == "__main__":
    main()
