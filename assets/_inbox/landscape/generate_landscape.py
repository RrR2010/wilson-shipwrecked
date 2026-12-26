"""Generate the Wilson Shipwrecked landscape batch (first piece: spring).

Brief: docs/art/briefs/BRIEF_LOTE_PAISAGEM.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_landscape.py
or, with the official ``bpy`` module installed,  python generate_landscape.py

How it works and how it was kept compact (step by step):
1. every mesh is a plain (vertices, triangles, material per triangle) list, one ``Mesh`` class;
2. every rock is one ``hull`` of three jittered rings, so chamfered facets come for free; a chip or crack is
   just a plane cut before the hull (``clip``), with no boolean operations;
3. leaves, water and bed reuse ``loft`` (stacked rings, closed) and ``solidify`` (sheet to closed solid);
4. an asset is a flat list of ``Node`` (mesh or empty), so export, preview and checks walk the same list;
5. the checklist is computed from that list and written into NOTES.md.
"""
from __future__ import annotations

import json
import struct
from dataclasses import dataclass, field
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random
from typing import Callable

# bpy must come first: with the pip module, bmesh and mathutils only exist after it is imported.
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# Output folders live next to this script, so the run does not depend on the current directory.
ROOT: Path = Path(__file__).resolve().parent
# World axes.
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Material name -> (linear RGB, roughness), from the brief's table (section 4).
MATERIALS: dict[str, tuple[tuple[float, float, float], float]] = {
    "mat_stone": ((0.275, 0.242, 0.195), 0.85), "mat_stone_dark": ((0.042, 0.037, 0.030), 0.90),
    "mat_water": ((0.275, 0.597, 0.745), 0.15), "mat_leaf": ((0.112, 0.254, 0.023), 0.80)}
# Spring: water level, bed floor, and highest allowed stone at the front (+Y) and at the back.
WATER_Z, BED_Z, FRONT_MAX, BACK_MAX = 0.12, 0.022, 0.20, 0.70


@dataclass
class Mesh:
    """Plain triangle mesh: vertices, triangles and one material name per triangle."""

    v: list[Vector] = field(default_factory=list)
    t: list[list[int]] = field(default_factory=list)
    m: list[str] = field(default_factory=list)

    def add(self, other: Mesh) -> Mesh:
        """Append another mesh as a separate shell (indices are shifted) and return self."""
        base = len(self.v)
        self.v += [p.copy() for p in other.v]
        self.t += [[base + i for i in tri] for tri in other.t]
        self.m += other.m
        return self

    def moved(self, f: Callable[[Vector], Vector]) -> Mesh:
        """Copy with every vertex passed through ``f`` (proper rotations and translations only)."""
        return Mesh([f(p) for p in self.v], [list(t) for t in self.t], list(self.m))

    def tree(self) -> BVHTree:
        """Ray casting structure."""
        return BVHTree.FromPolygons(self.v, self.t)


# ---------------------------------------------------------------- primitives

