"""Generate the Wilson Shipwrecked animals batch: ``gerald`` (parrot), ``gull`` and ``crab``.

Brief: docs/art/briefs/BRIEF_LOTE_ANIMAIS.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_animals.py
or, with the official ``bpy`` module installed,  python generate_animals.py

How it works and how it was kept compact (step by step):
1. materials, previews and mesh checks are imported from the landscape generator, never copied;
2. every mass is one ``solid`` (convex hull) or ``blob`` (jittered ellipsoid), every feather one ``feather``,
   every limb one ``tube``; eyes, pupils and lids are concentric spheres and ``shell`` caps;
3. a node is a ``Part``: mesh in asset space plus parent, pivot and hinge frame; ``assemble`` turns that into the
   Blender hierarchy (local mesh, origin at the joint, local +X = hinge axis);
4. left side pieces are mirrored from the right side (``mirror``), so each pair is written once;
5. poses are tables of local angles applied to the real objects, so the pose sheet tests the real pivots.

Example, one asset only:  python -c "import generate_animals as a; a.export_one('crab')"
"""
from __future__ import annotations

import json
import struct
import sys
from dataclasses import dataclass, field
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Callable

# The sibling generator holds the shared helpers; its folder goes on the path before importing it.
ROOT: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / "landscape"))
# No __pycache__ folders inside the asset tree.
sys.dont_write_bytecode = True
import generate_landscape as land  # noqa: E402  (bpy is imported in there, before mathutils)
from generate_landscape import (FORBIDDEN, Mesh, Node, X, Y, Z, closed_and_outward, dome, material,  # noqa: E402
                                mesh_data, new_object, outward, tube, world)
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402


