"""Things the sea gave back: suitcase_luggage, umbrella_found (a open and torn, b furled) and bucket.

Example: export one model
    python -c "import kit, finds; kit.c.export('bucket', finds.bucket())"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from kit import (X, Y, Z, Matrix, Mesh, Node, Vector, arc, around, blob, block, build, empty, hull, lathe, merge, panel,
                 rope)


def suitcase_luggage() -> list[Node]:
    """Old leather case lying flat: hollow lined base, hinged lid with stickers, brass corners, latches and handle."""
    rng = Random("suitcase_luggage")
    w, d, rim, top, wall = 0.62, 0.42, 0.13, 0.215, 0.028

    def shell(z0: float, z1: float, at: Vector) -> Mesh:
        """Four walls between two heights, moved by ``at`` (the lid lives in its hinge space)."""
        mid, h = (z0 + z1) / 2, z1 - z0
        sides = [(Vector((s * (w - wall) / 2, 0, mid)), (wall, d, h)) for s in (-1, 1)] + \
                [(Vector((0, s * (d - wall) / 2, mid)), (w - 2 * wall, wall, h)) for s in (-1, 1)]
        return merge(*(block(at + p, size, "mat_leather", 0.009, rng, 0.005) for p, size in sides))

    def corners(z: float, at: Vector) -> Mesh:
        """Four worn brass caps."""
        return merge(*(blob(rng, at + Vector((x * (w / 2 - 0.012), y * (d / 2 - 0.012), z)), 0.033, 0.033, 0.022, 12,
                            "mat_brass_light", 0.1) for x in (-1, 1) for y in (-1, 1)))

    # Base: floor, walls, red-faded lining, a darker lip under the lid, caps, latch plates and the carrying handle.
    body = block(Vector((0, 0, 0.018)), (w - 0.02, d - 0.02, 0.03), "mat_leather", 0.008, rng, 0.004)
    body.add(shell(0.02, rim, Vector()))
    body.add(block(Vector((0, 0, 0.037)), (w - 2.4 * wall, d - 2.4 * wall, 0.012), "mat_cloth", 0.003, rng, 0.004))
    body.add(corners(0.022, Vector()))
    for x in (-0.19, 0.19):
        body.add(block(Vector((x, d / 2 + 0.004, rim - 0.028)), (0.06, 0.018, 0.045), "mat_brass_light", 0.005))
    body.add(rope([Vector((x, d / 2 + y, 0.075)) for x, y in ((-0.11, 0.0), (-0.085, 0.052), (0.085, 0.052), (0.11, 0.0))],
                  0.018, "mat_wood_dark", 6))
    # Lid, modelled around the hinge (back edge): walls, top, two ribs, caps and two travel stickers.
    off = Vector((0, d / 2, -rim))
    lid = shell(rim + 0.004, top - 0.02, off)
    lid.add(block(off + Vector((0, 0, top - 0.018)), (w, d, 0.034), "mat_leather", 0.012, rng, 0.006))
    for x in (-0.19, 0.19):
        lid.add(block(off + Vector((x, 0, top + 0.001)), (0.045, d + 0.012, 0.016), "mat_wood_dark", 0.004, rng, 0.003))
        lid.add(block(off + Vector((x, d / 2 + 0.004, rim + 0.022)), (0.04, 0.016, 0.035), "mat_brass_light", 0.004))
    lid.add(corners(top - 0.012, off))
    for x, y, sx, sy, turn in ((-0.04, 0.05, 0.13, 0.09, 14), (0.07, -0.08, 0.10, 0.10, -23)):
        lid.add(block(off + Vector((x, y, top + 0.001)), (sx, sy, 0.009), "mat_cloth", 0.002, rng, 0.006,
                      Matrix.Rotation(radians(turn), 3, "Z")))
    return build([("body", body)], empty("SOCKET_LID", 0, -d / 2, rim, motion="hinge", axis="x", min_deg=0, max_deg=105),
                 Node("PART_LID", lid, parent="SOCKET_LID"), empty("SOCKET_CONTENT", 0, 0, 0.045),
                 empty("ANCHOR_GRIP", 0, d / 2 + 0.05, 0.075))


def umbrella_found_a() -> list[Node]:
    """Open umbrella resting on rim and hook: eight red and cream gores, one torn, with a bent rib."""
    rng = Random("umbrella_found")
    apex, mid_r, mid_z, rim_r = Vector((0, 0, 0.23)), 0.33, 0.16, 0.56
    body, torn = Mesh(), 5
    for i in range(8):
        a0, a1, mat = i * 45 + 67.5, i * 45 + 112.5, "mat_paint" if i % 2 else "mat_cloth"
        m0, m1 = around(a0, mid_r, mid_z), around(a1, mid_r, mid_z)
        r0, r1 = around(a0, rim_r), around(a1, rim_r)
        scallop = around((a0 + a1) / 2, rim_r * 0.86, 0.045)
        body.add(panel([apex, m0, m1], 0.009, mat))
        if i == torn:
            # What is left of the torn gore: a ragged flap hanging from one rib.
            body.add(panel([m0, m1, m0.lerp(r0, 0.35)], 0.009, mat))
            body.add(panel([m0, r0.lerp(m0, 0.2), r0.lerp(scallop, 0.55) - Z * 0.07], 0.009, mat))
        else:
            body.add(panel([m0, r0, scallop], 0.009, mat))
            body.add(panel([m0, scallop, m1], 0.009, mat))
            body.add(panel([m1, scallop, r1], 0.009, mat))
        # Rib along the seam, with a tip past the cloth; the one next to the tear is bent upwards.
        tip = around(a0, rim_r + 0.035, 0.11 if i == torn else -0.008)
        body.add(rope([apex + Z * 0.006, m0 + Z * 0.008, r0 + Z * 0.008, tip], 0.0075, "mat_metal", 4, 0.7))
    body.add(lathe(rng, [(0.035, 0.225), (0.016, 0.262), (0.009, 0.31)], 6, "mat_metal"))
    body.add(rope([Vector((0, 0, 0.23)), Vector((0, 0, -0.36))], 0.017, "mat_wood", 7))
    hook = [Vector((0, 0, -0.33))] + [Vector((0.06 - 0.06 * cos(t), 0, -0.40 - 0.06 * sin(t))) for t in (pi * k / 6 for k in range(7))]
    body.add(rope(hook, 0.027, "mat_wood", 7))
    # Lean the whole thing forward until the front rim and the hook touch the ground together.
    lean = Matrix.Rotation(radians(-38), 3, "X")
    body = body.moved(lambda p: lean @ p + Vector((0, 0, 0.36)))
    place = lambda p: lean @ p + Vector((0, 0, 0.36))
    return build([("body", body)], empty("ANCHOR_GRIP", *place(Vector((0, 0, -0.33)))),
                 *(empty(f"SOCKET_ATTACHMENT_0{k + 1}", *place(around(k * 90 + 45, rim_r, 0))) for k in range(4)))


def umbrella_found_b() -> list[Node]:
    """The same umbrella furled, lying along X: pleated cloth tied with a strap, metal point and wooden hook."""
    rng = Random("umbrella_found_b")
    lay = Matrix.Rotation(radians(90), 3, "Y")
    # Pleats: sixteen sides with alternating radius, built upright and laid down.
    cone = Mesh()
    for k in range(8):
        a, mat = k * 45, "mat_paint" if k % 2 else "mat_cloth"
        rings = [(0.012, -0.22), (0.060, -0.10), (0.068, 0.05), (0.014, 0.37)]
        for (r0, z0), (r1, z1) in zip(rings, rings[1:]):
            cone.add(hull([around(a, r0, z0), around(a + 45, r0, z0), around(a + 22.5, r0 * 1.3, z0),
                           around(a, r1, z1), around(a + 45, r1, z1), around(a + 22.5, r1 * 1.3, z1)], mat))
    cone.add(rope(arc(Vector((0, 0, 0.02)), 0.082, 0, 360, 12), 0.011, "mat_wood", 5))
    cone.add(rope([Vector((0, 0, -0.34)), Vector((0, 0, -0.20))], 0.017, "mat_wood", 7))
    cone.add(rope([Vector((0, 0, 0.36)), Vector((0, 0, 0.46))], 0.012, "mat_metal", 5, 0.4))
    hook = [Vector((0, 0, -0.33))] + [Vector((0, 0.055 - 0.055 * cos(t), -0.37 - 0.055 * sin(t))) for t in (pi * k / 6 for k in range(7))]
    cone.add(rope(hook, 0.024, "mat_wood", 7))
    body = cone.moved(lambda p: lay @ p + Vector((0, 0, 0.085)))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.30, 0, 0.085))


def bucket() -> list[Node]:
    """Wooden stave bucket with two rusty hoops and an iron bail; water is a separate part."""
    rng = Random("bucket")
    body = lathe(rng, [(0.125, 0.015), (0.125, 0.04)], 12, "mat_wood_dark", 0.01)
    # Twelve staves of uneven height, one of them chipped short.
    for i in range(12):
        a0, a1 = i * 30 + 0.8, i * 30 + 29.2
        h = 0.30 + rng.uniform(-0.012, 0.014) - (0.05 if i == 2 else 0)
        body.add(hull([around(a, r, z) for a in (a0, a1) for r, z in ((0.135, 0), (0.111, 0), (0.172, h), (0.146, h))],
                      "mat_wood_dark" if i % 3 == 2 else "mat_wood"))
    for z, r in ((0.065, 0.146), (0.235, 0.168)):
        body.add(rope(arc(Vector((0, 0, z)), r, 0, 360, 18), 0.012, "mat_metal:rust", 4))
    for s in (-1, 1):
        body.add(blob(rng, Vector((s * 0.172, 0, 0.262)), 0.022, 0.03, 0.03, 10, "mat_metal:rust", 0.1))
    # Bail leaning back over the mouth, with a turned wooden grip.
    bail = [Vector((0.176 * cos(t), -0.09 * sin(t), 0.265 + 0.19 * sin(t))) for t in (pi * k / 12 for k in range(13))]
    body.add(rope(bail, 0.011, "mat_metal:rust", 5))
    body.add(rope([bail[5], bail[6], bail[7]], 0.025, "mat_wood_dark", 7))
    water = lathe(rng, [(0.132, 0.225), (0.14, 0.24)], 12, "mat_water", 0.0)
    return build([("body", body), ("PART_FILL_WATER", water)], empty("ANCHOR_GRIP", *bail[6]),
                 empty("SOCKET_CONTENT", 0, 0, 0.045), empty("SOCKET_CONTENT_FULL", 0, 0, 0.24))


KIT = {"suitcase_luggage": (suitcase_luggage, "M", "SOCKET_LID SOCKET_CONTENT ANCHOR_GRIP"),
       "umbrella_found_a": (umbrella_found_a, "M", "ANCHOR_GRIP SOCKET_ATTACHMENT_01 SOCKET_ATTACHMENT_04"),
       "umbrella_found_b": (umbrella_found_b, "M", "ANCHOR_GRIP"),
       "bucket": (bucket, "M", "ANCHOR_GRIP SOCKET_CONTENT SOCKET_CONTENT_FULL")}
