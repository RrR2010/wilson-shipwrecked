"""Camp and games kits: coir_tuft, woven_basket, torch, chopping_block, sea_salt, shell_chime, coconut_pin,
clay_figure, bone_die, spinning_top.

Example: export one model
    python -c "import common, camp_play as k; common.c.export('torch', k.torch())"
"""
from __future__ import annotations

from math import atan2, cos, pi, radians, sin
from random import Random

from common import (X, Y, Z, Mesh, Matrix, Node, Vector, arc, blob, block, build, c, dome, empty, hull, jitter, lathe,
                    leaf, loft, merge, outward, rope, solidify)


def around(deg: float, r: float, z: float = 0.0) -> Vector:
    """Point on a circle around Z."""
    return Vector((r * cos(radians(deg)), r * sin(radians(deg)), z))


def coir_tuft() -> list[Node]:
    """Hairy brown tinder: a small core and a hundred curling strands, some pale."""
    rng = Random("coir_tuft")
    body = blob(rng, Vector((0, 0, 0.055)), 0.075, 0.065, 0.048, 26, "mat_fiber:coir", 0.2, -0.8)
    for i, d in enumerate(dome(104, -0.55)):
        root = Vector((d.x * 0.062, d.y * 0.055, 0.055 + d.z * 0.042))
        out = Vector((d.x, d.y, d.z * 0.7)).normalized()
        curl = out.orthogonal().normalized() * rng.uniform(-0.04, 0.04)
        mid = root + out * rng.uniform(0.028, 0.045) + curl
        tip = mid + out * rng.uniform(0.020, 0.040) - curl * 0.6 + Z * rng.uniform(-0.015, 0.022)
        mid.z, tip.z = max(mid.z, 0.008), max(tip.z, 0.006)
        body.add(rope([root, mid, tip], 0.0065, "mat_husk_light" if i % 6 == 0 else "mat_fiber:coir", 3, 0.15))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.055))


def woven_basket() -> list[Node]:
    """Coarse weave: uprights with weft rows passing in front and behind, a braided rim and two loop handles."""
    rng = Random("woven_basket")
    stakes = 14
    radius = lambda z: 0.105 + 0.055 * sin(pi * min(z, 0.22) / 0.34)
    body = lathe(rng, [(0.11, 0), (0.115, 0.022), (0.098, 0.03)], 14, "mat_fiber_dark", 0.02)
    for i in range(stakes):
        a = i * 360 / stakes
        body.add(rope([around(a, radius(z) - 0.004, z) for z in (0.012, 0.07, 0.13, 0.19, 0.225)], 0.010, "mat_fiber_dark", 4))
    # Weft: each row swaps in/out at every upright, shifted by one row to row.
    for row in range(6):
        z = 0.038 + row * 0.031
        points = [around(i * 360 / stakes, radius(z) + (0.012 if (i + row) % 2 else -0.012), z + rng.uniform(-0.004, 0.004))
                  for i in range(stakes + 1)]
        body.add(rope(points, 0.0145, "mat_fiber" if row % 3 else "mat_fiber_dark", 5))
    top = radius(0.225)
    for twist in (0, 1):
        body.add(rope([around(i * 360 / 28, top + (0.009 if (i + twist) % 2 else -0.006), 0.232 + (0.009 if (i + twist) % 2 else -0.004))
                       for i in range(29)], 0.015, "mat_fiber", 5))
    for s in (-1, 1):
        body.add(rope([Vector((s * top, -0.05, 0.228)), Vector((s * (top + 0.028), -0.025, 0.268)),
                       Vector((s * (top + 0.028), 0.025, 0.268)), Vector((s * top, 0.05, 0.228))], 0.012, "mat_fiber_dark", 5))
    return build([("body", body)], empty("ANCHOR_GRIP", top + 0.02, 0, 0.265), empty("ANCHOR_GRIP_02", -top - 0.02, 0, 0.265),
                 *(empty(f"SOCKET_CONTENT_0{i + 1}", *around(90 + i * 120, 0.05, 0.05)) for i in range(3)))


