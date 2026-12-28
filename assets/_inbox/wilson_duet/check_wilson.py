"""Checks of generate_wilson.py: measured from the Blender objects and from the exported GLB, written to NOTES.md."""
from __future__ import annotations

import json
import struct
from collections import Counter
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

import review_wilson as review
from generate_wilson import HEAD_SCALE, K, KEYS

ROOT: Path = Path(__file__).resolve().parent
# Bone names demanded by the brief.
SIDE_BONES = ["Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"] + [
    f"Hand{f}{i}" for f in ("Thumb", "Index", "Middle") for i in (1, 2, 3)]
FACE_BONES = ["Jaw"] + [s + n for s in ("Left", "Right") for n in ("Eye", "LidUpper", "LidLower", "Brow")]
BONES = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"] + [s + n for s in ("Left", "Right") for n in SIDE_BONES]
BAD = ("col", "convcol", "colonly", "convcolonly", "rigid", "navmesh", "occ", "occonly", "vehicle", "wheel",
       "noimp", "loop", "cycle", "alpha", "vcol")


def evaluated(obj: bpy.types.Object) -> tuple[list[Vector], list[list[int]]]:
    """Deformed vertices and polygons of an object in the current pose."""
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    return [v.co.copy() for v in mesh.vertices], [list(p.vertices) for p in mesh.polygons]


def covered(parts: dict[str, bpy.types.Object]) -> dict[str, list[int]]:
    """Body vertices lying under each garment at rest (ray along the body normal reaches the cloth)."""
    body = parts["body"]
    normals = [v.normal.copy() for v in body.data.vertices]
    out = {}
    for name in ("PART_SHIRT", "PART_SHORTS"):
        tree = BVHTree.FromPolygons(*evaluated(parts[name]))
        # Skip the rim vertices: only points well inside the garment count.
        lo, hi, wide = (0.97 * K, 1.215 * K, .25 * K) if name == "PART_SHIRT" else (0.56 * K, 0.80 * K, .22 * K)
        out[name] = [i for i, v in enumerate(body.data.vertices) if lo < v.co.z < hi and abs(v.co.x) < wide
                     and tree.ray_cast(v.co, normals[i], 0.05)[0] is not None]
    return out


def poke_through(rig: bpy.types.Object, parts: dict[str, bpy.types.Object], inside: dict[str, list[int]]) -> dict[str, int]:
    """In the current pose, covered body vertices that are no longer behind their garment."""
    verts, polys = evaluated(parts["body"])
    mesh = bpy.data.meshes.new("tmp")
    mesh.from_pydata(verts, [], polys)
    normals = [v.normal.copy() for v in mesh.vertices]
    out = {}
    for name, ids in inside.items():
        tree = BVHTree.FromPolygons(*evaluated(parts[name]))
        out[name] = sum(tree.ray_cast(verts[i], normals[i], 0.08)[0] is None for i in ids)
    bpy.data.meshes.remove(mesh)
    return out


def read_glb() -> tuple[dict, dict[str, Matrix]]:
    """JSON chunk of the exported GLB and the world matrix of every node."""
    data = (ROOT / "glb" / "wilson.glb").read_bytes()
    doc = json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])
    world: dict[str, Matrix] = {}

    def walk(i: int, parent: Matrix) -> None:
        """Accumulate node transforms."""
        node = doc["nodes"][i]
        x, y, z, w = node.get("rotation", (0, 0, 0, 1))
        local = Matrix.LocRotScale(Vector(node.get("translation", (0, 0, 0))),
                                   Quaternion((w, x, y, z)), Vector(node.get("scale", (1, 1, 1))))
        world[node["name"]] = parent @ local
        for child in node.get("children", []):
            walk(child, parent @ local)

    for i in doc["scenes"][0]["nodes"]:
        walk(i, Matrix.Identity(4))
    return doc, world


def review_side(s: int) -> str:
    """Mixamo side prefix."""
    return "Left" if s > 0 else "Right"