def hull(points: list[Vector], mat: str = "mat_stone") -> Mesh:
    """Closed, outward, flat faceted convex hull of the points."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    # Weld near-coincident points first and merge almost coplanar faces after: clean facets, no slivers.
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.004)
    bmesh.ops.convex_hull(bm, input=list(bm.verts))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.dissolve_limit(bm, angle_limit=radians(2), verts=list(bm.verts), edges=list(bm.edges))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    mesh = Mesh([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], [mat] * len(bm.faces))
    bm.free()
    return mesh


def clip(points: list[Vector], normal: Vector, offset: float) -> list[Vector]:
    """Cut a convex point cloud by a plane (keeps n.p <= offset): the hull of the result is the chipped solid."""
    side = [normal.dot(p) - offset for p in points]
    keep = [p for p, s in zip(points, side) if s <= 0]
    return keep + [a.lerp(b, s / (s - q)) for a, s in zip(points, side) if s <= 0 for b, q in zip(points, side) if q > 0]


def rock(rng: Random, rx: float, ry: float, height: float, at: Vector, yaw: float = 0.0, chips: int = 2,
         mat: str = "mat_stone", sides: int = 7) -> Mesh:
    """Irregular chamfered boulder sitting on z = at.z; never taller than ``height``."""
    lean = Vector((rng.uniform(-0.12, 0.12) * rx, rng.uniform(-0.12, 0.12) * ry, 0))
    points: list[Vector] = []
    # Three rings (foot, widest, crown): the widest-to-crown band reads as a hand cut chamfer.
    for scale, lo, hi, shift in ((0.90, 0, 0, 0.0), (1.06, 0.45, 0.66, 0.5), (0.64, 0.80, 1.0, 1.0)):
        for i in range(sides):
            a = 2 * pi * i / sides + rng.uniform(-0.25, 0.25)
            k = scale * rng.uniform(0.82, 1.10)
            points.append(Vector((rx * k * cos(a), ry * k * sin(a), height * rng.uniform(lo, hi))) + lean * shift)
    # One crown corner reaches the full height; chips slice off other corners, never that one.
    crown = points[-sides:]
    peak = max(range(sides), key=lambda i: crown[i].z)
    crown[peak].z = height
    for i in rng.sample([i for i in range(sides) if i != peak], chips):
        n = Vector((crown[i].x / rx, crown[i].y / ry, 0.9)).normalized()
        points = clip(points, n, n.dot(crown[i]) - rng.uniform(0.012, 0.030))
    turn = Matrix.Rotation(yaw, 3, "Z")
    return hull([turn @ p + at for p in points], mat)


def loft(rings: list[list[Vector]], mats: list[str]) -> Mesh:
    """Closed surface through equal-sized rings. ``mats`` = [start cap, one per band, end cap]."""
    n = len(rings[0])
    mesh = Mesh([p for r in rings for p in r])
    mesh.t += [[0, i + 1, i] for i in range(1, n - 1)]
    mesh.m += [mats[0]] * (n - 2)
    for b in range(len(rings) - 1):
        for i in range(n):
            a0, a1, c0, c1 = b * n + i, b * n + (i + 1) % n, (b + 1) * n + i, (b + 1) * n + (i + 1) % n
            mesh.t += [[a0, a1, c0], [c0, a1, c1]]
            mesh.m += [mats[b + 1]] * 2
    last = (len(rings) - 1) * n
    mesh.t += [[last, last + i, last + i + 1] for i in range(1, n - 1)]
    mesh.m += [mats[-1]] * (n - 2)
    return mesh


def ring(rng: Random, n: int, r: float, z: float, jr: float = 0.0, jz: float = 0.0) -> list[Vector]:
    """Counter-clockwise n-gon with jittered radius and height."""
    out: list[Vector] = []
    for i in range(n):
        q = r + rng.uniform(-jr, jr)
        out.append(Vector((q * cos(2 * pi * i / n), q * sin(2 * pi * i / n), z + rng.uniform(-jz, jz))))
    return out


def solidify(top: Mesh, thickness: float) -> Mesh:
    """Turn an upward facing sheet into a closed thin solid: top, flipped bottom and walls on open edges."""
    n = len(top.v)
    edges = {(t[j], t[(j + 1) % 3]): m for t, m in zip(top.t, top.m) for j in range(3)}
    mesh = Mesh(top.v + [p - Z * thickness for p in top.v], top.t + [[n + c, n + b, n + a] for a, b, c in top.t],
                top.m + top.m)
    for (a, b), m in edges.items():
        if (b, a) not in edges:
            mesh.t += [[a, n + a, n + b], [a, n + b, b]]
            mesh.m += [m, m]
    return mesh


def leaf(at: Vector, yaw: float, length: float, width: float, lift: float, droop: float) -> Mesh:
    """Arched leaf folded along a raised midrib, drooping tip, closed (visible from behind too)."""
    along = Vector((cos(yaw), sin(yaw), 0))
    side = Z.cross(along)
    sheet = Mesh([at.copy()], [], [])
    # Two cross sections (right edge, rib, left edge): (length, width, height) fractions.
    for s, w, h in ((0.34, 0.85, 0.80), (0.68, 1.00, 1.00)):
        mid = at + along * length * s + Z * lift * h
        sheet.v += [mid - side * width * w / 2 - Z * 0.022, mid, mid + side * width * w / 2 - Z * 0.022]
    sheet.v.append(at + along * length + Z * (lift - droop))
    # Base fan, two quads per half between the sections, then the tip fan (counter-clockwise from above).
    sheet.t = [[0, 1, 2], [0, 2, 3], [1, 4, 5], [1, 5, 2], [2, 5, 6], [2, 6, 3], [4, 7, 5], [5, 7, 6]]
    sheet.m = ["mat_leaf"] * len(sheet.t)
    return solidify(sheet, 0.007)


@dataclass
class Node:
    """One object of an asset: a mesh or (mesh None) an empty at ``loc``."""

    name: str
    mesh: Mesh | None = None
    loc: Vector = field(default_factory=Vector)


def world(nodes: list[Node], hide: tuple[str, ...] = ()) -> Mesh:
    """All visible meshes of an asset merged in asset space."""
    out = Mesh()
    for n in nodes:
        if n.mesh and n.name not in hide:
            out.add(n.mesh.moved(lambda p: p + n.loc))
    return out


def rest(nodes: list[Node]) -> list[Node]:
    """Drop the asset to Z = 0 and centre its ground contact on the origin."""
    pts = world(nodes).v
    low = min(p.z for p in pts)
    contact = [p for p in pts if p.z - low <= 0.002]
    shift = Vector([(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)] + [low])
    for n in nodes:
        if n.mesh:
            n.mesh = n.mesh.moved(lambda p: p - shift)
        else:
            n.loc = n.loc - shift
    return nodes


# ---------------------------------------------------------------- assets

def around(angle: float, radius: float, z: float = 0.0) -> Vector:
    """Point at ``angle`` degrees from the front (+Y), clockwise towards +X."""
    return Vector((radius * sin(radians(angle)), radius * cos(radians(angle)), z))


def spring() -> list[Node]:
    """Round pool in a ring of hand stacked stones; split boulder and spout at the back, low stones in front."""
    rng = Random("spring")
    # Closed bed: outer foot, raised rim under the stones, dished dark floor.
    body = loft([ring(rng, 14, 0.52, 0, 0.015), ring(rng, 14, 0.47, 0.062, 0.012, 0.006), ring(rng, 14, 0.33, BED_Z, 0.02)],
                ["mat_stone", "mat_stone", "mat_stone_dark", "mat_stone_dark"])
    # Ring stones: (angle from front, half width along the ring, half depth, height). Low in front, taller behind.
    for angle, along, deep, height in (
            (-8, 0.170, 0.105, 0.170), (26, 0.158, 0.118, 0.195), (55, 0.165, 0.100, 0.158), (87, 0.140, 0.118, 0.245),
            (118, 0.160, 0.110, 0.300), (146, 0.140, 0.120, 0.380), (-146, 0.145, 0.120, 0.400),
            (-117, 0.160, 0.108, 0.285), (-86, 0.152, 0.115, 0.232), (-55, 0.178, 0.105, 0.162), (-33, 0.110, 0.095, 0.192)):
        body.add(rock(rng, along, deep, height, around(angle, 0.485), -radians(angle), chips=2 if height > 0.2 else 1))
    # Back boulder, split in two by a crack with a dark core recessed inside it.
    body.add(rock(rng, 0.150, 0.130, 0.685, Vector((-0.135, -0.490, 0)), 0.10, chips=3, sides=8))
    body.add(rock(rng, 0.118, 0.120, 0.520, Vector((0.130, -0.500, 0)), -0.15, chips=2))
    body.add(rock(rng, 0.065, 0.050, 0.420, Vector((0.005, -0.500, 0)), 0.0, chips=0, mat="mat_stone_dark", sides=6))
    # Spout: a flat stone tongue jutting out of the boulder, where the water comes from.
    body.add(hull([Vector((x * w + rng.uniform(-0.008, 0.008), y, z + rng.uniform(-0.006, 0.006)))
                   for y, w in ((-0.47, 0.095), (-0.36, 0.085), (-0.285, 0.050)) for x in (-1, 1) for z in (0.292, 0.335)]))
    # Capstones stacked by hand on the back flank stones (sunk a little so nothing floats).
    for angle, size, level in ((145, 0.092, 0.335), (-145, 0.080, 0.352), (-116, 0.066, 0.240)):
        body.add(rock(rng, size, size * 0.85, size * 0.95, around(angle, 0.49, level), -radians(angle) + 0.5, 1, sides=6))
    # Loose stones: pebbles on the bed (seen when dry) and a few outside the ring.
    for angle, radius, size in ((20, 0.17, 0.055), (-60, 0.21, 0.042), (115, 0.14, 0.035), (-150, 0.10, 0.028),
                                (70, 0.25, 0.030)):
        body.add(rock(rng, size, size * 0.8, size * 0.9, around(angle, radius, BED_Z - 0.006), radians(angle), 0, sides=5))
    for angle, size in ((12, 0.048), (41, 0.032), (-72, 0.055), (102, 0.040), (-131, 0.034)):
        body.add(rock(rng, size, size * 0.75, size, around(angle, 0.595), -radians(angle), 1, sides=5))
    # Two leaf tufts behind the ring: leaves fan only backwards and outwards, so none crosses the stones.
    for centre, count, size, first, last in ((Vector((-0.36, -0.49, 0.0)), 7, 0.23, 140, 285),
                                             (Vector((0.35, -0.47, 0.0)), 6, 0.20, 255, 400)):
        for i in range(count):
            # Alternate long low leaves and short upright ones.
            tall = i % 2
            body.add(leaf(centre + Z * 0.02, radians(first + (last - first) * i / (count - 1) + rng.uniform(-9, 9)),
                          size * rng.uniform(0.85, 1.05) * (0.7 if tall else 1.05), size * 0.44,
                          size * rng.uniform(1.8, 2.2) if tall else size * rng.uniform(1.1, 1.4),
                          size * rng.uniform(0.25, 0.50)))
    # Water (separate node): pool with a faceted surface.
    water = loft([ring(Random("edge"), 16, 0.425, BED_Z + 0.002, 0.012), ring(Random("edge"), 16, 0.425, WATER_Z, 0.012),
                  *([p + Vector((0, -0.14, 0)) for p in ring(rng, 16, r, WATER_Z + lift, 0.012, 0.0015)]
                    for r, lift in ((0.200, 0.006), (0.135, -0.002), (0.070, 0.007)))], ["mat_water"] * 6)
    # Trickle: faceted ribbon over the spout and down into the pool, plus the splash drops.
    path = [(-0.420, 0.338, 0.055), (-0.330, 0.343, 0.070), (-0.278, 0.335, 0.062), (-0.255, 0.265, 0.048),
            (-0.243, 0.180, 0.060), (-0.238, 0.108, 0.105)]
    rings: list[list[Vector]] = []
    for i, (y, z, w) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        out = Vector((0, -(b[1] - a[1]), b[0] - a[0])).normalized()
        centre = Vector((0.004 * (-1) ** i, y, z))
        rings.append([centre + X * (dx * w) + out * dz for dx, dz in
                      ((-0.5, 0), (-0.25, -0.008), (0.25, -0.008), (0.5, 0), (0, 0.022))])
    water.add(loft(rings[::-1], ["mat_water"] * (len(rings) + 1)))
    for dx, dy, dz, s in ((-0.085, -0.215, 0.030, 0.018), (0.080, -0.225, 0.048, 0.015), (-0.045, -0.170, 0.055, 0.012),
                          (0.050, -0.160, 0.022, 0.017), (0.110, -0.185, 0.012, 0.012), (-0.120, -0.175, 0.010, 0.011)):
        c = Vector((dx, dy, WATER_Z + dz))
        water.add(hull([c + d * s for d in (X, -X, Y * 0.8, -Y * 0.8, Z * 1.5, -Z)], "mat_water"))
    return rest([Node("body", body), Node("PART_FILL_WATER", water),
                 Node("SOCKET_CONTENT", loc=Vector((0, 0, BED_Z))), Node("SOCKET_CONTENT_FULL", loc=Vector((0, 0, WATER_Z))),
                 Node("ANCHOR_REACH", loc=Vector((0, 0.29, WATER_Z))), Node("ANCHOR_APPROACH", loc=Vector((0, 0.95, 0)))])


# Assets of the batch; the other nine join after the operator approves the first one.
ASSETS: dict[str, Callable[[], list[Node]]] = {"spring": spring}


# ---------------------------------------------------------------- Blender scene

def material(name: str) -> bpy.types.Material:
    """Get or create the flat Principled material."""
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        if mat.node_tree is None:
            mat.use_nodes = True
        rgb, rough = MATERIALS[name]
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        for socket, value in (("Base Color", (*rgb, 1)), ("Roughness", rough), ("Metallic", 0.0)):
            bsdf.inputs[socket].default_value = value
        mat.diffuse_color = (*rgb, 1)
    return mat


def new_object(name: str, data: bpy.types.ID | None, parent: bpy.types.Object | None = None,
               collection: bpy.types.Collection | None = None) -> bpy.types.Object:
    """Create, link and parent one object (no operators, so no selection dependency)."""
    obj = bpy.data.objects.new(name, data)
    (collection or bpy.context.scene.collection).objects.link(obj)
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


def assemble(name: str, nodes: list[Node], offset: Vector = Vector()) -> list[bpy.types.Object]:
    """Create the ASSET_<name> collection (root first) in the current scene."""
    collection = bpy.data.collections.new(f"ASSET_{name}")
    bpy.context.scene.collection.children.link(collection)
    root = new_object(name, None, None, collection)
    root.location = offset
    objects = [root]
    for n in nodes:
        obj = new_object(n.name, mesh_data(f"{name}_{n.name}", n.mesh) if n.mesh else None, root, collection)
        obj.location = n.loc
        if not n.mesh:
            obj.empty_display_type, obj.empty_display_size = "PLAIN_AXES", 0.05
        objects.append(obj)
    return objects


def empty_scene() -> None:
    """Start from a blank file; refuses to run in an interactive session so no user data is lost."""
    if not bpy.app.background:
        raise RuntimeError("Run with --background: this script starts from an empty file.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0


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

def mannequin(position: Vector) -> list[Vector]:
    """Grey 1.7 m block figure for scale; returns its extremes for framing."""
    MATERIALS["grey"] = ((0.2, 0.2, 0.2), 0.9)
    boxes = [((-.1, 0, .375), (.14, .16, .75)), ((.1, 0, .375), (.14, .16, .75)), ((0, 0, 1.05), (.40, .24, .60)),
             ((-.27, 0, 1.0), (.11, .13, .62)), ((.27, 0, 1.0), (.11, .13, .62)), ((0, 0, 1.53), (.30, .30, .34))]
    for i, (c, s) in enumerate(boxes):
        box = hull([Vector((c[0] + a * s[0] / 2, c[1] + b * s[1] / 2, c[2] + h * s[2] / 2))
                    for a in (-1, 1) for b in (-1, 1) for h in (-1, 1)], "grey")
        new_object(f"man_{i}", mesh_data(f"man_{i}", box)).location = position
    return [position + Vector((x, 0, z)) for x in (-.33, .33) for z in (0, 1.7)]


def preview(path: Path, name: str, figure: bool = False, azimuth: float = 45, elevation: float = 35,
            hide: tuple[str, ...] = ()) -> None:
    """Orthographic EEVEE render on sand; writes ``path`` and, for *_color files, the gray twin."""
    empty_scene()
    nodes = [n for n in ASSETS[name]() if n.name not in hide]
    assemble(name, nodes)
    points = world(nodes).v
    view = Vector((sin(radians(azimuth)) * cos(radians(elevation)), cos(radians(azimuth)) * cos(radians(elevation)),
                   sin(radians(elevation))))
    right = (-view).cross(Z).normalized()
    up = right.cross(-view)
    if figure:
        points = points + mannequin(right * 1.25)
    u, v = [p.dot(right) for p in points], [p.dot(up) for p in points]
    centre = right * (min(u) + max(u)) / 2 + up * (min(v) + max(v)) / 2
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type, cam_data.ortho_scale = "ORTHO", max(max(u) - min(u), (max(v) - min(v)) * 16 / 9) * 1.12
    scene = bpy.context.scene
    cam = new_object("cam", cam_data)
    cam.location, cam.rotation_euler = centre + view * 60, view.to_track_quat("Z", "Y").to_euler()
    cam_data.clip_end, scene.camera = 200, cam
    for light_name, energy, direction, shadow in (("sun", 2.6, (0.1, 0.65, 0.75), True),
                                                  ("fill", 0.5, (0.9, -0.2, 0.4), False)):
        light = bpy.data.lights.new(light_name, "SUN")
        light.energy, light.angle, light.use_shadow = energy, radians(12), shadow
        new_object(light_name, light).rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    bg = bpy.data.worlds.new("world")
    if bg.node_tree is None:
        bg.use_nodes = True
    bg.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.8, 0.9, 1)
    bg.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = bg
    MATERIALS["sand"] = ((0.638, 0.521, 0.366), 1.0)
    ground = Mesh([Vector((x, y, -0.001)) for x, y in ((-99, -99), (99, -99), (99, 99), (-99, 99))],
                  [[0, 1, 2], [0, 2, 3]], ["sand"] * 2)
    new_object("ground", mesh_data("ground", ground))
    scene.render.engine, scene.view_settings.view_transform = "BLENDER_EEVEE", "Standard"
    scene.eevee.taa_render_samples = 64
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    if path.stem.endswith("_color"):
        # Gray twin: Rec.709 luminance of the colour render.
        image = bpy.data.images.load(str(path))
        px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
        lin = np.where(px[:, :3] <= 0.04045, px[:, :3] / 12.92, ((px[:, :3] + 0.055) / 1.055) ** 2.4)
        y = lin @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
        px[:, :3] = np.where(y <= 0.0031308, y * 12.92, 1.055 * y ** (1 / 2.4) - 0.055)[:, None]
        gray = bpy.data.images.new("gray", *image.size, alpha=True)
        gray.pixels = px.ravel()
        gray.filepath_raw, gray.file_format = str(path).replace("_color", "_gray"), "PNG"
        gray.save()


# ---------------------------------------------------------------- checks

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
        # Volume is measured from the shell's own first vertex to keep the sum well conditioned.
        o = mesh.v[find(a)]
        volume[find(a)] = volume.get(find(a), 0.0) + (mesh.v[a] - o).dot((mesh.v[b] - o).cross(mesh.v[c] - o))
    return all(v > 0 for v in volume.values())


def water_seen(nodes: list[Node], elevation: float) -> float:
    """Fraction of the pool surface not hidden by stones, seen orthographically from the front (+Y)."""
    body = nodes[0].mesh.tree()
    toward = Vector((0, cos(radians(elevation)), sin(radians(elevation))))
    level = next(n.loc for n in nodes if n.name == "SOCKET_CONTENT_FULL")
    # A 2 cm grid over the pool, started just above the surface.
    seen = [body.ray_cast(level + Vector((i * 0.02, j * 0.02, 0.008)), toward)[0] is None
            for i in range(-20, 21) for j in range(-20, 21) if (i * i + j * j) * 4e-4 <= 0.40 ** 2]
    return sum(seen) / len(seen)


def leaks(nodes: list[Node]) -> int:
    """Horizontal directions (of 360) in which the pool edge is not closed off by stones just below the surface."""
    body = nodes[0].mesh.tree()
    centre = next(n.loc for n in nodes if n.name == "SOCKET_CONTENT_FULL") - Z * 0.01
    return sum(body.ray_cast(centre, Vector((cos(radians(a)), sin(radians(a)), 0)), 0.75)[0] is None for a in range(360))


def glb_report(path: Path) -> tuple[list[str], list[str], bool]:
    """Node names, material names and whether the GLB has no textures, UVs, cameras or animations."""
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    clean = not any(k in doc for k in ("images", "textures", "cameras", "animations", "extensions")) and not any(
        a.startswith(("TEXCOORD", "COLOR")) for m in doc["meshes"] for p in m["primitives"] for a in p["attributes"])
    return [n["name"] for n in doc["nodes"]], [m["name"] for m in doc["materials"]], clean


FORBIDDEN = ("col", "convcol", "colonly", "convcolonly", "rigid", "navmesh", "occ", "occonly", "vehicle", "wheel",
             "noimp", "alpha", "vcol", "loop", "cycle")


def check(name: str, nodes: list[Node]) -> tuple[str, list[tuple[str, str, bool]]]:
    """NOTES table row and (item, numbers, passed) rows for an exported asset."""
    mesh = world(nodes)
    size = [max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v) for i in range(3)]
    contact = [p for p in mesh.v if p.z <= 0.002]
    mid = [(min(p[i] for p in contact) + max(p[i] for p in contact)) / 2 for i in range(2)]
    used = sorted(set(mesh.m))
    names, mats, clean = glb_report(ROOT / "glb" / f"{name}.glb")
    bad = any(n.lower().endswith(tuple(s + x for s in "-_$" for x in FORBIDDEN) + ("loop", "cycle")) or ".0" in n
              for n in names + mats)
    dry = world(nodes, ("PART_FILL_WATER",))
    front = max(p.z for p in nodes[0].mesh.v if p.y > 0.30)
    seen32, seen38, gaps = water_seen(nodes, 32), water_seen(nodes, 38), leaks(nodes)
    rows = [
        ("Size within 15% of 1.2 m ring, boulder at most 0.7 m", " x ".join(f"{s:.3f}" for s in size),
         all(1.02 <= s <= 1.38 for s in size[:2]) and size[2] <= BACK_MAX),
        ("Front stones at most 0.2 m", f"highest at y > 0.30: {front:.3f} m", front <= FRONT_MAX + 1e-6),
        ("Origin at the centre of the ground contact", f"centre {mid[0]:+.4f}, {mid[1]:+.4f} m",
         max(abs(c) for c in mid) <= 0.005 and abs(min(p.z for p in mesh.v)) < 1e-5),
        ("Closed outward shells, flat shading, no degenerate face", "edge pairs and signed volume",
         all(closed_and_outward(n.mesh) for n in nodes if n.mesh)),
        ("At most 4 materials", ", ".join(used), len(used) <= 4 and sorted(mats) == used),
        ("Water visible from the front at 32 / 38 degrees", f"{seen32:.0%} / {seen38:.0%}", min(seen32, seen38) >= 0.6),
        ("Pool edge closed by stones below the surface", f"{gaps} open directions of 360", gaps == 0),
        ("Hiding PART_FILL_WATER leaves a dry closed pool", "bed is one closed solid", closed_and_outward(dry)),
        ("Names, no forbidden suffix, nothing extra in the GLB", ", ".join(names),
         clean and not bad and sorted(names) == sorted([name] + [n.name for n in nodes]))]
    empties = ", ".join(n.name for n in nodes if not n.mesh)
    parts = ", ".join(f"{n.name} {len(n.mesh.t)}" for n in nodes if n.mesh)
    row = f"| {name} | {parts} | {' x '.join(f'{s:.3f}' for s in size)} | {', '.join(used)} | {empties} |"
    return row, rows


NOTES: str = """# Landscape batch: notes