def torch() -> list[Node]:
    """Stick lying along X with a bound, charred fiber head; the flame is left to the engine (ANCHOR_FIRE)."""
    rng = Random("torch")
    body = rope([Vector((x, y, 0.028)) for x, y in ((-0.40, 0.0), (-0.20, 0.012), (0.02, -0.004), (0.22, 0.006))],
                0.026, "mat_wood", 7)
    head = blob(rng, Vector((0.30, 0.005, 0.075)), 0.105, 0.078, 0.075, 30, "mat_char", 0.2, -0.95)
    body.add(head)
    for i in range(36):
        a, x = rng.uniform(0, 2 * pi), rng.uniform(0.22, 0.34)
        base = Vector((x, 0.005 + 0.06 * cos(a), max(0.012, 0.075 + 0.058 * sin(a))))
        tip = base + Vector((rng.uniform(0.06, 0.13), 0.035 * cos(a), 0.035 * sin(a)))
        tip.z = max(tip.z, 0.008)
        body.add(rope([base, tip], 0.008, "mat_char" if i % 3 else "mat_fiber", 3, 0.15))
    # Binding turns where head meets stick, and two on the grip.
    for x, r, z in ((0.205, 0.060, 0.062), (0.228, 0.072, 0.070), (0.251, 0.080, 0.075), (-0.28, 0.031, 0.030), (-0.25, 0.031, 0.030)):
        body.add(rope(arc(Vector((x, 0.004, z)), r, 0, 360, 10, Y, Z), 0.012, "mat_fiber", 4))
    body.add(blob(rng, Vector((-0.07, 0.03, 0.05)), 0.028, 0.022, 0.028, 10, "mat_wood", 0.2))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.27, 0.005, 0.03, c.frame(X, Y)), empty("ANCHOR_FIRE", 0.34, 0.005, 0.13))


def chopping_block() -> list[Node]:
    """Sawn stump with end grain rings, bark ribs, two root flares, axe cuts and a split."""
    rng = Random("chopping_block")
    sides, top = 15, 0.45
    profile = [(0.300, 0), (0.262, 0.08), (0.255, 0.26), (0.268, top), (0.225, top + 0.004), (0.165, top + 0.001),
               (0.105, top + 0.005), (0.050, top + 0.002)]
    body = lathe(rng, profile, sides, ["mat_wood_dark"] * 4 + ["mat_wood_light", "mat_wood", "mat_wood_light", "mat_wood",
                                                               "mat_wood_light"], 0.05)
    for i in range(sides):
        a = i * 360 / sides + rng.uniform(-6, 6)
        body.add(rope([around(a, 0.287, rng.uniform(0.02, 0.09)), around(a + 3, 0.262, 0.23), around(a - 2, 0.270, rng.uniform(0.36, 0.43))],
                      0.021, "mat_wood_dark" if i % 3 else "mat_wood", 4, 0.55))
    for a in (25, 160, 265):
        body.add(rope([around(a, 0.23, 0.14), around(a + 4, 0.33, 0.05), around(a + 7, 0.40, 0.022)], 0.065, "mat_wood_dark", 6, 0.3))
    for x, y, deg, length in ((0.03, 0.05, 20, 0.17), (-0.05, 0.01, 34, 0.13), (0.09, -0.07, -8, 0.10)):
        body.add(block(Vector((x, y, top + 0.004)), (length, 0.012, 0.008), "mat_wood_dark", 0.003,
                       turn=Matrix.Rotation(radians(deg), 3, "Z")))
    # A wedge shaped split running in from the rim.
    body.add(hull([Vector((-0.262, -0.07, top + 0.004)), Vector((-0.262, -0.115, top + 0.004)), Vector((-0.11, -0.05, top + 0.006)),
                   Vector((-0.27, -0.09, 0.30))], "mat_wood_dark"))
    return build([("body", body)], empty("ANCHOR_WORK", 0, 0, top + 0.01), empty("ANCHOR_SIT", 0, 0, top + 0.01),
                 empty("ANCHOR_HIT", 0.05, 0.03, top + 0.01), empty("ANCHOR_APPROACH", 0, 0.75, 0))


def sea_salt() -> list[Node]:
    """Flat white crust with a pile of little cubic crystals."""
    rng = Random("sea_salt")
    n = 13
    outline = [around(i * 360 / n, rng.uniform(0.075, 0.115)) for i in range(n)]
    body = hull(outline + [p * 0.75 + Z * rng.uniform(0.016, 0.024) for p in outline], "mat_salt_shade")
    for i in range(24):
        r = 0.082 * ((i + 0.4) / 24) ** 0.5
        side = rng.uniform(0.020, 0.040) * (1.15 - r * 3)
        turn = Matrix.Rotation(rng.uniform(0, pi), 3, "Z") @ Matrix.Rotation(rng.uniform(-0.5, 0.5), 3, "X")
        body.add(block(around(i * 137.5, r, 0.075 - r * 0.62), (side, side, side), "mat_salt" if i % 4 else "mat_salt_shade",
                       side * 0.14, turn=turn))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.05))