def run(rig: bpy.types.Object, parts: dict[str, bpy.types.Object]) -> None:
    """Measure the checklist and write NOTES.md."""
    rows: list[tuple[str, str, bool]] = []

    def check(item: str, value: str, ok: bool) -> None:
        """Record one checklist line."""
        rows.append((item, value, bool(ok)))

    body = parts["body"]
    review.reset(rig, body)
    names = [b.name for b in rig.data.bones]
    missing = [n for n in BONES + FACE_BONES if n not in names]
    check("Mixamo bones without prefix + face bones", f"{len(names)} bones, missing: {missing or 'none'}",
          not missing and len(names) == len(BONES + FACE_BONES))
    check("Face bones are children of Head", ", ".join(FACE_BONES),
          all(rig.data.bones[n].parent.name == "Head" for n in FACE_BONES))
    tris = {n: sum(len(p.vertices) - 2 for p in o.data.polygons) for n, o in parts.items()}
    check("Triangles (reference 6 000)", f"{sum(tris.values())}: " + ", ".join(f"{n} {t}" for n, t in tris.items()), True)
    mats = sorted({m.name for o in parts.values() for m in o.data.materials})
    check("Materials, at most 9", f"{len(mats)}: {', '.join(mats)}", len(mats) <= 9)
    keys = body.data.shape_keys.key_blocks
    moved = {k.name: max((a.co - b.co).length for a, b in zip(k.data, keys["Basis"].data)) for k in keys[1:]}
    check("Shape keys (largest move, m)", ", ".join(f"{k} {v:.3f}" for k, v in moved.items()),
          sorted(moved) == sorted(KEYS) and min(moved.values()) > .002)
    sockets = {o.name: o.parent_bone for o in bpy.data.objects if o.name.startswith("SOCKET_")}
    check("Sockets on bones", ", ".join(f"{k} -> {v}" for k, v in sorted(sockets.items())), len(sockets) == 4)
    most = max(len(v.groups) for o in parts.values() for v in o.data.vertices)
    off = max(abs(sum(g.weight for g in v.groups) - 1) for o in parts.values() for v in o.data.vertices)
    check("Weights: at most 4 per vertex, every vertex sums to 1", f"max {most}, worst sum error {off:.1e}",
          most <= 4 and off < 1e-4)
    open_edges = {}
    for n, o in parts.items():
        bm = bmesh.new()
        bm.from_mesh(o.data)
        open_edges[n] = sum(len(e.link_faces) != 2 for e in bm.edges)
        bm.free()
    check("Closed meshes (edges without exactly 2 faces)", str(open_edges), not any(open_edges.values()))
    skin_top = max(v.co.z for v in body.data.vertices)
    low = min(v.co.z for o in parts.values() for v in o.data.vertices)
    top = max(v.co.z for v in parts["PART_HAIR"].data.vertices)
    check("Height 1.70 m to the top of the head, feet on Z = 0", f"skull {skin_top:.3f}, hair {top:.3f}, lowest {low:.4f}",
          abs(skin_top - 1.70) < .005 and abs(low) < .002)
    inside = covered(parts)
    jaw_before = evaluated(body)[0]
    review.turn(rig, "Jaw", review.X, 15)
    jaw = max((a - b).length for a, b in zip(evaluated(body)[0], jaw_before))
    check("Jaw bone opens the mouth (15 degrees, largest move, m)", f"{jaw:.3f}", jaw > .015)
    review.reset(rig, body)
    review.face(rig, body, mouth={}, upper=(54, 54), lower=(34, 34), brows=((0, 0), (0, 0)))
    tree = BVHTree.FromPolygons(*evaluated(body))
    mats_of = [body.data.materials[p.material_index].name for p in body.data.polygons]
    bare = 0
    for s in (1, -1):
        eye = rig.pose.bones[review_side(s) + "Eye"].head
        # Rays from the front onto the visible disc of each eye must stop at a lid or the face, not at the eye.
        for dx in np.linspace(-.026, .026, 9) * HEAD_SCALE:
            for dz in np.linspace(-.024, .024, 9) * HEAD_SCALE:
                index = tree.ray_cast(eye + Vector((dx, -.3, dz)), Vector((0, 1, 0)))[2]
                bare += index is not None and mats_of[index] not in ("mat_skin", "mat_mouth")
    check("Blink shuts the eyes (front rays that reach anything but skin, of 162)", str(bare), bare == 0)
    pokes, lows = {}, {}
    for name, _ in review.POSES:
        review.reset(rig, body)
        review.pose(rig, name)
        pokes[name] = poke_through(rig, parts, inside)
        lows[name] = min(v.z for o in parts.values() for v in evaluated(o)[0])
    review.reset(rig, body)
    total = {n: len(v) for n, v in inside.items()}
    check("Skin poking through clothes in the 5 test poses (vertices)",
          f"covered {total['PART_SHIRT']} shirt / {total['PART_SHORTS']} shorts; " + ", ".join(
              f"{k} {v['PART_SHIRT']}/{v['PART_SHORTS']}" for k, v in pokes.items()),
          all(v[n] <= max(2, total[n] // 20) for v in pokes.values() for n in v))
    check("Lowest point in each test pose (m, floor = 0)", ", ".join(f"{k} {v:+.3f}" for k, v in lows.items()),
          min(lows.values()) > -.03)
    doc, world = read_glb()
    meshes = {m["name"]: m for m in doc["meshes"]}
    targets = meshes["body"].get("extras", {}).get("targetNames", [])
    check("GLB: skin, shape keys, no animation", f"{len(doc['skins'])} skin, {len(doc['skins'][0]['joints'])} joints, "
          f"targets {targets}, animations {len(doc.get('animations', []))}",
          len(doc["skins"][0]["joints"]) == len(names) and targets == list(KEYS) and not doc.get("animations"))
    toe, heel, hand = (world[n].translation for n in ("LeftToeBase", "LeftFoot", "LeftHand"))
    check("GLB: faces +Z and Left is +X", f"LeftToeBase z {toe.z:.3f} > LeftFoot z {heel.z:.3f}; LeftHand x {hand.x:.3f}",
          toe.z > heel.z and hand.x > 0)
    bad = [n for n in [o["name"] for o in doc["nodes"]] + list(meshes) + mats
           if n.lower().endswith(tuple(c + s for s in BAD for c in "-_$")) or n.lower().endswith(("loop", "cycle")) or "." in n]
    check("No Godot import suffixes or .001 names", str(bad or "none"), not bad)
    check("GLB nodes", ", ".join(n for n in world if n not in names), {"wilson", "rig", *parts} <= set(world))

    for item, value, ok in rows:
        print("OK  " if ok else "FAIL", item, "|", value)
    table = "\n".join(f"| {i} | {v} | {'OK' if ok else 'FAIL'} |" for i, v, ok in rows)
    (ROOT / "NOTES.md").write_text(NOTES.replace("{table}", table))


NOTES = """# Wilson (Duet): notes

Blender 5.2.1 LTS, run through the `bpy` module (Python). **Not verified:** `blender --background --python`, the Godot
import, Mixamo retargeting in Godot, and any animation beyond the still test poses.
Brief: docs/art/briefs/BRIEF_WILSON.md. Concept: docs/art/reference/wilson/wilson_concept.webp.

Files: `generate_wilson.py` (model, rig, export), `face_shapes.py` (face shape keys), `faces.json` (expressions),
`face_sheets.py` (renders them as the interface face camera sees them), `review_wilson.py` (poses, sheets),
`check_wilson.py` (checklist), `glb/wilson.glb`, `blend/wilson.blend`, `previews/` (`wilson_150px.png`: figure 150 px
high; `faces_*.png`: before and after and new expressions).

## Checklist (measured by the script)

| Item | Numbers | Result |
|---|---|---|
{table}

## Choices
- Proportions for small screens (operator's review): head 15 % bigger, limbs 40 % thicker, hands and feet 15 %
  bigger, thicker brows, mouth 25 % wider. The body below the chin is scaled by 0.949 so the skull top stays at 1.70 m.
  Limbs thicken less right at the shoulders and hips, so they still fit the torso.
- Front is **-Y in Blender** so that Wilson looks to +Z in the GLB (the brief), unlike the +Y front of the props.
- Hands are in T pose, palms down, thumbs forward. Ring and little fingers follow the `Middle` bones.
- Body is one closed surface under the clothes (neck, torso, arms, legs); head, fingers, feet and face parts are
  closed shells overlapping it.
- Eyes, lids and brows are inside `body`, skinned 100% to their own bones. Lids close by turning about X.
- Expressions are shape keys plus the two brow bones; the values are in `faces.json` (the test poses of
  `review_wilson.py` still use the bones). Eyes, mouth, brows and cheeks are separate keys, so faces can be mixed.
- Tear, sweat drop and blush strokes are tiny meshes that wait inside the head until their key brings them out.
- The greenish tone of the sick face is an engine effect and is not modelled.
- The coconut in the drinking pose is a preview prop taken from the coconut batch; it is not part of the asset.

## What the game still needs (not done: waits for the operator to pick the expressions)

1. Game model: `assets/models/characters/wilson/wilson.glb` is the animated export. Re-run `anim/animate_wilson.py`
   on top of PR 280 (same file) and copy the result. Until then the game shows the old face.
2. `wilson_body.gd`: `FACE_SHAPES` lists four keys; add the new ones (or read every blend shape of the mesh).
3. `content/wilson_look.json`, `faces`: take `current` from `faces.json`. `intensity` and `new` also need rules that
   choose them (strength of the feeling, energy need, sleeping, eating, working).
4. Blinking: a short timed `blink_l` + `blink_r` in `wilson_figure.gd` (none exists today), not over closed eyes.
5. Performance: 29 shape keys on the body mesh, not measured on web or phone. `glb/wilson.glb` went from 0.96 to
   2.35 MB; moving the head to its own mesh would shrink it if that matters.

Checked here: `anim/animate_wilson.py` still bakes its 49 clips on the new model (output discarded). On a figure
150 px high the big changes read (laugh, fright, bared teeth, tears, shut eyes, wink); soft intensities and gaze do not.
"""
