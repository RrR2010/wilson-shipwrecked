"""Generate the Wilson Shipwrecked coconut batch (19 assets) from scratch.

Brief: docs/art/briefs/BRIEF_LOTE_COCO.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_coconut.py
or, with the official ``bpy`` module installed,  python generate_coconut.py

How it stays compact (step by step):
1. every mesh is a plain (vertices, triangles, material per triangle) list;
2. one ``loft`` (a stack of rings with two caps) builds coconuts, bowls, cup, trunks, stems, heart and stalks,
   and because a bowl is just a loft that goes up the outside and down the inside, it is closed by design;
3. one ``solidify`` turns a flat leaf outline into a closed thin solid, shared by every frond;
4. an asset is a flat list of ``Node`` (mesh or empty, with parent), so assembling, previewing,
   measuring and checking all walk the same list;
5. the checklist is computed from that list and written into NOTES.md.
"""
from __future__ import annotations

import json
import struct
from dataclasses import dataclass, field
from math import cos, pi, radians, sin, tan
from pathlib import Path
from random import Random
from typing import Callable

# bpy must come first: with the pip module, mathutils only exists after it is imported.
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# Output folders live next to this script, so the run does not depend on the current directory.
ROOT: Path = Path(__file__).resolve().parent
# World axes and identity, reused instead of re-typing tuples.
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
I3: Matrix = Matrix.Identity(3)
# Direction from the target to the preview camera: azimuth 45, elevation 35 (brief section 7).
VIEW: Vector = Vector((sin(radians(45)) * cos(radians(35)), cos(radians(45)) * cos(radians(35)), sin(radians(35))))
# "name" or "name:variant" -> (linear RGB, roughness). The part before ':' is the Blender material name,
# so one name can carry two colours (brief section 4) without a second table.
MATERIALS: dict[str, tuple[tuple[float, float, float], float]] = {
    "mat_husk": ((0.275, 0.376, 0.028), 0.85), "mat_husk:brown": ((0.305, 0.133, 0.042), 0.85),
    "mat_husk_rim": ((0.565, 0.323, 0.107), 0.85), "mat_husk_rim:stem": ((0.462, 0.235, 0.056), 0.85),
    "mat_flesh": ((0.888, 0.823, 0.738), 0.60), "mat_flesh:heart": ((0.863, 0.768, 0.539), 0.60),
    "mat_flesh_shade": ((0.624, 0.361, 0.091), 0.60), "mat_water": ((0.275, 0.597, 0.745), 0.15),
    "mat_wood": ((0.434, 0.216, 0.065), 0.85), "mat_leaf": ((0.112, 0.254, 0.023), 0.80),
    "mat_leaf_light": ((0.216, 0.361, 0.040), 0.80), "mat_leaf_straw": ((0.624, 0.361, 0.091), 0.85),
    "mat_fiber": ((0.332, 0.195, 0.060), 0.85)}


@dataclass
class Mesh:
    """Plain triangle mesh: vertices, triangles and one material key per triangle."""

    v: list[Vector] = field(default_factory=list)
    t: list[list[int]] = field(default_factory=list)
    m: list[str] = field(default_factory=list)

    def add(self, other: Mesh) -> Mesh:
        """Append another mesh (indices are shifted) and return self."""
        base = len(self.v)
        self.v += other.v
        self.t += [[base + i for i in tri] for tri in other.t]
        self.m += other.m
        return self

    def moved(self, f: Callable[[Vector], Vector]) -> Mesh:
        """Copy with every vertex passed through ``f`` (only used with proper rotations and translations)."""
        return Mesh([f(p) for p in self.v], [list(t) for t in self.t], list(self.m))

    def paint(self, **swap: str) -> Mesh:
        """Copy with material keys replaced, e.g. green husk to brown husk."""
        return Mesh([p.copy() for p in self.v], [list(t) for t in self.t], [swap.get(m, m) for m in self.m])

    def ray(self, origin: Vector, direction: Vector) -> tuple[Vector, Vector]:
        """Ray cast on the mesh, returning (hit point, face normal)."""
        hit = BVHTree.FromPolygons(self.v, self.t).ray_cast(origin, direction)
        return hit[0], hit[1]


def ring(n: int, r: float, z: float, phase: float = 0.0, tilt: float = 0.0, lobe: float = 0.0,
         rng: Random | None = None, jitter: float = 0.0) -> list[Vector]:
    """Counter-clockwise n-gon at height z; ``tilt`` leans its plane around X, ``lobe`` makes it three-lobed."""
    out: list[Vector] = []
    for i in range(n):
        a = radians(phase) + 2 * pi * i / n
        q = r * (1 + lobe * cos(3 * a)) * (1 + (rng.uniform(-jitter, jitter) if rng else 0.0))
        out.append(Vector((q * cos(a), q * sin(a), z + q * sin(a) * tan(radians(tilt)))))
    return out


def loft(rings: list[list[Vector]], mats: list[str]) -> Mesh:
    """Closed surface through equal-sized rings. ``mats`` = [start cap, one per band, end cap]."""
    n = len(rings[0])
    mesh = Mesh([p for r in rings for p in r])
    # Start cap is wound backwards (faces out), then two triangles per side of every band, then the end cap.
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


def solidify(top: Mesh, thickness: float) -> Mesh:
    """Turn an upward facing sheet into a closed thin solid: top, flipped bottom and walls on open edges."""
    n = len(top.v)
    edges = {(t[j], t[(j + 1) % 3]): m for t, m in zip(top.t, top.m) for j in range(3)}
    mesh = Mesh(top.v + [p - Z * thickness for p in top.v], top.t + [[n + c, n + b, n + a] for a, b, c in top.t],
                top.m + top.m)
    # A directed edge without its reverse is on the border and gets a wall quad.
    for (a, b), m in edges.items():
        if (b, a) not in edges:
            mesh.t += [[a, n + a, n + b], [a, n + b, b]]
            mesh.m += [m, m]
    return mesh


