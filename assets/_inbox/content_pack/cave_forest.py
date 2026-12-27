"""Cave and forest kits: clay_pot, drip_spike, hollow_log, resin_lump, wild_guava, wood_grub, orchid.

Example: export one model
    python -c "import common, cave_forest as k; common.c.export('hollow_log', k.hollow_log())"
"""
from __future__ import annotations

from math import atan2, cos, pi, radians, sin
from random import Random

from common import (X, Y, Z, Mesh, Matrix, Node, Vector, arc, blob, block, build, c, empty, hull, jitter, lathe, leaf,
                    loft, merge, outward, rope)


def around(deg: float, r: float, z: float = 0.0) -> Vector:
    """Point on a circle around Z."""
    return Vector((r * cos(radians(deg)), r * sin(radians(deg)), z))


def clay_pot() -> list[Node]:
    """Round bellied ochre jar with a hand painted zigzag, two lugs and a chipped lip; water is a separate part."""
    rng = Random("clay_pot")
    profile = [(0.12, 0), (0.215, 0.07), (0.245, 0.19), (0.205, 0.31), (0.125, 0.385), (0.115, 0.43), (0.165, 0.485),
               (0.150, 0.500), (0.105, 0.480), (0.088, 0.41), (0.165, 0.29), (0.205, 0.18), (0.18, 0.085), (0.10, 0.05)]
    body = lathe(rng, profile, 13, "mat_clay", 0.02)
    # Painted band: a zigzag between two thin lines, hugging the belly.
    zig = [around(i * 360 / 20, 0.245 if i % 2 else 0.247, 0.215 if i % 2 else 0.150) for i in range(21)]
    body.add(rope(zig, 0.009, "mat_clay_dark", 4))
    for z, r in ((0.125, 0.236), (0.245, 0.233)):
        body.add(rope(arc(Vector((0, 0, z)), r, 0, 360, 20), 0.008, "mat_clay_dark", 4))
    for a in (0, 180):
        body.add(rope([around(a - 14, 0.19, 0.335), around(a, 0.245, 0.355), around(a + 14, 0.19, 0.335)], 0.022, "mat_clay", 6))
    # A lump of darker repair clay on the lip and two thumb marks.
    body.add(blob(rng, around(130, 0.158, 0.488), 0.035, 0.03, 0.022, 12, "mat_clay_dark", 0.2))
    water = lathe(rng, [(0.14, 0.295), (0.155, 0.320)], 13, "mat_water", 0.0)
    return build([("body", body), ("PART_FILL_WATER", water)], empty("ANCHOR_GRIP", 0.235, 0, 0.35),
                 empty("ANCHOR_REACH", 0, 0.12, 0.49), empty("SOCKET_CONTENT", 0, 0, 0.055),
                 empty("SOCKET_CONTENT_FULL", 0, 0, 0.32))


def drip_spike() -> list[Node]:
    """Cream stalagmite grown in uneven tiers with a wet cap, two young ones, a puddle and a waiting drop."""
    rng = Random("drip_spike")
    cream, wet = "mat_stone:cream", "mat_stone_wet"

    def spike(at: Vector, height: float, radius: float, sides: int) -> Mesh:
        """Stalagmite of stacked melted rings; the two top bands are wet."""
        profile = [(radius * k, height * h) for k, h in ((1.0, 0), (0.80, 0.11), (0.84, 0.16), (0.58, 0.33), (0.63, 0.37),
                   (0.43, 0.56), (0.47, 0.60), (0.30, 0.80), (0.33, 0.84), (0.20, 0.97), (0.09, 1.0))]
        return lathe(rng, profile, sides, [cream] * 8 + [wet] * 4, 0.11, at)

    # Flat apron of old drips, the main spike and its two children.
    body = lathe(rng, [(0.46, 0), (0.40, 0.045), (0.22, 0.075)], 14, cream, 0.14)
    body.add(spike(Vector((0, -0.06, 0.04)), 1.30, 0.24, 11))
    body.add(spike(Vector((-0.27, 0.02, 0.02)), 0.52, 0.12, 8))
    body.add(spike(Vector((0.19, -0.23, 0.02)), 0.34, 0.09, 7))
    # Runs of fresh water down the sides.
    for a, top in ((40, 1.0), (150, 0.75), (285, 0.9)):
        path = [around(a + 6 * sin(i), 0.03 + 0.17 * i / 6, 0.04 + top * 1.24 * (1 - i / 6) + 0.02) + Vector((0, -0.06, 0))
                for i in range(7)]
        body.add(rope(path, 0.020, wet, 5))
    puddle = lathe(rng, [(0.165, 0.035), (0.150, 0.058)], 13, "mat_water", 0.12, Vector((0.06, 0.29, 0)), 0.75)
    rim = rope(arc(Vector((0.06, 0.29, 0.042)), 0.172, 0, 360, 13, X, Y * 0.78), 0.028, cream, 5)
    body.add(rim)
    drop = hull([Vector((0, -0.06, 1.375)) + Vector(p) for p in
                 ((0, 0, 0.05), (0.022, 0, 0), (-0.011, 0.019, 0), (-0.011, -0.019, 0), (0, 0, -0.022))], "mat_water")
    return build([("body", body), ("PART_FILL_WATER", puddle), ("PART_UNIT_01", drop)],
                 empty("ANCHOR_REACH", 0, -0.06, 1.34), empty("ANCHOR_APPROACH", 0.06, 0.75, 0),
                 empty("SOCKET_CONTENT", 0.06, 0.29, 0.05))


