"""Constructions assembled part by part: new parts, ground marks with sockets, recipes and checks.

A construction is not a model that changes shape. It is a list of ordinary objects that appear one by one, each on
its own socket, in an order where every part already has something to rest on. Wilson carries the part and places it.

How it works and how it was kept compact (step by step):
1. only the missing parts are modelled here (sticks, vine line, cord, funnel cloth), with the content pack helpers;
2. every other part is an existing GLB, read back from the repository, never copied;
3. a recipe is a list of ``Step`` (part, pose, role); two pose helpers cover every case: ``at`` (stands on a point)
   and ``span`` (runs from point A to point B, with its length axis found from the mesh);
4. the ground mark of each construction is generated from the recipe and carries one SOCKET per step (where the part
   goes) and one ANCHOR_APPROACH per step (where Wilson stops), so positions live in one place only, the GLB;
5. the same mesh test gives both the validation and the dependencies: a part must touch the ground or a part placed
   before it, and the parts it touches are its ``needs``.

Example: rebuild parts, marks and recipes.json
    python generate_builds.py
"""
from __future__ import annotations

import json
import shutil
import sys
from dataclasses import dataclass, field
from math import atan2, cos, pi, radians, sin
from pathlib import Path
from random import Random

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
ASSETS: Path = ROOT.parents[1]
sys.path.insert(0, str(ROOT.parent / "content_pack"))
import common  # noqa: E402  (bpy is imported in there, before mathutils)
from common import Mesh, Matrix, Node, Vector, arc, blob, build, c, empty, lathe, leaf, merge, rope  # noqa: E402
import bpy  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

common.ROOT = c.ROOT = ROOT
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Touch tolerance (m): parts closer than this are resting on each other.
TOUCH: float = 0.025


# ---------------------------------------------------------------- new parts

def stick(length: float, radius: float, seed: str, stubs: int = 3) -> Mesh:
    """Slightly bent branch along X resting on Z = 0, with pale cut ends and broken twig stubs."""
    rng = Random(seed)
    n = 7
    path = [Vector((length * (i / (n - 1) - 0.5), rng.uniform(-0.25, 0.25) * radius,
                    radius * (1 + rng.uniform(-0.12, 0.12)))) for i in range(n)]
    body = rope(path, radius * 1.08, "mat_wood", 7, 0.82)
    for end, r in ((path[0], radius * 1.08), (path[-1], radius * 0.9)):
        body.add(rope([end - X * 0.008, end + X * 0.008], r * 0.78, "mat_wood_light", 7))
    for i in range(stubs):
        base = path[1 + i * 2 % (n - 2)]
        out = Vector((rng.uniform(-0.5, 0.5), rng.choice((-1, 1)) * 0.7, rng.uniform(0.2, 0.8))).normalized()
        body.add(rope([base, base + out * radius * 2.4], radius * 0.42, "mat_wood_dark", 5, 0.5))
    return body


def stick_fork(length: float = 1.1, radius: float = 0.034) -> Mesh:
    """Forked stick along X: sharpened foot at -X, the Y shaped head at +X (prongs spread in Y)."""
    half = length / 2
    body = rope([Vector((-half + 0.09, 0, radius)), Vector((-0.1, 0.012, radius)), Vector((half - 0.2, 0, radius))],
                radius * 1.1, "mat_wood", 7, 0.92)
    body.add(rope([Vector((-half + 0.095, 0, radius)), Vector((-half, 0, radius))], radius, "mat_wood_light", 7, 0.1))
    for s in (-1, 1):
        body.add(rope([Vector((half - 0.215, s * 0.006, radius)), Vector((half - 0.1, s * 0.058, radius)),
                       Vector((half, s * 0.075, radius))], radius * 0.8, "mat_wood", 6, 0.6))
        body.add(blob(Random(f"tip{s}"), Vector((half, s * 0.075, radius)), 0.02, 0.02, 0.02, 8, "mat_wood_light"))
    return body


def hoop(at: Vector, r: float, tube: float, u: Vector, v: Vector, turns: int = 2, mat: str = "mat_fiber_dark") -> Mesh:
    """A few turns of cord around a timber whose axis is perpendicular to (u, v)."""
    axis = u.cross(v).normalized()
    return merge(*(rope(arc(at + axis * (tube * 2.1 * (i - (turns - 1) / 2)), r, 0, 360, 10, u, v), tube, mat, 4)
                   for i in range(turns)))