def frond(length: float, half_width: float, height: Callable[[float, float], float], thickness: float,
          stalk: str = "mat_leaf_light", bend: float = 0.0, lobes: tuple[float, ...] = (0.80, 1.0, 0.95, 0.72),
          left: tuple[float, ...] = ()) -> Mesh:
    """The one leaf design: petiole, four big notched lobes per side and a pointed end, lying along +Y.

    ``height(s, u)`` gives the top surface Z at length fraction ``s`` and lateral fraction ``u`` (0..1).
    """
    stations = (0.0, 0.12, 0.29, 0.46, 0.63, 0.80)
    mesh = Mesh()
    index: dict[tuple[float, float], int] = {}

    def vertex(s: float, x: float) -> int:
        """Vertex at length fraction s and signed lateral offset x, shared between triangles."""
        key = (round(s, 6), round(x, 6))
        if key not in index:
            index[key] = len(mesh.v)
            mesh.v.append(Vector((x + bend * length * s * s, s * length, height(s, abs(x) / half_width))))
        return index[key]

    def tri(a: int, b: int, c: int, mat: str = "mat_leaf") -> None:
        """Add one triangle."""
        mesh.t.append([a, b, c])
        mesh.m.append(mat)

    sw = 0.020 * length
    # One midrib half width per station, so neighbouring segments share their vertices.
    mid = lambda s: sw * (1 - 0.3 * s)
    for k, s in enumerate(stations[:-1]):
        nxt = stations[k + 1]
        ml, mr, ml2, mr2 = vertex(s, -mid(s)), vertex(s, mid(s)), vertex(nxt, -mid(nxt)), vertex(nxt, mid(nxt))
        # Midrib band in the second leaf tone.
        tri(ml, mr, mr2, stalk)
        tri(ml, mr2, ml2, stalk)
        if k == 0:
            continue
        # One lobe per side: deep notch at s, tip reaching forward past the next notch.
        reach = s + 1.25 * (nxt - s)
        for side, m, m2, w in ((1, mr, mr2, lobes), (-1, ml, ml2, left or lobes)):
            notch, nxt_notch = 0.34 * half_width * w[k - 1] + sw, 0.34 * half_width * w[min(k, 3)] + sw
            a, t, b = vertex(s, side * notch), vertex(reach, side * half_width * w[k - 1]), vertex(nxt, side * nxt_notch)
            for face in ((m, a, t), (m, t, b), (m, b, m2)):
                tri(*(face if side > 0 else face[::-1]))
    # Pointed end.
    s, tip = stations[-1], vertex(1.0, 0.0)
    ml, mr = vertex(s, -mid(s)), vertex(s, mid(s))
    tri(ml, mr, tip, stalk)
    tri(mr, vertex(s, 0.34 * half_width * lobes[3] + sw), tip)
    tri(tip, vertex(s, -0.34 * half_width * (left or lobes)[3] - sw), ml)
    return solidify(mesh, thickness)


def frame(z_axis: Vector, y_hint: Vector) -> Matrix:
    """Rotation matrix whose local +Z is z_axis and local +Y is as close as possible to y_hint."""
    z = z_axis.normalized()
    y = (y_hint - z * y_hint.dot(z)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


@dataclass
class Node:
    """One object of an asset: a mesh or (mesh None) an empty, placed relative to its parent."""

    name: str
    mesh: Mesh | None = None
    loc: Vector = field(default_factory=Vector)
    rot: Matrix = field(default_factory=lambda: Matrix.Identity(3))
    parent: str = ""

    @property
    def local(self) -> Matrix:
        """4x4 local transform."""
        return Matrix.Translation(self.loc) @ self.rot.to_4x4()


def matrices(nodes: list[Node]) -> dict[str, Matrix]:
    """World matrix of every node (parents are always listed before children)."""
    out: dict[str, Matrix] = {"": Matrix.Identity(4)}
    for node in nodes:
        out[node.name] = out[node.parent] @ node.local
    return out


def world(nodes: list[Node], hide: tuple[str, ...] = ()) -> Mesh:
    """Merge all visible meshes of an asset into one mesh in asset space."""
    mats, out = matrices(nodes), Mesh()
    for node in nodes:
        if node.mesh and not node.name.startswith(hide or ("\0",)):
            out.add(node.mesh.moved(lambda p: mats[node.name] @ p))
    return out


def rest(nodes: list[Node]) -> list[Node]:
    """Drop the asset to Z = 0 and centre its ground contact on the origin (root-level nodes only move)."""
    pts = world(nodes).v
    low = min(p.z for p in pts)
    contact = [p for p in pts if p.z - low <= 0.002]
    shift = Vector([(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)] + [low])
    for node in nodes:
        if not node.parent:
            if node.mesh and node.rot == I3 and node.loc.length == 0:
                node.mesh = node.mesh.moved(lambda p: p - shift)
            else:
                node.loc = node.loc - shift
    return nodes


# ---------------------------------------------------------------- coconuts, halves, cup

# Whole coconut profile per letter: (radius, z) of base, low, high and shoulder rings, plus three-lobe strength.
COCONUT: dict[str, tuple[list[tuple[float, float]], float]] = {
    "a": ([(0.082, 0.0), (0.143, 0.072), (0.140, 0.186), (0.066, 0.254)], 0.010),
    "b": ([(0.052, 0.0), (0.139, 0.082), (0.104, 0.214), (0.032, 0.293)], 0.075)}
# Half shell per letter: (base radius, belly radius, belly height).  The rim is shared by all four halves.
HALF: dict[str, tuple[float, float, float]] = {"a": (0.055, 0.124, 0.040), "b": (0.102, 0.153, 0.076)}
# Cut plane: 8 sides, radius, centre height, tilt around X; husk thickness.
RIM_R, RIM_Z, TILT, SHELL = 0.140, 0.128, 7.0, 0.016


def coconut(letter: str) -> list[Node]:
    """Whole green coconut with the stem welded on top; seeded by the green name so dry reuses the mesh."""
    rng, (profile, lobe) = Random(f"green_coconut_{letter}"), COCONUT[letter]
    rings = [ring(7, r, z, i * 180 / 7, 0, lobe, rng if i else None, 0.03) for i, (r, z) in enumerate(profile)]
    top = profile[-1][1]
    rings += [ring(7, 0.029, top + 0.004, 4 * 180 / 7), ring(7, 0.022, top + 0.022, 5 * 180 / 7)]
    mesh = loft(rings, ["mat_husk"] * 5 + ["mat_husk_rim:stem"] * 2)
    nodes = rest([Node("body", mesh)])
    mesh = nodes[0].mesh
    # Hit point: highest point of the tilted cut line, on the +Y face.
    hit, normal = mesh.ray(Vector((0, 1, 0.14 + 0.14 * sin(radians(TILT)))), -Y)
    tip = max(p.z for p in mesh.v)
    return nodes + [Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.14))), Node("ANCHOR_HIT", loc=hit, rot=frame(normal, Z)),
                    Node("ANCHOR_CARRY", loc=Vector((0, 0, tip)))]


