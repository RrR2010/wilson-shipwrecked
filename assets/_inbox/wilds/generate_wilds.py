"""Vegetation, cave and nesting cliff scenery, and marks of passage (side tasks 3.2, 3.3, 3.4): .blend, .glb, checks.

Run with the official ``bpy`` module:  python generate_wilds.py

How it works and how it was kept compact (step by step):
1. materials, shapes, export and checks are the content pack's (``common``), only a few colours are added;
2. plants are made of one ``frond`` and one ``bloom`` helper, rocks of one ``pile`` of jittered hulls;
3. ``KIT`` maps each id to its builder; every asset is exported twice (same bytes) and checked;
4. NOTES.md is written from the check results, so no number in it is typed by hand.

Example, one asset only:
    python -c "import generate_wilds as w; w.c.export('fern_a', w.KIT['fern_a']())"
"""
from __future__ import annotations

import sys
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Callable, Sequence

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / "content_pack"))
import common  # noqa: E402  (bpy is imported in there, before mathutils)
from common import X, Y, Z, Mesh, Node, Vector, arc, blob, block, build, c, lathe, leaf, merge, rope  # noqa: E402

common.ROOT = c.ROOT = ROOT
# Colours the content pack has no slot for; each has its own slot name, two of one slot would clash in a GLB.
c.MATERIALS.update({key: (rgb, rough, 1) for key, rgb, rough in (
    ("mat_petal:white", (0.860, 0.850, 0.760), 0.6), ("mat_petal:coral", (0.800, 0.160, 0.100), 0.6),
    ("mat_heart", (0.850, 0.520, 0.030), 0.6), ("mat_fungus", (0.700, 0.430, 0.190), 0.8),
    ("mat_gill", (0.860, 0.790, 0.620), 0.8), ("mat_glow", (0.320, 0.800, 0.480), 0.5),
    ("mat_ash", (0.190, 0.180, 0.170), 1.0), ("mat_sand:track", (0.430, 0.300, 0.140), 1.0))})


def around(deg: float, r: float, z: float = 0.0) -> Vector:
    """Point on a circle around Z."""
    return Vector((r * cos(radians(deg)), r * sin(radians(deg)), z))


def frond(deg: float, length: float, rise: float, pairs: int, width: float, mat: str) -> Mesh:
    """Arching fern frond: a thin midrib with leaflet pairs that shrink towards the tip."""
    def at(t: float) -> Vector:
        return around(deg, length * t, 0.02 + rise * sin(pi * 0.8 * t))

    out = rope([at(i / 6) for i in range(7)], 0.009, mat, 4, 0.3)
    side = around(deg + 90, 1.0)
    for i in range(pairs):
        t = 0.2 + 0.72 * i / pairs
        reach = width * (1.0 - 0.7 * t)
        for s in (-1, 1):
            tip = at(t + 0.1) + side * s * reach - Z * reach * 0.25
            out.add(leaf([at(t), at(t).lerp(tip, 0.5) + Z * 0.008, tip], [0.012, reach * 0.55, 0.004], mat, 0.006))
    return out


def fern(seed: str, fronds: int, length: float, rise: float) -> list[Node]:
    """Rosette of fronds, two greens, with a curled young one in the middle."""
    rng = Random(seed)
    body = merge(*[frond(360 * i / fronds + rng.uniform(-14, 14), length * rng.uniform(0.75, 1.1),
                         rise * rng.uniform(0.7, 1.25), 7, length * 0.24, ("mat_leaf", "mat_leaf_light")[i % 2])
                   for i in range(fronds)])
    body.add(rope([Vector((0, 0, 0))] + arc(Vector((0.03, 0, rise * 0.9)), 0.045, 180, -90, 7, X, Z), 0.012, "mat_leaf_light", 4, 0.4))
    return build([("body", body)])


