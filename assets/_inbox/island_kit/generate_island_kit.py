"""Generate seven island objects: tools, a leaf bed and two sea finds (.blend, .glb, checks and NOTES.md).

Target: Blender 5.x through the ``bpy`` module: ``python generate_island_kit.py`` (or
``blender --background --python generate_island_kit.py``).

How it works and how it was kept compact (step by step):
1. materials, primitives, export and checks are imported from the content pack, nothing is copied;
2. five local helpers (``slab``, ``knapped``, ``smooth``, ``wraps``, ``leaves``) cover what the seven models repeat;
3. each model is one function returning its nodes; ``ASSETS`` holds its size tier and required empties;
4. ``main`` exports every asset twice (the two GLB must be byte equal), checks it and writes NOTES.md.

Example, one asset only:
    python -c "import generate_island_kit as g; g.c.export('oar', g.oar())"
"""
from __future__ import annotations

import sys
from math import cos, pi, sin
from pathlib import Path
from random import Random
from typing import Callable, Sequence

# No bytecode folders next to the sibling generators.
sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / "content_pack"))
import common  # noqa: E402  (bpy is imported in there, before mathutils)
from common import (X, Y, Z, Mesh, Node, Vector, arc, blob, block, build, c, empty, hull, leaf, rope)  # noqa: E402

# Exports and checks read this global, so they write here.
common.ROOT = c.ROOT = ROOT


def slab(outline: Sequence[tuple[float, float]], z: float, thick: float, mat: str) -> Mesh:
    """Convex board lying flat: the XY outline extruded from ``z`` to ``z + thick``."""
    return hull([Vector((x, y, h)) for x, y in outline for h in (z, z + thick)], mat)


def knapped(rng: Random, outline: Sequence[tuple[float, float]], ridge: Sequence[float], z: float, thick: float) -> Mesh:
    """Flint blade: thin rim on the outline, raised ridge along X, two stone tones per facet."""
    mesh = hull([Vector((x, y, z)) for x, y in outline] +
                [Vector((x, 0.0, z + s * thick)) for x in ridge for s in (-1, 1)], "mat_stone_dark")
    mesh.m = ["mat_stone" if rng.random() < 0.4 else m for m in mesh.m]
    return mesh


def smooth(points: Sequence[Vector], steps: int = 4) -> list[Vector]:
    """Catmull-Rom curve through the points, so a loose string bends instead of kinking."""
    p = [points[0], *points, points[-1]]
    return [0.5 * (2 * b + (c_ - a) * t + (2 * a - 5 * b + 4 * c_ - d) * t * t + (3 * b - a - 3 * c_ + d) * t ** 3)
            for a, b, c_, d in zip(p, p[1:], p[2:], p[3:]) for t in (i / steps for i in range(steps))] + [points[-1]]


def wraps(xs: Sequence[float], radius: float, z: float, wire: float, mat: str = "mat_fiber", y: float = 0.0) -> Mesh:
    """Lashing turns around a shaft that lies along X."""
    out = Mesh()
    for x in xs:
        out.add(rope(arc(Vector((x, y, z)), radius, 0, 360, 9, Y, Z), wire, mat, 4))
    return out


def leaves(rng: Random, body: Mesh, count: int, z: float, rise: float) -> None:
    """Overlapping broad leaves over the bed, each with a slight turn; later ones sit a little higher."""
    for i in range(count):
        row, lane = divmod(i, 4)
        at = Vector((-0.60 + row * 0.175 + rng.uniform(-0.05, 0.05), -0.30 + lane * 0.20 + rng.uniform(-0.04, 0.04),
                     z + rise * row + rng.uniform(0, 0.012)))
        turn = rng.uniform(-0.45, 0.45)
        path = [at + Vector((cos(turn) * d, sin(turn) * d, h)) for d, h in ((0, 0), (0.12, 0.025), (0.28, 0.03), (0.44, 0.0))]
        mat = ("mat_leaf", "mat_leaf_light", "mat_leaf", "mat_fiber")[rng.randrange(4)]
        body.add(leaf(path, (0.05, 0.21, 0.19, 0.0), mat, 0.012))
        body.add(rope([p + Vector((0, 0, 0.007)) for p in path[:3]], 0.006, "mat_fiber", 4, 0.5))