def lashing(radius: float = 0.082) -> Mesh:
    """Cord wound three times around an upright timber, with the knot and its two tails towards +Y."""
    body = hoop(Vector(), radius, 0.012, X, Y, 3, "mat_fiber")
    body.add(blob(Random("knot"), Vector((0, radius + 0.012, 0)), 0.024, 0.02, 0.024, 10, "mat_fiber"))
    for s_ in (-1, 1):
        body.add(rope([Vector((s_ * 0.008, radius + 0.018, -0.008)), Vector((s_ * 0.035, radius + 0.022, -0.085))],
                      0.008, "mat_fiber", 4, 0.6))
    return body


def vine_at(x: float, span: float, sag: float) -> float:
    """Height of the vine line at x, relative to its two ends."""
    return -sag * (1 - (2 * x / span) ** 2)


def vine_line(span: float = 1.6, sag: float = 0.08) -> Mesh:
    """Taut vine between two posts: two twisted stems, a few leaves and a knot around each end."""
    rng = Random("vine_line")
    n, body = 17, Mesh()
    for k in (0, 1):
        path = []
        for i in range(n):
            x = span * (i / (n - 1) - 0.5)
            a = i * 1.5 + k * pi
            path.append(Vector((x, 0.008 * cos(a), vine_at(x, span, sag) + 0.008 * sin(a))))
        body.add(rope(path, 0.011, "mat_leaf_moss" if k else "mat_leaf", 5))
    for i in range(9):
        x = span * (rng.uniform(0.08, 0.92) - 0.5)
        base = Vector((x, 0, vine_at(x, span, sag)))
        tip = base + Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.04, 0.04), -rng.uniform(0.045, 0.08)))
        body.add(leaf([base, (base + tip) / 2, tip], (0.008, 0.038, 0.002), "mat_leaf" if i % 3 else "mat_leaf_light", 0.005, Y))
    for s in (-1, 1):
        body.add(hoop(Vector((s * span / 2, 0, -0.045)), 0.062, 0.01, X, Y))
    return body


def cord_tie(drop: float = 0.12) -> Mesh:
    """Short cord: a loop over the line and a tail that holds what hangs."""
    body = hoop(Vector((0, 0, drop)), 0.024, 0.006, Y, Z, 2)
    body.add(rope([Vector((0, 0, drop - 0.022)), Vector((0.006, 0, drop * 0.5)), Vector((0, 0, 0))], 0.007, "mat_fiber", 5))
    body.add(blob(Random("cord"), Vector((0, 0, 0.012)), 0.016, 0.016, 0.016, 8, "mat_fiber_dark"))
    return body


def sheet(rows: list[list[Vector]], thick: float, mats: list[list[str]]) -> Mesh:
    """Closed thin slab through a grid of points (``rows[j][i]``); ``mats[j][i]`` paints each cell."""
    ny, nx = len(rows), len(rows[0])
    mesh = Mesh()
    mesh.v = [p.copy() for r in rows for p in r] + [p - Z * thick for r in rows for p in r]
    back = nx * ny

    def quad(a: int, b: int, c_: int, d: int, mat: str) -> None:
        mesh.t += [[a, b, c_], [a, c_, d]]
        mesh.m += [mat, mat]

    for j in range(ny - 1):
        for i in range(nx - 1):
            a, b, d, e = j * nx + i, j * nx + i + 1, (j + 1) * nx + i, (j + 1) * nx + i + 1
            quad(a, b, e, d, mats[j][i])
            quad(back + a, back + d, back + e, back + b, mats[j][i])
    # Boundary of the grid, counter-clockwise: near row, right column, far row, left column.
    loop = ([i for i in range(nx)] + [j * nx + nx - 1 for j in range(1, ny)]
            + [(ny - 1) * nx + i for i in range(nx - 2, -1, -1)] + [j * nx for j in range(ny - 2, -1, -1)])
    rim = list(zip(loop, loop[1:]))
    for a, b in rim:
        quad(b, a, back + a, back + b, mats[0][0])
    return common.outward(mesh)