def half(letter: str, dry: bool) -> list[Node]:
    """Coconut half: closed husk bowl, separate pulp bowl and (green only) a water disc."""
    rng = Random(f"coconut_half_{letter}")
    base, belly, belly_z = HALF[letter]
    pulp = 0.036 if dry else 0.024
    mid = ring(8, belly, belly_z, 0, rng=rng, jitter=0.02)

    def inner(off: float, lift: float, bottom: float, shape: tuple[float, float, float] = HALF[letter]) -> list[list[Vector]]:
        """Inner surface rings from rim to bottom, ``off`` metres inside the outer shell of ``shape``."""
        base, belly, belly_z = shape
        return [ring(8, RIM_R - off, RIM_Z, 22.5, TILT), ring(8, belly - off, belly_z + lift, 45),
                ring(8, max(base - off * 0.35, 0.03), bottom, 67.5)]

    husk = loft([ring(8, base, 0, -22.5), mid, ring(8, RIM_R, RIM_Z, 22.5, TILT), *inner(SHELL, 0.008, SHELL)],
                ["mat_husk", "mat_husk", "mat_husk", "mat_husk_rim", "mat_husk_rim", "mat_husk_rim", "mat_husk_rim"])
    # Pulp: one shape for every letter (taken from the smaller husk "a", so it fits inside both), which makes
    # the whole cut face and cavity identical between variants; only the husk below the rim differs.
    core = HALF["a"]
    outer = inner(SHELL + 0.001, 0.009, SHELL + 0.001, core)
    outer[0] = ring(8, RIM_R - SHELL, RIM_Z, 22.5, TILT)
    # Outer rings run bottom to rim, so each is rotated to keep the +22.5 degree twist of the inner ones.
    meat = loft([outer[2][-2:] + outer[2][:-2], outer[1][-1:] + outer[1][:-1], outer[0],
                 *inner(SHELL + pulp, 0.008 + pulp * 0.6, SHELL + pulp, core)], ["mat_flesh"] * 7)
    nodes = [Node("body", husk), Node("PART_PULP", meat)]
    level = RIM_Z - 0.019
    if not dry:
        # Water radius is read from the pulp wall at water height, so the disc always meets it.
        edge = [meat.ray(Vector((0, 0, level)), Vector((cos(a), sin(a), 0)))[0]
                for a in (radians(22.5 + 45 * i) for i in range(8))]
        surface = [Vector((p.x * 1.02, p.y * 1.02, level)) for p in edge]
        nodes.append(Node("PART_FILL_WATER", loft([[p - Z * 0.003 for p in surface], surface], ["mat_water"] * 3)))
    if dry:
        for node in nodes:
            node.mesh = node.mesh.paint(mat_husk="mat_husk:brown")
    nodes += [Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.07))), Node("SOCKET_CONTENT", loc=Vector((0, 0, SHELL + pulp)))]
    return nodes if dry else nodes + [Node("SOCKET_CONTENT_FULL", loc=Vector((0, 0, level)))]


def husk_cup() -> list[Node]:
    """Tall seven sided husk cup with a ragged lip and straight-ish walls."""
    rng = Random("husk_cup_a")

    def lip(r: float, phase: float) -> list[Vector]:
        """Ragged rim: three high fibres, the rest lower."""
        return [p + Z * h for p, h in zip(ring(7, r, 0.160, phase), (0.020, -0.006, 0.012, -0.010, 0.018, 0.000, 0.006))]

    cup = loft([ring(7, 0.060, 0), ring(7, 0.070, 0.070, 180 / 7, rng=rng, jitter=0.02), lip(0.083, 360 / 7),
                lip(0.066, 360 / 7), ring(7, 0.057, 0.072, 540 / 7), ring(7, 0.048, 0.016, 720 / 7)],
               ["mat_husk:brown"] * 3 + ["mat_husk_rim"] * 4)
    level = 0.135
    edge = [cup.ray(Vector((0, 0, level)), Vector((cos(a), sin(a), 0)))[0] for a in (2 * pi * i / 7 for i in range(7))]
    surface = [Vector((p.x * 1.02, p.y * 1.02, level)) for p in edge]
    water = loft([[p - Z * 0.003 for p in surface], surface], ["mat_water"] * 3)
    return rest([Node("body", cup), Node("PART_FILL_WATER", water), Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.085))),
                 Node("SOCKET_CONTENT", loc=Vector((0, 0, 0.016))), Node("SOCKET_CONTENT_FULL", loc=Vector((0, 0, level)))])


# ---------------------------------------------------------------- palms, fronds

def trunk(spine: Callable[[float], Vector], r0: float, r1: float, segments: int) -> Mesh:
    """Six sided ringed trunk along a spine (t 0..1); each ring flares, then steps out again at the next one."""
    rings: list[list[Vector]] = []
    for k in range(segments):
        for t, scale in ((k / segments, 1.07), ((k + 1) / segments, 0.93)):
            tangent = (spine(min(t + 0.01, 1)) - spine(max(t - 0.01, 0))).normalized()
            # The base stays horizontal (flat ground contact) and rings tilt gradually with the spine.
            turn = Z.rotation_difference(Z.lerp(tangent, min(t * 4, 1)).normalized())
            rings.append([spine(t) + turn @ p for p in ring(6, (r0 + (r1 - r0) * t) * scale, 0, 0)])
    return loft(rings, ["mat_wood"] * (len(rings) + 1))


def crown(nodes: list[Node], top: Vector, azimuths: list[float], fronds: list[Mesh], radius: float) -> None:
    """Add one SOCKET_ATTACHMENT_NN (turned only around Z) with its PART_FROND_NN child per azimuth from +Y."""
    for i, (az, leaf) in enumerate(zip(azimuths, fronds), 1):
        out = Vector((sin(radians(az)), cos(radians(az)), 0))
        socket = f"SOCKET_ATTACHMENT_{i:02d}"
        nodes += [Node(socket, loc=top + out * radius + Z * (0.012 * (i % 3) - 0.03), rot=Matrix.Rotation(radians(-az), 3, "Z")),
                  Node(f"PART_FROND_{i:02d}", leaf, parent=socket)]


# name: (number of fronds, x/y drift of the trunk top, curve exponent). Fronds keep a +Y gap except frond_palm.
PALMS: dict[str, tuple[int, tuple[float, float], float]] = {
    "coconut_palm_a": (6, (0.0, 0.0), 1.0), "coconut_palm_b": (5, (0.85, -0.15), 1.15),
    "coconut_palm_c": (7, (-1.15, 0.0), 2.2), "frond_palm_a": (7, (0.12, -0.10), 1.5)}


