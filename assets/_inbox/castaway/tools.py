"""Improvised tools: tool_improvised_knife, tool_improvised_hammer, tool_handle_prepared, tool_head_heavy_stone
and digging_stick.

Example: export one model
    python -c "import kit, tools; kit.c.export('tool_improvised_knife', tools.tool_improvised_knife())"
"""
from __future__ import annotations

from math import cos, pi, sin
from random import Random

from kit import Mesh, Node, Vector, X, Y, Z, arc, blob, build, empty, panel, rope


def tool_improvised_knife() -> list[Node]:
    """Scrap blade with a bright thinner edge, lashed to a knotty wooden handle."""
    flat = lambda points, z: [Vector((x, y, z)) for x, y in points]
    # Blade: thick spine, then two thin facets for the edge on the -X side.
    body = panel(flat(((-0.008, -0.01), (0.024, -0.01), (0.028, 0.095), (0.006, 0.165), (-0.006, 0.115)), 0.031), 0.016, "mat_metal")
    body.add(panel(flat(((-0.008, -0.005), (-0.036, 0.02), (-0.034, 0.095), (-0.006, 0.115)), 0.027), 0.008, "mat_metal_edge"))
    body.add(panel(flat(((-0.034, 0.095), (0.006, 0.165), (-0.006, 0.112)), 0.027), 0.008, "mat_metal_edge"))
    body.add(rope([Vector(p) for p in ((0.006, 0.01, 0.024), (0.004, -0.06, 0.024), (-0.004, -0.11, 0.026), (0.004, -0.165, 0.027))],
                  0.022, "mat_wood", 6, 1.15))
    # Lashing turns, tight and slightly uneven.
    rng = Random("tool_improvised_knife")
    for y in (0.012, -0.004, -0.020, -0.036):
        body.add(rope(arc(Vector((0.005, y, 0.025)), 0.028 + rng.uniform(-0.002, 0.003), 0, 360, 9, X, Z), 0.0085, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, -0.095, 0.027), empty("ANCHOR_HIT", 0.0, 0.16, 0.027))


def tool_improvised_hammer() -> list[Node]:
    """Heavy stone lashed across the split top of a handle, lying along X."""
    rng = Random("tool_improvised_hammer")
    body = rope([Vector(p) for p in ((-0.24, 0.006, 0.05), (-0.08, -0.008, 0.052), (0.10, 0.004, 0.058), (0.21, 0.0, 0.062))],
                0.025, "mat_wood", 7)
    head = blob(rng, Vector((0.17, 0.0, 0.066)), 0.062, 0.13, 0.064, 26, "mat_stone", 0.12, -0.95)
    head.m = ["mat_stone_dark" if rng.random() < 0.2 else m for m in head.m]
    body.add(head)
    # Two crossed turns over the head, then a tight collar on the handle right behind it.
    for side in (1, -1):
        turn = [Vector((0.17 + 0.064 * cos(t), side * 0.042 * cos(t), 0.066 + 0.066 * sin(t))) for t in (pi * k / 8 for k in range(17))]
        body.add(rope(turn, 0.010, "mat_fiber", 4))
    for x in (0.092, 0.070, 0.048):
        body.add(rope(arc(Vector((x, 0.0, 0.058)), 0.031, 0, 360, 9, Y, Z), 0.011, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.17, 0, 0.05), empty("ANCHOR_HIT", 0.17, 0.13, 0.066))


def tool_handle_prepared() -> list[Node]:
    """Peeled stick ready to take a head: forked top notch, bark ring and a wrapped grip."""
    body = rope([Vector(p) for p in ((-0.21, 0, 0.03), (-0.04, 0.01, 0.028), (0.14, -0.004, 0.028))], 0.028, "mat_wood_light", 7, 0.9)
    for s in (-1, 1):
        body.add(rope([Vector((0.13, s * 0.008, 0.028)), Vector((0.24, s * 0.03, 0.028))], 0.016, "mat_wood_light", 5, 0.7))
    body.add(rope(arc(Vector((0.11, 0, 0.029)), 0.031, 0, 360, 9, Y, Z), 0.010, "mat_wood_dark", 4))
    for x in (-0.19, -0.165, -0.14, -0.115):
        body.add(rope(arc(Vector((x, 0.003, 0.03)), 0.032, 0, 360, 9, Y, Z), 0.011, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.15, 0, 0.03))


def tool_head_heavy_stone() -> list[Node]:
    """Dense river stone with a pecked groove around the middle, where the lashing will sit."""
    rng = Random("tool_head_heavy_stone")
    body = blob(rng, Vector((0, 0, 0.07)), 0.11, 0.076, 0.07, 46, "mat_stone", 0.07, -0.8)
    body.add(rope([Vector((0, 0.069 * cos(t), 0.07 + 0.062 * sin(t))) for t in (pi * k / 8 for k in range(17))], 0.012,
                  "mat_stone_dark", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", 0, 0, 0.07), empty("ANCHOR_HIT", 0.11, 0, 0.07))


def digging_stick() -> list[Node]:
    """Long bent branch with a fire hardened point, a side knot and a worn grip."""
    rng = Random("digging_stick")
    body = rope([Vector(p) for p in ((-0.55, 0.02, 0.032), (-0.22, -0.025, 0.036), (0.14, 0.012, 0.034), (0.40, -0.006, 0.033))],
                0.030, "mat_wood", 7, 0.95)
    body.add(rope([Vector((0.40, -0.006, 0.033)), Vector((0.55, 0.004, 0.030))], 0.029, "mat_char", 7, 0.08))
    body.add(rope([Vector((-0.20, -0.02, 0.04)), Vector((-0.16, -0.095, 0.055))], 0.019, "mat_wood_dark", 5, 0.5))
    body.add(blob(rng, Vector((-0.55, 0.02, 0.036)), 0.04, 0.04, 0.036, 14, "mat_wood_dark", 0.15, -0.9))
    for x, y in ((-0.45, 0.004), (-0.42, -0.001), (-0.39, -0.006)):
        body.add(rope(arc(Vector((x, y, 0.035)), 0.033, 0, 360, 9, Y, Z), 0.010, "mat_fiber", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.42, 0, 0.035), empty("ANCHOR_HIT", 0.55, 0, 0.03))


KIT = {"tool_improvised_knife": (tool_improvised_knife, "S", "ANCHOR_GRIP ANCHOR_HIT"),
       "tool_improvised_hammer": (tool_improvised_hammer, "M", "ANCHOR_GRIP ANCHOR_HIT"),
       "tool_handle_prepared": (tool_handle_prepared, "M", "ANCHOR_GRIP"),
       "tool_head_heavy_stone": (tool_head_heavy_stone, "S", "ANCHOR_GRIP ANCHOR_HIT"),
       "digging_stick": (digging_stick, "M", "ANCHOR_GRIP ANCHOR_HIT")}