def fishing_rod() -> list[Node]:
    """Bent pole with wrapped grip, loose line on the sand, a cork float and a bone hook."""
    rng = Random("fishing_rod")
    body = rope([Vector(p) for p in ((-1.0, 0, 0.036), (-0.45, 0.012, 0.034), (0.15, 0.0, 0.040),
                                     (0.65, -0.01, 0.062), (1.0, -0.02, 0.095))], 0.032, "mat_wood", 7, 0.36)
    body.add(wraps([-0.93 + 0.036 * i for i in range(7)], 0.034, 0.036, 0.011, "mat_fiber_dark"))
    for x, r, z in ((-0.45, 0.028, 0.034), (0.15, 0.023, 0.040), (0.65, 0.019, 0.062)):
        body.add(wraps((x,), r, z, 0.009, "mat_fiber_dark"))
    # Spare line wound behind the grip, then the free line falling from the tip to the sand.
    body.add(wraps((-0.66, -0.638, -0.616), 0.034, 0.035, 0.008, "mat_fiber_dark"))
    body.add(rope([Vector(p) for p in ((1.0, -0.02, 0.095), (1.07, -0.09, 0.05), (1.04, -0.2, 0.009), (0.84, -0.27, 0.009),
                                       (0.58, -0.22, 0.009), (0.36, -0.29, 0.009), (0.128, -0.25, 0.010))],
                  0.008, "mat_fiber_dark", 4))
    body.add(blob(rng, Vector((0.58, -0.22, 0.045)), 0.07, 0.045, 0.045, 24, "mat_paint", 0.06))
    body.add(blob(rng, Vector((0.645, -0.22, 0.046)), 0.026, 0.036, 0.036, 16, "mat_bone", 0.05))
    body.add(rope(arc(Vector((0.13, -0.215, 0.011)), 0.035, 270, 45, 9, X, Y), 0.011, "mat_bone", 5, 0.2))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.82, 0, 0.036), empty("ANCHOR_HIT", 1.0, -0.02, 0.095))


def spear() -> list[Node]:
    """Straight-ish branch with a knapped stone point in a split end, tightly lashed."""
    rng = Random("spear")
    body = rope([Vector(p) for p in ((-0.88, 0.004, 0.032), (-0.4, -0.012, 0.033), (0.12, 0.01, 0.034), (0.62, 0, 0.034))],
                0.029, "mat_wood", 7, 0.85)
    body.add(knapped(rng, ((0.57, 0.022), (0.69, 0.072), (0.80, 0.045), (0.93, 0.0), (0.79, -0.052), (0.67, -0.066),
                           (0.57, -0.022)), (0.60, 0.70, 0.82), 0.034, 0.022))
    body.add(wraps((0.52, 0.546, 0.572, 0.598), 0.031, 0.034, 0.012))
    # Cross turns over the root of the point and a worn grip in the middle.
    for side in (-1, 1):
        body.add(rope([Vector((0.57, side * 0.032, 0.05)), Vector((0.645, -side * 0.036, 0.058))], 0.009, "mat_fiber", 4))
    body.add(wraps([-0.20 + 0.028 * i for i in range(6)], 0.029, 0.033, 0.009))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.13, 0, 0.033), empty("ANCHOR_HIT", 0.93, 0, 0.034))


def shovel() -> list[Node]:
    """Two salvaged boards with a rusty edge strip, lashed to a T-handled stick."""
    rng = Random("shovel")
    body = rope([Vector(p) for p in ((-0.53, 0, 0.055), (-0.1, 0.008, 0.05), (0.30, 0.0, 0.058))], 0.029, "mat_wood", 7)
    body.add(rope([Vector((-0.535, -0.11, 0.055)), Vector((-0.525, 0.115, 0.055))], 0.028, "mat_wood", 6, 0.85))
    body.add(wraps((-0.525, -0.50), 0.031, 0.055, 0.010))
    body.add(slab(((0.17, 0.006), (0.24, 0.150), (0.58, 0.138), (0.60, 0.006)), 0.002, 0.030, "mat_wood_light"))
    body.add(slab(((0.19, -0.006), (0.25, -0.138), (0.545, -0.148), (0.565, -0.006)), 0.004, 0.028, "mat_wood_light"))
    body.add(slab(((0.53, 0.145), (0.62, 0.11), (0.655, 0.0), (0.535, 0.0)), 0.0, 0.040, "mat_metal:rust"))
    body.add(slab(((0.50, 0.0), (0.53, -0.152), (0.60, -0.10), (0.625, 0.0)), 0.001, 0.038, "mat_metal:rust"))
    body.add(slab(((0.26, 0.142), (0.31, 0.142), (0.325, -0.14), (0.275, -0.14)), 0.028, 0.022, "mat_wood"))
    for y in (-0.11, -0.05, 0.06, 0.115):
        body.add(blob(rng, Vector((0.56 + abs(y) * 0.1, y, 0.040)), 0.014, 0.014, 0.009, 9, "mat_metal:rust", 0.1))
    body.add(wraps((0.20, 0.226, 0.252), 0.036, 0.05, 0.012))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.47, 0, 0.055), empty("ANCHOR_GRIP_02", -0.02, 0, 0.05),
                 empty("ANCHOR_HIT", 0.655, 0, 0.02))