def hollow_log() -> list[Node]:
    """Lying trunk along X, open at both ends, with jagged rims, growth rings, a branch stub, bark ridges and moss."""
    rng = Random("hollow_log")
    sides, length, r_out, r_in = 13, 1.80, 0.33, 0.235
    jag_a, jag_b = [rng.uniform(-0.07, 0.07) for _ in range(sides)], [rng.uniform(-0.07, 0.07) for _ in range(sides)]
    bump = [1 + rng.uniform(-0.07, 0.07) for _ in range(sides)]

    def section(t: float, r: float, inner: bool = False) -> list[Vector]:
        """Ring at fraction t of the length; ends are jagged, the middle swells a little."""
        out = []
        for k in range(sides):
            a = 2 * pi * k / sides
            jag = jag_a[k] * (1 - t) + jag_b[k] * t if t in (0.0, 1.0) else 0.0
            q = r * bump[k] * (1.0 if inner else 1 + 0.05 * sin(pi * t * 3 + k))
            out.append(Vector((-length / 2 + length * t + jag, q * cos(a), r_out + q * sin(a))))
        return out

    # Outer skin left to right, the right rim, the hole back to the left, the left rim: one closed shell.
    steps = (0.0, 0.2, 0.45, 0.7, 1.0)
    rings = [section(t, r_out) for t in steps] + [section(1.0, (r_out + r_in) / 2 + 0.02, True)] + \
            [section(t, r_in, True) for t in (1.0, 0.5, 0.0)] + [section(0.0, (r_out + r_in) / 2 + 0.02, True)]
    mesh = Mesh([p for ring in rings for p in ring])
    mats = ["mat_wood_dark"] * 4 + ["mat_wood_light"] * 2 + ["mat_wood"] * 2 + ["mat_wood_light"] * 2
    for b in range(len(rings)):
        n = (b + 1) % len(rings)
        for i in range(sides):
            a0, a1, c0, c1 = b * sides + i, b * sides + (i + 1) % sides, n * sides + i, n * sides + (i + 1) % sides
            mesh.t += [[a0, a1, c0], [c0, a1, c1]]
            mesh.m += [mats[b]] * 2
    body = outward(mesh)
    # Bark ridges along the trunk, a broken branch and roots flaring at one end.
    for i in range(16):
        a = radians(i * 360 / 16 + rng.uniform(-8, 8))
        x0 = rng.uniform(-0.82, 0.1)
        x1 = x0 + rng.uniform(0.35, 0.75)
        body.add(rope([Vector((x, (r_out + 0.008) * cos(a + s), r_out + (r_out + 0.008) * sin(a + s)))
                       for x, s in ((x0, 0), ((x0 + x1) / 2, 0.07), (x1, -0.02))], 0.022, "mat_wood" if i % 3 else "mat_wood_dark", 4, 0.5))
    body.add(rope([Vector((0.30, 0.10, 0.60)), Vector((0.40, 0.17, 0.80)), Vector((0.50, 0.19, 0.85))], 0.085, "mat_wood_dark", 7, 0.62))
    body.add(lathe(rng, [(0.045, 0.86), (0.04, 0.875)], 7, "mat_wood_light", at=Vector((0.49, 0.19, 0))))
    for a in (205, 335):
        foot = around(a, 0.52, 0.02)
        body.add(rope([Vector((-0.72, 0.18 if a < 270 else -0.18, 0.16)), Vector((-0.92, foot.y * 0.8, 0.06)),
                       Vector((-1.03, foot.y, 0.028))], 0.075, "mat_wood_dark", 6, 0.3))
    # Moss cushions on top and spilling down the front.
    for x, a, s in ((-0.55, 80, 0.20), (-0.34, 58, 0.14), (0.02, 100, 0.12), (0.62, 68, 0.17), (0.74, 40, 0.09)):
        p = Vector((x, (r_out + 0.012) * cos(radians(a)), r_out + (r_out + 0.012) * sin(radians(a))))
        turn = Matrix.Rotation(radians(a - 90), 3, "X")
        moss = blob(rng, Vector(), s, s * 0.75, 0.045, 20, "mat_leaf_moss", 0.3)
        body.add(moss.moved(lambda q: turn @ q + p))
    return build([("body", body)], empty("ANCHOR_HIT", 0, 0, 2 * r_out), empty("ANCHOR_SIT", -0.15, 0, 2 * r_out),
                 empty("ANCHOR_APPROACH", 0, 0.85, 0), empty("SOCKET_CONTENT", 0, 0, r_out - r_in))


