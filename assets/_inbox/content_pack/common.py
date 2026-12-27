"""Shared helpers of the content pack batch: materials, shapes, resting pose, export and checks.

How it works and how it was kept compact (step by step):
1. export, node tree and Blender scene come from the crate generator, triangle mesh and primitives from the landscape one;
2. five shapes cover almost every model: ``blob`` (jittered hull), ``lathe`` (swept profile, also hollow), ``block``
   (chamfered box), ``rope`` (tube along points) and ``leaf`` (flat blade);
3. ``build`` collects the parts of an asset and drops it to the ground, so no model places itself by hand;
4. ``check`` reads the same node list that was exported.

Example: a two material stone with a grip anchor
    body = blob(Random("x"), Vector((0, 0, .05)), .1, .08, .06, mat="mat_stone")
    export("x", build([("body", body)], c.empty("ANCHOR_GRIP", 0, 0, .1)))
"""
from __future__ import annotations

import sys
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Callable, Sequence

# Sibling generators hold the shared code; no bytecode folders are left next to them.
sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path[:0] = [str(ROOT), str(ROOT.parent / "crate"), str(ROOT.parent / "landscape")]
import generate_crate as c  # noqa: E402  (bpy is imported in there, before mathutils)
import generate_landscape as land  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

Mesh, Node, empty = land.Mesh, c.Node, c.empty
X, Y, Z = land.X, land.Y, land.Z
hull, loft, tube, clip, solidify, outward, dome, frame = (
    land.hull, land.loft, land.tube, land.clip, land.solidify, land.outward, land.dome, land.frame)
# Export writes next to this package.
c.ROOT = ROOT

# Slot name (":variant" keeps the slot name and changes the colour) -> (linear RGB, roughness, alpha).
c.MATERIALS.update({key: (rgb, rough, alpha) for key, rgb, rough, alpha in (
    ("mat_sand", (0.720, 0.560, 0.320), 0.95, 1), ("mat_sand_dark", (0.300, 0.200, 0.095), 0.95, 1),
    ("mat_shell", (0.830, 0.740, 0.640), 0.55, 1), ("mat_shell_pink", (0.720, 0.330, 0.270), 0.55, 1),
    ("mat_shell_grey", (0.270, 0.280, 0.270), 0.70, 1), ("mat_shell_dark", (0.075, 0.072, 0.075), 0.70, 1),
    ("mat_flesh", (0.810, 0.360, 0.130), 0.60, 1), ("mat_flesh:guava", (0.490, 0.560, 0.040), 0.50, 1),
    ("mat_flesh_core", (0.850, 0.450, 0.330), 0.60, 1), ("mat_flesh:grub", (0.830, 0.690, 0.400), 0.45, 1),
    ("mat_wood", (0.434, 0.216, 0.065), 0.85, 1), ("mat_wood_dark", (0.155, 0.069, 0.023), 0.85, 1),
    ("mat_wood_light", (0.650, 0.420, 0.180), 0.80, 1), ("mat_char", (0.012, 0.010, 0.009), 0.90, 1), ("mat_cloth_patch", (0.070, 0.180, 0.300), 0.90, 1),
    ("mat_wood_paint", (0.130, 0.330, 0.400), 0.75, 1),
    ("mat_wood:tar", (0.038, 0.026, 0.020), 0.55, 1), ("mat_fiber", (0.560, 0.400, 0.140), 0.90, 1),
    ("mat_fiber_dark", (0.230, 0.130, 0.040), 0.90, 1), ("mat_net", (0.170, 0.250, 0.140), 0.90, 1),
    ("mat_fiber:coir", (0.220, 0.095, 0.028), 0.95, 1), ("mat_leaf", (0.112, 0.254, 0.023), 0.80, 1),
    ("mat_leaf_light", (0.260, 0.440, 0.040), 0.80, 1), ("mat_leaf:wrack", (0.105, 0.058, 0.012), 0.25, 1),
    ("mat_leaf_wet", (0.220, 0.135, 0.018), 0.25, 1), ("mat_leaf_moss", (0.150, 0.190, 0.022), 0.90, 1), ("mat_petal", (0.400, 0.190, 0.660), 0.60, 1),
    ("mat_petal_light", (0.700, 0.520, 0.830), 0.60, 1), ("mat_soil", (0.074, 0.038, 0.018), 0.95, 1),
    ("mat_soil_dark", (0.030, 0.017, 0.010), 0.95, 1), ("mat_husk", (0.250, 0.120, 0.035), 0.85, 1),
    ("mat_husk_light", (0.620, 0.420, 0.160), 0.85, 1), ("mat_cloth", (0.624, 0.546, 0.381), 0.90, 1),
    ("mat_cloth:red", (0.420, 0.085, 0.060), 0.92, 1), ("mat_cloth:blue", (0.070, 0.235, 0.330), 0.90, 1),
    ("mat_paint", (0.480, 0.038, 0.028), 0.60, 1), ("mat_metal", (0.085, 0.085, 0.095), 0.55, 1),
    ("mat_metal:rust", (0.270, 0.090, 0.028), 0.80, 1), ("mat_metal_rust_dark", (0.090, 0.032, 0.014), 0.85, 1),
    ("mat_brass", (0.135, 0.380, 0.290), 0.55, 1), ("mat_brass_light", (0.600, 0.420, 0.110), 0.35, 1),
    ("mat_glass", (0.650, 0.800, 0.520), 0.10, 0.40), ("mat_water", (0.275, 0.597, 0.745), 0.15, 1),
    ("mat_clay", (0.520, 0.215, 0.060), 0.90, 1), ("mat_clay_dark", (0.200, 0.068, 0.022), 0.90, 1),
    ("mat_stone", (0.275, 0.242, 0.195), 0.85, 1), ("mat_stone_dark", (0.140, 0.122, 0.100), 0.90, 1),
    ("mat_stone:cream", (0.700, 0.580, 0.350), 0.60, 1), ("mat_stone_wet", (0.360, 0.290, 0.175), 0.18, 1),
    ("mat_bone", (0.790, 0.720, 0.520), 0.70, 1), ("mat_bone_dark", (0.120, 0.080, 0.042), 0.80, 1),
    ("mat_leather", (0.170, 0.062, 0.022), 0.75, 1), ("mat_resin", (0.720, 0.290, 0.012), 0.08, 1),
    ("mat_resin_light", (0.920, 0.560, 0.050), 0.08, 1), ("mat_salt", (0.900, 0.900, 0.870), 0.35, 1),
    ("mat_salt_shade", (0.610, 0.660, 0.680), 0.45, 1), ("mat_guano", (0.860, 0.870, 0.800), 0.40, 1),
    ("mat_guano_dark", (0.300, 0.330, 0.250), 0.60, 1), ("mat_feather", (0.560, 0.600, 0.640), 0.85, 1))})