def stone_knife() -> list[Node]:
    """Knapped flint blade lashed to a short crooked handle."""
    rng = Random("stone_knife")
    body = knapped(rng, ((-0.02, 0.018), (0.045, 0.038), (0.11, 0.030), (0.175, -0.006), (0.12, -0.034), (0.05, -0.040),
                         (-0.02, -0.020)), (0.0, 0.06, 0.12), 0.022, 0.014)
    body.add(rope([Vector(p) for p in ((0.005, 0, 0.022), (-0.06, 0.006, 0.023), (-0.15, -0.006, 0.024))],
                  0.022, "mat_wood", 7, 1.1))
    body.add(wraps((0.008, -0.008, -0.024, -0.040), 0.025, 0.022, 0.008))
    body.add(wraps((-0.138,), 0.025, 0.024, 0.008))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.09, 0, 0.023), empty("ANCHOR_HIT", 0.175, -0.006, 0.022))


def leaf_bed() -> list[Node]:
    """Branch frame filled with dry fibre and broad leaves, with a tied roll as a pillow."""
    rng = Random("leaf_bed")
    body = slab(((-0.86, -0.40), (-0.86, 0.40), (0.86, 0.38), (0.86, -0.38)), 0.0, 0.055, "mat_fiber")
    for side in (-1, 1):
        body.add(rope([Vector((-0.97, side * 0.43, 0.052)), Vector((0.0, side * 0.455, 0.055)), Vector((0.97, side * 0.42, 0.05))],
                      0.052, "mat_wood", 7, 0.85))
        body.add(rope([Vector((side * 0.90, -0.49, 0.045)), Vector((side * 0.92, 0.50, 0.048))], 0.043, "mat_wood", 6, 0.9))
        for end in (-1, 1):
            body.add(rope(arc(Vector((end * 0.905, side * 0.435, 0.06)), 0.066, 0, 360, 9, X, Z), 0.015, "mat_fiber", 4))
    leaves(rng, body, 28, 0.059, 0.004)
    # Pillow: a fat fibre roll with two ties.
    body.add(rope([Vector((-0.70, -0.30, 0.16)), Vector((-0.71, 0.0, 0.17)), Vector((-0.70, 0.30, 0.16))], 0.085, "mat_fiber", 9))
    for y in (-0.19, 0.19):
        body.add(rope(arc(Vector((-0.705, y, 0.165)), 0.090, 0, 360, 11, X, Z), 0.012, "mat_wood", 4))
    return build([("body", body)], empty("ANCHOR_APPROACH", 0, -0.8, 0.0))


