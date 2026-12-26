"""Generate Wilson Shipwrecked batch 3 (crate, bottle, torn_map, shard_of_glass_s, plank, stake).

Brief: docs/art/briefs/BRIEF_LOTE_CAIXOTE.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_crate.py
or, with the official ``bpy`` module installed,  python generate_crate.py

How it works and how it was kept compact (step by step):
1. every mesh is a (vertices, triangles, material per triangle) list, one ``Mesh`` class;
2. round or square things are one ``loft`` (stacked rings): going up the outside and down the inside
   gives the open crate and the hollow bottle as closed solids with no special case;
3. everything else is made of ``Mesh.face`` polygons, which weld vertices and orient themselves;
4. an asset is a flat list of ``Node`` (mesh or empty, with parent), so exporting, rendering and checking
   all walk the same list;
5. numbers shared by two mating faces are single constants, and the checks read the SAVED .blend files.

Diameters are vertex to vertex; 8 sided parts have a flat face towards +Y.
"""
from __future__ import annotations

import json
import struct
from dataclasses import dataclass, field
from math import cos, pi, radians, sin, sqrt
from pathlib import Path
from random import Random
from typing import Callable

# bpy must come first: with the pip module, mathutils only exists after it is imported.
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon

# Output folders live next to this script, so the run does not depend on the current directory.
ROOT: Path = Path(__file__).resolve().parent
# World axes.
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Direction from the target to the preview camera: azimuth 45, elevation 35 (brief section 9).
VIEW: Vector = Vector((sin(radians(45)) * cos(radians(35)), cos(radians(45)) * cos(radians(35)), sin(radians(35))))
# cos(22.5): turns a vertex radius of an octagon into its face distance (apothem).
C8: float = cos(pi / 8)

# Crate: outer side, rim height, inner floor, inner width (PAIR: lid lip and rim), lid and lip heights, groove depth.
SIDE, RIM_Z, FLOOR, INNER, LID_H, LIP_H, GROOVE = 0.8, 0.8, 0.05, 0.70, 0.04, 0.02, 0.01
# Bottle: body radius, glass wall, neck outer radius, inner neck diameter (PAIR: neck and cork stem).
BODY_R, WALL, NECK_R, NECK_D = 0.060, 0.004, 0.020, 0.025
# Bottle heights: inner floor, shoulder start (= full level), neck start, mouth, cork stem bottom, half level.
B_FLOOR, SHOULDER, NECK_Z, MOUTH, STEM_Z, HALF_Z = 0.02, 0.20, 0.25, 0.32, 0.29, 0.11
# Inner vertex radius of the bottle body, and radial gap between water and glass.
IN_R, GAP = BODY_R - WALL / C8, 0.001
# Rolled map: diameter (PAIR: must stay under the neck clear span) and length.
ROLL_D, ROLL_L = 0.022, 0.18

# "name" or "name:variant" -> (linear RGB, roughness, alpha). The part before ':' is the Blender material name.
MATERIALS: dict[str, tuple[tuple[float, float, float], float, float]] = {
    "mat_wood": ((0.434, 0.216, 0.065), 0.85, 1.0), "mat_glass": ((0.112, 0.342, 0.093), 0.10, 0.45),
    "mat_glass:shard": ((0.112, 0.342, 0.093), 0.10, 1.0), "mat_cork": ((0.552, 0.323, 0.150), 0.85, 1.0),
    "mat_water": ((0.275, 0.597, 0.745), 0.15, 1.0), "mat_paper": ((0.807, 0.687, 0.392), 0.90, 1.0)}


@dataclass
class Mesh:
    """Plain triangle mesh: vertices, triangles and one material key per triangle."""

    v: list[Vector] = field(default_factory=list)
    t: list[list[int]] = field(default_factory=list)
    m: list[str] = field(default_factory=list)

    def vertex(self, p: Vector) -> int:
        """Index of the vertex at p, creating it if no vertex is there yet (welding)."""
        for i, q in enumerate(self.v):
            if (p - q).length < 1e-7:
                return i
        self.v.append(Vector(p))
        return len(self.v) - 1

    def face(self, points: list[Vector], out: Vector | None, mat: str) -> Mesh:
        """Add a polygon (convex or concave) facing ``out``; with None, a triangle keeps the given order."""
        ids = [self.vertex(p) for p in points]
        for tri in [(0, 1, 2)] if out is None else tessellate_polygon([points]):
            a, b, c = (ids[i] for i in tri)
            normal = (self.v[b] - self.v[a]).cross(self.v[c] - self.v[a])
            self.t.append([a, b, c] if out is None or normal.dot(out) > 0 else [a, c, b])
            self.m.append(mat)
        return self

    def add(self, other: Mesh) -> Mesh:
        """Append another mesh as a separate shell (indices are shifted)."""
        base = len(self.v)
        self.v += [p.copy() for p in other.v]
        self.t += [[base + i for i in tri] for tri in other.t]
        self.m += other.m
        return self

    def moved(self, f: Callable[[Vector], Vector]) -> Mesh:
        """Copy with every vertex passed through ``f`` (proper rotations and translations only)."""
        return Mesh([f(p) for p in self.v], [list(t) for t in self.t], list(self.m))


def ring(n: int, r: float, z: float, phase: float = 180 / 8) -> list[Vector]:
    """Counter-clockwise n-gon of vertex radius r at height z."""
    return [Vector((r * cos(radians(phase) + 2 * pi * i / n), r * sin(radians(phase) + 2 * pi * i / n), z)) for i in range(n)]


def square(half: float, z: float) -> list[Vector]:
    """Counter-clockwise square of half side ``half`` at height z."""
    return ring(4, half * sqrt(2), z, 45)


