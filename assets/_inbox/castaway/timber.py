"""Construction pieces that had no model (side task 2.4): log_long, post_wood, beam_wood and brace_wood.

Ropes and the thatch cover of the same task already have models (``rope``, ``thatch_panel_a/b``).
All four lie along X with two grips and two attachment sockets near the ends.

Example: export one model
    python -c "import kit, timber; kit.c.export('beam_wood', timber.beam_wood())"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from kit import Mesh, Node, Vector, X, Y, Z, arc, blob, block, build, empty, hull, loft, outward, panel, rope


def ends(half: float, z: float) -> list[Node]:
    """Grips at half way to each end and attachment sockets close to them."""
    return [empty("ANCHOR_GRIP", half * 0.5, 0, z), empty("ANCHOR_GRIP_02", -half * 0.5, 0, z),
            empty("SOCKET_ATTACHMENT_01", -half * 0.85, 0, z), empty("SOCKET_ATTACHMENT_02", half * 0.85, 0, z)]


def trunk(rng: Random, sections: list[tuple[float, float, float]], sides: int, bark: str, cut: str, z: float) -> Mesh:
    """Irregular round timber along X from (x, radius, y offset) sections; the two sawn ends take ``cut``."""
    lump = [1 + rng.uniform(-0.09, 0.09) for _ in range(sides)]
    rings = [[Vector((x, y + r * lump[k] * cos(a), z + r * lump[k] * sin(a)))
              for k, a in enumerate(2 * pi * i / sides for i in range(sides))] for x, r, y in sections]
    return outward(loft(rings, [cut] + [bark] * (len(rings) - 1) + [cut]))


def log_long() -> list[Node]:
    """Whole fallen trunk: bark ridges, growth rings on the sawn ends and two broken branch stubs."""
    rng = Random("log_long")
    body = trunk(rng, [(-1.1, 0.17, 0.0), (-0.55, 0.155, 0.025), (0.1, 0.16, -0.012), (0.65, 0.14, 0.01), (1.1, 0.135, 0.03)],
                 10, "mat_wood_dark", "mat_wood_light", 0.165)
    for x, y, r in ((-1.1, 0.0, 0.17), (1.1, 0.03, 0.135)):
        for k in (0.35, 0.68):
            body.add(rope(arc(Vector((x + (0.002 if x > 0 else -0.002), y, 0.165)), r * k, 0, 360, 10, Y, Z), 0.006, "mat_wood", 4))
    for _ in range(14):
        a, x = rng.uniform(radians(10), radians(170)), rng.uniform(-0.95, 0.7)
        at = Vector((x, 0.152 * cos(a), 0.165 + 0.152 * sin(a)))
        body.add(rope([at, at + Vector((rng.uniform(0.16, 0.3), 0, 0))], 0.014, "mat_wood", 4, 0.5))
    for x, a, long in ((-0.45, 55, 0.18), (0.55, 120, 0.13)):
        out = Vector((0.45, cos(radians(a)), sin(radians(a)))).normalized()
        foot = Vector((x, 0.12 * cos(radians(a)), 0.165 + 0.12 * sin(radians(a))))
        body.add(rope([foot, foot + out * (long + 0.04)], 0.045, "mat_wood_dark", 7, 0.7))
        body.add(rope([foot + out * (long + 0.038), foot + out * (long + 0.05)], 0.030, "mat_wood_light", 7))
    return build([("body", body)], *ends(1.1, 0.165))


def post_wood() -> list[Node]:
    """Peeled post with a point to drive into the ground and a forked head to carry a beam."""
    rng = Random("post_wood")
    body = trunk(rng, [(-0.62, 0.078, 0.0), (0.0, 0.072, 0.018), (0.55, 0.068, 0.0)], 8, "mat_wood", "mat_wood_light", 0.08)
    body.add(rope([Vector((-0.62, 0.0, 0.08)), Vector((-0.82, 0.0, 0.08))], 0.076, "mat_wood_light", 8, 0.12))
    for s in (-1, 1):
        body.add(rope([Vector((0.52, s * 0.025, 0.08)), Vector((0.66, s * 0.085, 0.08)), Vector((0.80, s * 0.09, 0.08))],
                      0.042, "mat_wood", 7, 0.7))
    # Charred foot, as hardened in the fire, and the lashing under the fork.
    body.add(rope([Vector((-0.74, 0.0, 0.08)), Vector((-0.822, 0.0, 0.08))], 0.034, "mat_wood_dark", 8, 0.2))
    for x in (0.44, 0.475):
        body.add(rope(arc(Vector((x, 0.002, 0.08)), 0.075, 0, 360, 10, Y, Z), 0.012, "mat_wood_dark", 4))
    return build([("body", body)], *ends(0.7, 0.08))


def beam_wood() -> list[Node]:
    """Squared timber with axe facets, two joint notches and bark left on one edge."""
    rng = Random("beam_wood")
    z, half = 0.075, 0.075
    body = Mesh()
    # Full sections between the notches; inside a notch the beam is only two thirds high.
    for x0, x1, top in ((-1.05, -0.78, z + half), (-0.78, -0.62, z + 0.02), (-0.62, -0.05, z + half), (-0.05, 0.62, z + half),
                        (0.62, 0.78, z + 0.02), (0.78, 1.05, z + half)):
        body.add(block(Vector(((x0 + x1) / 2, 0, top / 2)), (x1 - x0 + 0.004, 2 * half, top), "mat_wood", 0.016, rng, 0.006))
    for x in (-1.052, 1.052):
        body.add(block(Vector((x, 0, z)), (0.006, 0.11, 0.11), "mat_wood_light", 0.0015))
    for x0, x1 in ((-0.55, -0.22), (-0.12, 0.3), (0.36, 0.55), (0.82, 0.98), (-0.98, -0.84)):
        y = rng.uniform(-0.035, 0.035)
        body.add(panel([Vector((x0, y, 0.1515)), Vector(((x0 + x1) / 2, y - 0.026, 0.1515)), Vector((x1, y + 0.004, 0.1515))],
                       0.006, "mat_wood_light"))
    body.add(rope([Vector((-0.6, 0.074, 0.145)), Vector((0.0, 0.08, 0.148)), Vector((0.55, 0.073, 0.146))], 0.014, "mat_wood_dark", 5))
    return build([("body", body)], *ends(1.05, z))


def brace_wood() -> list[Node]:
    """Short diagonal piece: ends cut at a slant, a peg through each."""
    rng = Random("brace_wood")
    side = [(-0.50, 0.0), (0.37, 0.0), (0.50, 0.11), (-0.37, 0.11)]
    body = hull([Vector((x + rng.uniform(-0.006, 0.006), y, z)) for y in (-0.05, 0.05) for x, z in side], "mat_wood")
    for x0, x1 in ((-0.50, -0.37), (0.37, 0.50)):
        # Lighter wood on the two slanted cuts.
        a, b = (Vector((x0, 0, 0.0)), Vector((x1, 0, 0.11)))
        push = Vector((-0.0035 if x0 < 0 else 0.0035, 0, -0.001 if x0 < 0 else 0.001))
        body.add(panel([a + Y * -0.038 + push, a + Y * 0.038 + push, b + Y * 0.038 + push, b + Y * -0.038 + push], 0.006,
                       "mat_wood_light", Vector((1, 0, -1)).normalized() * (1 if x0 < 0 else -1)))
    for x in (-0.31, 0.31):
        body.add(rope([Vector((x, 0, 0.09)), Vector((x, 0, 0.165))], 0.019, "mat_wood_dark", 6, 0.85))
        body.add(rope([Vector((x, 0, 0.165)), Vector((x, 0, 0.175))], 0.022, "mat_wood_light", 6))
    for x in (-0.12, 0.09):
        body.add(rope([Vector((x, -0.02, 0.111)), Vector((x + 0.14, 0.02, 0.111))], 0.008, "mat_wood_dark", 4, 0.4))
    return build([("body", body)], *ends(0.45, 0.055))


KIT = {"log_long": (log_long, "L", "ANCHOR_GRIP ANCHOR_GRIP_02 SOCKET_ATTACHMENT_01"),
       "post_wood": (post_wood, "L", "ANCHOR_GRIP SOCKET_ATTACHMENT_02"),
       "beam_wood": (beam_wood, "L", "ANCHOR_GRIP SOCKET_ATTACHMENT_02"),
       "brace_wood": (brace_wood, "M", "ANCHOR_GRIP SOCKET_ATTACHMENT_02")}