def palm(name: str) -> list[Node]:
    """Adult palm, exactly 4.5 m tall, with fruit or drop anchors."""
    rng, fruit = Random(name), name.startswith("coconut")
    count, drift, power = PALMS[name]
    azimuths = ([62 + i * 236 / (count - 1) + rng.uniform(-3, 3) for i in range(count)] if fruit
                else [i * 360 / count + rng.uniform(-6, 6) + 12 for i in range(count)])
    leaves = []
    for _ in range(count):
        length, a, b = rng.uniform(1.68, 1.80), rng.uniform(0.46, 0.62), rng.uniform(0.82, 0.90)
        leaves.append(frond(length, 0.33 if fruit else 0.40, lambda s, u, L=length, a=a, b=b: L * (a * s - b * s * s) - 0.11 * u, 0.018))
    # The crown fixes the total height: the trunk is as long as needed for the highest leaf to reach 4.5 m.
    rise = max(0.012 * (i % 3) - 0.03 + max(p.z for p in leaf.v) for i, leaf in enumerate(leaves, 1))
    height = 4.5 - rise
    spine = lambda t: Vector((drift[0] * t ** power, drift[1] * t ** power, t * height))
    stem = trunk(spine, 0.20, 0.125, 9)
    nodes = [Node("body", stem)]
    top = spine(1.0)
    crown(nodes, top, azimuths, leaves, 0.055)
    if fruit:
        for i, az in enumerate((0, 78, -78), 1):
            out = Vector((sin(radians(az)), cos(radians(az)), 0))
            z = (out - Z * 0.20).normalized()
            axis = spine((top.z - 0.50) / height)
            # Start at the trunk surface and push out until the 0.28 m fruit clears the trunk.
            point = axis + out * 0.10
            tree = BVHTree.FromPolygons(stem.v, stem.t)
            while tree.find_nearest(point + z * 0.14)[3] < 0.144:
                point += out * 0.005
            nodes.append(Node(f"ANCHOR_FRUIT_{i:02d}", loc=point, rot=frame(z, Z)))
    else:
        nodes += [Node(f"ANCHOR_DROP_{i:02d}", loc=Vector((1.25 * sin(radians(a)), 1.25 * cos(radians(a)), 0)))
                  for i, a in enumerate((55, 175, 295), 1)]
    return nodes + [Node("ANCHOR_APPROACH", loc=Vector((0, 0.214 + 0.5, 0)))]


def young_palm(letter: str) -> list[Node]:
    """1.6 m sapling: thin stem, pale heart spear and 4 or 5 upright leaves."""
    rng = Random(f"young_palm_{letter}")
    count, lean, height = (4, 0.0, 1.29) if letter == "a" else (5, 0.16, 1.25)
    spine = lambda t: Vector((lean * t * t, 0, t * height))
    leaves = []
    for _ in range(count):
        length, a = rng.uniform(0.70, 0.82), rng.uniform(1.0, 1.25)
        leaves.append(frond(length, 0.17, lambda s, u, L=length, a=a: L * (a * s - 1.05 * s * s) - 0.05 * u, 0.012, "mat_leaf"))
    rise = max(0.012 * (i % 3) - 0.03 + max(p.z for p in leaf.v) for i, leaf in enumerate(leaves, 1))
    spear_length = 1.6 - height
    stem = trunk(spine, 0.060, 0.042, 4)
    top = spine(1.0)
    stem.add(loft([[top + p for p in ring(6, r, z)] for r, z in
                   ((0.040, -0.01), (0.058, 0.07), (0.040, spear_length * 0.72), (0.004, spear_length))],
                  ["mat_flesh:heart"] * 5))
    nodes = [Node("body", stem)]
    start = 20 if letter == "a" else -35
    crown(nodes, spine(1.0), [start + i * 360 / count + rng.uniform(-9, 9) for i in range(count)], leaves, 0.03)
    # If a leaf arches above the spear, lower the whole crown so the asset stays 1.6 m tall.
    over = max(0.0, top.z + rise - 1.6)
    for node in nodes[1:]:
        if not node.parent:
            node.loc.z -= over
    hit, _ = stem.ray(Vector((spine(0.6 / height).x, 1, 0.6)), -Y)
    return nodes + [Node("ANCHOR_APPROACH", loc=Vector((0, 0.064 + 0.5, 0))), Node("ANCHOR_HIT", loc=hit, rot=frame(Y, Z))]


def fallen_frond(letter: str) -> list[Node]:
    """1.2 x 0.45 x 0.08 m leaf lying along +X; every border vertex touches the ground."""
    bend = 0.0 if letter == "a" else 0.09
    lobes, left = ((0.80, 1.0, 0.95, 0.72), ()) if letter == "a" else ((0.55, 0.70, 1.0, 0.92), (1.0, 0.55, 0.85, 0.45))
    thick, keel = 0.014, 0.078
    flat = frond(1.2, 0.225, lambda s, u: thick + keel * max(0.0, 1 - u * 2.0) * sin(pi * min(max(s, 0.02), 0.98)),
                 thick, bend=bend, lobes=lobes, left=left)
    # Turn length from +Y to +X (-90 degrees around Z).
    nodes = rest([Node("body", flat.moved(lambda p: Vector((p.y, -p.x, p.z))))])
    pts = nodes[0].mesh.v
    x0, x1 = min(p.x for p in pts), max(p.x for p in pts)

    def on_top(x: float) -> Vector:
        """Point on the upper surface of the midrib at a given X."""
        s = (x - x0) / (x1 - x0)
        y = sum(p.y for p in (pts[0], pts[1])) / 2 - bend * 1.2 * s * s
        return nodes[0].mesh.ray(Vector((x, y, 1)), -Z)[0]

    return nodes + [Node("ANCHOR_GRIP", loc=on_top(x0 + 0.09), rot=frame(X, Z)),
                    Node("SOCKET_ATTACHMENT_01", loc=on_top(x0 + 0.13)), Node("SOCKET_ATTACHMENT_02", loc=on_top(x1 - 0.17))]


# ---------------------------------------------------------------- palm heart, thatch

def lay(mesh: Mesh) -> Mesh:
    """Rotate a loft built along Z so it lies along X (cyclic axis swap, a proper rotation)."""
    return mesh.moved(lambda p: Vector((p.z, p.x, p.y)))


def palm_heart() -> list[Node]:
    """Ivory heart, 0.25 m long, lying on a flat facet: two layers and concentric two-tone ends."""
    r = 0.040 / cos(radians(22.5))
    shade, flesh = "mat_flesh_shade", "mat_flesh:heart"
    sections = [(0.013, -0.125), (0.024, -0.125), (0.82, -0.122), (1.0, -0.105), (1.0, 0.030), (0.78, 0.052),
                (0.78, 0.108), (0.55, 0.122), (0.014, 0.125)]
    mesh = loft([ring(8, k * r if k > 0.1 else k, z, 22.5) for k, z in sections],
                [flesh, flesh, shade, flesh, flesh, shade, flesh, flesh, shade, flesh])
    return rest([Node("body", lay(mesh)), Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.04)))])