def funnel_points() -> list[Vector]:
    """The four ties of the funnel cloth (back left, back right, front left, front right), as the posts hold them."""
    return [Vector((x, y, z)) for y, z in ((-0.55, 1.20), (0.55, 0.82)) for x in (-0.62, 0.62)]


def cloth_funnel() -> Mesh:
    """Sailcloth tied at four corners, sagging to one low point near the front so rain runs into a pot."""
    bl, br, fl, fr = funnel_points()
    n, rows, mats = 9, [], []
    low_u, low_v, low_z = 0.5, 0.7, 0.62
    for j in range(n):
        v = j / (n - 1)
        row = []
        for i in range(n):
            u = i / (n - 1)
            p = bl.lerp(br, u).lerp(fl.lerp(fr, u), v)
            # Tent function: 0 on the whole rim, 1 at the drip point.
            w = min(u / low_u, (1 - u) / (1 - low_u)) * min(v / low_v, (1 - v) / (1 - low_v))
            base = bl.lerp(br, low_u).lerp(fl.lerp(fr, low_u), low_v).z
            edge = 0.05 * sin(pi * u) * (v in (0, 1)) + 0.05 * sin(pi * v) * (u in (0, 1))
            row.append(p - Z * ((base - low_z) * max(w, 0.0) ** 0.75 + edge))
        rows.append(row)
        mats.append(["mat_cloth_patch" if (i, j) in ((1, 2), (2, 2), (5, 5)) else "mat_cloth" for i in range(n - 1)])
    body = sheet(rows, 0.012, mats)
    for edge_row in (rows[0], rows[-1], [r[0] for r in rows], [r[-1] for r in rows]):
        body.add(rope([p + Z * 0.004 for p in edge_row], 0.009, "mat_fiber", 4))
    body.add(blob(Random("drip"), rows[round(low_v * (n - 1))][n // 2] - Z * 0.03, 0.02, 0.02, 0.035, 8, "mat_water"))
    return body


# Name -> (mesh, grips, attachment sockets). Each rests on Z = 0 with its origin at the footprint centre.
def new_parts() -> dict[str, list[Node]]:
    """Nodes of the parts that had no model."""
    def along_x(mesh: Mesh, length: float) -> list[Node]:
        pts = mesh.v
        mid = Vector(((max(p.x for p in pts) + min(p.x for p in pts)) / 2,
                      (max(p.y for p in pts) + min(p.y for p in pts)) / 2, min(p.z for p in pts)))
        body = mesh.moved(lambda p: p - mid)
        z = max(p.z for p in body.v) / 2
        return [Node("body", body), empty("ANCHOR_GRIP", 0, 0, z),
                empty("SOCKET_ATTACHMENT_01", -length * 0.45, 0, z), empty("SOCKET_ATTACHMENT_02", length * 0.45, 0, z)]

    return {"stick_a": along_x(stick(1.3, 0.034, "stick_a"), 1.3),
            "stick_long_a": along_x(stick(2.1, 0.042, "stick_long_a", 4), 2.1),
            "stick_short_a": along_x(stick(0.56, 0.026, "stick_short_a", 2), 0.56),
            "stick_fork_a": along_x(stick_fork(), 1.1),
            "vine_line_a": along_x(vine_line(), 1.6),
            "cord_tie_a": along_x(cord_tie(), 0.04),
            "cloth_funnel_a": along_x(cloth_funnel(), 1.24),
            # A ring: origin at its centre, not on the ground.
            "lashing_a": [Node("body", lashing()), empty("ANCHOR_GRIP", 0, 0.09, 0)]}


# ---------------------------------------------------------------- existing parts

CACHE: dict[str, tuple[list[Vector], list[list[int]]]] = {}


def glb_path(name: str) -> Path:
    """GLB of a part: this batch first, then the runtime models, then the other batches."""
    for folder in (ROOT / "glb", ASSETS / "models", ASSETS / "_inbox"):
        found = sorted(folder.rglob(f"{name}.glb"))
        if found:
            return found[0]
    raise FileNotFoundError(name)


def mesh_of(name: str) -> tuple[list[Vector], list[list[int]]]:
    """World vertices and triangles of a part's GLB, in Blender axes (Z up)."""
    if name not in CACHE:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(glb_path(name)))
        bpy.context.view_layer.update()
        verts: list[Vector] = []
        tris: list[list[int]] = []
        for o in bpy.context.scene.objects:
            if o.type != "MESH":
                continue
            o.data.calc_loop_triangles()
            base = len(verts)
            verts += [o.matrix_world @ v.co for v in o.data.vertices]
            tris += [[base + i for i in t.vertices] for t in o.data.loop_triangles]
        CACHE[name] = (verts, tris)
    return CACHE[name]


# ---------------------------------------------------------------- recipes

@dataclass
class Step:
    """One placement: which part, where (position, rotation, scale) and in which role."""

    part: str
    pos: Vector
    rot: Matrix = field(default_factory=lambda: Matrix.Identity(3))
    role: str = "BASE"
    label: str = ""
    scale: float = 1.0
    slot: str = ""
    extra: tuple[str, ...] = ()

    def points(self, part: str | None = None) -> list[Vector]:
        """Vertices of the placed part (or of one of its companions)."""
        return [self.pos + self.rot @ (p * self.scale) for p in mesh_of(part or self.part)[0]]


def yaw(deg: float) -> Matrix:
    """Turn around the vertical axis."""
    return Matrix.Rotation(radians(deg), 3, "Z")


def bounds(pts: list[Vector]) -> tuple[Vector, Vector]:
    """Lowest and highest corner of a point cloud."""
    return (Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)]))