def shell_chime() -> list[Node]:
    """Cord laid along X with a twig toggle and a cascade of scallops and spiral shells hanging off it."""
    rng = Random("shell_chime")
    path = [Vector((-0.42 + 0.84 * i / 14, 0.035 * sin(i * 0.9), 0.016)) for i in range(15)]
    body = rope(path, 0.014, "mat_fiber", 5)
    body.add(rope([Vector((-0.44, -0.09, 0.026)), Vector((-0.425, 0.095, 0.026))], 0.024, "mat_wood", 6))

    def scallop(hinge: Vector, deg: float, size: float, mat: str) -> Mesh:
        """Thin fluted fan opening from the hinge towards ``deg``, with its two little hinge ears."""
        rim = [hinge + around(deg - 66 + i * 11, size * (1.0 - 0.10 * abs(i - 6) / 6) * (1.0 if i % 2 == 0 else 0.93),
                              0.006 if i % 2 else 0.024) for i in range(13)]
        fan = Mesh([hinge + Z * 0.030] + rim, [[0, i, i + 1] for i in range(1, 13)], [mat] * 12)
        ears = [blob(rng, hinge + around(deg + side, size * 0.16, 0.022), 0.016, 0.016, 0.010, 9, mat, 0.1) for side in (-95, 95)]
        return merge(solidify(fan, 0.012), *ears)

    for i in range(7):
        at = path[2 * i + 1]
        side = 1 if i % 2 else -1
        hang = at + Vector((0.035, side * (0.06 + 0.02 * (i % 3)), 0.0))
        body.add(rope([at, at.lerp(hang, 0.5) + Z * 0.012, hang], 0.007, "mat_fiber", 4))
        if i % 3 == 2:
            # Spiral shell: rings shrinking along the hanging direction.
            d = (hang - at).normalized()
            for k, r in enumerate((0.030, 0.023, 0.016, 0.009)):
                body.add(blob(rng, hang + d * (0.022 * k + 0.012) + Z * (r - 0.012), r, r, r * 0.9, 12,
                              "mat_shell_pink" if k % 2 else "mat_shell", 0.1))
        else:
            body.add(scallop(hang, 90 * side - 14 * side, 0.115 - 0.008 * i, "mat_shell" if i % 2 else "mat_shell_pink"))
    return build([("body", body)], empty("SOCKET_ATTACHMENT_01", -0.43, 0, 0.026), empty("ANCHOR_GRIP", 0, 0, 0.02))


def coconut_pin() -> list[Node]:
    """Chubby skittle carved from husk with a round head and a painted neck band."""
    rng = Random("coconut_pin")
    body = lathe(rng, [(0.052, 0), (0.072, 0.035), (0.080, 0.085), (0.060, 0.150), (0.032, 0.190), (0.030, 0.205),
                       (0.052, 0.228), (0.056, 0.255), (0.040, 0.288), (0.012, 0.300)], 11,
                 ["mat_husk_light", "mat_husk", "mat_husk", "mat_husk", "mat_husk", "mat_paint", "mat_husk_light",
                  "mat_husk_light", "mat_husk_light", "mat_husk_light", "mat_husk_light"], 0.025)
    for i in range(9):
        a = i * 40 + 7
        body.add(rope([around(a, 0.063, 0.018), around(a + 6, 0.082, 0.085), around(a + 2, 0.058, 0.155)], 0.006,
                      "mat_husk_light" if i % 3 == 0 else "mat_husk", 3, 0.3))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.19), empty("ANCHOR_HIT", 0, 0.08, 0.085, c.frame(Y, Z)))


def clay_figure() -> list[Node]:
    """Squat clay person with a round head, an oversized nose, pebble eyes, a lopsided smile and roll arms."""
    rng = Random("clay_figure")
    body = lathe(rng, [(0.105, 0), (0.128, 0.040), (0.112, 0.125), (0.078, 0.195), (0.052, 0.225)], 11, "mat_clay", 0.06)
    body.add(blob(rng, Vector((0.004, 0, 0.300)), 0.100, 0.095, 0.092, 44, "mat_clay", 0.035))
    # The nose he is so proud of, the eyes and the smile (higher on one side).
    body.add(rope([Vector((0.004, 0.075, 0.298)), Vector((0.006, 0.135, 0.288)), Vector((0.008, 0.168, 0.270))], 0.032, "mat_clay", 7, 0.7))
    for x in (-0.040, 0.046):
        body.add(blob(rng, Vector((x, 0.090, 0.330)), 0.015, 0.012, 0.017, 12, "mat_clay_dark", 0.05))
    body.add(rope([Vector((-0.045, 0.082, 0.262)), Vector((-0.010, 0.094, 0.245)), Vector((0.028, 0.092, 0.250)),
                   Vector((0.055, 0.076, 0.274))], 0.008, "mat_clay_dark", 4))
    # One arm down, the other waving; three coat buttons pressed with a twig.
    body.add(rope([Vector((-0.085, 0, 0.185)), Vector((-0.150, 0.015, 0.140)), Vector((-0.160, 0.03, 0.075))], 0.028, "mat_clay", 6, 0.8))
    body.add(rope([Vector((0.085, 0, 0.185)), Vector((0.160, 0.02, 0.215)), Vector((0.180, 0.03, 0.295))], 0.028, "mat_clay", 6, 0.8))
    for z, y in ((0.070, 0.124), (0.115, 0.112), (0.160, 0.094)):
        body.add(blob(rng, Vector((0, y, z)), 0.012, 0.010, 0.012, 10, "mat_clay_dark", 0.05))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.17), empty("ANCHOR_APPROACH", 0, 0.45, 0))