def bloom(rng: Random, at: Vector, radius: float, mat: str) -> Mesh:
    """Five petals around a yellow heart."""
    out = blob(rng, at + Z * 0.006, radius * 0.3, radius * 0.3, radius * 0.22, 8, "mat_heart", 0.05)
    turn = rng.uniform(0, 72)
    for i in range(5):
        tip = at + around(turn + 72 * i, radius, radius * 0.25)
        out.add(leaf([at, at.lerp(tip, 0.6) + Z * 0.004, tip], [0.008, radius * 0.85, 0.006], mat, 0.006))
    return out


def flowers(seed: str, mat: str, count: int = 7, tall: float = 0.28) -> list[Node]:
    """Clump of stems with a flower each and a few low blades."""
    rng = Random(seed)
    body = Mesh()
    for i in range(count):
        a, r, h = 360 * i / count + rng.uniform(-25, 25), rng.uniform(0.02, 0.17), tall * rng.uniform(0.55, 1.1)
        top = around(a, r + 0.04, h)
        body.add(rope([around(a, r * 0.4), around(a, r, h * 0.6), top], 0.007, "mat_leaf", 4, 0.6))
        body.add(bloom(rng, top, 0.055, mat))
        body.add(leaf([around(a + 40, 0.02), around(a + 40, 0.11, 0.09), around(a + 40, 0.2, 0.05)], [0.02, 0.07, 0.004], "mat_leaf"))
    return build([("body", body)])


def bush_bloom() -> list[Node]:
    """Round bush of leaf lumps with loose leaves and coral blossoms."""
    rng = Random("bush_bloom")
    body = Mesh()
    lumps = [(0, 0, .30, .34), (.26, .06, .20, .23), (-.24, .10, .21, .24), (.02, -.25, .18, .22), (.03, .20, .42, .20)]
    for i, (x, y, z, r) in enumerate(lumps):
        body.add(blob(rng, Vector((x, y, z)), r, r, r * 0.85, 22, ("mat_leaf", "mat_leaf_light")[i % 2 if i else 0], 0.2, -0.6))
        for _ in range(3):
            d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.1, 1))).normalized()
            body.add(bloom(rng, Vector((x, y, z)) + d * r * 1.04, 0.05, "mat_petal:coral"))
    for i in range(14):
        a = 26 * i + rng.uniform(-9, 9)
        base = around(a, 0.34, rng.uniform(0.12, 0.34))
        body.add(leaf([base * 0.8, base * 1.12 + Z * 0.04, base * 1.34], [0.02, 0.1, 0.004], "mat_leaf_light"))
    return build([("body", body)])


def broadleaf() -> list[Node]:
    """Elephant ear: a few big drooping heart leaves on their own stalks."""
    rng = Random("broadleaf")
    body = Mesh()
    for i in range(7):
        a, h, r = 51 * i + rng.uniform(-15, 15), rng.uniform(0.3, 0.72), rng.uniform(0.16, 0.3)
        neck = around(a, r, h)
        body.add(rope([around(a, 0.03), around(a, r * 0.5, h * 0.75), neck], 0.018, "mat_leaf_light", 5, 0.6))
        path = [neck - around(a, 0.06, 0), neck + around(a, 0.07, 0.035), neck + around(a, 0.18, 0.02), neck + around(a, 0.3, -0.05), neck + around(a, 0.38, -0.14)]
        body.add(leaf(path, [0.08, 0.27, 0.29, 0.18, 0.004], "mat_leaf" if i % 3 else "mat_leaf_light", 0.012))
        body.add(rope([p + Z * 0.012 for p in path[:4]], 0.006, "mat_leaf_light", 4, 0.3))
    return build([("body", body)])


