"""Eating and cooking things: spoon_utensil, food_skewer, cooking_grate_support, coconut_meat_piece,
fish_food_small_medium and food_piece_generic.

Example: export one model
    python -c "import kit, kitchen; kit.c.export('spoon_utensil', kitchen.spoon_utensil())"
"""
from __future__ import annotations

from math import cos, pi, radians, sin
from random import Random

from kit import (Mesh, Node, Vector, X, Y, Z, arc, blob, build, empty, hull, lathe, leaf, loft, outward, panel, rope)


def spoon_utensil() -> list[Node]:
    """Chunky carved spoon: hollow oval bowl to the front, bent handle with a cord wrap."""
    rng = Random("spoon_utensil")
    bowl = [(0.028, 0), (0.048, 0.016), (0.056, 0.040), (0.045, 0.038), (0.033, 0.021), (0.012, 0.016)]
    body = lathe(rng, bowl, 10, ["mat_wood_dark", "mat_wood", "mat_wood", "mat_wood_light", "mat_wood_light",
                                 "mat_wood_light", "mat_wood_light"], 0.04, Vector((0, 0.07, 0)), 1.3)
    body.add(rope([Vector(p) for p in ((0, 0.012, 0.03), (0.004, -0.04, 0.02), (-0.002, -0.12, 0.022), (0.002, -0.19, 0.02))],
                  0.014, "mat_wood", 6, 1.35))
    for y in (-0.130, -0.143, -0.156):
        body.add(rope(arc(Vector((0, y, 0.021)), 0.021, 0, 360, 8, X, Z), 0.007, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, -0.11, 0.022))


def food_skewer() -> list[Node]:
    """Sharpened stick along X with three roasting chunks, charred on the edges."""
    rng = Random("food_skewer")
    body = rope([Vector((x, 0, 0.042)) for x in (-0.17, 0.04, 0.12)], 0.011, "mat_wood", 6)
    body.add(rope([Vector((0.11, 0, 0.042)), Vector((0.175, 0, 0.042))], 0.011, "mat_wood", 6, 0.12))
    for k, (x, mat) in enumerate(((-0.055, "mat_flesh"), (0.015, "mat_flesh_core"), (0.083, "mat_flesh"))):
        chunk = blob(rng, Vector((x, 0, 0.042)), 0.031, 0.043, 0.042, 16, mat, 0.2, -1.0)
        chunk.m = ["mat_char" if rng.random() < 0.06 else m for m in chunk.m]
        body.add(chunk)
    return build([("body", body)], empty("ANCHOR_GRIP", -0.135, 0, 0.042))


def cooking_grate_support() -> list[Node]:
    """Bent rusty grate resting on two heaps of stones, open underneath for the fire."""
    rng = Random("cooking_grate_support")
    body = Mesh()
    for s in (-1, 1):
        for y, z, r in ((-0.13, 0.055, 0.085), (0.12, 0.052, 0.08), (0.0, 0.125, 0.075)):
            body.add(blob(rng, Vector((s * 0.27 + rng.uniform(-0.02, 0.02), y, z)), r, r * 0.95, r * 0.75, 16,
                          "mat_stone" if y else "mat_stone_dark", 0.18, -0.7))
    top = 0.205
    for k in range(6):
        y = -0.15 + k * 0.06
        body.add(rope([Vector((-0.31, y, top)), Vector((0.0, y + rng.uniform(-0.008, 0.008), top - 0.008)), Vector((0.31, y, top))],
                      0.010, "mat_metal:rust", 5))
    for x in (-0.29, 0.0, 0.29):
        body.add(rope([Vector((x, -0.19, top - 0.012)), Vector((x, 0.19, top - 0.012))], 0.013, "mat_metal_rust_dark", 5))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, 0.6, 0), empty("ANCHOR_FIRE", 0, 0, 0.02),
                 empty("SOCKET_CONTENT", 0, 0, top + 0.012))