def jitter(rng: Random, amount: float) -> Vector:
    """Small random offset."""
    return Vector([rng.uniform(-amount, amount) for _ in range(3)])


def merge(*meshes: Mesh) -> Mesh:
    """Several shells in one mesh."""
    out = Mesh()
    for m in meshes:
        out.add(m)
    return out


def blob(rng: Random, at: Vector, rx: float, ry: float, rz: float, n: int = 20, mat: str = "mat_stone",
         wobble: float = 0.14, floor: float = -1.0) -> Mesh:
    """Faceted lump: hull of jittered points on an ellipsoid; ``floor`` (-1..1) flattens the bottom."""
    pts = [Vector((d.x * rx, d.y * ry, max(d.z, floor) * rz)) * (1 + rng.uniform(-wobble, wobble))
           for d in dome(n, -1.0)]
    return hull([at + p for p in pts], mat)


def lathe(rng: Random, profile: Sequence[tuple[float, float]], sides: int, mats: str | Sequence[str],
          wobble: float = 0.04, at: Vector = Vector(), squash: float = 1.0) -> Mesh:
    """Solid of revolution. ``profile`` = (radius, z) from the bottom; going back down inside makes a hollow vessel.

    ``mats`` is one name or [bottom cap, one per band, top cap].
    """
    phase = [rng.uniform(-0.12, 0.12) for _ in range(sides)]
    scale = [1 + rng.uniform(-wobble, wobble) for _ in range(sides)]
    rings = [[at + Vector((r * scale[k] * cos(a), r * scale[k] * sin(a) * squash, z))
              for k, a in enumerate(2 * pi * i / sides + phase[i] for i in range(sides))] for r, z in profile]
    names = [mats] * (len(profile) + 1) if isinstance(mats, str) else list(mats)
    return outward(loft(rings, names))


def block(centre: Vector, size: tuple[float, float, float], mat: str, bevel: float = 0.01, rng: Random | None = None,
          warp: float = 0.0, turn: Matrix | None = None) -> Mesh:
    """Chamfered box: hull of three points per corner; ``warp`` moves each corner for a hand made look."""
    pts: list[Vector] = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                corner = Vector((sx * size[0] / 2, sy * size[1] / 2, sz * size[2] / 2))
                corner += jitter(rng, warp) if rng and warp else Vector()
                pts += [corner - Vector([(sx, sy, sz)[i] * bevel if i == k else 0 for i in range(3)]) for k in range(3)]
    return hull([centre + ((turn @ p) if turn else p) for p in pts], mat)