def toadstool(rng: Random, at: Vector, size: float, cap: str, lean: float = 0.0) -> Mesh:
    """One mushroom: tapered stem and domed cap."""
    out = lathe(rng, [(size * 0.20, 0), (size * 0.15, size * 0.5), (size * 0.13, size)], 7, "mat_gill", 0.06, at)
    top = [(size * 0.20, size * 0.92), (size * 0.62, size * 0.98), (size * 0.55, size * 1.2), (size * 0.30, size * 1.38), (size * 0.05, size * 1.44)]
    out.add(lathe(rng, top, 9, cap, 0.08, at + X * lean))
    return out


def mushroom_cluster() -> list[Node]:
    """Family of tan caps on a clod of soil."""
    rng = Random("mushroom_cluster")
    body = blob(rng, Vector((0, 0, 0.01)), 0.17, 0.15, 0.04, 16, "mat_soil", 0.2, -0.2)
    for x, y, s in ((0, 0, .19), (.10, .05, .12), (-.09, .06, .14), (-.05, -.10, .09), (.09, -.08, .07)):
        body.add(toadstool(rng, Vector((x, y, 0.02)), s, "mat_fungus", rng.uniform(-0.01, 0.01)))
    return build([("body", body)])


def shelf_fungus() -> list[Node]:
    """Broken mossy stub with bracket fungi up one side."""
    rng = Random("shelf_fungus")
    body = lathe(rng, [(0.19, 0), (0.14, 0.12), (0.125, 0.45), (0.14, 0.58), (0.07, 0.62)], 9, "mat_wood_dark", 0.14)
    for k, (a, z, r) in enumerate(((60, .16, .14), (100, .27, .11), (45, .36, .09), (85, .46, .07), (250, .22, .08))):
        at = around(a, 0.12 + r * 0.45, z)
        body.add(blob(rng, at, r, r * 0.8, r * 0.2, 14, "mat_fungus", 0.12, -0.5))
        body.add(blob(rng, at + around(a, r * 0.55, 0.008), r * 0.55, r * 0.55, r * 0.14, 10, "mat_gill", 0.1, -0.5))
    body.add(blob(rng, Vector((0.02, 0, 0.61)), 0.11, 0.1, 0.04, 14, "mat_leaf_moss", 0.3, -0.2))
    return build([("body", body)])


def pile(rng: Random, lumps: Sequence[tuple], mats: Sequence[str] = ("mat_stone", "mat_stone_dark")) -> Mesh:
    """Rock made of jittered hulls (x, y, z, rx, ry, rz), alternating the two tones."""
    return merge(*[blob(rng, Vector(v[:3]), *v[3:], 18, mats[i % len(mats)], 0.18, -0.7) for i, v in enumerate(lumps)])


def moss(rng: Random, at: Vector, radius: float) -> Mesh:
    """Flat cushion of moss."""
    return blob(rng, at, radius, radius * 0.8, radius * 0.25, 14, "mat_leaf_moss", 0.3, -0.3)


def stalagmites() -> list[Node]:
    """Uneven stone cones with wet tips."""
    rng = Random("stalagmites")
    body = pile(rng, [(0, 0, 0.02, 0.45, 0.38, 0.09)])
    for x, y, h, r in ((0, .02, .95, .17), (.26, -.08, .52, .11), (-.24, .09, .66, .12), (-.12, -.2, .28, .08), (.16, .2, .34, .08)):
        profile = [(r, 0), (r * 0.66, h * 0.3), (r * 0.72, h * 0.37), (r * 0.36, h * 0.72), (r * 0.08, h)]
        body.add(lathe(rng, profile, 8, ["mat_stone"] * 4 + ["mat_stone_wet"] * 2, 0.14, Vector((x, y, 0.03))))
    return build([("body", body)])


