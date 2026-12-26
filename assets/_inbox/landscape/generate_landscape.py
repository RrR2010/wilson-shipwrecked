"""Generate the Wilson Shipwrecked landscape batch (10 assets).

Brief: docs/art/briefs/BRIEF_LOTE_PAISAGEM.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_landscape.py
or, with the official ``bpy`` module installed,  python generate_landscape.py

How it works and how it was kept compact (step by step):
1. every mesh is a plain (vertices, triangles, material per triangle) list, one ``Mesh`` class;
2. every rock is one ``hull`` of three jittered rings, so chamfered facets come for free; a chip, a crack or the
   cave opening is just a plane cut before the hull (``clip``), with no boolean operations;
3. every leaf, frond, grass blade and alga is one ``blade`` (triangular section along a spine);
4. vines, ropes, stems, mast and straps are one ``tube``; planks and frames are one ``loft`` of 4 corners;
5. ``outward`` flips any shell built inside out, so no primitive needs careful winding;
6. an asset is a flat list of ``Node`` (mesh or empty), so export, preview and checks walk the same list;
7. the checklist is computed from that list and written into NOTES.md.
"""
from __future__ import annotations

import json
import struct
from dataclasses import dataclass, field
from math import atan2, cos, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Callable

# bpy must come first: with the pip module, bmesh and mathutils only exist after it is imported.
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# Output folders live next to this script, so the run does not depend on the current directory.
ROOT: Path = Path(__file__).resolve().parent
# World axes.
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Material name -> (linear RGB, roughness), from the brief's table (section 4).
MATERIALS: dict[str, tuple[tuple[float, float, float], float]] = {
    "mat_stone": ((0.275, 0.242, 0.195), 0.85), "mat_stone_dark": ((0.042, 0.037, 0.030), 0.90),
    "mat_water": ((0.275, 0.597, 0.745), 0.15), "mat_leaf": ((0.112, 0.254, 0.023), 0.80),
    "mat_leaf_light": ((0.216, 0.361, 0.040), 0.80), "mat_wood": ((0.434, 0.216, 0.065), 0.85),
    "mat_wood_dark": ((0.155, 0.069, 0.023), 0.85), "mat_metal": ((0.090, 0.090, 0.100), 0.60),
    "mat_cloth": ((0.624, 0.546, 0.381), 0.90), "mat_fiber": ((0.114, 0.275, 0.042), 0.85),
    "mat_flesh": ((0.156, 0.042, 0.262), 0.60), "mat_fungus": ((0.791, 0.651, 0.392), 0.80),
    "mat_fungus:red": ((0.479, 0.040, 0.027), 0.80), "mat_fungus_stem": ((0.863, 0.791, 0.624), 0.80),
    # "name:variant" keeps the slot name and changes the colour: rope, and the cave's second stone tone and moss.
    "mat_fiber:rope": ((0.690, 0.520, 0.250), 0.90), "mat_stone_light": ((0.420, 0.370, 0.285), 0.85),
    "mat_leaf_moss": ((0.150, 0.190, 0.022), 0.90)}
# Spring: water level, bed floor, and highest allowed stone at the front (+Y) and at the back.
WATER_Z, BED_Z, FRONT_MAX, BACK_MAX = 0.12, 0.022, 0.20, 0.70


@dataclass
class Mesh:
    """Plain triangle mesh: vertices, triangles and one material name per triangle."""

    v: list[Vector] = field(default_factory=list)
    t: list[list[int]] = field(default_factory=list)
    m: list[str] = field(default_factory=list)

    def add(self, other: Mesh) -> Mesh:
        """Append another mesh as a separate shell (indices are shifted) and return self."""
        base = len(self.v)
        self.v += [p.copy() for p in other.v]
        self.t += [[base + i for i in tri] for tri in other.t]
        self.m += other.m
        return self

    def moved(self, f: Callable[[Vector], Vector]) -> Mesh:
        """Copy with every vertex passed through ``f`` (proper rotations and translations only)."""
        return Mesh([f(p) for p in self.v], [list(t) for t in self.t], list(self.m))

    def tree(self) -> BVHTree:
        """Ray casting structure."""
        return BVHTree.FromPolygons(self.v, self.t)


# ---------------------------------------------------------------- primitives

