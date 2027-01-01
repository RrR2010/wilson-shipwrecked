"""Generate Wilson, the skinned low poly protagonist of Wilson Shipwrecked.

Brief: docs/art/briefs/BRIEF_WILSON.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_wilson.py
or, with the official ``bpy`` module installed,  python generate_wilson.py

How it works and how it was kept compact (step by step):
1. every piece is a ``Mesh``: vertices, triangles, material per triangle and bone weights per vertex, so the
   skin is authored together with the geometry (no automatic weights, at most 4 influences);
2. limbs and torso are rings bridged into one closed body: the arm leaves a 2x2 hole in the torso and the pelvis
   loop splits into two leg loops through one shared crotch vertex;
3. clothes are the SAME ring functions with a larger radius and the same weights, closed into thin solids, so
   they follow the body when it bends;
4. small forms (nose, ears, brows, hair curls, pockets, toes) are convex ``hull`` shells;
5. mouth shape keys are one function of (side position, upper or lower lip, strength) stored per vertex, and the
   rest of the face (lids, gaze, brows, cheeks, nose, effects) is one function of (part label, position), see
   ``face_shapes.py``: every expression is then a plain set of shape key values;
6. poses and expressions of the previews are set through the bones only, the same way the engine would;
7. the checklist is measured from the objects and the re-imported GLB, and written into NOTES.md.
"""
from __future__ import annotations

import json
import struct
import sys
from collections import Counter
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Sequence

# bpy must come first: with the pip module, bmesh and mathutils only exist after it is imported.
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# The sibling module must be importable however the script is run.
sys.path.insert(0, str(Path(__file__).resolve().parent))
import face_shapes

# Output folders live next to this script, so the run does not depend on the current directory.
ROOT: Path = Path(__file__).resolve().parent
V = Vector
# A vertex weight map (bone name -> weight) and a mouth tag (lateral u, lip side, strength).
W = dict[str, float]
Tag = tuple[float, float, float]
# Material name -> (sRGB hex, roughness). Nine slots, the maximum of the brief.
MATERIALS: dict[str, tuple[str, float]] = {
    "mat_skin": ("C07448", 0.80), "mat_hair": ("1E1B1C", 0.85), "mat_cloth_red": ("A9301F", 0.85),
    "mat_cloth_cream": ("EBCB94", 0.90), "mat_cloth_khaki": ("A9834A", 0.90), "mat_eye_white": ("F4EFE6", 0.40),
    "mat_dark": ("4A2413", 0.60), "mat_mouth": ("6E2420", 0.70), "mat_tooth": ("F3EAD8", 0.45)}
SKIN, HAIR, RED, CREAM, KHAKI, WHITE, DARK, MOUTH, TOOTH = MATERIALS


# Proportions for reading small on screen. The head grows about the chin and everything below it shrinks by K, so
# the skull top stays at 1.70 m. Factors are absolute (1.4 = 40 % thicker than the concept), hence the "/ K".
HEAD_SCALE, CHIN, SKULL = 1.15, V((0, .006, 1.268)), 1.70
K = (SKULL - (SKULL - CHIN.z) * HEAD_SCALE) / CHIN.z
LIMB, EXTREMITY = 1.4 / K, 1.15 / K


def fit(p: Vector, head: bool = False) -> Vector:
    """Authoring space -> final space, for a body or a head point."""
    return CHIN * K + (p - CHIN) * HEAD_SCALE if head else p * K


def big_hand(p: Vector) -> Vector:
    """Enlarge a point of either hand about its wrist."""
    wrist = V((.68 if p.x > 0 else -.68, 0, ARM_Z))
    return wrist + (p - wrist) * EXTREMITY


def big_foot(p: Vector) -> Vector:
    """Enlarge a point of either foot about the ground under its ankle."""
    under = V((.085 if p.x > 0 else -.085, 0, 0))
    return under + (p - under) * EXTREMITY


def arm_fat(x: float) -> float:
    """Arm thickness factor, easing into the shoulder."""
    return float(np.interp(x, (.135, .165, .21), (1.0, 1.15, LIMB)))


def leg_fat(z: float) -> float:
    """Leg thickness factor, easing into the hips."""
    return float(np.interp(z, (.53, .60, .66), (LIMB, 1.3, 1.1)))


class Mesh:
    """Triangle soup with one material per triangle, one weight map and one optional mouth tag per vertex."""

    def __init__(self) -> None:
        """Start empty."""
        self.v: list[Vector] = []
        self.w: list[W] = []
        self.f: list[Tag | None] = []
        self.h: list[bool] = []
        self.l: list[str] = []
        self.t: list[tuple[int, int, int]] = []
        self.m: list[str] = []

    def vert(self, p: Vector | Sequence[float], w: W, tag: Tag | None = None) -> int:
        """Add one weighted vertex and return its index."""
        self.v.append(V(p))
        self.w.append(dict(w))
        self.f.append(tag)
        self.h.append(False)
        self.l.append("")
        return len(self.v) - 1

    def ring(self, points: Sequence[Vector], w: W | Sequence[W], tags: Sequence[Tag | None] | None = None) -> list[int]:
        """Add a loop of vertices, with one shared weight map or one per point."""
        maps = [w] * len(points) if isinstance(w, dict) else w
        return [self.vert(p, q, tags[i] if tags else None) for i, (p, q) in enumerate(zip(points, maps))]

    def face(self, ids: Sequence[int], mat: str) -> None:
        """Fan triangulate a polygon given by vertex indices."""
        for i in range(1, len(ids) - 1):
            self.t.append((ids[0], ids[i], ids[i + 1]))
            self.m.append(mat)

    def band(self, a: Sequence[int], b: Sequence[int], mat: str, skip: set[int] = frozenset()) -> None:
        """Bridge two equal loops with quads, leaving out the segments listed in ``skip``."""
        for i in range(len(a)):
            j = (i + 1) % len(a)
            if i not in skip:
                self.face([a[i], a[j], b[j], b[i]], mat)

    def add(self, other: "Mesh") -> "Mesh":
        """Append another mesh as a separate shell."""
        base = len(self.v)
        self.v += other.v
        self.w += other.w
        self.f += other.f
        self.h += other.h
        self.l += other.l
        self.t += [(a + base, b + base, c + base) for a, b, c in other.t]
        self.m += other.m
        return self