def rock_pillar() -> list[Node]:
    """Tall leaning column of stacked rock with moss on its shoulders."""
    rng = Random("rock_pillar")
    body = pile(rng, [(0, 0, .25, .46, .42, .34), (.04, .02, .72, .36, .34, .34), (-.03, 0, 1.18, .33, .3, .32),
                      (.05, -.02, 1.62, .27, .25, .3), (.02, 0, 1.98, .18, .17, .22), (.42, .12, .12, .22, .2, .2)])
    for x, y, z, r in ((.03, 0, 2.17, .17), (-.24, .1, 1.42, .13), (.3, -.15, .95, .12), (-.35, -.2, .4, .16)):
        body.add(moss(rng, Vector((x, y, z)), r))
    return build([("body", body)])


def cliff_wall() -> list[Node]:
    """Stretch of rock face with stepped ledges, meant to stand in a row behind the cave."""
    rng = Random("cliff_wall")
    body = Mesh()
    for i, (x, w, h, d) in enumerate(((-1.05, .9, 1.5, .8), (-.25, .85, 2.15, .95), (.55, .95, 1.75, .85), (1.25, .7, 1.2, .7))):
        for k, (z, r, rz) in enumerate(((0.2, 0.62, 0.26), (0.5, 0.52, 0.24), (0.8, 0.4, 0.22))):
            body.add(blob(rng, Vector((x + rng.uniform(-.08, .08), -0.06 * k, h * z)), w * r * 1.05, d * r, h * rz,
                          20, "mat_stone_dark" if (i + k) % 3 == 1 else "mat_stone", 0.2, -0.75))
        body.add(moss(rng, Vector((x + 0.04, -0.1, h * 0.99)), w * 0.3))
        body.add(moss(rng, Vector((x - 0.2, d * 0.33, h * 0.6)), 0.16))
    body.add(pile(rng, [(-.7, .5, .12, .26, .22, .2), (.9, .48, .1, .2, .2, .16), (.15, .56, .07, .15, .13, .11)]))
    return build([("body", body)])


def glow_fungus() -> list[Node]:
    """Pale green caps between two dark stones."""
    rng = Random("glow_fungus")
    body = pile(rng, [(-.13, 0, .03, .11, .09, .07), (.14, .04, .02, .09, .08, .05)], ("mat_stone_dark",))
    for x, y, s in ((0, 0, .12), (.06, .07, .08), (-.04, -.08, .07), (.09, -.05, .1), (-.07, .08, .05)):
        body.add(toadstool(rng, Vector((x, y, 0)), s, "mat_glow"))
    return build([("body", body)])


def bone(rng: Random, a: Vector, b: Vector, radius: float) -> Mesh:
    """Shaft with a knob at each end."""
    out = rope([a, b], radius, "mat_bone", 6)
    for p in (a, b):
        out.add(blob(rng, p, radius * 1.8, radius * 1.8, radius * 1.3, 10, "mat_bone", 0.15))
    return out


def old_bones() -> list[Node]:
    """A small skull and a few bones someone else left behind."""
    rng = Random("old_bones")
    body = blob(rng, Vector((0, 0, 0.07)), 0.09, 0.1, 0.08, 20, "mat_bone", 0.08, -0.6)
    body.add(block(Vector((0, 0.075, 0.04)), (0.09, 0.07, 0.05), "mat_bone", 0.012))
    for x in (-0.035, 0.035):
        body.add(blob(rng, Vector((x, 0.088, 0.085)), 0.022, 0.018, 0.022, 10, "mat_bone_dark", 0.05))
    for a, b in (((-.32, -.05, .02), (-.08, -.2, .02)), ((.14, -.1, .02), (.34, .12, .02)), ((.1, .2, .018), (-.12, .22, .018))):
        body.add(bone(rng, Vector(a), Vector(b), 0.016))
    return build([("body", body)])


def nest(rng: Random, at: Vector, radius: float, eggs: int = 0) -> Mesh:
    """Woven ring of straw, with pale eggs or none."""
    out = Mesh()
    for k in range(3):
        ring = arc(at + Z * (0.02 + 0.022 * k), radius * (1.0 - 0.06 * k), 40 * k, 40 * k + 360, 14)
        out.add(rope([p + common.jitter(rng, radius * 0.09) for p in ring], radius * 0.14, "mat_fiber", 5))
    for i in range(eggs):
        out.add(blob(rng, at + around(120 * i + 20, radius * 0.36, 0.055), radius * 0.2, radius * 0.27, radius * 0.19, 14, "mat_guano", 0.02))
    return out