def at(part: str, x: float, y: float, z: float = 0.0, turn: float = 0.0, **kw: object) -> Step:
    """Part standing with its origin on a point."""
    return Step(part, Vector((x, y, z)), yaw(turn), **kw)


def span(part: str, a: Vector, b: Vector, **kw: object) -> Step:
    """Part whose length axis runs from ``a`` towards ``b``, centred between them; ``a`` is its -X end."""
    low, high = bounds(mesh_of(part)[0])
    long_y = high.y - low.y > high.x - low.x
    mid = (low + high) / 2
    ex = (b - a).normalized()
    side = Z.cross(ex)
    ey = side.normalized() if side.length > 1e-4 else Y
    rot = Matrix((ex, ey, ex.cross(ey))).transposed()
    if long_y:
        rot = rot @ yaw(-90)
    scale = float(kw.get("scale", 1.0))
    return Step(part, (a + b) / 2 - rot @ (mid * scale), rot, **kw)


def upright(part: str, x: float, y: float, foot: float, turn: float = 0.0, **kw: object) -> Step:
    """Timber driven into the ground: its -X end at height ``foot`` (negative = sunk), +X pointing up."""
    low, high = bounds(mesh_of(part)[0])
    axis = Vector((low.x, (low.y + high.y) / 2, (low.z + high.z) / 2))
    rot = yaw(turn) @ Matrix.Rotation(radians(-90), 3, "Y")
    return Step(part, Vector((x, y, foot)) - rot @ axis, rot, **kw)


def mounds(spots: list[tuple[float, float]], scale: float, label: str = "Abrir o buraco") -> list[Step]:
    """Earth mounds that will hold the uprights."""
    return [at("post_mound_a", x, y, turn=70 * i, scale=scale, label=label) for i, (x, y) in enumerate(spots)]