def coconut_meat_piece() -> list[Node]:
    """Curved wedge broken from a coconut: brown shell outside, thick white meat inside."""
    rng = Random("coconut_meat_piece")

    def point(radius: float, u: float, v: float) -> Vector:
        """Point of a bowl shaped patch, u along the wedge and v across, in -1..1."""
        a, b = u * radians(55), v * radians(34) * (1 - 0.45 * abs(u))
        return Vector((radius * sin(a) * cos(b), radius * sin(b), 0.13 - radius * cos(a) * cos(b)))

    body = Mesh()
    for i in range(6):
        for j in range(2):
            quad = lambda r: [point(r + rng.uniform(-0.001, 0.001), i / 3 - 1 + di / 3, j - 1 + dj)
                              for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1))]
            body.add(hull(quad(0.13) + quad(0.118), "mat_fiber:coir"))
            body.add(hull(quad(0.1185) + quad(0.094), "mat_salt"))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.03))


def fish_food_small_medium() -> list[Node]:
    """Small fish on its belly: faceted teal back, pale belly, orange tail and fins, round eyes."""
    rng = Random("fish_food_small_medium")
    sections = [(-0.11, 0.012, 0.022), (-0.06, 0.034, 0.052), (0.02, 0.043, 0.068), (0.09, 0.033, 0.052), (0.15, 0.008, 0.016)]
    rings = [[Vector((x, w * cos(a) * (1 + rng.uniform(-0.05, 0.05)), 0.07 + h * sin(a))) for a in (pi * k / 4 for k in range(8))]
             for x, w, h in sections]
    body = outward(loft(rings, ["mat_salt_shade"] * (len(rings) + 1)))
    body.m = ["mat_wood_paint" if sum(body.v[i].z for i in t) / 3 > 0.078 else m for t, m in zip(body.t, body.m)]
    flat = lambda points: [Vector((x, 0.004, z)) for x, z in points]
    for tri in (((-0.10, 0.07), (-0.185, 0.135), (-0.155, 0.07)), ((-0.10, 0.07), (-0.155, 0.07), (-0.185, 0.008)),
                ((-0.02, 0.13), (-0.035, 0.172), (0.055, 0.132)), ((0.01, 0.015), (-0.045, 0.0), (0.05, 0.014))):
        body.add(panel(flat(tri), 0.008, "mat_flesh", Y))
    for s in (-1, 1):
        body.add(blob(rng, Vector((0.095, s * 0.033, 0.085)), 0.016, 0.009, 0.016, 12, "mat_char", 0.0))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.02, 0, 0.07))


def food_piece_generic() -> list[Node]:
    """A roasted portion served on a broad leaf, with two crumbs."""
    rng = Random("food_piece_generic")
    body = leaf([Vector((x, 0, z)) for x, z in ((-0.12, 0.012), (-0.05, 0.008), (0.05, 0.008), (0.14, 0.026))],
                [0.03, 0.15, 0.16, 0.0], "mat_leaf", 0.012)
    for at, size in ((Vector((-0.015, 0.0, 0.052)), 0.058), (Vector((0.055, 0.025, 0.036)), 0.03)):
        chunk = blob(rng, at, size * 1.15, size, size * 0.75, 18, "mat_husk", 0.16, -0.7)
        chunk.m = ["mat_flesh_core" if rng.random() < 0.18 else "mat_char" if rng.random() < 0.07 else m for m in chunk.m]
        body.add(chunk)
    for x, y in ((0.07, -0.035), (-0.075, 0.04)):
        body.add(blob(rng, Vector((x, y, 0.022)), 0.013, 0.012, 0.01, 9, "mat_husk", 0.2))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.05))


KIT = {"spoon_utensil": (spoon_utensil, "S", "ANCHOR_GRIP"),
       "food_skewer": (food_skewer, "S", "ANCHOR_GRIP"),
       "cooking_grate_support": (cooking_grate_support, "M", "ANCHOR_APPROACH SOCKET_CONTENT"),
       "coconut_meat_piece": (coconut_meat_piece, "S", "ANCHOR_GRIP"),
       "fish_food_small_medium": (fish_food_small_medium, "S", "ANCHOR_GRIP"),
       "food_piece_generic": (food_piece_generic, "S", "ANCHOR_GRIP")}
