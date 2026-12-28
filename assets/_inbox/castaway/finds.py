"""Things the sea gave back: suitcase_luggage, umbrella_found (a open and torn, b furled), bucket,
sealed_metal_container, sign_panel, metal_scrap, garment_cloth_basic and bowling_ball_rare.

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
    """Open umbrella resting on rim and hook: eight gores (one torn, one rib bent), each on its own fold joint.

    Joints: ``SOCKET_STAND`` lays the whole thing flat when closed, ``SOCKET_RIB_nn`` folds one gore to the shaft.
    """
    rng = Random("umbrella_found")
    apex, mid_r, mid_z, rim_r, top = Vector((0, 0, 0.0)), 0.33, -0.07, 0.56, 0.23
    lean = Matrix.Rotation(radians(-38), 3, "X")
    place = lambda p: lean @ p + Vector((0, 0, 0.36))
    pivot = place(Vector((0, 0, -0.40)))

    def gore(i: int) -> Mesh:
        """One eighth of the canopy and its rib, around the apex and centred on +Y."""
        mat, torn = "mat_paint" if i % 2 else "mat_cloth", i == 5
        m0, m1 = around(67.5, mid_r, mid_z), around(112.5, mid_r, mid_z)
        r0, r1 = around(67.5, rim_r, -0.23), around(112.5, rim_r, -0.23)
        scallop = around(90, rim_r * 0.86, -0.185)
        cloth = panel([apex, m0, m1], 0.009, mat)
        # A torn gore keeps a ragged flap hanging from one rib.
        for tri in ((m0, m1, m0.lerp(r0, 0.35)), (m0, r0.lerp(m0, 0.2), r0.lerp(scallop, 0.55) - Z * 0.07)) if torn else \
                ((m0, r0, scallop), (m0, scallop, m1), (m1, scallop, r1)):
            cloth.add(panel(list(tri), 0.009, mat))
        tip = around(67.5, rim_r + 0.035, -0.12 if torn else -0.238)
        cloth.add(rope([apex + Z * 0.006, m0 + Z * 0.008, r0 + Z * 0.008, tip], 0.0075, "mat_metal", 4, 0.7))
        return cloth

    # Shaft, ferrule and hook stay rigid.
    shaft = lathe(rng, [(0.035, 0.225), (0.016, 0.262), (0.009, 0.31)], 6, "mat_metal")
    shaft.add(rope([Vector((0, 0, top)), Vector((0, 0, -0.36))], 0.017, "mat_wood", 7))
    hook = [Vector((0, 0, -0.33))] + [Vector((0.06 - 0.06 * cos(t), 0, -0.40 - 0.06 * sin(t))) for t in (pi * k / 6 for k in range(7))]
    shaft.add(rope(hook, 0.027, "mat_wood", 7))
    nodes = [empty("SOCKET_STAND", *pivot, motion="fold", axis="x", from_deg=-52, from_lift=0.06, rain_opens=True),
             Node("PART_SHAFT", shaft.moved(lambda p: place(p) - pivot), parent="SOCKET_STAND")]
    for i in range(8):
        socket = empty(f"SOCKET_RIB_0{i + 1}", *(place(Vector((0, 0, top))) - pivot), lean @ Matrix.Rotation(radians(i * 45), 3, "Z"),
                       motion="fold", axis="x", from_deg=-58, squeeze=0.22)
        socket.parent = "SOCKET_STAND"
        nodes += [socket, Node(f"PART_GORE_0{i + 1}", gore(i), parent=socket.name)]
    return build([], *nodes, empty("ANCHOR_GRIP", *place(Vector((0, 0, -0.33)))),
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
    handle = rope(bail, 0.011, "mat_metal:rust", 5)
    handle.add(rope([bail[5], bail[6], bail[7]], 0.025, "mat_wood_dark", 7))
    # The bail swings on the line through the two ears.
    pivot = Vector((0, 0, 0.265))
    water = lathe(rng, [(0.132, 0.225), (0.14, 0.24)], 12, "mat_water", 0.0)
    return build([("body", body), ("PART_FILL_WATER", water)], empty("SOCKET_HANDLE", *pivot, motion="swing", axis="x", max_deg=55),
                 Node("PART_HANDLE", handle.moved(lambda p: p - pivot), parent="SOCKET_HANDLE"), empty("ANCHOR_GRIP", *bail[6]),
                 empty("SOCKET_CONTENT", 0, 0, 0.045), empty("SOCKET_CONTENT_FULL", 0, 0, 0.24))


def sealed_metal_container() -> list[Node]:
    """Dented rusty drum with rolled rims, two swaged bands and a clamped lid still sealed."""
    rng = Random("sealed_metal_container")
    body = lathe(rng, [(0.165, 0), (0.182, 0.02), (0.17, 0.04), (0.172, 0.14), (0.186, 0.16), (0.172, 0.18), (0.17, 0.28),
                       (0.186, 0.30), (0.172, 0.32), (0.17, 0.40), (0.184, 0.42)], 12, "mat_metal:rust", 0.02)
    # Dents push a few vertices towards the axis; darker flakes are random facets.
    for angle, z, depth in ((60, 0.23, 0.045), (205, 0.10, 0.03)):
        hit = around(angle, 0.175, z)
        body = body.moved(lambda q, hit=hit, depth=depth:
                          q - Vector((q.x, q.y, 0)).normalized() * depth * max(0.0, 1 - (q - hit).length / 0.13))
    body.m = ["mat_metal_rust_dark" if rng.random() < 0.14 else m for m in body.m]
    lid = lathe(rng, [(0.19, 0.415), (0.196, 0.44), (0.175, 0.452), (0.06, 0.462)], 12, "mat_metal_rust_dark", 0.015)
    # Clamp lever over the rim at the front, wax seal and a faded label band.
    lid.add(rope([Vector((0, y, z)) for y, z in ((0.10, 0.462), (0.20, 0.458), (0.222, 0.40), (0.205, 0.36))], 0.016,
                 "mat_brass_light", 5))
    lid.add(blob(rng, Vector((0, 0.205, 0.352)), 0.032, 0.018, 0.032, 12, "mat_paint", 0.15))
    body.add(lid)
    return build([("body", body)], empty("ANCHOR_GRIP", 0.19, 0, 0.30), empty("ANCHOR_GRIP_02", -0.19, 0, 0.30),
                 empty("ANCHOR_HIT", 0, 0.19, 0.23))


def sign_panel() -> list[Node]:
    """Weathered three board sign, one corner snapped off, painted arrow, battens and nails."""
    rng = Random("sign_panel")
    # Leans back so the painted face reads from the game camera.
    body = Mesh()
    for k, (z, left, right) in enumerate(((0.035, -0.40, 0.41), (0.165, -0.42, 0.39), (0.295, -0.39, 0.27))):
        cuts = [(left, z - 0.060), (right, z - 0.060), (right + (0.06 if k == 2 else 0.008), z + 0.058), (left - 0.008, z + 0.062)]
        body.add(panel([Vector((x, 0.02, h)) for x, h in cuts], 0.04, "mat_wood" if k % 2 == 0 else "mat_wood_light", Y))
    for x in (-0.32, 0.20):
        body.add(block(Vector((x, 0.034, 0.165)), (0.06, 0.032, 0.34), "mat_wood_dark", 0.008, rng, 0.006))
        for z in (0.04, 0.29):
            body.add(blob(rng, Vector((x, 0.055, z)), 0.018, 0.012, 0.018, 9, "mat_wood_light", 0.1))
    # Arrow: shaft and head, proud of the boards.
    body.add(panel([Vector((x, 0.062, z)) for x, z in ((-0.26, 0.145), (0.10, 0.145), (0.10, 0.19), (-0.26, 0.19))], 0.045,
                   "mat_paint", Y))
    body.add(panel([Vector((x, 0.062, z)) for x, z in ((0.09, 0.095), (0.25, 0.168), (0.09, 0.24))], 0.045, "mat_paint", Y))
    lean = Matrix.Rotation(radians(24), 3, "X")
    body = body.moved(lambda q: lean @ q)
    return build([("body", body)], empty("ANCHOR_GRIP", *(lean @ Vector((-0.36, 0.02, 0.17)))))


def metal_scrap() -> list[Node]:
    """Three torn hull plates: a bent sheet with rivets, a sharp sliver and a short bent pipe."""
    rng = Random("metal_scrap")
    flat = lambda points: [Vector(q) for q in points]
    body = panel(flat(((-0.16, -0.10, 0.02), (0.05, -0.13, 0.018), (0.07, 0.09, 0.022), (-0.13, 0.11, 0.02))), 0.018,
                 "mat_metal:rust")
    # The bent half stands up from the same seam; its edge is torn.
    body.add(panel(flat(((0.05, -0.13, 0.018), (0.17, -0.08, 0.11), (0.14, -0.01, 0.085), (0.07, 0.09, 0.022))), 0.018,
                   "mat_metal:rust"))
    body.add(panel(flat(((0.14, -0.01, 0.085), (0.19, 0.04, 0.14), (0.07, 0.09, 0.022))), 0.016, "mat_metal_rust_dark"))
    for x, y in ((-0.12, -0.07), (-0.10, 0.07), (-0.02, -0.09), (0.01, 0.06)):
        body.add(blob(rng, Vector((x, y, 0.022)), 0.017, 0.017, 0.012, 9, "mat_metal_rust_dark", 0.08))
    # A jagged bright sliver lying across the plate and a length of pipe with its rolled ends.
    for tri in (((-0.17, 0.03, 0.05), (0.02, 0.0, 0.048), (-0.05, 0.075, 0.052)), ((-0.05, 0.075, 0.052), (0.02, 0.0, 0.048), (0.12, 0.13, 0.046))):
        body.add(panel(flat(tri), 0.02, "mat_metal_edge"))
    pipe = flat(((-0.20, -0.14, 0.032), (-0.06, -0.15, 0.04), (0.09, -0.09, 0.06)))
    body.add(rope(pipe, 0.028, "mat_metal_rust_dark", 7))
    for end, step in ((pipe[0], pipe[1] - pipe[0]), (pipe[2], pipe[1] - pipe[2])):
        body.add(rope([end, end + step.normalized() * 0.022], 0.038, "mat_metal_rust_dark", 7))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.14, 0, 0.02), empty("ANCHOR_HIT", 0.19, 0.04, 0.14))


def garment_cloth_basic() -> list[Node]:
    """Striped shirt dropped on the sand: rumpled body, two sleeves, open collar and a patch."""
    rng = Random("garment_cloth_basic")
    body = Mesh()

    def fold(x: float, y: float) -> Vector:
        """Point of the cloth, raised by soft wrinkles."""
        return Vector((x, y, 0.034 + 0.016 * sin(x * 23 + y * 9) + 0.012 * cos(y * 31) + rng.uniform(-0.003, 0.003)))

    # Trunk of the shirt as horizontal stripes, three cells across so it can wrinkle.
    xs, ys = (-0.15, -0.05, 0.05, 0.15), (-0.22, -0.16, -0.09, -0.02, 0.05, 0.12, 0.19)
    grid = [[fold(x * (1.06 if j == 0 else 1.0), y) for x in xs] for j, y in enumerate(ys)]
    for j in range(len(ys) - 1):
        for i in range(3):
            a, b, d, e = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            if not (j == 5 and i == 1):
                body.add(merge(panel([a, b, d], 0.014, "mat_cloth" if j % 2 else "mat_paint"),
                               panel([a, d, e], 0.014, "mat_cloth" if j % 2 else "mat_paint")))
    # Sleeves, one flung wider than the other, and the collar around the neck gap.
    for s, drop in ((-1, 0.02), (1, -0.09)):
        root_top, root_low = grid[6][0 if s < 0 else 3], grid[4][0 if s < 0 else 3]
        end_top, end_low = fold(s * 0.30, 0.17 + drop), fold(s * 0.29, 0.07 + drop)
        body.add(merge(panel([root_low, end_low, end_top], 0.014, "mat_cloth"), panel([root_low, end_top, root_top], 0.014, "mat_cloth")))
        # Cuff: a red band lying on the end of the sleeve.
        inner = Vector((-s * 0.035, 0, 0))
        band = [end_low + Z * 0.008, end_top + Z * 0.008, end_top + inner + Z * 0.008, end_low + inner + Z * 0.008]
        body.add(panel(band, 0.012, "mat_paint"))
    for side in (grid[6][1], grid[6][2]):
        # Open collar: two flat points folded down towards the middle.
        flap = [side + Z * 0.01, fold(0, 0.12) + Z * 0.01, fold(side.x * 1.3, 0.13) + Z * 0.01]
        body.add(panel(flap, 0.012, "mat_paint"))
    body.add(panel([fold(x, y) + Z * 0.012 for x, y in ((0.03, -0.14), (0.11, -0.13), (0.10, -0.06), (0.035, -0.065))], 0.012,
                   "mat_cloth_patch"))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.06))


def bowling_ball_rare() -> list[Node]:
    """The one absurd find: a glossy blue ball with a pale stripe and three finger holes turned to the camera."""
    rng = Random("bowling_ball_rare")
    r, centre = 0.11, Vector((0, 0, 0.11))
    body = blob(rng, centre, r, r, r, 90, "mat_paint:blue", 0.0)
    # Stripe: the facets inside a thin tilted band; holes: dark plugs a hair above the surface.
    normal = Vector((1.0, 0.0, 0.35)).normalized()
    body.m = ["mat_salt" if abs((sum((body.v[i] for i in t), Vector()) / 3 - centre).dot(normal) + 0.040) < 0.019 else m
              for t, m in zip(body.t, body.m)]
    for dx, dz in ((-0.20, 0.02), (0.14, 0.05), (-0.01, -0.24)):
        out = Vector((dx, 0.72, 0.62 + dz)).normalized()
        u = out.orthogonal().normalized()
        v = out.cross(u)
        ring = lambda radius, height: [centre + out * height + (u * cos(a) + v * sin(a)) * radius
                                       for a in (pi * k / 4 for k in range(8))]
        body.add(hull(ring(0.017, r - 0.012) + ring(0.017, r + 0.003), "mat_char"))
    return build([("body", body)], empty("ANCHOR_GRIP", 0.11, 0, 0.11), empty("ANCHOR_GRIP_02", -0.11, 0, 0.11))


KIT = {"suitcase_luggage": (suitcase_luggage, "M", "SOCKET_LID SOCKET_CONTENT ANCHOR_GRIP"),
       "umbrella_found_a": (umbrella_found_a, "M", "ANCHOR_GRIP SOCKET_ATTACHMENT_01 SOCKET_ATTACHMENT_04"),
       "umbrella_found_b": (umbrella_found_b, "M", "ANCHOR_GRIP"),
       "bucket": (bucket, "M", "ANCHOR_GRIP SOCKET_CONTENT SOCKET_CONTENT_FULL"),
       "sealed_metal_container": (sealed_metal_container, "M", "ANCHOR_GRIP ANCHOR_HIT"),
       "sign_panel": (sign_panel, "M", "ANCHOR_GRIP"), "metal_scrap": (metal_scrap, "M", "ANCHOR_GRIP ANCHOR_HIT"),
       "garment_cloth_basic": (garment_cloth_basic, "M", "ANCHOR_GRIP"),
       "bowling_ball_rare": (bowling_ball_rare, "S", "ANCHOR_GRIP ANCHOR_GRIP_02")}