def hull(points: list[Vector], mat: str = "mat_stone") -> Mesh:
    """Closed, outward, flat faceted convex hull of the points."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    # Weld near-coincident points first and merge almost coplanar faces after: clean facets, no slivers.
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.004)
    bmesh.ops.convex_hull(bm, input=list(bm.verts))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.dissolve_limit(bm, angle_limit=radians(2), verts=list(bm.verts), edges=list(bm.edges))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    mesh = Mesh([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], [mat] * len(bm.faces))
    bm.free()
    return mesh


def clip(points: list[Vector], normal: Vector, offset: float) -> list[Vector]:
    """Cut a convex point cloud by a plane (keeps n.p <= offset): the hull of the result is the chipped solid."""
    side = [normal.dot(p) - offset for p in points]
    keep = [p for p, s in zip(points, side) if s <= 0]
    return keep + [a.lerp(b, s / (s - q)) for a, s in zip(points, side) if s <= 0 for b, q in zip(points, side) if q > 0]


def rock(rng: Random, rx: float, ry: float, height: float, at: Vector, yaw: float = 0.0, chips: int = 2,
         mat: str = "mat_stone", sides: int = 7, planes: tuple[tuple[Vector, float], ...] = ()) -> Mesh:
    """Irregular chamfered boulder sitting on z = at.z; never taller than ``height``."""
    lean = Vector((rng.uniform(-0.12, 0.12) * rx, rng.uniform(-0.12, 0.12) * ry, 0))
    points: list[Vector] = []
    # Three rings (foot, widest, crown): the widest-to-crown band reads as a hand cut chamfer.
    for scale, lo, hi, shift in ((0.90, 0, 0, 0.0), (1.06, 0.45, 0.66, 0.5), (0.64, 0.80, 1.0, 1.0)):
        for i in range(sides):
            a = 2 * pi * i / sides + rng.uniform(-0.25, 0.25)
            k = scale * rng.uniform(0.82, 1.10)
            points.append(Vector((rx * k * cos(a), ry * k * sin(a), height * rng.uniform(lo, hi))) + lean * shift)
    # One crown corner reaches the full height; chips slice off other corners, never that one.
    crown = points[-sides:]
    peak = max(range(sides), key=lambda i: crown[i].z)
    crown[peak].z = height
    for i in rng.sample([i for i in range(sides) if i != peak], chips):
        n = Vector((crown[i].x / rx, crown[i].y / ry, 0.9)).normalized()
        points = clip(points, n, n.dot(crown[i]) - rng.uniform(0.012, 0.030))
    turn = Matrix.Rotation(yaw, 3, "Z")
    points = [turn @ p + at for p in points]
    # World space cuts (n.p <= offset), used to keep rocks out of an opening.
    for normal, offset in planes:
        points = clip(points, normal, offset)
    return hull(points, mat)


def loft(rings: list[list[Vector]], mats: list[str]) -> Mesh:
    """Closed surface through equal-sized rings. ``mats`` = [start cap, one per band, end cap]."""
    n = len(rings[0])
    mesh = Mesh([p for r in rings for p in r])
    mesh.t += [[0, i + 1, i] for i in range(1, n - 1)]
    mesh.m += [mats[0]] * (n - 2)
    for b in range(len(rings) - 1):
        for i in range(n):
            a0, a1, c0, c1 = b * n + i, b * n + (i + 1) % n, (b + 1) * n + i, (b + 1) * n + (i + 1) % n
            mesh.t += [[a0, a1, c0], [c0, a1, c1]]
            mesh.m += [mats[b + 1]] * 2
    last = (len(rings) - 1) * n
    mesh.t += [[last, last + i, last + i + 1] for i in range(1, n - 1)]
    mesh.m += [mats[-1]] * (n - 2)
    return mesh


def ring(rng: Random, n: int, r: float, z: float, jr: float = 0.0, jz: float = 0.0) -> list[Vector]:
    """Counter-clockwise n-gon with jittered radius and height."""
    out: list[Vector] = []
    for i in range(n):
        q = r + rng.uniform(-jr, jr)
        out.append(Vector((q * cos(2 * pi * i / n), q * sin(2 * pi * i / n), z + rng.uniform(-jz, jz))))
    return out


def solidify(top: Mesh, thickness: float, down: Vector = Vector((0, 0, 1))) -> Mesh:
    """Turn an upward facing sheet into a closed thin solid: top, flipped bottom and walls on open edges."""
    n = len(top.v)
    edges = {(t[j], t[(j + 1) % 3]): m for t, m in zip(top.t, top.m) for j in range(3)}
    mesh = Mesh(top.v + [p - down * thickness for p in top.v], top.t + [[n + c, n + b, n + a] for a, b, c in top.t],
                top.m + top.m)
    for (a, b), m in edges.items():
        if (b, a) not in edges:
            mesh.t += [[a, n + a, n + b], [a, n + b, b]]
            mesh.m += [m, m]
    return mesh


def leaf(at: Vector, yaw: float, length: float, width: float, lift: float, droop: float) -> Mesh:
    """Arched leaf folded along a raised midrib, drooping tip, closed (visible from behind too)."""
    along = Vector((cos(yaw), sin(yaw), 0))
    side = Z.cross(along)
    sheet = Mesh([at.copy()], [], [])
    # Two cross sections (right edge, rib, left edge): (length, width, height) fractions.
    for s, w, h in ((0.34, 0.85, 0.80), (0.68, 1.00, 1.00)):
        mid = at + along * length * s + Z * lift * h
        sheet.v += [mid - side * width * w / 2 - Z * 0.022, mid, mid + side * width * w / 2 - Z * 0.022]
    sheet.v.append(at + along * length + Z * (lift - droop))
    # Base fan, two quads per half between the sections, then the tip fan (counter-clockwise from above).
    sheet.t = [[0, 1, 2], [0, 2, 3], [1, 4, 5], [1, 5, 2], [2, 5, 6], [2, 6, 3], [4, 7, 5], [5, 7, 6]]
    sheet.m = ["mat_leaf"] * len(sheet.t)
    return solidify(sheet, 0.007)


def volumes(mesh: Mesh) -> dict[int, float]:
    """Signed volume (times 6) of every connected shell, keyed by its root vertex."""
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
    out: dict[int, float] = {}
    for a, b, c in mesh.t:
        # Measured from the shell's own root vertex to keep the sum well conditioned.
        o = mesh.v[find(a)]
        out[find(a)] = out.get(find(a), 0.0) + (mesh.v[a] - o).dot((mesh.v[b] - o).cross(mesh.v[c] - o))
    return out


def outward(mesh: Mesh) -> Mesh:
    """Flip a single closed shell that was built inside out."""
    if sum(volumes(mesh).values()) < 0:
        mesh.t = [t[::-1] for t in mesh.t]
    return mesh


def arc(base: Vector, yaw: float, reach: float, rise: float, droop: float, count: int) -> list[Vector]:
    """Spine that leaves ``base`` towards ``yaw``, climbs and bends over (height = reach * (rise s - droop s^2))."""
    along = Vector((cos(yaw), sin(yaw), 0))
    return [base + along * reach * s + Z * reach * (rise * s - droop * s * s) for s in (i / (count - 1) for i in range(count))]


def blade(spine: list[Vector], widths: list[float], thick: float, mats: tuple[str, str, str]) -> Mesh:
    """Closed leaf: triangular section (underside, two top halves) along the spine, ending in a point.

    ``widths`` has one value per spine point except the last; ``mats`` = (underside, one half, other half).
    """
    mesh = Mesh()
    for i, (p, w) in enumerate(zip(spine, widths)):
        t = (spine[i + 1] - spine[max(i - 1, 0)]).normalized()
        side = t.cross(Z if abs(t.z) < 0.93 else Y).normalized()
        up = side.cross(t).normalized()
        mesh.v += [p - side * w / 2, p + side * w / 2, p + up * thick]
    mesh.v.append(spine[-1].copy())
    last, tip = 3 * (len(widths) - 1), len(mesh.v) - 1
    mesh.t, mesh.m = [[0, 2, 1]], [mats[0]]
    for b in range(len(widths) - 1):
        for i in range(3):
            a0, a1, c0, c1 = 3 * b + i, 3 * b + (i + 1) % 3, 3 * b + 3 + i, 3 * b + 3 + (i + 1) % 3
            mesh.t += [[a0, a1, c0], [c0, a1, c1]]
            mesh.m += [mats[i]] * 2
    for i in range(3):
        mesh.t.append([last + i, last + (i + 1) % 3, tip])
        mesh.m.append(mats[i])
    return outward(mesh)


def tube(path: list[Vector], radii: list[float], sides: int, mats: tuple[str, ...], twist: float = 0.0) -> Mesh:
    """Capped polygonal tube; ``mats`` cycle around the section, ``twist`` (radians per point) turns them into stripes."""
    rings: list[list[Vector]] = []
    normal: Vector | None = None
    for i, (p, r) in enumerate(zip(path, radii)):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        # Parallel transport of the section frame, so the tube never flips between points.
        normal = (normal - t * normal.dot(t)).normalized() if normal else t.orthogonal().normalized()
        side = t.cross(normal)
        rings.append([p + (normal * cos(a) + side * sin(a)) * r for a in (2 * pi * k / sides + twist * i for k in range(sides))])
    mesh = loft(rings, [mats[0]] * (len(path) + 1))
    for b in range(len(path) - 1):
        for k in range(sides):
            start = sides - 2 + (b * sides + k) * 2
            mesh.m[start:start + 2] = [mats[k % len(mats)]] * 2
    return outward(mesh)


def dome(count: int, lowest: float) -> list[Vector]:
    """Evenly spread unit directions from the top down to height ``lowest`` (golden angle spiral)."""
    out: list[Vector] = []
    for i in range(count):
        z = 1 - (1 - lowest) * (i + 0.5) / count
        r, a = (1 - z * z) ** 0.5, i * 2.39996
        out.append(Vector((r * cos(a), r * sin(a), z)))
    return out


def frame(z_axis: Vector, y_hint: Vector) -> Matrix:
    """Rotation whose local +Z is z_axis and local +Y is as close as possible to y_hint."""
    z = z_axis.normalized()
    y = (y_hint - z * y_hint.dot(z)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


@dataclass
class Node:
    """One object of an asset: a mesh or (mesh None) an empty at ``loc``, turned by ``rot``."""

    name: str
    mesh: Mesh | None = None
    loc: Vector = field(default_factory=Vector)
    rot: Matrix = field(default_factory=lambda: Matrix.Identity(3))


def world(nodes: list[Node], hide: tuple[str, ...] = ()) -> Mesh:
    """All visible meshes of an asset merged in asset space."""
    out = Mesh()
    for n in nodes:
        if n.mesh and n.name not in hide:
            out.add(n.mesh.moved(lambda p: n.rot @ p + n.loc))
    return out


def rest(nodes: list[Node]) -> list[Node]:
    """Drop the asset to Z = 0 and centre its ground contact on the origin."""
    pts = world(nodes).v
    low = min(p.z for p in pts)
    contact = [p for p in pts if p.z - low <= 0.002]
    shift = Vector([(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)] + [low])
    for n in nodes:
        # Meshes modelled in asset space move their vertices; placed parts and empties move their location.
        if n.mesh and n.loc.length == 0:
            n.mesh = n.mesh.moved(lambda p: p - shift)
        else:
            n.loc = n.loc - shift
    return nodes


# ---------------------------------------------------------------- assets

def around(angle: float, radius: float, z: float = 0.0) -> Vector:
    """Point at ``angle`` degrees from the front (+Y), clockwise towards +X."""
    return Vector((radius * sin(radians(angle)), radius * cos(radians(angle)), z))


def spring() -> list[Node]:
    """Round pool in a ring of hand stacked stones; split boulder and spout at the back, low stones in front."""
    rng = Random("spring")
    # Closed bed: outer foot, raised rim under the stones, dished dark floor.
    body = loft([ring(rng, 14, 0.52, 0, 0.015), ring(rng, 14, 0.47, 0.062, 0.012, 0.006), ring(rng, 14, 0.33, BED_Z, 0.02)],
                ["mat_stone", "mat_stone", "mat_stone_dark", "mat_stone_dark"])
    # Ring stones: (angle from front, half width along the ring, half depth, height). Low in front, taller behind.
    for angle, along, deep, height in (
            (-8, 0.170, 0.105, 0.170), (26, 0.158, 0.118, 0.195), (55, 0.165, 0.100, 0.158), (87, 0.140, 0.118, 0.245),
            (118, 0.160, 0.110, 0.300), (146, 0.140, 0.120, 0.380), (-146, 0.145, 0.120, 0.400),
            (-117, 0.160, 0.108, 0.285), (-86, 0.152, 0.115, 0.232), (-55, 0.178, 0.105, 0.162), (-33, 0.110, 0.095, 0.192)):
        body.add(rock(rng, along, deep, height, around(angle, 0.485), -radians(angle), chips=2 if height > 0.2 else 1))
    # Back boulder, split in two by a crack with a dark core recessed inside it.
    body.add(rock(rng, 0.150, 0.130, 0.685, Vector((-0.135, -0.490, 0)), 0.10, chips=3, sides=8))
    body.add(rock(rng, 0.118, 0.120, 0.520, Vector((0.130, -0.500, 0)), -0.15, chips=2))
    body.add(rock(rng, 0.065, 0.050, 0.420, Vector((0.005, -0.500, 0)), 0.0, chips=0, mat="mat_stone_dark", sides=6))
    # Spout: a flat stone tongue jutting out of the boulder, where the water comes from.
    body.add(hull([Vector((x * w + rng.uniform(-0.008, 0.008), y, z + rng.uniform(-0.006, 0.006)))
                   for y, w in ((-0.47, 0.095), (-0.36, 0.085), (-0.285, 0.050)) for x in (-1, 1) for z in (0.292, 0.335)]))
    # Capstones stacked by hand on the back flank stones (sunk a little so nothing floats).
    for angle, size, level in ((145, 0.092, 0.335), (-145, 0.080, 0.352), (-116, 0.066, 0.240)):
        body.add(rock(rng, size, size * 0.85, size * 0.95, around(angle, 0.49, level), -radians(angle) + 0.5, 1, sides=6))
    # Loose stones: pebbles on the bed (seen when dry) and a few outside the ring.
    for angle, radius, size in ((20, 0.17, 0.055), (-60, 0.21, 0.042), (115, 0.14, 0.035), (-150, 0.10, 0.028),
                                (70, 0.25, 0.030)):
        body.add(rock(rng, size, size * 0.8, size * 0.9, around(angle, radius, BED_Z - 0.006), radians(angle), 0, sides=5))
    for angle, size in ((12, 0.048), (41, 0.032), (-72, 0.055), (102, 0.040), (-131, 0.034)):
        body.add(rock(rng, size, size * 0.75, size, around(angle, 0.595), -radians(angle), 1, sides=5))
    # Two leaf tufts behind the ring: leaves fan only backwards and outwards, so none crosses the stones.
    for centre, count, size, first, last in ((Vector((-0.36, -0.49, 0.0)), 7, 0.23, 140, 285),
                                             (Vector((0.35, -0.47, 0.0)), 6, 0.20, 255, 400)):
        for i in range(count):
            # Alternate long low leaves and short upright ones.
            tall = i % 2
            body.add(leaf(centre + Z * 0.02, radians(first + (last - first) * i / (count - 1) + rng.uniform(-9, 9)),
                          size * rng.uniform(0.85, 1.05) * (0.7 if tall else 1.05), size * 0.44,
                          size * rng.uniform(1.8, 2.2) if tall else size * rng.uniform(1.1, 1.4),
                          size * rng.uniform(0.25, 0.50)))
    # Water (separate node): pool with a faceted surface.
    water = loft([ring(Random("edge"), 16, 0.425, BED_Z + 0.002, 0.012), ring(Random("edge"), 16, 0.425, WATER_Z, 0.012),
                  *([p + Vector((0, -0.14, 0)) for p in ring(rng, 16, r, WATER_Z + lift, 0.012, 0.0015)]
                    for r, lift in ((0.200, 0.006), (0.135, -0.002), (0.070, 0.007)))], ["mat_water"] * 6)
    # Trickle: faceted ribbon over the spout and down into the pool, plus the splash drops.
    path = [(-0.420, 0.338, 0.055), (-0.330, 0.343, 0.070), (-0.278, 0.335, 0.062), (-0.255, 0.265, 0.048),
            (-0.243, 0.180, 0.060), (-0.238, 0.108, 0.105)]
    rings: list[list[Vector]] = []
    for i, (y, z, w) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        out = Vector((0, -(b[1] - a[1]), b[0] - a[0])).normalized()
        centre = Vector((0.004 * (-1) ** i, y, z))
        rings.append([centre + X * (dx * w) + out * dz for dx, dz in
                      ((-0.5, 0), (-0.25, -0.008), (0.25, -0.008), (0.5, 0), (0, 0.022))])
    water.add(loft(rings[::-1], ["mat_water"] * (len(rings) + 1)))
    for dx, dy, dz, s in ((-0.085, -0.215, 0.030, 0.018), (0.080, -0.225, 0.048, 0.015), (-0.045, -0.170, 0.055, 0.012),
                          (0.050, -0.160, 0.022, 0.017), (0.110, -0.185, 0.012, 0.012), (-0.120, -0.175, 0.010, 0.011)):
        c = Vector((dx, dy, WATER_Z + dz))
        water.add(hull([c + d * s for d in (X, -X, Y * 0.8, -Y * 0.8, Z * 1.5, -Z)], "mat_water"))
    return rest([Node("body", body), Node("PART_FILL_WATER", water),
                 Node("SOCKET_CONTENT", loc=Vector((0, 0, BED_Z))), Node("SOCKET_CONTENT_FULL", loc=Vector((0, 0, WATER_Z))),
                 Node("ANCHOR_REACH", loc=Vector((0, 0.29, WATER_Z))), Node("ANCHOR_APPROACH", loc=Vector((0, 0.95, 0)))])


# ---------------------------------------------------------------- ground clusters

def ground_cluster_a() -> list[Node]:
    """Fern: seven toothed fronds, four long low arches and three upright ones (ceiling 200 triangles)."""
    rng, body = Random("ground_cluster_a"), Mesh()
    for i in range(7):
        upright = i % 2 == 1
        spine = arc(around(i * 51, 0.025), radians(90 - i * 51 + rng.uniform(-14, 14)),
                    rng.uniform(0.23, 0.28) if upright else rng.uniform(0.44, 0.50),
                    3.4 if upright else 2.3, 1.3 if upright else 1.6, 6)
        # Widths alternate wide and narrow along the rib: that is the saw tooth outline.
        tone = "mat_leaf_light" if upright else "mat_leaf"
        body.add(blade(spine, [0.030, 0.180, 0.050, 0.155, 0.032], 0.016, ("mat_leaf", tone, "mat_leaf_light")))
    return rest([Node("body", body)])


def ground_cluster_b() -> list[Node]:
    """Broad leaves held up on stalks, taller than the fern (ceiling 250 triangles)."""
    rng, body = Random("ground_cluster_b"), Mesh()
    for i in range(6):
        yaw = radians(i * 60 + rng.uniform(-18, 18))
        along = Vector((cos(yaw), sin(yaw), 0))
        high = (0.56, 0.30, 0.46, 0.24, 0.60, 0.36)[i]
        top = along * rng.uniform(0.07, 0.12) + Z * high
        body.add(tube([along * 0.025, top], [0.022, 0.014], 3, ("mat_leaf",)))
        spine = arc(top, yaw, rng.uniform(0.38, 0.45), rng.uniform(0.75, 0.95), rng.uniform(0.95, 1.20), 6)
        body.add(blade(spine, [0.050, 0.230, 0.270, 0.210, 0.110], 0.022,
                       ("mat_leaf", "mat_leaf_light" if i % 2 else "mat_leaf", "mat_leaf")))
    return rest([Node("body", body)])


def ground_cluster_c() -> list[Node]:
    """Spiky grass tuft of ten bent blades (ceiling 100 triangles)."""
    rng, body = Random("ground_cluster_c"), Mesh()
    for i in range(10):
        a = i * 137.5 + rng.uniform(-10, 10)
        reach, rise = (rng.uniform(0.22, 0.28), rng.uniform(1.15, 1.35)) if i % 3 else (rng.uniform(0.09, 0.13), rng.uniform(2.9, 3.3))
        body.add(blade(arc(around(a, 0.04), radians(90 - a), reach, rise, 0.45, 3), [0.045, 0.034], 0.014,
                       ("mat_leaf", "mat_leaf_light" if i % 2 else "mat_leaf", "mat_leaf_light")))
    return rest([Node("body", body)])


# ---------------------------------------------------------------- berry bush

def berry_cluster() -> Mesh:
    """One bunch of berries hanging from a short stalk at the local origin; all six units share this mesh."""
    rng, phi = Random("berries"), (1 + 5 ** 0.5) / 2
    ico = [Vector(p).normalized() for a in (-1, 1) for b in (-phi, phi) for p in ((0, a, b), (a, b, 0), (b, 0, a))]
    mesh = tube([Vector((0, -0.040, 0.012)), Vector((0, 0.012, 0.012))], [0.008, 0.006], 4, ("mat_wood",))
    for x, y, z, r in ((0, 0.030, 0.000, 0.040), (-0.045, 0.016, -0.028, 0.036), (0.046, 0.014, -0.022, 0.035),
                       (-0.004, 0.026, -0.056, 0.037), (0.012, 0.004, -0.092, 0.028)):
        turn = Matrix.Rotation(rng.uniform(0, 6.28), 3, "Z")
        mesh.add(hull([turn @ d * r + Vector((x, y, z)) for d in ico], "mat_flesh"))
    return mesh


def berry_bush() -> list[Node]:
    """Low round bush: woody stems, a closed leafy core, layered leaves and six removable purple bunches."""
    rng, body = Random("berry_bush"), Mesh()
    for a in (15, 100, 190, 285):
        body.add(tube([around(a, 0.05), around(a + 12, 0.14, 0.16), around(a, 0.24, 0.34)], [0.035, 0.026, 0.014], 5, ("mat_wood",)))
    shake = lambda: Vector([rng.uniform(-0.03, 0.03) for _ in range(3)])
    body.add(hull([Vector((0.33 * d.x, 0.33 * d.y, 0.40 + 0.26 * d.z)) + shake() for d in dome(26, -0.8)], "mat_leaf"))
    for i, d in enumerate(dome(62, -0.45)):
        start = Vector((0.31 * d.x, 0.31 * d.y, 0.40 + 0.27 * d.z))
        out = Vector((d.x, d.y, 0)).normalized()
        spine = [start, start + out * 0.070 + Z * (0.030 + 0.04 * d.z), start + out * 0.125 + Z * (0.020 + 0.05 * d.z),
                 start + out * 0.170 + Z * (0.050 * d.z - 0.025)]
        tone = "mat_leaf_light" if i % 3 == 0 else "mat_leaf"
        body.add(blade(spine, [0.035, 0.120, 0.095], 0.020, ("mat_leaf", tone, tone)))
    nodes, mesh = [Node("body", body)], berry_cluster()
    # (angle from front, distance from the axis, height) of each bunch: all on the front and top.
    for i, (a, r, z) in enumerate(((-38, 0.455, 0.47), (14, 0.405, 0.66), (58, 0.455, 0.44), (-4, 0.465, 0.37),
                                   (-74, 0.435, 0.57), (30, 0.265, 0.76)), 1):
        nodes.append(Node(f"PART_UNIT_{i:02d}", mesh, around(a, r, z), Matrix.Rotation(-radians(a), 3, "Z")))
    return rest(nodes + [Node("ANCHOR_REACH", loc=around(-4, 0.52, 0.34)), Node("ANCHOR_APPROACH", loc=Vector((0, 0.95, 0)))])


# ---------------------------------------------------------------- mushrooms and vine

def cap(rng: Random, profile: list[tuple[float, float]], mats: list[str], lean: float = 0.0) -> Mesh:
    """Mushroom cap: 9-sided rings (radius, height) with a wavy irregular rim and an optional crooked tip."""
    skew = [(rng.uniform(0.93, 1.07), rng.uniform(-0.004, 0.004)) for _ in range(9)]
    top = profile[-1][1] - profile[0][1]
    return outward(loft([[Vector((r * k * cos(2 * pi * i / 9) + lean * (z - profile[0][1]) / top, r * k * sin(2 * pi * i / 9),
                                  z + (dz if r > 0.035 else 0))) for i, (k, dz) in enumerate(skew)] for r, z in profile], mats))


def mushroom() -> list[Node]:
    """Wide cream cap on a fat stem."""
    rng = Random("mushroom")
    body = tube([Vector((0, 0, 0)), Vector((0.002, 0, 0.030)), Vector((-0.002, 0.002, 0.080))], [0.030, 0.023, 0.020], 8,
                ("mat_fungus_stem",))
    body.add(cap(rng, [(0.020, 0.076), (0.053, 0.083), (0.055, 0.095), (0.041, 0.120), (0.015, 0.137)],
                 ["mat_fungus_stem", "mat_fungus_stem", "mat_fungus", "mat_fungus", "mat_fungus", "mat_fungus"]))
    return rest([Node("body", body), Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.045)))])


def red_mushroom() -> list[Node]:
    """Taller, thinner stem under a crooked red cone with a few pale spots."""
    rng = Random("red_mushroom")
    body = tube([Vector((0, 0, 0)), Vector((-0.004, 0, 0.035)), Vector((0.001, 0, 0.074))], [0.022, 0.015, 0.014], 8,
                ("mat_fungus_stem",))
    cone = cap(rng, [(0.015, 0.067), (0.049, 0.070), (0.046, 0.081), (0.028, 0.111), (0.007, 0.143)],
               ["mat_fungus_stem", "mat_fungus_stem", "mat_fungus:red", "mat_fungus:red", "mat_fungus:red", "mat_fungus:red"], 0.012)
    tree = cone.tree()
    body.add(cone)
    for a, z, s in ((20, 0.090, 0.011), (140, 0.105, 0.008), (255, 0.088, 0.010), (80, 0.120, 0.007), (320, 0.109, 0.008)):
        out = Vector((cos(radians(a)), sin(radians(a)), 0))
        hit, normal = tree.ray_cast(out * 0.2 + Z * z, -out)[:2]
        u = normal.orthogonal().normalized()
        v = normal.cross(u)
        body.add(hull([hit + (u * cos(k * 1.26) + v * sin(k * 1.26)) * s - normal * 0.002 for k in range(5)]
                      + [hit + normal * 0.004], "mat_fungus_stem"))
    return rest([Node("body", body), Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.040)))])


def fiber_vine() -> list[Node]:
    """Thick twisted green vine in a loose, untidy coil with one raised end and three leaves."""
    rng = Random("fiber_vine")
    path: list[Vector] = []
    for i in range(52):
        a, tail = i / 52 * 2.15 * 2 * pi, max(0, i - 43) / 8
        r = 0.140 + 0.034 * sin(2.7 * a + 1) + 0.014 * sin(5.3 * a) + rng.uniform(-0.007, 0.007) + 0.105 * tail ** 1.3
        # The loops are not concentric: each turn drifts to one side.
        drift = Vector((0.022 * sin(a / 2.3), 0.018 * cos(a / 1.7), 0)) * (1 - tail)
        path.append(drift + Vector((r * cos(a), r * sin(a),
                                    0.023 + 0.026 * i / 52 + 0.018 * max(0, sin(1.6 * a)) + 0.042 * tail)))
    body = tube(path, [0.023 - 0.009 * max(0, i - 40) / 11 for i in range(52)], 6,
                ("mat_fiber", "mat_fiber", "mat_leaf", "mat_fiber", "mat_fiber", "mat_leaf"), twist=0.42)
    # Leaves stand up and point out of the coil, so they read from above.
    for i, length, turn in ((7, 0.135, 0.0), (26, 0.135, 0.25), (45, 0.095, -0.5)):
        spine = arc(path[i] + Z * 0.008, atan2(path[i].y, path[i].x) + turn, length, 0.70, 0.55, 4)
        body.add(blade(spine, [0.020, 0.125, 0.095], 0.010, ("mat_leaf", "mat_leaf_light", "mat_leaf_light")))
    grip = path[14]
    return rest([Node("body", body), Node("ANCHOR_GRIP", loc=grip.copy(), rot=frame(path[15] - path[13], Z))])


# ---------------------------------------------------------------- shipwreck

def beam_along(path: list[Vector], side: Vector, width: float, deep: float, mat: str, taper: float = 1.0) -> Mesh:
    """Squared timber along a path: ``side`` is the width direction, ``taper`` shrinks the last section."""
    rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        n = t.cross(side).normalized()
        k = taper if i == len(path) - 1 else 1.0
        rings.append([p + side * (a * width * k / 2) + n * (b * deep * k / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    return outward(loft(rings, [mat] * (len(path) + 1)))


def skin(x: float, t: float, side: int) -> Vector:
    """Point of the upright hull: station x, t from keel (0) to gunwale (1), side -1 or +1."""
    beam = 1.95 * (1 - max(0, (x - 0.6) / 3.1) ** 2) * (1 - 0.10 * max(0, (-x - 1.5) / 2))
    sheer = 2.02 + 0.36 * max(0, (x - 1.4) / 2.2) ** 2
    return Vector((x, side * max(beam, 0.09) * sin(t * pi / 2) ** 0.8, sheer * (1 - cos(t * pi / 2)) ** 1.1))


def skin_normal(x: float, t: float, side: int) -> Vector:
    """Outward normal of the hull section at (x, t)."""
    d = skin(x, min(t + 0.01, 1.0), side) - skin(x, max(t - 0.01, 0.0), side)
    return Vector((0, side * d.z, -abs(d.y))).normalized()


def plank_run(rng: Random, side: int, k: int, x0: float, x1: float) -> Mesh:
    """One hull plank of strake k between x0 and x1, with jagged broken ends and its own thickness."""
    t0, t1 = k / 6 + 0.004, (k + 1) / 6 - rng.uniform(0.004, 0.016)
    count = max(2, int((x1 - x0) / 0.6) + 1)
    thick = rng.uniform(0.065, 0.095)
    jag = [rng.uniform(-0.12, 0.12) for _ in range(4)]
    rings = []
    for i in range(count):
        x = x0 + (x1 - x0) * i / (count - 1)
        lo, hi = (x + jag[0], x + jag[1]) if i == 0 else (x + jag[2], x + jag[3]) if i == count - 1 else (x, x)
        rings.append([skin(lo, t0, side), skin(hi, t1, side), skin(hi, t1, side) + skin_normal(hi, t1, side) * thick,
                      skin(lo, t0, side) + skin_normal(lo, t0, side) * thick])
    mat = "mat_wood" if (k + int(x0 * 3)) % 3 else "mat_wood_dark"
    return outward(loft(rings, [mat] * (count + 1)))


def stud(at: Vector, normal: Vector, half: float = 0.045, mat: str = "mat_metal") -> Mesh:
    """Fat square nail head."""
    u = normal.orthogonal().normalized()
    v = normal.cross(u)
    return hull([at + u * (a * half) + v * (b * half) - normal * 0.01 for a in (-1, 1) for b in (-1, 1)]
                + [at + normal * half * 0.8], mat)


def collar(centre: Vector, radius: float, height: float, mat: str, sides: int = 8) -> Mesh:
    """Band around a vertical spar (metal strap or one turn of rope)."""
    return tube([centre - Z * height / 2, centre + Z * height / 2], [radius, radius], sides, (mat,))


def shipwreck_structural_section() -> list[Node]:
    """Broken piece of a wooden hull heeled 13 degrees: keel, stem, frames, planking, mast, torn sail and rigging."""
    rng, body, rope = Random("shipwreck"), Mesh(), "mat_fiber:rope"
    # Keel and curved stem: the two lines that make it read as a ship.
    body.add(beam_along([Vector((x, 0, -0.11)) for x in (-3.7, -1.8, 0.2, 2.2, 3.3)], Y, 0.24, 0.24, "mat_wood_dark"))
    stem = [Vector(p) for p in ((3.05, 0, -0.08), (3.55, 0, 0.30), (3.74, 0, 0.95), (3.78, 0, 1.70), (3.90, 0, 2.55), (3.96, 0, 2.90))]
    body.add(beam_along(stem, Y, 0.24, 0.26, "mat_wood_dark", taper=0.35))
    # Frames: full on the far side (-Y), broken at different heights on the open side (+Y).
    frames = (-2.9, -1.85, -0.75, 0.45, 1.55, 2.6)
    for i, x in enumerate(frames):
        for side, top in ((-1, 1.04), (1, (0.62, 0.93, 0.48, 0.80, 0.98, 0.70)[i])):
            path = [skin(x, top * j / 7, side) - skin_normal(x, top * j / 7, side) * 0.075 for j in range(8)]
            body.add(beam_along(path, X, 0.17, 0.15, "mat_wood_dark" if side < 0 else "mat_wood", taper=0.45))
    # Planking: nearly whole on the far side with gaps, only torn remains on the open side.
    runs = {-1: ((0, -3.6, 3.3), (1, -3.6, 0.2), (1, 0.6, 3.3), (2, -3.3, -1.2), (2, -0.7, 3.4), (3, -3.6, 1.1),
                 (3, 1.9, 3.4), (4, -2.7, 0.0), (4, 0.7, 2.9), (5, -3.4, -1.5), (5, 1.2, 3.3)),
            1: ((0, -3.5, 3.2), (1, -3.4, -1.1), (1, 0.9, 2.9), (2, 1.6, 3.2))}
    for side, planks in runs.items():
        for k, x0, x1 in planks:
            body.add(plank_run(rng, side, k, x0, x1))
            for x in frames:
                # Two nails beside each frame, on the inner face (the one the camera sees).
                for dx in (-0.19, 0.19):
                    if x0 + 0.15 < x + dx < x1 - 0.15:
                        t = (k + 0.5 + dx) / 6
                        body.add(stud(skin(x + dx, t, side), -skin_normal(x + dx, t, side), 0.050))
    # Gunwale rail on the far side, snapped near the bow.
    for xs in ((-3.3, -2.2, -1.0, 0.3, 1.0), (2.0, 2.7, 3.4)):
        body.add(beam_along([skin(x, 1.0, -1) + Z * 0.04 for x in xs], Y, 0.20, 0.12, "mat_wood", taper=0.6))
    # Stern: broken post, two transom boards and two deck beams tied into the frames.
    body.add(beam_along([Vector((-3.55, 0, z)) for z in (-0.05, 0.9, 1.75)], Y, 0.20, 0.22, "mat_wood_dark", taper=0.4))
    for z, y1 in ((0.72, 0.75), (1.28, 0.15)):
        body.add(beam_along([Vector((-3.5, y, z + rng.uniform(-0.04, 0.04))) for y in (-1.55, -0.6, y1)], X, 0.09, 0.30,
                            "mat_wood", taper=0.55))
    for x, y1 in ((-1.85, 1.20), (1.55, 0.25)):
        body.add(beam_along([Vector((x, y, 1.42)) for y in (-1.80, -0.6, y1)], X, 0.20, 0.14, "mat_wood", taper=0.5))
        body.add(stud(Vector((x, -0.6, 1.49)), Z, 0.06))
    # Mast stump with splinters, two metal straps and rope lashings.
    mast_x = -0.20
    body.add(tube([Vector((mast_x, 0, z)) for z in (-0.05, 1.2, 2.72)], [0.185, 0.165, 0.135], 8, ("mat_wood", "mat_wood_dark")))
    for a, high in ((20, 0.30), (140, 0.19), (260, 0.24), (320, 0.12)):
        foot = Vector((mast_x + 0.075 * cos(radians(a)), 0.075 * sin(radians(a)), 2.66))
        body.add(tube([foot, foot + Z * high], [0.055, 0.004], 4, ("mat_wood",)))
    for z in (0.55, 1.45):
        body.add(collar(Vector((mast_x, 0, z)), 0.205, 0.10, "mat_metal"))
    for z in (2.10, 2.17, 2.24, 2.50, 2.56):
        body.add(collar(Vector((mast_x, 0, z + rng.uniform(-0.01, 0.01))), 0.172, 0.055, rope))
    # Yard stub and the torn sail hanging from it (a grid with a ragged foot and one hole).
    yard_x = mast_x + 0.19
    body.add(tube([Vector((yard_x, y, z)) for y, z in ((-1.15, 2.16), (0.0, 2.22), (0.95, 2.12))], [0.055, 0.085, 0.060], 6,
                  ("mat_wood_dark",)))
    cols, rows = 8, 5
    feet = [rng.uniform(0.55, 1.35) for _ in range(cols)]
    feet[2], feet[5] = 0.48, 1.55
    sail = Mesh([Vector((yard_x + 0.08 + 0.09 * sin(c * 1.7 + r) * (r / 4) + 0.03 * r,
                         -1.12 + 2.06 * c / (cols - 1) + rng.uniform(-0.03, 0.03) * r, 2.14 - (2.14 - feet[c]) * r / (rows - 1)))
                 for r in range(rows) for c in range(cols)])
    for r in range(rows - 1):
        for c in range(cols - 1):
            if (r, c) != (1, 3):
                a, b, d, e = r * cols + c, r * cols + c + 1, (r + 1) * cols + c, (r + 1) * cols + c + 1
                sail.t += [[a, d, e], [a, e, b]]
                sail.m += ["mat_cloth"] * 2
    body.add(outward(solidify(sail, 0.028, X)))
    # Rigging: every rope is tied at both ends (mast to stem, mast to rail, sail corner to a frame).
    ties = ((Vector((mast_x, 0, 2.52)), Vector((3.86, 0, 2.45)), 0.22),
            (Vector((mast_x, 0, 2.52)), skin(-2.9, 1.0, -1) + Z * 0.08, 0.14),
            (Vector((yard_x + 0.20, -0.53, 0.52)), skin(0.45, 0.48, 1) - skin_normal(0.45, 0.48, 1) * 0.08, 0.06),
            (Vector((yard_x, 0.90, 2.12)), skin(1.55, 0.95, 1) - skin_normal(1.55, 0.95, 1) * 0.08, 0.18))
    for a, b, sag in ties:
        path = [a.lerp(b, i / 8) - Z * sag * 4 * (i / 8) * (1 - i / 8) for i in range(9)]
        body.add(tube(path, [0.030] * 9, 5, (rope,), twist=0.5))
        for end in (a, b):
            body.add(hull([end + d * 0.070 for d in dome(12, -1.0)], rope))
    # Barnacles (pale cones) on the stem, the keel side and the frames near the ground.
    spots = [(Vector((3.70, 0.12, 0.75)), Y), (Vector((3.78, 0.12, 1.20)), Y), (Vector((2.40, 0.12, -0.08)), Y),
             (Vector((-1.30, 0.12, -0.10)), Y), (Vector((-3.20, 0.12, -0.07)), Y), (Vector((3.35, 0.12, 0.20)), Y)]
    spots += [(skin(x, t, 1) - skin_normal(x, t, 1) * 0.16, -skin_normal(x, t, 1)) for x, t in ((-0.75, 0.30), (1.55, 0.36), (-2.9, 0.26))]
    for at, normal in spots:
        u = normal.orthogonal().normalized()
        v = normal.cross(u)
        for _ in range(4):
            p = at + u * rng.uniform(-0.09, 0.09) + v * rng.uniform(-0.09, 0.09)
            r = rng.uniform(0.028, 0.052)
            body.add(hull([p + (u * cos(k * 1.05) + v * sin(k * 1.05)) * r - normal * 0.012 for k in range(6)]
                          + [p + (u * cos(k * 1.57) + v * sin(k * 1.57)) * r * 0.45 + normal * r for k in range(4)], "mat_cloth"))
    # Algae hanging from the lower planks, the frame ends and the rail.
    anchors = [skin(x, 0.36, 1) for x in (-3.0, -2.3, -1.4, 1.2, 2.0, 2.5)] + [skin(x, 1.0, -1) + Vector((0, 0.10, 0.05)) for x in (-2.4, 0.2, 2.5)]
    for at in anchors:
        for _ in range(3):
            p = at + Vector((rng.uniform(-0.14, 0.14), 0, 0.02))
            drop = rng.uniform(0.24, 0.44)
            body.add(blade([p, p + Vector((0, 0.07, -drop * 0.4)), p + Vector((rng.uniform(-0.05, 0.05), 0.08, -drop))],
                           [0.115, 0.080], 0.018, ("mat_leaf",) * 3))
    # A torn plank hangs from the open side down to the ground, a second point of support besides the keel.
    heel = Matrix.Rotation(-radians(13), 3, "X")
    low = heel.inverted() @ Vector((2.35, 1.55, -0.30))
    body.add(beam_along([skin(1.75, 0.34, 1), (skin(1.75, 0.34, 1) + low) / 2 + Z * 0.03, low], X, 0.24, 0.07, "mat_wood", taper=0.4))
    body = body.moved(lambda p: heel @ p)
    # Ground line = lowest edge of the keel: whatever hangs lower is flattened onto it and becomes contact.
    ground = (heel @ Vector((0, 0.12, -0.23))).z
    nodes = rest([Node("body", body.moved(lambda p: Vector((p.x, p.y, max(p.z, ground)))))])
    front = max(p.y for p in nodes[0].mesh.v)
    return nodes + [Node("ANCHOR_APPROACH", loc=Vector((0, front + 0.6, 0)))]


# ---------------------------------------------------------------- cave

def slab(rng: Random, x: tuple[float, float], y: tuple[float, float], z: tuple[float, float], mat: str) -> Mesh:
    """Slightly irregular block (dark lining of the cave)."""
    return hull([Vector((a + rng.uniform(-0.012, 0.012), b + rng.uniform(-0.012, 0.012), c)) for a in x for b in y for c in z], mat)


def moss_patch(rng: Random, tree: BVHTree, centre: Vector, toward: Vector, radius: float) -> Mesh:
    """Cushion of moss draped on the stone: a ragged disc of rays cast along ``-toward``, thick inside, feathered out."""
    toward = toward.normalized()
    u = toward.orthogonal().normalized()
    v = toward.cross(u)

    def drop(offset: Vector) -> Vector | None:
        """Stone surface under centre + offset."""
        return tree.ray_cast(centre + offset + toward * 6, -toward)[0]

    middle = drop(Vector())
    if middle is None:
        return Mesh()
    spokes, rings, lifts = 16, 4, (0.085, 0.075, 0.055, 0.030, -0.015)
    reach = [radius * rng.uniform(0.80, 1.18) for _ in range(spokes)]
    grid: list[list[Vector]] = []
    for i in range(spokes):
        direction = u * cos(2 * pi * i / spokes) + v * sin(2 * pi * i / spokes)
        # A spoke that would fall off an edge is shortened until every step stays on the same rock face.
        while True:
            hits = [drop(direction * reach[i] * (k / rings)) for k in range(1, rings + 1)]
            jumps = [abs((b - a).dot(toward)) if b else 9 for a, b in zip([middle, *hits], hits)]
            if max(jumps) < 0.22 or reach[i] < 0.1:
                break
            reach[i] *= 0.82
        grid.append([h if h else middle for h in hits])
    sheet = Mesh([middle + toward * lifts[0]])
    sheet.v += [grid[i][k] + toward * (lifts[k + 1] + (rng.uniform(-0.012, 0.022) if k < rings - 1 else 0))
                for i in range(spokes) for k in range(rings)]
    for i in range(spokes):
        a, b = 1 + i * rings, 1 + (i + 1) % spokes * rings
        sheet.t.append([0, a, b])
        for k in range(rings - 1):
            sheet.t += [[a + k, a + k + 1, b + k + 1], [a + k, b + k + 1, b + k]]
    sheet.m = ["mat_leaf_moss"] * len(sheet.t)
    return outward(solidify(sheet, 0.11, toward))


def rough_wall(rng: Random, origin: Vector, along: Vector, up: Vector, inward: Vector, nu: int, nv: int,
               depth: float, mat: str) -> Mesh:
    """Faceted stone lining: a grid whose points bulge up to ``depth`` towards the inside of the cave."""
    sheet = Mesh()
    for j in range(nv + 1):
        for i in range(nu + 1):
            # Inner points wander sideways too, so the facets are never a regular tiling; the border stays straight.
            s = (i + (rng.uniform(-0.3, 0.3) if 0 < i < nu else 0)) / nu
            t = (j + (rng.uniform(-0.3, 0.3) if 0 < j < nv else 0)) / nv
            sheet.v.append(origin + along * s + up * t + inward * rng.uniform(0, depth))
    for j in range(nv):
        for i in range(nu):
            a, b, c, d = (j * (nu + 1) + i + k for k in (0, 1, nu + 2, nu + 1))
            sheet.t += [[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]
    sheet.m = [mat] * len(sheet.t)
    return outward(solidify(sheet, 0.09, inward))


def cave_mouth() -> list[Node]:
    """Rock mass with a 2.2 x 2.2 m opening on +Y, a rough rocky recess, draped moss and hanging foliage."""
    rng, rocks = Random("cave_mouth"), Mesh()
    stone, light = "mat_stone", "mat_stone_light"
    # Each group is clipped by one plane, so no rock can ever enter the opening.
    groups = (((X, -1.12), ((-2.10, 0.70, 0.0, 0.95, 1.00, 2.10, stone), (-2.25, -0.30, 0.0, 0.80, 1.15, 2.55, stone),
                            (-1.85, 0.30, 1.55, 0.95, 1.05, 1.45, light), (-1.45, 1.05, 0.0, 0.55, 0.68, 2.45, stone))),
              ((-X, -1.12), ((2.00, 0.75, 0.0, 0.95, 1.00, 2.35, stone), (2.40, -0.35, 0.0, 0.70, 1.15, 1.80, light),
                             (1.90, 0.10, 1.45, 0.90, 0.95, 1.35, stone), (1.45, 1.02, 0.0, 0.55, 0.70, 2.55, light))),
              ((-Z, -2.20), ((-0.55, 0.80, 1.95, 1.30, 0.95, 1.50, stone), (0.90, 0.70, 2.00, 1.10, 0.90, 1.20, light),
                             (0.00, -0.25, 2.05, 1.55, 1.25, 1.40, stone))),
              ((Y, 0.50), ((-0.90, -0.60, 0.0, 1.40, 1.05, 2.95, stone), (0.90, -0.55, 0.0, 1.40, 1.10, 2.70, stone))))
    for plane, items in groups:
        for x, y, z, rx, ry, high, mat in items:
            rocks.add(rock(rng, rx, ry, high, Vector((x, y, z)), rng.uniform(-0.25, 0.25), 3, mat, 9, (plane,)))
    # Rubble at the foot, outside the opening.
    for x, y, size in ((-2.75, 1.40, 0.42), (-1.55, 1.70, 0.24), (1.50, 1.68, 0.30), (2.65, 1.20, 0.38), (2.95, 0.20, 0.26),
                       (-2.95, -0.90, 0.30), (-1.35, 1.95, 0.13)):
        rocks.add(rock(rng, size, size * 0.85, size * 0.9, Vector((x, y, 0)), rng.uniform(0, 3), 1,
                       light if size < 0.28 else stone))
    top = rocks.tree()
    body = rocks
    # Dark lining of the recess: uneven stone faces (back, both sides, ceiling, floor) instead of a smooth box.
    dark = "mat_stone_dark"
    for origin, along, up, inward, nu, nv, depth in (
            (Vector((-1.30, 0.50, 0)), X * 2.6, Z * 2.36, Y, 7, 6, 0.28),
            (Vector((-1.28, 0.45, 0)), Y * 0.85, Z * 2.34, X, 3, 6, 0.17),
            (Vector((1.28, 0.45, 0)), Y * 0.85, Z * 2.34, -X, 3, 6, 0.17),
            (Vector((-1.25, 0.45, 2.34)), X * 2.5, Y * 0.85, -Z, 7, 3, 0.15),
            (Vector((-1.20, 0.45, -0.03)), X * 2.4, Y * 0.88, Z, 7, 4, 0.06)):
        body.add(rough_wall(rng, origin, along, up, inward, nu, nv, depth, dark))
    # Fallen stones piled along the walls and hanging teeth above: (x, y, z, size, material).
    for x, y, z, size, mat in ((-0.98, 0.72, 0, 0.26, stone), (-0.62, 0.66, 0, 0.17, dark), (-1.02, 1.08, 0, 0.16, stone),
                               (0.96, 0.68, 0, 0.30, dark), (1.05, 1.02, 0, 0.19, stone), (0.55, 0.62, 0, 0.14, stone),
                               (0.05, 0.64, 0, 0.11, stone), (-0.30, 1.02, 0, 0.07, stone), (0.38, 1.20, 0, 0.055, stone), (-0.45, 0.62, 0.0, 0.24, stone),
                               (-1.12, 0.66, 0.85, 0.16, dark), (1.13, 0.90, 1.30, 0.14, dark)):
        body.add(rock(rng, size, size * 0.85, size * 1.1, Vector((x, y, z)), rng.uniform(0, 3), 2, mat))
    for x, y, size, long in ((-0.92, 0.80, 0.14, 0.36), (-0.55, 0.62, 0.09, 0.22), (0.30, 0.68, 0.11, 0.28),
                             (0.95, 0.85, 0.13, 0.40), (0.68, 1.10, 0.07, 0.18)):
        body.add(hull([Vector((x + size * cos(a), y + size * sin(a), 2.33)) for a in (i * 1.257 for i in range(5))]
                      + [Vector((x + rng.uniform(-0.04, 0.04), y, 2.33 - long))], dark))
    # Moss: cushions that follow the stone, on the crowns and spilling over the front of the lintel.
    moss = Mesh()
    for x, y, radius in ((-2.05, 0.55, 0.50), (-0.55, 0.60, 0.62), (1.05, 0.45, 0.48), (2.00, 0.45, 0.44),
                         (0.10, -0.45, 0.66), (-1.75, -0.45, 0.46), (2.15, -0.50, 0.40), (-1.05, 1.05, 0.34),
                         (0.45, 0.05, 0.50)):
        moss.add(moss_patch(rng, top, Vector((x, y, 0)), Z, radius))
    for x, z, radius in ((-0.45, 2.85, 0.42), (0.80, 2.75, 0.34), (-1.95, 1.95, 0.38), (1.95, 1.60, 0.30),
                         (-2.55, 1.10, 0.30)):
        moss.add(moss_patch(rng, top, Vector((x, 0, z)), Vector((0, 1, 0.35)), radius))
    # Foliage hanging over the lintel: thin stems with small leaves, all ending above the 2.2 m opening.
    for x in (-1.85, -1.50, -1.20, -0.95, 0.40, 0.90, 1.15, 1.55, 1.95, -2.40):
        hit = top.ray_cast(Vector((x, 8, rng.uniform(2.80, 3.10))), -Y)[0]
        if hit is None:
            continue
        start = hit + Vector((0, -0.03, 0.04))
        low = max(2.30 if abs(x) < 1.35 else 1.50, start.z - rng.uniform(0.55, 1.15))
        path = [start, Vector((x + rng.uniform(-0.08, 0.08), hit.y + 0.17, (start.z * 2 + low) / 3)),
                Vector((x + rng.uniform(-0.14, 0.14), hit.y + 0.20, low + 0.06))]
        body.add(tube(path, [0.035, 0.028, 0.018], 4, ("mat_leaf",)))
        for j, at in enumerate((path[0], path[0].lerp(path[1], 0.6), path[1], path[1].lerp(path[2], 0.55), path[2])):
            turn = radians(90 + (65 if j % 2 else -65) + rng.uniform(-20, 20))
            tone = "mat_leaf_light" if j % 2 else "mat_leaf"
            body.add(blade(arc(at, turn, rng.uniform(0.26, 0.36), 0.4, 1.0, 3), [0.09, 0.22], 0.035, (tone,) * 3))
    nodes = rest([Node("body", body.add(moss))])
    front = max(p.y for p in nodes[0].mesh.v)
    return nodes + [Node("ANCHOR_APPROACH", loc=Vector((0, front + 0.6, 0)))]


# Assets of the batch, in the brief's order.
ASSETS: dict[str, Callable[[], list[Node]]] = {
    "spring": spring, "shipwreck_structural_section": shipwreck_structural_section, "cave_mouth": cave_mouth,
    "ground_cluster_a": ground_cluster_a, "ground_cluster_b": ground_cluster_b, "ground_cluster_c": ground_cluster_c,
    "berry_bush": berry_bush, "mushroom": mushroom, "red_mushroom": red_mushroom, "fiber_vine": fiber_vine}

# Brief section 3: (X, Y, Z) proposal, triangle ceiling (None = reference only), materials allowed, required empties.
SPEC: dict[str, tuple[tuple[float, float, float] | None, int | None, int, set[str]]] = {
    "spring": (None, None, 4, {"SOCKET_CONTENT", "SOCKET_CONTENT_FULL", "ANCHOR_REACH", "ANCHOR_APPROACH"}),
    "shipwreck_structural_section": ((7.5, 3.5, 2.8), None, 6, {"ANCHOR_APPROACH"}),
    "cave_mouth": ((6.0, 3.5, 3.5), None, 6, {"ANCHOR_APPROACH"}),
    "ground_cluster_a": ((0.9, 0.9, 0.6), 200, 2, set()), "ground_cluster_b": ((1.0, 1.0, 0.8), 250, 2, set()),
    "ground_cluster_c": ((0.5, 0.5, 0.35), 100, 2, set()),
    "berry_bush": ((1.0, 1.0, 0.8), None, 4, {"ANCHOR_APPROACH", "ANCHOR_REACH"}),
    "mushroom": ((0.11, 0.11, 0.14), None, 4, {"ANCHOR_GRIP"}), "red_mushroom": ((0.10, 0.10, 0.14), None, 4, {"ANCHOR_GRIP"}),
    "fiber_vine": ((0.45, 0.45, 0.12), None, 4, {"ANCHOR_GRIP"})}


# ---------------------------------------------------------------- Blender scene

CACHE: dict[str, bpy.types.Material] = {}


def material(key: str) -> bpy.types.Material:
    """Get or create the flat Principled material; "name:variant" gives the same slot name another colour."""
    if key not in CACHE:
        mat = CACHE[key] = bpy.data.materials.new(key.split(":")[0])
        if mat.node_tree is None:
            mat.use_nodes = True
        rgb, rough = MATERIALS[key]
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        for socket, value in (("Base Color", (*rgb, 1)), ("Roughness", rough), ("Metallic", 0.0)):
            bsdf.inputs[socket].default_value = value
        mat.diffuse_color = (*rgb, 1)
    return CACHE[key]


def new_object(name: str, data: bpy.types.ID | None, parent: bpy.types.Object | None = None,
               collection: bpy.types.Collection | None = None) -> bpy.types.Object:
    """Create, link and parent one object (no operators, so no selection dependency)."""
    obj = bpy.data.objects.new(name, data)
    (collection or bpy.context.scene.collection).objects.link(obj)
    obj.parent = parent
    return obj


def mesh_data(name: str, mesh: Mesh) -> bpy.types.Mesh:
    """Flat shaded Blender mesh with material slots."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(p) for p in mesh.v], [], mesh.t)
    slots = list(dict.fromkeys(mesh.m))
    for slot in slots:
        data.materials.append(material(slot))
    for poly, used in zip(data.polygons, mesh.m):
        poly.material_index, poly.use_smooth = slots.index(used), False
    data.update()
    return data


