"""Wilson walks to the hut door, turns, crouches, backs in, sits, lies down and sleeps: new motions, test and film.

Presentation study only: the three new clips live in this script, not in the game's character file.

How it works and how it was kept compact (step by step):
1. the clips are written with the pose solver the game's clips were made with (``animate_wilson``): a pose is a few
   numbers, so a crouch is ``stand`` with low hips and a leaning back, and the crouched walk is the shared gait;
2. ``crouch_down`` (stand to crouch), ``crouch_walk`` and ``crouch_sit`` (crouch to the pose ``lie_down`` starts from)
   are the only new ones; walking, lying down and sleeping are the game's clips;
3. the route is a list of legs (clip, seconds, from, to, facing), so the same list drives the test and the film;
4. the test skins Wilson on every frame and intersects him with every part of the finished hut.

Example: check the route, then render it
    python wilson_enter.py check
    python wilson_enter.py film /tmp/enter
"""
from __future__ import annotations

import json
import sys
from math import atan2, ceil, cos, pi
from pathlib import Path
from typing import Callable

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path[:0] = [str(ROOT), str(ROOT.parent / "wilson_duet" / "anim")]
import render_builds as r  # noqa: E402  (bpy is imported in there)
import animate_wilson as a  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

# Film rate, crouched walking speed (m/s) and the parts he may touch: what he lies on and what is flat on the ground.
FPS: int = 12
CREEP: float = 0.55
FLOOR: tuple[str, ...] = ("sleeping_mat", "post_mound_a")


def crouch(rig: a.Rig, bob: float = 0.0, reach: float = 0.0) -> a.Pose:
    """Low squat with the back leaning, eyes ahead and the hands near the knees."""
    pose = a.stand(hips=a.vec(0, 0.10, -0.40 + bob), hrot=a.vec(16, 0, 0), spine=a.vec(46, 0, 0), head=a.vec(-46, 0, 0),
                   footL=a.vec(0.16, -0.06, 0.085), footR=a.vec(-0.16, 0.08, 0.085), kneeL=a.vec(0.35, -1, 0),
                   kneeR=a.vec(-0.35, -1, 0), elbL=a.vec(1, 0.5, 0), elbR=a.vec(-1, 0.5, 0), curlL=20.0, curlR=20.0)
    for k, _, s in a.SIDES:
        pose["hand" + k] = rig.chest(pose, a.vec(s * 0.26, -0.16 - reach * s, 0.66))
    return pose


def crouch_walk(rig: a.Rig) -> a.Clip:
    """Small flat steps with the body held low; the hands balance in turns."""
    gait = a.Gait(CREEP, 30, 0.66, 0.05, 6, 12, 0.15)

    def body(t: float) -> a.Pose:
        pose = crouch(rig, 0.012 * cos(4 * pi * t), 0.06 * cos(2 * pi * t))
        for k, _, _ in a.SIDES:
            del pose["hand" + k]
        for k, _, s in a.SIDES:
            pose["c" + k] = a.vec(s * 0.26, -0.16 - 0.06 * s * cos(2 * pi * t), 0.66)
        return pose

    return a.locomotion(rig, gait, body)


def new_clips(rig: a.Rig) -> dict[str, tuple[float, bool, a.Clip, tuple[float, ...]]]:
    """The three motions the hut needs, in the table format ``animate_wilson.bake`` takes."""
    low = crouch(rig)
    half = a.sitting(18, -18, drop=0.22)
    half.update(handL=a.vec(0.30, 0.22, 0.22), handR=a.vec(-0.30, 0.22, 0.22))
    return {"crouch_down": (0.8, False, a.keyed(rig, [(0, "smooth", a.stand()), (1, "smooth", crouch(rig))]), ()),
            "crouch_walk": (1.0, True, crouch_walk(rig), ()),
            "crouch_sit": (1.2, False, a.keyed(rig, [(0, "smooth", low), (0.55, "smooth", half),
                                                     (1, "smooth", a.sitting(9, 0))]), ())}


def route(wilson: r.Wilson) -> list[tuple[str, str, float, Vector, Vector, float, float]]:
    """Legs of the way in: (caption, clip, seconds, from, to, heading at the start, heading at the end)."""
    out, door, bed = Vector((0.9, 2.55, 0)), Vector((0.0, 1.75, 0)), Vector((-0.02, -0.12, 0))
    outwards = pi / 2
    towards = atan2(door.y - out.y, door.x - out.x)
    creep = (door - bed).length / CREEP
    length = wilson.length
    # He turns outside and backs in, so there is no turning under the low roof and his face stays in view.
    return [("Anda até a entrada", "walk_neutral", (door - out).length / 1.2, out, door, towards, towards),
            ("Vira de costas", "idle_neutral", 0.8, door, door, towards, outwards),
            ("Abaixa", "crouch_down", 0.8, door, door, outwards, outwards),
            ("Entra de ré, abaixado", "crouch_walk", creep, door, bed, outwards, outwards),
            ("Senta", "crouch_sit", 1.2, bed, bed, outwards, outwards),
            ("Deita", "lie_down", length("lie_down"), bed, bed, outwards, outwards),
            ("Dorme", "sleep", length("sleep"), bed, bed, outwards, outwards)]