def streak(top: Vector, length: float, width: float) -> Mesh:
    """White run of droppings down a rock face."""
    out = Vector((top.x, top.y, 0)).normalized() * 0.04
    return leaf([top, top + out - Z * length * 0.45, top + out * 1.2 - Z * length], [width, width * 0.7, 0.008], "mat_guano", 0.03, out.normalized())


def sea_stack(seed: str, height: float) -> list[Node]:
    """Rock standing off the coast, streaked white, with a nest on top."""
    rng = Random(seed)
    lumps = [(rng.uniform(-.08, .08), rng.uniform(-.08, .08), height * (0.12 + 0.2 * i), 0.62 - 0.09 * i, 0.55 - 0.08 * i, height * 0.15)
             for i in range(5)]
    body = pile(rng, lumps)
    top = Vector(lumps[-1][:3]) + Z * height * 0.14
    body.add(nest(rng, top, 0.24, 2))
    for i in range(6):
        x, y, z, rx, ry, _ = lumps[2 + i % 3]
        a = 61 * i + rng.uniform(-20, 20)
        body.add(streak(Vector((x, y, z + 0.12)) + Vector((cos(radians(a)) * rx, sin(radians(a)) * ry, 0)) * 0.92, height * rng.uniform(.12, .24), 0.12))
    body.add(pile(rng, [(.55, .2, .1, .28, .24, .2), (-.45, -.35, .07, .2, .2, .15)]))
    return build([("body", body)])


def feather(rng: Random, at: Vector, deg: float) -> Mesh:
    """Flat grey feather with a pale quill."""
    path = [at + around(deg, d, z) for d, z in ((0, .006), (.06, .016), (.14, .014), (.2, .008))]
    out = leaf(path, [0.008, 0.05, 0.042, 0.004], "mat_feather", 0.006)
    out.add(rope([path[0] - around(deg, 0.035), path[2] + Z * 0.006], 0.004, "mat_guano", 4, 0.4))
    return out


def nest_ledge() -> list[Node]:
    """Low shelf of rock with two empty nests, egg shells and feathers."""
    rng = Random("nest_ledge")
    body = pile(rng, [(0, 0, .1, .66, .46, .17), (-.3, -.18, .22, .34, .28, .17)], ("mat_stone",))
    body.add(nest(rng, Vector((.24, .08, .23)), 0.17, 1))
    body.add(nest(rng, Vector((-.3, -.18, .35)), 0.14))
    for i in range(5):
        body.add(block(Vector((0.02 + 0.06 * i, 0.3 - 0.02 * i, 0.26)), (0.05, 0.035, 0.012), "mat_guano", 0.003, rng, 0.012))
    for x, y, a in ((-.02, .2, 200), (.4, -.2, 320)):
        body.add(feather(rng, Vector((x, y, 0.27)), a))
    return build([("body", body)])


def guano_rock() -> list[Node]:
    """Boulder the gulls favour."""
    rng = Random("guano_rock")
    body = pile(rng, [(0, 0, .22, .42, .36, .32), (.34, .1, .1, .22, .2, .16)])
    body.add(blob(rng, Vector((0, 0, 0.52)), 0.2, 0.17, 0.035, 16, "mat_guano", 0.25, -0.3))
    for a in (20, 110, 200, 300):
        body.add(streak(around(a, 0.22, 0.5), rng.uniform(.18, .34), 0.09))
    return build([("body", body)])