def hull(points: Sequence[Sequence[float]], mat: str, w: W, tag: Tag | None = None) -> Mesh:
    """Closed flat faceted convex hull of the points."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=list(bm.verts))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    mesh = Mesh()
    mesh.ring([v.co.copy() for v in bm.verts], w, [tag] * len(bm.verts))
    for f in bm.faces:
        mesh.face([v.index for v in f.verts], mat)
    bm.free()
    return mesh


def shell(outer: Mesh, inner: Mesh) -> Mesh:
    """Close two same-topology sheets into one thin solid by stitching their open edges."""
    n = len(outer.v)
    # Open edges belong to one triangle only, counted without direction (mirrored limbs wind the other way).
    edges = Counter(frozenset(e) for a, b, c in outer.t for e in ((a, b), (b, c), (c, a)))
    rim = [(a, b, outer.m[k]) for k, tri in enumerate(outer.t) for a, b in zip(tri, tri[1:] + tri[:1])
           if edges[frozenset((a, b))] == 1]
    out = Mesh().add(outer).add(inner)
    for a, b, mat in rim:
        out.face([b, a, a + n, b + n], mat)
    return out


def headed(mesh: Mesh) -> Mesh:
    """Mark every vertex as part of the head, so it is fitted with the head scale."""
    mesh.h = [True] * len(mesh.v)
    return mesh


def labelled(mesh: Mesh, label: str) -> Mesh:
    """Name the face part all vertices of the mesh belong to, for the face shape keys."""
    mesh.l = [label] * len(mesh.v)
    return mesh


def mix(t: float, table: Sequence[tuple[float, ...]]) -> list[float]:
    """Linear interpolation of every column of a table sorted by its first column."""
    xs = [row[0] for row in table]
    return [float(np.interp(t, xs, [row[c] for row in table])) for c in range(1, len(table[0]))]


def blend(t: float, stops: Sequence[tuple[float, str]]) -> W:
    """Weights along a chain: ``stops`` are (position, bone) and neighbours cross fade."""
    if t <= stops[0][0]:
        return {stops[0][1]: 1.0}
    for (a, p), (b, q) in zip(stops, stops[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return {p: 1.0} if p == q or k < 1e-6 else {q: 1.0} if k > 1 - 1e-6 else {p: 1 - k, q: k}
    return {stops[-1][1]: 1.0}


# ---------------------------------------------------------------- body profiles (front is -Y, left is +X)

# Torso: z -> half width, front depth, back depth, centre y.
TORSO = ((0.66, .080, .052, .058, 0), (0.70, .098, .064, .072, 0), (0.775, .104, .066, .072, 0),
         (0.845, .080, .054, .052, 0), (0.915, .084, .058, .054, 0), (1.008, .100, .068, .062, 0),
         (1.10, .120, .072, .066, 0), (1.145, .128, .070, .068, 0), (1.19, .124, .062, .064, 0),
         (1.228, .082, .050, .056, .004), (1.245, .046, .040, .044, .006))
SPINE = ((0.80, "Hips"), (0.89, "Spine"), (0.93, "Spine"), (1.01, "Spine1"), (1.05, "Spine1"), (1.11, "Spine2"))
# Torso loop levels: they are also the stripe edges of the shirt.
LEVELS = (0.70, 0.775, 0.845, 0.915, 0.962, 1.008, 1.054, 1.10, 1.145, 1.19, 1.228, 1.245)
SIDES = 12
# Arm (+X in T pose): x -> radius.  Leg (down): z -> centre x, radius.
ARM = ((0.135, .046), (0.165, .040), (0.21, .030), (0.255, .027), (0.30, .025), (0.385, .023), (0.41, .027),
       (0.435, .024), (0.54, .028), (0.63, .020), (0.68, .019))
LEG = ((0.05, .085, .024), (0.085, .085, .022), (0.14, .085, .019), (0.28, .085, .032), (0.385, .085, .027),
       (0.41, .085, .033), (0.435, .085, .028), (0.53, .083, .034), (0.60, .080, .040), (0.66, .068, .050))
ARM_Z = 1.145
# Loop position of each of the 8 vertices around a leg (degrees, 0 = front, 90 = outer side).
LEG_ANGLES = (-45, 0, 45, 90, 135, 180, 225, 270)


def side_name(s: int) -> str:
    """Mixamo side prefix for +1 (left) or -1 (right)."""
    return "Left" if s > 0 else "Right"


def torso_points(z: float, pad: float) -> list[Vector]:
    """Loop around the torso: vertex 0 is front centre, 3 the left side, 6 the back."""
    a, f, b, cy = mix(z, TORSO)
    out = []
    for i in range(SIDES):
        t = 2 * pi * i / SIDES
        s, c = sin(t), cos(t)
        out.append(V(((a + pad) * np.sign(s) * abs(s) ** 0.85 if abs(s) > 1e-9 else 0.0,
                      cy - (f + pad if c > 0 else b + pad) * np.sign(c) * abs(c) ** 0.85 if abs(c) > 1e-9 else cy, z)))
    return out


def torso_weights(z: float) -> list[W]:
    """Spine chain by height; arm hole and pelvis sides share with the shoulder and thigh bones."""
    out: list[W] = []
    for i in range(SIDES):
        s = sin(2 * pi * i / SIDES)
        w = blend(z, SPINE)
        limb = None
        if abs(s) > 0.7 and z > 1.09:
            limb, k = "Shoulder", float(np.interp(z, (1.10, 1.145, 1.19, 1.228), (0.25, 0.45, 0.65, 0.45)))
        if abs(s) > 0.3 and z < 0.80:
            limb, k = "UpLeg", float(np.interp(z, (0.70, 0.775), (0.55, 0.15))) * abs(s)
        if limb:
            w = {**{n: q * (1 - k) for n, q in w.items()}, side_name(1 if s > 0 else -1) + limb: k}
        out.append(w)
    return out


def arm_points(x: float, s: int, radius: float) -> list[Vector]:
    """8 sided loop around the arm, ordered like the torso hole (bottom front first)."""
    return [V((s * x, radius * cos(radians(225 + 45 * i)), ARM_Z + radius * sin(radians(225 + 45 * i))))
            for i in range(8)]


def arm_weights(x: float, s: int) -> W:
    """Shoulder, upper arm, forearm and hand blends along X."""
    n = side_name(s)
    return blend(x, ((0.13, n + "Shoulder"), (0.20, n + "Arm"), (0.375, n + "Arm"), (0.445, n + "ForeArm"),
                     (0.65, n + "ForeArm"), (0.71, n + "Hand")))


def leg_points(z: float, s: int, radius: float, cx: float | None = None) -> list[Vector]:
    """8 sided loop around the leg, matching the pelvis loop."""
    c = mix(z, LEG)[0] if cx is None else cx
    return [V((s * (c + radius * sin(radians(a))), -radius * cos(radians(a)), z)) for a in LEG_ANGLES]


def leg_weights(z: float, s: int) -> W:
    """Hips, thigh, shin and foot blends along Z."""
    n = side_name(s)
    return blend(z, ((0.065, n + "Foot"), (0.11, n + "Leg"), (0.375, n + "Leg"), (0.445, n + "UpLeg"),
                     (0.60, n + "UpLeg"), (0.74, "Hips")))


def trunk(levels: Sequence[float], pad: float, mats: Sequence[str], armholes: bool = True) -> tuple[Mesh, list[list[int]]]:
    """Torso bands between ``levels`` (with the two arm holes) and the loops, bottom to top."""
    mesh = Mesh()
    loops = [mesh.ring(torso_points(z, pad), torso_weights(z)) for z in levels]
    for k in range(len(loops) - 1):
        hole = {2, 3, 8, 9} if armholes and levels[k] in (1.10, 1.145) else set()
        mesh.band(loops[k], loops[k + 1], mats[k], hole)
    return mesh, loops


def hole_loop(loops: Sequence[Sequence[int]], levels: Sequence[float], s: int) -> list[int]:
    """The 8 vertices around one arm hole, ordered like ``arm_points``."""
    a, b, c = (loops[levels.index(z)] for z in (1.10, 1.145, 1.19))
    i, j, k = (2, 3, 4) if s > 0 else (10, 9, 8)
    return [a[i], a[j], a[k], b[k], c[k], c[j], c[i], b[i]]


def pelvis_loop(mesh: Mesh, bottom: Sequence[int], crotch: int, s: int) -> list[int]:
    """Half of the bottom torso loop closed through the crotch: the start of one leg."""
    return [bottom[(s * i) % SIDES] for i in range(7)] + [crotch]


# ---------------------------------------------------------------- body pieces

def body_frame() -> Mesh:
    """One closed surface: neck, torso, arms and legs."""
    mesh, loops = trunk(LEVELS, 0.0, [SKIN] * (len(LEVELS) - 1))
    # Neck: the top torso loop rises into the head.
    last = loops[-1]
    for z, r, y, w in ((1.262, .040, .008, {"Spine2": .5, "Neck": .5}), (1.30, .036, .006, {"Neck": 1}),
                       (1.335, .036, .006, {"Neck": .5, "Head": .5}), (1.372, .034, .012, {"Head": 1})):
        ring = mesh.ring([V((r * sin(2 * pi * i / SIDES), y - r * cos(2 * pi * i / SIDES), z)) for i in range(SIDES)], w)
        mesh.band(last, ring, SKIN)
        last = ring
    mesh.face(last, SKIN)
    crotch = mesh.vert((0, 0, 0.655), {"Hips": .6, "LeftUpLeg": .2, "RightUpLeg": .2})
    for s in (1, -1):
        # Arm: from the torso hole out to the wrist, then a flat palm.
        last = hole_loop(loops, LEVELS, s)
        for x, r in ARM[1:]:
            ring = mesh.ring(arm_points(x, s, r * arm_fat(x)), arm_weights(x, s))
            mesh.band(last, ring, SKIN)
            last = ring
        for x, wide, thick in ((0.705, .034, .022), (0.745, .062, .027), (0.805, .066, .022)):
            pts = [V((s * x, wide * max(-1, min(1, 1.3 * cos(radians(225 + 45 * i)))),
                      ARM_Z + thick * max(-1, min(1, 1.3 * sin(radians(225 + 45 * i)))))) for i in range(8)]
            ring = mesh.ring([big_hand(p) for p in pts], arm_weights(x, s))
            mesh.band(last, ring, SKIN)
            last = ring
        mesh.face(last, SKIN)
        # Leg: from the pelvis loop down into the foot.
        last = pelvis_loop(mesh, loops[0], crotch, s)
        for z, _, r in reversed(LEG):
            ring = mesh.ring(leg_points(z, s, r * leg_fat(z)), leg_weights(z, s))
            mesh.band(last, ring, SKIN)
            last = ring
        mesh.face(last, SKIN)
    return mesh


# Finger chains: name -> (base point, direction, segment lengths, radii) for the LEFT hand, T pose.
THUMB = (V((0.728, -0.046, ARM_Z - 0.008)), V((0.62, -0.78, -0.10)).normalized(), (.054, .042, .034), .0225)
FINGERS = {"Thumb": [THUMB],
           "Index": [(V((0.795, -0.046, ARM_Z)), V((1, -0.07, 0)).normalized(), (.055, .043, .035), .0180)],
           "Middle": [(V((0.797, -0.013, ARM_Z)), V((1, 0, 0)), (.061, .046, .037), .0180),
                      (V((0.796, 0.020, ARM_Z)), V((1, 0.04, 0)).normalized(), (.057, .043, .035), .0176),
                      (V((0.793, 0.050, ARM_Z)), V((1, 0.11, 0)).normalized(), (.047, .035, .030), .0162)]}


def fingers(s: int) -> Mesh:
    """Separate finger tubes; the three last fingers share the Middle bones."""
    out = Mesh()
    mirror = lambda p: big_hand(V((s * p.x, p.y, p.z)))
    for chain, tubes in FINGERS.items():
        bones = [f"{side_name(s)}Hand{chain}{i}" for i in (1, 2, 3)]
        for base, along, lengths, radius in tubes:
            side = along.cross(V((0, 0, 1))).normalized()
            up = side.cross(along).normalized()
            d, last = -0.018, None
            # Stations: inside the palm, two knuckles (shared weights) and the tip.
            stations = ((d, 1.05, {bones[0]: 1}), (lengths[0] * .5, 1.0, {bones[0]: 1}),
                        (lengths[0], 1.08, {bones[0]: .5, bones[1]: .5}),
                        (lengths[0] + lengths[1], 1.0, {bones[1]: .5, bones[2]: .5}),
                        (sum(lengths) - .008, .92, {bones[2]: 1}), (sum(lengths), .50, {bones[2]: 1}))
            for dist, k, w in stations:
                c = base + along * dist
                ring = out.ring([mirror(c + (side * cos(t) + up * sin(t) * 0.9) * radius * k)
                                 for t in (2 * pi * i / 6 + pi / 6 for i in range(6))], w)
                if last:
                    out.band(last, ring, SKIN)
                else:
                    out.face(ring, SKIN)
                last = ring
            out.face(last, SKIN)
    return out


def foot(s: int) -> Mesh:
    """Big bare foot: flat soled wedge plus five toes."""
    out, n = Mesh(), side_name(s)
    last = None
    # Cross sections along the foot: y, half width, top height, toe bone share.
    for y, hw, top, toe in ((.052, .024, .045, 0), (.040, .036, .085, 0), (.000, .040, .100, 0),
                            (-.055, .044, .068, 0), (-.118, .060, .046, .5), (-.150, .058, .032, 1)):
        x = s * (0.085 + 0.012 * max(0.0, -y / 0.15))
        w = {n + "Foot": 1 - toe, n + "ToeBase": toe} if 0 < toe < 1 else {n + ("ToeBase" if toe else "Foot"): 1}
        pts = [V((x + s * dx * hw, y, z)) for dx, z in
               ((-.8, 0), (.8, 0), (1, top * .35), (.62, top), (-.62, top), (-1, top * .35))]
        ring = out.ring([big_foot(p) for p in pts], w)
        if last:
            out.band(last, ring, SKIN)
        else:
            out.face(ring, SKIN)
        last = ring
    out.face(last, SKIN)
    # Toes: big toe on the inner side, then smaller and shorter.
    for dx, r, y_end in ((-.037, .0185, -.197), (-.009, .0128, -.190), (.014, .0120, -.184), (.035, .0112, -.176),
                         (.053, .0100, -.167)):
        x = s * (0.097 + dx)
        out.add(hull([big_foot(V((x + i * r * k, y, z)))
                      for y, k, top in ((-.142, .9, 1.9), (y_end + r, 1.0, 1.8), (y_end, .6, 1.3))
                      for i in (-1, 1) for z in (0.0, r * top)], SKIN, {n + "ToeBase": 1}))
    return out


# ---------------------------------------------------------------- head and face

# Head loops: z -> half width, front depth, back depth.
HEAD = ((1.268, .034, .100, -.040), (1.285, .060, .116, .010), (1.305, .072, .116, .045), (1.335, .083, .117, .075),
        (1.362, .091, .118, .095), (1.400, .099, .116, .115), (1.445, .114, .114, .132), (1.490, .112, .102, .142),
        (1.548, .120, .122, .146), (1.605, .118, .114, .142), (1.655, .099, .090, .118), (1.688, .064, .056, .082))
ANGLES = (0, 16, 33, 52, 68, 90, 118, 150, 180, -150, -118, -90, -68, -52, -33, -16)
MOUTH_Z, MOUTH_Y, LIP_W, CURVE = 1.335, -0.119, 0.063, 0.030
# Lateral angles of the lid sheets (degrees): dense enough for slanted and arched lid edges.
LID_LATERALS = (-89, -62, -38, -13, 13, 38, 62, 89)
EYE, EYE_R = V((0.050, -0.071, 1.486)), 0.0405


def head_points(row: tuple[float, ...]) -> list[Vector]:
    """Loop around the head, squarish in front for a flat faceted face."""
    z, a, f, b = row
    out = []
    for deg in ANGLES:
        s, c = sin(radians(deg)), cos(radians(deg))
        s, c = (0 if abs(s) < 1e-9 else s), (0 if abs(c) < 1e-9 else c)
        out.append(V((a * np.sign(s) * abs(s) ** 0.85, -(f if c > 0 else b) * np.sign(c) * abs(c) ** 0.8, z)))
    return out


def skull() -> Mesh:
    """Head surface with a real mouth: a hole, lips, a slit and a dark cavity behind it."""
    mesh, loops = Mesh(), []
    for row in HEAD:
        pts, ws, tags = head_points(row), [], []
        for p in pts:
            chin = row[0] < MOUTH_Z - .01 and p.y < -0.04
            jaw = (1.0 if p.y < -0.08 else 0.6) if chin else 0.0
            ws.append({"Jaw": 1.0} if jaw == 1 else {"Jaw": jaw, "Head": 1 - jaw} if jaw else {"Head": 1.0})
            tags.append((p.x / LIP_W, -1.0, 0.7 if row[0] < 1.30 else 0.45) if chin else None)
        loops.append(mesh.ring(pts, ws, tags))
    zs = [row[0] for row in HEAD]
    lo, mid, hi = (zs.index(z) for z in (1.305, 1.335, 1.362))
    front = {13, 14, 15, 0, 1, 2}
    for k in range(len(loops) - 1):
        mesh.band(loops[k], loops[k + 1], SKIN, front if k in (lo, mid) else set())
    mesh.face(loops[0], SKIN)
    top = mesh.vert((0, 0.012, 1.700), {"Head": 1})
    for i in range(16):
        mesh.face([loops[-1][i], loops[-1][(i + 1) % 16], top], SKIN)
    # Hole boundary, clockwise seen from the front: upper row, right end, lower row, left end.
    cols = (13, 14, 15, 0, 1, 2, 3)
    edge = [loops[hi][c] for c in cols] + [loops[mid][3]] + [loops[lo][c] for c in cols[::-1]] + [loops[mid][13]]
    spread = (-.82, -.58, -.28, 0, .28, .58, .82)
    path = [(u, 1.0) for u in spread] + [(1.0, 0.0)] + [(u, -1.0) for u in spread[::-1]] + [(-1.0, 0.0)]

    def lip_loop(width: float, up: float, down: float, y: float, strength: float, bow: float = 0.0) -> list[int]:
        """One loop around the mouth; its vertices follow the shape keys with the given strength."""
        ids = []
        for u, side in path:
            arch = max(0.0, 1 - u * u) ** 0.5
            z = MOUTH_Z + (up if side > 0 else -down if side < 0 else 0.0) * arch + bow * u * u
            w = {"Head": 1.0} if side > 0 else {"Head": .5, "Jaw": .5} if side == 0 else {"Jaw": 1.0}
            ids.append(mesh.vert((u * width, y + CURVE * (u * width / .06) ** 2, z), w, (u, side, strength)))
        return ids

    # The third loop is a dark rim around the slit, so that a closed mouth still reads as a line from afar.
    loops_m = [edge, lip_loop(LIP_W + .004, .013, .015, MOUTH_Y - .003, .75, .0035),
               lip_loop(LIP_W + .001, .0032, .0032, MOUTH_Y - .0006, 1.0, .0062),
               lip_loop(LIP_W, .0011, .0011, MOUTH_Y, 1.0, .0062),
               lip_loop(LIP_W + .004, .018, .019, MOUTH_Y + .022, .55, .002),
               lip_loop(LIP_W - .012, .013, .014, MOUTH_Y + .048, .35)]
    for i in range(9, 14):
        mesh.f[edge[i]] = (path[i][0], path[i][1], 0.6)
    for i in (0, 1, 7, 8, 14, 15):
        mesh.f[edge[i]] = (path[i][0], path[i][1], 0.25)
    for k, mat in enumerate((SKIN, SKIN, MOUTH, MOUTH, MOUTH)):
        mesh.band(loops_m[k], loops_m[k + 1], mat)
    mesh.face(loops_m[-1], MOUTH)
    return labelled(mesh, "skull")


def teeth_and_tongue() -> Mesh:
    """Arched tooth rows (upper on the head, lower on the jaw) and a tongue, hidden while the mouth is shut."""
    out = Mesh()
    for z0, z1, bone, side, mat, depth in ((1.3385, 1.352, "Head", 1.0, TOOTH, .0), (1.318, 1.3325, "Jaw", -1.0, TOOTH, .004)):
        xs = (-.046, -.023, 0, .023, .046)
        for a, b in zip(xs, xs[1:]):
            y = lambda x: MOUTH_Y + .014 + depth + CURVE * (x / .06) ** 2
            out.add(hull([(x, y(x) + d, z + .0062 * (x / LIP_W) ** 2) for x in (a + .0006, b - .0006) for d in (0, .006) for z in (z0, z1)],
                         mat, {bone: 1}, ((a + b) / 2 / LIP_W, side * 2, 1.0)))
    out.add(hull([(x, y, z) for x, y, z in ((-.022, -.090, 1.316), (.022, -.090, 1.316), (0, -.096, 1.317),
                                             (-.020, -.075, 1.322), (.020, -.075, 1.322), (0, -.089, 1.326),
                                             (0, -.087, 1.310))], RED, {"Jaw": 1}, (0, -2, 0.8)))
    return out


def shape_offset(key: str, tag: Tag, p: Vector) -> Vector:
    """Mouth shape keys: offset of one vertex from its lateral position, lip side and strength."""
    u, side, k = tag
    u = max(-1.3, min(1.3, u))
    mid, corner = max(0.0, 1 - u * u), min(1.0, u * u)
    teeth, side = abs(side) > 1.5, max(-1.0, min(1.0, side))
    # The tongue is the only "teeth" tagged piece with a softer strength.
    tongue = teeth and side < 0 and u == 0
    if key == "tongue_out":
        if tongue:
            # The tip goes out and hangs, the root stays: a tongue and not a loose lump.
            reach = max(0.0, min(1.0, (-.075 - p.y) / .021))
            return V((.7 * p.x * reach, -.004 - .052 * reach, -.003 - .019 * reach))
        if teeth:
            return V((0, 0, -.004)) if side < 0 else V((0, 0, 0))
        return V((0, -.003 * mid, -.014 * mid * k)) if side < 0 else V((0, 0, 0))
    if key == "mouth_wide":
        # Stretched and bared: corners out, lips part and the lower teeth come up to meet the upper ones.
        if teeth:
            return V((0, -.002, .0055)) if side < 0 else V((0, -.002, 0))
        dz = .009 * mid if side > 0 else -.010 * mid if side < 0 else 0.0
        return V((.020 * u * corner * k, .004 * corner * k, (dz - .006 * corner) * k))
    if key == "mouth_press":
        return V((0, 0, 0)) if teeth else V((-.012 * u * corner * k, .004 * k, -side * .0012 * k - .002 * corner * k))
    if key in ("mouth_smirk_l", "mouth_smirk_r"):
        # One corner goes up and out; the other one barely moves down.
        toward = u if key.endswith("_l") else -u
        if teeth:
            return V((0, 0, 0))
        up = max(0.0, toward) ** 2
        return V((.014 * u * up * k, .004 * up, (.032 * up - .004 * max(0.0, -toward) ** 2) * k))
    if key == "mouth_side":
        return V((.020 * k * (1 - .25 * corner), 0, .005 * u * k))
    if key == "mouth_open":
        if teeth:
            return V((0, 0, -.006)) if side > 0 else V((0, .008 * k, -.024 * k))
        dz = -.046 * (.3 + .7 * mid) if side < 0 else .007 * mid if side > 0 else -.014
        return V((-.10 * u * LIP_W * corner, 0, dz * k))
    if key == "mouth_smile":
        if teeth:
            return V((0, 0, -.004))
        return V((.018 * u * corner, .005 * corner, (.032 * corner - (.009 * mid if side < 0 else 0)) * k))
    if key == "mouth_frown":
        return V((0, 0, 0)) if teeth else V((.003 * u * corner, 0, (-.028 * corner + .007 * mid) * k))
    # mouth_o: narrow, round and slightly pushed out.
    if teeth:
        return V((-.3 * p.x, 0, -.004)) if side > 0 else V((-.3 * p.x, .008 * k, -.020 * k))
    dz = (.014 * mid if side > 0 else -.040 * mid - .006 if side < 0 else -.008) * k
    return V((-.50 * p.x * k, -.010 * k * (1 - .5 * corner), dz))


def features() -> Mesh:
    """Big nose and ears."""
    out = Mesh()
    head = {"Head": 1.0}
    out.add(labelled(hull([(0, -.106, 1.512), (-.011, -.104, 1.500), (.011, -.104, 1.500), (-.013, -.138, 1.445),
                  (.013, -.138, 1.445), (0, -.146, 1.448), (0, -.176, 1.400), (-.020, -.160, 1.386),
                  (.020, -.160, 1.386), (-.031, -.124, 1.392), (.031, -.124, 1.392), (0, -.140, 1.374),
                  (-.022, -.095, 1.375), (.022, -.095, 1.375), (-.012, -.085, 1.500), (.012, -.085, 1.500)], SKIN, head), "nose"))
    for s in (1, -1):
        out.add(hull([(s * x, y, z) for x, y, z in
                      ((.098, -.004, 1.482), (.098, .000, 1.418), (.100, .030, 1.470), (.146, .016, 1.515),
                       (.166, .034, 1.497), (.162, .040, 1.460), (.134, .026, 1.412), (.116, .006, 1.400),
                       (.136, .004, 1.505), (.146, .038, 1.505), (.126, .040, 1.420), (.150, .004, 1.470))], SKIN, head))
    return out


def eyes_and_brows() -> Mesh:
    """Eyeballs, irises, four lids and two thick brows, each on its own bone."""
    out = Mesh()
    for s in (1, -1):
        n, c = side_name(s), V((s * EYE.x, EYE.y, EYE.z))

        def lid_point(pitch: float, lat: float, r: float) -> Vector:
            """Point by angle about the X axis (the lid hinge) and lateral angle towards the corners (degrees)."""
            p, q = radians(pitch), radians(lat)
            return c + V((sin(q), -cos(q) * cos(p), cos(q) * sin(p))) * r

        def on_eye(el: float, az: float, r: float) -> Vector:
            """Point of the sphere around this eye (degrees; az 0 looks forward)."""
            e, a = radians(el), radians(az)
            return c + V((sin(a) * cos(e), -cos(a) * cos(e), sin(e))) * r

        ball = {n + "Eye": 1.0}
        out.add(labelled(hull([on_eye(el, az, EYE_R) for el in (-58, -29, 0, 29, 58) for az in range(0, 360, 30)]
                              + [c + V((0, 0, EYE_R)), c - V((0, 0, EYE_R))], WHITE, ball), "ball"))
        # Iris, pupil and glint are shallow caps just above the ball (below the lid radius).
        for ang, lift, mat, off in ((25.5, .0012, DARK, (0, 0)), (13, .0019, HAIR, (0, 0)), (5.4, .0026, WHITE, (8, 9))):
            pts = [on_eye(off[0] + ang * sin(2 * pi * i / 8), -s * 2.5 + off[1] + ang * cos(2 * pi * i / 8), EYE_R + lift)
                   for i in range(8)]
            centre = on_eye(off[0], -s * 2.5 + off[1], EYE_R + lift + .0003)
            # A middle ring keeps the flat facets of the cap above the eye ball when the gaze turns.
            half = [on_eye(off[0] + .55 * ang * sin(2 * pi * (i + .5) / 8),
                           -s * 2.5 + off[1] + .55 * ang * cos(2 * pi * (i + .5) / 8), EYE_R + lift + .0002) for i in range(8)]
            out.add(labelled(hull(pts + half + [centre] + [c + (p - c) * .93 for p in pts], mat, ball), "iris" + n))
        for lid, els in (("Upper", (33, 62, 98, 140)), ("Lower", (-140, -100, -72, -48))):
            sheets = []
            for r in (EYE_R * 1.17, EYE_R * 1.065):
                sheet = Mesh()
                loops = [[sheet.vert(lid_point(el, lat, r), {n + "Lid" + lid: 1}) for lat in LID_LATERALS]
                         for el in els]
                for a, b in zip(loops, loops[1:]):
                    for i in range(len(LID_LATERALS) - 1):
                        sheet.face([a[i], a[i + 1], b[i + 1], b[i]], SKIN)
                sheets.append(sheet)
            out.add(labelled(shell(*sheets), "lid" + lid + n))
        lash = []
        for r in (EYE_R * 1.20, EYE_R * 1.16):
            sheet = Mesh()
            low, high = [[sheet.vert(lid_point(el, lat, r), {n + "LidUpper": 1}) for lat in LID_LATERALS[1:-1]]
                         for el in (31.5, 39)]
            for i in range(len(low) - 1):
                sheet.face([low[i], low[i + 1], high[i + 1], high[i]], MOUTH)
            lash.append(sheet)
        out.add(labelled(shell(*lash), "lidUpper" + n))
        # Brow: four cross sections give the thick arched stroke.
        brow = Mesh()
        last = None
        for x, z, y, half, depth in ((.012, 1.545, -.121, .017, .019), (.040, 1.558, -.125, .020, .022),
                                     (.073, 1.561, -.117, .017, .019), (.103, 1.545, -.093, .008, .012)):
            ring = brow.ring([V((s * x, y, z - half)), V((s * x, y + depth, z - half * .8)),
                              V((s * x, y + depth, z + half * .8)), V((s * x, y, z + half))], {n + "Brow": 1})
            if last:
                brow.band(last, ring, HAIR)
            else:
                brow.face(ring, HAIR)
            last = ring
        brow.face(last, HAIR)
        out.add(labelled(brow, "brow" + n))
    return out


def face_marks(face: Mesh) -> Mesh:
    """Cartoon marks laid on the skin: two tears, a sweat drop and blush strokes (hidden until their key)."""
    skin = BVHTree.FromPolygons(face.v, face.t)

    def on_skin(x: float, z: float, lift: float) -> Vector:
        """Point ``lift`` in front of the face surface at (x, z)."""
        hit = skin.ray_cast(V((x, -1.0, z)), V((0, 1, 0)))[0]
        return V((x, (hit.y if hit else -.09) - lift, z))

    def drop(x: float, z: float, w: float, h: float, lift: float) -> Mesh:
        """Faceted drop with the tip up."""
        c = on_skin(x, z, lift)
        return hull([c + V(p) for p in ((0, .001, h), (-w, 0, 0), (w, 0, 0), (-w * .72, 0, -w * .75),
                                        (w * .72, 0, -w * .75), (0, 0, -w * 1.05), (0, -w * .8, -w * .1),
                                        (0, w * .7, 0))], WHITE, {"Head": 1.0})

    out = Mesh()
    for s in (1, -1):
        out.add(labelled(drop(s * .068, 1.418, .012, .030, .012), "tear"))
        for i in range(3):
            x, z = s * (.052 + .012 * i), 1.412 - .001 * i
            pts = [on_skin(x + s * dx, z + dz, lift) for dx, dz in ((-.0028, -.011), (.0026, -.011), (.0095, .010), (.0041, .010))
                   for lift in (.0035, -.002)]
            out.add(labelled(hull(pts, RED, {"Head": 1.0}), "blush"))
    out.add(labelled(drop(-.090, 1.600, .012, .030, .016), "sweat"))
    return out


# ---------------------------------------------------------------- separate parts

def hair() -> Mesh:
    """Volume of faceted curls over a tight cap, plus sideburns."""
    rng, out, head = Random(7), Mesh(), {"Head": 1.0}

    def curl(centre: Vector, r: float) -> Mesh:
        """One lumpy clump: a jittered, randomly turned 12 point ball."""
        phi = (1 + 5 ** .5) / 2
        base = [V(p).normalized() for a in (-1, 1) for b in (-phi, phi) for p in ((0, a, b), (a, b, 0), (b, 0, a))]
        turn = Matrix.Rotation(rng.uniform(0, 6.3), 3, "Z") @ Matrix.Rotation(rng.uniform(0, 6.3), 3, "X")
        return hull([centre + turn @ (p * r * rng.uniform(.82, 1.14)) for p in base], HAIR, head)

    # Cap: upper and back part of the skull, a bit larger than the skin.
    out.add(hull([(p.x * 1.07, p.y * 1.07 + .004, p.z + .012) for row in HEAD[7:] for p in head_points(row)
                  if p.y > -0.075 or p.z > 1.64] + [(0, .012, 1.716)], HAIR, head))
    # Curls on an ellipsoid around the skull, spread by the golden angle; the face stays clear.
    mid, radii = V((0, .030, 1.610)), V((.160, .156, .140))
    count = 66
    for i in range(count):
        z = 1 - 2 * (i + .5) / count
        t = i * pi * (3 - 5 ** .5)
        d = V(((1 - z * z) ** .5 * cos(t), (1 - z * z) ** .5 * sin(t), z))
        p = mid + V((d.x * radii.x, d.y * radii.y, d.z * radii.z))
        face_clear = p.y < -0.035 and p.z < 1.668
        ear_clear = abs(p.x) > 0.09 and p.y < 0.075 and p.z < 1.545
        if face_clear or ear_clear or p.z < 1.475 or (p.y < 0.06 and p.z < 1.55):
            continue
        out.add(curl(p, rng.uniform(.054, .068) if d.z > -0.2 else rng.uniform(.042, .052)))
    # Fringe curls over the forehead.
    for x, y, z, r in ((-.105, -.062, 1.668, .048), (-.040, -.092, 1.700, .050), (.035, -.096, 1.708, .054),
                       (.102, -.066, 1.675, .048), (.000, -.055, 1.755, .058)):
        out.add(curl(V((x, y, z)), r))
    for s in (1, -1):
        out.add(hull([(s * x, y, z) for x, y, z in ((.108, -.062, 1.565), (.122, -.015, 1.585), (.130, -.040, 1.530),
                                                    (.112, -.048, 1.455), (.104, -.028, 1.450), (.100, -.010, 1.540),
                                                    (.100, -.060, 1.530), (.135, .000, 1.560))], HAIR, head))
    return out


# Shirt levels: hem, stripes, shoulder and collar.
SHIRT_Z = (0.945, 0.962, 1.008, 1.054, 1.10, 1.145, 1.19, 1.228, 1.245)


def shirt_sheet(pad: float) -> Mesh:
    """One layer of the striped T shirt with its torn hem and short sleeves."""
    mats = (CREAM, RED, CREAM, RED, CREAM, RED, CREAM, RED)
    mesh, loops = trunk(SHIRT_Z, pad, mats)
    # Torn hem: irregular points hanging from every segment of the bottom loop.
    low, rng = torso_points(0.945, pad), Random(3)
    for i in range(SIDES):
        j = (i + 1) % SIDES
        a = loops[0][i]
        b = loops[0][j]
        tip = (low[i] + low[j]) / 2
        tip.z = 0.945 - rng.uniform(.026, .048)
        t = mesh.vert(tip * 1.0, torso_weights(0.915)[i])
        mesh.face([b, a, t], CREAM)
    for s in (1, -1):
        last = hole_loop(loops, SHIRT_Z, s)
        for x, r, mat in ((0.165, .040, CREAM), (0.21, .032, RED), (0.262, .032, CREAM), (0.285, .034, CREAM)):
            ring = mesh.ring(arm_points(x, s, r * arm_fat(x) + pad), arm_weights(x, s))
            mesh.band(last, ring, mat)
            last = ring
    return mesh


def shorts_sheet(pad: float) -> Mesh:
    """One layer of the khaki shorts: waist, seat and two loose legs with a turned cuff."""
    mesh, loops = trunk((0.70, 0.775, 0.822), pad, (KHAKI, KHAKI), armholes=False)
    crotch = mesh.vert((0, 0, 0.652 - pad), {"Hips": .6, "LeftUpLeg": .2, "RightUpLeg": .2})
    for s in (1, -1):
        last = pelvis_loop(mesh, loops[0], crotch, s)
        for z, r, cx in ((0.655, .068, .074), (0.60, .065, .085), (0.553, .066, .087), (0.548, .071, .087),
                         (0.515, .071, .087)):
            ring = mesh.ring(leg_points(z, s, r + pad, cx), leg_weights(z, s))
            mesh.band(last, ring, KHAKI)
            last = ring
    return mesh


def box(centre: Vector, size: Vector, mat: str, w: W, turn: float = 0.0) -> Mesh:
    """Chamfered little box (pockets, belt loops, button)."""
    rot = Matrix.Rotation(turn, 3, "Z")
    h = size / 2
    return hull([centre + rot @ V((a * h.x * ka, b * h.y * kb, c * h.z * kc)) for a in (-1, 1) for b in (-1, 1)
                 for c in (-1, 1) for ka, kb, kc in ((1, .75, .85), (.75, 1, .85), (.85, .75, 1))], mat, w)


def shorts() -> Mesh:
    """Closed shorts plus cargo pockets, belt loops and button."""
    out = shell(shorts_sheet(.013), shorts_sheet(.005))
    for s in (1, -1):
        w = {side_name(s) + "UpLeg": 1.0}
        out.add(box(V((s * .172, .004, 0.610)), V((.026, .072, .074)), KHAKI, w))
        out.add(box(V((s * .181, .004, 0.643)), V((.018, .080, .024)), KHAKI, w))
    for a in (35, 100, 180, 260, 325):
        p = torso_points(0.81, .016)
        t = radians(a)
        fa, ff, fb, _ = mix(0.81, TORSO)
        pos = V(((fa + .015) * sin(t), -((ff if cos(t) > 0 else fb) + .015) * cos(t), 0.806))
        out.add(box(pos, V((.014, .010, .040)), KHAKI, {"Hips": 1}, t))
    out.add(box(V((0, -.0755, 0.806)), V((.018, .008, .018)), DARK, {"Hips": 1}))
    return out


def scarf() -> Mesh:
    """Red neckerchief: rolled band, knot, two tails and the point on the back."""
    out, w = Mesh(), {"Spine2": 1.0}
    loops = []
    for i in range(12):
        t = 2 * pi * i / 12
        front = max(0.0, cos(t))
        c = V((.062 * sin(t), .006 - (.056 + .020 * front) * cos(t), 1.262 - .050 * front ** 2 + .006 * (i % 2)))
        rad = V((sin(t), -cos(t), 0))
        weight = {"Spine2": .7, "Neck": .3} if front < .3 else w
        loops.append(out.ring([c - rad * .016, c + V((0, 0, .023)), c + rad * .022, c - V((0, 0, .022))], weight))
    for a, b in zip(loops, loops[1:] + loops[:1]):
        out.band(a, b, RED)
    out.add(hull([(-.033, -.088, 1.222), (.033, -.088, 1.222), (0, -.122, 1.206), (-.024, -.104, 1.176),
                  (.024, -.104, 1.176), (0, -.075, 1.192), (0, -.103, 1.238)], RED, w))
    for s, tip_x, tip_z in ((-1, -.066, 1.072), (1, .050, 1.092)):
        out.add(hull([(s * .006, -.104, 1.190), (s * .028, -.096, 1.200), (s * .004, -.094, 1.186),
                      (tip_x, -.102, tip_z), (tip_x, -.092, tip_z), (s * .070, -.098, 1.136),
                      (s * .060, -.088, 1.142)], RED, w))
    out.add(hull([(-.066, .072, 1.248), (.066, .072, 1.248), (-.060, .058, 1.248), (.060, .058, 1.248),
                  (0, .102, 1.138), (0, .086, 1.140), (0, .090, 1.235)], RED, w))
    return out


# ---------------------------------------------------------------- scene, rig and export

def skeleton() -> dict[str, tuple[Vector, Vector, str | None]]:
    """Bone name -> (head, tail, parent), Mixamo names without prefix plus the face bones."""
    bones: dict[str, tuple[Vector, Vector, str | None]] = {}

    def add(name: str, head: Sequence[float], tail: Sequence[float], parent: str | None) -> None:
        """Register one bone."""
        bones[name] = (V(head), V(tail), parent)

    chain = (("Hips", .74, .83), ("Spine", .83, .945), ("Spine1", .945, 1.055), ("Spine2", 1.055, 1.205),
             ("Neck", 1.235, 1.335), ("Head", 1.335, 1.70))
    parent = None
    for name, z0, z1 in chain:
        add(name, (0, .006 if name in ("Neck", "Head") else 0, z0), (0, .006 if name in ("Neck", "Head") else 0, z1), parent)
        parent = name
    add("Jaw", (0, -.020, 1.375), (0, -.112, 1.282), "Head")
    for s in (1, -1):
        n = side_name(s)
        e = (s * EYE.x, EYE.y, EYE.z)
        add(n + "Eye", e, (e[0], e[1] - .05, e[2]), "Head")
        add(n + "LidUpper", e, (e[0], e[1] - .04, e[2] + .03), "Head")
        add(n + "LidLower", e, (e[0], e[1] - .04, e[2] - .03), "Head")
        add(n + "Brow", (s * .055, -.115, 1.559), (s * .055, -.115, 1.599), "Head")
        add(n + "Shoulder", (s * .025, 0, 1.180), (s * .140, 0, ARM_Z), "Spine2")
        add(n + "Arm", (s * .140, 0, ARM_Z), (s * .410, .004, ARM_Z), n + "Shoulder")
        add(n + "ForeArm", (s * .410, .004, ARM_Z), (s * .680, 0, ARM_Z), n + "Arm")
        add(n + "Hand", (s * .680, 0, ARM_Z), (s * .790, 0, ARM_Z), n + "ForeArm")
        for finger, tubes in FINGERS.items():
            base, along, lengths, _ = tubes[0]
            if finger == "Middle":
                base, along, lengths = FINGERS["Middle"][1][0], FINGERS["Middle"][1][1], FINGERS["Middle"][1][2]
            p, prev = V((s * base.x, base.y, base.z)), n + "Hand"
            d = V((s * along.x, along.y, along.z))
            for i, length in enumerate(lengths, 1):
                add(f"{n}Hand{finger}{i}", p, p + d * length, prev)
                p, prev = p + d * length, f"{n}Hand{finger}{i}"
        add(n + "UpLeg", (s * .075, 0, .715), (s * .085, -.004, .410), "Hips")
        add(n + "Leg", (s * .085, -.004, .410), (s * .085, .004, .085), n + "UpLeg")
        add(n + "Foot", (s * .085, .004, .085), (s * .095, -.120, .025), n + "Leg")
        add(n + "ToeBase", (s * .095, -.120, .025), (s * .097, -.185, .020), n + "Foot")
    # Same names and hierarchy; positions go through the fit of the geometry they drive.
    for name, (head, tail, parent) in bones.items():
        if name == "Head" or parent == "Head":
            head, tail = fit(head, True), fit(tail, True)
        else:
            if "Hand" in name:
                head, tail = (head if name.endswith("Hand") else big_hand(head)), big_hand(tail)
            if name.endswith(("Foot", "ToeBase")):
                head, tail = (head if name.endswith("Foot") else big_foot(head)), big_foot(tail)
            head, tail = fit(head), fit(bones["Head"][0], True) if name == "Neck" else fit(tail)
        bones[name] = (head, tail, parent)
    return bones


def material(name: str) -> bpy.types.Material:
    """Flat colour material, created once."""
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    hexa, rough = MATERIALS[name]
    linear = [(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4)
              for c in (int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4))]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*linear, 1)
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def to_object(name: str, mesh: Mesh, rig: bpy.types.Object, keys: Sequence[str] = ()) -> bpy.types.Object:
    """Create the skinned mesh object: materials, outward flat normals, vertex groups and shape keys."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([fit(face_shapes.rest(p, label), h) for p, h, label in zip(mesh.v, mesh.h, mesh.l)], [], mesh.t)
    used = [m for m in MATERIALS if m in mesh.m]
    for m in used:
        data.materials.append(material(m))
    data.polygons.foreach_set("material_index", [used.index(m) for m in mesh.m])
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(data)
    bm.free()
    data.shade_flat()
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    for i, weights in enumerate(mesh.w):
        total = sum(weights.values())
        for bone, q in weights.items():
            group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
            group.add([i], q / total, "REPLACE")
    if keys:
        obj.shape_key_add(name="Basis", from_mix=False)
        for key in keys:
            block = obj.shape_key_add(name=key, from_mix=False)
            for i, (tag, label) in enumerate(zip(mesh.f, mesh.l)):
                if key in face_shapes.EFFECTS and label == key:
                    block.data[i].co = fit(mesh.v[i], mesh.h[i])
                    continue
                move = face_shapes.offset(key, label, mesh.v[i])
                if tag and key in MOUTH_KEYS:
                    move += shape_offset(key, tag, mesh.v[i])
                if move.length_squared > 0:
                    block.data[i].co = block.data[i].co + move * HEAD_SCALE
    obj.parent = rig
    obj.modifiers.new("skin", "ARMATURE").object = rig
    return obj


