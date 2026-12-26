"""Generate the Wilson Shipwrecked scenery batch (trees, shrubs, coast, shore debris and fallen branches).

Rules: docs/art/MODELING_CONVENTIONS.md section 9. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_scenery.py
or, with the official ``bpy`` module installed,  python generate_scenery.py

How it works and how it was kept compact (step by step):
1. primitives, export, previews and common checks are imported from the landscape generator, never copied;
2. every canopy and shrub mound is one ``mass`` (jittered hull, tone by face direction) dressed with ``tuft`` leaves;
3. every flat topped stone (summit, steps) is one ``block``; every angular coast rock is one ``shard``;
4. trunks, roots, limbs, branches and sticks are one ``limb`` (a tube along points with tapering radius);
5. debris (algae, shells, barnacles) are three tiny helpers scattered by a seeded generator;
6. variants are data (tables of masses, stones and positions) fed to one builder per family.

Example, one asset only:  python -c "import generate_scenery as s; s.export_one('branch_a')"
"""
from __future__ import annotations

import sys
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random

# The sibling generator holds the shared helpers; its folder goes on the path before importing it.
ROOT: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / "landscape"))
import generate_landscape as land  # noqa: E402  (bpy is imported in there, before mathutils)
from generate_landscape import (Mesh, Node, X, Y, Z, arc, around, blade, dome, hull, loft, rest, ring,  # noqa: E402
                                rock, tube, world)
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402