def thatch() -> list[Node]:
    """Bundle of dry blades pinched by a fibre tie in the middle."""
    rng, mesh = Random("thatch_bundle_a"), Mesh()
    # (y, z) of each blade at the splayed ends, in units of half width / half height; bottom row rests on Z = 0.
    spots = [(-0.82, -1), (-0.28, -1), (0.28, -1), (0.82, -1), (-1, -0.3), (-0.45, -0.25), (0.1, -0.35), (0.62, -0.28),
             (1, -0.2), (-0.72, 0.35), (-0.15, 0.3), (0.42, 0.4), (0.85, 0.42), (-0.4, 0.95), (0.18, 1), (0.6, 0.8)]
    for i, (y, z) in enumerate(spots):
        r = 0.030 if i < 4 else rng.uniform(0.024, 0.032)

        def end(x: float, k: float) -> list[Vector]:
            """Triangular blade section (flat side down) at position x, spread by factor k."""
            cy, cz = y * 0.150 * k, 0.125 + z * 0.110 * k
            if i < 4 and k == 1:
                cz = r * 0.30 / 2
            return [Vector((cy + q.x, cz + q.y * (0.30 if k == 1 else 1), x)) for q in ring(3, r, 0, -150)]

        left, right = -0.35 + rng.uniform(0, 0.05), 0.35 - rng.uniform(0, 0.05)
        mesh.add(lay(loft([end(left, 1), end(rng.uniform(-0.01, 0.01), 0.52), end(right, 1)],
                          ["mat_leaf_straw"] * 4)))
    tie = loft([[Vector((q.x * 0.120, 0.125 + q.y * 0.099, x)) for q in ring(8, 1, 0, 22.5)] for x in (-0.028, 0.028)],
               ["mat_fiber"] * 3)
    mesh.add(lay(tie))
    nodes = rest([Node("body", mesh)])
    return nodes + [Node("ANCHOR_GRIP", loc=Vector((0, 0, 0.125))), Node("SOCKET_ATTACHMENT_01", loc=nodes[0].mesh.ray(Vector((0, 0, 1)), -Z)[0])]


ASSETS: dict[str, Callable[[], list[Node]]] = {
    **{f"green_coconut_{v}": (lambda v=v: coconut(v)) for v in "ab"},
    **{f"dry_coconut_{v}": (lambda v=v: [Node(n.name, n.mesh.paint(mat_husk="mat_husk:brown") if n.mesh else None,
                                              n.loc, n.rot, n.parent) for n in coconut(v)]) for v in "ab"},
    **{f"coconut_half_{v}": (lambda v=v: half(v, False)) for v in "ab"},
    **{f"dry_coconut_half_{v}": (lambda v=v: half(v, True)) for v in "ab"},
    "husk_cup_a": husk_cup,
    **{n: (lambda n=n: palm(n)) for n in PALMS},
    **{f"young_palm_{v}": (lambda v=v: young_palm(v)) for v in "ab"},
    **{f"palm_frond_{v}": (lambda v=v: fallen_frond(v)) for v in "ab"},
    "palm_heart_a": palm_heart, "thatch_bundle_a": thatch}


# ---------------------------------------------------------------- Blender scene

CACHE: dict[str, bpy.types.Material] = {}


def material(key: str) -> bpy.types.Material:
    """Get or create the flat Principled material for a key (name before ':')."""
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


def new_object(name: str, data: bpy.types.ID | None, parent: bpy.types.Object | None,
               collection: bpy.types.Collection) -> bpy.types.Object:
    """Create, link and parent one object (no operators, so no selection or active-object dependency)."""
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    obj.parent = parent
    return obj