MOUTH_KEYS = ("mouth_open", "mouth_smile", "mouth_frown", "mouth_o", "mouth_wide", "mouth_press", "mouth_smirk_l",
              "mouth_smirk_r", "mouth_side", "tongue_out")
KEYS = MOUTH_KEYS + face_shapes.KEYS
SOCKETS = {"SOCKET_HAND_L": ("LeftHand", (.780, -.008, ARM_Z - .050)), "SOCKET_HAND_R": ("RightHand", (-.780, -.008, ARM_Z - .050)),
           "SOCKET_HEAD": ("Head", None), "SOCKET_MOUTH": ("Head", (0, -.132, MOUTH_Z))}


def build() -> tuple[bpy.types.Object, dict[str, bpy.types.Object]]:
    """Empty scene -> root, armature, five skinned meshes and four sockets."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    collection = bpy.data.collections.new("ASSET_wilson")
    scene.collection.children.link(collection)
    bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection.children[-1]
    root = bpy.data.objects.new("wilson", None)
    scene.collection.objects.link(root)
    arm = bpy.data.armatures.new("rig")
    rig = bpy.data.objects.new("rig", arm)
    scene.collection.objects.link(rig)
    rig.parent = root
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail, parent) in skeleton().items():
        bone = arm.edit_bones.new(name)
        bone.head, bone.tail = head, tail
        # Consistent roll: bone Z points forward, or up for bones that already run forward.
        bone.align_roll(V((0, 0, 1)) if abs((tail - head).normalized().y) > .7 else V((0, -1, 0)))
        if parent:
            bone.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    body = body_frame().add(fingers(1)).add(fingers(-1)).add(foot(1)).add(foot(-1))
    face = skull()
    marks = face_marks(face)
    body.add(headed(face.add(teeth_and_tongue()).add(features()).add(eyes_and_brows()).add(marks)))
    parts = {"body": to_object("body", body, rig, KEYS),
             "PART_HAIR": to_object("PART_HAIR", headed(hair()), rig),
             "PART_SCARF": to_object("PART_SCARF", scarf(), rig),
             "PART_SHIRT": to_object("PART_SHIRT", shell(shirt_sheet(.011), shirt_sheet(.005)), rig),
             "PART_SHORTS": to_object("PART_SHORTS", shorts(), rig)}
    bpy.context.view_layer.update()
    top = max((v.co.z for v in parts["PART_HAIR"].data.vertices))
    for name, (bone, at) in SOCKETS.items():
        empty = bpy.data.objects.new(name, None)
        empty.empty_display_size = 0.05
        scene.collection.objects.link(empty)
        empty.parent, empty.parent_type, empty.parent_bone = rig, "BONE", bone
        bpy.context.view_layer.update()
        # Authoring point -> fitted point; the head socket sits on top of the fitted hair.
        if at:
            place = fit(V(at), True) if bone == "Head" else fit(big_hand(V(at)))
        else:
            place = V((0, fit(V((0, .02, CHIN.z)), True).y, top))
        empty.matrix_world = Matrix.Translation(place)
    # Everything belongs to the asset collection only.
    for obj in [root, rig, *parts.values(), *(bpy.data.objects[n] for n in SOCKETS)]:
        for col in list(obj.users_collection):
            col.objects.unlink(obj)
        collection.objects.link(obj)
    return rig, parts


def export(rig: bpy.types.Object) -> None:
    """Write the .blend and the .glb (Y up, skin, shape keys, no animation)."""
    (ROOT / "blend").mkdir(exist_ok=True)
    (ROOT / "glb").mkdir(exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blend" / "wilson.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "glb" / "wilson.glb"), export_format="GLB", export_yup=True,
                              export_extras=True, export_animations=False, export_skins=True, export_morph=True,
                              export_apply=False)


if __name__ == "__main__":
    sys.path.insert(0, str(ROOT))
    RIG, PARTS = build()
    export(RIG)
    import review_wilson
    review_wilson.run(RIG, PARTS, "--no-render" not in sys.argv)