def setup() -> tuple[r.Wilson, list[BVHTree], list[str], list[bpy.types.Object]]:
    """The finished hut, Wilson with the new clips and a collision tree per part he must not cross."""
    r.VIEWS["hut_door"] = (7.6, 0.6, (0, 0), (0, 0), 7, 13)
    r.stage("hut_door")
    build = json.loads((ROOT / "recipes.json").read_text(encoding="utf-8"))["hut"]
    lib, sockets = r.Library(), r.sockets_of(build["site"])
    trees, names = [], []
    for row in build["steps"]:
        for name, at in r.pieces(row, sockets):
            placed = lib.place(name, at)
            if name in FLOOR:
                continue
            for obj, _ in placed:
                obj.data.calc_loop_triangles()
                trees.append(BVHTree.FromPolygons([obj.matrix_world @ v.co for v in obj.data.vertices],
                                                  [list(t.vertices) for t in obj.data.loop_triangles]))
                names.append(f"{row['step']} {name}")
    wilson = r.Wilson()
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == wilson.rig]
    rig = a.Rig(wilson.rig, {o.name: o for o in meshes})
    keep = wilson.rig.animation_data.action
    a.bake(rig, new_clips(rig))
    for track in list(wilson.rig.animation_data.nla_tracks):
        if track.name.startswith("crouch"):
            wilson.rig.animation_data.nla_tracks.remove(track)
    wilson.rig.animation_data.action = keep
    return wilson, trees, names, meshes


def frames(wilson: r.Wilson) -> list[tuple[str, str, float, Vector, float]]:
    """Every film frame of the route: caption, clip, clip time, position and heading."""
    out = []
    for caption, clip, seconds, start, end, h0, h1 in route(wilson):
        n = ceil(seconds * FPS)
        turn = (h1 - h0 + pi) % (2 * pi) - pi
        for i in range(n):
            t = (i + 1) / n
            once = clip in ("crouch_down", "crouch_sit", "lie_down")
            # The crouched walk runs backwards, because he goes in facing out.
            clip_time = t * (wilson.length(clip) - 0.02) if once else (-i if clip == "crouch_walk" else i) / FPS
            out.append((caption, clip, clip_time, start.lerp(end, t), h0 + turn * t))
    return out


def body_tree(meshes: list[bpy.types.Object]) -> BVHTree:
    """Wilson's skinned surface at the current frame."""
    graph = bpy.context.evaluated_depsgraph_get()
    verts: list[Vector] = []
    tris: list[list[int]] = []
    for obj in meshes:
        ev = obj.evaluated_get(graph)
        mesh = ev.to_mesh()
        mesh.calc_loop_triangles()
        base = len(verts)
        verts += [obj.matrix_world @ v.co for v in mesh.vertices]
        tris += [[base + i for i in t.vertices] for t in mesh.loop_triangles]
        ev.to_mesh_clear()
    return BVHTree.FromPolygons(verts, tris)


def main(mode: str, out: Path | None) -> None:
    """``check`` counts the frames where he crosses the hut; ``film`` renders the way in."""
    wilson, trees, names, meshes = setup()
    steps = frames(wilson)
    hits: dict[str, set[str]] = {}
    captions = []
    for i, (caption, clip, clip_time, position, heading) in enumerate(steps):
        wilson.pose(clip, clip_time, position, heading)
        if mode == "check":
            body = body_tree(meshes)
            for tree, name in zip(trees, names):
                if body.overlap(tree):
                    hits.setdefault(f"{caption}: {name}", set()).add(str(i))
        else:
            r.render(out / f"door_{i:04d}.jpg")
            captions.append(caption)
    if mode == "check":
        print(f"{len(steps)} frames, {len(set().union(*hits.values()) if hits else set())} with Wilson crossing the hut")
        for key, where in sorted(hits.items()):
            print(f"  {key}: {len(where)} frames")
    else:
        (out / "door_labels.json").write_text(json.dumps(captions, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    target = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    if target:
        target.mkdir(parents=True, exist_ok=True)
    main(sys.argv[1], target)