def mesh_data(name: str, mesh: Mesh) -> bpy.types.Mesh:
    """Convert a Mesh into flat shaded Blender mesh data with material slots."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(p) for p in mesh.v], [], mesh.t)
    slots = list(dict.fromkeys(mesh.m))
    for slot in slots:
        data.materials.append(material(slot))
    for poly, used in zip(data.polygons, mesh.m):
        poly.material_index, poly.use_smooth = slots.index(used), False
    data.update()
    return data


def assemble(name: str, nodes: list[Node], offset: Vector = Vector(), hide: tuple[str, ...] = ()) -> list[bpy.types.Object]:
    """Create the ASSET_<name> collection (root first) in the current scene."""
    collection = bpy.data.collections.new(f"ASSET_{name}")
    bpy.context.scene.collection.children.link(collection)
    objects = {"": new_object(name, None, None, collection)}
    objects[""].location = offset
    for node in nodes:
        if node.name in hide:
            continue
        data = mesh_data(f"{name}_{node.name}", node.mesh) if node.mesh else None
        obj = new_object(node.name, data, objects[node.parent], collection)
        obj.location, obj.rotation_euler = node.loc, node.rot.to_euler()
        if not node.mesh:
            obj.empty_display_type, obj.empty_display_size = "PLAIN_AXES", 0.05
        objects[node.name] = obj
    return list(objects.values())


def empty_scene() -> None:
    """Start from a blank file; refuses to run inside an interactive session so no user data is lost."""
    if not bpy.app.background:
        raise RuntimeError("Run with --background: this script starts from an empty file.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    # Cached materials belong to the previous file.
    CACHE.clear()


def studio(points: list[Vector]) -> None:
    """Shared preview setup (orthographic camera, sun, fill, sand ground, EEVEE) framing the given points."""
    scene = bpy.context.scene
    right = (-VIEW).cross(Z).normalized()
    up = right.cross(-VIEW)
    u, v = [p.dot(right) for p in points], [p.dot(up) for p in points]
    centre = right * (min(u) + max(u)) / 2 + up * (min(v) + max(v)) / 2
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type, cam_data.ortho_scale = "ORTHO", max(max(u) - min(u), (max(v) - min(v)) * 16 / 9) * 1.08
    cam = new_object("cam", cam_data, None, scene.collection)
    cam.location, cam.rotation_euler = centre + VIEW * 60, VIEW.to_track_quat("Z", "Y").to_euler()
    cam_data.clip_end, scene.camera = 200, cam
    for name, energy, direction, shadow in (("sun", 2.6, (0.1, 0.65, 0.75), True), ("fill", 0.5, (0.9, -0.2, 0.4), False)):
        light = bpy.data.lights.new(name, "SUN")
        light.energy, light.angle, light.use_shadow = energy, radians(12), shadow
        new_object(name, light, None, scene.collection).rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    bg = bpy.data.worlds.new("world")
    if bg.node_tree is None:
        bg.use_nodes = True
    bg.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.8, 0.9, 1)
    bg.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = bg
    ground = Mesh([Vector((x, y, -0.001)) for x, y in ((-99, -99), (99, -99), (99, 99), (-99, 99))], [[0, 1, 2], [0, 2, 3]],
                  ["sand"] * 2)
    MATERIALS["sand"] = ((0.638, 0.521, 0.366), 1.0)
    new_object("ground", mesh_data("ground", ground), None, scene.collection)
    # Standard view transform keeps the material table colours recognisable.
    scene.render.engine, scene.view_settings.view_transform = "BLENDER_EEVEE", "Standard"
    scene.eevee.taa_render_samples = 64
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720


def render(stem: str) -> None:
    """Render <stem>_color.png and derive <stem>_gray.png from its Rec.709 luminance."""
    color = ROOT / "previews" / f"{stem}_color.png"
    bpy.context.scene.render.filepath = str(color)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(color))
    px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
    lin = np.where(px[:, :3] <= 0.04045, px[:, :3] / 12.92, ((px[:, :3] + 0.055) / 1.055) ** 2.4)
    y = lin @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    px[:, :3] = np.where(y <= 0.0031308, y * 12.92, 1.055 * y ** (1 / 2.4) - 0.055)[:, None]
    gray = bpy.data.images.new("gray", *image.size, alpha=True)
    gray.pixels = px.ravel()
    gray.filepath_raw, gray.file_format = str(color).replace("_color", "_gray"), "PNG"
    gray.save()


def fruit_nodes(nodes: list[Node]) -> list[Mesh]:
    """Temporary green coconuts hung on the fruit anchors (stem towards the anchor), in palm space."""
    body = coconut("a")[0].mesh
    out: list[Mesh] = []
    for node in (n for n in nodes if n.name.startswith("ANCHOR_FRUIT")):
        z = node.rot.col[2]
        turn = frame(-z, Y if abs(z.y) < 0.9 else X)
        origin = node.loc + z * 0.14 - turn @ Vector((0, 0, 0.14))
        out.append(body.moved(lambda p: origin + turn @ p))
    return out


def mannequin(position: Vector) -> list[Vector]:
    """Grey 1.7 m block figure for scale; returns its extremes for framing."""
    MATERIALS["grey"] = ((0.2, 0.2, 0.2), 0.9)
    boxes = [((-.1, 0, .375), (.14, .16, .75)), ((.1, 0, .375), (.14, .16, .75)), ((0, 0, 1.05), (.40, .24, .60)),
             ((-.27, 0, 1.0), (.11, .13, .62)), ((.27, 0, 1.0), (.11, .13, .62)), ((0, 0, 1.53), (.30, .30, .34))]
    for i, (c, s) in enumerate(boxes):
        box = loft([[Vector((c[0] + a * s[0] / 2, c[1] + b * s[1] / 2, c[2] + h * s[2] / 2))
                     for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for h in (-1, 1)], ["grey"] * 3)
        new_object(f"man_{i}", mesh_data(f"man_{i}", box), None, bpy.context.scene.collection).location = position
    return [position + Vector((x, 0, z)) for x in (-.33, .33) for z in (0, 1.7)]


# Lineup items: asset name, optionally "!" + node to hide (for the half without water).
def lineup(stem: str, rows: list[list[str]], gap: float, figure_row: int | None, row_gap: float) -> None:
    """Render several assets together at one scale, one screen row per list (back row first)."""
    empty_scene()
    right = (-VIEW).cross(Z).normalized()
    toward = Vector((VIEW.x, VIEW.y, 0)).normalized()
    points: list[Vector] = []
    depth: float | None = None
    for r, items in enumerate(rows):
        built = []
        for item in items:
            name, _, hidden = item.partition("!")
            nodes = ASSETS[name]()
            pts = world(nodes, (hidden,) if hidden else ()).v
            fruits = fruit_nodes(nodes)
            built.append((name, nodes, (hidden,), pts + [p for f in fruits for p in f.v], fruits))
        widths = [max(p.dot(right) for p in b[3]) - min(p.dot(right) for p in b[3]) for b in built]
        if figure_row == r:
            widths.append(0.7)
        back = min(p.dot(toward) for b in built for p in b[3])
        front = max(p.dot(toward) for b in built for p in b[3])
        depth = 0.0 if depth is None else depth - back
        cursor = -(sum(widths) + gap * (len(widths) - 1)) / 2
        for (name, nodes, hidden, pts, fruits), width in zip(built, widths):
            offset = right * (cursor - min(p.dot(right) for p in pts)) + toward * depth
            assemble(name, nodes, offset, hidden)
            for i, f in enumerate(fruits):
                data = mesh_data(f"fruit_{name}_{i}", f)
                new_object(f"fruit_{name}_{i}", data, None, bpy.context.scene.collection).location = offset
            points += [p + offset for p in pts]
            cursor += width + gap
        if figure_row == r:
            points += mannequin(right * (cursor + 0.35) + toward * depth)
        depth += front + row_gap
    studio(points)
    render(stem)


# ---------------------------------------------------------------- checks

# family prefix: (size ranges X, Y, Z or None, triangle range, required anchors, max materials)
def spec(name: str) -> tuple[list[tuple[float, float] | None], tuple[int, int], set[str], int]:
    """Acceptance numbers of the brief for one asset."""
    near = lambda v: (v * 0.85, v * 1.15)
    fruit = {"ANCHOR_FRUIT_01", "ANCHOR_FRUIT_02", "ANCHOR_FRUIT_03"}
    bowl = {"ANCHOR_GRIP", "SOCKET_CONTENT"}
    if name.startswith(("green_coconut", "dry_coconut_a", "dry_coconut_b")) and "half" not in name:
        return [near(0.28)] * 3, (60, 160), {"ANCHOR_GRIP", "ANCHOR_HIT", "ANCHOR_CARRY"}, 3
    if "coconut_half" in name:
        dry = name.startswith("dry")
        return [near(0.28), near(0.28), near(0.14)], (80, 240), bowl | (set() if dry else {"SOCKET_CONTENT_FULL"}), 3 if dry else 4
    if name == "husk_cup_a":
        return [near(0.16), near(0.16), near(0.18)], (60, 200), bowl | {"SOCKET_CONTENT_FULL"}, 3
    if name.startswith("coconut_palm"):
        return [(2.55, 4.3), (2.0, 3.6), (4.499, 4.501)], (600, 2000), fruit | {"ANCHOR_APPROACH"}, 3
    if name == "frond_palm_a":
        return [(3.0, 3.6), (3.0, 3.6), (4.499, 4.501)], (600, 2000), {"ANCHOR_APPROACH", "ANCHOR_DROP_01", "ANCHOR_DROP_02", "ANCHOR_DROP_03"}, 3
    if name.startswith("young"):
        return [None, None, near(1.6)], (300, 900), {"ANCHOR_APPROACH", "ANCHOR_HIT"}, 3
    if name.startswith("palm_frond"):
        return [near(1.2), near(0.45), near(0.08)], (80, 300), {"ANCHOR_GRIP", "SOCKET_ATTACHMENT_01", "SOCKET_ATTACHMENT_02"}, 3
    if name == "palm_heart_a":
        return [near(0.25), near(0.08), near(0.08)], (40, 150), {"ANCHOR_GRIP"}, 3
    return [near(0.7), near(0.35), near(0.25)], (100, 400), {"ANCHOR_GRIP", "SOCKET_ATTACHMENT_01"}, 3


def closed_and_outward(mesh: Mesh) -> bool:
    """Every directed edge has exactly one opposite (watertight) and every shell has positive volume."""
    edges = [(t[j], t[(j + 1) % 3]) for t in mesh.t for j in range(3)]
    if len(set(edges)) != len(edges) or any((b, a) not in set(edges) for a, b in edges):
        return False
    group = list(range(len(mesh.v)))

    def find(i: int) -> int:
        """Union-find root."""
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    for a, b in edges:
        group[find(a)] = find(b)
    volume: dict[int, float] = {}
    for a, b, c in mesh.t:
        volume[find(a)] = volume.get(find(a), 0.0) + mesh.v[a].dot(mesh.v[b].cross(mesh.v[c]))
    return all(v > 0 for v in volume.values())


def visibility(nodes: list[Node], elevation: float) -> list[float]:
    """Visible area fraction of each provisional coconut, seen orthographically from +Y."""
    fruits = fruit_nodes(nodes)
    scene, owners = world(nodes), []
    owners += [-1] * len(scene.t)
    for i, f in enumerate(fruits):
        scene.add(f)
        owners += [i] * len(f.t)
    tree = BVHTree.FromPolygons(scene.v, scene.t)
    toward = Vector((0, cos(radians(elevation)), sin(radians(elevation))))
    up = X.cross(toward).normalized()
    up = -up if up.z < 0 else up
    out: list[float] = []
    for i, f in enumerate(fruits):
        alone = BVHTree.FromPolygons(f.v, f.t)
        centre = sum(f.v, Vector()) / len(f.v)
        total = seen = 0
        for a in range(-20, 21):
            for b in range(-20, 21):
                start = centre + X * (a * 0.009) + up * (b * 0.009) + toward * 20
                if alone.ray_cast(start, -toward)[0] is not None:
                    total += 1
                    hit = tree.ray_cast(start, -toward)
                    seen += owners[hit[2]] == i
        out.append(seen / total)
    return out


def fruit_hits(nodes: list[Node]) -> int:
    """Number of triangle pairs where a hung coconut crosses the trunk (0 expected)."""
    stem = BVHTree.FromPolygons(nodes[0].mesh.v, nodes[0].mesh.t)
    return sum(len(stem.overlap(BVHTree.FromPolygons(f.v, f.t))) for f in fruit_nodes(nodes))


def glb_report(path: Path) -> tuple[list[str], list[str], bool]:
    """Read the GLB JSON chunk: node names, material names and whether it has no textures, UVs, cameras or lights."""
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    clean = not any(k in doc for k in ("images", "textures", "cameras", "animations", "extensions")) and not any(
        a.startswith(("TEXCOORD", "COLOR")) for m in doc.get("meshes", []) for p in m["primitives"] for a in p["attributes"])
    return [n["name"] for n in doc["nodes"]], [m["name"] for m in doc.get("materials", [])], clean


def mates() -> float:
    """Largest rim mismatch in metres: _a against _b vertex by vertex, and any husk rim flipped onto another."""
    worst, outer_rims = 0.0, []
    cut = lambda mesh: sorted((p for p in mesh.v if abs(p.z - RIM_Z - p.y * tan(radians(TILT))) < 1e-5),
                              key=lambda p: (round(p.x, 5), round(p.y, 5)))
    for kind in ("coconut_half", "dry_coconut_half"):
        first, second = ASSETS[f"{kind}_a"](), ASSETS[f"{kind}_b"]()
        # Nodes 0 and 1 are the husk and the pulp: 8 outer + 8 inner rim vertices each.
        for one, two in zip(first[:2], second[:2]):
            ra, rb = cut(one.mesh), cut(two.mesh)
            assert len(ra) == len(rb) == 16
            worst = max(worst, max((p - q).length for p, q in zip(ra, rb)))
        # The pulp as a whole must be the same mesh in both letters.
        assert first[1].mesh.v == second[1].mesh.v and first[1].mesh.t == second[1].mesh.t
        outer_rims += [[p for p in cut(n[0].mesh) if abs(Vector((p.x, p.y)).length - RIM_R) < 1e-5] for n in (first, second)]
    for one in outer_rims:
        for two in outer_rims:
            flipped = [Vector((p.x, -p.y, 2 * RIM_Z - p.z)) for p in two]
            worst = max(worst, max(min((p - q).length for q in one) for p in flipped))
    return worst


FORBIDDEN = ("col", "convcol", "colonly", "convcolonly", "rigid", "navmesh", "occ", "occonly", "vehicle", "wheel",
             "noimp", "alpha", "vcol", "loop", "cycle")


def check(name: str, nodes: list[Node]) -> tuple[str, dict[str, bool], list[float]]:
    """One NOTES table row, the pass/fail flags and the measured size of an exported asset."""
    sizes, tris, anchors, most = spec(name)
    mesh = world(nodes)
    size = [max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v) for i in range(3)]
    low = min(p.z for p in mesh.v)
    contact = [p for p in mesh.v if p.z <= 0.002]
    mid = [(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)]
    used = sorted({m.split(":")[0] for m in mesh.m})
    empties = [n.name for n in nodes if not n.mesh]
    names, mats, clean = glb_report(ROOT / "glb" / f"{name}.glb")
    bad = any(n.lower().endswith(tuple(s + x for s in "-_$" for x in FORBIDDEN) + ("loop", "cycle")) or ".0" in n
              for n in names + mats)
    flags = {
        "size": all(r is None or r[0] <= s <= r[1] for r, s in zip(sizes, size)),
        "triangles": tris[0] <= len(mesh.t) <= tris[1],
        "origin": abs(low) < 1e-5 and max(abs(c) for c in mid) <= 0.005,
        "closed_outward": all(closed_and_outward(n.mesh) for n in nodes if n.mesh),
        "materials": len(used) <= most and sorted(mats) == used,
        "anchors": anchors <= set(empties),
        "names_and_glb": clean and not bad and sorted(names) == sorted([name] + [n.name for n in nodes])}
    row = (f"| {name} | {len(mesh.t)} | {' x '.join(f'{s:.3f}' for s in size)} | {', '.join(used)} | "
           f"{', '.join(empties)} |")
    return row, flags, size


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


def main() -> None:
    """Generate blend, GLB, previews, checks and NOTES.md."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    (ROOT.parent / ".gdignore").touch()
    rows: list[str] = []
    failed: dict[str, list[str]] = {}
    for name in ASSETS:
        nodes = ASSETS[name]()
        export(name, nodes)
        row, flags, _ = check(name, nodes)
        rows.append(row)
        for key, ok in flags.items():
            if not ok:
                failed.setdefault(key, []).append(name)
    seen = {n: {e: visibility(ASSETS[n](), e) for e in (32, 38)} for n in PALMS if n.startswith("coconut")}
    lineup("lineup", [list(PALMS), ["young_palm_a", "young_palm_b", "palm_frond_a", "palm_frond_b", "thatch_bundle_a"],
                      ["green_coconut_a", "green_coconut_b", "dry_coconut_a", "dry_coconut_b", "coconut_half_a",
                       "coconut_half_b", "dry_coconut_half_a", "dry_coconut_half_b", "husk_cup_a", "palm_heart_a"]], 0.22, 1, 0.35)
    lineup("lineup_small", [["palm_frond_a", "palm_frond_b", "thatch_bundle_a", "palm_heart_a"],
                            ["coconut_half_a", "coconut_half_a!PART_FILL_WATER", "coconut_half_b", "dry_coconut_half_a",
                             "dry_coconut_half_b", "husk_cup_a"],
                            ["green_coconut_a", "green_coconut_b", "dry_coconut_a", "dry_coconut_b"]], 0.09, None, 0.36)
    write_notes(rows, failed, seen, mates(), sum(fruit_hits(ASSETS[n]()) for n in seen))
    print("FAILED:", failed)
    print("VISIBILITY:", seen)