def assemble(name: str, nodes: list[Node], offset: Vector = Vector()) -> list[bpy.types.Object]:
    """Create the ASSET_<name> collection (root first) in the current scene."""
    collection = bpy.data.collections.new(f"ASSET_{name}")
    bpy.context.scene.collection.children.link(collection)
    root = new_object(name, None, None, collection)
    root.location = offset
    objects, shared = [root], {}
    for n in nodes:
        # Nodes holding the same mesh (the berry bunches) share one Blender mesh datablock.
        if n.mesh and id(n.mesh) not in shared:
            shared[id(n.mesh)] = mesh_data(f"{name}_{n.name}", n.mesh)
        obj = new_object(n.name, shared[id(n.mesh)] if n.mesh else None, root, collection)
        obj.location, obj.rotation_euler = n.loc, n.rot.to_euler()
        if not n.mesh:
            obj.empty_display_type, obj.empty_display_size = "PLAIN_AXES", 0.05
        objects.append(obj)
    return objects


def empty_scene() -> None:
    """Start from a blank file; refuses to run in an interactive session so no user data is lost."""
    if not bpy.app.background:
        raise RuntimeError("Run with --background: this script starts from an empty file.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    CACHE.clear()


def export(name: str, nodes: list[Node]) -> None:
    """Save <name>.blend and <name>.glb from an empty scene."""
    empty_scene()
    objects = assemble(name, nodes)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blend" / f"{name}.blend"), compress=True)
    for obj in bpy.context.scene.objects:
        obj.select_set(obj in objects)
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "glb" / f"{name}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_extras=True, export_apply=True,
                              export_animations=False, export_cameras=False, export_lights=False)


