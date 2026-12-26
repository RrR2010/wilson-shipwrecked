"""Generate the Wilson Shipwrecked "states and assembly" batch (15 assets), previews, checks and NOTES.md.

Brief: docs/art/briefs/BRIEF_LOTE_MONTAGEM.md; rules: docs/art/MODELING_CONVENTIONS.md section 9.
Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_assembly.py
or, with the official ``bpy`` module installed,  python generate_assembly.py

How it works and how it was kept compact (step by step):
1. export, node tree, camera and render come from the crate generator; geometry primitives from the landscape one;
2. the drained halves reuse the coconut husk untouched, so shell and rim match the intact half exactly;
3. the cracked crates call the intact crate builder with its board maker swapped, so sizes and anchors match;
4. every other asset is made of five small helpers: hoop, revolve, capped, strip and pebble;
5. variants are one builder with a flag, and all checks and NOTES.md are computed from the same node lists.

Example, one asset only:
    python -c "import generate_assembly as a; a.c.export('round_stone_a', a.ASSETS['round_stone_a']())"
"""
from __future__ import annotations

import sys
from math import atan2, cos, hypot, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Callable

# Sibling generators hold the shared code; their folders go on the path before importing them (no bytecode
# folders are left next to them).
sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
INBOX: Path = ROOT.parent
sys.path[:0] = [str(INBOX / name) for name in ("crate", "coconut", "landscape")]
import generate_crate as c  # noqa: E402  (bpy is imported in there, before mathutils)
import generate_coconut as coco  # noqa: E402
import generate_landscape as land  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.geometry import tessellate_polygon  # noqa: E402

Mesh, Node, empty = land.Mesh, c.Node, c.empty
X, Y, Z = land.X, land.Y, land.Z

# Export and render helpers of the crate module now write next to this script.
c.ROOT = ROOT
# Slot name (":variant" keeps the slot and changes the colour) -> (linear RGB, roughness, alpha).
c.MATERIALS.update({key: (rgb, rough, 1.0) for key, rgb, rough in (
    ("mat_fiber", (0.114, 0.275, 0.042), 0.85), ("mat_fiber:rope", (0.690, 0.520, 0.250), 0.90),
    ("mat_fiber_dark", (0.400, 0.270, 0.105), 0.90), ("mat_leaf", (0.112, 0.254, 0.023), 0.80),
    ("mat_leaf_straw", (0.624, 0.361, 0.091), 0.85), ("mat_leaf_straw_dark", (0.360, 0.190, 0.045), 0.85),
    ("mat_soil", (0.144, 0.076, 0.037), 0.95), ("mat_soil_dark", (0.070, 0.038, 0.020), 0.95),
    ("mat_sand", (0.720, 0.600, 0.430), 0.95), ("mat_sand:wet", (0.300, 0.215, 0.125), 0.60),
    ("mat_stone", (0.275, 0.242, 0.195), 0.85), ("mat_stone_dark", (0.140, 0.122, 0.100), 0.90),
    ("mat_stone_light", (0.420, 0.370, 0.285), 0.85), ("mat_cloth", (0.624, 0.546, 0.381), 0.90),
    ("mat_cloth_shade", (0.420, 0.355, 0.235), 0.90), ("mat_cloth_blue", (0.078, 0.155, 0.296), 0.90),
    ("mat_husk", (0.275, 0.376, 0.028), 0.85), ("mat_husk_rim", (0.565, 0.323, 0.107), 0.85),
    ("mat_flesh", (0.888, 0.823, 0.738), 0.60), ("mat_flesh_shade", (0.624, 0.440, 0.200), 0.60))})

# Stake and pole nominal radius: everything that wraps or holds a stick uses it.
STICK_R: float = 0.035
# Draped cloth: support pole positions (X) and pole axis height.
POLE_X, POLE_Z = 0.45, 0.25


# ---------------------------------------------------------------- helpers

def as_mesh(mesh) -> Mesh:
    """Any generator's triangle mesh as the landscape Mesh (same three lists)."""
    return Mesh([p.copy() for p in mesh.v], [list(t) for t in mesh.t], list(mesh.m))


def jitter(rng: Random, amount: float) -> Vector:
    """Small random offset."""
    return Vector([rng.uniform(-amount, amount) for _ in range(3)])


def stitch(rings: list[list[Vector]], mats: list[str], wrap: bool = False) -> Mesh:
    """Triangulated bands between equal rings; ``wrap`` also joins the last ring to the first."""
    n = len(rings[0])
    mesh = Mesh([p for r in rings for p in r])
    for b in range(len(rings) - (0 if wrap else 1)):
        nxt = (b + 1) % len(rings)
        for i in range(n):
            a0, a1, c0, c1 = b * n + i, b * n + (i + 1) % n, nxt * n + i, nxt * n + (i + 1) % n
            mesh.t += [[a0, a1, c0], [c0, a1, c1]]
            mesh.m += [mats[b % len(mats)]] * 2
    return mesh


def capped(rings: list[list[Vector]], mats: list[str], cap: str | None = None) -> Mesh:
    """Closed shell through the rings with tessellated end caps (concave outlines are fine)."""
    n = len(rings[0])
    mesh = stitch(rings, mats)
    for first, ring, sign, mat in ((0, rings[0], -1, cap or mats[0]),
                                   ((len(rings) - 1) * n, rings[-1], 1, cap or mats[-1])):
        # Area normal of the whole outline (Newell): end cap triangles follow it, start cap ones oppose it.
        area = sum((p.cross(q) for p, q in zip(ring, ring[1:] + ring[:1])), Vector())
        for tri in tessellate_polygon([ring]):
            a, b, d = (first + i for i in tri)
            turn = (mesh.v[b] - mesh.v[a]).cross(mesh.v[d] - mesh.v[a]).dot(area) * sign
            mesh.t.append([a, b, d] if turn > 0 else [a, d, b])
            mesh.m.append(mat)
    return land.outward(mesh)


def hoop(path: list[Vector], radius: float, mat: str, sides: int = 4) -> Mesh:
    """Closed rope loop through the path points."""
    centre = sum(path, Vector()) / len(path)
    rings = []
    for i, p in enumerate(path):
        t = (path[(i + 1) % len(path)] - path[i - 1]).normalized()
        out = p - centre
        out = (out - t * out.dot(t)).normalized()
        side = t.cross(out)
        rings.append([p + (out * cos(2 * pi * k / sides) + side * sin(2 * pi * k / sides)) * radius for k in range(sides)])
    return land.outward(stitch(rings, [mat], wrap=True))