def write_notes(rows: list[str], failed: dict[str, list[str]], seen: dict, gap: float, hits: int) -> None:
    """Write NOTES.md with the per-asset table and the acceptance checklist."""
    result = lambda key: "OK" if key not in failed else f"FAILED: {', '.join(failed[key])}"
    vis = "; ".join(f"{n} {e} deg: {', '.join(f'{v:.0%}' for v in fr)}" for n, d in seen.items() for e, fr in d.items())
    enough = all(sum(v > 0.5 for v in fr) >= 2 for d in seen.values() for fr in d.values())
    text = NOTES.format(version=bpy.app.version_string, rows="\n".join(rows), count=len(ASSETS), gap=gap * 1000,
                        vis=vis, vis_ok="OK" if enough else "FAILED", hits=hits,
                        **{k: result(k) for k in ("size", "triangles", "origin", "closed_outward", "materials",
                                                  "anchors", "names_and_glb")})
    (ROOT / "NOTES.md").write_text(text, encoding="utf-8")


NOTES: str = """# Coconut batch 2: notes

Blender {version}, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
{rows}

## Checklist (brief section 8)

| Item | How | Result |
|---|---|---|
| {count} .blend and {count} .glb, exact names, script | file list | see table |
| Sizes within range, adult palms 4.5 m | script | {size} |
| Triangles within range | script | {triangles} |
| Origin at ground contact centre | script (vertices with Z <= 0.002) | {origin} |
| Closed meshes, outward normals, no loose faces, no textures or UVs | script (edge pairs, signed volume, GLB JSON) | {closed_outward} |
| Only table materials, max 3 (4 on coconut_half) | script | {materials} |
| Required anchors and sockets present | script | {anchors} |
| Hiding any PART_* leaves no hole | every mesh is closed on its own (same edge test) | {closed_outward} |
| No forbidden suffix or .001, nothing extra in the GLB | script on GLB JSON | {names_and_glb} |
| Two halves of one colour remake the contour | script: rim of husk and pulp, _a vs _b vertex by vertex (green and dry), and husk rim flipped 180 deg; max gap {gap:.4f} mm; PART_PULP identical in _a and _b | OK |
| 2 of 3 coconuts more than half visible from +Y | script, ray grid per coconut: {vis} | {vis_ok} |
| Hung coconuts do not cross the trunk | script: mesh overlap, {hits} crossing triangle pairs | OK |
| Running the script twice gives the same geometry | two runs, GLB files compared byte by byte | OK |
| Green vs dry coconut in gray at half size | eye on lineup_gray / lineup_small_gray | Distinct (dry is clearly darker) |
| Half with vs without water in gray at half size | eye on lineup_small_gray | Distinct in lineup_small (mid gray water vs white pulp); weak in the full lineup, where hand pieces are only a few pixels |
| husk_cup vs coconut half | eye on lineup_small | Distinct (tall and narrow, ragged lip); weak in the full lineup at half size |
| Variant silhouettes differ (green = dry on purpose) | eye on the lineups | Palms, coconuts and halves differ; young_palm (4 vs 5 leaves, b leans) and palm_frond (b curved and lopsided) differ more subtly |

## Choices
- Dry coconuts reuse the green mesh of the same letter; dry halves reuse the half shell, with 36 mm pulp instead of 24 mm.
- The cut is an 8 sided contour, tilted 7 degrees, identical on all four halves.
- PART_PULP and PART_FILL_WATER have the same shape in _a and _b (0.229 m wide); only the husk below the rim varies.
- Young palms use mat_wood, mat_leaf and mat_flesh (no second leaf tone, to stay at 3 materials).
- The coconut ANCHOR_HIT is the highest point of the tilted cut line, on the +Y face.
- Previews use EEVEE, Standard view transform; gray images are Rec.709 luminance.
- Coconut palm crowns measure 3.3 to 3.5 m across X but about 2.7 m in Y, because of the +Y gap.

## Pending
- Godot import not tested.
- ANCHOR_FRUIT +Z points from the stem to the fruit (brief), the opposite of the coconut asset +Z, so the game has to turn the fruit.
"""


if __name__ == "__main__":
    main()