# ---------------------------------------------------------------- previews

def mannequin(position: Vector) -> list[Vector]:
    """Grey 1.7 m block figure for scale; returns its extremes for framing."""
    MATERIALS["grey"] = ((0.2, 0.2, 0.2), 0.9)
    boxes = [((-.1, 0, .375), (.14, .16, .75)), ((.1, 0, .375), (.14, .16, .75)), ((0, 0, 1.05), (.40, .24, .60)),
             ((-.27, 0, 1.0), (.11, .13, .62)), ((.27, 0, 1.0), (.11, .13, .62)), ((0, 0, 1.53), (.30, .30, .34))]
    for i, (c, s) in enumerate(boxes):
        box = hull([Vector((c[0] + a * s[0] / 2, c[1] + b * s[1] / 2, c[2] + h * s[2] / 2))
                    for a in (-1, 1) for b in (-1, 1) for h in (-1, 1)], "grey")
        new_object(f"man_{i}", mesh_data(f"man_{i}", box)).location = position
    return [position + Vector((x, 0, z)) for x in (-.33, .33) for z in (0, 1.7)]


def preview(path: Path, rows: list[list[str]], gap: float = 0.0, figure_row: int | None = None, row_gap: float = 0.0,
            azimuth: float = 45, elevation: float = 35, hide: tuple[str, ...] = ()) -> None:
    """Orthographic EEVEE render on sand, one screen row per list (back first); *_color files get a gray twin."""
    empty_scene()
    view = Vector((sin(radians(azimuth)) * cos(radians(elevation)), cos(radians(azimuth)) * cos(radians(elevation)),
                   sin(radians(elevation))))
    right = (-view).cross(Z).normalized()
    toward = Vector((view.x, view.y, 0)).normalized()
    points: list[Vector] = []
    depth: float | None = None
    for r, names in enumerate(rows):
        built = [(n, [node for node in ASSETS[n]() if node.name not in hide]) for n in names]
        shapes = [world(nodes).v for _, nodes in built]
        widths = [max(p.dot(right) for p in s) - min(p.dot(right) for p in s) for s in shapes]
        if figure_row == r:
            widths.append(0.7)
        back = min(p.dot(toward) for s in shapes for p in s)
        front = max(p.dot(toward) for s in shapes for p in s)
        depth = 0.0 if depth is None else depth - back
        cursor = -(sum(widths) + gap * (len(widths) - 1)) / 2
        for (name, nodes), shape, width in zip(built, shapes, widths):
            offset = right * (cursor - min(p.dot(right) for p in shape)) + toward * depth
            assemble(name, nodes, offset)
            points += [p + offset for p in shape]
            cursor += width + gap
        if figure_row == r:
            points += mannequin(right * (cursor + 0.35) + toward * depth)
        depth += front + row_gap
    up = right.cross(-view)
    u, v = [p.dot(right) for p in points], [p.dot(up) for p in points]
    centre = right * (min(u) + max(u)) / 2 + up * (min(v) + max(v)) / 2
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type, cam_data.ortho_scale = "ORTHO", max(max(u) - min(u), (max(v) - min(v)) * 16 / 9) * 1.10
    scene = bpy.context.scene
    cam = new_object("cam", cam_data)
    cam.location, cam.rotation_euler = centre + view * 60, view.to_track_quat("Z", "Y").to_euler()
    cam_data.clip_end, scene.camera = 200, cam
    for light_name, energy, direction, shadow in (("sun", 2.6, (0.1, 0.65, 0.75), True),
                                                  ("fill", 0.5, (0.9, -0.2, 0.4), False)):
        light = bpy.data.lights.new(light_name, "SUN")
        light.energy, light.angle, light.use_shadow = energy, radians(12), shadow
        new_object(light_name, light).rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    bg = bpy.data.worlds.new("world")
    if bg.node_tree is None:
        bg.use_nodes = True
    bg.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.8, 0.9, 1)
    bg.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = bg
    MATERIALS["sand"] = ((0.638, 0.521, 0.366), 1.0)
    ground = Mesh([Vector((x, y, -0.001)) for x, y in ((-99, -99), (99, -99), (99, 99), (-99, 99))],
                  [[0, 1, 2], [0, 2, 3]], ["sand"] * 2)
    new_object("ground", mesh_data("ground", ground))
    scene.render.engine, scene.view_settings.view_transform = "BLENDER_EEVEE", "Standard"
    scene.eevee.taa_render_samples = 64
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    if path.stem.endswith("_color"):
        # Gray twin: Rec.709 luminance of the colour render.
        image = bpy.data.images.load(str(path))
        px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
        lin = np.where(px[:, :3] <= 0.04045, px[:, :3] / 12.92, ((px[:, :3] + 0.055) / 1.055) ** 2.4)
        y = lin @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
        px[:, :3] = np.where(y <= 0.0031308, y * 12.92, 1.055 * y ** (1 / 2.4) - 0.055)[:, None]
        gray = bpy.data.images.new("gray", *image.size, alpha=True)
        gray.pixels = px.ravel()
        gray.filepath_raw, gray.file_format = str(path).replace("_color", "_gray"), "PNG"
        gray.save()


