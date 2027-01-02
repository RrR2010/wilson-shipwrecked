"""Camp comfort: hammock, sleeping_mat, stool_crude, bench_simple and display_shelf.

Example: export one model
    python -c "import kit, comfort; kit.c.export('hammock', comfort.hammock())"
"""
from __future__ import annotations

from random import Random

from kit import (Matrix, Mesh, Node, Vector, X, Y, Z, arc, around, blob, block, build, empty, lathe, loft, merge, outward, panel,
                 rope)


def hammock() -> list[Node]:
    """Sailcloth sling with a patch between two driftwood posts, spreader sticks and fanned ropes."""
    rng = Random("hammock")
    half, width, high, low = 0.74, 0.64, 0.80, 0.56
    body, sling, cloth = Mesh(), Mesh(), Mesh()
    for s in (-1, 1):
        # Post leaning away from the load, with a forked top, a root knot at the foot and the rope turns.
        post = [Vector((s * x, y, z)) for x, y, z in ((0.99, 0.0, 0.0), (1.04, 0.015, 0.50), (1.09, -0.01, 1.08))]
        body.add(rope(post, 0.065, "mat_wood", 7, 0.7))
        body.add(rope([post[2] - Z * 0.12, Vector((s * 1.02, 0.02, 1.12))], 0.032, "mat_wood", 5, 0.5))
        for k, (dx, dy) in enumerate(((0.1, 0.06), (-0.04, -0.09))):
            body.add(blob(rng, Vector((s * (0.99 + dx), dy, 0.035)), 0.075 - 0.02 * k, 0.065, 0.05, 14, "mat_wood", 0.2, -0.7))
        for z in (0.90, 0.925):
            body.add(rope(arc(Vector((s * 1.073, -0.003, z)), 0.058, 0, 360, 10), 0.012, "mat_fiber", 4))
        # Spreader stick and five cords fanning from the post knot to it.
        sling.add(rope([Vector((s * half, y, high + 0.005)) for y in (-width / 2 - 0.05, 0.0, width / 2 + 0.05)], 0.022, "mat_wood", 6))
        for k in range(5):
            sling.add(rope([Vector((s * 1.055, 0, 0.91)), Vector((s * half, (k - 2) * width / 4.3, high + 0.012))], 0.0085, "mat_fiber", 4))

    def bed(i: int, j: int) -> Vector:
        """Grid point of the sagging cloth: 10 cells along X, 4 across, long edges curled up."""
        x, y = -half + i * half / 5, (j - 2) * width / 4
        sag = (x / half) ** 2
        return Vector((x, y * (0.86 + 0.14 * sag), low + (high - low) * sag + 0.02 * (abs(j - 2) / 2) ** 3 * (1 - sag)))

    for i in range(10):
        for j in range(4):
            mat = "mat_cloth_patch" if (i, j) in ((6, 1), (6, 2), (7, 1)) else "mat_cloth"
            a, b, d, e = bed(i, j), bed(i + 1, j), bed(i + 1, j + 1), bed(i, j + 1)
            cloth.add(merge(panel([a, b, d], 0.012, mat), panel([a, d, e], 0.012, mat)))
    # Hem cords along both long edges.
    for j in (0, 4):
        cloth.add(rope([bed(i, j) for i in range(11)], 0.014, "mat_fiber", 5))
    # The sling swings on the line through the two knots; the cloth stretches down from the spreader height when loaded.
    axis, ends = Vector((0, 0, 0.91)), Vector((0, 0, high))
    socket = empty("SOCKET_BED", *(ends - axis), motion="sag", max_scale=1.6)
    socket.parent = "SOCKET_SWING"
    return build([("body", body)], empty("SOCKET_SWING", *axis, motion="swing", axis="x", max_deg=8),
                 Node("PART_SLING", sling.moved(lambda p: p - axis), parent="SOCKET_SWING"), socket,
                 Node("PART_BED", cloth.moved(lambda p: p - ends), parent="SOCKET_BED"), empty("ANCHOR_SIT", 0, -0.14, low), empty("ANCHOR_APPROACH", 0, 0.75, 0),
                 empty("SOCKET_ATTACHMENT_01", -1.07, 0, 0.91), empty("SOCKET_ATTACHMENT_02", 1.07, 0, 0.91))


def sleeping_mat() -> list[Node]:
    """Woven palm mat: crosswise strips in two tones, side cords, a fringe and one end rolled into a pillow."""
    rng = Random("sleeping_mat")
    body = Mesh()
    width, step = 0.78, 0.115
    for i in range(14):
        x, half = -0.82 + i * step, width / 2 + rng.uniform(-0.02, 0.02)
        for j in range(5):
            y0, y1 = -half + j * 2 * half / 5, -half + (j + 1) * 2 * half / 5
            z = 0.022 + 0.008 * ((i + j) % 2)
            body.add(block(Vector((x, (y0 + y1) / 2, z)), (step - 0.006, y1 - y0 - 0.004, 0.018),
                           "mat_fiber" if (i + j) % 2 else "mat_fiber_dark", 0.004, rng, 0.004))
    for y in (-width / 2 - 0.005, width / 2 + 0.005):
        body.add(rope([Vector((-0.87, y, 0.02)), Vector((0.0, y * 1.02, 0.022)), Vector((0.75, y, 0.02))], 0.016, "mat_fiber_dark", 5))
    for k in range(13):
        y = -width / 2 + 0.03 + k * (width - 0.06) / 12
        body.add(rope([Vector((-0.87, y, 0.018)), Vector((-0.95, y + rng.uniform(-0.02, 0.02), 0.006))], 0.008, "mat_fiber", 4, 0.3))
    body.add(rope([Vector((0.79, -width / 2 - 0.02, 0.085)), Vector((0.79, width / 2 + 0.02, 0.085))], 0.085, "mat_fiber", 9))
    for y in (-0.22, 0.22):
        body.add(rope(arc(Vector((0.79, y, 0.085)), 0.089, 0, 360, 10, X, Z), 0.013, "mat_leaf_moss", 4))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.8, 0))