def rope(path: Sequence[Vector], radius: float, mat: str, sides: int = 5, taper: float = 1.0) -> Mesh:
    """Tube along the points; the radius goes from ``radius`` to ``radius * taper``."""
    n = max(len(path) - 1, 1)
    return tube([Vector(p) for p in path], [radius * (1 + (taper - 1) * i / n) for i in range(len(path))], sides, (mat,))


def arc(centre: Vector, r: float, start: float, end: float, steps: int, u: Vector = X, v: Vector = Y) -> list[Vector]:
    """Points of an arc (degrees) in the plane (u, v)."""
    return [centre + (u * cos(a) + v * sin(a)) * r
            for a in (radians(start + (end - start) * i / steps) for i in range(steps + 1))]


def leaf(path: Sequence[Vector], widths: Sequence[float], mat: str, thick: float = 0.008, up: Vector = Z) -> Mesh:
    """Flat tapered blade along the path (diamond section, pointed end)."""
    rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = t.cross(up)
        side = side.normalized() if side.length > 1e-6 else t.orthogonal().normalized()
        n = side.cross(t).normalized()
        w = max(widths[i], 0.004) / 2
        rings.append([p - side * w, p - n * thick / 2, p + side * w, p + n * thick / 2])
    return outward(loft(rings, [mat] * (len(rings) + 1)))


def build(parts: Sequence[tuple[str, Mesh]], *extra: Node, ground: bool = True) -> list[Node]:
    """Nodes of an asset from (name, mesh) parts plus empties or placed nodes, resting on Z = 0 at the origin."""
    nodes = [Node(name, mesh) for name, mesh in parts] + list(extra)
    if not ground:
        return nodes
    pts = c.world(nodes).v
    low = min(p.z for p in pts)
    contact = [p for p in pts if p.z - low <= 0.002]
    shift = Vector([*origin_of(pts, contact), low])
    for n in nodes:
        # Parts modelled in asset space move their vertices, placed nodes and empties move their location.
        if n.parent:
            continue
        if n.mesh and n.loc.length == 0:
            n.mesh = n.mesh.moved(lambda p: p - shift)
        else:
            n.loc = n.loc - shift
    return nodes


def origin_of(points: Sequence[Vector], contact: Sequence[Vector]) -> list[float]:
    """X, Y of the origin: middle of the ground contact, or of the footprint when the two are over 3 cm apart.

    A single pebble or clod a hair below the rest used to be the whole "contact", which left the origin on it.
    """
    def middle(of: Sequence[Vector]) -> list[float]:
        return [(min(p[i] for p in of) + max(p[i] for p in of)) / 2 for i in range(2)]

    near, whole = middle(contact), middle(points)
    return near if max(abs(a - b) for a, b in zip(near, whole)) <= 0.03 else whole


def size_of(nodes: list[Node]) -> tuple[float, float, float]:
    """X, Y, Z extent of the visible meshes."""
    pts = c.world(nodes).v
    return tuple(max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3))


def check(name: str, nodes: list[Node], tier: str, required: str) -> dict[str, object]:
    """Measures and pass/fail flags of one exported asset (reads the GLB for names and materials)."""
    every = c.world(nodes)
    size = size_of(nodes)
    biggest = max(size)
    mid = origin_of(every.v, [p for p in every.v if p.z <= 0.002])
    names, mats, clean, doc = c.glb_report(ROOT / "glb" / f"{name}.glb")
    bad = any(n.lower().endswith(tuple(s + x for s in "-_$" for x in c.FORBIDDEN) + ("loop", "cycle")) or ".0" in n
              for n in names + mats)
    empties = [n.name for n in nodes if not n.mesh]
    flags = {
        "tier": {"S": biggest <= 0.36, "M": 0.35 <= biggest <= 1.25, "L": biggest > 1.2, "-": True}[tier],
        "origin": abs(min(p.z for p in every.v)) < 1e-5 and max(abs(v) for v in mid) <= 0.005,
        "closed": all(c.closed_and_outward(n.mesh) for n in nodes if n.mesh),
        "materials": len(mats) <= 4,
        "anchors": set(required.split()) <= set(empties),
        "glb": clean and not bad and sorted(names) == sorted([name] + [n.name for n in nodes])}
    return {"size": size, "tris": sum(len(n.mesh.t) for n in nodes if n.mesh), "mats": sorted(mats),
            "empties": empties, "parts": [n.name for n in nodes if n.mesh], "flags": flags}