def linear(code: str) -> tuple[float, float, float]:
    """sRGB "#RRGGBB" to the linear RGB Blender expects."""
    srgb = (int(code[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


# Slot name (":variant" keeps the slot name and changes the colour) -> (colour, roughness).
land.MATERIALS.update({key: (linear(code), rough) for key, code, rough in (
    ("mat_feather", "#4FAF45", 0.8), ("mat_feather_wing", "#2E7D4F", 0.75), ("mat_feather_yellow", "#F7C22E", 0.7),
    ("mat_dark", "#211A18", 0.55), ("mat_eye", "#F7F3E6", 0.45), ("mat_feather:white", "#EEF0EA", 0.8),
    ("mat_feather_gray", "#7F8E99", 0.8), ("mat_beak", "#F2AE1F", 0.6), ("mat_shell:crab", "#D9482B", 0.6),
    ("mat_shell_light", "#F4A15D", 0.6))})


# ---------------------------------------------------------------- nodes

@dataclass
class Part(Node):
    """A node of an animal: mesh in asset space (or an empty), its parent, joint and hinge frame."""

    parent: str = ""
    pivot: Vector = field(default_factory=Vector)
    basis: Matrix = field(default_factory=lambda: Matrix.Identity(3))
    extras: dict = field(default_factory=dict)


def hinge(low: float, high: float, **more: object) -> dict:
    """Extras of a one axis joint: local +X, degrees, positive as described in the notes."""
    return {"motion": "hinge", "axis": "x", "min_deg": low, "max_deg": high, **more}


def ball(pitch: tuple[int, int], yaw: tuple[int, int], roll: tuple[int, int] = (0, 0)) -> dict:
    """Extras of a free joint, in engine neutral terms (pitch, yaw, roll)."""
    return {"motion": "ball", "pitch_deg": list(pitch), "yaw_deg": list(yaw), "roll_deg": list(roll)}


def axes(x: Vector, z: Vector = Z) -> Matrix:
    """Frame with local +X along ``x`` and local +Z as close as possible to ``z``."""
    x = x.normalized()
    z = (z - x * z.dot(x)).normalized()
    return Matrix((x, z.cross(x), z)).transposed()


def empty(name: str, parent: str, at: Vector) -> Part:
    """Anchor or socket: an empty with the asset's axes (+Y forward, +Z up)."""
    return Part(name, None, at.copy(), parent=parent, pivot=at.copy())


# ---------------------------------------------------------------- geometry

def solid(points: list[Vector], mat: str) -> Mesh:
    """Closed flat faceted convex hull (finer weld distance than the landscape one: these are small animals)."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.0008)
    bmesh.ops.convex_hull(bm, input=list(bm.verts))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    mesh = Mesh([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], [mat] * len(bm.faces))
    bm.free()
    return mesh


def blob(rng: Random, centre: Vector, radii: tuple[float, float, float], mat: str, count: int = 40,
         rough: float = 0.07, tilt: float = 0.0) -> Mesh:
    """Jittered ellipsoid (uneven facets); ``tilt`` in degrees raises its +Y end."""
    turn = Matrix.Rotation(radians(tilt), 3, "X")
    points = [Vector([d[i] * radii[i] for i in range(3)]) * rng.uniform(1 - rough, 1 + rough)
              for d in dome(count, -1.0)]
    return solid([turn @ p + centre for p in points], mat)


def feather(base: Vector, tip: Vector, width: float, normal: Vector, mat: str, thick: float = 0.008) -> Mesh:
    """Closed leaf shaped feather from ``base`` to ``tip``, flat towards ``normal``, with a raised quill."""
    along = tip - base
    side = normal.cross(along).normalized()
    up = along.cross(side).normalized()
    mid = base + along * 0.55
    return solid([base - side * width * 0.22, base + side * width * 0.22, base + up * thick, mid - side * width / 2,
                  mid + side * width / 2, mid + up * thick, mid - up * thick * 0.35, tip], mat)


def shell(centre: Vector, axis: Vector, half: float, outer: float, inner: float, mat: str, rings: int = 3,
          segments: int = 10) -> Mesh:
    """Closed spherical cap of half angle ``half`` (degrees): eyelids, pupils and glints."""
    axis = axis.normalized()
    e1 = axis.orthogonal().normalized()
    e2 = axis.cross(e1)
    mesh = Mesh()
    # Two layers (outer, inner), each a pole followed by the rings.
    for r in (outer, inner):
        mesh.v.append(centre + axis * r)
        for k in range(1, rings + 1):
            a = radians(half) * k / rings
            mesh.v += [centre + (axis * cos(a) + (e1 * cos(f) + e2 * sin(f)) * sin(a)) * r
                       for f in (2 * pi * i / segments for i in range(segments))]
    layer = 1 + rings * segments

    def at(side: int, k: int, i: int) -> int:
        """Vertex index of ring ``k`` (1 based)."""
        return side * layer + 1 + (k - 1) * segments + i % segments

    for side in (0, 1):
        tris = [[side * layer, at(side, 1, i), at(side, 1, i + 1)] for i in range(segments)]
        for k in range(1, rings):
            for i in range(segments):
                a0, a1, b0, b1 = at(side, k, i), at(side, k, i + 1), at(side, k + 1, i), at(side, k + 1, i + 1)
                tris += [[a0, b0, b1], [a0, b1, a1]]
        mesh.t += tris if side == 0 else [t[::-1] for t in tris]
    # Rim joining the two layers.
    for i in range(segments):
        o0, o1, n0, n1 = at(0, rings, i), at(0, rings, i + 1), at(1, rings, i), at(1, rings, i + 1)
        mesh.t += [[o0, n0, n1], [o0, n1, o1]]
    mesh.m = [mat] * len(mesh.t)
    return outward(mesh)


def merge(*meshes: Mesh) -> Mesh:
    """Union of closed shells in one mesh."""
    out = Mesh()
    for m in meshes:
        out.add(m)
    return out


def mirror(mesh: Mesh) -> Mesh:
    """Left side copy of a right side mesh (X negated, winding reversed)."""
    return Mesh([Vector((-p.x, p.y, p.z)) for p in mesh.v], [t[::-1] for t in mesh.t], list(mesh.m))


def flip(p: Vector, side: int) -> Vector:
    """Point on the right (side = 1) or mirrored to the left (side = -1)."""
    return Vector((p.x * side, p.y, p.z))


def floor(mesh: Mesh) -> Mesh:
    """Press the soles flat on the ground (everything within 4 mm of Z = 0, or below it, goes to 0)."""
    return mesh.moved(lambda p: Vector((p.x, p.y, 0.0 if p.z < 0.004 else p.z)))


def eye(parent: str, suffix: str, centre: Vector, gaze: Vector, radius: float, white: str, lid_mat: str, rest_deg: float,
        roll_deg: float = 0.0, look: Vector | None = None) -> list[Part]:
    """Eyeball with pupil and glint, plus its upper lid.

    ``rest_deg`` is the angle between the lid axis and the gaze (130 = wide open, 90 = half, 20 = shut).
    ``roll_deg`` slants the lid edge (the mood), ``look`` is where the pupil points (defaults to the gaze).
    """
    g = gaze.normalized()
    up = Matrix.Rotation(radians(roll_deg), 3, g) @ (Z - g * Z.dot(g)).normalized()
    p = (look or g).normalized()
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=radius)
    bm.verts.index_update()
    ball_ = Mesh([v.co + centre for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces],
                 [white] * len(bm.faces))
    bm.free()
    glint = (p + up * 0.22 + p.cross(up) * 0.18).normalized()
    ball_.add(shell(centre, p, 34, radius * 1.045, radius * 0.93, "mat_dark"))
    ball_.add(shell(centre, glint, 8, radius * 1.08, radius * 1.0, ball_.m[0], 1, 6))
    lid_axis = g * cos(radians(rest_deg)) + up * sin(radians(rest_deg))
    lid = shell(centre, lid_axis, 80, radius * 1.20, radius * 1.10, lid_mat, 4, 12)
    # The eye frame has +Y on the gaze; the lid hinge turns "up" towards the gaze (positive closes).
    look_frame = axes(g.cross((Z - g * Z.dot(g)).normalized()), (Z - g * Z.dot(g)).normalized())
    return [Part(f"PART_EYE_{suffix}", ball_, parent=parent, pivot=centre, basis=look_frame,
                 extras=ball((-20, 20), (-25, 25))),
            Part(f"PART_LID_{suffix}", lid, parent=parent, pivot=centre, basis=axes(up.cross(g), up),
                 extras=hinge(rest_deg - 135, rest_deg - 15, closed_deg=rest_deg - 15, half_deg=rest_deg - 92))]


# ---------------------------------------------------------------- birds

def open_wing(rng: Random, shoulder: Vector, span: float, chord: float, flight: str, cover: str, tip: str) -> Mesh:
    """Right hand spread wing: arm, five splayed primaries, a row of secondaries and two rows of coverts."""
    elbow = shoulder + Vector((span * 0.34, 0.012, 0.030))
    wrist = shoulder + Vector((span * 0.62, 0.000, 0.045))
    mesh = merge(blob(rng, shoulder, (0.026, 0.030, 0.022), cover, 16),
                 tube([shoulder, elbow, wrist, wrist + Vector((span * 0.10, -0.02, 0))], [0.022, 0.019, 0.014, 0.007],
                      5, (cover,)))
    # Primaries fan from the wrist: (angle backwards from the span axis, length, height step).
    for i, (angle, length) in enumerate(((4, 0.44), (19, 0.43), (35, 0.40), (52, 0.37), (68, 0.34))):
        d = Vector((cos(radians(angle)), -sin(radians(angle)), 0.05))
        base = wrist + Vector((0.008, -0.006, -0.002 * i))
        end = base + d * span * length * rng.uniform(0.94, 1.06)
        mesh.add(feather(base, base.lerp(end, 0.72), chord * 0.36, Z, flight))
        mesh.add(feather(base.lerp(end, 0.55), end, chord * 0.27, Z, tip))
    # Secondaries hang from the arm; coverts overlap them one step higher.
    for i in range(5):
        root = shoulder.lerp(wrist, 0.10 + 0.21 * i)
        mesh.add(feather(root, root + Vector((0.012 * i, -chord * rng.uniform(0.86, 1.04), -0.008)),
                         span * 0.20, Z, flight))
        mesh.add(feather(root + Z * 0.012, root + Vector((0.010 * i, -chord * rng.uniform(0.46, 0.58), 0.006)),
                         span * 0.23, Z, cover))
    return mesh


def closed_wing(rng: Random, shoulder: Vector, out: float, length: float, height: float, main: str, cover: str,
                tip: str) -> Mesh:
    """Right hand folded wing hugging the body: shoulder pad, coverts and three long overlapping flight feathers."""
    side = Vector((1, 0, 0.18)).normalized()
    pad = shoulder + Vector((out, -length * 0.20, -height * 0.10))
    mesh = merge(blob(rng, shoulder, (0.024, 0.030, 0.024), main, 16),
                 blob(rng, pad, (0.022, length * 0.34, height * 0.52), main, 30, 0.06, 18))
    for i, (dz, reach) in enumerate(((0.10, 0.80), (-0.18, 0.95), (-0.42, 0.72))):
        base = pad + Vector((0.010 - 0.004 * i, 0.0, height * dz))
        end = base + Vector((-out * (0.55 - 0.1 * i), -length * reach, -height * (0.42 - 0.08 * i)))
        mesh.add(feather(base, base.lerp(end, 0.75), height * 0.46, side, main, 0.010))
        mesh.add(feather(base.lerp(end, 0.55), end, height * 0.30, side, tip))
    # Short coverts: the accent band.
    for i, (y, z, reach) in enumerate(((0.20, 0.30, 0.52), (0.14, 0.10, 0.62), (0.06, -0.08, 0.46))):
        base = pad + Vector((0.022 - 0.003 * i, length * y, height * z))
        mesh.add(feather(base, base + Vector((-0.006, -length * reach, -height * rng.uniform(0.20, 0.30))),
                         height * 0.26, side, cover, 0.009))
    return mesh


def wings(rng: Random, shoulder: Vector, out: float, span: float, chord: float, length: float, height: float,
          closed_mats: tuple[str, str, str], open_mats: tuple[str, str, str]) -> list[Part]:
    """Both pairs, hinged at the shoulders; positive raises a wing."""
    folded = closed_wing(rng, shoulder, out, length, height, *closed_mats)
    spread = open_wing(rng, shoulder, span, chord, *open_mats)
    parts: list[Part] = []
    for side, suffix in ((1, "R"), (-1, "L")):
        joint, frame_ = flip(shoulder, side), axes(-Y * side)
        parts.append(Part(f"PART_WING_{suffix}", folded if side > 0 else mirror(folded), parent="body", pivot=joint,
                          basis=frame_, extras=hinge(0, 35)))
        parts.append(Part(f"PART_WING_OPEN_{suffix}", spread if side > 0 else mirror(spread), parent="body",
                          pivot=joint, basis=frame_, extras=hinge(-40, 70, shown="flight")))
    return parts


def gerald() -> list[Part]:
    """Lanky green parrot: huge head and hooked beak, floppy yellow crest, one lid lower than the other."""
    rng = Random("gerald")
    body_colour, wing, yellow = "mat_feather", "mat_feather_wing", "mat_feather_yellow"
    chest = Vector((0, -0.005, 0.168))
    body = blob(rng, chest, (0.080, 0.112, 0.082), body_colour, 48, 0.07, 38)
    # Ruffled bib and a few feathers that never lie down.
    for x, y, z, length in ((-0.035, 0.075, 0.185, 0.055), (0.0, 0.086, 0.180, 0.070), (0.037, 0.074, 0.188, 0.050),
                            (-0.018, 0.078, 0.150, 0.045), (0.022, 0.076, 0.146, 0.050)):
        body.add(feather(Vector((x, y - 0.012, z + 0.010)), Vector((x * 1.15, y - 0.004, z - length)), 0.040, Y, body_colour))
    body.add(feather(Vector((0.02, -0.06, 0.225)), Vector((0.045, -0.125, 0.268)), 0.024, Z, body_colour))
    neck = Vector((0, 0.040, 0.228))
    skull = Vector((0, 0.072, 0.288))
    head = merge(blob(rng, skull, (0.081, 0.078, 0.079), body_colour, 50, 0.05),
                 blob(rng, neck, (0.052, 0.050, 0.048), body_colour, 20))
    # Cheek tufts sweep back from under the eyes.
    for side in (1, -1):
        for dz, length in ((0.0, 0.062), (-0.024, 0.048)):
            start = skull + Vector((side * 0.060, 0.012, -0.030 + dz))
            head.add(feather(start, start + Vector((side * 0.030, -length, -0.016)), 0.028, Vector((side, 0, 0)), body_colour))
    parts = [Part("body", body, pivot=Vector((0, -0.01, 0.125))),
             Part("PART_HEAD", head, parent="body", pivot=neck, extras=ball((-30, 35), (-70, 70), (-30, 30)))]
    # Eyes: big, half sly; the left lid sits higher than the right one.
    for side, suffix, rest_deg, roll in ((1, "R", 110, 10), (-1, "L", 126, -16)):
        parts += eye("PART_HEAD", suffix, skull + Vector((side * 0.047, 0.051, 0.020)),
                     Vector((side * 0.52, 0.85, 0.02)), 0.033, "mat_eye", body_colour, rest_deg, side * roll,
                     Vector((side * 0.30, 0.95, -0.10)))
    # Hooked upper beak: one tube bending down, with a dark tip.
    path = [Vector((0, y, z)) for y, z in ((0.122, 0.272), (0.158, 0.281), (0.186, 0.270), (0.199, 0.246),
                                           (0.195, 0.222))]
    upper = tube(path, [0.036, 0.033, 0.025, 0.015, 0.003], 6, (yellow,))
    upper.m = [("mat_dark" if (upper.v[a] + upper.v[b] + upper.v[c]).z / 3 < 0.236 else m)
               for (a, b, c), m in zip(upper.t, upper.m)]
    lower = merge(tube([Vector((0, 0.122, 0.243)), Vector((0, 0.150, 0.232)), Vector((0, 0.173, 0.232))],
                       [0.023, 0.019, 0.004], 6, ("mat_dark",)))
    parts += [Part("PART_BEAK_UPPER", upper, parent="PART_HEAD", pivot=Vector((0, 0.128, 0.274)), basis=axes(X),
                   extras=hinge(0, 15)),
              Part("PART_BEAK_LOWER", lower, parent="PART_HEAD", pivot=Vector((0, 0.128, 0.242)), basis=axes(-X),
                   extras=hinge(0, 40))]
    # Crest: three uneven yellow feathers, the last one bent sideways.
    root = skull + Vector((0, 0.010, 0.066))
    crest = blob(rng, root, (0.018, 0.022, 0.016), body_colour, 14)
    for end, width in (((0.004, 0.004, 0.084), 0.030), ((-0.016, -0.050, 0.070), 0.034),
                       ((0.042, -0.078, 0.036), 0.028)):
        bend = root + Vector(end) * 0.6 + Vector((0, 0.016, 0))
        crest.add(feather(root, bend, width, Vector((0, 1, 0.3)), yellow))
        crest.add(feather(root.lerp(bend, 0.6), root + Vector(end), width * 0.75, Vector((0, 1, 0.3)), yellow))
    parts.append(Part("PART_CREST", crest, parent="PART_HEAD", pivot=root, basis=axes(-X), extras=hinge(-15, 40)))
    # Tail: long wing and body_colour feathers with yellow ends, unevenly worn.
    stern = Vector((0, -0.078, 0.122))
    tail = blob(rng, stern, (0.036, 0.036, 0.022), body_colour, 18)
    for x, end_y, end_z, mat in ((-0.050, -0.285, 0.052, body_colour), (0.046, -0.305, 0.058, body_colour),
                                 (-0.014, -0.350, 0.040, wing), (0.012, -0.322, 0.050, wing)):
        end = Vector((x * 1.3, end_y, end_z))
        start = stern + Vector((x * 0.4, -0.004, rng.uniform(-0.006, 0.008)))
        tail.add(feather(start, start.lerp(end, 0.80), 0.046, Z, mat))
        tail.add(feather(start.lerp(end, 0.66), end, 0.032, Z, yellow if mat == body_colour else wing))
    parts.append(Part("PART_TAIL", tail, parent="body", pivot=stern, basis=axes(-X), extras=hinge(-15, 40)))
    parts += wings(rng, Vector((0.062, 0.022, 0.208)), 0.026, 0.40, 0.17, 0.230, 0.125, (wing, yellow, wing),
                   (wing, yellow, wing))
    # Lanky legs: knobbly joint, turned feet with two toes forward and two back.
    for side, suffix, turn in ((1, "R", -8), (-1, "L", 14)):
        hip = Vector((side * 0.040, -0.008, 0.125))
        ankle = Vector((side * 0.058, -0.004, 0.022))
        knee = Vector((side * 0.047, 0.014, 0.068))
        leg = merge(blob(rng, hip, (0.030, 0.030, 0.038), body_colour, 18),
                    tube([hip, knee, ankle, Vector((ankle.x, 0.002, 0.008))], [0.015, 0.010, 0.010, 0.011], 5,
                         ("mat_dark",)), blob(rng, knee, (0.015, 0.015, 0.015), "mat_dark", 12))
        spin = Matrix.Rotation(radians(side * turn), 3, "Z")
        for angle, length in ((-24, 0.052), (22, 0.046), (158, 0.036), (206, 0.032)):
            d = spin @ Vector((sin(radians(angle)), cos(radians(angle)), 0))
            base = Vector((ankle.x, 0.002, 0.010))
            leg.add(tube([base, base + d * length * 0.6 - Z * 0.001, base + d * length - Z * 0.006],
                         [0.010, 0.0085, 0.004], 5, ("mat_dark",)))
        parts.append(Part(f"PART_LEG_{suffix}", floor(leg), parent="", pivot=hip, basis=axes(X),
                          extras=hinge(-35, 55)))
    parts += [empty("SOCKET_ATTACHMENT_01", "PART_HEAD", Vector((0, 0.166, 0.245))),
              empty("ANCHOR_SIT", "", Vector((0, 0, 0)))]
    return parts


def gull() -> list[Part]:
    """Plump white and grey gull: long yellow beak, frowning lids, eyes on the food."""
    rng = Random("gull")
    white, grey, beak = "mat_feather:white", "mat_feather_gray", "mat_beak"
    body = blob(rng, Vector((0, -0.018, 0.150)), (0.078, 0.140, 0.074), white, 52, 0.05, 12)
    # Grey saddle on the back and a ruffled white breast.
    body.add(blob(rng, Vector((0, -0.045, 0.184)), (0.064, 0.105, 0.042), grey, 34, 0.05, 12))
    for x, z, length in ((-0.030, 0.165, 0.046), (0.004, 0.158, 0.060), (0.033, 0.168, 0.040)):
        body.add(feather(Vector((x, 0.096, z + 0.012)), Vector((x * 1.1, 0.108, z - length)), 0.040, Y, white))
    neck = Vector((0, 0.082, 0.195))
    skull = Vector((0, 0.112, 0.262))
    head = merge(blob(rng, skull, (0.061, 0.066, 0.059), white, 42, 0.04),
                 tube([neck - Z * 0.012, neck + Vector((0, 0.014, 0.030)), skull - Z * 0.010],
                      [0.048, 0.041, 0.040], 7, (white,)))
    # One stray feather on the head.
    head.add(feather(skull + Vector((0.006, -0.020, 0.050)), skull + Vector((0.016, -0.070, 0.088)), 0.018,
                     Vector((0, 1, 1)), white))
    parts = [Part("body", body, pivot=Vector((0, -0.01, 0.120))),
             Part("PART_HEAD", head, parent="body", pivot=neck, extras=ball((-35, 30), (-80, 80), (-25, 25)))]
    for side, suffix in ((1, "R"), (-1, "L")):
        parts += eye("PART_HEAD", suffix, skull + Vector((side * 0.040, 0.034, 0.014)),
                     Vector((side * 0.68, 0.73, 0.02)), 0.0235, white, grey, 112, side * 24,
                     Vector((side * 0.40, 0.88, -0.26)))
    upper = merge(tube([Vector((0, y, z)) for y, z in ((0.150, 0.256), (0.197, 0.253), (0.232, 0.247),
                                                       (0.250, 0.234))],
                       [0.027, 0.019, 0.014, 0.004], 6, (beak,)))
    lower = tube([Vector((0, 0.150, 0.233)), Vector((0, 0.196, 0.228)), Vector((0, 0.228, 0.231))],
                 [0.019, 0.012, 0.0035], 6, (beak,))
    parts += [Part("PART_BEAK_UPPER", upper, parent="PART_HEAD", pivot=Vector((0, 0.154, 0.255)), basis=axes(X),
                   extras=hinge(0, 15)),
              Part("PART_BEAK_LOWER", lower, parent="PART_HEAD", pivot=Vector((0, 0.154, 0.235)), basis=axes(-X),
                   extras=hinge(0, 40))]
    stern = Vector((0, -0.135, 0.136))
    tail = blob(rng, stern, (0.036, 0.034, 0.020), white, 18)
    for x, end_y, mat in ((-0.042, -0.262, white), (0.040, -0.270, white), (0.0, -0.298, white)):
        end = Vector((x * 1.35, end_y, 0.126 + rng.uniform(-0.008, 0.008)))
        tail.add(feather(stern + Vector((x * 0.4, -0.004, 0)), end, 0.048, Z, mat))
    parts.append(Part("PART_TAIL", tail, parent="body", pivot=stern, basis=axes(-X), extras=hinge(-15, 40)))
    parts += wings(rng, Vector((0.058, 0.040, 0.182)), 0.024, 0.46, 0.15, 0.250, 0.098, (grey, grey, "mat_dark"),
                   (grey, white, "mat_dark"))
    for side, suffix in ((1, "R"), (-1, "L")):
        hip = Vector((side * 0.034, -0.012, 0.108))
        ankle = Vector((side * 0.046, 0.002, 0.012))
        leg = merge(blob(rng, hip, (0.024, 0.026, 0.030), white, 16),
                    tube([hip, Vector((side * 0.042, -0.018, 0.058)), ankle], [0.010, 0.008, 0.009], 5, (beak,)))
        # Webbed foot: one flat wedge with three points.
        leg.add(solid([ankle + Vector((dx, dy, dz)) for dx, dy, dz in (
            (0, -0.016, -0.012), (-0.034, 0.042, -0.012), (0.0, 0.056, -0.012), (0.034, 0.042, -0.012),
            (-0.008, -0.008, 0.008), (0.008, -0.008, 0.008), (0.0, 0.030, -0.002))], beak))
        parts.append(Part(f"PART_LEG_{suffix}", floor(leg), parent="", pivot=hip, basis=axes(X), extras=hinge(-35, 55)))
    parts += [empty("SOCKET_ATTACHMENT_01", "PART_HEAD", Vector((0, 0.205, 0.242))),
              empty("ANCHOR_SIT", "", Vector((0, 0, 0)))]
    return parts


# ---------------------------------------------------------------- crab

def claw(rng: Random, side: int, scale: float) -> list[Part]:
    """Arm, palm with its fixed finger and the moving finger of one claw."""
    red, light = "mat_shell:crab", "mat_shell_light"
    shoulder = Vector((side * 0.072, 0.048, 0.070))
    wrist = Vector((side * (0.104 + 0.012 * scale), 0.092, 0.068))
    ahead = Vector((-side * 0.42, 0.91, 0.04)).normalized()
    across = ahead.cross(Z).normalized()

    def local(a: float, b: float, c: float) -> Vector:
        """Point in claw space: along the claw, across it, up; scaled from the wrist."""
        return wrist + (ahead * a + across * b + Z * c) * scale

    arm = merge(blob(rng, shoulder, (0.022, 0.022, 0.019), red, 16),
                tube([shoulder, shoulder.lerp(wrist, 0.5) + Vector((side * 0.012, -0.004, 0.012)), wrist + ahead * 0.008],
                     [0.014, 0.018, 0.013], 6, (red,)))
    palm = merge(blob(rng, wrist, (0.016 * scale, 0.016 * scale, 0.015 * scale), red, 14),
                 solid([local(*p) for p in (
                     (-0.004, -0.010, 0.004), (-0.004, 0.010, 0.004), (0.014, -0.022, 0.020), (0.014, 0.022, 0.020),
                     (0.012, -0.020, -0.020), (0.012, 0.020, -0.020), (0.042, -0.024, 0.006), (0.042, 0.024, 0.006),
                     (0.044, -0.014, -0.022), (0.044, 0.014, -0.022), (0.032, 0.0, 0.029), (0.050, 0.0, 0.004))], red),
                 # Fixed lower finger, pale.
                 tube([local(0.040, 0, -0.012), local(0.068, 0, -0.019), local(0.090, 0, -0.008)],
                      [0.012 * scale, 0.009 * scale, 0.002], 5, (light,)))
    # Three knuckle bumps on the palm.
    for i in range(3):
        palm.add(blob(rng, local(0.016 + 0.012 * i, 0.010 - 0.009 * i, 0.022), (0.006, 0.006, 0.006), light, 8, 0.1))
    pin = local(0.036, 0, 0.008)
    finger = merge(blob(rng, pin, (0.012 * scale, 0.012 * scale, 0.012 * scale), red, 12),
                   tube([pin, local(0.064, 0, 0.019), local(0.092, 0, -0.002)],
                        [0.012 * scale, 0.009 * scale, 0.002], 5, (red,)))
    name = "R" if side > 0 else "L"
    return [Part(f"PART_ARM_{name}", arm, parent="body", pivot=shoulder, basis=axes(ahead.cross(Z)),
                 extras=hinge(-15, 55, yaw_deg=[-30, 30])),
            Part(f"PART_CLAW_{name}", palm, parent=f"PART_ARM_{name}", pivot=wrist, basis=axes(ahead.cross(Z)),
                 extras=hinge(-30, 45, yaw_deg=[-20, 20])),
            Part(f"PART_PINCER_{name}", finger, parent=f"PART_CLAW_{name}", pivot=pin, basis=axes(ahead.cross(Z)),
                 extras=hinge(0, 45))]


def crab() -> list[Part]:
    """Wide orange red crab: eyes on stalks, one claw bigger, a few barnacle bumps and spikes on the shell."""
    rng = Random("crab")
    red, light = "mat_shell:crab", "mat_shell_light"
    outline = ((0.000, 0.070), (0.055, 0.068), (0.108, 0.030), (0.100, -0.026), (0.060, -0.066), (0.0, -0.074))
    ring_ = [(x * s, y) for x, y in outline for s in (1, -1)]
    body = solid([Vector((x * k, y * k, z + rng.uniform(-0.004, 0.004))) for k, z in ((0.82, 0.045), (1.0, 0.068),
                  (0.90, 0.090), (0.55, 0.108)) for x, y in ring_], red)
    body.add(solid([Vector((x * k, y * k, z)) for k, z in ((0.55, 0.036), (0.86, 0.050)) for x, y in ring_], light))
    # Side spikes, barnacle bumps and a short mouth: the wear of a life on the rocks.
    for side in (1, -1):
        for y, out in ((0.028, 0.118), (-0.004, 0.114), (-0.032, 0.106)):
            body.add(tube([Vector((side * 0.088, y, 0.073)), Vector((side * out, y + 0.010, 0.078))], [0.011, 0.002],
                          5, (red,)))
    for x, y, size in ((-0.040, -0.030, 0.015), (-0.016, -0.046, 0.010), (0.050, -0.006, 0.009), (0.030, 0.012, 0.006)):
        body.add(blob(rng, Vector((x, y, 0.108)), (size, size, size * 0.8), light, 10, 0.15))
    body.add(solid([Vector((x, y, z)) for x, y, z in ((-0.030, 0.060, 0.062), (0.030, 0.060, 0.062),
                    (0.0, 0.060, 0.050), (-0.024, 0.078, 0.064), (0.024, 0.078, 0.064), (0.0, 0.074, 0.056))], "mat_dark"))
    parts = [Part("body", body, pivot=Vector((0, 0, 0.070)))]
    for side, suffix, rest_deg in ((1, "R", 108), (-1, "L", 124)):
        root = Vector((side * 0.030, 0.052, 0.096))
        top = Vector((side * 0.043, 0.066, 0.146))
        stalk = merge(blob(rng, root, (0.016, 0.016, 0.016), red, 12),
                      tube([root, top], [0.011, 0.009], 6, (red,)))
        parts.append(Part(f"PART_STALK_{suffix}", stalk, parent="body", pivot=root, extras=ball((-35, 30), (0, 0), (-30, 30))))
        parts += eye(f"PART_STALK_{suffix}", suffix, top + Vector((0, 0.003, 0.012)), Vector((side * 0.22, 0.97, 0.06)),
                     0.022, "mat_eye", red, rest_deg, side * 16)
    parts += claw(rng, 1, 1.50) + claw(rng, -1, 1.12)
    # Six walking legs, one node each: hip, knee up, tip on the sand.
    for side, suffix in ((1, "R"), (-1, "L")):
        for i, (y, knee_y, tip_y) in enumerate(((0.016, 0.036, 0.062), (-0.018, -0.026, -0.022),
                                                 (-0.048, -0.078, -0.110)), 1):
            hip = Vector((side * 0.064, y * 0.85, 0.064))
            knee = Vector((side * 0.150, knee_y, 0.092))
            foot = Vector((side * (0.196 - 0.008 * abs(i - 2)), tip_y, 0.0))
            leg = merge(blob(rng, hip, (0.015, 0.015, 0.013), red, 12),
                        tube([hip, knee], [0.011, 0.012], 5, (red,)),
                        blob(rng, knee, (0.014, 0.014, 0.014), red, 10),
                        tube([knee, knee.lerp(foot, 0.55) + Vector((side * 0.010, 0, 0.004)), foot],
                             [0.012, 0.009, 0.0035], 5, (red, light)))
            out = Vector((knee.x - hip.x, knee.y - hip.y, 0)).normalized()
            parts.append(Part(f"PART_LEG_{suffix}_{i:02d}", floor(leg), parent="body", pivot=hip,
                              basis=axes(out.cross(Z)), extras=hinge(-15, 35, yaw_deg=[-25, 25])))
    big = next(p for p in parts if p.name == "PART_CLAW_R")
    tip = big.pivot + Vector((-0.42, 0.91, 0.0)).normalized() * 0.085
    parts.append(empty("SOCKET_ATTACHMENT_01", "PART_CLAW_R", Vector((tip.x, tip.y, big.pivot.z))))
    return parts


# ---------------------------------------------------------------- assembly, poses and export

def grounded(build: Callable[[], list[Part]]) -> list[Part]:
    """Move the whole animal so the middle of its ground contact is the origin."""
    parts = build()
    contact = [p for p in world(parts).v if p.z <= 0.002]
    shift = Vector([(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)] + [0.0])
    for n in parts:
        n.pivot = n.pivot - shift
        if n.mesh:
            n.mesh = n.mesh.moved(lambda p: p - shift)
        else:
            n.loc = n.loc - shift
    # ANCHOR_SIT is by definition under the feet, at the origin.
    for n in parts:
        if n.name == "ANCHOR_SIT":
            n.loc, n.pivot = Vector(), Vector()
    return parts


# Pose name -> node name prefix -> local (x, y, z) degrees; the longest matching prefix wins.
BIRD_POSE: dict[str, tuple[float, float, float]] = {
    "PART_WING_OPEN": (32, 0, 0), "PART_BEAK_LOWER": (32, 0, 0), "PART_BEAK_UPPER": (12, 0, 0),
    "PART_HEAD": (-8, 14, 22), "PART_TAIL": (22, 0, 0), "PART_LID": (-1, 0, 0)}
POSES: dict[str, dict[str, tuple[float, float, float]]] = {
    "pose": {**BIRD_POSE, "PART_CREST": (38, 0, 0), "PART_CLAW": (34, 0, 0),
             "PART_PINCER": (42, 0, 0), "PART_ARM_R": (50, 0, -28),
             "PART_ARM_L": (50, 0, 28), "PART_STALK_R": (0, 16, 0), "PART_STALK_L": (0, -16, 0)},
    "half": {"PART_LID": (-1, 0, 0)}, "shut": {"PART_LID": (-2, 0, 0)}}


def assemble(name: str, nodes: list[Part], offset: Vector = Vector()) -> list[bpy.types.Object]:
    """Create the ASSET_<name> hierarchy (root first); "<name>@<pose>" also turns the joints."""
    base, _, pose = name.partition("@")
    collection = bpy.data.collections.new(f"ASSET_{name}")
    bpy.context.scene.collection.children.link(collection)
    root = new_object(base, None, None, collection)
    root.location = offset
    made: dict[str, tuple[bpy.types.Object, Vector, Matrix]] = {"": (root, Vector(), Matrix.Identity(3))}
    for n in nodes:
        parent, pivot, basis = made[n.parent]
        data = mesh_data(f"{base}_{n.name}", n.mesh.moved(lambda p: n.basis.transposed() @ (p - n.pivot))) \
            if n.mesh else None
        obj = new_object(n.name, data, parent, collection)
        obj.location = basis.transposed() @ (n.pivot - pivot)
        local = basis.transposed() @ n.basis
        match = max((k for k in POSES.get(pose, {}) if n.name.startswith(k)), key=len, default=None)
        if match:
            angles = POSES[pose][match]
            # Lids store their own angles: -1 means "half", -2 means "shut".
            if n.name.startswith("PART_LID"):
                angles = (n.extras["half_deg" if angles[0] == -1 else "closed_deg"], 0, 0)
            # Head, stalk and eye angles are given about the asset axes (identity frame).
            for axis, value in zip("XYZ", angles):
                local = local @ Matrix.Rotation(radians(value), 3, axis)
        obj.rotation_euler = local.to_euler()
        if not n.mesh:
            obj.empty_display_type, obj.empty_display_size = "PLAIN_AXES", 0.03
        for key, value in n.extras.items():
            obj[key] = value
        made[n.name] = (obj, n.pivot, n.basis)
    return [o for o, _, _ in made.values()]


ANIMALS: dict[str, Callable[[], list[Part]]] = {"gerald": gerald, "gull": gull, "crab": crab}
# Brief's measures (X, Y, Z), None = not given; then materials allowed and required empties.
SPEC: dict[str, tuple[tuple[float | None, float, float], int, set[str]]] = {
    "gerald": ((None, 0.55, 0.40), 5, {"SOCKET_ATTACHMENT_01", "ANCHOR_SIT"}),
    "gull": ((None, 0.55, 0.35), 4, {"SOCKET_ATTACHMENT_01", "ANCHOR_SIT"}),
    "crab": ((0.40, 0.30, 0.18), 4, {"SOCKET_ATTACHMENT_01"})}
FOLDED: tuple[str, ...] = ("PART_WING_OPEN_R", "PART_WING_OPEN_L")
SPREAD: tuple[str, ...] = ("PART_WING_R", "PART_WING_L")
# The imported preview function looks these up in the landscape module.
land.assemble = assemble
land.ASSETS.update({f"{name}{tag}": (lambda n=name: grounded(ANIMALS[n]))
                    for name in ANIMALS for tag in ("", "@pose", "@half", "@shut")})


def export(name: str, nodes: list[Part]) -> None:
    """Save <name>.blend and <name>.glb from an empty scene."""
    land.empty_scene()
    objects = assemble(name, nodes)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blend" / f"{name}.blend"), compress=True)
    for obj in bpy.context.scene.objects:
        obj.select_set(obj in objects)
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "glb" / f"{name}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_extras=True, export_apply=True,
                              export_animations=False, export_cameras=False, export_lights=False)


# ---------------------------------------------------------------- checks

def inside(mesh: Mesh, point: Vector) -> bool:
    """Whether the point is inside at least one closed shell of the mesh (odd crossings per shell)."""
    group = list(range(len(mesh.v)))

    def find(i: int) -> int:
        """Union-find root."""
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    for a, b, c in mesh.t:
        group[find(a)] = find(b)
        group[find(c)] = find(b)
    shells: dict[int, list[list[int]]] = {}
    for t in mesh.t:
        shells.setdefault(find(t[0]), []).append(t)
    direction = Vector((0.5774, 0.5391, 0.6138)).normalized()
    for tris in shells.values():
        hits = 0
        for a, b, c in tris:
            # Moller-Trumbore ray against triangle.
            e1, e2, s = mesh.v[b] - mesh.v[a], mesh.v[c] - mesh.v[a], point - mesh.v[a]
            h = direction.cross(e2)
            det = e1.dot(h)
            if abs(det) < 1e-12:
                continue
            u, q = s.dot(h) / det, s.cross(e1)
            v, t = direction.dot(q) / det, e2.dot(q) / det
            hits += u >= 0 and v >= 0 and u + v <= 1 and t > 0
        if hits % 2:
            return True
    return False


def glb_tree(path: Path) -> tuple[dict[str, str], dict[str, dict], list[str], bool]:
    """Child -> parent names, node extras, material names and "no textures, UVs, cameras or animations"."""
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    names = [n["name"] for n in doc["nodes"]]
    parents = {names[c]: n["name"] for n in doc["nodes"] for c in n.get("children", [])}
    clean = not any(k in doc for k in ("images", "textures", "cameras", "animations")) and not any(
        a.startswith(("TEXCOORD", "COLOR")) for m in doc["meshes"] for p in m["primitives"] for a in p["attributes"])
    return parents, {n["name"]: n.get("extras", {}) for n in doc["nodes"]}, [m["name"] for m in doc["materials"]], clean


def check(name: str, nodes: list[Part]) -> tuple[str, list[tuple[str, str, bool]]]:
    """NOTES table row and every measured item of one animal."""
    want, most, required = SPEC[name]
    by_name = {n.name: n for n in nodes}
    mesh = world(nodes, FOLDED)
    size = [max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v) for i in range(3)]
    contact = [p for p in mesh.v if p.z <= 0.002]
    mid = [(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)]
    parents, extras, mats, clean = glb_tree(ROOT / "glb" / f"{name}.glb")
    used = sorted({m.split(":")[0] for n in nodes if n.mesh for m in n.mesh.m})
    moving = [n for n in nodes if n.mesh and n.name != "body"]
    # Joints: the pivot stays put under any rotation, so it must lie inside the part and inside what carries it.
    joints = [n for n in moving if not n.name.startswith(("PART_EYE", "PART_LID"))]
    loose = [n.name for n in joints
             if not (inside(n.mesh, n.pivot) and inside(by_name[n.parent or "body"].mesh, n.pivot))]
    # Lids: every vertex keeps the same two distances to the hinge point, so turning them never exposes a gap.
    lids = [[(p - n.pivot).length for p in n.mesh.v] for n in nodes if n.name.startswith("PART_LID")]
    concentric = all(min(r - min(rs), max(rs) - r) < 2e-4 for rs in lids for r in rs)
    sunk = [n.name for n in nodes if n.name.startswith("PART_EYE")
            and not by_name[n.parent].mesh.tree().overlap(n.mesh.tree())]
    tree_ok = all(parents[n.name] == (n.parent or name) for n in nodes)
    bad = [x for x in [name, *by_name, *mats] if x.lower().endswith(
        tuple(s + e for s in "-_$" for e in FORBIDDEN) + ("loop", "cycle")) or ".0" in x]
    checks = [
        ("size within 15% of the brief", " x ".join(f"{s:.3f}" for s in size),
         all(w is None or w * 0.85 <= s <= w * 1.15 for s, w in zip(size, want))),
        ("origin at the middle of the ground contact", f"min z {min(p.z for p in mesh.v):.4f}, centre "
         f"({mid[0]:+.4f}, {mid[1]:+.4f}), {len(contact)} contact vertices",
         abs(min(p.z for p in mesh.v)) < 1e-5 and max(map(abs, mid)) <= 0.005),
        ("every mesh closed, outward, no degenerate triangle", f"{sum(bool(n.mesh) for n in nodes)} meshes",
         all(closed_and_outward(n.mesh) for n in nodes if n.mesh)),
        ("joints inside part and parent", f"{len(joints) - len(loose)}/{len(joints)} " + " ".join(loose), not loose),
        ("eyes seated in their carrier", "both" if not sunk else " ".join(sunk), not sunk),
        ("lids concentric with the eye", ", ".join(f"{min(r):.4f}/{max(r):.4f}" for r in lids), concentric),
        ("GLB hierarchy and joint extras", f"{len(parents)} child nodes",
         tree_ok and all(extras[n.name].get("motion") for n in moving)),
        ("anchors and sockets", ", ".join(n.name for n in nodes if not n.mesh),
         {n.name for n in nodes if not n.mesh} == required),
        ("materials, names and clean GLB", f"{len(used)}: {', '.join(used)}",
         len(used) <= most and sorted(mats) == used and clean and not bad)]
    row = (f"| {name} | {sum(len(n.mesh.t) for n in nodes if n.mesh and n.name not in FOLDED)} "
           f"(+{sum(len(by_name[w].mesh.t) for w in FOLDED if w in by_name)} open wings) | "
           f"{' x '.join(f'{s:.3f}' for s in size)} | {len(moving)} | {', '.join(used)} |")
    return row, [(f"{name}: {a}", b, c) for a, b, c in checks]


def export_one(name: str) -> tuple[str, list[tuple[str, str, bool]]]:
    """Write <name>.blend/.glb and return its NOTES row and checks."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    nodes = grounded(ANIMALS[name])
    export(name, nodes)
    return check(name, nodes)


NOTES: str = """# Animals batch: notes

Blender {version}, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
Brief: docs/art/briefs/BRIEF_LOTE_ANIMAIS.md and MODELING_CONVENTIONS.md section 9. No skeleton, no baked animation.

| Asset | Triangles (folded) | X x Y x Z (m, folded) | Moving nodes | Materials |
|---|---|---|---|---|
{rows}

## Checks (computed by the script)

| Item | Numbers | Result |
|---|---|---|
{checks}

## Joints (node extras)
- `motion: hinge`, `axis: x`: rotate about the node's own local X, on top of its rest rotation. Positive means:
  beak opens, lid closes, wing / crest / tail / arm / claw / leg raises, pincer opens; bird legs swing forward.
- `motion: ball`: head, eyes and crab stalks; ranges as `pitch_deg`, `yaw_deg`, `roll_deg`.
- Lids also carry `half_deg` and `closed_deg`; each lid has its own, because the rest pose differs per eye.
- `PART_WING_OPEN_*` carry `shown: flight`: the engine shows one pair of wings at a time (both are in the GLB).

## Choices
- Bird legs hang from the root, not from `body`, so a lean of the body keeps the feet planted.
- `SOCKET_ATTACHMENT_01` of the birds is a child of `PART_HEAD`, between the two halves of the beak.
- Crab: arm -> claw -> pincer on each side; six legs, one node each. The right claw is the big one.
- Gerald uses 5 materials (green, dark green, yellow, white, dark): the brief's colours plus eye white and pupil do not fit in 4.
- Previews: lineups (colour and gray), the pose sheet, a profile close-up, a size sheet beside a 1.7 m figure
  and an eyelid sheet (shut, half, rest).
"""


def main() -> None:
    """Generate blend, GLB, previews, checks and NOTES.md."""
    rows, checks = [], []
    for name in ANIMALS:
        row, extra = export_one(name)
        rows.append(row)
        checks += extra
    out, names = ROOT / "previews", list(ANIMALS)
    land.preview(out / "lineup_color.png", [names], 0.12, azimuth=38, elevation=30, hide=FOLDED)
    land.preview(out / "poses_color.png", [["gerald@pose", "gull@pose"], ["crab@pose"]], -0.05, row_gap=0.05,
                 azimuth=24, elevation=30, hide=SPREAD)
    land.preview(out / "scale_color.png", [names], 0.3, 0, azimuth=40, elevation=38, hide=FOLDED)
    land.preview(out / "eyes_color.png", [[f"{n}{t}" for n in names] for t in ("@shut", "@half", "")], 0.14,
                 row_gap=0.25, azimuth=14, elevation=28, hide=FOLDED)
    land.preview(out / "profile_color.png", [names], 0.16, azimuth=92, elevation=14, hide=FOLDED)
    for extra_gray in ("poses", "scale", "eyes", "profile"):
        (out / f"{extra_gray}_gray.png").unlink(missing_ok=True)
    table = "\n".join(f"| {a} | {b} | {'OK' if c else 'FAIL'} |" for a, b, c in checks)
    (ROOT / "NOTES.md").write_text(NOTES.format(version=bpy.app.version_string, rows="\n".join(rows), checks=table))
    print("\n".join(rows + [f"{'OK  ' if c else 'FAIL'} {a}: {b}" for a, b, c in checks]))


if __name__ == "__main__":
    main()
