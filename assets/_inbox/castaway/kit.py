"""Shared base of the castaway objects (side task 2.1): content pack helpers plus the thin panel they lacked.

How it works and how it was kept compact (step by step):
1. materials, primitives, export and checks are imported from the content pack, nothing is copied;
2. the output folder of those helpers is pointed here, so .blend and .glb land next to these scripts;
3. ``panel`` (a quad given some thickness) is the only new primitive: cloth, canopies, blades and boards use it.

Example: a 1 cm thick square of cloth
    panel([Vector((0, 0, .1)), Vector((.2, 0, .1)), Vector((.2, .2, .1)), Vector((0, .2, .1))], .01, "mat_cloth")
"""
from __future__ import annotations

import sys
from math import cos, radians, sin
from pathlib import Path
from typing import Sequence

# No bytecode folders next to the sibling generators.
sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / "content_pack"))
import common  # noqa: E402  (bpy is imported in there, before mathutils)
from common import (X, Y, Z, Mesh, Matrix, Node, Vector, arc, blob, block, build, c, dome, empty, hull, jitter,  # noqa: E402,F401
                    lathe, leaf, loft, merge, outward, rope)

# Exports and checks read this global, so they write here.
common.ROOT = c.ROOT = ROOT
# Light steel for cutting edges (art convention: the edge is lighter and thinner than the blade).
c.MATERIALS["mat_metal_edge"] = ((0.420, 0.450, 0.480), 0.35, 1)
# Glossy blue paint of the bowling ball.
c.MATERIALS["mat_paint:blue"] = ((0.030, 0.100, 0.300), 0.20, 1)


def panel(corners: Sequence[Vector], thick: float, mat: str, down: Vector = Z) -> Mesh:
    """Closed slab under a flat or nearly flat polygon; ``thick`` must stay above the 4 mm weld of ``hull``."""
    return hull([Vector(p) for p in corners] + [Vector(p) - down * thick for p in corners], mat)


def around(deg: float, r: float, z: float = 0.0) -> Vector:
    """Point on a circle around Z; 90 degrees is the front (+Y)."""
    return Vector((r * cos(radians(deg)), r * sin(radians(deg)), z))