def feather_litter() -> list[Node]:
    """A few moulted feathers."""
    rng = Random("feather_litter")
    body = merge(*[feather(rng, Vector((x, y, 0)), a) for x, y, a in ((0, 0, 20), (.2, .14, 150), (-.18, .1, 260), (.05, -.2, 70), (-.12, -.1, 330))])
    return build([("body", body)])


def ash_ring() -> list[Node]:
    """Cold campfire: ring of stones, ash and three burnt sticks."""
    rng = Random("ash_ring")
    body = lathe(rng, [(0.3, 0), (0.24, 0.022), (0.08, 0.045)], 13, "mat_ash", 0.12)
    for i in range(9):
        body.add(blob(rng, around(40 * i + rng.uniform(-8, 8), 0.33, 0.04), 0.085, 0.075, 0.065, 14, "mat_stone", 0.22, -0.5))
    for a in (15, 130, 255):
        body.add(rope([around(a, 0.24, 0.045), around(a + 8, 0.02, 0.075)], 0.028, "mat_char", 6, 0.7))
    return build([("body", body)])


def food_scraps() -> list[Node]:
    """What a meal leaves: coconut shell shards, a fish backbone and a fruit core."""
    rng = Random("food_scraps")
    body = Mesh()
    for x, y, r, a in ((-.1, .02, .075, 30), (.02, -.1, .055, 160), (-.02, .11, .04, 280)):
        for k in range(3):
            body.add(rope(arc(Vector((x, y, 0.012 + 0.012 * k)), r - 0.012 * k, a, a + 140, 6), 0.012, "mat_husk", 4))
        body.add(rope(arc(Vector((x, y, 0.02)), r * 0.72, a + 8, a + 132, 6), 0.008, "mat_shell", 4))
    spine = [Vector((0.06, 0.05, 0.012)), Vector((0.22, 0.09, 0.012))]
    body.add(rope(spine, 0.008, "mat_bone", 5, 0.6))
    for i in range(5):
        p = spine[0].lerp(spine[1], 0.12 + 0.19 * i)
        body.add(rope([p + Vector((0.01, -0.035 + 0.003 * i, 0)), p, p + Vector((-0.012, 0.035 - 0.003 * i, 0))], 0.004, "mat_bone", 4))
    body.add(blob(rng, spine[1] + X * 0.02, 0.028, 0.022, 0.012, 10, "mat_bone", 0.1, -0.5))
    body.add(lathe(rng, [(0.012, 0), (0.028, 0.012), (0.014, 0.035), (0.03, 0.06), (0.008, 0.075)], 8, "mat_flesh", 0.1, Vector((0.1, -0.09, 0))))
    return build([("body", body)])


def mark(path: Sequence[Vector], width: float) -> Mesh:
    """Thin line pressed in the sand."""
    return rope([p + Z * 0.004 for p in path], width, "mat_sand:track", 4)


def sand_scratches() -> list[Node]:
    """Tally strokes, a ring and a drag line someone drew with a stick."""
    body = merge(*[mark([Vector((-.42 + .09 * i, .1, 0)), Vector((-.4 + .09 * i, .34, 0))], 0.011) for i in range(4)],
                 mark([Vector((-.47, .14, 0)), Vector((-.09, .3, 0))], 0.011),
                 mark(arc(Vector((0.24, 0.2, 0)), 0.13, 0, 360, 16), 0.011),
                 mark([Vector((-.55 + .11 * i, -.2 + .07 * sin(i * 0.9), 0)) for i in range(11)], 0.022))
    return build([("body", body)])


def gull_tracks() -> list[Node]:
    """Line of three toed prints."""
    body = Mesh()
    for i in range(9):
        at = Vector((-0.55 + 0.135 * i, (0.05 if i % 2 else -0.05) + 0.03 * sin(i * 0.7), 0))
        for a in (-38, 0, 38):
            body.add(mark([at, at + around(a, 0.06)], 0.007))
    return build([("body", body)])