def drying_rack() -> list[Step]:
    """Two forked posts, a brace, a vine line and fish hung to dry."""
    spots = [(-0.8, 0.0), (0.8, 0.0)]
    steps = mounds(spots, 1.6)
    steps += [upright("post_wood", x, y, -0.25, 3 * (1 - 2 * i), role="SUPPORT", label="Fincar a forquilha", slot=s)
              for i, ((x, y), s) in enumerate(zip(spots, ("rack_leg_a", "rack_leg_b")))]
    steps.append(span("stick_long_a", Vector((-0.95, 0.09, 0.34)), Vector((0.95, 0.09, 0.34)), role="SUPPORT",
                      label="Travar com um graveto longo"))
    # The vine's origin is its lowest point: put its ends at fork height.
    low, high = bounds(mesh_of("vine_line_a")[0])
    ends = 1.235
    steps.append(at("vine_line_a", 0, 0, ends - (high.z - 0.011 - low.z), role="BINDING",
                    label="Esticar o cipó", slot="rack_line"))
    steps += [at("lashing_a", x, 0.015, 0.34, role="BINDING", label="Amarrar a trava") for x in (-0.8, 0.8)]
    for i, x in enumerate((-0.42, 0.02, 0.44)):
        line = ends + vine_at(x, 1.6, 0.08)
        fish = span("fish_food_small_medium", Vector((x, 0, line - 0.44)), Vector((x, 0, line - 0.1)), role="FOOD",
                    label="Pendurar um peixe")
        tie_low, _ = bounds(mesh_of("cord_tie_a")[0])
        fish.extra = (f"cord_tie_a:{x}:{0.0}:{line - 0.12 - tie_low.z}",)
        steps.append(fish)
    return steps


def lay(part: str, centre: Vector, along: Vector, up: Vector, **kw: object) -> Step:
    """Flat part on a slope: its X axis on ``along``, its Y axis towards ``up``, its underside resting on ``centre``."""
    ex = along.normalized()
    ez = ex.cross(up).normalized()
    ez = ez if ez.z > 0 else -ez
    ey = ez.cross(ex)
    rot = Matrix((ex, ey, ez)).transposed()
    low, high = bounds(mesh_of(part)[0])
    mid = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    return Step(part, centre - rot @ (mid * float(kw.get("scale", 1.0))), rot, **kw)


# Hut: half width at the ground, height where the rafters cross, half length. Sized for Wilson (1.8 m) to crouch in
# and lie down (1.8 x 0.9 m) with room to spare.
HUT_W, HUT_H, HUT_L = 1.45, 1.70, 1.25


def hut() -> list[Step]:
    """A frame hut with a clear doorway: crossed rafter pairs carry the ridge, then rafters, battens, thatch, bed."""
    ends = (HUT_L - 0.06, -(HUT_L - 0.06))
    slopes = []
    for side in (-1, 1):
        foot, apex = Vector((side * HUT_W, 0, 0.02)), Vector((0, 0, HUT_H))
        up = (apex - foot).normalized()
        slopes.append((side, foot, up, Vector((side * up.z, 0, abs(up.x))).normalized(), (apex - foot).length + 0.24))
    steps = mounds([(side * HUT_W, y) for y in ends for side in (-1, 1)], 1.2, "Abrir o apoio no chão")

    def rafter(y: float, slope: tuple, **kw: object) -> Step:
        """One rafter; the two of a pair are a little apart in Y so they cross instead of colliding."""
        side, foot, up, _, length = slope
        at_y = foot + Y * (y + 0.048 * side)
        return span("stick_long_a", at_y, at_y + up * length, role="SUPPORT", scale=length / 2.1, **kw)

    slots = iter(("shelter_post_a", "shelter_post_b", "", ""))
    for y, where in zip(ends, ("da frente", "de trás")):
        steps += [rafter(y, slope, label=f"Armar a tesoura {where}", slot=next(slots)) for slope in slopes]
    # The cord wraps each crossing: its ring lies in the XZ plane.
    across = Matrix.Rotation(radians(90), 3, "X")
    steps += [Step("lashing_a", Vector((0, y, HUT_H)), across, "BINDING", "Amarrar o cruzamento", 1.15,
                   "shelter_tie" if y > 0 else "") for y in ends]
    reach = HUT_L + 0.2
    steps.append(span("stick_long_a", Vector((0, -reach, HUT_H + 0.085)), Vector((0, reach, HUT_H + 0.085)),
                      role="SUPPORT", scale=2 * reach / 2.1, label="Apoiar a cumeeira no cruzamento"))
    steps += [rafter(0.0, slope, label="Deitar um caibro do meio") for slope in slopes]
    for side, foot, up, normal, _ in slopes:
        steps += [span("stick_long_a", foot + up * s + normal * 0.072 - Y * HUT_L, foot + up * s + normal * 0.072 + Y * HUT_L,
                       role="SUPPORT", scale=2 * HUT_L / 2.1, label="Atravessar uma ripa") for s in (0.55, 1.4)]
    # Thatch from the bottom row up, each row overlapping the one below, like real roofing. Bigger panels keep the
    # number of pieces the same as the roof grows.
    first = True
    for row, s in enumerate((0.48, 1.28)):
        for side, foot, up, normal, _ in slopes:
            for col, y in enumerate((-HUT_L / 2, HUT_L / 2)):
                centre = foot + up * s + normal * (0.112 + 0.032 * row) + Y * y
                steps.append(lay("thatch_panel_a" if (row + col) % 2 == 0 else "thatch_panel_b", centre, Y * side, up,
                                 role="COVER", scale=HUT_L, label="Cobrir com palha (de baixo para cima)",
                                 slot="shelter_roof" if first else ""))
                first = False
    for side, foot, up, normal, _ in slopes:
        steps += [lay("palm_frond_a", foot + up * 1.87 + normal * 0.215 + Y * y, Y * (1 if y < 0 else -1), up, role="COVER",
                      scale=HUT_L, label="Fechar a cumeeira com folhas") for y in (-HUT_L / 2, HUT_L / 2)]
    steps.append(at("sleeping_mat", 0.0, -0.18, 0.0, 90, role="SURFACE", label="Estender a esteira"))
    return steps


