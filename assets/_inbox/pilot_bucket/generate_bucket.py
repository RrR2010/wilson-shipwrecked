"""Pilot asset for the agent skills: a salvaged wooden bucket (catalog row `bucket`).

Wilson carries it by the handle, fills it, hangs it and empties it (Reference 10).
Run with `blender --background --python generate_bucket.py` or `python generate_bucket.py` (bpy module).
Writes blend/bucket.blend and glb/bucket.glb next to this file. The example of use is the run itself.
"""
# Compaction, step by step:
# 1. Every part is rings of points joined by one `loft` helper (staves, hoops, core, water, tube, pins).
# 2. A 12-sided `ring` is the single source of the bucket outline, so all facets line up by construction.
# 3. Materials and nodes are data tables walked by one loop each, instead of one block per object.
import math
import random
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

# Sizes in meters: body height, 12 staves, hinge height, handle radius, water level.
HEIGHT, SIDES, PIN_Z, HANDLE_R, FULL_Z = 0.40, 12, 0.445, 0.224, 0.31
# Linear RGB and roughness, same values as the other generators of the repository.
MATERIALS: dict[str, tuple[tuple[float, float, float], float]] = {
    "mat_wood": ((0.434, 0.216, 0.065), 0.85), "mat_wood_dark": ((0.155, 0.069, 0.023), 0.85),
    "mat_iron": ((0.090, 0.090, 0.100), 0.60), "mat_water": ((0.275, 0.597, 0.745), 0.15)}
Point = tuple[float, float, float]


def radius(z: float) -> float:
    """Outer radius of the dark core at height z (the bucket widens upwards)."""
    return 0.160 + 0.025 * z / HEIGHT


def ring(r: float, z: float) -> list[Point]:
    """12 points; half a step of offset centres one stave on +X and one on -X (the handle ears)."""
    return [(r * math.cos(a), r * math.sin(a), z) for a in (math.tau * (i - 0.5) / SIDES for i in range(SIDES))]


def loft(rings: list[list[Point]], key: str, cap: bool = True, loop: bool = False, bevel: float = 0.0) -> bpy.types.Mesh:
    """Join rings into one closed shell; `cap` closes the two ends, `loop` joins last to first (hoops)."""
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in r] for r in rings]
    for low, high in zip(rows, rows[1:] + rows[:1] if loop else rows[1:]):
        for i in range(len(low)):
            bm.faces.new((low[i], low[(i + 1) % len(low)], high[(i + 1) % len(low)], high[i]))
    if cap and not loop:
        bm.faces.new(rows[0])
        bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES", profile=0.5)
    mesh = bpy.data.meshes.new(key)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(bpy.data.materials[key])
    return mesh