def linear(code: str) -> tuple[float, float, float]:
    """sRGB "#RRGGBB" (the colours of content/diorama_look.json) to the linear RGB Blender expects."""
    srgb = (int(code[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


# Slot name (":variant" keeps the slot and changes the colour) -> (colour, roughness).
land.MATERIALS.update({key: (linear(code), rough) for key, code, rough in (
    ("mat_wood:bark", "#7A5A3C", 0.9), ("mat_wood_light", "#CFA874", 0.85), ("mat_wood:drift", "#CFC1A8", 0.9),
    ("mat_leaf_dark", "#3F6B2B", 0.8), ("mat_leaf:weed", "#5D6B33", 0.85), ("mat_leaf:dry", "#A97F3E", 0.9),
    ("mat_shell", "#E3B0A0", 0.6), ("mat_water:tide", "#3FA7A8", 0.15))})

# Face tones of foliage, from shaded underside to sunlit top.
TONES: tuple[str, str, str] = ("mat_leaf_dark", "mat_leaf", "mat_leaf_light")


# ---------------------------------------------------------------- helpers

def jitter(rng: Random, amount: float) -> Vector:
    """Small random offset."""
    return Vector([rng.uniform(-amount, amount) for _ in range(3)])


def retone(mesh: Mesh, up: float, top: str, down: float = -2.0, bottom: str = "") -> Mesh:
    """Recolour faces by the height of their normal: above ``up`` gets ``top``, below ``down`` gets ``bottom``."""
    for i, t in enumerate(mesh.t):
        a, b, c = (mesh.v[j] for j in t)
        z = (b - a).cross(c - a).normalized().z
        mesh.m[i] = top if z > up else bottom if z < down else mesh.m[i]
    return mesh


def mass(rng: Random, centre: Vector, radii: tuple[float, float, float], points: int = 30,
         tones: tuple[str, str, str] = TONES) -> Mesh:
    """Faceted foliage mass: uneven hull of an ellipsoid, lighter on top and darker underneath."""
    cloud = [centre + Vector([d[i] * radii[i] for i in range(3)]) * rng.uniform(0.74, 1.12) for d in dome(points, -1.0)]
    return retone(hull(cloud, tones[1]), 0.55, tones[2], -0.15, tones[0])


def tuft(rng: Random, centre: Vector, radii: tuple[float, float, float], count: int, length: float, width: float,
         droop: float, low: float = -0.45, tones: tuple[str, str, str] = TONES) -> Mesh:
    """Leaves sticking out of a mass, so the outline is never a smooth blob."""
    out = Mesh()
    for d in dome(count, low):
        start = centre + Vector([d[i] * radii[i] for i in range(3)]) * 0.82
        side = Vector((d.x, d.y, 0)).normalized()
        turn = Matrix.Rotation(rng.uniform(-0.7, 0.7), 3, "Z") @ side
        reach = length * rng.uniform(0.75, 1.2)
        spine = [start, start + turn * reach * 0.55 + Z * reach * (0.22 + 0.35 * max(d.z, 0)),
                 start + turn * reach + Z * reach * (0.45 * d.z - droop)]
        tone = tones[2 if d.z > 0.55 else 0 if d.z < -0.1 else 1]
        out.add(blade(spine, [width * 0.35, width * rng.uniform(0.8, 1.15)], 0.028, (tone,) * 3))
    return out


def limb(points: list[tuple[float, float, float]], first: float, last: float, sides: int = 7,
         mat: str = "mat_wood:bark") -> Mesh:
    """Crooked wooden tube through the points, radius going from ``first`` to ``last``."""
    path = [Vector(p) for p in points]
    return tube(path, [first + (last - first) * i / (len(path) - 1) for i in range(len(path))], sides, (mat,))


def floored(mesh: Mesh, level: float = 0.0) -> Mesh:
    """Flatten whatever hangs below ``level``."""
    return mesh.moved(lambda p: Vector((p.x, p.y, max(p.z, level))))


def block(rng: Random, at: Vector, rx: float, ry: float, z0: float, z1: float, sides: int = 9,
          mat: str = "mat_stone", flare: float = 1.12) -> Mesh:
    """Stone with an exactly flat top at z1 (to stand or sit on) and uneven flanks."""
    cloud: list[Vector] = []
    for scale, height, wobble in ((1.0, z0, 0.0), (flare, z0 + (z1 - z0) * 0.55, 0.07), (0.93, z1 - 0.09, 0.02),
                                  (0.82, z1, 0.0)):
        for i in range(sides):
            a = 2 * pi * i / sides + rng.uniform(-0.2, 0.2)
            k = scale * rng.uniform(0.88, 1.08)
            cloud.append(at + Vector((rx * k * cos(a), ry * k * sin(a), height + rng.uniform(-wobble, wobble))))
    return hull(cloud, mat)


def shard(rng: Random, at: Vector, radius: float, height: float, lean: tuple[float, float] = (0, 0),
          slant: float = 0.5, sides: int = 6) -> Mesh:
    """Tall angular rock: three uneven rings leaning by ``lean``, its crown cut by a slanted plane."""
    cloud: list[Vector] = []
    for scale, level in ((1.0, 0.0), (0.90, 0.45), (0.66, 1.0)):
        for i in range(sides):
            a = 2 * pi * i / sides + rng.uniform(-0.3, 0.3)
            k = radius * scale * rng.uniform(0.78, 1.2)
            z = height * level * (rng.uniform(0.86, 1.12) if level else 0)
            cloud.append(at + Vector((k * cos(a) + lean[0] * level, k * sin(a) + lean[1] * level, z)))
    yaw = rng.uniform(0, 2 * pi)
    normal = Vector((slant * cos(yaw), slant * sin(yaw), 1)).normalized()
    cloud = land.clip(cloud, normal, normal.dot(at + Vector((lean[0], lean[1], height * 0.94))))
    return retone(hull(cloud, "mat_stone"), 0.55, "mat_stone_light")


def barnacles(rng: Random, body: Mesh, spots: list[tuple[Vector, Vector]], each: int = 4,
              mat: str = "mat_shell") -> Mesh:
    """Clusters of pale cones glued where rays (origin, direction) hit the body."""
    tree, out = body.tree(), Mesh()
    for origin, direction in spots:
        hit, normal = tree.ray_cast(origin, direction.normalized())[:2]
        if hit is None:
            continue
        u = normal.orthogonal().normalized()
        v = normal.cross(u)
        for _ in range(each):
            p = hit + u * rng.uniform(-0.11, 0.11) + v * rng.uniform(-0.11, 0.11)
            r = rng.uniform(0.030, 0.055)
            out.add(hull([p + (u * cos(k * 1.05) + v * sin(k * 1.05)) * r - normal * 0.02 for k in range(6)]
                         + [p + (u * cos(k * 1.57) + v * sin(k * 1.57)) * r * 0.45 + normal * r for k in range(4)],
                         mat))
    return out


def weed(rng: Random, at: Vector, yaw: float, length: float, lift: float = 0.04, width: float = 0.09,
         mat: str = "mat_leaf:weed") -> Mesh:
    """One wavy ribbon of seaweed: it lies on the ground (lift > 0) or hangs from an edge (lift < 0)."""
    along = Vector((cos(yaw), sin(yaw), 0))
    side = Z.cross(along)
    spine = [at + along * length * s + side * rng.uniform(-0.07, 0.07) + Z * lift * (sin(s * pi) if lift > 0 else s)
             for s in (0, 0.34, 0.68, 1.0)]
    return blade(spine, [width * 0.6, width, width * 0.7], 0.014, (mat,) * 3)


def shell(at: Vector, size: float, yaw: float) -> Mesh:
    """Small scallop: a ribbed fan with a raised middle."""
    turn = Matrix.Rotation(yaw, 3, "Z")
    fan = [Vector((cos(a) * r, sin(a) * r, 0)) for i, a in enumerate(radians(20 + 23.3 * k) for k in range(7))
           for r in (size if i % 2 else size * 0.82,)]
    return hull([at + turn @ p for p in [Vector(), Vector((0, size * 0.45, size * 0.38)), *fan]], "mat_shell")


def buttress(rng: Random, items: tuple[tuple[float, float, float, float, str], ...]) -> Mesh:
    """Loose boulders from a table of (angle from front, distance, radius, height, material)."""
    out = Mesh()
    for angle, distance, radius, height, mat in items:
        out.add(rock(rng, radius, radius * 0.85, height, around(angle, distance), -radians(angle), 2, mat))
    return out


# ---------------------------------------------------------------- broadleaf trees

# Per variant: trunk path, limbs (path, base radius), canopy pivot, masses (centre, radii, leaves), leaf shape and
# the three foliage tones (underside, side, top).
TREES: dict[str, dict] = {
    # a: low and very wide umbrella, round leaves.
    "tree_a": {"trunk": [(0, 0, 0), (0.04, 0.0, 0.45), (-0.14, 0.05, 1.05), (-0.08, -0.04, 1.65), (0.12, 0.02, 2.25),
                         (0.08, 0.04, 2.9)],
               "limbs": [([(-0.10, 0.02, 1.7), (-0.7, 0.1, 2.3), (-1.15, 0.2, 2.75)], 0.13),
                         ([(0.05, 0.0, 2.0), (0.65, -0.2, 2.5), (1.15, -0.3, 2.9)], 0.12),
                         ([(0.05, 0.02, 2.2), (0.1, 0.55, 2.7), (0.2, 0.95, 3.0)], 0.10)],
               "pivot": (0.08, 0.04, 2.6),
               "masses": [((0.05, 0.0, 3.55), (1.45, 1.35, 0.72), 34), ((-1.25, 0.2, 3.05), (0.85, 0.85, 0.52), 18),
                          ((1.25, -0.3, 3.15), (0.90, 0.80, 0.55), 18), ((0.2, 1.05, 3.10), (0.80, 0.70, 0.48), 16),
                          ((-0.2, -0.95, 3.30), (0.85, 0.75, 0.55), 16), ((0.35, 0.15, 4.05), (0.80, 0.80, 0.42), 14)],
               "leaf": (0.46, 0.34, 0.20), "tones": TONES},
    # b: tall and narrow, separate tiers with the trunk showing between them, long drooping leaves.
    "tree_b": {"trunk": [(0, 0, 0), (-0.05, 0.02, 0.6), (0.12, -0.03, 1.4), (0.02, 0.04, 2.3), (-0.14, 0.0, 3.2),
                         (0.0, -0.04, 3.8), (0.08, 0.0, 4.6)],
               "limbs": [([(0.08, 0.0, 1.9), (0.55, 0.25, 2.35), (0.8, 0.35, 2.6)], 0.09),
                         ([(-0.08, 0.0, 2.8), (-0.55, -0.2, 3.2), (-0.75, -0.3, 3.45)], 0.08),
                         ([(-0.04, 0.0, 3.45), (0.4, -0.3, 3.78), (0.55, -0.4, 3.95)], 0.07)],
               "pivot": (0.02, 0.0, 2.2),
               "masses": [((0.50, 0.25, 2.55), (1.15, 1.05, 0.30), 22), ((-0.55, -0.22, 3.50), (0.95, 0.90, 0.28), 18),
                          ((0.45, -0.30, 4.30), (0.72, 0.70, 0.27), 14), ((0.02, 0.05, 4.95), (0.45, 0.44, 0.34), 10)],
               "leaf": (0.48, 0.18, 0.45), "tones": ("mat_leaf_dark", "mat_leaf_dark", "mat_leaf")},
    # c: wind blown fork, one high heavy mass to one side and a small low one to the other.
    "tree_c": {"trunk": [(0, 0, 0), (0.10, -0.02, 0.5), (0.02, 0.04, 1.1), (0.28, 0.0, 1.75), (0.62, -0.04, 2.55),
                         (0.90, 0.02, 3.35), (1.05, 0.0, 3.95)],
               "limbs": [([(0.06, 0.03, 1.15), (-0.35, 0.05, 1.85), (-0.55, 0.0, 2.35), (-1.05, 0.08, 2.75)], 0.16),
                         ([(0.62, -0.04, 2.55), (0.5, 0.45, 3.2), (0.35, 0.75, 3.7)], 0.09),
                         ([(0.85, 0.0, 3.2), (1.55, -0.3, 3.55), (1.95, -0.35, 3.8)], 0.08)],
               "pivot": (0.55, 0.0, 2.4),
               "masses": [((1.05, 0.0, 4.35), (1.25, 1.00, 0.60), 24), ((2.20, -0.45, 3.70), (0.70, 0.62, 0.40), 12),
                          ((0.20, 0.95, 3.80), (0.66, 0.62, 0.40), 10), ((-1.35, 0.10, 2.90), (0.90, 0.80, 0.42), 18)],
               "leaf": (0.34, 0.24, 0.02), "tones": ("mat_leaf", "mat_leaf_light", "mat_leaf_light")},
}
# Surface roots: (angle from front, reach, base radius); all reach less than 0.85 m and stay very low.
ROOTS: tuple[tuple[float, float, float], ...] = ((15, 0.80, 0.18), (85, 0.62, 0.14), (150, 0.74, 0.17),
                                                 (215, 0.58, 0.13), (290, 0.82, 0.19))


def tree(name: str) -> list[Node]:
    """Crooked trunk with surface roots and limbs (body) under a separate swaying canopy (PART_CANOPY)."""
    rng, spec = Random(name), TREES[name]
    body = limb(spec["trunk"], 0.31, 0.09, 8)
    for points, radius in spec["limbs"]:
        body.add(limb(points, radius, 0.045, 6))
    for angle, reach, radius in ROOTS:
        angle += rng.uniform(-14, 14)
        knee = around(angle + rng.uniform(-9, 9), reach * 0.55, radius * 0.55)
        root = limb([around(angle, 0.08, 0.42), around(angle, 0.28, radius * 1.1), knee, around(angle + 8, reach, 0.0)],
                    radius, 0.045, 6)
        # Roots stop 4 mm above the floor, so only the trunk foot defines the origin.
        body.add(floored(root, 0.004))
    # A broken stub and a knot: the trunk was not grown by a machine.
    body.add(limb([spec["trunk"][2], tuple(Vector(spec["trunk"][2]) + Vector((0.28, 0.26, 0.20)))], 0.09, 0.055, 5))
    pivot, (length, width, droop) = Vector(spec["pivot"]), spec["leaf"]
    canopy = Mesh()
    for centre, radii, leaves in spec["masses"]:
        canopy.add(mass(rng, Vector(centre), radii, 26, spec["tones"]))
        canopy.add(tuft(rng, Vector(centre), radii, leaves * 3 // 2, length, width, droop, tones=spec["tones"]))
    return rest([Node("body", floored(body)), Node("PART_CANOPY", canopy.moved(lambda p: p - pivot), pivot)])


# ---------------------------------------------------------------- shrubs

def shrub_a() -> list[Node]:
    """Dense rosette of long pointed leaves in three crowns, like a young screw pine."""
    rng, body = Random("shrub_a"), mass(Random("core_a"), Vector((0, 0, 0.26)), (0.30, 0.30, 0.25), 22)
    for centre, count, reach, rise in (((0.0, 0.0, 0.18), 18, 0.50, 1.75), ((0.17, 0.10, 0.36), 12, 0.34, 2.5),
                                       ((-0.16, -0.08, 0.30), 12, 0.36, 2.0), ((0.0, 0.04, 0.10), 13, 0.52, 0.85)):
        for i in range(count):
            yaw = 2 * pi * i / count + rng.uniform(-0.25, 0.25)
            r = reach * rng.uniform(0.82, 1.1)
            spine = arc(Vector(centre), yaw, r, rise * rng.uniform(0.85, 1.1), rise * 0.55, 4)
            tone = TONES[(i + int(rise)) % 3]
            body.add(blade(spine, [0.05, 0.115, 0.075], 0.022, ("mat_leaf_dark", tone, tone)))
    return rest([Node("body", floored(body))])


def shrub_b() -> list[Node]:
    """Lumpy clipped-looking mounds with small leaves and bare twigs poking out."""
    rng, body = Random("shrub_b"), Mesh()
    for centre, radii, leaves in (((-0.12, 0.02, 0.30), (0.36, 0.34, 0.30), 26), ((0.24, 0.12, 0.26), (0.27, 0.27, 0.25), 18),
                                  ((0.08, -0.22, 0.42), (0.28, 0.26, 0.28), 18), ((-0.05, 0.10, 0.62), (0.24, 0.23, 0.20), 16)):
        body.add(mass(rng, Vector(centre), radii, 24))
        body.add(tuft(rng, Vector(centre), radii, leaves, 0.15, 0.12, 0.05, -0.3))
    for a, high in ((35, 0.86), (150, 0.70), (255, 0.78), (320, 0.55)):
        tip = around(a, 0.46, high)
        body.add(limb([(0, 0, 0.02), tuple(around(a + 14, 0.26, high * 0.62)), tuple(tip)], 0.035, 0.012, 5))
        for turn in (-1.1, 0.0, 1.1):
            yaw = radians(90 - a) + turn
            body.add(blade(arc(tip - Z * 0.02, yaw, 0.15, 0.7, 0.8, 3), [0.03, 0.09], 0.016, ("mat_leaf_light",) * 3))
    return rest([Node("body", floored(body))])


# ---------------------------------------------------------------- sea rock

# Way up: (distance towards the front, top height) of the three treads; the summit is 0.55 m above the last.
TREADS: tuple[tuple[float, float], ...] = ((1.90, 0.55), (1.46, 1.10), (1.02, 1.65))
SUMMIT: float = 2.20


def sea_rock() -> list[Node]:
    """Tall flat topped rock in the sea with a stair of stones on the front, where Wilson sits to watch."""
    rng = Random("sea_rock")
    body = block(rng, Vector((0, -0.45, 0)), 1.55, 1.40, 0, SUMMIT, 11, flare=1.16)
    for i, (y, top) in enumerate(TREADS):
        body.add(block(rng, Vector(((-0.10, 0.12, -0.05)[i], y, 0)), 0.78 - 0.07 * i, 0.46, 0, top, 8, flare=1.05))
    body.add(buttress(rng, ((62, 1.60, 0.66, 1.35, "mat_stone"), (100, 1.72, 0.52, 0.80, "mat_stone_dark"),
                            (140, 1.55, 0.72, 1.75, "mat_stone_dark"), (185, 1.60, 0.66, 1.20, "mat_stone"),
                            (228, 1.52, 0.76, 1.85, "mat_stone"), (272, 1.70, 0.58, 0.95, "mat_stone_dark"),
                            (305, 1.56, 0.64, 1.45, "mat_stone"), (38, 1.92, 0.34, 0.50, "mat_stone_dark"),
                            (333, 1.94, 0.38, 0.42, "mat_stone"), (118, 2.02, 0.26, 0.30, "mat_stone"),
                            (210, 2.00, 0.28, 0.36, "mat_stone_dark"))))
    # Broken flanks: knobs sunk into the sides and two jutting strata, so no face of the mass stays a plain wall.
    for a, z, size in ((75, 1.05, 0.46), (118, 0.55, 0.42), (132, 1.45, 0.38), (165, 1.20, 0.50), (205, 0.70, 0.44),
                       (222, 1.55, 0.36), (250, 1.05, 0.48), (292, 1.50, 0.40), (318, 0.95, 0.36)):
        body.add(rock(rng, size, size * 0.8, size * 1.15, around(a, 1.30, z - size * 0.4) - Y * 0.45, -radians(a), 3,
                      "mat_stone_dark" if z < 0.8 else "mat_stone"))
    for a, z in ((150, 0.95), (268, 1.60)):
        body.add(block(rng, around(a, 1.30) - Y * 0.45, 0.62, 0.55, z - 0.20, z, 8, flare=1.05))
    # Dark tide band: low faces of the whole mass are wet stone.
    for i, t in enumerate(body.t):
        if sum(body.v[j].z for j in t) / 3 < 0.28:
            body.m[i] = "mat_stone_dark"
    spots = [(around(a, 5, z), -around(a, 1)) for a, z in ((25, 0.35), (75, 0.55), (115, 0.30), (160, 0.60), (205, 0.45),
                                                          (250, 0.30), (290, 0.55), (345, 0.25))]
    body.add(barnacles(rng, body, spots, 5))
    tree_ = body.tree()
    for a, z in ((45, 0.55), (90, 0.45), (128, 0.75), (172, 0.50), (218, 0.80), (262, 0.45), (298, 0.70), (322, 0.40)):
        hit = tree_.ray_cast(around(a, 5, z), -around(a, 1))[0]
        for _ in range(4):
            p = hit + around(a, 0.03) + around(a + 90, rng.uniform(-0.18, 0.18), rng.uniform(-0.05, 0.08))
            body.add(weed(rng, p, radians(90 - a), rng.uniform(0.20, 0.36), -rng.uniform(0.32, 0.52), 0.12))
    # Loose pebbles and green tufts caught on the summit rim and the treads, clear of the seat.
    top = body.tree()
    for x, y, size in ((0.82, -0.25, 0.14), (0.62, 0.10, 0.08), (-0.90, -0.55, 0.11), (-0.70, -1.25, 0.09),
                       (0.55, -1.30, 0.13), (0.45, 1.46, 0.08), (-0.42, 1.90, 0.07)):
        hit = top.ray_cast(Vector((x, y, 9)), -Z)[0]
        body.add(rock(rng, size, size * 0.8, size * 0.7, hit - Z * 0.02, rng.uniform(0, 3), 1, sides=5))
        for k in range(4):
            body.add(weed(rng, hit + Vector((size, 0, 0.004)), k * 1.7 + x, rng.uniform(0.16, 0.26), 0.07, 0.06))
    nodes = rest([Node("body", floored(body))])
    body_mesh = nodes[0].mesh
    # ANCHOR_SIT +Y is where Wilson looks: the sea behind the rock, away from the stair.
    seat = Vector((0, -0.70, 9))
    seat.z = body_mesh.tree().ray_cast(seat, -Z)[0].z
    front = max(p.y for p in body_mesh.v)
    return nodes + [Node("ANCHOR_SIT", loc=seat, rot=Matrix.Rotation(pi, 3, "Z")),
                    Node("ANCHOR_APPROACH", loc=Vector((0, front + 0.55, 0)))]


# ---------------------------------------------------------------- tide pool

WATER_Z: float = 0.15


def tide_pool() -> list[Node]:
    """Shallow pool in the stone shore: uneven rim of rocks, barnacles, seaweed and a water surface."""
    rng = Random("tide_pool")
    body = loft([ring(rng, 18, 2.20, 0, 0.12), ring(rng, 18, 1.94, 0.17, 0.08, 0.008), ring(rng, 18, 1.52, 0.04, 0.10)],
                ["mat_stone"] * 4)
    # Rim: rocks all around, sizes and distance uneven; every gap is overlapped by its neighbour.
    for i in range(24):
        angle = i * 15 + rng.uniform(-4, 4)
        big = i in (1, 6, 10, 15, 16, 21)
        radius = rng.uniform(0.38, 0.45) if big else rng.uniform(0.30, 0.38)
        body.add(rock(rng, radius, radius * 0.72, rng.uniform(0.46, 0.68) if big else rng.uniform(0.24, 0.38),
                      around(angle, rng.uniform(1.84, 1.98)), -radians(angle), 2))
    for angle, distance, size in ((8, 2.34, 0.19), (74, 2.32, 0.16), (131, 2.36, 0.20), (198, 2.33, 0.17), (287, 2.35, 0.19)):
        body.add(rock(rng, size, size * 0.8, size * 0.8, around(angle, distance), rng.uniform(0, 3), 1))
    # Stones and shells inside the pool: some break the surface, the rest show when it is dry.
    for angle, distance, size, high in ((40, 1.15, 0.26, 0.24), (168, 0.85, 0.34, 0.30), (185, 1.22, 0.17, 0.19),
                                        (300, 1.25, 0.22, 0.22), (250, 0.40, 0.14, 0.09)):
        body.add(rock(rng, size, size * 0.8, high, around(angle, distance, 0.02), rng.uniform(0, 3), 2))
    for angle, distance, size in ((15, 0.7, 0.14), (110, 1.3, 0.11), (322, 0.9, 0.12), (78, 2.22, 0.13), (222, 2.24, 0.11)):
        body.add(shell(around(angle, distance, 0.05 if distance < 2 else 0.01), size, rng.uniform(0, 6)))
    spots = [(around(a, r, 3), -Z) for a, r in ((5, 1.95), (52, 2.02), (98, 1.92), (147, 2.05), (205, 1.98),
                                                (244, 2.08), (318, 1.94))]
    body.add(barnacles(rng, body, spots, 5))
    # Algae: ribbons floating from the inner edge and tufts drying outside the rim.
    for angle, count in ((30, 4), (125, 5), (215, 3), (275, 4), (345, 3)):
        for _ in range(count):
            a = angle + rng.uniform(-13, 13)
            body.add(weed(rng, around(a, 1.72, WATER_Z + 0.012), radians(90 - a) + pi + rng.uniform(-0.5, 0.5),
                          rng.uniform(0.28, 0.55), 0.015))
    for angle in (62, 180, 255):
        for _ in range(4):
            body.add(weed(rng, around(angle + rng.uniform(-8, 8), 2.20, 0.03), radians(90 - angle) + rng.uniform(-0.7, 0.7),
                          rng.uniform(0.2, 0.36), 0.03))
    water = loft([ring(Random("edge"), 20, 1.84, 0.045, 0.10), ring(Random("edge"), 20, 1.84, WATER_Z, 0.10),
                  ring(rng, 20, 1.15, WATER_Z + 0.012, 0.09, 0.006), ring(rng, 20, 0.50, WATER_Z - 0.004, 0.08, 0.006)],
                 ["mat_water:tide"] * 5)
    nodes = rest([Node("body", floored(body)), Node("PART_FILL_WATER", water)])
    front = max(p.y for p in nodes[0].mesh.v)
    return nodes + [Node("ANCHOR_APPROACH", loc=Vector((0, front + 0.55, 0)))]


# ---------------------------------------------------------------- coast rocks

# Per variant: shards (x, y, radius, height, lean, slant).
COAST: dict[str, tuple[tuple[float, float, float, float, tuple[float, float], float], ...]] = {
    "coast_rock_a": ((-0.15, -0.05, 0.68, 3.00, (0.22, -0.10), 0.7), (0.62, 0.18, 0.46, 2.15, (0.20, 0.05), 0.9),
                     (-0.72, 0.30, 0.42, 1.45, (-0.14, 0.08), 0.6), (0.20, 0.68, 0.36, 0.80, (0.02, 0.10), 0.5)),
    "coast_rock_b": ((0.05, -0.10, 0.82, 2.20, (-0.55, 0.0), 1.1), (-0.55, 0.20, 0.55, 1.60, (-0.45, 0.05), 1.0),
                     (0.80, 0.05, 0.50, 1.15, (-0.20, 0.0), 0.8), (0.35, 0.72, 0.30, 0.55, (0.0, 0.08), 0.4)),
    "coast_rock_c": ((-0.30, 0.05, 0.38, 1.55, (-0.08, -0.05), 0.5), (0.22, -0.18, 0.34, 1.25, (0.10, -0.08), 0.8),
                     (0.38, 0.30, 0.30, 0.85, (0.10, 0.10), 0.6), (-0.10, 0.45, 0.28, 0.62, (0.0, 0.10), 0.9)),
}


def coast_rock(name: str) -> list[Node]:
    """Upright angular rocks of the east coast, with dark rubble, pale barnacles and weed at the foot."""
    rng, body = Random(name), Mesh()
    for x, y, radius, height, lean, slant in COAST[name]:
        body.add(shard(rng, Vector((x, y, 0)), radius, height, lean, slant))
        # Two or three broken ledges glued to the flank at different heights.
        for k in range(2 + (height > 1.4)):
            level = 0.18 + 0.24 * k + rng.uniform(-0.04, 0.04)
            a = rng.uniform(0, 360)
            at = Vector((x + lean[0] * level, y + lean[1] * level, height * level)) + around(a, radius * 0.68)
            body.add(shard(rng, at, radius * 0.40, height * rng.uniform(0.20, 0.30), slant=0.9, sides=5))
    for i in range(6):
        a = i * 60 + rng.uniform(-20, 20)
        size = rng.uniform(0.13, 0.26)
        body.add(rock(rng, size, size * 0.8, size * 0.9, around(a, rng.uniform(0.85, 1.05)), rng.uniform(0, 3), 1,
                      "mat_stone_dark"))
    body.add(barnacles(rng, body, [(around(a, 4, z), -around(a, 1)) for a, z in ((20, 0.35), (140, 0.5), (265, 0.3))],
                       mat="mat_stone_light"))
    tree_ = body.tree()
    for a in (65, 190, 325):
        hit = tree_.ray_cast(around(a, 4, 0.34), -around(a, 1))[0]
        for _ in range(3):
            body.add(weed(rng, hit + around(a, 0.02) + around(a + 90, rng.uniform(-0.12, 0.12)), radians(90 - a), 0.20, -0.28))
    return rest([Node("body", floored(body))])


# ---------------------------------------------------------------- tide line

def tideline(name: str, algae: int, sticks: int, shells: int) -> list[Node]:
    """Low wavy strip of what the tide leaves: algae, bleached twigs, shells and pebbles (1.5 x 0.5 m)."""
    rng, body = Random(name), Mesh()

    def spot(z: float = 0.0, spread: float = 0.15) -> Vector:
        """Random point of the wavy band."""
        x = rng.uniform(-0.54, 0.54)
        return Vector((x, 0.07 * sin(x * 4.2 + len(name)) + rng.uniform(-spread, spread), z))

    # Matted weed: ribbons mostly follow the line, so the strip reads as one band.
    for i in range(algae):
        yaw = rng.uniform(-0.5, 0.5) + (pi if i % 2 else 0)
        body.add(weed(rng, spot(0.010 + 0.004 * (i % 4), 0.12), yaw, rng.uniform(0.18, 0.36), rng.uniform(0.02, 0.06),
                      rng.uniform(0.06, 0.11)))
    for i in range(sticks):
        a, yaw, length = spot(0.035), rng.uniform(-0.6, 0.6), rng.uniform(0.24, 0.46)
        along = Vector((cos(yaw), sin(yaw), 0)) * length
        mid = a + along * 0.5 + Vector((0, rng.uniform(-0.04, 0.04), 0.012))
        body.add(limb([tuple(a), tuple(mid), tuple(a + along)], 0.024, 0.013, 5, "mat_wood:drift"))
        body.add(limb([tuple(mid), tuple(mid + Vector((0.08, 0.09, 0.02)))], 0.014, 0.006, 4, "mat_wood:drift"))
    for _ in range(shells):
        body.add(shell(spot(0.040, 0.20), rng.uniform(0.065, 0.095), rng.uniform(0, 6)))
    for _ in range(9):
        size = rng.uniform(0.035, 0.065)
        body.add(rock(rng, size, size * 0.8, size * 0.9, spot(0.0, 0.22), rng.uniform(0, 3), 1, sides=5))
    return rest([Node("body", floored(body))])


# ---------------------------------------------------------------- fallen branches

# Per variant: main limb, side limbs (path, radius), moss spots and dry leaf spots (index along the main limb).
BRANCHES: dict[str, dict] = {
    "branch_a": {"main": [(-0.68, -0.02, 0.085), (-0.28, 0.06, 0.080), (0.08, -0.04, 0.072), (0.40, 0.04, 0.050),
                          (0.68, -0.02, 0.028)],
                 "sides": [([(-0.28, 0.06, 0.08), (-0.10, 0.30, 0.075), (0.12, 0.40, 0.03)], 0.040),
                           ([(0.08, -0.04, 0.072), (0.26, -0.26, 0.12), (0.34, -0.34, 0.22)], 0.032),
                           ([(0.40, 0.04, 0.05), (0.55, 0.20, 0.04)], 0.022)],
                 "leaves": (3, 4), "moss": 1},
    "branch_b": {"main": [(-0.52, 0.14, 0.095), (-0.22, -0.02, 0.090), (0.05, -0.10, 0.082), (0.30, 0.02, 0.070),
                          (0.46, 0.26, 0.050)],
                 "sides": [([(0.05, -0.10, 0.08), (0.30, -0.24, 0.05), (0.55, -0.22, 0.025)], 0.055),
                           ([(-0.22, -0.02, 0.09), (-0.30, -0.25, 0.17), (-0.26, -0.38, 0.20)], 0.035)],
                 "leaves": (4,), "moss": 2},
}


def branch(name: str) -> list[Node]:
    """Fallen forest branch: crooked limbs, a splintered pale break, a few dead leaves."""
    rng, spec = Random(name), BRANCHES[name]
    main = [Vector(p) for p in spec["main"]]
    body = limb(spec["main"], main[0].z, 0.018)
    for points, radius in spec["sides"]:
        body.add(limb(points, radius, 0.010, 5))
    # Bark knots, snapped twigs and a moss cushion on the upper side.
    for i in range(1, len(main) - 1):
        top = main[i] + Z * main[0].z * 0.55
        side = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.7)).normalized()
        body.add(tube([main[i], main[i] + side * main[0].z * 1.7], [0.032, 0.018], 5, ("mat_wood:bark",)))
        if i == spec["moss"]:
            for k in range(5):
                p = top + Vector((rng.uniform(-0.09, 0.09), rng.uniform(-0.03, 0.03), -0.012))
                body.add(hull([p + Vector((d.x * 0.060, d.y * 0.045, d.z * 0.026)) * rng.uniform(0.7, 1.2)
                               for d in dome(10, -0.6)], "mat_leaf_dark"))
    # The break: pale splinters pushed out of the thick end.
    end = (main[0] - main[1]).normalized()
    u = end.orthogonal().normalized()
    for k in range(4):
        foot = main[0] - end * 0.03 + (Matrix.Rotation(k * pi / 2, 3, end) @ u) * main[0].z * 0.45
        body.add(tube([foot, foot + end * rng.uniform(0.08, 0.17)], [main[0].z * 0.48, 0.004], 4, ("mat_wood_light",)))
    for index in spec["leaves"]:
        for k in range(5):
            yaw = rng.uniform(0, 2 * pi)
            body.add(blade(arc(main[index] + jitter(rng, 0.03), yaw, rng.uniform(0.14, 0.22), 0.5, 0.9, 3), [0.03, 0.09],
                           0.012, ("mat_leaf:dry",) * 3))
    return rest([Node("body", floored(body))])


# Assets of the batch, in the order of the request, and their limits: (size, triangle ceiling, materials, empties).
ASSETS = {name: (lambda n=name: tree(n)) for name in TREES}
ASSETS |= {"shrub_a": shrub_a, "shrub_b": shrub_b, "sea_rock": sea_rock, "tide_pool": tide_pool}
ASSETS |= {name: (lambda n=name: coast_rock(n)) for name in COAST}
ASSETS |= {"tideline_a": lambda: tideline("tideline_a", 30, 4, 10), "tideline_b": lambda: tideline("tideline_b", 18, 9, 13)}
ASSETS |= {name: (lambda n=name: branch(n)) for name in BRANCHES}
SPEC = {**{n: (None, None, 4, set()) for n in ASSETS},
        "shrub_a": ((1.1, 1.1, 0.9), None, 4, set()), "shrub_b": ((1.1, 1.1, 0.9), None, 4, set()),
        "sea_rock": ((4.8, 4.8, 2.2), None, 4, {"ANCHOR_SIT", "ANCHOR_APPROACH"}),
        "tide_pool": ((5.2, 5.2, 0.6), None, 4, {"ANCHOR_APPROACH"})}
# The imported export, preview and check functions look these up in the landscape module.
land.ROOT = ROOT
land.ASSETS.update(ASSETS)
land.SPEC.update(SPEC)


# ---------------------------------------------------------------- checks of this batch

def own_rows(name: str, nodes: list[Node]) -> list[tuple[str, str, bool]]:
    """Measured requirements that only some assets have."""
    mesh = world(nodes)
    size = [max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v) for i in range(3)]
    reach = max((p.x ** 2 + p.y ** 2) ** 0.5 for p in mesh.v)
    if name in TREES:
        foot = nodes[0].mesh.tree()
        # Trunk radius by rays from outside, 75 cm up (above the root flare), around the trunk's own axis there.
        hits = [hit for a in range(0, 360, 10) if (hit := foot.ray_cast(around(a, 3, 0.75), -around(a, 1))[0])]
        radius = max(max(p[i] for p in hits) - min(p[i] for p in hits) for i in range(2)) / 2
        pivot = next(n.loc for n in nodes if n.name == "PART_CANOPY")
        low = min(p.z for p in world(nodes, ("body",)).v)
        return [(f"{name}: height 4 to 5.5 m", f"{size[2]:.2f} m", 4.0 <= size[2] <= 5.5),
                (f"{name}: trunk radius up to 0.4 m", f"{radius:.2f} m at 0.75 m", radius <= 0.4),
                (f"{name}: canopy is its own node, clear of Wilson (1.7 m)", f"pivot {pivot.z:.2f} m, lowest leaf {low:.2f} m",
                 low >= 1.7)]
    if name == "sea_rock":
        tree_ = nodes[0].mesh.tree()
        seat = next(n.loc for n in nodes if n.name == "ANCHOR_SIT")
        heights = [tree_.ray_cast(Vector((seat.x + i * 0.045, seat.y + j * 0.04, 9)), -Z)[0].z
                   for i in range(-5, 6) for j in range(-5, 6)]
        steps = [tree_.ray_cast(Vector((0, y, 9)), -Z)[0].z for y, _ in TREADS]
        return [("sea_rock: radius 2.4 m", f"{reach:.2f} m", 2.2 <= reach <= 2.65),
                ("sea_rock: flat seat of 0.45 x 0.40 m", f"height varies {max(heights) - min(heights):.3f} m",
                 max(heights) - min(heights) <= 0.02),
                ("sea_rock: stair up to the seat", ", ".join(f"{z:.2f}" for z in steps) + f", seat {seat.z:.2f} m",
                 all(b - a <= 0.62 for a, b in zip([0, *steps], [*steps, seat.z])))]
    if name == "tide_pool":
        body = nodes[0].mesh.tree()
        gaps = sum(body.ray_cast(Vector((0, 0, WATER_Z - 0.02)), around(a, 1))[0] is None for a in range(360))
        return [("tide_pool: radius 2.6 m", f"{reach:.2f} m", 2.4 <= reach <= 2.85),
                ("tide_pool: rim closed below the water level", f"{gaps} open directions of 360", gaps == 0)]
    if name.startswith("coast_rock"):
        return [(f"{name}: 1.5 to 3 m tall", f"{size[2]:.2f} m", 1.45 <= size[2] <= 3.15)]
    if name.startswith(("tideline", "branch")):
        long = max(size[:2])
        return [(f"{name}: low and 1 to 1.6 m long", f"{long:.2f} m long, {size[2]:.2f} m high",
                 1.0 <= long <= 1.65 and size[2] <= 0.35)]
    return []


def export_one(name: str) -> tuple[str, dict[str, bool], list[tuple[str, str, bool]]]:
    """Write <name>.blend/.glb and return its NOTES row, common flags and own checks."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    nodes = ASSETS[name]()
    land.export(name, nodes)
    row, flags, extra = land.check(name, nodes)
    return row, flags, extra + own_rows(name, nodes)


NOTES: str = """# Scenery batch: notes

Blender {version}, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
Rules: MODELING_CONVENTIONS.md section 9. The cave_mouth adjustment of the same request lives in `../landscape/`.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
{rows}

## Common checks (computed by the script)

| Item | Result |
|---|---|
{common}

## Checks per asset

| Item | Numbers | Result |
|---|---|---|
{checks}

## Choices
- Trees: `PART_CANOPY` pivots at the base of the foliage, for sway and fade; roots spread up to 0.85 m, flat on the ground.
- sea_rock: the step became a stair of three treads, because the seat is 2.2 m up. ANCHOR_SIT +Y looks away from the stair.
- Tide pool colour is the `tide_water` of content/diorama_look.json, in the `mat_water` slot.
- Shrubs, coast rocks, tide lines and branches are pure scenery: no anchors.
- Previews: lineups only (section 9, item 9).
- Weak point: in the gray lineup the tide pool water is close to the stone value; the colour render reads well.
"""


def main() -> None:
    """Generate every asset, the lineups and NOTES.md."""
    rows, checks, failed = [], [], {}
    for name in ASSETS:
        row, flags, extra = export_one(name)
        rows.append(row)
        checks += extra
        for key, ok in flags.items():
            failed.setdefault(key, []).extend([] if ok else [name])
    out = ROOT / "previews"
    land.preview(out / "lineup_trees_color.png", [["tree_a", "tree_b", "tree_c", "shrub_a", "shrub_b"]], 0.3, 0)
    land.preview(out / "lineup_coast_color.png",
                 [["sea_rock", "tide_pool"], ["coast_rock_a", "coast_rock_b", "coast_rock_c"]], 0.6, 1, 2.6)
    land.preview(out / "lineup_ground_color.png", [["tideline_a", "tideline_b"], ["branch_a", "branch_b"]],
                 0.25, 1, 0.3)
    common = "\n".join(f"| {k} | {'OK' if not v else 'FAIL: ' + ', '.join(v)} |" for k, v in failed.items())
    table = "\n".join(f"| {a} | {b} | {'OK' if c else 'FAIL'} |" for a, b, c in checks)
    (ROOT / "NOTES.md").write_text(NOTES.format(version=bpy.app.version_string, rows="\n".join(rows), common=common,
                                                checks=table))
    print("\n".join(rows + [common] + [f"{'OK  ' if c else 'FAIL'} {a}: {b}" for a, b, c in checks]))


if __name__ == "__main__":
    main()