def campfire() -> list[Step]:
    """Stone ring, tinder, a cone of kindling, two forked sticks, a spit with fish and a stump to sit on."""
    steps = [at("round_stone_a" if i % 2 else "round_stone_b", 0.40 * cos(i * pi / 4 + 0.39), 0.40 * sin(i * pi / 4 + 0.39),
                turn=57 * i, role="BASE", scale=0.85 if i % 2 else 0.68, label="Colocar uma pedra do círculo")
             for i in range(8)]
    steps.append(at("coir_tuft", 0, 0, role="FUEL", label="Pôr a isca de fibra"))
    steps += [span("stick_short_a", Vector((0.27 * cos(a), 0.27 * sin(a), 0.026)), Vector((-0.07 * cos(a), -0.07 * sin(a), 0.33)),
                   role="FUEL", label="Armar a lenha em cone") for a in (radians(d) for d in (25, 115, 205, 295))]
    spots = [(-0.66, 0.0), (0.66, 0.0)]
    steps += mounds(spots, 1.1)
    steps += [upright("stick_fork_a", x, y, -0.3, role="SUPPORT", label="Fincar a forquilha") for x, y in spots]
    steps.append(span("stick_a", Vector((-0.66, 0, 0.66)), Vector((0.66, 0, 0.66)), role="SUPPORT", label="Apoiar o espeto"))
    for x in (-0.14, 0.17):
        steps.append(span("fish_food_small_medium", Vector((x, -0.17, 0.66)), Vector((x, 0.17, 0.66)), role="FOOD",
                          label="Espetar um peixe"))
    steps.append(at("chopping_block", -1.25, -0.6, turn=20, role="SEAT", label="Trazer um toco para sentar"))
    return steps


def rain_catch() -> list[Step]:
    """Tall posts behind, short forks in front, rails, a funnel cloth and a clay pot under the drip."""
    bl, br, fl, fr = funnel_points()
    spots = [(p.x, p.y) for p in (bl, br, fl, fr)]
    steps = mounds(spots, 1.4)
    steps += [upright("post_wood", p.x, p.y, -0.27, role="SUPPORT", label="Fincar o poste alto (atrás)",
                      slot="collector_post" if p.x < 0 else "") for p in (bl, br)]
    steps += [upright("stick_fork_a", p.x, p.y, -0.16, role="SUPPORT", label="Fincar o poste baixo (frente)")
              for p in (fl, fr)]
    # Side rails run from the tall fork down to the short one; they keep the four posts together.
    steps += [span("stick_long_a", Vector((x, -0.66, 1.205)), Vector((x, 0.68, 0.775)), role="SUPPORT",
                   label="Apoiar uma vara lateral") for x in (-0.62, 0.62)]
    low, _ = bounds(mesh_of("cloth_funnel_a")[0])
    pts = cloth_funnel().v
    a, b = bounds(pts)
    steps.append(at("cloth_funnel_a", (a.x + b.x) / 2, (a.y + b.y) / 2, a.z + 0.035, role="COVER",
                    label="Estender o pano em funil", slot="collector_funnel"))
    steps += [at("lashing_a", p.x, p.y, p.z - 0.05, role="BINDING", scale=s_, label="Amarrar um canto")
              for p, s_ in ((bl, 0.95), (br, 0.95), (fl, 0.55), (fr, 0.55))]
    drip_y = (fl.y - bl.y) * 0.7 + bl.y
    steps.append(at("clay_pot", 0.0, drip_y, turn=35, role="VESSEL", label="Pôr o pote embaixo da goteira",
                    slot="collector_vessel"))
    return steps


