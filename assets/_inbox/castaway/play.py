"""Play and ornament things that had no model (side task 2.3): bone_flute, husk_ball and conch_horn.

The leather ball and the spinning top of the same task already have models (beach batch and content pack).

Example: export one model
    python -c "import kit, play; kit.c.export('husk_ball', play.husk_ball())"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from kit import Matrix, Mesh, Node, Vector, X, Y, Z, arc, blob, build, dome, empty, hull, loft, outward, panel, rope


def bone_flute() -> list[Node]:
    """Long bone along X with knuckle ends, five finger holes and a leather thong."""
    rng = Random("bone_flute")
    body = rope([Vector((x, 0, 0.032)) for x in (-0.13, -0.05, 0.05, 0.135)], 0.020, "mat_bone", 8, 1.12)
    for x, r in ((-0.143, 0.030), (0.148, 0.034)):
        for y in (-0.014, 0.014):
            body.add(blob(rng, Vector((x, y, 0.032)), r * 0.85, r * 0.7, r, 14, "mat_bone", 0.12, -0.9))
    # Holes: dark plugs a hair above the top, the last one smaller.
    for i in range(5):
        x, r = -0.072 + i * 0.034, 0.0095 - 0.0006 * i
        body.add(hull([Vector((x + r * cos(a), r * sin(a), z)) for a in (pi * k / 4 for k in range(8)) for z in (0.047, 0.056)],
                      "mat_bone_dark"))
    for x in (0.094, 0.107):
        body.add(rope(arc(Vector((x, 0, 0.032)), 0.025, 0, 360, 10, Y, Z), 0.006, "mat_leather", 4))
    body.add(rope([Vector(p) for p in ((0.10, 0.02, 0.022), (0.113, 0.06, 0.006), (0.073, 0.09, 0.006), (0.033, 0.065, 0.006),
                                       (0.053, 0.04, 0.008))], 0.006, "mat_leather", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.02, 0, 0.032))


def husk_ball() -> list[Node]:
    """Ball wound from coconut husk: a shaggy core, crossed bands and loose ends."""
    rng = Random("husk_ball")
    r, centre = 0.115, Vector((0, 0, 0.128))
    body = blob(rng, centre, r, r, r, 60, "mat_fiber:coir", 0.06)
    # Great circles in different planes, alternating two straws.
    for i, (rx, ry) in enumerate(((0, 0), (62, 0), (-58, 24), (90, 45), (90, -40))):
        turn = Matrix.Rotation(radians(ry), 3, "Z") @ Matrix.Rotation(radians(rx), 3, "X")
        ring = [centre + turn @ (Vector((cos(t), sin(t), 0)) * (r + 0.004)) for t in (2 * pi * k / 18 for k in range(19))]
        body.add(rope(ring, 0.011, "mat_husk_light" if i % 2 else "mat_husk", 4))
    # Frayed ends sticking out of the upper part.
    for d in dome(26, -0.1):
        out = (d + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))).normalized()
        body.add(rope([centre + out * r * 0.96, centre + out * (r + rng.uniform(0.02, 0.038))], 0.006, "mat_husk_light", 3, 0.2))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.128))


def conch_horn() -> list[Node]:
    """Shell horn lying along X: knobbed whorls, pink flared lip, the spire cut and bound as a mouthpiece."""
    rng = Random("conch_horn")
    sections = [(-0.17, 0.018), (-0.12, 0.034), (-0.075, 0.052), (-0.02, 0.078), (0.05, 0.092), (0.11, 0.062), (0.17, 0.024)]
    rings = [[Vector((x, r * cos(a) * (1 + rng.uniform(-0.04, 0.04)), 0.09 + r * sin(a))) for a in (2 * pi * k / 10 for k in range(10))]
             for x, r in sections]
    body = outward(loft(rings, ["mat_shell"] * (len(rings) + 1)))
    # Suture: a ridge spiralling towards the mouthpiece, with a row of knobs on the widest whorls.
    radius = lambda x: next(r0 + (r1 - r0) * (x - x0) / (x1 - x0) for (x0, r0), (x1, r1) in zip(sections, sections[1:]) if x0 <= x <= x1)
    spiral = [(-0.16 + 0.20 * k / 40, 4 * pi * k / 40) for k in range(41)]
    body.add(rope([Vector((x, radius(x) * cos(a), 0.09 + radius(x) * sin(a))) for x, a in spiral], 0.008, "mat_shell_pink", 4))
    for k in range(7):
        a = radians(20 + k * 52)
        at = Vector((0.035, 0.09 * cos(a), 0.09 + 0.09 * sin(a)))
        body.add(rope([at, at + Vector((-0.004, 0.038 * cos(a), 0.038 * sin(a)))], 0.018, "mat_shell", 5, 0.12))
    # Flared lip on the front side, pink inside.
    lip = [Vector(p) for p in ((-0.01, 0.075, 0.09), (0.02, 0.145, 0.045), (0.09, 0.15, 0.028), (0.15, 0.095, 0.035), (0.17, 0.02, 0.08))]
    for a, b in zip(lip, lip[1:]):
        body.add(panel([a, b, Vector((0.08, 0.04, 0.05))], 0.010, "mat_shell_pink"))
    body.add(rope(lip, 0.009, "mat_shell", 5))
    for x in (-0.150, -0.135):
        body.add(rope(arc(Vector((x, 0, 0.09)), radius(x) + 0.004, 0, 360, 10, Y, Z), 0.007, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", 0.0, 0, 0.09))


KIT = {"bone_flute": (bone_flute, "S", "ANCHOR_GRIP"), "husk_ball": (husk_ball, "S", "ANCHOR_GRIP"),
       "conch_horn": (conch_horn, "S", "ANCHOR_GRIP")}