def crab_tracks() -> list[Node]:
    """Two rows of pin pricks from a crab walking sideways."""
    body = Mesh()
    for i in range(11):
        x = -0.5 + 0.1 * i
        for y, shift in ((0.09, 0), (-0.09, 0.04)):
            for k in range(3):
                at = Vector((x + shift + 0.022 * k, y + 0.012 * (k - 1) + 0.05 * sin(i * 0.5), 0))
                body.add(mark([at, at + Vector((0.008, 0.03 if y > 0 else -0.03, 0))], 0.006))
    return build([("body", body)])


KIT: dict[str, Callable[[], list]] = {
    "fern_a": lambda: fern("fern_a", 8, 0.62, 0.34), "fern_b": lambda: fern("fern_b", 6, 0.42, 0.3),
    "flowers_white": lambda: flowers("flowers_white", "mat_petal:white"),
    "flowers_coral": lambda: flowers("flowers_coral", "mat_petal:coral", 6, 0.34),
    "flowers_yellow": lambda: flowers("flowers_yellow", "mat_heart", 9, 0.2),
    "bush_bloom": bush_bloom, "broadleaf": broadleaf, "mushroom_cluster": mushroom_cluster, "shelf_fungus": shelf_fungus,
    "stalagmites": stalagmites, "rock_pillar": rock_pillar, "cliff_wall": cliff_wall, "glow_fungus": glow_fungus,
    "old_bones": old_bones, "sea_stack_a": lambda: sea_stack("sea_stack_a", 2.4), "sea_stack_b": lambda: sea_stack("sea_stack_b", 1.6),
    "nest_ledge": nest_ledge, "guano_rock": guano_rock, "feather_litter": feather_litter, "ash_ring": ash_ring,
    "food_scraps": food_scraps, "sand_scratches": sand_scratches, "gull_tracks": gull_tracks, "crab_tracks": crab_tracks}

NOTES: str = """# Wilds: vegetation, cave and nesting cliff scenery, marks of passage (side tasks 3.2 to 3.4)

Built with the content pack helpers, Blender {version} through the `bpy` module. Low poly, flat colours, no texture.

| Asset | Triangles | X x Y x Z (m) | Materials |
|---|---|---|---|
{rows}

## Checks (computed by the script)

| Item | Result |
|---|---|
{checks}
| Two exports of every asset give the same GLB bytes | {same} |
"""


def main() -> None:
    """Export, check and write NOTES.md; exits non zero when a check fails."""
    for folder in ("blend", "glb"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    same, results = True, {}
    for name, make in KIT.items():
        glb = ROOT / "glb" / f"{name}.glb"
        c.export(name, make())
        first = glb.read_bytes()
        c.export(name, make())
        same &= glb.read_bytes() == first
        results[name] = common.check(name, make(), "-", "")
    rows = "\n".join(f"| {n} | {r['tris']} | {' x '.join(f'{v:.2f}' for v in r['size'])} | {', '.join(r['mats'])} |" for n, r in results.items())
    labels = {"origin": "Origin at the centre of the ground contact, Z = 0", "closed": "Closed shells, outward normals",
              "materials": "At most 4 materials", "glb": "GLB: exact nodes, no texture, UV or animation"}
    failed = {k: [n for n, r in results.items() if not r["flags"][k]] for k in labels}
    checks = "\n".join(f"| {labels[k]} | {'OK' if not v else 'FAIL: ' + ', '.join(v)} |" for k, v in failed.items())
    (ROOT / "NOTES.md").write_text(NOTES.format(version=c.bpy.app.version_string, rows=rows, checks=checks, same="OK" if same else "FAIL"), encoding="utf-8")
    bad = {k: v for k, v in failed.items() if v}
    print(len(results), "assets | same bytes:", same, "| failed:", bad)
    print({n: r["tris"] for n, r in results.items()})
    sys.exit(0 if same and not bad else 1)


if __name__ == "__main__":
    main()