# ---------------------------------------------------------------- ground marks

def scratch(rng: Random, a: Vector, b: Vector) -> Mesh:
    """Line scratched in the sand, broken and a bit crooked."""
    out = Mesh()
    n = max(2, int((b - a).length / 0.22))
    for i in range(n):
        p, q = a.lerp(b, i / n), a.lerp(b, (i + 0.78) / n)
        wig = Vector((rng.uniform(-0.015, 0.015), rng.uniform(-0.015, 0.015), 0))
        out.add(rope([p + Z * 0.006, (p + q) / 2 + wig + Z * 0.01, q + Z * 0.006], 0.016, "mat_sand_dark", 4, 0.7))
    return out


def mark(seed: str, outline: list[tuple[float, float]], spots: list[tuple[float, float]], closed: bool = True) -> Mesh:
    """Construction mark: scratched outline and a ring of small pebbles where something will be driven in."""
    rng = Random(seed)
    pts = [Vector((x, y, 0)) for x, y in outline]
    body = merge(*(scratch(rng, a, b) for a, b in zip(pts, pts[1:] + (pts[:1] if closed else []))))
    for x, y in spots:
        for i in range(5):
            a = i * 2 * pi / 5 + rng.uniform(-0.2, 0.2)
            body.add(blob(rng, Vector((x + 0.2 * cos(a), y + 0.2 * sin(a), 0.012)), 0.028, 0.024, 0.018, 9,
                          "mat_stone" if i % 2 else "mat_stone_dark", 0.2, -0.5))
    return body


def ring_points(r: float, n: int = 14) -> list[tuple[float, float]]:
    """Points of a circle."""
    return [(r * cos(i * 2 * pi / n), r * sin(i * 2 * pi / n)) for i in range(n)]


def rect(hx: float, hy: float) -> list[tuple[float, float]]:
    """Corners of a rectangle around the origin."""
    return [(-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy)]


# Id -> (recipe, work of content/catalogue.json it could dress, Portuguese title, mark).
BUILDS: dict[str, tuple] = {
    "drying_rack": (drying_rack, "food_rack", "Varal de secagem",
                    lambda: mark("rack", rect(1.05, 0.4), [(-0.8, 0), (0.8, 0)])),
    "campfire": (campfire, "", "Fogueira com espeto", lambda: mark("fire", ring_points(0.56), [(-0.6, 0), (0.6, 0)])),
    "rain_catch": (rain_catch, "rain_catch", "Coletor de chuva",
                   lambda: mark("rain", rect(0.82, 0.75), [(-0.62, -0.55), (0.62, -0.55), (-0.62, 0.55), (0.62, 0.55)])),
    "hut": (hut, "rain_shelter", "Cabana de palha",
            lambda: mark("hut", rect(HUT_W + 0.22, HUT_L + 0.2),
                         [(x, y) for x in (-HUT_W, HUT_W) for y in (-(HUT_L - 0.06), HUT_L - 0.06)])),
}


# ---------------------------------------------------------------- checks and export

def companions(step: Step) -> list[tuple[str, Step]]:
    """The step's part and the small ones placed with it (``name:x:y:z``)."""
    out = [(step.part, step)]
    for item in step.extra:
        name, x, y, z = item.split(":")
        out.append((name, at(name, float(x), float(y), float(z))))
    return out


def tree_of(step: Step) -> tuple[BVHTree, list[Vector]]:
    """Collision tree and vertices of everything a step places."""
    verts: list[Vector] = []
    tris: list[list[int]] = []
    for name, s in companions(step):
        base = len(verts)
        verts += s.points(name)
        tris += [[base + i for i in t] for t in mesh_of(name)[1]]
    return BVHTree.FromPolygons(verts, tris), verts