def bone_die() -> list[Node]:
    """Chunky bone cube with all 21 pips; opposite faces add up to seven, the one pip is bigger."""
    rng = Random("bone_die")
    half = 0.068
    body = block(Vector((0, 0, half)), (2 * half,) * 3, "mat_bone", 0.017, rng, 0.0025)
    g = 0.033
    layouts = {1: [(0, 0)], 2: [(-g, -g), (g, g)], 3: [(-g, -g), (0, 0), (g, g)], 4: [(-g, -g), (g, -g), (-g, g), (g, g)],
               5: [(-g, -g), (g, -g), (-g, g), (g, g), (0, 0)], 6: [(-g, -g), (g, -g), (-g, 0), (g, 0), (-g, g), (g, g)]}
    for value, normal in ((1, Z), (6, -Z), (2, Y), (5, -Y), (3, X), (4, -X)):
        u = normal.orthogonal().normalized()
        v = normal.cross(u)
        for a, b in layouts[value]:
            centre = Vector((0, 0, half)) + normal * half + u * a + v * b
            r = 0.020 if value == 1 else 0.0135
            # Slightly proud of the face (0.5 mm), except under the die, where it stays flush inside.
            lift = -0.001 if normal == -Z else 0.0012
            body.add(hull([centre + (u * cos(k * pi / 4) + v * sin(k * pi / 4)) * r + normal * h
                           for k in range(8) for h in (-0.006, lift)], "mat_bone_dark"))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, half))


def spinning_top() -> list[Node]:
    """Wooden top at rest, leaning on its tip and disc rim: spike, fat disc, red rings and a stem."""
    rng = Random("spinning_top")
    body = lathe(rng, [(0.006, 0), (0.035, 0.040), (0.092, 0.088), (0.098, 0.108), (0.085, 0.124), (0.022, 0.138),
                       (0.020, 0.185), (0.030, 0.196), (0.014, 0.205)], 14,
                 ["mat_wood", "mat_wood", "mat_paint", "mat_wood_light", "mat_paint", "mat_wood_light", "mat_wood",
                  "mat_paint", "mat_paint", "mat_paint"], 0.012)
    for r, z in ((0.062, 0.132), (0.036, 0.137)):
        body.add(rope(arc(Vector((0, 0, z)), r, 0, 360, 14), 0.0055, "mat_paint", 4))
    # Lean it until the line from the tip to the widest rim (r 0.098 at z 0.108) lies on the ground.
    rest = Matrix.Rotation(atan2(0.108, 0.098), 3, "Y")
    body = body.moved(lambda p: rest @ p)
    return build([("body", body)], empty("ANCHOR_GRIP", *(rest @ Vector((0, 0, 0.16)))))


KIT = {
    "coir_tuft": (coir_tuft, "S", "ANCHOR_GRIP"),
    "woven_basket": (woven_basket, "M", "ANCHOR_GRIP ANCHOR_GRIP_02 SOCKET_CONTENT_01 SOCKET_CONTENT_03"),
    "torch": (torch, "M", "ANCHOR_GRIP ANCHOR_FIRE"),
    "chopping_block": (chopping_block, "M", "ANCHOR_WORK ANCHOR_SIT ANCHOR_HIT ANCHOR_APPROACH"),
    "sea_salt": (sea_salt, "S", "ANCHOR_GRIP"),
    "shell_chime": (shell_chime, "M", "SOCKET_ATTACHMENT_01 ANCHOR_GRIP"),
    "coconut_pin": (coconut_pin, "S", "ANCHOR_GRIP ANCHOR_HIT"),
    "clay_figure": (clay_figure, "M", "ANCHOR_GRIP ANCHOR_APPROACH"),
    "bone_die": (bone_die, "S", "ANCHOR_GRIP"),
    "spinning_top": (spinning_top, "S", "ANCHOR_GRIP"),
}