def resin_lump() -> list[Node]:
    """Flattened amber drop with runs and beads, sitting on the chip of bark it came off with."""
    rng = Random("resin_lump")
    bark = hull([Vector((x + rng.uniform(-0.012, 0.012), y + rng.uniform(-0.012, 0.012), z)) for x, y in
                 ((-0.15, -0.05), (-0.07, -0.10), (0.11, -0.085), (0.155, 0.02), (0.06, 0.095), (-0.10, 0.075))
                 for z in (0.0, 0.026)], "mat_wood_dark")
    drop = lathe(rng, [(0.075, 0.020), (0.098, 0.048), (0.080, 0.090), (0.040, 0.122), (0.010, 0.135)], 11,
                 "mat_resin", 0.09, Vector((-0.01, 0, 0)), 0.82)
    body = merge(bark, drop)
    for x, y, s in ((0.085, 0.015, 0.038), (0.115, -0.02, 0.024), (0.135, -0.045, 0.016), (-0.08, 0.045, 0.028)):
        body.add(blob(rng, Vector((x, y, 0.028 + s * 0.6)), s, s * 0.85, s * 0.8, 14, "mat_resin", 0.1))
    body.add(blob(rng, Vector((-0.035, 0.035, 0.108)), 0.030, 0.024, 0.020, 12, "mat_resin_light", 0.1))
    body.add(blob(rng, Vector((0.02, 0.055, 0.082)), 0.012, 0.012, 0.012, 9, "mat_resin_light", 0.05))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.08))


def wild_guava() -> list[Node]:
    """Round yellow green fruit with a leaf; eating it (hiding PART_PULP) leaves the stalk and the pink core."""
    rng = Random("wild_guava")
    pulp = lathe(rng, [(0.022, 0), (0.052, 0.012), (0.064, 0.050), (0.058, 0.090), (0.032, 0.114), (0.010, 0.112)], 11,
                 "mat_flesh:guava", 0.035)
    body = lathe(rng, [(0.010, 0.006), (0.028, 0.035), (0.026, 0.078), (0.008, 0.108)], 8, "mat_flesh_core", 0.1)
    body.add(rope([Vector((0, 0, 0.102)), Vector((0.004, 0, 0.135)), Vector((0.016, 0.003, 0.148))], 0.007, "mat_wood", 5, 0.8))
    for i in range(5):
        a = radians(i * 72)
        body.add(leaf([Vector((0, 0, 0.112)), Vector((0.022 * cos(a), 0.022 * sin(a), 0.122)),
                       Vector((0.036 * cos(a), 0.036 * sin(a), 0.116))], [0.008, 0.012, 0.0], "mat_leaf", 0.004))
    body.add(leaf([Vector((0.006, 0, 0.132)), Vector((0.045, 0.02, 0.150)), Vector((0.085, 0.035, 0.140)),
                   Vector((0.115, 0.045, 0.122))], [0.008, 0.045, 0.040, 0.0], "mat_leaf", 0.006))
    return build([("body", body), ("PART_PULP", pulp)], empty("ANCHOR_GRIP", 0, 0, 0.06))