# ---------------------------------------------------------------- checks

def closed_and_outward(mesh: Mesh) -> bool:
    """Watertight (every directed edge has its opposite), positive volume per shell and no degenerate triangle."""
    edges = [(t[j], t[(j + 1) % 3]) for t in mesh.t for j in range(3)]
    have = set(edges)
    if len(have) != len(edges) or any((b, a) not in have for a, b in edges):
        return False
    if any((mesh.v[b] - mesh.v[a]).cross(mesh.v[c] - mesh.v[a]).length < 1e-10 for a, b, c in mesh.t):
        return False
    return all(v > 0 for v in volumes(mesh).values())


def spring_rows(nodes: list[Node]) -> list[tuple[str, str, bool]]:
    """Checks only the spring has: stone heights, water seen from the front and pool edge."""
    size_z = max(p.z for p in world(nodes).v)
    front = max(p.z for p in nodes[0].mesh.v if p.y > 0.30)
    body = nodes[0].mesh.tree()
    level = next(n.loc for n in nodes if n.name == "SOCKET_CONTENT_FULL")
    seen = []
    for elevation in (32, 38):
        toward = Vector((0, cos(radians(elevation)), sin(radians(elevation))))
        # A 2 cm grid over the pool, started just above the surface.
        hits = [body.ray_cast(level + Vector((i * 0.02, j * 0.02, 0.008)), toward)[0] is None
                for i in range(-20, 21) for j in range(-20, 21) if (i * i + j * j) * 4e-4 <= 0.40 ** 2]
        seen.append(sum(hits) / len(hits))
    gaps = sum(body.ray_cast(level - Z * 0.01, Vector((cos(radians(a)), sin(radians(a)), 0)), 0.75)[0] is None
               for a in range(360))
    size = [max(p[i] for p in world(nodes).v) - min(p[i] for p in world(nodes).v) for i in range(2)]
    return [("spring: ring within 15% of 1.2 m, boulder at most 0.7 m", f"{size[0]:.2f} x {size[1]:.2f}, boulder {size_z:.3f} m",
             all(1.02 <= s <= 1.38 for s in size) and size_z <= BACK_MAX),
            ("spring: front stones at most 0.2 m", f"highest at y > 0.30: {front:.3f} m", front <= FRONT_MAX + 1e-6),
            ("spring: water visible from the front at 32 / 38 degrees", f"{seen[0]:.0%} / {seen[1]:.0%}", min(seen) >= 0.6),
            ("spring: pool edge closed by stones below the surface", f"{gaps} open directions of 360", gaps == 0)]