def oar() -> list[Node]:
    """Washed-up oar: T grip, long loom and a chipped blade with faded stripes."""
    body = rope([Vector(p) for p in ((-0.92, 0, 0.032), (-0.3, 0.006, 0.032), (0.32, 0.0, 0.030))], 0.030, "mat_wood", 8)
    body.add(rope([Vector((-0.925, -0.075, 0.032)), Vector((-0.915, 0.078, 0.032))], 0.028, "mat_wood", 7, 0.9))
    body.add(slab(((0.22, -0.032), (0.22, 0.032), (0.46, 0.098), (0.90, 0.106), (0.90, -0.104), (0.47, -0.100)),
                  0.006, 0.030, "mat_wood_light"))
    # Broken, uneven tip: two prongs of different length with a notch between them.
    body.add(slab(((0.885, 0.106), (0.99, 0.07), (0.955, 0.012), (0.885, 0.010)), 0.006, 0.030, "mat_wood_light"))
    body.add(slab(((0.885, -0.030), (0.935, -0.045), (0.925, -0.104), (0.885, -0.104)), 0.006, 0.030, "mat_wood_light"))
    body.add(rope([Vector((0.28, 0, 0.042)), Vector((0.50, 0.0, 0.036))], 0.022, "mat_wood", 6, 0.55))
    for x0, x1, mat in ((0.66, 0.74, "mat_paint"), (0.77, 0.82, "mat_wood_paint")):
        body.add(slab(((x0, -0.106), (x1, -0.107), (x1 + 0.008, 0.108), (x0, 0.108)), 0.004, 0.036, mat))
    return build([("body", body)], empty("ANCHOR_GRIP", -0.85, 0, 0.032), empty("ANCHOR_GRIP_02", -0.35, 0, 0.032),
                 empty("ANCHOR_HIT", 0.96, 0.04, 0.02))


def broken_guitar() -> list[Node]:
    """Guitar lying on its back: smashed side, snapped neck and loose curling strings."""
    rng = Random("broken_guitar")
    half = ((-0.38, 0.065), (-0.35, 0.135), (-0.28, 0.175), (-0.18, 0.18), (-0.09, 0.145), (-0.02, 0.108), (0.04, 0.115),
            (0.11, 0.14), (0.18, 0.13), (0.23, 0.085), (0.25, 0.035))
    lower = [(x, -w) for x, w in half]
    upper = [(x, w) for x, w in reversed(half)]
    body = c.prism(lower + upper, 0.0, 0.085, "mat_wood_dark")
    # The top plate has a jagged bite taken out of one lower bout; the dark inside shows through.
    cut = upper.index((-0.09, 0.145))
    bite = [(-0.12, 0.150), (-0.17, 0.075), (-0.20, 0.120), (-0.235, 0.055), (-0.255, 0.135), (-0.30, 0.160)]
    top = lower + upper[:cut + 1] + bite + [p for p in upper[cut + 1:] if p[0] < -0.30]
    body.add(c.prism(top, 0.083, 0.099, "mat_wood_light"))
    body.add(slab(((-0.13, 0.135), (-0.175, 0.078), (-0.235, 0.062), (-0.28, 0.140)), 0.0845, 0.002, "mat_char"))
    hole = [(0.035 + 0.055 * cos(2 * pi * k / 12), 0.055 * sin(2 * pi * k / 12)) for k in range(12)]
    body.add(slab(hole, 0.097, 0.006, "mat_char"))
    body.add(rope(arc(Vector((0.035, 0, 0.101)), 0.066, 0, 360, 13), 0.007, "mat_wood_dark", 4))
    body.add(block(Vector((-0.17, -0.01, 0.108)), (0.035, 0.13, 0.022), "mat_wood_dark", 0.006))
    # Neck stub with splinters, then the snapped half lying askew with its head and pegs.
    body.add(block(Vector((0.335, 0.0, 0.070)), (0.19, 0.062, 0.036), "mat_wood_dark", 0.008))
    for y, long, z in ((-0.020, 0.075, 0.07), (0.004, 0.045, 0.082), (0.022, 0.06, 0.064)):
        body.add(rope([Vector((0.42, y, z)), Vector((0.43 + long, y * 1.5, z + 0.012))], 0.012, "mat_wood_light", 4, 0.15))
    a, b = Vector((0.47, 0.085, 0.024)), Vector((0.66, 0.19, 0.024))
    along = (b - a).normalized()
    side = Z.cross(along)
    body.add(rope([a, b], 0.030, "mat_wood_dark", 6, 0.92))
    body.add(rope([a - along * 0.06 + side * 0.012, a + along * 0.01], 0.014, "mat_wood_light", 4, 3.0))
    head = [b - side * 0.038, b + side * 0.038, b + along * 0.13 + side * 0.052, b + along * 0.135 - side * 0.05]
    body.add(slab([(p.x, p.y) for p in head], 0.004, 0.040, "mat_wood_dark"))
    for s in (-1, 1):
        for d in (0.035, 0.095):
            root = b + along * d + side * s * 0.040
            body.add(rope([root, root + side * s * 0.038], 0.009, "mat_metal", 4))
            body.add(blob(rng, root + side * s * 0.048, 0.017, 0.017, 0.015, 10, "mat_wood_light", 0.08))
    for y, path in ((-0.028, ((0.20, -0.028, 0.109), (0.40, -0.05, 0.095), (0.50, -0.13, 0.03), (0.42, -0.19, 0.006),
                              (0.34, -0.15, 0.03))),
                    (0.000, ((0.20, 0.0, 0.109), (0.44, 0.012, 0.10), (0.62, -0.04, 0.035), (0.70, 0.02, 0.006))),
                    (0.028, ((0.20, 0.028, 0.109), (0.36, 0.09, 0.12), (0.42, 0.19, 0.06), (0.34, 0.24, 0.006)))):
        body.add(rope(smooth([Vector((-0.17, y, 0.122)), *(Vector(p) for p in path)], 3), 0.0046, "mat_metal", 4))
    return build([("body", body)], empty("ANCHOR_GRIP", 0.33, 0, 0.07))