def wood_grub() -> list[Node]:
    """Fat pale grub curled into a question mark: overlapping rings, dark head, jaws and tiny feet."""
    rng = Random("wood_grub")
    path = [Vector((0.085 * cos(a), 0.085 * sin(a), 0)) for a in (radians(-25 + 24 * i) for i in range(9))]
    radii = (0.020, 0.030, 0.038, 0.043, 0.045, 0.044, 0.041, 0.035, 0.030)
    body = Mesh()
    for i, (p, r) in enumerate(zip(path, radii)):
        body.add(blob(rng, p + Z * r * 0.95, r, r, r * 0.95, 22, "mat_flesh:grub", 0.04))
    head = path[-1] + (path[-1] - path[-2]).normalized() * 0.032
    body.add(blob(rng, head + Z * 0.028, 0.026, 0.026, 0.025, 16, "mat_bone_dark", 0.05))
    forward = (path[-1] - path[-2]).normalized()
    side = Z.cross(forward)
    for s in (-1, 1):
        base = head + forward * 0.020 + side * s * 0.012 + Z * 0.020
        body.add(rope([base, base + forward * 0.022 + side * s * 0.010, base + forward * 0.032 - side * s * 0.002], 0.006,
                      "mat_bone_dark", 4, 0.2))
        for i in (5, 6, 7):
            foot = path[i] * (1 + s * 0.42) + Z * 0.012
            body.add(blob(rng, foot, 0.009, 0.009, 0.012, 9, "mat_bone_dark", 0.05))
    # One freckle per ring, on the outer flank.
    for p, r in zip(path[1:-1], radii[1:-1]):
        body.add(blob(rng, p + p.normalized() * r * 0.82 + Z * r * 1.45, 0.006, 0.006, 0.006, 8, "mat_bone_dark", 0.0))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0.08, 0.05))


def orchid() -> list[Node]:
    """One lilac flower on an arched stem over four leaves, rooted on a chunk of bark."""
    rng = Random("orchid")
    bark = hull([Vector((x + rng.uniform(-0.01, 0.01), y + rng.uniform(-0.01, 0.01), z)) for z, k in ((0, 1.0), (0.048, 0.72))
                 for x, y in ((-0.11 * k, -0.04 * k), (-0.02, -0.085 * k), (0.10 * k, -0.04 * k), (0.085 * k, 0.065 * k),
                              (-0.07 * k, 0.07 * k))], "mat_wood_dark")
    body = bark
    for a, reach, lift in ((15, 0.17, 0.075), (105, 0.13, 0.06), (200, 0.18, 0.085), (290, 0.12, 0.05)):
        body.add(leaf([Vector((0, 0, 0.045)), around(a, reach * 0.45, 0.045 + lift), around(a, reach * 0.8, 0.045 + lift),
                       around(a, reach, 0.04 + lift * 0.4)], [0.02, 0.062, 0.052, 0.0], "mat_leaf", 0.010))
    stem = [Vector((0, 0, 0.04)), Vector((0.004, -0.01, 0.14)), Vector((0.012, 0.012, 0.215)), Vector((0.02, 0.055, 0.235))]
    body.add(rope(stem, 0.008, "mat_leaf", 5, 0.75))
    # Five petals in a face turned up and to the front, a pale lip and a bud.
    heart = stem[-1] + Vector((0, 0.008, 0.006))
    face = Vector((0.15, 0.62, 0.77)).normalized()
    u = face.orthogonal().normalized()
    v = face.cross(u)
    for i in range(5):
        a = radians(i * 72 + 54)
        d = u * cos(a) + v * sin(a)
        body.add(leaf([heart, heart + d * 0.038 + face * 0.010, heart + d * 0.072 + face * 0.004], [0.012, 0.052, 0.008],
                      "mat_petal", 0.007, face))
    body.add(leaf([heart, heart - v * 0.02 + face * 0.028, heart - v * 0.048 + face * 0.022], [0.012, 0.032, 0.0],
                  "mat_petal_light", 0.008, face))
    body.add(blob(rng, heart + face * 0.022, 0.012, 0.012, 0.012, 10, "mat_petal_light", 0.05))
    body.add(blob(rng, Vector((-0.012, -0.004, 0.18)), 0.014, 0.014, 0.02, 10, "mat_petal", 0.05))
    body.add(rope([stem[1], Vector((-0.012, -0.004, 0.172))], 0.005, "mat_leaf", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.05), empty("ANCHOR_APPROACH", 0, 0.35, 0))


KIT = {
    "clay_pot": (clay_pot, "M", "ANCHOR_GRIP ANCHOR_REACH SOCKET_CONTENT SOCKET_CONTENT_FULL"),
    "drip_spike": (drip_spike, "L", "ANCHOR_REACH ANCHOR_APPROACH SOCKET_CONTENT"),
    "hollow_log": (hollow_log, "L", "ANCHOR_HIT ANCHOR_SIT ANCHOR_APPROACH SOCKET_CONTENT"),
    "resin_lump": (resin_lump, "S", "ANCHOR_GRIP"),
    "wild_guava": (wild_guava, "S", "ANCHOR_GRIP"),
    "wood_grub": (wood_grub, "S", "ANCHOR_GRIP"),
    "orchid": (orchid, "S", "ANCHOR_GRIP ANCHOR_APPROACH"),
}