def stool_crude() -> list[Node]:
    """Thick log slice with end grain on three splayed, lashed legs."""
    rng = Random("stool_crude")
    body = lathe(rng, [(0.235, 0.375), (0.255, 0.39), (0.250, 0.445), (0.236, 0.45)], 11,
                 ["mat_wood_dark", "mat_wood_dark", "mat_wood_dark", "mat_wood_dark", "mat_wood_light"], 0.035)
    for r in (0.07, 0.14):
        body.add(rope(arc(Vector((0.01, -0.01, 0.4505)), r, 0, 360, 14), 0.006, "mat_wood", 4))
    legs = []
    for a in (90, 210, 330):
        top, foot = around(a, 0.14, 0.40), around(a, 0.24, 0.0)
        body.add(rope([foot, (foot + top) / 2 + around(a + 90, 0.012), top], 0.040, "mat_wood", 7, 0.85))
        legs.append(foot.lerp(top, 0.45))
    body.add(rope(legs + legs[:1], 0.012, "mat_fiber", 5))
    return build([("body", body)], empty("ANCHOR_SIT", 0, 0, 0.45), empty("ANCHOR_APPROACH", 0, 0.62, 0))


def bench_simple() -> list[Node]:
    """Split log with its flat face up on two crossed pairs of stubby legs."""
    rng = Random("bench_simple")
    body = Mesh()
    xs = (-0.68, -0.30, 0.20, 0.68)
    rings = []
    for x in xs:
        k = 1 + rng.uniform(-0.05, 0.05)
        section = [(0.215, 0.45), (-0.215, 0.45), (-0.225, 0.405), (-0.14, 0.33), (0.0, 0.305), (0.14, 0.33), (0.225, 0.405)]
        rings.append([Vector((x, y * k, z if z > 0.44 else z - (k - 1) * 0.2)) for y, z in section])
    body = outward(loft(rings, ["mat_wood"] * (len(rings) + 1)))
    body.m = ["mat_wood_light" if all(body.v[i].z > 0.445 for i in t) or len({round(body.v[i].x, 3) for i in t}) == 1
              else "mat_wood_dark" for t in body.t]
    # Splits in the sawn face, flush enough to keep the seat flat.
    for x0, y0, x1, y1 in ((-0.68, 0.05, -0.36, 0.035), (0.68, -0.08, 0.42, -0.07), (-0.05, -0.15, 0.22, -0.135)):
        body.add(panel([Vector((x0, y0 - 0.008, 0.4515)), Vector((x1, y1, 0.4515)), Vector((x0, y0 + 0.008, 0.4515))], 0.006, "mat_wood_dark"))
    for x in (-0.48, 0.48):
        for s in (-1, 1):
            body.add(rope([Vector((x + s * 0.02, s * 0.22, 0.0)), Vector((x, -s * 0.10, 0.36))], 0.045, "mat_wood", 7, 0.85))
        body.add(rope(arc(Vector((x, 0.0, 0.215)), 0.07, 0, 360, 10, X, Y), 0.013, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_SIT", 0, 0, 0.45), empty("ANCHOR_APPROACH", 0, 0.65, 0))


def display_shelf() -> list[Node]:
    """Two driftwood uprights with three uneven planks lashed on, ready to show off finds."""
    rng = Random("display_shelf")
    body = Mesh()
    for s in (-1, 1):
        body.add(rope([Vector((s * 0.43, 0, 0.0)), Vector((s * 0.445, 0.008, 0.45)), Vector((s * 0.42, -0.01, 1.02))],
                      0.045, "mat_wood", 7, 0.75))
        body.add(rope([Vector((s * 0.43, -0.22, 0.0)), Vector((s * 0.43, 0.0, 0.34))], 0.028, "mat_wood_dark", 6, 0.8))
    levels = (0.22, 0.54, 0.86)
    for k, z in enumerate(levels):
        body.add(block(Vector((0.02 * (k - 1), 0.07, z)), (1.02 - 0.05 * k, 0.20, 0.038), "mat_wood_light" if k == 1 else "mat_wood",
                       0.012, rng, 0.012))
        for s in (-1, 1):
            body.add(rope(arc(Vector((s * 0.437, 0.0, z - 0.035)), 0.047, 0, 360, 10), 0.012, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.7, 0),
                 *(empty(f"SOCKET_CONTENT_0{i + 1}", 0, 0.08, z + 0.025) for i, z in enumerate(levels)))


KIT = {"hammock": (hammock, "L", "ANCHOR_SIT ANCHOR_APPROACH SOCKET_ATTACHMENT_01"),
       "sleeping_mat": (sleeping_mat, "L", "ANCHOR_APPROACH"), "stool_crude": (stool_crude, "M", "ANCHOR_SIT ANCHOR_APPROACH"),
       "bench_simple": (bench_simple, "L", "ANCHOR_SIT ANCHOR_APPROACH"),
       "display_shelf": (display_shelf, "M", "ANCHOR_APPROACH SOCKET_CONTENT_01")}