def stave(i: int, rng: random.Random) -> bpy.types.Mesh:
    """One uneven plank over facet i; the 3% side margins leave a dark groove between planks."""
    ear = i % (SIDES // 2) == 0
    top = HEIGHT + (0.065 if ear else rng.uniform(-0.008, 0.012))
    thick = 0.014 + rng.uniform(-0.002, 0.002)
    ends: list[list[Point]] = []
    for z, chip in ((0.0, 0.0), (top, 0.030 if i == 4 else 0.0)):
        inner, outer = ring(radius(z) - 0.002, z), ring(radius(z) + thick, z)
        lerp = lambda pts, t: tuple(Vector(pts[i]).lerp(Vector(pts[(i + 1) % SIDES]), t))
        a, b, c, d = lerp(inner, 0.03), lerp(inner, 0.97), lerp(outer, 0.97), lerp(outer, 0.03)
        ends.append([a, b, (c[0], c[1], c[2] - chip), d])
    return loft(ends, "mat_wood", bevel=0.003)


def rod(a: Point, b: Point, rads: list[float], key: str, sides: int = 8, bevel: float = 0.0) -> bpy.types.Mesh:
    """Straight closed rod from a to b; `rads` gives the radius at evenly spaced stations."""
    va, vb = Vector(a), Vector(b)
    turn = Vector((0, 0, 1)).rotation_difference(vb - va)
    circle = [turn @ Vector((math.cos(math.tau * k / sides), math.sin(math.tau * k / sides), 0)) for k in range(sides)]
    return loft([[tuple(va.lerp(vb, n / (len(rads) - 1)) + c * r) for c in circle] for n, r in enumerate(rads)], key, bevel=bevel)


def arc_tube(steps: int = 12, tube: float = 0.009, sides: int = 6) -> bpy.types.Mesh:
    """Half circle of iron wire in the XZ plane, in coordinates local to the hinge."""
    rings = []
    for n in range(steps + 1):
        a = math.pi * n / steps
        out = Vector((math.cos(a), 0, math.sin(a)))
        rings.append([tuple(out * (HANDLE_R + tube * math.cos(t)) + Vector((0, tube * math.sin(t), 0)))
                      for t in (math.tau * k / sides for k in range(sides))])
    return loft(rings, "mat_iron")


def node(name: str, mesh: bpy.types.Mesh | None, parent: bpy.types.Object | None, at: Point = (0, 0, 0)) -> bpy.types.Object:
    """Create an empty (mesh None) or a mesh object in the asset collection."""
    obj = bpy.data.objects.new(name, mesh)
    bpy.data.collections["ASSET_bucket"].objects.link(obj)
    obj.parent, obj.location = parent, at
    return obj


def merged(name: str, meshes: list[bpy.types.Mesh], parent: bpy.types.Object) -> bpy.types.Object:
    """Fuse several shells into one mesh object, keeping each shell's material."""
    bm, keys = bmesh.new(), list(MATERIALS)
    for mesh in meshes:
        start = len(bm.faces)
        bm.from_mesh(mesh)
        bm.faces.ensure_lookup_table()
        for face in bm.faces[start:]:
            face.material_index = keys.index(mesh.materials[0].name)
    out = bpy.data.meshes.new(name)
    bm.to_mesh(out)
    bm.free()
    for key in keys:
        out.materials.append(bpy.data.materials[key])
    obj = node(name, out, parent)
    # Drop unused slots so the GLB only lists the materials each part really has.
    for i in reversed(range(len(keys))):
        if not any(p.material_index == i for p in out.polygons):
            out.materials.pop(index=i)
    return obj


def build() -> None:
    """Build the scene, save the .blend and export the GLB."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.collection.children.link(bpy.data.collections.new("ASSET_bucket"))
    for key, (rgb, rough) in MATERIALS.items():
        bsdf = bpy.data.materials.new(key)
        bsdf.use_nodes = True
        shader = bsdf.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value, shader.inputs["Roughness"].default_value = (*rgb, 1), rough
        bsdf.diffuse_color = (*rgb, 1)
    rng, floor, root = random.Random(7), 0.03, node("bucket", None, None)
    # Core: outer wall up, rim in, inner wall down to the floor; one manifold shell with thickness.
    parts = [loft([ring(radius(0), 0), ring(radius(HEIGHT), HEIGHT - 0.012), ring(radius(HEIGHT) - 0.022, HEIGHT - 0.012),
                   ring(radius(floor) - 0.022, floor)], "mat_wood_dark")]
    parts += [stave(i, rng) for i in range(SIDES)]
    # Two iron hoops: closed rectangular section swept around the 12 sides.
    for z in (0.065, 0.295):
        r = radius(z) + 0.014
        parts.append(loft([ring(r - 0.004, z), ring(r + 0.009, z), ring(r + 0.009, z + 0.036), ring(r - 0.004, z + 0.036)],
                          "mat_iron", loop=True))
    # Hinge pins through the two taller ear staves: above the rim, so the lowered handle passes over it.
    parts += [rod((s * 0.180, 0, PIN_Z), (s * (HANDLE_R + 0.012), 0, PIN_Z), [0.014, 0.014], "mat_iron") for s in (-1, 1)]
    merged("body", parts, root)
    socket = node("SOCKET_HANDLE", None, root, (0, 0, PIN_Z))
    socket["motion"], socket["axis"], socket["min_deg"], socket["max_deg"] = "hinge", "x", -90, 90
    handle = merged("PART_HANDLE", [arc_tube(), rod((-0.065, 0, HANDLE_R), (0.065, 0, HANDLE_R), [0.020, 0.027, 0.020],
                                                  "mat_wood", bevel=0.003)], socket)
    merged("PART_FILL_WATER", [loft([ring(radius(floor) - 0.023, floor + 0.001), ring(radius(FULL_Z) - 0.023, FULL_Z)], "mat_water")], root)
    # Anchors: grip +Z along the handle bar, content bottom and full level, where Wilson stands.
    node("ANCHOR_GRIP", None, handle, (0, 0, HANDLE_R)).rotation_euler = (0, math.pi / 2, 0)
    for name, at in (("SOCKET_CONTENT", (0, 0, floor)), ("SOCKET_CONTENT_FULL", (0, 0, FULL_Z)), ("ANCHOR_APPROACH", (0, 0.5, 0))):
        node(name, None, root, at)
    here = Path(__file__).resolve().parent
    for sub in ("blend", "glb"):
        (here / sub).mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(here / "blend" / "bucket.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(here / "glb" / "bucket.glb"), export_format="GLB", export_yup=True,
                              export_extras=True, export_cameras=False, export_lights=False, export_apply=True)


if __name__ == "__main__":
    build()