Blender {version}, run through the `bpy` module (Python). `blender --background --python` and the Godot import were not tested.
So far only `spring` (first piece, waiting for the operator's OK). Detail level follows MODELING_CONVENTIONS.md item 12.

| Asset | Triangles per mesh | X x Y x Z (m) | Materials | Anchors and sockets |
|---|---|---|---|---|
{rows}

## Checklist (computed by the script)

| Item | Numbers | Result |
|---|---|---|
{checks}

## Choices
- Triangles above the brief's 200-600 reference (item 12), as in the approved plan.
- mat_stone_dark (listed in the brief for the cave) is used for the wet bed and the core of the boulder crack.
- PART_FILL_WATER holds the pool, the trickle from the spout and the splash drops, so hiding it leaves a dry spring.
- previews/spring_close_color.png is a close view requested by the operator, on top of the lineups.
- Two separate runs gave a byte identical GLB (compared by SHA-256, outside the script).
"""


def main() -> None:
    """Generate blend, GLB, previews, checks and NOTES.md."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    rows: list[str] = []
    checks: list[tuple[str, str, bool]] = []
    for name, build in ASSETS.items():
        export(name, build())
        row, result = check(name, build())
        rows.append(row)
        checks += result
    preview(ROOT / "previews" / "lineup_color.png", "spring", figure=True)
    preview(ROOT / "previews" / "spring_close_color.png", "spring", azimuth=25, elevation=36)
    (ROOT / "previews" / "spring_close_gray.png").unlink(missing_ok=True)
    table = "\n".join(f"| {a} | {b} | {'OK' if c else 'FAIL'} |" for a, b, c in checks)
    (ROOT / "NOTES.md").write_text(NOTES.format(version=bpy.app.version_string, rows="\n".join(rows), checks=table))
    print("\n".join(rows + [f"{'OK  ' if c else 'FAIL'} {a}: {b}" for a, b, c in checks]))


if __name__ == "__main__":
    main()
