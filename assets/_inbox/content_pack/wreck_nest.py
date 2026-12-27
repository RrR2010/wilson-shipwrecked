"""Shipwreck and nesting kits: ship_lantern, ship_kettle, salvage_trunk, buoyant_cask, iron_hook, cliff_nest,
nest_ladder, gull_guano, bone_whistle.

Example: export one model
    python -c "import common, wreck_nest as k; common.c.export('salvage_trunk', k.salvage_trunk())"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from common import (X, Y, Z, Mesh, Matrix, Node, Vector, arc, blob, block, build, c, empty, hull, jitter, lathe, leaf,
                    merge, rope)


def around(deg: float, r: float, z: float) -> Vector:
    """Point on a circle around Z."""
    return Vector((r * cos(radians(deg)), r * sin(radians(deg)), z))


def ship_lantern() -> list[Node]:
    """Round brass cage gone green, glass globe, six curved bars, wick holder and a carrying ring."""
    rng = Random("ship_lantern")
    # Stepped foot, then chimney cap with a little knob; both brass with verdigris.
    body = lathe(rng, [(0.125, 0), (0.135, 0.025), (0.105, 0.04), (0.11, 0.07), (0.075, 0.085)], 10, "mat_brass", 0.02)
    body.add(lathe(rng, [(0.075, 0.270), (0.118, 0.285), (0.122, 0.305), (0.06, 0.350), (0.04, 0.355), (0.045, 0.385),
                         (0.015, 0.395)], 10, "mat_brass", 0.02))
    # Six bars bulge around the globe, joined by a middle hoop; polished rivets where they meet.
    for i in range(6):
        a = i * 60 + 30
        body.add(rope([around(a, r, z) for r, z in ((0.095, 0.07), (0.128, 0.12), (0.140, 0.18), (0.128, 0.24), (0.100, 0.29))],
                      0.009, "mat_brass", 5))
        body.add(blob(rng, around(a, 0.146, 0.18), 0.016, 0.016, 0.016, 9, "mat_brass_light", 0.05))
    body.add(rope(arc(Vector((0, 0, 0.18)), 0.141, 0, 360, 18), 0.007, "mat_brass", 4))
    # Wick burner inside the glass.
    body.add(lathe(rng, [(0.035, 0.075), (0.03, 0.115), (0.012, 0.12)], 8, "mat_brass_light"))
    body.add(rope([Vector((0, 0, 0.11)), Vector((0.006, 0, 0.155))], 0.009, "mat_fiber", 4, 0.5))
    # Carrying ring over the cap.
    body.add(rope(arc(Vector((0, 0, 0.385)), 0.075, 0, 180, 9, X, Z), 0.011, "mat_brass_light", 5))
    globe = lathe(rng, [(0.07, 0.083), (0.112, 0.125), (0.122, 0.18), (0.110, 0.235), (0.07, 0.272)], 10, "mat_glass", 0.01)
    return build([("body", body), ("PART_GLASS", globe)], empty("ANCHOR_GRIP", 0, 0, 0.455), empty("ANCHOR_FIRE", 0, 0, 0.165))


def ship_kettle() -> list[Node]:
    """Deep rusty iron pot on three stubby feet, with ears, a raised bail and a hook; water is a separate part."""
    rng = Random("ship_kettle")
    # Outer belly up to the lip, then back down the inside to the floor: one closed thick shell.
    profile = [(0.11, 0.045), (0.185, 0.085), (0.225, 0.165), (0.21, 0.27), (0.19, 0.31), (0.225, 0.335), (0.215, 0.355),
               (0.17, 0.345), (0.175, 0.27), (0.185, 0.17), (0.15, 0.10), (0.08, 0.085)]
    body = lathe(rng, profile, 12, "mat_metal:rust", 0.015)
    for a in (90, 210, 330):
        body.add(lathe(rng, [(0.028, 0), (0.038, 0.035), (0.028, 0.075)], 6, "mat_metal_rust_dark", 0.05, around(a, 0.12, 0)))
    for s in (-1, 1):
        body.add(rope(arc(Vector((s * 0.215, 0, 0.29)), 0.038, 0, 360, 8, X, Z), 0.012, "mat_metal_rust_dark", 4))
    # Bail from ear to ear, leaning slightly back, with the hook it used to hang from.
    bail = [Vector((0.235 * cos(a), -0.07 * sin(a), 0.29 + 0.22 * sin(a))) for a in (pi * i / 12 for i in range(13))]
    body.add(rope(bail, 0.014, "mat_metal_rust_dark", 6))
    top = bail[6]
    body.add(rope([top + Vector((x, 0, z)) for x, z in ((0, -0.015), (0, 0.045), (0.028, 0.07), (0.052, 0.05), (0.047, 0.025))],
                  0.011, "mat_metal_rust_dark", 5, 0.7))
    # Darker rust flakes scattered over the outside.
    body.m = ["mat_metal_rust_dark" if m == "mat_metal:rust" and rng.random() < 0.13 else m for m in body.m]
    water = lathe(rng, [(0.165, 0.245), (0.175, 0.262)], 12, "mat_water", 0.0)
    return build([("body", body), ("PART_FILL_WATER", water)], empty("ANCHOR_GRIP", top.x, top.y, top.z),
                 empty("ANCHOR_HIT", 0, 0.225, 0.19, c.frame(Y, Z)), empty("SOCKET_CONTENT", 0, 0, 0.09),
                 empty("SOCKET_CONTENT_FULL", 0, 0, 0.27))


def salvage_trunk() -> list[Node]:
    """Big faded blue sea chest: hollow plank body, arched lid on a back hinge, iron corners, hasp and rope handles."""
    rng = Random("salvage_trunk")
    w, d, h, wall = 1.30, 0.70, 0.50, 0.055

    def plank(centre: Vector, size: tuple[float, float, float]) -> Mesh:
        """One painted board; bare wood shows through on some facets."""
        board = block(centre, size, "mat_wood_paint", 0.012, rng, 0.008)
        board.m = ["mat_wood" if rng.random() < 0.07 else m for m in board.m]
        return board

    # Floor and four walls of horizontal boards, plus short legs that lift it off the sand.
    body = block(Vector((0, 0, 0.085)), (w - 0.08, d - 0.08, 0.05), "mat_wood", 0.008)
    for level in range(3):
        z = 0.06 + (h - 0.06) * (level + 0.5) / 3
        for s in (-1, 1):
            body.add(plank(Vector((0, s * (d - wall) / 2, z)), (w - 0.02, wall, (h - 0.06) / 3 - 0.008)))
            body.add(plank(Vector((s * (w - wall) / 2, 0, z)), (wall, d - 2 * wall, (h - 0.06) / 3 - 0.008)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            corner = Vector((sx * (w / 2 - 0.02), sy * (d / 2 - 0.02), h / 2))
            body.add(block(corner, (0.085, 0.085, h), "mat_metal:rust", 0.018, rng, 0.004))
            body.add(block(Vector((corner.x, corner.y, 0.028)), (0.11, 0.11, 0.056), "mat_metal:rust", 0.02))
    # Front lock plate with its eye, and a rope handle on each end.
    body.add(block(Vector((0, d / 2 + 0.008, h - 0.09)), (0.17, 0.02, 0.14), "mat_metal:rust", 0.008))
    for s in (-1, 1):
        x = s * w / 2
        body.add(rope([Vector((x, -0.13, 0.35)), Vector((x + s * 0.055, -0.08, 0.27)), Vector((x + s * 0.06, 0.08, 0.27)),
                       Vector((x, 0.13, 0.35))], 0.022, "mat_fiber", 5))
    # Lid, modelled around the hinge line (back top edge): five boards on an arch and two end caps.
    hinge = Vector((0, -d / 2, h + 0.012))
    lid = Mesh()
    arch = [Vector((0, d * (1 - cos(pi * i / 5)) / 2, 0.19 * sin(pi * i / 5) + 0.02)) for i in range(6)]
    for a, b in zip(arch, arch[1:]):
        mid, slope = (a + b) / 2, (b - a)
        turn = Matrix.Rotation(slope.angle(Y) * (1 if slope.z > 0 else -1), 3, "X")
        board = block(mid, (w, slope.length - 0.006, 0.042), "mat_wood_paint", 0.01, rng, 0.006, None)
        lid.add(board.moved(lambda p, mid=mid, turn=turn: turn @ (p - mid) + mid))
    for s in (-1, 1):
        x = s * (w / 2 - 0.035)
        lid.add(hull([Vector((x + dx, p.y, p.z)) for p in arch + [Vector((0, 0, -0.005)), Vector((0, d, -0.005))]
                      for dx in (-0.025, 0.025)], "mat_wood_paint"))
        band = [Vector((s * 0.36, p.y, p.z + 0.028)) for p in arch]
        lid.add(rope(band, 0.022, "mat_metal:rust", 4))
    hasp = block(Vector((0, d + 0.022, -0.035)), (0.09, 0.022, 0.15), "mat_metal:rust", 0.008)
    nodes = [Node("SOCKET_LID", None, hinge, extra={"motion": "hinge", "axis": "x", "min_deg": 0, "max_deg": 105}),
             Node("PART_LID", lid, parent="SOCKET_LID"), Node("PART_LATCH", hasp, parent="SOCKET_LID"),
             Node("ANCHOR_OPEN", None, Vector((0, d + 0.035, -0.03)), parent="SOCKET_LID")]
    grips = [empty(f"ANCHOR_GRIP{n}", s * (w / 2 + 0.06), 0, 0.27) for n, s in (("", 1), ("_02", -1))]
    return build([("body", body)], *nodes, *grips, empty("ANCHOR_APPROACH", 0, 0.95, 0),
                 *(empty(f"SOCKET_CONTENT_0{i + 1}", x, 0, 0.11) for i, x in enumerate((-0.38, 0.0, 0.38))))


def buoyant_cask() -> list[Node]:
    """Small tarred barrel: staves in two tones, two rusty hoops, sunken head boards and a cork bung."""
    rng = Random("buoyant_cask")
    sides = 14
    profile = [(0.215, 0), (0.262, 0.14), (0.282, 0.335), (0.262, 0.53), (0.215, 0.67), (0.182, 0.67), (0.175, 0.635)]
    body = lathe(rng, profile, sides, "mat_wood:tar", 0.015)
    # Every third stave is a lighter repair: paint the side triangles by their angle.
    for i, t in enumerate(body.t):
        centre = sum((body.v[k] for k in t), Vector()) / 3
        if 0.01 < centre.z < 0.66 and (centre.x ** 2 + centre.y ** 2) > 0.04:
            from math import atan2
            if int((atan2(centre.y, centre.x) + pi) / (2 * pi) * sides) % 3 == 0:
                body.m[i] = "mat_wood_dark"
    for x in (-0.09, 0.0, 0.09):
        body.add(block(Vector((x, 0, 0.64)), (0.082, 0.32 - abs(x) * 0.8, 0.022), "mat_wood_dark", 0.006, rng, 0.004))
    for z, r in ((0.15, 0.272), (0.52, 0.272)):
        body.add(lathe(rng, [(r - 0.02, z - 0.03), (r, z - 0.025), (r, z + 0.025), (r - 0.02, z + 0.03)], sides,
                       "mat_metal:rust", 0.012))
    body.add(lathe(rng, [(0.035, 0.645), (0.03, 0.69), (0.012, 0.70)], 7, "mat_wood_light", at=Vector((0.05, 0.06, 0))))
    return build([("body", body)], empty("ANCHOR_GRIP", 0.275, 0, 0.34), empty("ANCHOR_GRIP_02", -0.275, 0, 0.34),
                 empty("ANCHOR_HIT", 0, 0.284, 0.335, c.frame(Y, Z)))


def iron_hook() -> list[Node]:
    """Rusty J hook lying flat: eye, twisted shank, wide bend and a barbed tip."""
    rng = Random("iron_hook")
    z = 0.020
    shank = [Vector((-0.11, 0.035, z)), Vector((-0.04, 0.042, z)), Vector((0.04, 0.038, z))]
    bend = arc(Vector((0.04, -0.028, z)), 0.066, 90, -125, 12)
    body = rope(shank + bend[1:], 0.019, "mat_metal:rust", 6)
    tip = bend[-1]
    body.add(hull([tip + Vector(p) for p in ((0.012, 0.012, 0), (-0.012, -0.012, 0), (0, 0, 0.018), (0, 0, -0.018),
                                             (-0.055, 0.020, 0))], "mat_metal:rust"))
    body.add(hull([tip + Vector(p) for p in ((-0.012, 0.012, 0.006), (-0.012, 0.012, -0.006), (-0.04, -0.012, 0),
                                             (0.006, 0, 0))], "mat_metal_rust_dark"))
    body.add(rope(arc(Vector((-0.145, 0.035, z)), 0.036, 0, 360, 10), 0.012, "mat_metal_rust_dark", 5))
    for x in (-0.085, -0.055, -0.025):
        body.add(rope(arc(Vector((x, 0.040, z)), 0.021, 0, 360, 8, Y, Z), 0.006, "mat_metal_rust_dark", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.05, 0.04, 0.02))


def cliff_nest() -> list[Node]:
    """Tall bowl of woven twigs with a feather lining and splattered stones along the back rim."""
    rng = Random("cliff_nest")
    body = lathe(rng, [(0.50, 0), (0.60, 0.14), (0.58, 0.29), (0.46, 0.33), (0.38, 0.22), (0.16, 0.13)], 15, "mat_fiber_dark", 0.06)
    # Twigs: short chords laid around the wall, each tilted and sticking out at both ends.
    for i in range(150):
        a, z = rng.uniform(0, 360), rng.uniform(0.02, 0.36)
        r = 0.58 + 0.05 * sin(pi * z / 0.36) - (0.10 if z > 0.31 else 0) + rng.uniform(-0.02, 0.025)
        span = rng.uniform(17, 34)
        p, q = around(a - span, r + rng.uniform(-0.03, 0.06), z + rng.uniform(-0.05, 0.05)), \
            around(a + span, r + rng.uniform(-0.03, 0.06), max(0.012, z + rng.uniform(-0.05, 0.05)))
        body.add(rope([p, around(a, r + 0.015, z), q], rng.uniform(0.010, 0.019), "mat_fiber_dark" if i % 3 == 0 else "mat_fiber", 4))
    def feather(base: Vector, tip: Vector, lift: float, width: float) -> Mesh:
        """Rounded vane along a raised quill that sticks out at the root."""
        points = [base.lerp(tip, t) + Z * lift * sin(pi * t) for t in (0.0, 0.2, 0.45, 0.72, 0.92, 1.0)]
        return merge(leaf(points, [0.010, width * 0.7, width, width * 0.85, width * 0.5, 0.0], "mat_feather"),
                     rope([base.lerp(tip, -0.14), points[2] + Z * 0.008, points[4] + Z * 0.006], 0.006, "mat_fiber", 4, 0.3))

    # Feathers lying inside and two poking over the edge.
    for i in range(17):
        a, r = i * 137.5, 0.33 * ((i + 0.5) / 17) ** 0.5
        base = around(a, r, 0.15 + 0.15 * (r / 0.38) ** 2 + rng.uniform(0, 0.03))
        body.add(feather(base, base + around(a + rng.uniform(50, 130), rng.uniform(0.17, 0.25), 0.02), 0.02, 0.085))
    for a in (215, 325):
        body.add(feather(around(a, 0.44, 0.33), around(a + 8, 0.72, 0.44), 0.04, 0.11))
    # White splattered stones wedged on the back of the rim.
    for a, s in ((245, 0.15), (272, 0.19), (300, 0.13)):
        stone = blob(rng, around(a, 0.54, 0.36), s, s * 0.8, s * 0.62, 18, "mat_stone", 0.18)
        top = max(p.z for p in stone.v)
        stone.m = ["mat_feather" if sum(stone.v[k].z for k in t) / 3 > top - s * 0.28 and rng.random() < 0.75 else m
                   for t, m in zip(stone.t, stone.m)]
        body.add(stone)
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 1.0, 0), empty("ANCHOR_REACH", 0, 0.3, 0.36),
                 *(empty(f"SOCKET_CONTENT_0{i + 1}", *around(a, 0.13, 0.19)) for i, a in enumerate((90, 210, 330))))


def nest_ladder() -> list[Node]:
    """Two knotted vine ropes lying along Y with two rungs; frayed tails at both ends."""
    rng = Random("nest_ladder")
    body = Mesh()
    for s, mat in ((-1, "mat_fiber"), (1, "mat_fiber")):
        path = [Vector((s * 0.17 + 0.045 * sin(i * 1.1 + s) + rng.uniform(-0.012, 0.012), -0.82 + 1.64 * i / 12,
                        0.030)) for i in range(13)]
        body.add(rope(path, 0.024, mat, 6))
        for i in (2, 5, 8, 11):
            body.add(blob(rng, path[i] + Z * 0.008, 0.045, 0.052, 0.038, 12, "mat_fiber_dark", 0.18))
        for end, d in ((path[0], -1), (path[-1], 1)):
            for k in (-1, 0, 1):
                body.add(rope([end, end + Vector((k * 0.035, d * 0.09, -0.018))], 0.011, "mat_fiber_dark", 4, 0.25))
    for y in (-0.30, 0.36):
        body.add(rope([Vector((-0.29, y - 0.012, 0.062)), Vector((0.0, y, 0.070)), Vector((0.30, y + 0.015, 0.062))],
                      0.036, "mat_wood", 7))
        for x in (-0.18, 0.18):
            for dx in (-0.016, 0.016):
                body.add(rope(arc(Vector((x + dx, y, 0.052)), 0.047, 0, 360, 8, Y, Z), 0.010, "mat_fiber_dark", 4))
    return build([("body", body)], empty("SOCKET_ATTACHMENT_01", -0.17, 0.82, 0.03),
                 empty("SOCKET_ATTACHMENT_02", 0.17, 0.82, 0.03), empty("ANCHOR_GRIP", 0, -0.3, 0.07))


def gull_guano() -> list[Node]:
    """Low white splat with runny edges, a few fresh dollops and one stuck feather."""
    rng = Random("gull_guano")
    # Irregular puddle outline: long and short spokes.
    n = 17
    outline = [around(i * 360 / n, rng.uniform(0.10, 0.155) if i % 3 else rng.uniform(0.07, 0.09), 0) for i in range(n)]
    body = hull(outline[::3] + [p * 0.45 + Z * 0.028 for p in outline], "mat_guano")
    for i, p in enumerate(outline):
        body.add(hull([p, outline[i - 1] * 0.5, outline[(i + 1) % n] * 0.5, p * 0.55 + Z * 0.016, Vector((0, 0, 0))],
                      "mat_guano"))
    for x, y, s, mat in ((0.02, 0.01, 0.062, "mat_guano"), (-0.05, -0.03, 0.040, "mat_guano"), (0.03, -0.05, 0.026, "mat_guano_dark"),
                         (0.025, 0.02, 0.030, "mat_guano"), (-0.02, 0.05, 0.018, "mat_guano_dark"), (0.175, 0.02, 0.022, "mat_guano"),
                         (-0.13, 0.11, 0.018, "mat_guano")):
        body.add(blob(rng, Vector((x, y, s * 0.55 + (0.035 if s == 0.030 else 0))), s, s * 0.9, s * 0.62, 12, mat, 0.18, -0.8))
    body.add(leaf([Vector((-0.02, 0.0, 0.055)), Vector((-0.08, 0.03, 0.095)), Vector((-0.14, 0.035, 0.10))],
                  [0.008, 0.038, 0.0], "mat_feather"))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.04))


def bone_whistle() -> list[Node]:
    """White knuckled bone with finger holes and a leather strap looped beside it."""
    rng = Random("bone_whistle")
    body = rope([Vector((x, 0, 0.034)) for x in (-0.11, -0.05, 0.02, 0.11)], 0.024, "mat_bone", 8)
    for x, s in ((-0.118, 1), (0.118, 1)):
        for y in (-0.017, 0.017):
            body.add(blob(rng, Vector((x, y, 0.034)), 0.026, 0.027, 0.030, 14, "mat_bone", 0.08))
    for x in (-0.055, -0.015, 0.025, 0.065):
        body.add(lathe(rng, [(0.012, 0.052), (0.010, 0.0605)], 7, "mat_bone_dark", 0.0, Vector((x, 0, 0))))
    loop = [Vector((-0.09, -0.02, 0.036)), Vector((-0.11, -0.08, 0.008)), Vector((-0.04, -0.125, 0.008)),
            Vector((0.05, -0.115, 0.008)), Vector((0.06, -0.06, 0.008)), Vector((-0.02, -0.045, 0.010)),
            Vector((-0.075, -0.01, 0.060)), Vector((-0.09, 0.022, 0.040)), Vector((-0.09, -0.02, 0.012))]
    body.add(leaf(loop, [0.024] * 9, "mat_leather", 0.010))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.034))


KIT = {
    "ship_lantern": (ship_lantern, "M", "ANCHOR_GRIP ANCHOR_FIRE"),
    "ship_kettle": (ship_kettle, "M", "ANCHOR_GRIP ANCHOR_HIT SOCKET_CONTENT SOCKET_CONTENT_FULL"),
    "salvage_trunk": (salvage_trunk, "L", "SOCKET_LID ANCHOR_OPEN ANCHOR_GRIP ANCHOR_GRIP_02 SOCKET_CONTENT_01 ANCHOR_APPROACH"),
    "buoyant_cask": (buoyant_cask, "M", "ANCHOR_GRIP ANCHOR_GRIP_02 ANCHOR_HIT"),
    "iron_hook": (iron_hook, "S", "ANCHOR_GRIP"),
    "cliff_nest": (cliff_nest, "L", "ANCHOR_APPROACH ANCHOR_REACH SOCKET_CONTENT_01 SOCKET_CONTENT_03"),
    "nest_ladder": (nest_ladder, "L", "ANCHOR_GRIP SOCKET_ATTACHMENT_01 SOCKET_ATTACHMENT_02"),
    "gull_guano": (gull_guano, "S", "ANCHOR_GRIP"),
    "bone_whistle": (bone_whistle, "S", "ANCHOR_GRIP"),
}