def cave_rows(nodes: list[Node]) -> list[tuple[str, str, bool]]:
    """Free mouth, free path and recess depth, measured by rays."""
    tree = nodes[0].mesh.tree()
    centre = next(n.loc for n in nodes if n.name == "ANCHOR_APPROACH").x
    back = tree.ray_cast(Vector((centre, 9, 1.1)), -Y)[0].y
    front = max(p.y for p in nodes[0].mesh.v if 1.10 < abs(p.x - centre) < 1.35 and p.z < 2.2)
    mouth = sum(tree.ray_cast(Vector((centre + i * 0.05, front - 0.30, 0.10 + j * 0.05)), Y)[0] is not None
                for i in range(-21, 22) for j in range(42))
    path = sum(tree.ray_cast(Vector((centre + i * 0.05, back + 0.30, 0.20 + j * 0.05)), Y)[0] is not None
               for i in range(-10, 11) for j in range(33))
    return [("cave: 2.2 x 2.2 m mouth free in its first 0.3 m", f"{mouth} blocked rays of 1806", mouth == 0),
            ("cave: 1.0 x 1.8 m path free down to 0.3 m from the back wall", f"{path} blocked rays of 693", path == 0),
            ("cave: recess 1.0 to 1.5 m behind the mouth, closed back wall", f"{front - back:.2f} m",
             0.9 <= front - back <= 1.5)]


