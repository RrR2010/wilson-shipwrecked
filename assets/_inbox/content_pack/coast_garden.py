"""Coast and Garden kits: sand_castle, drift_net, limpets, black_soil, seed_heap, wrack_heap, seed_bag.

Every function returns the node list of one asset; ``KIT`` maps id -> (builder, size tier, required empties).

Example: export one model
    python -c "import common, coast_garden as k; common.c.export('limpets', k.limpets())"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from common import (X, Y, Z, Mesh, Matrix, Node, Vector, arc, blob, block, build, c, dome, empty, hull, jitter,
                    lathe, leaf, outward, rope)


def on_ring(angle: float, r: float, z: float) -> Vector:
    """Point at ``angle`` degrees from the front (+Y) towards +X."""
    return Vector((r * sin(radians(angle)), r * cos(radians(angle)), z))


def face_out(angle: float, tilt: float = 0.0) -> Matrix:
    """Rotation turning a part modelled facing +Y towards ``angle``, optionally crooked by ``tilt`` degrees."""
    return Matrix.Rotation(-radians(angle), 3, "Z") @ Matrix.Rotation(radians(tilt), 3, "Y")


def sand_castle() -> list[Node]:
    """Squat sand tower on a shoved up mound, three windows (one crooked), shells and a leaf flag."""
    rng = Random("sand_castle")
    # Base mound, tower with a flared foot, and a lower side turret leaning against it.
    body = lathe(rng, [(0.42, 0), (0.37, 0.05), (0.29, 0.085)], 13, "mat_sand", 0.09)
    body.add(lathe(rng, [(0.235, 0.07), (0.205, 0.14), (0.185, 0.36), (0.19, 0.45), (0.215, 0.47), (0.21, 0.50)],
                   10, "mat_sand", 0.035))
    body.add(lathe(rng, [(0.125, 0.06), (0.105, 0.24), (0.12, 0.27), (0.115, 0.29)], 8, "mat_sand", 0.04,
                   Vector((-0.245, -0.05, 0))))
    # Turret roof and hand pinched merlons on the tower (one already fell off).
    body.add(lathe(rng, [(0.135, 0.285), (0.07, 0.35), (0.012, 0.43)], 8, "mat_sand", 0.06, Vector((-0.245, -0.05, 0))))
    for i in range(7):
        if i != 2:
            a = i * 360 / 7 + 12
            body.add(block(on_ring(a, 0.172, 0.525), (0.085, 0.052, 0.068), "mat_sand", 0.012, rng, 0.008, face_out(a)))
    # Three windows: dark slot plus a sill; the middle one is pressed in crooked. An arched door below.
    for a, z, tilt in ((-32, 0.34, 0), (34, 0.365, 19), (105, 0.32, -4)):
        turn = face_out(a, tilt)
        body.add(block(on_ring(a, 0.186, z), (0.058, 0.022, 0.078), "mat_sand_dark", 0.008, turn=turn))
        body.add(block(on_ring(a, 0.19, z) + turn @ Vector((0, 0, -0.050)), (0.085, 0.038, 0.018), "mat_sand", 0.005, turn=turn))
    body.add(block(on_ring(8, 0.212, 0.135), (0.085, 0.04, 0.12), "mat_sand_dark", 0.026, turn=face_out(8)))
    # Dug moat crumbs and shells pressed into the base.
    for i in range(14):
        a = i * 26 + rng.uniform(-8, 8)
        body.add(blob(rng, on_ring(a, rng.uniform(0.39, 0.45), 0.012), 0.034, 0.03, 0.022, 10, "mat_sand", 0.3))
    for a, r, z, s in ((-55, 0.33, 0.07, 0.045), (60, 0.335, 0.068, 0.038), (16, 0.19, 0.455, 0.028), (150, 0.34, 0.065, 0.04)):
        body.add(blob(rng, on_ring(a, r, z), s, s * 0.8, s * 0.45, 11, "mat_shell", 0.2))
    # Flag: a twig with a folded leaf.
    body.add(rope([Vector((0.02, 0, 0.47)), Vector((0.035, 0.005, 0.70))], 0.008, "mat_sand_dark", 4, 0.7))
    body.add(leaf([Vector((0.035, 0.005, 0.68)), Vector((0.11, 0.02, 0.665)), Vector((0.19, 0.0, 0.672))],
                  [0.07, 0.055, 0.0], "mat_leaf", 0.006, Vector((0, 1, 0.2))))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.72, 0), empty("ANCHOR_HIT", 0, 0.19, 0.40,
                 c.frame(Y, Z)))


def drift_net() -> list[Node]:
    """Slack fiber net with a rope border, cork floats, a torn mesh and two things caught in it."""
    rng = Random("drift_net")
    nx, ny = 7, 5
    # Knot grid with slack: jitter in the plane, gentle waves in height.
    grid = [[Vector((-0.48 + 0.96 * i / (nx - 1) + rng.uniform(-0.035, 0.035), -0.33 + 0.66 * j / (ny - 1) +
                     rng.uniform(-0.035, 0.035), 0.022 + 0.035 * max(0, sin(i * 1.4 + j * 0.9)))) for j in range(ny)]
            for i in range(nx)]
    body = Mesh()
    # Cords between neighbours, sagging to one side; a few are missing: the tear.
    torn = {((2, 1), (3, 1)), ((3, 1), (3, 2)), ((4, 3), (4, 4))}
    for i in range(nx):
        for j in range(ny):
            for di, dj in ((1, 0), (0, 1)):
                a, b = i + di, j + dj
                if a < nx and b < ny and ((i, j), (a, b)) not in torn:
                    mid = (grid[i][j] + grid[a][b]) / 2 + Vector((dj, di, 0)) * rng.uniform(-0.035, 0.035)
                    mid.z = max(0.012, mid.z - 0.012)
                    body.add(rope([grid[i][j], mid, grid[a][b]], 0.011, "mat_net", 4))
            body.add(blob(rng, grid[i][j], 0.022, 0.022, 0.018, 9, "mat_net", 0.2))
    # Thick rope border with frayed tails at two corners.
    edge = ([grid[i][0] for i in range(nx)] + [grid[-1][j] for j in range(1, ny)] +
            [grid[i][-1] for i in range(nx - 2, -1, -1)] + [grid[0][j] for j in range(ny - 2, -1, -1)])
    body.add(rope(edge, 0.022, "mat_fiber", 5))
    for corner, d in ((grid[0][0], Vector((-1, -0.6, 0))), (grid[-1][-1], Vector((1, 0.5, 0)))):
        for k in (-1, 0, 1):
            tip = corner + d * 0.09 + Vector((0.02 * k, -0.03 * k, 0))
            body.add(rope([corner, Vector((tip.x, tip.y, 0.01))], 0.009, "mat_fiber", 4, 0.3))
    # Cork floats on the front edge, a shell and a clump of weed caught in the mesh.
    for i in (1, 3, 5):
        p = grid[i][-1] + Vector((0, 0.015, 0.018))
        body.add(rope([p - X * 0.05, p, p + X * 0.05], 0.036, "mat_husk_light", 6))
    body.add(blob(rng, grid[4][2] + Vector((0.05, 0.04, 0.03)), 0.075, 0.062, 0.032, 14, "mat_shell", 0.18))
    for k in range(4):
        p = grid[1][3] + Vector((0.02 * k, -0.02 * k, 0.02))
        body.add(leaf([p, p + Vector((0.07 - 0.04 * k, -0.06, 0.015)), p + Vector((0.11 - 0.07 * k, -0.14, -0.012))],
                      [0.04, 0.05, 0.0], "mat_husk_light" if k == 3 else "mat_net"))
    corners = (grid[0][0], grid[-1][0], grid[-1][-1], grid[0][-1])
    return build([("body", body)], *(empty(f"SOCKET_ATTACHMENT_0{i + 1}", *p) for i, p in enumerate(corners)),
                 empty("ANCHOR_GRIP", 0, -0.33, 0.04))


def limpets() -> list[Node]:
    """Cluster of five ribbed cones on a chip of rock; each limpet is a unit that disappears when eaten."""
    rng = Random("limpets")
    parts = [("body", blob(rng, Vector((0, 0, 0.018)), 0.15, 0.125, 0.030, 24, "mat_stone_dark", 0.16, -0.5))]
    spots = ((-0.062, 0.012, 0.062), (0.052, 0.038, 0.055), (0.030, -0.052, 0.046), (-0.030, -0.062, 0.036), (0.098, -0.018, 0.032))
    for n, (x, y, r) in enumerate(spots, 1):
        sides, apex = 14, Vector((x + r * 0.12, y - r * 0.10, 0.034 + r * 0.95))
        # Fluted rim: every other point sticks out; the two shell tones alternate rib by rib.
        rim = [Vector((x, y, 0.036)) + on_ring(k * 360 / sides, r * (1.0 if k % 2 else 0.83), 0) for k in range(sides)]
        cone = Mesh()
        mid = [p.lerp(apex, 0.55) + Z * r * 0.12 for p in rim]
        ids = rim + mid + [apex, Vector((x, y, 0.028))]
        cone.v = ids
        for k in range(sides):
            a, b = k, (k + 1) % sides
            cone.t += [[a, b, sides + a], [sides + a, b, sides + b], [sides + a, sides + b, 2 * sides], [b, a, 2 * sides + 1]]
            cone.m += ["mat_shell" if k % 4 in (1, 2) else "mat_shell_grey"] * 3 + ["mat_flesh"]
        cone = outward(cone)
        # Orange foot peeping out around the biggest ones.
        cone.add(lathe(rng, [(r * 0.90, 0.022), (r * 0.98, 0.034), (r * 0.6, 0.040)], 9, "mat_flesh", 0.08, Vector((x, y, 0))))
        parts.append((f"PART_UNIT_0{n}", cone))
    return build(parts, empty("ANCHOR_GRIP", 0, 0, 0.05))


def black_soil() -> list[Node]:
    """Wide dark mound with a churned top: clods, a brave sprout and a worm saying hello."""
    rng = Random("black_soil")
    body = lathe(rng, [(0.74, 0), (0.64, 0.085), (0.47, 0.17), (0.28, 0.215), (0.09, 0.20)], 15, "mat_soil", 0.11, squash=0.86)
    # Clods: many on top (dark), a few rolled off the foot.
    for i in range(46):
        a, r = i * 137.5, 0.72 * ((i + 1) / 46) ** 0.5
        p = on_ring(a, r, 0)
        p.y *= 0.86
        p.z = max(0.015, 0.232 * (1 - (r / 0.74) ** 1.7))
        s = rng.uniform(0.035, 0.085)
        body.add(blob(rng, p, s, s * 0.85, s * 0.62, 10, "mat_soil_dark" if i % 5 < 3 else "mat_soil", 0.3))
    # Sprout with two leaves, and a worm arching out of the soil.
    stem = [Vector((0.06, 0.04, 0.20)), Vector((0.062, 0.045, 0.30)), Vector((0.075, 0.05, 0.37))]
    body.add(rope(stem, 0.011, "mat_leaf", 5, 0.7))
    for s in (-1, 1):
        body.add(leaf([stem[-1], stem[-1] + Vector((0.06 * s, 0.015, 0.035)), stem[-1] + Vector((0.14 * s, 0.02, 0.028))],
                      [0.012, 0.07, 0.0], "mat_leaf"))
    worm = [Vector((-0.34 + 0.20 * k / 8, 0.25 + 0.03 * sin(k), 0.14 + 0.085 * sin(pi * k / 8))) for k in range(9)]
    body.add(rope(worm, 0.020, "mat_flesh_core", 6, 0.8))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.95, 0), empty("ANCHOR_WORK", 0, 0.1, 0.23))


def seed_heap() -> list[Node]:
    """Speckled sand coloured handful; the two top layers are units that go as it is eaten."""
    rng = Random("seed_heap")
    layers: list[Mesh] = [lathe(rng, [(0.092, 0), (0.075, 0.016), (0.02, 0.028)], 11, "mat_husk_light", 0.12),
                          Mesh(), Mesh()]
    # Seeds: pointed little grains scattered in three height bands, one in four darker.
    for layer, (count, radius, z) in enumerate(((34, 0.092, 0.014), (20, 0.060, 0.036), (9, 0.032, 0.056))):
        for i in range(count):
            a, r = i * 137.5 + layer * 31, radius * ((i + 0.6) / count) ** 0.5
            p = on_ring(a, r, z + rng.uniform(-0.006, 0.006))
            turn = Matrix.Rotation(rng.uniform(0, pi), 3, "Z") @ Matrix.Rotation(rng.uniform(-0.4, 0.4), 3, "Y")
            grain = hull([p + turn @ Vector((d.x * 0.019, d.y * 0.011, d.z * 0.009)) for d in dome(10, -1.0)],
                         "mat_husk" if (i + layer) % 4 == 0 else "mat_husk_light")
            layers[layer].add(grain)
    # A few strays around the foot.
    for a, r in ((20, 0.115), (140, 0.12), (255, 0.108), (300, 0.128)):
        layers[0].add(blob(rng, on_ring(a, r, 0.008), 0.015, 0.009, 0.008, 9, "mat_husk", 0.1))
    return build([("body", layers[0]), ("PART_UNIT_01", layers[1]), ("PART_UNIT_02", layers[2])],
                 empty("ANCHOR_GRIP", 0, 0, 0.04))


def wrack_heap() -> list[Node]:
    """Slimy pile of kelp: wavy ribbons over a dark core, air bladders and a shell that came along."""
    rng = Random("wrack_heap")
    body = lathe(rng, [(0.52, 0), (0.42, 0.11), (0.24, 0.23), (0.07, 0.27)], 12, "mat_leaf:wrack", 0.12, squash=0.85)
    # Ribbons start near the top and crawl down and out, twisting sideways on the way.
    for i in range(34):
        a = radians(i * 137.5)
        start, reach = rng.uniform(0.02, 0.28), rng.uniform(0.50, 0.78)
        path = []
        for k in range(6):
            t = k / 5
            r = start + (reach - start) * t
            side = sin(t * pi * 2.3 + i) * 0.085
            path.append(Vector((cos(a) * r - sin(a) * side, (sin(a) * r + cos(a) * side) * 0.85,
                                max(0.014, 0.33 * (1 - (r / 0.72) ** 1.6) + rng.uniform(-0.012, 0.028)))))
        body.add(leaf(path, [0.05, 0.12, 0.10, 0.14, 0.11, 0.035], "mat_leaf_wet" if i % 3 == 0 else "mat_leaf:wrack", 0.016))
    for i in range(26):
        a, r = radians(i * 97), rng.uniform(0.1, 0.55)
        p = Vector((cos(a) * r, sin(a) * r * 0.85, 0.33 * (1 - (r / 0.72) ** 1.6) + 0.015))
        body.add(blob(rng, p, 0.028, 0.028, 0.03, 9, "mat_husk_light", 0.1))
    body.add(blob(rng, Vector((0.22, 0.24, 0.25)), 0.08, 0.065, 0.035, 14, "mat_shell", 0.2))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.92, 0), empty("ANCHOR_WORK", 0, 0, 0.3))


def seed_bag() -> list[Node]:
    """Faded red cloth sack, tied at the neck, with a blue patch and a few seeds already out."""
    rng = Random("seed_bag")
    body = lathe(rng, [(0.075, 0), (0.108, 0.025), (0.112, 0.085), (0.088, 0.145), (0.040, 0.185), (0.034, 0.200),
                       (0.070, 0.245), (0.052, 0.250), (0.020, 0.205)], 11, "mat_cloth:red", 0.07, squash=0.86)
    # Slumped to one side, as a soft bag does.
    body = body.moved(lambda p: p + X * 0.55 * max(0, p.z - 0.12) * max(0, p.z - 0.12) * 8)
    lean = lambda z: 0.55 * max(0, z - 0.12) ** 2 * 8
    for z, r in ((0.188, 0.042), (0.201, 0.040)):
        body.add(rope(arc(Vector((lean(z), 0, z)), r, 0, 360, 10), 0.010, "mat_fiber", 4))
    for s, l in ((-1, 0.09), (1, 0.06)):
        body.add(rope([Vector((lean(0.19), 0.036, 0.195)), Vector((s * 0.045, 0.085, 0.17)), Vector((s * 0.06, 0.104, 0.19 - l))],
                      0.008, "mat_fiber", 4, 0.6))
    body.add(block(Vector((-0.045, 0.089, 0.085)), (0.062, 0.016, 0.055), "mat_cloth_patch", 0.004, rng, 0.006,
                   Matrix.Rotation(radians(24), 3, "Z")))
    for x, y in ((0.13, 0.05), (0.15, 0.015), (0.125, 0.085), (0.165, 0.07), (0.11, 0.11)):
        body.add(blob(rng, Vector((x, y, 0.007)), 0.014, 0.009, 0.007, 9, "mat_husk_light", 0.1))
    return build([("body", body)], empty("ANCHOR_GRIP", 0.02, 0, 0.19), empty("ANCHOR_OPEN", 0.03, 0, 0.245),
                 empty("SOCKET_CONTENT", 0, 0, 0.03))


KIT = {
    "sand_castle": (sand_castle, "M", "ANCHOR_APPROACH ANCHOR_HIT"),
    "drift_net": (drift_net, "M", "ANCHOR_GRIP SOCKET_ATTACHMENT_01 SOCKET_ATTACHMENT_04"),
    "limpets": (limpets, "S", "ANCHOR_GRIP"),
    "black_soil": (black_soil, "L", "ANCHOR_APPROACH ANCHOR_WORK"),
    "seed_heap": (seed_heap, "S", "ANCHOR_GRIP"),
    "wrack_heap": (wrack_heap, "L", "ANCHOR_APPROACH"),
    "seed_bag": (seed_bag, "S", "ANCHOR_GRIP SOCKET_CONTENT ANCHOR_OPEN"),
}