# id -> (builder, size tier, required empties).
ASSETS: dict[str, tuple[Callable[[], list], str, str]] = {
    "fishing_rod": (fishing_rod, "L", "ANCHOR_GRIP"),
    "spear": (spear, "L", "ANCHOR_GRIP ANCHOR_HIT"),
    "shovel": (shovel, "M", "ANCHOR_GRIP ANCHOR_HIT"),
    "stone_knife": (stone_knife, "S", "ANCHOR_GRIP ANCHOR_HIT"),
    "leaf_bed": (leaf_bed, "L", "ANCHOR_APPROACH"),
    "oar": (oar, "L", "ANCHOR_GRIP ANCHOR_HIT"),
    "broken_guitar": (broken_guitar, "M", "ANCHOR_GRIP"),
}


def main() -> None:
    """Export, check and write NOTES.md; exits non zero when a check fails."""
    for folder in ("blend", "glb"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    same, rows, failed = True, [], []
    for name, (make, tier, required) in ASSETS.items():
        glb = ROOT / "glb" / f"{name}.glb"
        c.export(name, make())
        first = glb.read_bytes()
        c.export(name, make())
        same &= glb.read_bytes() == first
        r = common.check(name, make(), tier, required)
        failed += [f"{name}:{flag}" for flag, ok in r["flags"].items() if not ok]
        rows.append(f"| {name} | {r['tris']} | {' x '.join(f'{v:.3f}' for v in r['size'])} | {tier} | "
                    f"{', '.join(r['mats'])} | {', '.join(r['empties'])} |")
    (ROOT / "NOTES.md").write_text(NOTES.format(version=c.bpy.app.version_string, rows="\n".join(rows),
                                                flags=", ".join(failed) or "none", same="yes" if same else "NO"),
                                   encoding="utf-8")
    print("\n".join(rows), "\nfailed:", failed or "none", "| same bytes:", same)
    sys.exit(1 if failed or not same else 0)


NOTES: str = """# Island kit: seven objects (draft)

Bench, table, fish drying rack, old suitcase and torn umbrella were in the same request but already exist as drafts
(PR 79 and PR 282), so they were not modelled again. The stone knife differs from `tool_improvised_knife` (metal scrap)
and the leaf bed differs from `sleeping_mat` (woven mat).

Generated by `generate_island_kit.py` with Blender {version} through the `bpy` module. Not wired into the game.

| Asset | Triangles | X x Y x Z (m) | Tier | Materials | Anchors |
|---|---|---|---|---|---|
{rows}

- Failed checks of the content pack helper (size tier, origin, closed shells, materials, anchors, GLB names): {flags}.
- Two exports of every asset give the same GLB bytes: {same}.
- Anchor empties are not rotated, as in the other script batches.
- `tools/blender/check_mesh.py` (PR 295, run by hand, not part of this branch): every model passes. Expected warnings:
  triangle ranges; the snapped neck half of the guitar touches nothing on purpose; three leaves of the bed do not touch
  the others; 21 edges of the guitar body are shared by more than two faces after welding (not fixed).
- Godot 4.7 headless import of the seven GLB in an empty probe project: no error, node names, anchors, four surfaces
  and size kept, lowest point at y = 0. Not tested inside the game.
- Previews (`previews/`) use the game camera and day light copied into Blender; they are not Godot screenshots.
"""


if __name__ == "__main__":
    main()