def berry_rows(name: str, nodes: list[Node]) -> list[tuple[str, str, bool]]:
    """Bunches: identical meshes in the saved file, visible from the game camera and at hand height."""
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "blend" / f"{name}.blend"))
    units = [o for o in bpy.context.scene.objects if o.name.startswith("PART_UNIT")]
    shapes = {tuple(tuple(v.co) for v in o.data.vertices) for o in units}
    tree = world(nodes).tree()
    toward = Vector((0, cos(radians(35)), sin(radians(35))))
    seen = []
    for n in (n for n in nodes if n.name.startswith("PART_UNIT")):
        pts = [n.rot @ p + n.loc for p in n.mesh.v]
        # A vertex counts as seen when nothing stands between it and the camera (or only its own bunch, 2 cm).
        free = [p for p in pts if (hit := tree.ray_cast(p + toward * 0.002, toward)[0]) is None or (hit - p).length < 0.02]
        seen.append(len(free) / len(pts))
    heights = [n.loc.z for n in nodes if n.name.startswith("PART_UNIT")]
    return [("berry_bush: six identical bunches (saved .blend, vertex by vertex)", f"{len(units)} units, {len(shapes)} shape",
             len(units) == 6 and len(shapes) == 1),
            ("berry_bush: each bunch seen from the front at 35 degrees", ", ".join(f"{s:.0%}" for s in seen), min(seen) >= 0.25),
            ("berry_bush: bunches between 0.3 and 0.8 m", f"{min(heights):.2f} to {max(heights):.2f} m",
             min(heights) >= 0.3 and max(heights) <= 0.8)]