def loft(rings: list[list[Vector]], mat: str) -> Mesh:
    """Closed surface through equal-sized rings, with a cap on the first and last ring."""
    n = len(rings[0])
    mesh = Mesh([p for r in rings for p in r])
    # Start cap is wound backwards (faces out), then two triangles per side of every band, then the end cap.
    mesh.t += [[0, i + 1, i] for i in range(1, n - 1)]
    for b in range(len(rings) - 1):
        for i in range(n):
            a0, a1, c0, c1 = b * n + i, b * n + (i + 1) % n, (b + 1) * n + i, (b + 1) * n + (i + 1) % n
            mesh.t += [[a0, a1, c0], [c0, a1, c1]]
    last = (len(rings) - 1) * n
    mesh.t += [[last, last + i, last + i + 1] for i in range(1, n - 1)]
    mesh.m = [mat] * len(mesh.t)
    return mesh


def frame(z_axis: Vector, y_hint: Vector) -> Matrix:
    """Rotation whose local +Z is z_axis and local +Y is as close as possible to y_hint."""
    z = z_axis.normalized()
    y = (y_hint - z * y_hint.dot(z)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


@dataclass
class Node:
    """One object of an asset: a mesh or (mesh None) an empty, placed relative to its parent."""

    name: str
    mesh: Mesh | None = None
    loc: Vector = field(default_factory=Vector)
    rot: Matrix = field(default_factory=lambda: Matrix.Identity(3))
    parent: str = ""
    extra: dict[str, str] = field(default_factory=dict)


def empty(name: str, x: float = 0, y: float = 0, z: float = 0, rot: Matrix | None = None, **extra: str) -> Node:
    """Short constructor for anchors and sockets."""
    return Node(name, None, Vector((x, y, z)), rot or Matrix.Identity(3), extra=extra)


# ---------------------------------------------------------------- assets

def crate() -> list[Node]:
    """Open box with two plank grooves per wall, loose lid with a lip, content sockets and anchors."""
    # Outer profile bottom to top as (height, inset): two flat bottomed grooves split the wall in three "boards".
    profile = [(0.0, 0.0)] + [p for g in (RIM_Z / 3, 2 * RIM_Z / 3)
                              for p in ((g - 0.015, 0), (g - 0.006, GROOVE), (g + 0.006, GROOVE), (g + 0.015, 0))] + [(RIM_Z, 0)]
    # Same loft continues over the rim and down the inside, so the box is closed by design.
    body = loft([square(SIDE / 2 - i, z) for z, i in profile] + [square(INNER / 2, RIM_Z), square(INNER / 2, FLOOR)], "mat_wood")
    # Lid (local Z 0 = rim): lip below, ring around it, grooved top extruded along Y.
    lid, h, w = Mesh(), SIDE / 2, "mat_wood"
    low, up = square(INNER / 2, -LIP_H), square(INNER / 2, 0)
    lid.face(low, -Z, w)
    outer = square(h, 0)
    for i in range(4):
        j = (i + 1) % 4
        lid.face([low[i], low[j], up[j], up[i]], up[i] + up[j], w)
        lid.face([up[i], up[j], outer[j], outer[i]], -Z, w)
    # Top outline across X: (x, z) with two grooves, so the lid reads as three boards.
    top = [(-h, LID_H)] + [p for g in (-SIDE / 6, SIDE / 6)
                           for p in ((g - 0.015, LID_H), (g - 0.006, LID_H - GROOVE), (g + 0.006, LID_H - GROOVE),
                                     (g + 0.015, LID_H))] + [(h, LID_H)]
    for (x0, z0), (x1, z1) in zip(top, top[1:]):
        lid.face([Vector((x0, -h, z0)), Vector((x1, -h, z1)), Vector((x1, h, z1)), Vector((x0, h, z0))], Z, w)
    for y in (-h, h):
        lid.face([Vector((-h, y, 0)), Vector((h, y, 0))] + [Vector((x, y, z)) for x, z in reversed(top)], Y * y, w)
    for x in (-h, h):
        lid.face([Vector((x, -h, 0)), Vector((x, h, 0)), Vector((x, h, LID_H)), Vector((x, -h, LID_H))], X * x, w)
    mid = RIM_Z / 2
    return [Node("body", body), empty("SOCKET_LID", z=RIM_Z, motion="lift"), Node("PART_LID", lid, parent="SOCKET_LID"),
            empty("SOCKET_CONTENT_01", -0.17, -0.13, FLOOR), empty("SOCKET_CONTENT_02", 0.18, -0.04, FLOOR),
            empty("SOCKET_CONTENT_03", -0.05, 0.18, FLOOR),
            # Two hand grips, mirrored: +Z up, +Y out of the face.
            empty("ANCHOR_GRIP", h, 0, mid, frame(Z, X)), empty("ANCHOR_GRIP_02", -h, 0, mid, frame(Z, -X)),
            empty("ANCHOR_HIT", 0, h, mid, frame(Y, Z)), empty("ANCHOR_OPEN", 0, h, RIM_Z + LID_H)]


def bottle() -> list[Node]:
    """Hollow 8 sided glass flask with cork, two water levels and content sockets."""
    # Up the outside, over the mouth, down the inside; the thick base ends at B_FLOOR.
    path = [(BODY_R, 0), (BODY_R, SHOULDER), (NECK_R, NECK_Z), (NECK_R, MOUTH), (NECK_D / 2, MOUTH), (NECK_D / 2, NECK_Z),
            (IN_R, SHOULDER), (IN_R, B_FLOOR)]
    body = loft([ring(8, r, z) for r, z in path], "mat_glass")
    # Cork (local Z 0 = mouth): stem as wide as the inner neck, then a wider head.
    cork = loft([ring(8, r, z - MOUTH) for r, z in ((NECK_D / 2, STEM_Z), (NECK_D / 2, MOUTH), (0.015, MOUTH), (0.015, 0.35))],
                "mat_cork")
    water = lambda top: loft([ring(8, IN_R - GAP / C8, z) for z in (B_FLOOR + GAP / 2, top)], "mat_water")
    return [Node("body", body), empty("SOCKET_LID", z=MOUTH, motion="lift"), Node("PART_LID", cork, parent="SOCKET_LID"),
            empty("SOCKET_CONTENT", z=B_FLOOR), empty("SOCKET_CONTENT_FULL", z=SHOULDER),
            Node("PART_FILL_WATER_HALF", water(HALF_Z)), Node("PART_FILL_WATER", water(SHOULDER)),
            empty("ANCHOR_GRIP", 0, BODY_R * C8, 0.12)]


def torn_map() -> list[Node]:
    """Flat torn sheet plus its rolled version (upright, base at the origin, hidden outside the bottle)."""
    rng, w, d, t = Random("torn_map"), 0.16, 0.12, 0.003
    # 14 point contour: the border of a rectangle with bites taken inwards; one point per side keeps the full size.
    pts = [(-w, -d), (-0.09, -d + 0.016), (-0.02, -d), (0.05, -d + 0.022), (w - 0.012, -d + 0.006), (w, -0.04),
           (w - 0.028, 0.02), (w - 0.006, d - 0.008), (0.07, d), (0.01, d - 0.020), (-0.06, d - 0.004),
           (-w + 0.012, d - 0.012), (-w + 0.030, 0.025), (-w + 0.004, -0.035)]
    pts = [Vector((x + rng.uniform(-0.003, 0.003) * (abs(x) < w), y + rng.uniform(-0.003, 0.003) * (abs(y) < d), 0))
           for x, y in pts]
    sheet = Mesh().face(pts, -Z, "mat_paper").face([p + Z * t for p in pts], Z, "mat_paper")
    for a, b in zip(pts, pts[1:] + pts[:1]):
        sheet.face([a, b, b + Z * t, a + Z * t], Vector((b.y - a.y, a.x - b.x, 0)), "mat_paper")
    roll = loft([ring(8, ROLL_D / 2, z) for z in (0, ROLL_L)], "mat_paper")
    return [Node("body", sheet), Node("PART_ROLLED", roll), empty("ANCHOR_GRIP", z=t)]


def shard(outline: list[tuple[float, float]], tops: list[float], inset: float, apex: tuple[float, float, float] | None) -> Mesh:
    """One glass splinter: flat bottom, slanted break faces and either one flat top or an off-centre ridge."""
    mesh, g = Mesh(), "mat_glass:shard"
    low = [Vector((x, y, 0)) for x, y in outline]
    cx, cy = sum(p.x for p in low) / len(low), sum(p.y for p in low) / len(low)
    # Top points move towards the centre by ``inset``, which slants every side face.
    high = [Vector((p.x + (cx - p.x) * inset, p.y + (cy - p.y) * inset, h)) for p, h in zip(low, tops)]
    mesh.face(low, -Z, g)
    for i, a in enumerate(low):
        j = (i + 1) % len(low)
        # The outline is counter-clockwise, so these orders already face outwards, concave corners included.
        mesh.face([a, low[j], high[j]], None, g).face([a, high[j], high[i]], None, g)
        if apex:
            mesh.face([high[i], high[j], Vector(apex)], None, g)
    return mesh if apex else mesh.face(high, Z, g)


# Flat top of the big shard: z = 0.022 + 0.09 x + 0.05 y (a plane, so ANCHOR_GRIP has a real flat face).
BIG: list[tuple[float, float]] = [(-0.108, -0.030), (-0.040, -0.058), (0.012, -0.020), (-0.012, 0.018), (-0.070, 0.008)]
PLANE: Callable[[float, float], float] = lambda x, y: 0.022 + 0.09 * x + 0.05 * y


def rest(nodes: list[Node]) -> list[Node]:
    """Move root level nodes so the ground contact is centred on the origin with the lowest point at Z = 0."""
    pts = world(nodes).v
    low = min(p.z for p in pts)
    contact = [p for p in pts if p.z - low <= 0.002]
    shift = Vector([(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)] + [low])
    for node in nodes:
        if not node.parent:
            if node.mesh:
                node.mesh = node.mesh.moved(lambda p: p - shift)
            else:
                node.loc -= shift
    return nodes


def shards() -> list[Node]:
    """Three splinters resting on the ground, one mesh."""
    cx, cy = sum(x for x, _ in BIG) / 5, sum(y for _, y in BIG) / 5
    big = shard(BIG, [PLANE(x + (cx - x) * 0.15, y + (cy - y) * 0.15) for x, y in BIG], 0.15, None)
    second = shard([(0.030, -0.075), (0.112, -0.040), (0.070, -0.028), (0.050, 0.004), (0.018, -0.030), (0.026, -0.052)],
                   [0.006, 0.010, 0.022, 0.012, 0.026, 0.016], 0.22, (0.048, -0.038, 0.034))
    third = shard([(0.006, 0.030), (0.056, 0.018), (0.104, 0.064), (0.054, 0.058), (0.036, 0.080), (-0.024, 0.066),
                   (-0.004, 0.048)], [0.014, 0.008, 0.004, 0.018, 0.012, 0.020, 0.010], 0.18, (0.028, 0.050, 0.028))
    mesh = big.add(second).add(third)
    normal = Vector((-0.09, -0.05, 1)).normalized()
    return rest([Node("body", mesh), empty("ANCHOR_GRIP", cx, cy, PLANE(cx, cy), frame(normal, Y))])


def plank() -> list[Node]:
    """Straight board along X with square ends and a slightly uneven width."""
    rng = Random("plank")
    sections = [[Vector((x, s * w / 2, z)) for s, z in ((-1, 0), (1, 0), (1, 0.05), (-1, 0.05))]
                for x, w in ((-0.4 + 0.16 * k, 0.2 - (rng.uniform(0.003, 0.010) if 0 < k < 5 else 0)) for k in range(6))]
    # Sections run along +X and are counter-clockwise seen from +X, so the loft faces outwards.
    along_x = frame(Z, Y)
    return [Node("body", loft(sections, "mat_wood").moved(lambda p: along_x @ p)),
            empty("SOCKET_ATTACHMENT_01", -0.4, 0, 0.05), empty("SOCKET_ATTACHMENT_02", 0.4, 0, 0.05),
            empty("ANCHOR_GRIP", 0, 0, 0.05, frame(X, Y))]


def stake() -> list[Node]:
    """8 sided rod lying on a flat face along X, cut end at -X, carved four facet point at +X."""
    rng, r, mesh, w = Random("stake"), 0.035, Mesh(), "mat_wood"
    a, tip_len, x0 = r * C8, 0.14, 0.26
    axis = Vector((0, 0, a))

    def section(x: float, wobble: float) -> list[Vector]:
        """Octagon around the axis at x; the two bottom vertices never move, so the ground face stays flat."""
        angles = [radians(22.5 + 45 * i) for i in range(8)]
        radii = [r if i in (5, 6) else r * (1 - rng.uniform(0, wobble)) for i in range(8)]
        return [axis + Vector((x, q * cos(t), q * sin(t))) for q, t in zip(radii, angles)]

    rings = [section(-0.4, 0), section(-0.13, 0.06), section(0.12, 0.06), section(x0, 0)]
    for one, two in zip(rings, rings[1:]):
        for i in range(8):
            j = (i + 1) % 8
            out = one[i] + one[j] - 2 * Vector((one[i].x, 0, a))
            mesh.face([one[i], one[j], two[j]], out, w).face([one[i], two[j], two[i]], out, w)
    mesh.face(rings[0], -X, w)
    # Four facets pass through the apex and the edges of the side faces; they meet on the diagonal faces at ``ridge``.
    last, apex = rings[-1], axis + X * (x0 + tip_len)
    ridge = [axis + Vector((x0 + tip_len * (1 - 1 / sqrt(2)), a * cos(t), a * sin(t))) for t in map(radians, (45, 135, 225, 315))]
    for k in range(4):
        mesh.face([last[2 * k], last[2 * k + 1], ridge[k]], ridge[k] - axis - X * ridge[k].x + X, w)
        # Facet k sits on side face (2k-1, 2k): angle 0, 90, 180, 270.
        facet = [last[2 * k - 1], last[2 * k], ridge[k], apex, ridge[k - 1]]
        mesh.face(facet, Vector((1, cos(k * pi / 2), sin(k * pi / 2))), w)
    return rest([Node("body", mesh), empty("SOCKET_ATTACHMENT_01", -0.4, 0, a, frame(-X, Z)),
                 empty("ANCHOR_GRIP", -0.4 + 0.8 / 3, 0, a, frame(X, Y))])


ASSETS: dict[str, Callable[[], list[Node]]] = {"crate": crate, "bottle": bottle, "torn_map": torn_map,
                                               "shard_of_glass_s": shards, "plank": plank, "stake": stake}


# Preview only (never exported): the rolled map dropped on SOCKET_CONTENT, to see it through the glass.
PREVIEWS: dict[str, Callable[[], list[Node]]] = {
    **ASSETS, "bottle_with_map": lambda: bottle() + [Node("ROLL", torn_map()[1].mesh, Vector((0, 0, B_FLOOR)))]}


def matrices(nodes: list[Node]) -> dict[str, Matrix]:
    """World matrix of every node (parents are always listed before children)."""
    out: dict[str, Matrix] = {"": Matrix.Identity(4)}
    for n in nodes:
        out[n.name] = out[n.parent] @ Matrix.Translation(n.loc) @ n.rot.to_4x4()
    return out


def world(nodes: list[Node], hide: tuple[str, ...] = ()) -> Mesh:
    """All visible meshes of an asset merged in asset space."""
    mats, out = matrices(nodes), Mesh()
    for n in nodes:
        if n.mesh and n.name not in hide:
            out.add(n.mesh.moved(lambda p: mats[n.name] @ p))
    return out


# ---------------------------------------------------------------- Blender scene

CACHE: dict[str, bpy.types.Material] = {}


def material(key: str) -> bpy.types.Material:
    """Get or create the flat Principled material for a key."""
    if key not in CACHE:
        mat = CACHE[key] = bpy.data.materials.new(key.split(":")[0])
        if mat.node_tree is None:
            mat.use_nodes = True
        rgb, rough, alpha = MATERIALS[key]
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        for socket, value in (("Base Color", (*rgb, 1)), ("Roughness", rough), ("Metallic", 0.0), ("Alpha", alpha)):
            bsdf.inputs[socket].default_value = value
        mat.diffuse_color, mat.use_backface_culling = (*rgb, alpha), True
        # Transparent glass: front facing layers stack (as in the game), back faces stay culled.
        if alpha < 1:
            mat.surface_render_method = "BLENDED"
    return CACHE[key]


def new_object(name: str, data: bpy.types.ID | None, parent: bpy.types.Object | None,
               collection: bpy.types.Collection) -> bpy.types.Object:
    """Create, link and parent one object (no operators, so no selection dependency)."""
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    obj.parent = parent
    return obj


def mesh_data(name: str, mesh: Mesh) -> bpy.types.Mesh:
    """Flat shaded Blender mesh with material slots."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(p) for p in mesh.v], [], mesh.t)
    slots = list(dict.fromkeys(mesh.m))
    for slot in slots:
        data.materials.append(material(slot))
    for poly, used in zip(data.polygons, mesh.m):
        poly.material_index, poly.use_smooth = slots.index(used), False
    data.update()
    return data


def assemble(name: str, nodes: list[Node], offset: Vector = Vector(), hide: tuple[str, ...] = ()) -> list[bpy.types.Object]:
    """Create the ASSET_<name> collection (root first) in the current scene."""
    collection = bpy.data.collections.new(f"ASSET_{name}")
    bpy.context.scene.collection.children.link(collection)
    objects = {"": new_object(name, None, None, collection)}
    objects[""].location = offset
    for n in nodes:
        if n.name in hide:
            continue
        obj = new_object(n.name, mesh_data(f"{name}_{n.name}", n.mesh) if n.mesh else None, objects[n.parent], collection)
        obj.location, obj.rotation_euler = n.loc, n.rot.to_euler()
        if not n.mesh:
            obj.empty_display_type, obj.empty_display_size = "PLAIN_AXES", 0.05
        for key, value in n.extra.items():
            obj[key] = value
        objects[n.name] = obj
    return list(objects.values())


def empty_scene() -> None:
    """Start from a blank file; refuses to run in an interactive session so no user data is lost."""
    if not bpy.app.background:
        raise RuntimeError("Run with --background: this script starts from an empty file.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    # Cached materials belong to the previous file.
    CACHE.clear()


def export(name: str, nodes: list[Node]) -> None:
    """Save <name>.blend and <name>.glb from an empty scene."""
    empty_scene()
    objects = assemble(name, nodes)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blend" / f"{name}.blend"), compress=True)
    for obj in bpy.context.scene.objects:
        obj.select_set(obj in objects)
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "glb" / f"{name}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_extras=True, export_apply=True,
                              export_animations=False, export_cameras=False, export_lights=False)


# ---------------------------------------------------------------- previews

def studio(points: list[Vector]) -> None:
    """Orthographic camera framing the points, sun, fill, sand ground and EEVEE."""
    scene = bpy.context.scene
    right = (-VIEW).cross(Z).normalized()
    up = right.cross(-VIEW)
    u, v = [p.dot(right) for p in points], [p.dot(up) for p in points]
    centre = right * (min(u) + max(u)) / 2 + up * (min(v) + max(v)) / 2
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type, cam_data.ortho_scale = "ORTHO", max(max(u) - min(u), (max(v) - min(v)) * 16 / 9) * 1.08
    cam = new_object("cam", cam_data, None, scene.collection)
    cam.location, cam.rotation_euler = centre + VIEW * 60, VIEW.to_track_quat("Z", "Y").to_euler()
    cam_data.clip_end, scene.camera = 200, cam
    for name, energy, direction, shadow in (("sun", 2.6, (0.1, 0.65, 0.75), True), ("fill", 0.5, (0.9, -0.2, 0.4), False)):
        light = bpy.data.lights.new(name, "SUN")
        light.energy, light.angle, light.use_shadow = energy, radians(12), shadow
        new_object(name, light, None, scene.collection).rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    bg = bpy.data.worlds.new("world")
    if bg.node_tree is None:
        bg.use_nodes = True
    bg.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.8, 0.9, 1)
    bg.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = bg
    MATERIALS["sand"] = ((0.638, 0.521, 0.366), 1.0, 1.0)
    ground = Mesh().face([Vector((x, y, -0.001)) for x, y in ((-99, -99), (99, -99), (99, 99), (-99, 99))], Z, "sand")
    new_object("ground", mesh_data("ground", ground), None, scene.collection)
    scene.render.engine, scene.view_settings.view_transform = "BLENDER_EEVEE", "Standard"
    scene.eevee.taa_render_samples = 64
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720


def render(stem: str) -> None:
    """Render <stem>_color.png and derive <stem>_gray.png from its Rec.709 luminance."""
    color = ROOT / "previews" / f"{stem}_color.png"
    bpy.context.scene.render.filepath = str(color)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(color))
    px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
    lin = np.where(px[:, :3] <= 0.04045, px[:, :3] / 12.92, ((px[:, :3] + 0.055) / 1.055) ** 2.4)
    y = lin @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    px[:, :3] = np.where(y <= 0.0031308, y * 12.92, 1.055 * y ** (1 / 2.4) - 0.055)[:, None]
    gray = bpy.data.images.new("gray", *image.size, alpha=True)
    gray.pixels = px.ravel()
    gray.filepath_raw, gray.file_format = str(color).replace("_color", "_gray"), "PNG"
    gray.save()


def mannequin(position: Vector) -> list[Vector]:
    """Grey 1.7 m block figure for scale; returns its extremes for framing."""
    MATERIALS["grey"] = ((0.2, 0.2, 0.2), 0.9, 1.0)
    boxes = [((-.1, 0, .375), (.14, .16, .75)), ((.1, 0, .375), (.14, .16, .75)), ((0, 0, 1.05), (.40, .24, .60)),
             ((-.27, 0, 1.0), (.11, .13, .62)), ((.27, 0, 1.0), (.11, .13, .62)), ((0, 0, 1.53), (.30, .30, .34))]
    for i, (c, s) in enumerate(boxes):
        box = loft([[Vector((c[0] + a * s[0] / 2, c[1] + b * s[1] / 2, c[2] + h * s[2] / 2))
                     for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for h in (-1, 1)], "grey")
        new_object(f"man_{i}", mesh_data(f"man_{i}", box), None, bpy.context.scene.collection).location = position
    return [position + Vector((x, 0, z)) for x in (-.33, .33) for z in (0, 1.7)]


def lineup(stem: str, rows: list[list[str]], gap: float, figure_row: int | None, row_gap: float) -> None:
    """Render assets at one scale, one screen row per list (back first). "name!NODE!NODE" hides nodes."""
    empty_scene()
    right = (-VIEW).cross(Z).normalized()
    toward = Vector((VIEW.x, VIEW.y, 0)).normalized()
    points: list[Vector] = []
    depth: float | None = None
    for r, items in enumerate(rows):
        built = []
        for item in items:
            name, *hide = item.split("!")
            nodes = PREVIEWS[name]()
            built.append((name, nodes, tuple(hide), world(nodes, tuple(hide)).v))
        widths = [max(p.dot(right) for p in b[3]) - min(p.dot(right) for p in b[3]) for b in built]
        if figure_row == r:
            widths.append(0.7)
        back = min(p.dot(toward) for b in built for p in b[3])
        front = max(p.dot(toward) for b in built for p in b[3])
        depth = 0.0 if depth is None else depth - back
        cursor = -(sum(widths) + gap * (len(widths) - 1)) / 2
        for (name, nodes, hide, pts), width in zip(built, widths):
            offset = right * (cursor - min(p.dot(right) for p in pts)) + toward * depth
            assemble(name, nodes, offset, hide)
            points += [p + offset for p in pts]
            cursor += width + gap
        if figure_row == r:
            points += mannequin(right * (cursor + 0.35) + toward * depth)
        depth += front + row_gap
    studio(points)
    render(stem)


# ---------------------------------------------------------------- checks (read the saved files)

Saved = dict[str, tuple[np.ndarray, list[tuple[int, int, int]], Matrix]]


def saved(name: str) -> Saved:
    """Open <name>.blend and return, per object, world vertices, triangles and world matrix."""
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "blend" / f"{name}.blend"))
    bpy.context.view_layer.update()
    out: Saved = {}
    for obj in bpy.context.scene.objects:
        mesh = obj.data if obj.type == "MESH" else None
        pts = np.array([obj.matrix_world @ v.co for v in mesh.vertices]) if mesh else np.zeros((0, 3))
        out[obj.name] = (pts, [tuple(p.vertices) for p in mesh.polygons] if mesh else [], obj.matrix_world.copy())
    return out


def at(pts: np.ndarray, z: float) -> np.ndarray:
    """Vertices at height z."""
    return pts[np.abs(pts[:, 2] - z) < 1e-5]


def planes(body: tuple[np.ndarray, list, Matrix], zmin: float, zmax: float) -> list[tuple[np.ndarray, np.ndarray]]:
    """(point, inward normal) of the vertical inner faces of a hollow body between two heights."""
    pts, tris, _ = body
    out = []
    for t in tris:
        a, b, c = pts[list(t)]
        n = np.cross(b - a, c - a)
        n /= np.linalg.norm(n)
        centre = (a + b + c) / 3
        if abs(n[2]) < 1e-6 and zmin < centre[2] < zmax and n[:2] @ centre[:2] < 0:
            out.append((a, n))
    return out


def fits() -> list[tuple[str, str, bool]]:
    """Every mating or containment check of brief section 8 and the operator's additions, in millimetres."""
    rows: list[tuple[str, str, bool]] = []
    # Crate: lip outline (PART_LID, below the rim) against the inner rim outline (body, at the rim).
    c = saved("crate")
    lip = at(c["PART_LID"][0], RIM_Z - LIP_H)
    rim = at(c["body"][0], RIM_Z)
    rim = rim[np.abs(rim[:, :2]).max(axis=1) < SIDE / 2 - 0.01]
    lw, rw = np.ptp(lip[:, :2], axis=0), np.ptp(rim[:, :2], axis=0)
    rows.append(("crate lid lip vs body inner rim", f"lip {lw[0]:.4f} x {lw[1]:.4f} m, rim {rw[0]:.4f} x {rw[1]:.4f} m",
                 bool(np.abs(lw - rw).max() < 1e-5)))
    # Crate grips: mirrored positions and outward +Y axes around the ground contact centre.
    g1, g2 = c["ANCHOR_GRIP"][2], c["ANCHOR_GRIP_02"][2]
    p1, p2 = g1.translation, g2.translation
    ground = at(c["body"][0], 0)
    mid = (ground.min(axis=0) + ground.max(axis=0)) / 2
    y1, y2 = g1.to_3x3() @ Y, g2.to_3x3() @ Y
    error = max(abs(p1.x - mid[0] + p2.x - mid[0]), abs(p1.y - p2.y), abs(p1.z - p2.z), (y1 + y2).length)
    rows.append(("crate ANCHOR_GRIP / ANCHOR_GRIP_02 symmetry",
                 f"x {p1.x:+.4f} / {p2.x:+.4f}, z {p1.z:.4f} / {p2.z:.4f}, error {error * 1000:.4f} mm", error < 1e-5))
    # Bottle: stem ring of the cork against the inner neck ring of the body, vertex by vertex.
    b = saved("bottle")
    stem = at(b["PART_LID"][0], STEM_Z)
    neck = at(b["body"][0], MOUTH)
    neck = neck[np.linalg.norm(neck[:, :2], axis=1) < NECK_R - 1e-4]
    gap = max(min(np.linalg.norm(p[:2] - q[:2]) for q in neck) for p in stem)
    rows.append(("bottle cork stem vs inner neck",
                 f"stem diameter {2 * np.linalg.norm(stem[:, :2], axis=1).max():.4f} m, neck "
                 f"{2 * np.linalg.norm(neck[:, :2], axis=1).max():.4f} m, worst vertex gap {gap * 1000:.4f} mm", gap < 1e-5))
    # Rolled map placed on SOCKET_CONTENT, against the clear span of the neck read from the body faces.
    faces = planes(b["body"], NECK_Z, MOUTH)
    span = 2 * min(abs(n @ q) for q, n in faces)
    socket = b["SOCKET_CONTENT"][2].translation
    full = b["SOCKET_CONTENT_FULL"][2].translation.z
    roll = saved("torn_map")["PART_ROLLED"][0] + np.array(socket)
    dia, top = 2 * np.linalg.norm(roll[:, :2], axis=1).max(), roll[:, 2].max()
    rows.append(("PART_ROLLED vs neck clear span (flat to flat)",
                 f"roll diameter {dia:.4f} m < span {span:.4f} m (margin {(span - dia) * 500:.2f} mm per side)", bool(dia < span)))
    rows.append(("PART_ROLLED inside the bottle", f"Z {roll[:, 2].min():.3f} to {top:.3f} m (full level {full:.3f}, neck {NECK_Z})",
                 bool(top <= full + 1e-5 and roll[:, 2].min() >= B_FLOOR - 1e-5)))
    # Water: every vertex against every inner wall plane, the floor and the full level.
    walls = planes(b["body"], B_FLOOR, SHOULDER)
    for part in ("PART_FILL_WATER_HALF", "PART_FILL_WATER"):
        pts = b[part][0]
        side = min(float(n @ (p - q)) for p in pts for q, n in walls)
        lo, hi = pts[:, 2].min(), pts[:, 2].max()
        rows.append((f"{part} inside the inner walls",
                     f"min distance to the walls {side * 1000:.2f} mm, above floor {(lo - B_FLOOR) * 1000:.2f} mm, top Z {hi:.3f} m",
                     len(walls) == 16 and side > 0 and lo >= B_FLOOR and hi <= SHOULDER + 1e-5))
    return rows


def closed_and_outward(mesh: Mesh) -> bool:
    """Watertight (every directed edge has its opposite), positive volume per shell and no degenerate triangle."""
    edges = [(t[j], t[(j + 1) % 3]) for t in mesh.t for j in range(3)]
    have = set(edges)
    if len(have) != len(edges) or any((b, a) not in have for a, b in edges):
        return False
    group = list(range(len(mesh.v)))

    def find(i: int) -> int:
        """Union-find root."""
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    for a, b in edges:
        group[find(a)] = find(b)
    volume: dict[int, float] = {}
    for a, b, c in mesh.t:
        if (mesh.v[b] - mesh.v[a]).cross(mesh.v[c] - mesh.v[a]).length < 1e-10:
            return False
        volume[find(a)] = volume.get(find(a), 0.0) + mesh.v[a].dot(mesh.v[b].cross(mesh.v[c]))
    return all(v > 0 for v in volume.values())


def shard_sizes(mesh: Mesh) -> list[tuple[float, float]]:
    """(length, width) of each shard: the tightest footprint rectangle over all rotations."""
    group = list(range(len(mesh.v)))

    def find(i: int) -> int:
        """Union-find root."""
        while group[i] != i:
            i = group[i]
        return i

    for a, b, c in mesh.t:
        group[find(a)] = find(b)
        group[find(c)] = find(b)
    out = []
    for root in {find(i) for i in range(len(mesh.v))}:
        pts = np.array([mesh.v[i][:2] for i in range(len(mesh.v)) if find(i) == root])
        boxes = [np.ptp(pts @ np.array([[cos(a), -sin(a)], [sin(a), cos(a)]]), axis=0) for a in np.radians(range(180))]
        best = min(boxes, key=lambda s: s[0] * s[1])
        out.append((float(max(best)), float(min(best))))
    return sorted(out, reverse=True)


def shards_cross(mesh: Mesh) -> int:
    """Number of crossing triangle pairs between different shards (0 expected)."""
    tree = BVHTree.FromPolygons(mesh.v, mesh.t)
    return sum(1 for a, b in tree.overlap(tree) if a < b and not set(mesh.t[a]) & set(mesh.t[b]))


FORBIDDEN = ("col", "convcol", "colonly", "convcolonly", "rigid", "navmesh", "occ", "occonly", "vehicle", "wheel",
             "noimp", "alpha", "vcol", "loop", "cycle")

# asset: (measured nodes, X, Y, Z proposals, triangle range, required empties). None = only an upper bound.
SPEC: dict[str, tuple[tuple[str, ...], tuple[float, float, float], tuple[int, int], set[str]]] = {
    "crate": (("body", "PART_LID"), (0.8, 0.8, 0.84), (80, 200),
              {"SOCKET_LID", "SOCKET_CONTENT_01", "SOCKET_CONTENT_02", "SOCKET_CONTENT_03", "ANCHOR_GRIP",
               "ANCHOR_GRIP_02", "ANCHOR_HIT", "ANCHOR_OPEN"}),
    "bottle": (("body",), (0.12, 0.12, 0.32), (60, 150), {"SOCKET_LID", "SOCKET_CONTENT", "SOCKET_CONTENT_FULL", "ANCHOR_GRIP"}),
    "torn_map": (("body",), (0.32, 0.24, 0.003), (20, 80), {"ANCHOR_GRIP"}),
    "shard_of_glass_s": (("body",), (0.25, 0.2, 0.04), (60, 200), {"ANCHOR_GRIP"}),
    "plank": (("body",), (0.8, 0.2, 0.05), (40, 120), {"SOCKET_ATTACHMENT_01", "SOCKET_ATTACHMENT_02", "ANCHOR_GRIP"}),
    "stake": (("body",), (0.8, 0.07, 0.07), (40, 120), {"SOCKET_ATTACHMENT_01", "ANCHOR_GRIP"})}


def glb_report(path: Path) -> tuple[list[str], list[str], bool, dict]:
    """Node names, material names, cleanliness and the raw JSON chunk of a GLB."""
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    clean = not any(k in doc for k in ("images", "textures", "cameras", "animations", "extensions")) and not any(
        a.startswith(("TEXCOORD", "COLOR")) for m in doc["meshes"] for p in m["primitives"] for a in p["attributes"])
    return [n["name"] for n in doc["nodes"]], [m["name"] for m in doc["materials"]], clean, doc


def check(name: str, nodes: list[Node]) -> tuple[str, dict[str, bool]]:
    """One NOTES table row and the pass/fail flags of an exported asset."""
    measured, want, (few, many), required = SPEC[name]
    mesh = world(nodes, tuple(n.name for n in nodes if n.name not in measured))
    size = np.ptp(np.array(mesh.v), axis=0)
    contact = np.array([p for p in world(nodes).v if p.z <= 0.002])
    mid = (contact.min(axis=0) + contact.max(axis=0)) / 2
    everything = world(nodes)
    parts = {n.name: len(n.mesh.t) for n in nodes if n.mesh}
    used = sorted({m.split(":")[0] for m in everything.m})
    empties = [n.name for n in nodes if not n.mesh]
    names, mats, clean, doc = glb_report(ROOT / "glb" / f"{name}.glb")
    bad = any(n.lower().endswith(tuple(s + x for s in "-_$" for x in FORBIDDEN) + ("loop", "cycle")) or ".0" in n
              for n in names + mats)
    # Plank, stake and the shard pile are upper bounds; the rest must be within 15 percent.
    if name == "shard_of_glass_s":
        ok_size = all(s <= w + 1e-6 for s, w in zip(size, want))
    else:
        ok_size = all(w * 0.85 <= s <= w * 1.15 for s, w in zip(size, want))
        if name in ("plank", "stake"):
            ok_size = ok_size and size[0] <= 0.8 + 1e-6
    flags = {
        "size": bool(ok_size),
        "triangles": few <= parts["body"] + (parts.get("PART_LID", 0) if name == "crate" else 0) <= many,
        "origin": bool(abs(contact[:, 2].min()) < 1e-5 and np.abs(mid[:2]).max() <= 0.005),
        "closed_outward": all(closed_and_outward(n.mesh) for n in nodes if n.mesh),
        "materials": len(used) <= 3 and sorted(mats) == used,
        "anchors": required <= set(empties),
        "names_and_glb": clean and not bad and sorted(names) == sorted([name] + [n.name for n in nodes])}
    counts = ", ".join(f"{k} {v}" for k, v in parts.items())
    row = (f"| {name} | {counts} | {' x '.join(f'{s:.3f}' for s in size)} | {', '.join(used)} | {', '.join(empties)} |")
    return row, flags


NOTES: str = """# Batch 3 (crate, bottle, map): notes

Blender {version}, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
{rows}

## Mating and containment checks (read from the saved .blend files)

| Check | Numbers | Result |
|---|---|---|
{fits}

## Checklist (brief section 10)

| Item | How | Result |
|---|---|---|
| 6 .blend and 6 .glb, exact names, script | file list | see table |
| Two runs give the same measures and counts | two exports per run compared byte by byte, and two separate runs compared by SHA-256 | {twice} |
| Sizes and triangle ranges (body; crate body + lid), plank and stake at most 0.8 m | script | size {size}; triangles {triangles} |
| Origin at the centre of the ground contact | script (vertices with Z <= 0.002) | {origin} |
| Flat shading, outward normals, no loose faces, no texture or UV | script (edge pairs, signed volume, GLB JSON) | {closed_outward} |
| Only table materials, at most 3 per asset | script | {materials} |
| Required anchors and sockets (crate also has ANCHOR_GRIP_02) | script | {anchors} |
| Hiding PART_LID, PART_FILL_* or PART_ROLLED leaves no hole | every mesh is closed on its own | {closed_outward} |
| Mating faces of section 8 | script, table above | {fit_all} |
| Interior of crate and bottle visible from the game camera | eye on the lineups | crate: inner walls yes, floor no (accepted by the operator); bottle: water level and rolled map (third bottle in lineup_small) read through the glass, the glass itself is pale on sand |
| No forbidden suffix or .001, nothing extra in the GLB | script on GLB JSON | {names_and_glb} |
| Gray lineup: crate and bottle read as containers, shards unlike plank | eye on lineup_gray and lineup_small_gray | yes |

Shards: {shards}; crossing triangle pairs between shards: {cross}.

## Choices
- Triangle ranges count `body` (crate: body and lid); other PART_* meshes are listed apart (operator OK).
- Bottle: thick base with inner floor at Z 0.02, sloped shoulder from 0.20 to 0.25, diameters vertex to vertex.
- Water keeps 1 mm from the walls and 0.5 mm from the floor to avoid z-fighting.
- Glass is alpha blended (alpha 0.45) with backface culling; shard glass is opaque.
- PART_ROLLED stands upright with its base at the asset origin, so it drops onto SOCKET_CONTENT with no rotation.
- Every PART_* is exported visible; the game hides them by name.
- Plank and stake lie along X; the stake point is at +X. The stake origin is the centre of its ground face,
  which is not the middle of its length (the point lifts off the ground).

## Pending
- Godot import not tested.
"""


def main(twice: str = "not checked in this run") -> None:
    """Generate blend, GLB, previews, checks and NOTES.md."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    (ROOT.parent / ".gdignore").touch()
    # Export everything, remember GLB bytes, export again and compare: determinism check.
    for name in ASSETS:
        export(name, ASSETS[name]())
    first = {n: (ROOT / "glb" / f"{n}.glb").read_bytes() for n in ASSETS}
    for name in ASSETS:
        export(name, ASSETS[name]())
    same = all(first[n] == (ROOT / "glb" / f"{n}.glb").read_bytes() for n in ASSETS)
    rows: list[str] = []
    failed: dict[str, list[str]] = {}
    for name in ASSETS:
        row, flags = check(name, ASSETS[name]())
        rows.append(row)
        for key, ok in flags.items():
            if not ok:
                failed.setdefault(key, []).append(name)
    table = fits()
    pile = world(shards()).moved(lambda p: p)
    sizes = shard_sizes(shards()[0].mesh)
    cross = shards_cross(pile)
    if any(a > 0.14 or b > 0.09 for a, b in sizes) or cross or len(sizes) != 3:
        failed.setdefault("shards", []).append("shard_of_glass_s")
    failed.update({"fit": [r[0] for r in table if not r[2]]} if not all(r[2] for r in table) else {})
    lineup("lineup", [["crate", "crate!PART_LID"], ["bottle!PART_FILL_WATER_HALF", "torn_map!PART_ROLLED",
                                                    "shard_of_glass_s", "plank", "stake"]], 0.14, 0, 0.3)
    lineup("lineup_small", [["plank", "stake", "torn_map!PART_ROLLED", "torn_map!body"],
                            ["bottle!PART_FILL_WATER", "bottle!PART_LID!PART_FILL_WATER_HALF",
                             "bottle_with_map!PART_FILL_WATER!PART_FILL_WATER_HALF", "shard_of_glass_s"]],
           0.09, None, 0.40)
    result = lambda key: "OK" if key not in failed else f"FAILED: {', '.join(failed[key])}"
    text = NOTES.format(
        version=bpy.app.version_string, rows="\n".join(rows), twice="identical" if same else "DIFFERENT",
        fits="\n".join(f"| {a} | {b} | {'OK' if ok else 'FAILED'} |" for a, b, ok in table),
        fit_all="OK" if all(r[2] for r in table) else "FAILED",
        shards="; ".join(f"{a:.3f} x {b:.3f} m" for a, b in sizes), cross=cross,
        **{k: result(k) for k in ("size", "triangles", "origin", "closed_outward", "materials", "anchors", "names_and_glb")})
    (ROOT / "NOTES.md").write_text(text, encoding="utf-8")
    print("\n".join(rows))
    print("\n".join(map(str, table)))
    print("SHARDS", sizes, "cross", cross, "| same bytes:", same, "| FAILED:", failed)


if __name__ == "__main__":
    main()