def revolve(rng: Random, profile: list[tuple[float, float]], count: int, mats: list[str], wobble: float,
            fixed: tuple[int, ...] = ()) -> Mesh:
    """Ring shaped solid: a closed (radius, z) profile swept around Z; ``fixed`` points are not jittered."""
    rings = []
    for k in range(count):
        a, q = 2 * pi * k / count, 1 + rng.uniform(-wobble, wobble)
        rings.append([Vector((r * (1 if i in fixed else q) * cos(a), r * (1 if i in fixed else q) * sin(a), z))
                      for i, (r, z) in enumerate(profile)])
    # One material per profile edge, repeated around the sweep.
    mesh = stitch(rings, ["x"], wrap=True)
    n = len(profile)
    mesh.m = [mats[(i // 2) % n] for i in range(len(mesh.t))]
    return land.outward(mesh)


def strip(path: list[Vector], widths: list[float], lift: Vector, mat: str) -> Mesh:
    """Low ridge or painted line: triangular section along the path, ``lift`` raises its crest."""
    rings = []
    for i, (p, w) in enumerate(zip(path, widths)):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = t.cross(lift).normalized() * w / 2
        rings.append([p - side, p + side, p + lift])
    return capped(rings, [mat] * (len(path) - 1))


def pebble(rng: Random, at: Vector, rx: float, height: float, mat: str = "mat_stone") -> Mesh:
    """Small flat bottomed faceted stone sitting on ``at``."""
    pts = [at + Vector((d.x * rx, d.y * rx * 0.8, max(d.z, -0.2) * height * 0.8 + height * 0.16)) * 1
           + Vector() for d in land.dome(14, -0.6)]
    pts = [at + (p - at) * rng.uniform(0.85, 1.12) for p in pts]
    low = min(p.z for p in pts)
    return land.hull([Vector((p.x, p.y, max(p.z - low + at.z, at.z))) for p in pts], mat)


def paint_up(mesh: Mesh, rng: Random, mat: str, share: float) -> Mesh:
    """Recolour a random share of the triangles (mottled stone, mud, cloth)."""
    mesh.m = [mat if rng.random() < share else m for m in mesh.m]
    return mesh


# ---------------------------------------------------------------- assembly pieces

def knot_wrap(vine: bool) -> list[Node]:
    """Lashing around a stick along Y: tight turns, a knot on +Z and two loose ends; origin at the ring centre."""
    rng = Random(f"knot_{vine}")
    r, main = (0.0085, "mat_fiber") if vine else (0.0120, "mat_fiber:rope")
    mats = (main,) if vine else (main, main, "mat_fiber_dark")
    turns, steps, out = (4.5 if vine else 4.0), 11, Mesh()
    radius = STICK_R + r + 0.0006
    # Helix around the stick; a vine wanders and thickens unevenly, rope stays regular and twisted.
    count = int(turns * steps)
    path = [Vector((cos(a) * q, y, sin(a) * q)) for a, y, q in (
        (2 * pi * turns * i / count, -0.042 + 0.084 * i / count + (rng.uniform(-0.006, 0.006) if vine else 0),
         radius + (rng.uniform(0, 0.005) if vine else rng.uniform(0, 0.001))) for i in range(count + 1))]
    out.add(land.tube(path, [r * (rng.uniform(0.75, 1.2) if vine else 1.0) for _ in path], 5, mats, 0.0 if vine else 0.55))
    # One crossing turn that binds the coil, climbing from one edge to the other.
    cross = [Vector((cos(a) * (radius + r * 1.2), -0.045 + 0.09 * i / 14, sin(a) * (radius + r * 1.2)))
             for i, a in ((i, radians(20 + 140 * i / 14)) for i in range(15))]
    out.add(land.tube(cross, [r * 0.8] * len(cross), 5, mats, 0.0 if vine else 0.55))
    # Knot: a lumpy bead plus a small loop, on top of the ring.
    top = Vector((0.006, 0, radius + r * 1.4))
    out.add(land.hull([top + Vector((d.x * 0.021, d.y * 0.018, d.z * 0.014)) * rng.uniform(0.8, 1.15)
                       for d in land.dome(20, -1.0)], main))
    out.add(hoop([top + Vector((cos(a) * 0.020, sin(a) * 0.013, 0.004 + 0.004 * cos(a)))
                  for a in (2 * pi * i / 8 for i in range(8))], r * 0.55, main))
    # Loose ends leave the knot and hang outside the stick, one to each side.
    for side, length, y in ((1, 0.100, 0.026), (-1, 0.072, -0.030)):
        end = [top, top + Vector((side * 0.035, y * 0.6, -0.004)), top + Vector((side * 0.058, y, -0.035)),
               top + Vector((side * 0.066, y * 1.4, -length))]
        out.add(land.tube(end, [r * 0.85, r * 0.75, r * 0.65, r * 0.55], 5, mats, 0.0 if vine else 0.55))
        tip = end[-1]
        if vine:
            out.add(land.leaf(tip + Vector((0, 0, 0.004)), 0.0 if side > 0 else pi, 0.055, 0.032, 0.006, 0.026))
        else:
            # Frayed rope end: three thin strands.
            for k in (-1, 0, 1):
                out.add(land.tube([tip, tip + Vector((side * 0.006 * (k + 1), k * 0.008, -0.022))], [0.004, 0.0012], 3,
                                  ("mat_fiber_dark",)))
    return [Node("body", out)]


def post_mound() -> list[Node]:
    """Turned earth and pebbles around the foot of a planted stick; the hole has the stick radius."""
    rng = Random("post_mound")
    hole = STICK_R + 0.001
    body = revolve(rng, [(hole, 0.0), (0.175, 0.0), (0.140, 0.026), (0.092, 0.058), (0.055, 0.050), (hole, 0.024)], 16,
                   ["mat_soil", "mat_soil", "mat_soil", "mat_soil_dark", "mat_soil", "mat_soil_dark"], 0.14, (0, 1, 5))
    for i in range(6):
        a = 2 * pi * i / 6 + rng.uniform(-0.3, 0.3)
        q = rng.uniform(0.11, 0.17)
        height = 0.026 * (0.175 - q) / 0.035 if q > 0.14 else 0.026 + 0.032 * (0.14 - q) / 0.048
        body.add(pebble(rng, Vector((q * cos(a), q * sin(a), max(height - 0.006, 0.004))), rng.uniform(0.022, 0.034),
                        rng.uniform(0.036, 0.052)))
    for i in range(9):
        a, q = rng.uniform(0, 2 * pi), rng.uniform(0.06, 0.15)
        at = Vector((q * cos(a), q * sin(a), 0.022 + max(0, 0.13 - q) * 0.3))
        body.add(land.hull([at + jitter(rng, 0.018) for _ in range(9)], "mat_soil_dark" if i % 2 else "mat_soil"))
    return [Node("body", body)]


def thatch_panel(letter: str) -> list[Node]:
    """1.0 x 0.7 roof or mattress piece: a shared stepped base (identical side faces) under three leaf courses."""
    rng = Random(f"thatch_{letter}")
    # Side profile (y, z), counter-clockwise: flat bottom and three steps; both sides of both panels use it.
    # (The step roots differ by a millimetre so that no three points line up in the side faces.)
    profile = [(-0.35, 0.0), (0.35, 0.0), (0.35, 0.016), (0.13, 0.036), (0.13, 0.018), (-0.10, 0.036),
               (-0.10, 0.015), (-0.33, 0.036), (-0.35, 0.011)]
    stations = []
    for i, x in enumerate((-0.5, -0.25, 0.0, 0.25, 0.5)):
        stations.append([Vector((x, y, z + (rng.uniform(-0.004, 0.006) if 0 < i < 4 and z > 0 else 0))) for y, z in profile])
    body = capped(stations, ["mat_leaf_straw_dark"] * 4)
    green = 0.12 if letter == "a" else 0.30
    # Courses from the eave (-Y) to the ridge (+Y): each upper course overlaps the one below it.
    for course, (top, reach) in enumerate(((-0.10, 0.26), (0.13, 0.30), (0.34, 0.30))):
        for k in range(15):
            x = -0.437 + 0.0625 * k + rng.uniform(-0.012, 0.012)
            start = Vector((x, top + rng.uniform(-0.03, 0.01), 0.026 + 0.004 * (k % 2)))
            tip = Vector((x + rng.uniform(-0.035, 0.035), max(top - reach + rng.uniform(-0.05, 0.03), -0.385),
                          0.044 + rng.uniform(-0.004, 0.012)))
            tip.x = max(-0.470, min(0.470, tip.x))
            spine = [start.lerp(tip, s) + Z * 0.016 * sin(pi * s) for s in (0.0, 0.4, 0.75, 1.0)]
            mat = "mat_leaf" if rng.random() < green else "mat_leaf_straw"
            body.add(land.blade(spine, [0.050, rng.uniform(0.062, 0.080), 0.045], 0.011,
                                (mat, mat, "mat_leaf_straw_dark" if mat != "mat_leaf" else mat)))
    # One crooked batten holds the middle course, held down by two straw ties.
    batten = [Vector((x, 0.075 + rng.uniform(-0.012, 0.012), 0.070)) for x in (-0.485, -0.2, 0.1, 0.485)]
    body.add(land.tube(batten, [0.015, 0.017, 0.016, 0.013], 5, ("mat_wood",)))
    for x in (-0.31 + rng.uniform(-0.04, 0.04), 0.29 + rng.uniform(-0.04, 0.04)):
        body.add(hoop([Vector((x, 0.075 + 0.024 * cos(a), 0.060 + 0.028 * sin(a)))
                       for a in (2 * pi * i / 8 for i in range(8))], 0.008, "mat_leaf_straw_dark"))
    top = max(p.z for p in body.v)
    return [Node("body", body), empty("ANCHOR_SIT", 0, -0.02, top)]


def cloth_under(x: float, y: float) -> float:
    """Underside height of the draped tarp: wraps both poles, sags between them and falls to the ground outside."""
    dx = abs(x) - POLE_X
    wrap = STICK_R + 0.006
    if abs(dx) <= 0.030:
        return POLE_Z + (wrap * wrap - dx * dx) ** 0.5
    if dx > 0:
        # Outer flap: eased fall from the pole to the ground.
        s = min((dx - 0.030) / (0.25 - 0.030), 1.0)
        return (POLE_Z + (wrap * wrap - 0.0009) ** 0.5) * (1 - s ** 1.35)
    s = x / (POLE_X - 0.030)
    return POLE_Z + (wrap * wrap - 0.0009) ** 0.5 - 0.145 * (1 - s * s) * (0.72 + 0.28 * cos(pi * y))


def cloth_draped() -> list[Node]:
    """1.4 x 1.0 tarp laid over two sticks: wrinkled, patched and tied at the corners."""
    rng = Random("cloth_draped")
    xs = (-0.70, -0.63, -0.56, -0.50, -0.45, -0.40, -0.29, -0.15, 0.0, 0.15, 0.29, 0.40, 0.45, 0.50, 0.56, 0.63, 0.70)
    ys = [-0.5 + i / 8 for i in range(9)]
    thick = 0.012

    def point(i: int, j: int) -> Vector:
        """Top surface vertex: the underside plus thickness, wrinkled away from the poles and the ground edge."""
        x, y = xs[i], ys[j]
        free = 0.0 if abs(abs(x) - POLE_X) <= 0.05 or abs(x) >= 0.69 else 1.0
        wave = free * 0.012 * sin(9 * y + 4 * x) + free * rng.uniform(-0.004, 0.008)
        edge = 0.0 if 0 < j < 8 else (0.009 * cos(23 * abs(x)) - 0.007) * (1 if j else -1)
        # Every other edge vertex of the flaps lifts a little, the rest touch the ground on both sides.
        lift = 0.020 if abs(x) >= 0.69 and j % 2 else 0.0
        return Vector((x, y + edge, cloth_under(x, y) + thick + wave + lift))

    sheet = Mesh()
    sheet.v = [point(i, j) for j in range(9) for i in range(len(xs))]
    w = len(xs)
    for j in range(8):
        for i in range(w - 1):
            a, b, d, e = j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i
            sheet.t += [[a, b, d], [a, d, e]]
            sheet.m += ["mat_cloth_shade" if i in (1, 14) or (j == 5 and 6 <= i <= 9) else "mat_cloth"] * 2
    body = land.solidify(sheet, thick)
    # Blue patch following the top surface, with rope stitches around it.
    grid = [[sheet.v[j * w + i] + Z * 0.007 for i in (8, 9, 10)] for j in (2, 3, 4)]
    patch = Mesh([p for row in grid for p in row])
    for j in range(2):
        for i in range(2):
            a = j * 3 + i
            patch.t += [[a, a + 1, a + 4], [a, a + 4, a + 3]]
    patch.m = ["mat_cloth_blue"] * len(patch.t)
    body.add(land.solidify(patch, 0.006))
    rim = [grid[0][0], grid[0][1], grid[0][2], grid[1][2], grid[2][2], grid[2][1], grid[2][0], grid[1][0]]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        mid = a.lerp(b, 0.5) + Z * 0.004
        along = (b - a).normalized()
        across = along.cross(Z).normalized() * 0.022
        body.add(land.tube([mid - across, mid + across], [0.006, 0.006], 4, ("mat_fiber:rope",)))
    # Corner ties: a knot and a rope tail lying on the ground, kept inside the 1.4 width.
    for i in (0, w - 1):
        for j in (0, 8):
            corner = sheet.v[j * w + i]
            sx, sy = (1 if corner.x > 0 else -1), (1 if j else -1)
            tie = Vector((corner.x - sx * 0.014, corner.y - sy * 0.014, 0.018))
            body.add(c_knot(tie, 0.017))
            body.add(land.tube([tie, Vector((sx * 0.655, sy * 0.500, 0.012)), Vector((sx * 0.585, sy * 0.508, 0.008))], [0.009, 0.008, 0.006], 4, ("mat_fiber:rope",)))
    sit = sheet.v[4 * w + 8].z
    return [Node("body", body), empty("SOCKET_SUPPORT_01", -POLE_X, 0, POLE_Z), empty("SOCKET_SUPPORT_02", POLE_X, 0, POLE_Z),
            empty("ANCHOR_SIT", 0, 0, sit)]


def c_knot(at: Vector, radius: float) -> Mesh:
    """Chunky faceted rope knot."""
    return land.hull([at + d * radius for d in land.dome(12, -1.0)], "mat_fiber:rope")


def cloth_rolled() -> list[Node]:
    """Rolled cloth used as a pillow: visible outer flap, spiral ends, two rope ties and a blue band."""
    rng = Random("cloth_rolled")
    count, radius, centre = 16, 0.100, 0.082

    def section(x: float, scale: float, wobble: float = 0.004) -> list[Vector]:
        """Spiral outline in (y, z): the radius shrinks over one turn and steps out again at the flap."""
        out = []
        for i in range(count):
            a = radians(65) - 2 * pi * i / count
            q = (radius * (1 - 0.13 * i / count) + rng.uniform(-wobble, wobble)) * scale
            out.append(Vector((x, q * cos(a), max(centre + q * sin(a) * 0.92, 0.0))))
        return out[::-1]

    xs = (-0.250, -0.232, -0.165, -0.140, -0.115, -0.045, -0.015, 0.035, 0.115, 0.140, 0.165, 0.232, 0.250)
    scales = (0.86, 0.98, 0.98, 0.88, 0.97, 1.00, 1.01, 1.00, 0.97, 0.88, 0.98, 0.98, 0.86)
    mats = ["mat_cloth"] * 5 + ["mat_cloth_blue"] + ["mat_cloth"] * 6
    body = capped([section(x, s) for x, s in zip(xs, scales)], mats, "mat_cloth_shade")
    # Two ties sunk into the waists, each with a small knot.
    for x in (-0.140, 0.140):
        body.add(hoop([p * 1 for p in (Vector((x, 0.090 * cos(a), max(centre + 0.083 * sin(a), 0.008)))
                                       for a in (2 * pi * i / 12 for i in range(12)))], 0.009, "mat_fiber:rope"))
        body.add(c_knot(Vector((x, 0.030, 0.165)), 0.017))
    # Spiral of the rolled layers on both ends.
    for side in (-1, 1):
        spiral = [Vector((side * 0.251, q * cos(a), centre + q * sin(a) * 0.92)) for a, q in (
            (radians(65) - side * i * 0.55, 0.070 - 0.0030 * i) for i in range(21))]
        body.add(land.tube(spiral, [0.0065] * len(spiral), 4, ("mat_cloth",)))
    return c.rest([Node("body", body), empty("ANCHOR_GRIP", 0, 0, 0.09)])


def site_marker() -> list[Node]:
    """Chosen building spot: a scratched rounded square, three stones and one standing twig, very low."""
    rng = Random("site_marker")
    body = Mesh()
    half = 0.43
    corners = [Vector((half, half, 0)), Vector((-half, half, 0)), Vector((-half, -half, 0)), Vector((half, -half, 0))]
    for k, start in enumerate(corners):
        end = corners[(k + 1) % 4]
        out = (start + end).normalized()
        for dash in range(4):
            # A dug dash: dark furrow plus the crumbs of sand pushed to the outside.
            a, b = 0.08 + 0.215 * dash, 0.08 + 0.215 * dash + 0.17
            path = [start.lerp(end, a + (b - a) * s) + out * rng.uniform(-0.018, 0.018) for s in (0, 0.5, 1)]
            body.add(strip(path, [0.022, 0.042, 0.022], Z * 0.007, "mat_soil"))
            body.add(strip([p + out * 0.028 for p in path], [0.012, 0.030, 0.012], Z * 0.017, "mat_sand"))
    for corner in corners[1:]:
        body.add(pebble(rng, corner * 0.93 + jitter(rng, 0.015) * 1 - Vector((0, 0, 0)), rng.uniform(0.040, 0.052),
                        rng.uniform(0.050, 0.068)))
    # The twig: crooked, slightly leaning, with one short fork and a little mound holding it.
    foot = Vector((0.365, 0.365, 0.0))
    stick = [foot, foot + Vector((0.006, -0.004, 0.10)), foot + Vector((-0.008, 0.004, 0.19)), foot + Vector((0.004, 0.0, 0.28))]
    body.add(land.tube(stick, [0.016, 0.014, 0.012, 0.007], 5, ("mat_wood",)))
    body.add(land.tube([stick[2], stick[2] + Vector((-0.052, 0.01, 0.055))], [0.009, 0.004], 4, ("mat_wood",)))
    body.add(land.hull([foot + Vector((cos(a) * 0.045, sin(a) * 0.045, 0)) for a in (i * pi / 3 for i in range(6))]
                       + [foot + Z * 0.028], "mat_sand"))
    for p in body.v:
        p.z = max(p.z, 0.0)
    return c.rest([Node("body", body), empty("ANCHOR_APPROACH", 0, 0.75, 0)])


# ---------------------------------------------------------------- states

def drained_half(letter: str) -> list[Node]:
    """Coconut half without water: the intact husk, and a thin scraped layer of pulp with bare patches."""
    husk = coco.half(letter, False)[0].mesh
    # The pulp is seeded by a fixed name, so both letters have the same cut face and cavity.
    rng = Random("drained_pulp")
    core, pulp = coco.HALF["a"], 0.010

    def inner(off: float, lift: float, bottom: float, wobble: float = 0.0) -> list[list[Vector]]:
        """Rings from rim to bottom, ``off`` metres inside the shell; inner rings are scraped unevenly."""
        base, belly, belly_z = core
        rings = [coco.ring(8, coco.RIM_R - off, coco.RIM_Z, 22.5, coco.TILT),
                 coco.ring(8, belly - off, belly_z + lift, 45), coco.ring(8, max(base - off * 0.35, 0.03), bottom, 67.5)]
        if wobble:
            rings[1] = [p + jitter(rng, wobble) for p in rings[1]]
            rings[2] = [p + Z * rng.uniform(-wobble, wobble * 0.5) for p in rings[2]]
        return rings

    outer = inner(coco.SHELL + 0.001, 0.009, coco.SHELL + 0.001)
    outer[0] = coco.ring(8, coco.RIM_R - coco.SHELL, coco.RIM_Z, 22.5, coco.TILT)
    scraped = inner(coco.SHELL + pulp, 0.008 + pulp * 0.6, coco.SHELL + pulp, 0.004)
    meat = as_mesh(coco.loft([outer[2][-2:] + outer[2][:-2], outer[1][-1:] + outer[1][:-1], outer[0], *scraped],
                             ["mat_flesh"] * 7))
    # Faces seen from above (inside the cup) are mottled: bare shell and browned pulp between white remains.
    for i, t in enumerate(meat.t):
        a, b, d = (meat.v[j] for j in t)
        centre = (a + b + d) / 3
        if (b - a).cross(d - a).dot(Vector((-centre.x, -centre.y, 0.06))) > 0 and centre.z < coco.RIM_Z - 0.008:
            meat.m[i] = rng.choice(("mat_flesh", "mat_flesh_shade", "mat_husk_rim", "mat_husk_rim"))
    # Spoon grooves down the wall and a few shavings left at the bottom.
    for k in range(5):
        a = 2 * pi * k / 5 + 0.4
        out = Vector((cos(a), sin(a), 0))
        tree = meat.tree()
        path = [tree.ray_cast(Vector((0, 0, z)), (out + Z * 0.0).normalized())[0] for z in (0.104, 0.080, 0.056)]
        meat.add(land.tube([p - out * 0.002 for p in path], [0.0022, 0.0050, 0.0022], 4, ("mat_flesh_shade",)))
    for k in range(3):
        at = Vector((rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04), coco.SHELL + pulp + 0.004))
        meat.add(land.tube([at, at + Vector((0.014, 0.008, 0.009)), at + Vector((0.004, 0.022, 0.004))],
                           [0.005, 0.006, 0.002], 4, ("mat_flesh",)))
    return [Node("body", as_mesh(husk)), Node("PART_PULP", meat), empty("ANCHOR_GRIP", 0, 0, 0.07),
            empty("SOCKET_CONTENT", 0, 0, coco.SHELL + pulp)]


def shells(mesh: Mesh) -> list[Mesh]:
    """Split a mesh into its connected shells."""
    group = list(range(len(mesh.v)))

    def find(i: int) -> int:
        """Union-find root."""
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    for a, b, d in mesh.t:
        group[find(a)] = find(b)
        group[find(d)] = find(b)
    out: dict[int, tuple[Mesh, dict[int, int]]] = {}
    for tri, mat in zip(mesh.t, mesh.m):
        part, index = out.setdefault(find(tri[0]), (Mesh(), {}))
        for i in tri:
            if i not in index:
                index[i] = len(part.v)
                part.v.append(mesh.v[i].copy())
        part.t.append([index[i] for i in tri])
        part.m.append(mat)
    return [part for part, _ in out.values()]


def bounds(mesh) -> list[tuple[float, float]]:
    """(min, max) per axis."""
    return [(min(p[i] for p in mesh.v), max(p[i] for p in mesh.v)) for i in range(3)]


def jagged(a: float, b: float, v: float, amp: float) -> list[tuple[float, float]]:
    """Saw tooth outline points from a to b around height v."""
    steps = (0.0, 0.22, 0.44, 0.66, 0.84, 1.0)
    return [(a + (b - a) * t, v + amp * k) for t, k in zip(steps, (-0.3, 1.0, -0.8, 1.3, -0.4, 0.3))]


def broken_board(rng: Random, board, gap: float, spring: float, hang: float, splinter: bool = True) -> Mesh:
    """Replace one board (face frame: u along, v up, z out) by jagged pieces over a black breach.

    ``gap`` opens the break, ``spring`` bends the upper piece out and ``hang`` (radians) adds a torn off
    middle length swinging across the breach.
    """
    (a, b), (low, high), (back, front) = bounds(board)
    w, cut = b - a, low + (high - low) * rng.uniform(0.34, 0.56)
    mat = "mat_wood"
    teeth = jagged(a, b, cut, 0.040)
    out = as_mesh(c.prism([(a, low), (b, low)] + teeth[::-1], back, front, mat))
    # The upper piece leaves the wall more the closer to the break.
    upper = as_mesh(c.prism([(u, v + gap) for u, v in teeth] + [(b, high), (a, high)], back, front, mat))
    out.add(upper.moved(lambda p: p + Z * spring * max(0.0, min(1.0, (high - p.y) / (high - cut)))))
    # Black inside of the crate seen through the break.
    breach = [(u, v - 0.012) for u, v in jagged(a - 0.006, b + 0.006, cut, 0.040)]
    breach += [(u, v + gap + 0.012) for u, v in jagged(a - 0.006, b + 0.006, cut, 0.040)][::-1]
    out.add(as_mesh(c.prism(breach, back, back + 0.005, "mat_wood_dark")))
    if hang:
        length, wide = gap * 2.1, w * 0.42
        piece = as_mesh(c.prism([(-wide / 2, 0.0), (0.0, -0.03), (wide / 2, 0.01), (wide / 2, -length),
                                 (0.0, -length + 0.05), (-wide / 2, -length - 0.01)][::-1], 0.0, 0.012, mat))
        pin, turn = Vector((a + 0.55 * w, cut + gap + 0.02, front + 0.001)), Matrix.Rotation(hang, 3, "Z")
        out.add(piece.moved(lambda p: turn @ p + pin))
    elif splinter:
        tip = [(a + 0.55 * w, cut - 0.02), (a + 0.72 * w, cut - 0.02), (a + 0.63 * w, cut + 0.11)]
        out.add(as_mesh(c.prism(tip, front - 0.004, front + 0.008, mat)).moved(
            lambda p: p + Z * max(0.0, p.y - cut + 0.02) * 0.30))
    return out


def crack(rng: Random, u: float, v0: float, v1: float, z: float) -> Mesh:
    """Jagged dark split line on a board face, from v0 to v1."""
    path = [Vector((u + (rng.uniform(-0.030, 0.030) if 0 < i < 5 else 0), v0 + (v1 - v0) * i / 5, z)) for i in range(6)]
    return strip(path, [0.006, 0.030, 0.026, 0.020, 0.014, 0.002], Z * 0.003, "mat_wood_dark")


# Damage per level: {face: boards to snap} (face 0 = +Y, 3 = +X, both towards the camera), lid boards,
# opening, outward spring and swing of the torn length.
DAMAGE: dict[int, tuple[dict[int, list[int]], list[int], float, float, float]] = {
    1: ({0: [2], 3: [1]}, [], 0.028, 0.006, 0.0), 2: ({0: [0, 2], 1: [0, 2], 2: [0], 3: [0, 1]}, [1, 3], 0.130, 0.024, 0.55)}


def crate_cracked(level: int) -> list[Node]:
    """The intact crate after a beating: level 1 cracked, level 2 nearly falling apart."""
    plan, lid_boards, gap, spring, hang = DAMAGE[level]
    intact, calls, rng = c.boards, [0], Random(f"cracked_{level}")

    def damaged(*args, **kwargs) -> list:
        """Intact boards, then snap and crack the planned ones (call order: four faces, then the lid)."""
        boards = intact(*args, **kwargs)
        face, calls[0] = calls[0], calls[0] + 1
        chosen = plan.get(face, []) if face < 4 else lid_boards
        for i, board in enumerate(boards):
            (a, b), (low, high), (_, front) = bounds(board)
            if level == 2 and face == 4 and i == 2:
                mid = Vector(((a + b) / 2, (low + high) / 2, 0))
                boards[i] = as_mesh(board).moved(lambda p: Matrix.Rotation(0.17, 3, "Z") @ (p - mid) + mid + Z * 0.004)
            elif i in chosen:
                # Lid boards lie flat: they crack without lifting, so the lid still closes and stacks.
                swing = hang * (1 if i else -1) if face < 4 else 0.0
                boards[i] = broken_board(rng, board, gap if face < 4 else 0.030, spring if face < 4 else 0.0, swing, face < 4)
            elif board.m[0] == "mat_wood" and (level == 2 or (face + i) % 2 == 0):
                whole = as_mesh(board)
                u = (a + b) / 2 + rng.uniform(-0.04, 0.04)
                top = rng.random() < 0.5
                whole.add(crack(rng, u, high - 0.006 if top else low + 0.006,
                                (high - low) * (0.45 if level == 2 else 0.65) * (-1 if top else 1) + (high if top else low),
                                front - 0.0005))
                boards[i] = whole
        return boards

    c.boards = damaged
    try:
        nodes = c.crate()
    finally:
        c.boards = intact
    body = as_mesh(nodes[0].mesh)
    parts = shells(body)
    if level == 2:
        # The lashing snaps: drop the closed hoop and one top corner block, then hang two loose rope ends.
        def is_hoop(part: Mesh) -> bool:
            """The one thick rope turn around the crate."""
            (x0, x1), _, (z0, z1) = bounds(part)
            return part.m[0] == "mat_fiber" and x1 - x0 > 0.6 and z1 < 0.25

        def is_block(part: Mesh) -> bool:
            """Top corner block at -X, +Y."""
            (x0, x1), (y0, y1), (z0, z1) = bounds(part)
            return x1 < -0.25 and y0 > 0.25 and z0 > 0.66 and z1 > 0.79 and x1 - x0 > 0.10

        parts = [p for p in parts if not is_hoop(p) and not is_block(p)]
        for path in (((0.17, 0.420, 0.185), (-0.05, 0.424, 0.150), (-0.24, 0.420, 0.060), (-0.30, 0.425, 0.018)),
                     ((0.17, 0.420, 0.185), (0.33, 0.420, 0.200), (0.421, 0.33, 0.150), (0.424, 0.14, 0.022))):
            parts.append(land.tube([Vector(p) for p in path], [0.019, 0.018, 0.017, 0.013], 5, ("mat_fiber",)))
        # Two torn planks lean on the camera side faces, inside the footprint of the intact crate.
        for path, side in ((((0.447, -0.33, 0.048), (0.412, 0.21, 0.470)), Vector((0, -0.64, 0.77))),
                           (((0.31, 0.436, 0.046), (-0.20, 0.415, 0.330)), Vector((0.52, 0, 0.855)))):
            start, end = Vector(path[0]), Vector(path[1])
            along = (end - start).normalized()
            thin = along.cross(side).normalized() * 0.007
            wide = side.normalized() * 0.050
            rings = [[p - wide - thin, p + wide - thin, p + wide + thin, p - wide + thin]
                     for p in (start, start.lerp(end, 0.55), end)]
            rings[2][1] = rings[2][1] + along * 0.07
            rings[2][2] = rings[2][2] + along * 0.07
            parts.append(capped(rings, ["mat_wood", "mat_wood"]))
        # Splintered stub where the block was.
        parts.append(as_mesh(c.prism([(-0.394, 0.33), (-0.34, 0.33), (-0.34, 0.394), (-0.394, 0.394)], 0.69, 0.735,
                                     "mat_wood")))
        parts.append(as_mesh(c.stud(-0.372, 0.372, 0.733, 0.800, 0.016, "mat_wood")))
    else:
        # One nail worked loose and sticks out.
        parts.append(land.tube([Vector((-0.345, 0.400, 0.744)), Vector((-0.338, 0.438, 0.738))], [0.007, 0.007], 4,
                               ("mat_metal",)))
    merged = Mesh()
    for part in parts:
        merged.add(part)
    # The crate module's "mat_fiber" is the straw rope tone.
    merged.m = ["mat_fiber:rope" if m == "mat_fiber" else m for m in merged.m]
    nodes[0].mesh = merged
    for node in nodes[1:]:
        if node.mesh:
            node.mesh = as_mesh(node.mesh)
            node.mesh.m = ["mat_fiber:rope" if m == "mat_fiber" else m for m in node.mesh.m]
    return nodes


def rain_puddle(letter: str) -> list[Node]:
    """Shallow rain puddle with an uneven wet sand rim; the water is a removable part."""
    rng = Random(f"puddle_{letter}")
    width, count = (0.5, 16) if letter == "a" else (0.8, 20)
    p, q = rng.uniform(0, 6), rng.uniform(0, 6)
    radii = [1 + 0.15 * sin(3 * a + p) + 0.09 * sin(5 * a + q) + rng.uniform(-0.05, 0.05)
             for a in (2 * pi * i / count for i in range(count))]
    # Scale so that the widest horizontal extent is exactly the brief's width.
    xs = [r * cos(2 * pi * i / count) for i, r in enumerate(radii)]
    k = width / (max(xs) - min(xs))

    def outline(f: float, z: float) -> list[Vector]:
        """The puddle outline scaled by ``f`` at height z."""
        return [Vector((r * k * f * cos(2 * pi * i / count), r * k * f * sin(2 * pi * i / count), z))
                for i, r in enumerate(radii)]

    body = capped([outline(1.0, 0.0), outline(0.92, 0.015), outline(0.85, 0.014), outline(0.70, 0.005),
                   outline(0.30, 0.003)], ["mat_sand:wet", "mat_sand:wet", "mat_sand:wet", "mat_soil"], "mat_soil")
    water = capped([outline(0.735, 0.007), outline(0.820, 0.011)], ["mat_water"], "mat_water")
    for i in range(4 if letter == "a" else 7):
        j = rng.randrange(count)
        at = outline(rng.uniform(0.90, 0.98), 0.006)[j]
        body.add(pebble(rng, at, rng.uniform(0.014, 0.028), rng.uniform(0.022, 0.032)))
    if letter == "b":
        # Two sticks washed into the big puddle.
        for path in (((0.21, -0.20, 0.020), (0.30, -0.09, 0.028), (0.36, -0.07, 0.020)),
                     ((-0.16, 0.02, 0.014), (-0.06, 0.09, 0.022), (0.03, 0.10, 0.014))):
            body.add(land.tube([Vector(v) for v in path], [0.010, 0.008, 0.005], 4, ("mat_soil",)))
    floor, level = 0.003, 0.011
    front = max(v.y for v in outline(1.0, 0.0))
    return c.rest([Node("body", body), Node("PART_FILL_WATER", water), empty("SOCKET_CONTENT", 0, 0, floor),
                   empty("SOCKET_CONTENT_FULL", 0, 0, level), empty("ANCHOR_REACH", 0, 0.05, level),
                   empty("ANCHOR_APPROACH", 0, front + 0.30, 0)])


def round_stone(letter: str) -> list[Node]:
    """Rounded beach stone that can roll: uneven facets, a small flat spot to rest on, two tones."""
    rng = Random(f"round_stone_{letter}")
    r = 0.112 if letter == "a" else 0.143
    pts = [d * r * rng.uniform(0.91, 1.07) for d in land.dome(34 if letter == "a" else 44, -1.0)]
    pts = land.clip(pts, -Z, r * 0.84)
    mesh = land.hull(pts, "mat_stone")
    # A band of lighter stone tilted through the rock, and a few dark facets.
    axis = Vector((0.5, -0.3, 0.8)).normalized()
    for i, t in enumerate(mesh.t):
        mid = sum((mesh.v[j] for j in t), Vector()) / 3
        if abs(mid.dot(axis) - r * 0.25) < r * 0.20:
            mesh.m[i] = "mat_stone_light"
        elif rng.random() < 0.12:
            mesh.m[i] = "mat_stone_dark"
    nodes = c.rest([Node("body", mesh)])
    mesh = nodes[0].mesh
    top = max(p.z for p in mesh.v)
    hit = mesh.tree().ray_cast(Vector((1, 0, top / 2)), -X)[0]
    return nodes + [empty("ANCHOR_GRIP", 0, 0, top / 2), empty("ANCHOR_HIT", *hit, rot=c.frame(X, Z))]


ASSETS: dict[str, Callable[[], list[Node]]] = {
    "knot_wrap_a": lambda: knot_wrap(False), "knot_wrap_b": lambda: knot_wrap(True), "post_mound_a": post_mound,
    "thatch_panel_a": lambda: thatch_panel("a"), "thatch_panel_b": lambda: thatch_panel("b"),
    "cloth_draped_a": cloth_draped, "cloth_rolled_a": cloth_rolled, "site_marker_a": site_marker,
    "drained_half_a": lambda: drained_half("a"), "drained_half_b": lambda: drained_half("b"),
    "crate_cracked_a": lambda: crate_cracked(1), "crate_cracked_b": lambda: crate_cracked(2),
    "rain_puddle_a": lambda: rain_puddle("a"), "rain_puddle_b": lambda: rain_puddle("b"),
    "round_stone_a": lambda: round_stone("a"), "round_stone_b": lambda: round_stone("b")}


# ---------------------------------------------------------------- previews

def lineup(stem: str, rows: list[list[str]], gap: float, row_gap: float, figure_row: int | None = None) -> None:
    """Render assets at one scale, one screen row per list (back first); floating assets are set on the sand."""
    c.empty_scene()
    right = (-c.VIEW).cross(Z).normalized()
    toward = Vector((c.VIEW.x, c.VIEW.y, 0)).normalized()
    points: list[Vector] = []
    depth: float | None = None
    for r, names in enumerate(rows):
        built = [(n, ASSETS[n]()) for n in names]
        for n, nodes in built:
            if n.startswith("knot_wrap"):
                nodes[0].mesh = nodes[0].mesh.moved(lambda p: Matrix.Rotation(pi / 2, 3, "X") @ p)
        shapes = [c.world(nodes).v for _, nodes in built]
        widths = [max(p.dot(right) for p in s) - min(p.dot(right) for p in s) for s in shapes]
        total = sum(widths) + gap * (len(widths) - 1) + (0.8 if figure_row == r else 0)
        back = min(p.dot(toward) for s in shapes for p in s)
        front = max(p.dot(toward) for s in shapes for p in s)
        depth = 0.0 if depth is None else depth - back
        cursor = -total / 2
        for (name, nodes), shape, width in zip(built, shapes, widths):
            offset = right * (cursor - min(p.dot(right) for p in shape)) + toward * depth - Z * min(p.z for p in shape)
            c.assemble(name, nodes, offset)
            points += [p + offset for p in shape]
            cursor += width + gap
        if figure_row == r:
            points += c.mannequin(right * (cursor + 0.35) + toward * depth)
        depth += front + row_gap
    c.studio(points)
    c.render(stem)


def bring(path: str, at: tuple[float, float, float], turn: tuple[float, float, float] = (0, 0, 0)) -> None:
    """Import a GLB (relative to _inbox) and place its root; angles in degrees."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(INBOX / path))
    for obj in set(bpy.data.objects) - before:
        if obj.parent is None:
            obj.location = at
            obj.rotation_mode = "XYZ"
            obj.rotation_euler = [radians(a) for a in turn]


def shelter() -> None:
    """Test image: a lean-to built only from existing pieces plus this batch, with Wilson's stand-in."""
    c.empty_scene()
    mine = lambda name, at, turn=(0, 0, 0): bring(f"assembly/glb/{name}.glb", at, turn)
    stick = lambda at, turn=(0, 0, 0): bring("wood_tools/glb/pole.glb", at, turn)
    # Frame: two tall poles in front (+Y), two short stakes behind; each pole is stood up around its own middle.
    front_h, back_h = 1.18, 0.78
    for x in (-0.95, 0.95):
        stick((x + 0.036 * 0, 0.55 + 0.036, 0.609), (90, 0, 0))
        bring("crate/glb/stake.glb", (x, -0.55 + 0.0, 0.32), (0, -90, 0))
        for y, h in ((0.55, front_h), (-0.55, back_h)):
            mine("post_mound_a", (x, y, 0))
            mine("knot_wrap_a" if y > 0 else "knot_wrap_b", (x, y, h - 0.07), (90, 0, 0))
    # Beams along X (two poles end to end) on both rows.
    for y, h in ((0.55, front_h), (-0.55, back_h)):
        for x in (-0.55, 0.55):
            stick((x, y, h - 0.036), (0, 0, 90))
    # Roof: two courses of two panels, sloping down to the back; knots tie the eave.
    slope = atan2(front_h - back_h, 1.1)
    for row, y in enumerate((-0.33, 0.30)):
        for x, letter in ((-0.5, "a" if row else "b"), (0.5, "b" if row else "a")):
            z = back_h + (y + 0.55) / 1.1 * (front_h - back_h) + 0.012 + 0.012 * row
            mine(f"thatch_panel_{letter}", (x, y, z), (slope * 180 / pi, 0, 0))
    # Inside: mattress, pillow and the fixed blanket; cracked crate at the side.
    mine("thatch_panel_a", (-0.30, -0.05, 0.0), (0, 0, 0))
    mine("cloth_rolled_a", (-0.66, -0.05, 0.075), (0, 0, 90))
    bring("beach/glb/blanket_scrap.glb", (-0.05, -0.05, 0.075), (0, 0, 92))
    mine("crate_cracked_a", (1.75, -0.85, 0.0), (0, 0, 8))
    mine("drained_half_a", (0.42, 0.36, 0.0))
    mine("drained_half_b", (0.14, 0.50, 0.0), (0, 0, 40))
    # Outside: cot on two poles, puddle under the eave, marked spot, stones and finds.
    mine("cloth_draped_a", (-2.05, 0.05, 0.0), (0, 0, 8))
    for x in (-2.495, -1.605):
        stick((x, 0.05 + (x + 2.05) * 0.14, POLE_Z - 0.036), (0, 0, 8))
    mine("rain_puddle_b", (0.35, 1.20, 0.0))
    mine("rain_puddle_a", (-0.75, 1.05, 0.0), (0, 0, 70))
    mine("site_marker_a", (2.05, 0.55, 0.0), (0, 0, -10))
    mine("round_stone_a", (1.35, 1.05, 0.0))
    mine("round_stone_b", (1.30, 0.15, 0.0))
    mine("crate_cracked_b", (2.80, -0.45, 0.0), (0, 0, -16))
    bring("salvage/glb/leather_ball.glb", (-1.45, 0.95, 0.0))
    bring("wood_tools/glb/driftwood.glb", (-2.0, -0.85, 0.0), (0, 0, -15))
    bring("beach/glb/conch.glb", (1.0, 1.12, 0.0), (0, 0, 130))
    points = c.mannequin(Vector((-1.55, 1.30, 0))) + [Vector(p) for p in (
        (-2.8, -0.9, 0), (-2.8, 1.2, 0), (3.1, -0.9, 0), (3.1, 1.2, 0), (0, -0.7, 1.35), (0, 1.3, 0))]
    c.studio(points)
    bpy.context.scene.render.filepath = str(ROOT / "previews" / "shelter_test.png")
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- checks

# Expected empties per asset family (name without the variant letter).
ANCHORS: dict[str, set[str]] = {
    "knot_wrap": set(), "post_mound": set(), "thatch_panel": {"ANCHOR_SIT"},
    "cloth_draped": {"ANCHOR_SIT", "SOCKET_SUPPORT_01", "SOCKET_SUPPORT_02"}, "cloth_rolled": {"ANCHOR_GRIP"},
    "site_marker": {"ANCHOR_APPROACH"}, "drained_half": {"ANCHOR_GRIP", "SOCKET_CONTENT"},
    "crate_cracked": {"SOCKET_LID", "SOCKET_CONTENT_01", "SOCKET_CONTENT_02", "SOCKET_CONTENT_03", "ANCHOR_GRIP",
                      "ANCHOR_GRIP_02", "ANCHOR_HIT", "ANCHOR_OPEN"},
    "rain_puddle": {"SOCKET_CONTENT", "SOCKET_CONTENT_FULL", "ANCHOR_REACH", "ANCHOR_APPROACH"},
    "round_stone": {"ANCHOR_GRIP", "ANCHOR_HIT"}}


def saved_points(blend: str, obj: str) -> np.ndarray:
    """World vertices of one object in a saved .blend (path relative to _inbox)."""
    bpy.ops.wm.open_mainfile(filepath=str(INBOX / blend))
    bpy.context.view_layer.update()
    o = bpy.data.objects[obj]
    return np.array([o.matrix_world @ v.co for v in o.data.vertices])


def gap_mm(a: np.ndarray, b: np.ndarray) -> float:
    """Largest distance (mm) from a vertex of one set to the nearest of the other, both ways."""
    d = np.linalg.norm(a[:, None] - b[None], axis=2)
    return float(max(d.min(axis=0).max(), d.min(axis=1).max()) * 1000)


def fits() -> list[tuple[str, str, bool]]:
    """Measured fits against the pieces that already exist."""
    rows: list[tuple[str, str, bool]] = []
    for name in ("knot_wrap_a", "knot_wrap_b"):
        pts = ASSETS[name]()[0].mesh.v
        inner = min(hypot(p.x, p.z) for p in pts)
        rows.append((f"{name}: inner radius against the sticks", f"{inner * 1000:.1f} mm (stick nominal {STICK_R * 1000:.0f} mm)",
                     0.0330 <= inner <= 0.0370))
    hole = min(hypot(p.x, p.y) for p in ASSETS["post_mound_a"]()[0].mesh.v)
    rows.append(("post_mound_a: hole radius", f"{hole * 1000:.1f} mm", STICK_R <= hole <= STICK_R + 0.002))
    pole = saved_points("wood_tools/blend/pole.blend", "PART_BODY")
    rows.append(("existing pole, for reference: largest section across", f"{np.ptp(pole[:, 0]) * 1000:.0f} mm over its bends", True))
    # Side faces of the two thatch bases, moved onto each other.
    side = lambda letter, x: np.array([(0, p.y, p.z) for p in ASSETS[f"thatch_panel_{letter}"]()[0].mesh.v if abs(p.x - x) < 1e-6])
    for first, second in (("a", "b"), ("b", "a"), ("a", "a"), ("b", "b")):
        gap = gap_mm(side(first, 0.5), side(second, -0.5))
        rows.append((f"thatch: right side of {first} meets left side of {second}", f"{gap:.4f} mm", gap < 1e-3))
    pts = ASSETS["cloth_draped_a"]()[0].mesh.v
    near = min(hypot(abs(p.x) - POLE_X, p.z - POLE_Z) for p in pts)
    rows.append(("cloth_draped_a: clear of both support sticks", f"closest vertex {near * 1000:.1f} mm from a pole axis",
                 near >= STICK_R))
    for letter in ("a", "b"):
        husk = saved_points(f"assembly/blend/drained_half_{letter}.blend", "body")
        ref = saved_points(f"coconut/blend/coconut_half_{letter}.blend", "body")
        gap = gap_mm(husk, ref)
        rows.append((f"drained_half_{letter}: husk equals coconut_half_{letter}", f"{gap:.4f} mm", gap < 0.01))
    rim = lambda letter: saved_points(f"assembly/blend/drained_half_{letter}.blend", "PART_PULP")
    top = lambda p: p[p[:, 2] > 0.108]
    gap = gap_mm(top(rim("a")), top(rim("b")))
    rows.append(("drained halves: same cut face a vs b", f"{gap:.4f} mm", gap < 0.01))
    lid = saved_points("crate/blend/crate.blend", "PART_LID")
    body = saved_points("crate/blend/crate.blend", "body")
    seat = lambda p: p[(np.abs(p[:, 0]) < 0.3505) & (np.abs(p[:, 1]) < 0.3505) & (np.abs(p[:, 2] - 0.8) < 1e-4)]
    for name in ("crate_cracked_a", "crate_cracked_b"):
        own_lid = saved_points(f"assembly/blend/{name}.blend", "PART_LID")
        low = lambda p: p[p[:, 2] < 0.8001]
        gap = max(gap_mm(low(own_lid), low(lid)), gap_mm(seat(saved_points(f"assembly/blend/{name}.blend", "body")), seat(body)))
        rows.append((f"{name}: lid seat and rim equal to crate", f"{gap:.4f} mm", gap < 0.01))
        size = np.ptp(np.array(c.world(ASSETS[name]()).v), axis=0)
        ref = np.array((0.916, 0.889, 0.850))
        rows.append((f"{name}: same overall size as crate", " x ".join(f"{s:.3f}" for s in size),
                     bool((np.abs(size - ref) <= 0.015).all())))
    for name in ("rain_puddle_a", "rain_puddle_b"):
        nodes = ASSETS[name]()
        tree = nodes[0].mesh.tree()
        water = nodes[1].mesh.v
        mid = sum(water, Vector()) / len(water)
        under = sum(tree.ray_cast(Vector((mid.x + (p.x - mid.x) * 0.85, mid.y + (p.y - mid.y) * 0.85, 0.2)), -Z)[0].z < p.z
                    for p in water if p.z > 0.009)
        total = sum(p.z > 0.009 for p in water)
        width = bounds(nodes[0].mesh)[0]
        rows.append((f"{name}: water above the floor, width",
                     f"{under}/{total} points, {width[1] - width[0]:.2f} m", under == total))
    return rows


def check(name: str) -> tuple[str, dict[str, bool]]:
    """NOTES table row and the common pass/fail flags of one exported asset."""
    nodes = ASSETS[name]()
    family = name.rsplit("_", 1)[0]
    mesh = c.world(nodes)
    size = [hi - lo for lo, hi in bounds(mesh)]
    used = sorted({m.split(":")[0] for m in mesh.m})
    names, mats, clean = land.glb_report(ROOT / "glb" / f"{name}.glb")
    empties = [n.name for n in nodes if not n.mesh]
    low = min(p.z for p in mesh.v)
    contact = [p for p in mesh.v if p.z - low <= 0.002]
    mid = [(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)]
    bad = any(n.lower().endswith(tuple(s + x for s in "-_$" for x in c.FORBIDDEN) + ("loop", "cycle")) or ".0" in n
              for n in names + mats)
    flags = {
        "origin (knot_wrap: ring centre; others: ground contact centred, Z = 0)":
            (abs((bounds(mesh)[1][0] + bounds(mesh)[1][1]) / 2) < 0.02 if family == "knot_wrap"
             else abs(low) < 5e-4 and max(abs(v) for v in mid) <= 0.005),
        "closed shells, outward normals, no degenerate face": all(c.closed_and_outward(n.mesh) for n in nodes if n.mesh),
        "at most 4 materials, same in the GLB": len(used) <= 4 and sorted(mats) == used,
        "anchors and sockets": set(empties) == ANCHORS[family],
        "no texture, UV or animation; no forbidden suffix": clean and not bad,
        "GLB has exactly the asset's nodes": sorted(names) == sorted([name] + [n.name for n in nodes])}
    parts = ", ".join(f"{n.name} {len(n.mesh.t)}" for n in nodes if n.mesh)
    row = (f"| {name} | {parts} | {' x '.join(f'{s:.3f}' for s in size)} | {', '.join(used)} | "
           f"{', '.join(empties) or 'none'} |")
    return row, flags


NOTES: str = """# States and assembly batch: notes

Blender {version}, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
{rows}

## Common checks (all assets, computed by the script)

| Item | Result |
|---|---|
{common}

## Fits, measured by the script

| Item | Numbers | Result |
|---|---|---|
{fits}

## Choices
- knot_wrap_*: origin at the ring centre, stick along Blender +Y (brief), so it is not ground based.
- cloth_draped_a: sticks run along Y at X = +-0.45, axis 0.25 m high; SOCKET_SUPPORT_01/02 mark them.
  It reads as a low cot or awning; ANCHOR_SIT is on the belly.
- thatch_panel_*: the side faces of the base are identical; leaves stay inside them. ANCHOR_SIT on top.
- drained_half_*: the husk is the intact coconut half; PART_PULP is the scraped remainder and can be hidden.
- crate_cracked_*: built by the crate generator with snapped boards, so lid, sockets and anchors are unchanged.
  Level b also loses the rope turn and one top corner block. The cracks are geometry because the brief asks for them.
- round_stone_*: a small flat facet keeps them still when placed.
- drained_half and crate_cracked carry a state in the name, which convention 1 avoids; the brief names them so.
- The five models the brief asked to adjust are back in their own folders (beach, salvage, wood_tools); the shelter
  test uses the new versions.
- rain_puddle_*, drained_half_*, cloth_rolled_a, site_marker_a and round_stone_*: anchors follow the existing
  pieces of the same kind (the brief only fixes the ones for thatch, draped cloth, knots and post mound).

## Previews
- previews/lineup_color.png, lineup_gray.png: the 16 files at one scale, with a 1.7 m figure.
- previews/lineup_small_color.png, lineup_small_gray.png: the small pieces, closer.
- previews/shelter_test.png: a shelter assembled from existing pieces plus this batch.
"""


def main() -> None:
    """Generate blend, GLB, previews, checks and NOTES.md."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    for name, build in ASSETS.items():
        c.export(name, build())
    results = {name: check(name) for name in ASSETS}
    measured = fits()
    small = ["knot_wrap_a", "knot_wrap_b", "post_mound_a", "drained_half_a", "drained_half_b", "cloth_rolled_a",
             "round_stone_a", "round_stone_b"]
    lineup("lineup", [["crate_cracked_a", "crate_cracked_b", "cloth_draped_a"],
                      ["thatch_panel_a", "thatch_panel_b", "site_marker_a"],
                      ["rain_puddle_a", "rain_puddle_b", *small]], 0.18, 0.35, 0)
    lineup("lineup_small", [small[3:], small[:3]], 0.10, 0.20)
    shelter()
    keys = next(iter(results.values()))[1]
    common = "\n".join(f"| {k} | " + ("OK" if all(f[k] for _, f in results.values()) else
                       "FAIL: " + ", ".join(n for n, (_, f) in results.items() if not f[k])) + " |" for k in keys)
    table = "\n".join(f"| {a} | {b} | {'OK' if ok else 'FAIL'} |" for a, b, ok in measured)
    text = NOTES.format(version=bpy.app.version_string, rows="\n".join(r for r, _ in results.values()),
                        common=common, fits=table)
    (ROOT / "NOTES.md").write_text(text)
    print(text)


if __name__ == "__main__":
    main()
