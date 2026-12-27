"""The six work moulds (heap, platform, stake, frame, lashing, pit): a small site model plus one socket per slot part.

A work shows the objects of its slots on these sockets. How to place a part: put its origin on the socket, turn the
longest horizontal axis of the part to the socket +X (so a stick stands upright on a socket whose +X points up).

Sockets are named by slot role and numbered to the biggest count any work of that mould asks for:
support -> SOCKET_SUPPORT_NN, covering -> SOCKET_COVER_NN, decoration -> SOCKET_DECOR_NN, vessel -> SOCKET_VESSEL_NN,
binding -> SOCKET_BINDING_NN, and any other role -> SOCKET_<ROLE>_NN.

Example: the sockets a mould offers
    python -c "import moulds; print([n.name for n in moulds.work_pit() if not n.mesh])"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from common import (X, Y, Z, Mesh, Matrix, Node, Vector, arc, blob, block, build, c, empty, hull, lathe, leaf, merge,
                    rope)

# A part whose long axis goes on the socket +X: standing, or lying along Y.
UP: Matrix = Matrix.Rotation(radians(-90), 3, "Y")
ALONG_Y: Matrix = Matrix.Rotation(radians(90), 3, "Z")
Spot = tuple[float, float, float] | tuple[float, float, float, Matrix]


def around(deg: float, r: float, z: float = 0.0) -> Vector:
    """Point on a circle around Z; 90 degrees is the front (+Y)."""
    return Vector((r * cos(radians(deg)), r * sin(radians(deg)), z))


def sockets(**roles: list[Spot]) -> list[Node]:
    """Numbered socket empties from role=[(x, y, z[, rotation]), ...]."""
    return [empty(f"SOCKET_{role.upper()}_{i:02d}", *spot[:3], spot[3] if len(spot) > 3 else None)
            for role, spots in roles.items() for i, spot in enumerate(spots, 1)]


def pebbles(rng: Random, spots: list[Vector], size: float, two_tones: bool = True) -> Mesh:
    """Flat bottomed stones of uneven size at the spots."""
    return merge(*(blob(rng, p + Vector((0, 0, size * 0.34)), size * rng.uniform(0.8, 1.25), size * rng.uniform(0.7, 1.0),
                        size * rng.uniform(0.5, 0.75), 14, "mat_stone_dark" if two_tones and i % 3 == 0 else "mat_stone", 0.18, -0.55)
                   for i, p in enumerate(spots)))


def patch(rng: Random, rx: float, ry: float, height: float, mat: str, sides: int = 17, at: Vector = Vector()) -> Mesh:
    """Scuffed ground: a very low irregular disc."""
    return lathe(rng, [(rx, 0), (rx * 0.9, height * 0.75), (rx * 0.45, height)], sides, mat, 0.14, at, ry / rx)


def work_heap() -> list[Node]:
    """Trampled round patch with a loose ring of pebbles; parts pile up from the middle."""
    rng = Random("work_heap")
    body = patch(rng, 0.78, 0.74, 0.022, "mat_sand_dark")
    body.add(pebbles(rng, [around(i * 36 + rng.uniform(-9, 9), rng.uniform(0.66, 0.72), 0) for i in range(10)], 0.052))
    for a in (20, 150, 265):
        body.add(rope([around(a, 0.5, 0.028), around(a + 14, 0.62, 0.034), around(a + 30, 0.66, 0.028)], 0.012, "mat_wood_dark", 4, 0.4))
    low = 0.022
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 1.05, 0), empty("ANCHOR_FIRE", 0, 0, 0.10), *sockets(
        support=[(*around(a, 0.34)[:2], low, Matrix.Rotation(radians(a + 90), 3, "Z")) for a in (90, 210, 330)] +
        [(0.0, 0.0, 0.36, UP)],
        fuel=[(0.0, 0.0, low + 0.015 * i, Matrix.Rotation(radians(i * 62), 3, "Z")) for i in range(3)],
        surface=[(0, 0, 0.17)], cover=[(0, 0, 0.22)], vessel=[(0, 0.02, 0.07)], instrument=[(0, 0, low)],
        seat=[(-0.62, 0.16, low, ALONG_Y), (0.62, 0.16, low, ALONG_Y)],
        stick=[(-0.24, 0.42, low, Matrix.Rotation(radians(25), 3, "Z")), (0.24, 0.42, low, Matrix.Rotation(radians(-25), 3, "Z"))],
        decor=[(0.06, 0.34, 0.09), (-0.40, -0.28, low)], food=[(0.30, -0.20, low)], binding=[(0, 0, 0.21)]))


def work_platform() -> list[Node]:
    """Two half sunk sleepers with chocks: logs lie across them as a deck, posts stand at the back corners."""
    rng = Random("work_platform")
    body = patch(rng, 0.86, 0.66, 0.018, "mat_sand_dark")
    for x in (-0.36, 0.36):
        body.add(rope([Vector((x, y, 0.045)) for y in (-0.50, -0.12, 0.20, 0.50)], 0.055, "mat_wood_dark", 7))
        for y in (-0.56, 0.56):
            body.add(block(Vector((x + rng.uniform(-0.02, 0.02), y, 0.045)), (0.13, 0.075, 0.09), "mat_wood", 0.014, rng, 0.012))
    body.add(pebbles(rng, [Vector((x, y, 0)) for x in (-0.70, 0.70) for y in (-0.46, 0.46)], 0.055, False))
    deck = 0.10
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 1.05, 0), empty("ANCHOR_SIT", 0, 0.1, 0.22), *sockets(
        support=[(0, y, deck) for y in (-0.33, -0.11, 0.11, 0.33)] + [(x, -0.47, 0.50, UP) for x in (-0.55, 0.55)],
        cover=[(0, 0.06, deck + 0.07), (0, -0.30, 0.92)],
        binding=[(x, y, deck + 0.04) for x in (-0.36, 0.36) for y in (-0.25, 0.25)],
        seat=[(0, -0.12, deck + 0.06)], surface=[(0, 0, deck + 0.05)],
        vessel=[(-0.26, 0.26, deck + 0.07), (0.26, 0.26, deck + 0.07)],
        decor=[(0, 0.47, deck + 0.07), (0.30, 0.42, deck + 0.07)],
        buoyancy=[(-0.62, 0.0, 0.0, ALONG_Y), (0.62, 0.0, 0.0, ALONG_Y), (0.0, -0.62, 0.0)]))


def work_stake() -> list[Node]:
    """Earth mound with wedge stones where one pole is driven, and a second hole beside it."""
    rng = Random("work_stake")
    body = patch(rng, 0.40, 0.38, 0.03, "mat_soil")
    # Mound ring around the pole hole, dark inside.
    body.add(lathe(rng, [(0.17, 0.01), (0.125, 0.085), (0.072, 0.095), (0.048, 0.045)], 12,
                   ["mat_soil_dark"] + ["mat_soil"] * 2 + ["mat_soil_dark"] * 2, 0.10))
    body.add(pebbles(rng, [around(i * 72 + 12, 0.165, 0.01) for i in range(5)], 0.052))
    body.add(patch(rng, 0.075, 0.07, 0.04, "mat_soil_dark", 9, Vector((0.27, 0.02, 0))))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.7, 0), *sockets(
        support=[(0, 0, 0.40, UP), (0.27, 0.02, 0.36, UP)],
        binding=[(0, 0, 0.70), (0, 0, 0.52)], cover=[(0.16, 0.02, 0.66, ALONG_Y)],
        decor=[(0, 0.06, 0.78), (-0.09, 0.03, 0.60), (0.09, 0.04, 0.48)],
        target=[(-0.22, 0.52, 0.0), (0.0, 0.62, 0.0), (0.22, 0.52, 0.0)], ball=[(0.0, 1.0, 0.0)],
        striker=[(0.15, 0.06, 0.50)]))


def work_frame() -> list[Node]:
    """Rectangle pegged out with cord, two post footings and turned soil inside."""
    rng = Random("work_frame")
    body = patch(rng, 0.62, 0.46, 0.02, "mat_soil", 15)
    corners = [Vector((x, y, 0.09)) for x, y in ((-0.72, -0.50), (0.72, -0.50), (0.72, 0.50), (-0.72, 0.50))]
    for p in corners:
        body.add(rope([Vector((p.x, p.y, 0)), p + Vector((rng.uniform(-0.02, 0.02), rng.uniform(-0.02, 0.02), 0.075))],
                      0.030, "mat_wood", 6, 0.75))
    for a, b in zip(corners, corners[1:] + corners[:1]):
        body.add(rope([a, (a + b) / 2 - Z * 0.035, b], 0.011, "mat_wood_dark", 4))
    for x in (-0.55, 0.55):
        body.add(pebbles(rng, [Vector((x, -0.30, 0)) + around(i * 90 + 45, 0.09, 0) for i in range(4)], 0.045, False))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.95, 0), *sockets(
        support=[(-0.55, -0.30, 0.40, UP), (0.55, -0.30, 0.40, UP), (0, -0.30, 0.74)],
        wall=[(-0.58, 0.05, 0.02, ALONG_Y), (0.58, 0.05, 0.02, ALONG_Y)],
        cover=[(0, -0.08, 0.80)], binding=[(-0.55, -0.30, 0.72), (0.55, -0.30, 0.72)],
        vessel=[(0.36, 0.14, 0.02)], fill=[(-0.26, 0.02, 0.02), (0.24, -0.04, 0.02)], plant=[(0.0, 0.14, 0.03)],
        decor=[(0, -0.28, 0.66), (-0.30, -0.28, 0.56), (0.30, -0.28, 0.56)]))


def work_lashing() -> list[Node]:
    """Two stone packed post holes joined by a trampled strip; rungs and beds hang between the posts."""
    rng = Random("work_lashing")
    body = patch(rng, 0.66, 0.26, 0.018, "mat_sand_dark")
    for x in (-0.42, 0.42):
        body.add(lathe(rng, [(0.155, 0.005), (0.11, 0.07), (0.068, 0.078), (0.048, 0.035)], 11,
                       ["mat_soil_dark"] + ["mat_soil"] * 2 + ["mat_soil_dark"] * 2, 0.10, Vector((x, 0, 0))))
        body.add(pebbles(rng, [Vector((x, 0, 0)) + around(i * 72 + (30 if x < 0 else 0), 0.14, 0) for i in range(5)], 0.048, False))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.75, 0), *sockets(
        support=[(-0.42, 0, 0.40, UP), (0.42, 0, 0.40, UP), (0, 0, 0.72), (0, 0, 0.50), (0, 0, 0.28)],
        cover=[(0, 0, 0.34)], binding=[(-0.42, 0, 0.62), (0.42, 0, 0.62)], decor=[(0.0, 0.07, 0.56)]))


def work_pit() -> list[Node]:
    """Shallow dug hole: raised earth rim, dark floor, the dug out pile and a flat stone left aside."""
    rng = Random("work_pit")
    body = lathe(rng, [(0.56, 0), (0.45, 0.095), (0.37, 0.115), (0.29, 0.030), (0.10, 0.014)], 16,
                 ["mat_soil", "mat_soil", "mat_soil", "mat_soil_dark", "mat_soil_dark", "mat_soil_dark"], 0.08)
    body.add(patch(rng, 0.22, 0.18, 0.13, "mat_soil", 11, Vector((-0.66, -0.20, 0))))
    for i in range(16):
        a = i * 137.5
        body.add(blob(rng, around(a, rng.uniform(0.44, 0.66), 0.03), 0.04, 0.035, 0.028, 9,
                      "mat_soil" if i % 2 else "mat_soil_dark", 0.25))
    body.add(pebbles(rng, [Vector((0.60, 0.26, 0)), Vector((0.67, 0.14, 0)), Vector((0.55, 0.38, 0))], 0.07))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.95, 0), empty("ANCHOR_FIRE", 0, 0, 0.08), *sockets(
        support=[(*around(a, 0.40, 0.11)[:2], 0.11, Matrix.Rotation(radians(a + 90), 3, "Z")) for a in (90, 210, 330)],
        fuel=[(0, 0, 0.018 + 0.03 * i, Matrix.Rotation(radians(35 + i * 80), 3, "Z")) for i in range(2)],
        cover=[(0, 0, 0.05), (0, 0, 0.17)], vessel=[(-0.13, 0, 0.02), (0.13, 0, 0.02)]))


KIT = {f"work_{n}": (f, "-", "ANCHOR_APPROACH SOCKET_SUPPORT_01") for n, f in (
    ("heap", work_heap), ("platform", work_platform), ("stake", work_stake), ("frame", work_frame),
    ("lashing", work_lashing), ("pit", work_pit))}
