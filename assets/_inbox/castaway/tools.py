"""Improvised tools: tool_improvised_knife.

Example: export one model
    python -c "import kit, tools; kit.c.export('tool_improvised_knife', tools.tool_improvised_knife())"
"""
from __future__ import annotations

from random import Random

from kit import Node, Vector, X, Z, arc, build, empty, panel, rope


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


KIT = {"tool_improvised_knife": (tool_improvised_knife, "S", "ANCHOR_GRIP ANCHOR_HIT")}
