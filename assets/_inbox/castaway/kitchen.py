"""Eating and cooking things: spoon_utensil.

Example: export one model
    python -c "import kit, kitchen; kit.c.export('spoon_utensil', kitchen.spoon_utensil())"
"""
from __future__ import annotations

from random import Random

from kit import Node, Vector, X, Z, arc, build, empty, lathe, rope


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


KIT = {"spoon_utensil": (spoon_utensil, "S", "ANCHOR_GRIP")}