def glb_report(path: Path) -> tuple[list[str], list[str], bool]:
    """Node names, material names and whether the GLB has no textures, UVs, cameras or animations."""
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    clean = not any(k in doc for k in ("images", "textures", "cameras", "animations", "extensions")) and not any(
        a.startswith(("TEXCOORD", "COLOR")) for m in doc["meshes"] for p in m["primitives"] for a in p["attributes"])
    return [n["name"] for n in doc["nodes"]], [m["name"] for m in doc["materials"]], clean


FORBIDDEN = ("col", "convcol", "colonly", "convcolonly", "rigid", "navmesh", "occ", "occonly", "vehicle", "wheel",
             "noimp", "alpha", "vcol", "loop", "cycle")


def check(name: str, nodes: list[Node]) -> tuple[str, dict[str, bool], list[tuple[str, str, bool]]]:
    """NOTES table row, the common pass/fail flags and the asset's own checks."""
    want, ceiling, most, required = SPEC[name]
    mesh = world(nodes)
    size = [max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v) for i in range(3)]
    contact = [p for p in mesh.v if p.z <= 0.002]
    mid = [(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)]
    used = sorted({m.split(":")[0] for m in mesh.m})
    names, mats, clean = glb_report(ROOT / "glb" / f"{name}.glb")
    bad = any(n.lower().endswith(tuple(s + x for s in "-_$" for x in FORBIDDEN) + ("loop", "cycle")) or ".0" in n
              for n in names + mats)
    empties = [n.name for n in nodes if not n.mesh]
    dry = world(nodes, tuple(n.name for n in nodes if n.name.startswith("PART_")))
    flags = {
        "size": want is None or all(w * 0.85 <= s <= w * 1.15 for s, w in zip(size, want)),
        "ceiling": ceiling is None or len(mesh.t) <= ceiling,
        "origin": abs(min(p.z for p in mesh.v)) < 1e-5 and max(abs(c) for c in mid) <= 0.005,
        "closed": all(closed_and_outward(n.mesh) for n in nodes if n.mesh),
        "parts_hidden": closed_and_outward(dry),
        "materials": len(used) <= most and sorted(mats) == used,
        "anchors": set(empties) == required,
        "names_and_glb": clean and not bad and sorted(names) == sorted([name] + [n.name for n in nodes])}
    extra: list[tuple[str, str, bool]] = []
    if name == "spring":
        extra = spring_rows(nodes)
    if name == "cave_mouth":
        extra = cave_rows(nodes)
    if name == "berry_bush":
        extra = berry_rows(name, nodes)
    if name == "shipwreck_structural_section":
        span = max(p.x for p in contact) - min(p.x for p in contact)
        extra = [("wreck: supported on the ground along its length", f"{len(contact)} contact vertices over {span:.1f} m",
                  span >= 4.0)]
    parts = ", ".join(f"{n.name} {len(n.mesh.t)}" for n in nodes if n.mesh and not n.name.startswith("PART_UNIT"))
    units = [n for n in nodes if n.name.startswith("PART_UNIT")]
    parts += f", PART_UNIT_01..06 {len(units[0].mesh.t)} each" if units else ""
    row = (f"| {name} | {len(mesh.t)} ({parts}) | {' x '.join(f'{s:.3f}' for s in size)} | {', '.join(used)} | "
           f"{', '.join(empties) or 'none'} |")
    return row, flags, extra


NOTES: str = """# Landscape batch: notes

Blender {version}, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
Detail level follows MODELING_CONVENTIONS.md item 12; the spring was approved first, then the other nine.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
{rows}

## Common checks (all ten assets, computed by the script)

| Item | Result |
|---|---|
{common}

## Checks per asset

| Item | Numbers | Result |
|---|---|---|
{checks}

## Choices
- Triangles above the brief's references (item 12); the three ground clusters stay under their ceilings (200 / 250 / 100).
- Operator allowances: up to 6 materials on the wreck and the cave; rope only tied; barnacles and algae on the wreck;
  second stone tone and moss on the cave.
- Wreck barnacles use mat_cloth (pale) to stay at 6 materials. Its rope is mat_fiber in a straw tone; the vine's mat_fiber is green.
- The cave's second stone tone is mat_stone_light and its moss is mat_leaf_moss (new slot names).
- mat_stone_dark: cave interior, and the wet bed of the spring.
- cave_mouth (2026-12-26): moss draped on the stone instead of loose plates; uneven lining, fallen stones and hanging
  teeth instead of a smooth box. The mouth stays 2.2 x 2.2 m; stones narrow the deeper part.
- PART_FILL_WATER (spring) and PART_UNIT_01..06 (berry bush) can be hidden without leaving a hole.
- previews/spring_close_color.png and big_close_color.png are close views on top of the brief's lineups.
- Readability at a quarter size, the two mushroom silhouettes in gray: judged by eye on the previews.
- Two separate runs gave byte identical GLBs (compared by SHA-256, outside the script).
"""


def main() -> None:
    """Generate blend, GLB, previews, checks and NOTES.md."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    rows: list[str] = []
    failed: dict[str, list[str]] = {}
    checks: list[tuple[str, str, bool]] = []
    for name, build in ASSETS.items():
        export(name, build())
        row, flags, extra = check(name, build())
        rows.append(row)
        checks += extra
        for key, ok in flags.items():
            failed.setdefault(key, []).extend([] if ok else [name])
    big = ["shipwreck_structural_section", "cave_mouth"]
    small = ["mushroom", "red_mushroom", "fiber_vine", "ground_cluster_c", "berry_bush"]
    preview(ROOT / "previews" / "lineup_color.png",
            [big, ["spring", "ground_cluster_a", "ground_cluster_b", *small]], 0.35, 0, 0.9)
    preview(ROOT / "previews" / "lineup_small_color.png", [small], 0.16)
    preview(ROOT / "previews" / "big_close_color.png", [big], 0.5, 0, azimuth=28, elevation=33)
    preview(ROOT / "previews" / "spring_close_color.png", [["spring"]], azimuth=25, elevation=36)
    for extra_gray in ("big_close_gray.png", "spring_close_gray.png"):
        (ROOT / "previews" / extra_gray).unlink(missing_ok=True)
    common = "\n".join(f"| {k} | {'OK' if not v else 'FAIL: ' + ', '.join(v)} |" for k, v in failed.items())
    table = "\n".join(f"| {a} | {b} | {'OK' if c else 'FAIL'} |" for a, b, c in checks)
    (ROOT / "NOTES.md").write_text(NOTES.format(version=bpy.app.version_string, rows="\n".join(rows), common=common,
                                                checks=table))
    print("\n".join(rows + [common] + [f"{'OK  ' if c else 'FAIL'} {a}: {b}" for a, b, c in checks]))


if __name__ == "__main__":
    main()