def touches(a: tuple[BVHTree, list[Vector]], b: tuple[BVHTree, list[Vector]]) -> bool:
    """Whether two placed parts intersect or come within ``TOUCH`` of each other."""
    if a[0].overlap(b[0]):
        return True
    return any(one[0].find_nearest(p, TOUCH)[0] is not None for one, other in ((a, b), (b, a)) for p in other[1])


def approach(step: Step, low: Vector, high: Vector) -> Vector:
    """Ground point where Wilson stops: just outside the finished footprint, on the closest side that keeps the
    front (+Y, the viewer) clear: behind it, or to a side."""
    l, h = bounds(step.points())
    x, y = (l.x + h.x) / 2, (l.y + h.y) / 2
    sides = [(Vector((x, low.y - 0.3, 0)), y - low.y), (Vector((high.x + 0.3, y, 0)), high.x - x),
             (Vector((low.x - 0.3, y, 0)), x - low.x + 0.4)]
    return min(sides, key=lambda s: s[1])[0]


def main() -> None:
    """Export the new parts, then each construction: validate order and support, write its mark and recipe."""
    for folder in ("glb", "blend"):
        (ROOT / folder).mkdir(exist_ok=True)
    for name, nodes in new_parts().items():
        assert all(c.closed_and_outward(n.mesh) for n in nodes if n.mesh), f"{name} has an open shell"
        c.export(name, nodes)
    recipes: dict[str, dict] = {}
    problems: list[str] = []
    for key, (recipe, work, title, ground) in BUILDS.items():
        steps = recipe()
        site = f"site_{key}"
        body = ground()
        placed: list[tuple[BVHTree, list[Vector]]] = []
        nodes = [Node("body", body)]
        rows: list[dict] = []
        # Footprint of the finished construction (seats and other loose things aside).
        low, high = bounds([p for s in steps if s.role != "SEAT" for p in s.points()])
        count: dict[str, int] = {}
        for i, step in enumerate(steps, 1):
            here = tree_of(step)
            needs = [j + 1 for j, other in enumerate(placed) if touches(here, other)]
            lowest = bounds(here[1])[0].z
            grounded = lowest <= TOUCH
            if not (grounded or needs):
                problems.append(f"{key} step {i} ({step.part}) floats at z={lowest:.2f}")
            count[step.role] = count.get(step.role, 0) + 1
            socket, stand = f"SOCKET_{step.role}_{count[step.role]:02d}", approach(step, low, high)
            nodes += [empty(socket, *step.pos, step.rot), empty(f"ANCHOR_APPROACH_{i:02d}", *stand)]
            row = {"step": i, "part": step.part, "socket": socket, "approach": f"ANCHOR_APPROACH_{i:02d}",
                   "needs": needs, "label": step.label}
            row |= {"scale": step.scale} if step.scale != 1 else {}
            row |= {"slot": step.slot} if step.slot else {}
            if step.extra:
                extras = []
                for n, (name, s) in enumerate(companions(step)[1:], 1):
                    nodes.append(empty(f"SOCKET_{step.role}_{count[step.role]:02d}_{n}", *s.pos, s.rot))
                    extras.append({"part": name, "socket": nodes[-1].name})
                row["with"] = extras
            rows.append(row)
            placed.append(here)
        c.export(site, nodes)
        recipes[key] = {"title": title, "site": site, "work": work, "steps": rows}
        print(f"{key}: {len(rows)} steps, {sum(not r['needs'] for r in rows)} rest on the ground alone")
    (ROOT / "recipes.json").write_text(json.dumps(recipes, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    # Runtime copies: assets/_inbox is hidden from Godot, the engine only imports what is under assets/models.
    runtime = ASSETS / "models" / "drafts" / "builds"
    runtime.mkdir(parents=True, exist_ok=True)
    for path in (*sorted((ROOT / "glb").glob("*.glb")), ROOT / "recipes.json"):
        shutil.copy2(path, runtime / path.name)
    print("PROBLEMS:", *problems or ["none"], sep="\n  ")


if __name__ == "__main__":
    main()
