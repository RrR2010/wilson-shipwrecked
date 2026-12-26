"""
Wilson Shipwrecked - lote achados do naufragio (8 objetos)
Rodar: blender --background --python build_salvage_batch.py
Gera ao lado deste script, para cada objeto: <nome>.glb, <nome>.blend,
<nome>_preview.png, e no fim wilson_salvage_preview.png (os oito juntos,
mesma escala, ao lado de um boneco cinza de 1,7 m; boneco so no render).
Convencao: 1 unidade = 1 m, Z para cima, +Y frente, +X direita.
Origem no centro do contato com o chao, Z minimo = 0, objetos compridos
deitados. Raiz Empty com o nome do objeto; encaixes sao Empties filhos.
Flat shading, sem textura/UV/vertex color, ate 4 materiais por objeto.
Semente fixa: irregularidade deterministica (senos e listas), sem random.
"""
import bpy
import bmesh  # after bpy: with the pip module it only exists once bpy is loaded
import math
import os
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT_DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.getcwd()
CAM_DIR = Vector((0.62, 0.86, 0.74))  # ortografica 3/4, elevacao ~35 graus

# ---------------- materiais ----------------
def srgb_to_linear(hex_color):
    h = hex_color.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out) + (1.0,)

PALETTE = {
    "mat_leather_light": "#D9CBB0", "mat_leather_dark": "#4A382C",
    "mat_brass": "#A8843A", "mat_brass_dark": "#6E5526",
    "mat_paint_red": "#B8452F", "mat_paint_white": "#E4DCCB",
    "mat_fiber": "#B89A63", "mat_straw": "#C9AC62",
    "mat_cloth_dark": "#5A4A55", "mat_mirror": "#B8CDD6",
    "mat_wood_dark": "#7A5230", "mat_coin": "#C49A35",
    "mat_iron": "#5A5D62", "mat_rust": "#8A4E32",
}
MAT = {}

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    MAT.clear()
    for name, hex_color in PALETTE.items():
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = srgb_to_linear(hex_color)
        bsdf.inputs["Roughness"].default_value = 0.85 if name == "mat_flint" else 0.95
        bsdf.inputs["Metallic"].default_value = 0.0
        MAT[name] = mat
    return scene

def make_root(name):
    root = bpy.data.objects.new(name, None)
    root.empty_display_type = "PLAIN_AXES"
    root.empty_display_size = 0.08
    bpy.context.collection.objects.link(root)
    return root

def add_empty(parent, name, location, rotation_deg=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "ARROWS"
    e.empty_display_size = 0.05
    e.location = location
    e.rotation_euler = tuple(math.radians(d) for d in rotation_deg)
    bpy.context.collection.objects.link(e)
    e.parent = parent
    return e

def make_mesh(parent, name, verts, faces, face_mats, mat_names):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for mn in mat_names:
        mesh.materials.append(MAT[mn])
    for poly, mi in zip(mesh.polygons, face_mats):
        poly.material_index = mi
        poly.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj

# ---------------- helpers de geometria ----------------
def ring_verts(center, u, v, ru, rv, sides, twist=0.0, seed=0.0, amp=0.10):
    c, uu, vv = Vector(center), Vector(u), Vector(v)
    out = []
    for i in range(sides):
        a = twist + i * 2 * math.pi / sides
        j = 1.0 + amp * math.sin(seed + i * 2.39) + 0.05 * math.cos(seed * 1.7 + i * 4.1)
        out.append(tuple(c + uu * (math.cos(a) * ru * j) + vv * (math.sin(a) * rv * j)))
    return out

def connect(verts, faces, face_mats, ring_starts, sides, mat_fn, flip=False):
    for r in range(len(ring_starts) - 1):
        for i in range(sides):
            a = ring_starts[r] + i
            b = ring_starts[r] + (i + 1) % sides
            c = ring_starts[r + 1] + (i + 1) % sides
            d = ring_starts[r + 1] + i
            faces.append((a, d, c, b) if flip else (a, b, c, d))
            face_mats.append(mat_fn(r, i))

def cap(verts, faces, face_mats, ring_start, sides, center, mat, flip=False):
    ci = len(verts)
    verts.append(tuple(center))
    for i in range(sides):
        a = ring_start + i
        b = ring_start + (i + 1) % sides
        faces.append((ci, a, b) if flip else (ci, b, a))
        face_mats.append(mat)

def tube(verts, faces, face_mats, rings, sides, mat_fn, cap_start=None, cap_end=None, flip=False):
    """rings: lista de listas de vertices ja calculadas."""
    starts = []
    for ring in rings:
        starts.append(len(verts))
        verts.extend(ring)
    connect(verts, faces, face_mats, starts, sides, mat_fn, flip=flip)
    if cap_start:
        center, mat, cflip = cap_start
        cap(verts, faces, face_mats, starts[0], sides, center, mat, flip=cflip)
    if cap_end:
        center, mat, cflip = cap_end
        cap(verts, faces, face_mats, starts[-1], sides, center, mat, flip=cflip)
    return starts

def stub(verts, faces, face_mats, base_center, direction, length, r_base, r_tip,
         sides, mat_side, mat_cap, seed=0.0):
    """Toco de galho cortado: tubo curto afunilando na direcao dada."""
    d = Vector(direction).normalized()
    helper = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    u = d.cross(helper).normalized()
    v = d.cross(u).normalized()
    bc = Vector(base_center)
    mid = bc + d * (length * 0.55) + u * 0.008
    tip = bc + d * length
    rings = [
        ring_verts(bc, u, v, r_base, r_base * 0.92, sides, seed=seed),
        ring_verts(mid, u, v, (r_base + r_tip) / 2, (r_base + r_tip) / 2 * 0.92,
                   sides, twist=0.3, seed=seed + 2.0),
        ring_verts(tip, u, v, r_tip, r_tip * 0.9, sides, twist=0.55, seed=seed + 4.0),
    ]
    tube(verts, faces, face_mats, rings, sides, lambda r, i: mat_side,
         cap_end=(tuple(tip + d * 0.006 + u * 0.005), mat_cap, False))

def bump(verts, faces, face_mats, center, size, mat):
    """No saliente baixo (piramide irregular)."""
    cx, cy, cz = center
    sx, sy, sz = size
    base = len(verts)
    verts += [(cx - sx, cy - sy, cz), (cx + sx, cy - sy * 0.6, cz + sz * 0.3),
              (cx + sx * 0.4, cy + sy, cz - sz * 0.2), (cx, cy, cz + sz)]
    for f in [(0, 1, 3), (1, 2, 3), (2, 0, 3)]:
        faces.append(tuple(base + i for i in f))
        face_mats.append(mat)

def plate(verts, faces, face_mats, center, u, v, ru, rv, lift, mat, seed=0.0, sides=9):
    """Placa irregular levemente levantada (musgo / casca soltando)."""
    c, uu, vv = Vector(center), Vector(u), Vector(v)
    normal = uu.cross(vv).normalized()
    start = len(verts)
    for i in range(sides):
        a = i * 2 * math.pi / sides
        j = 1.0 + 0.22 * math.sin(seed + i * 2.7)
        p = c + uu * (math.cos(a) * ru * j) + vv * (math.sin(a) * rv * j)
        verts.append(tuple(p))
    ci = len(verts)
    verts.append(tuple(c + normal * lift + uu * ru * 0.15))
    for i in range(sides):
        faces.append((ci, start + i, start + (i + 1) % sides))
        face_mats.append(mat)

# ---------------- exportar + preview ----------------
def finish_object(root, name, meshes, target, ortho, preview=True):
    min_z = min(v.co.z + obj.location.z for obj in meshes for v in obj.data.vertices)
    if abs(min_z) > 0.0005:
        for obj in meshes:
            for v in obj.data.vertices:
                v.co.z -= min_z
            obj.data.update()
    total = 0
    for obj in meshes:
        obj.data.calc_loop_triangles()
        total += len(obj.data.loop_triangles)
    print(f"{name}: {total} triangulos")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, name + ".blend"))
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for child in root.children:
        child.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT_DIR, name + ".glb"),
                              export_format="GLB", use_selection=True, export_yup=True)
    if preview:
        render_preview(name + "_preview.png", Vector(target), ortho, 800, 640, 40)
    return total

def setup_render(scene, target, ortho, res_x, res_y, samples):
    ground_mat = bpy.data.materials.new("preview_ground")
    ground_mat.use_nodes = True
    ground_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = \
        srgb_to_linear("#E6DCC4")
    ground_mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    bpy.ops.mesh.primitive_plane_add(size=8.0, location=(target.x, target.y, -0.001))
    bpy.context.active_object.data.materials.append(ground_mat)
    world = bpy.data.worlds.new("preview_world")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = srgb_to_linear("#F2EAD8")
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    sun_data = bpy.data.lights.new("preview_sun", "SUN")
    sun_data.energy = 3.2
    sun = bpy.data.objects.new("preview_sun", sun_data)
    bpy.context.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(-38))
    cam_data = bpy.data.cameras.new("preview_cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho
    cam = bpy.data.objects.new("preview_cam", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = target + CAM_DIR * 4.0
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y

def render_preview(filename, target, ortho, res_x, res_y, samples):
    setup_render(bpy.context.scene, target, ortho, res_x, res_y, samples)
    bpy.context.scene.render.filepath = os.path.join(OUT_DIR, filename)
    bpy.ops.render.render(write_still=True)

# ---------------- helpers extras (detalhe sempre com volume) ----------------
def lathe(verts, faces, fm, profile, segments, mat_fn, center=(0.0, 0.0),
          squash_y=1.0, seed=0.0, amp=0.05, flip=False, dent=None):
    """Perfil (raio, z) girado em torno de Z, com jitter e amassado opcional.
    dent: (direcao_xy_rad, z_centro, largura_z, profundidade) empurra pra dentro."""
    rings = []
    for ri, (r, z) in enumerate(profile):
        ring = []
        for i in range(segments):
            a = i * 2 * math.pi / segments
            j = 1.0 + amp * math.sin(seed + ri * 2.1 + i * 2.39)
            rr = r * j
            if dent:
                da, dz, wz, depth = dent
                ang = abs((a - da + math.pi) % (2 * math.pi) - math.pi)
                rr -= depth * math.exp(-(ang / 0.55) ** 2) * math.exp(-((z - dz) / wz) ** 2)
            ring.append((center[0] + math.cos(a) * rr,
                         center[1] + math.sin(a) * rr * squash_y,
                         z + amp * 0.08 * math.sin(seed + i * 3.1 + ri)))
        rings.append(ring)
    return tube(verts, faces, fm, rings, segments, mat_fn, flip=flip)

def tube_loop(verts, faces, fm, center, axis_u, axis_v, ru, rv, tube_r, mat,
              path_n=14, tube_n=5, seed=0.0):
    """Anel grosso fechado (costura, faixa, alca de corda) com espessura."""
    start = len(verts)
    cu, cv = Vector(axis_u), Vector(axis_v)
    normal = cu.cross(cv).normalized()
    for i in range(path_n):
        t = i * 2 * math.pi / path_n
        p = Vector(center) + cu * (math.cos(t) * ru) + cv * (math.sin(t) * rv)
        radial = (cu * math.cos(t) + cv * math.sin(t)).normalized()
        rr = tube_r * (1.0 + 0.14 * math.sin(seed + i * 2.4))
        for j in range(tube_n):
            a = j * 2 * math.pi / tube_n + i * 0.5
            v = p + (radial * math.cos(a) + normal * math.sin(a)) * rr
            verts.append((v.x, v.y, max(v.z, 0.001)))
    for i in range(path_n):
        for j in range(tube_n):
            a = start + i * tube_n + j
            b = start + i * tube_n + (j + 1) % tube_n
            c = start + ((i + 1) % path_n) * tube_n + (j + 1) % tube_n
            d = start + ((i + 1) % path_n) * tube_n + j
            faces.append((a, b, c, d))
            fm.append(mat)

def arc_tube(verts, faces, fm, points, radius, sides, mat, seed=0.0):
    """Tubo ao longo de uma curva (alca, costura levantada), pontas tampadas."""
    pts = [Vector(p) for p in points]
    rings = []
    for i, p in enumerate(pts):
        if i == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            tangent = (pts[-1] - pts[-2]).normalized()
        else:
            tangent = (pts[i + 1] - pts[i - 1]).normalized()
        helper = Vector((0, 0, 1)) if abs(tangent.z) < 0.9 else Vector((1, 0, 0))
        u = tangent.cross(helper).normalized()
        v = tangent.cross(u).normalized()
        r = radius * (1.0 + 0.12 * math.sin(seed + i * 2.2))
        rings.append(ring_verts(p, u, v, r, r * 0.92, sides, twist=i * 0.4,
                                seed=seed + i, amp=0.08))
    tube(verts, faces, fm, rings, sides, lambda r, i: mat,
         cap_start=(tuple(pts[0]), mat, True), cap_end=(tuple(pts[-1]), mat, False))

def dash(verts, faces, fm, center, direction, length, width, height, mat):
    """Ponto de costura / relevo pequeno: caixinha orientada, com volume."""
    d = Vector(direction).normalized()
    helper = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    u = d.cross(helper).normalized()
    v = d.cross(u).normalized()
    c = Vector(center)
    base = len(verts)
    for sd in (-1, 1):
        for su in (-1, 1):
            for sv in (-1, 1):
                verts.append(tuple(c + d * (sd * length / 2) + u * (su * width / 2)
                                   + v * (sv * height / 2)))
    # indices: sd,su,sv em ordem binaria
    quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1),
             (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for q in quads:
        faces.append(tuple(base + i for i in q))
        fm.append(mat)

def extrude_polygon(verts, faces, fm, outline, z_bottom, z_top,
                    mat_top, mat_side, mat_bottom, top_lift=None):
    """Poligono XY extrudado com espessura (espelho, sola, estrela da moeda)."""
    n = len(outline)
    bot = len(verts)
    verts.extend([(x, y, z_bottom) for x, y in outline])
    top = len(verts)
    for i, (x, y) in enumerate(outline):
        lift = top_lift[i] if top_lift else 0.0
        verts.append((x, y, z_top + lift))
    cx = sum(p[0] for p in outline) / n
    cy = sum(p[1] for p in outline) / n
    cap(verts, faces, fm, top, n, (cx, cy, z_top + 0.002), mat_top, flip=False)
    cap(verts, faces, fm, bot, n, (cx, cy, z_bottom - 0.001), mat_bottom, flip=True)
    for i in range(n):
        a, b = bot + i, bot + (i + 1) % n
        c, d = top + (i + 1) % n, top + i
        faces.append((a, b, c, d))
        fm.append(mat_side)

def solid_patch(verts, faces, fm, center, u, v, ru, rv, lift, depth, mat,
                seed=0.0, sides=9):
    """Remendo com espessura: placa levantada com saia descendo ate a superficie."""
    c, uu, vv = Vector(center), Vector(u), Vector(v)
    normal = uu.cross(vv).normalized()
    top_start = len(verts)
    for i in range(sides):
        a = i * 2 * math.pi / sides
        j = 1.0 + 0.20 * math.sin(seed + i * 2.7)
        p = c + uu * (math.cos(a) * ru * j) + vv * (math.sin(a) * rv * j)
        verts.append(tuple(p))
    ci = len(verts)
    verts.append(tuple(c + normal * lift))
    for i in range(sides):
        faces.append((ci, top_start + i, top_start + (i + 1) % sides))
        fm.append(mat)
    bot_start = len(verts)
    for i in range(sides):
        p = Vector(verts[top_start + i]) - normal * depth
        verts.append(tuple(p))
    for i in range(sides):
        a, b = bot_start + i, bot_start + (i + 1) % sides
        cc, d = top_start + (i + 1) % sides, top_start + i
        faces.append((a, b, cc, d))
        fm.append(mat)

# ============================================================
# leather_ball (diametro 0,30) - gomos costurados, murcha, remendo
# desenho original: gomos alternados claros, sem rosto/marca/logo
# ============================================================
def tidy_normals(*objects) -> None:
    """Make every closed shell of the given mesh objects wind consistently, facing outwards."""
    for obj in objects:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()


def build_leather_ball() -> None:
    """Sagging leather ball: two tone panels, sunk seams with cross stitches and a stitched patch, all on the surface.

    Step by step: 1) a closed dented sphere; 2) a ray caster over it, so that seams, stitches and the patch are
    placed on the real surface instead of the ideal sphere; 3) stitches straddle each seam, half sunk.
    """
    clear_scene()
    root = make_root("leather_ball")
    R, CZ, SEG, RINGS = 0.15, 0.142, 16, 10
    verts, faces, fm = [], [], []

    def shape(phi: float, a: float) -> tuple:
        """Ball surface with one deflated dent and a flattened base."""
        dent = math.exp(-((a - 0.7) / 0.6) ** 2) * math.exp(-((phi - 0.25) / 0.55) ** 2)
        r = R * (1.0 - 0.16 * dent)
        z = CZ + R * math.sin(phi) * 0.96 - 0.028 * dent
        if z < 0.012:
            z = 0.012 + (z - 0.012) * 0.25
        return (math.cos(a) * r * math.cos(phi), math.sin(a) * r * math.cos(phi), z)

    lats = [-math.pi / 2 + math.pi * i / RINGS for i in range(1, RINGS)]
    rings = [[shape(phi, i * 2 * math.pi / SEG) for i in range(SEG)] for phi in lats]
    tube(verts, faces, fm, rings, SEG, lambda r, i: 0 if (i // 4) % 2 == 0 else 1,
         cap_start=(shape(-math.pi / 2, 0.0), 0, True), cap_end=(shape(math.pi / 2, 0.0), 1, False))
    tree = BVHTree.FromPolygons([Vector(v) for v in verts], faces)
    centre = Vector((0, 0, CZ))

    def on_surface(direction: Vector) -> tuple:
        """Surface point and outward normal seen from the ball centre."""
        hit, normal, _, _ = tree.ray_cast(centre, direction.normalized())
        return hit, normal

    def seam(directions: list) -> None:
        """A dark sunk cord along the directions, with a pale stitch across every other step."""
        points = [on_surface(d) for d in directions]
        start = len(faces)
        arc_tube(verts, faces, fm, [tuple(p - n * 0.001) for p, n in points], 0.0042, 4, 2, seed=1.0)
        for k in range(1, len(points) - 1, 2):
            p, n = points[k]
            across = n.cross(points[k + 1][0] - points[k - 1][0]).normalized()
            start = len(faces)
            dash(verts, faces, fm, tuple(p + n * 0.003), tuple(across), 0.032, 0.007, 0.006, 1)

    def polar(phi: float, a: float) -> Vector:
        """Unit direction of a latitude and longitude."""
        return Vector((math.cos(phi) * math.cos(a), math.cos(phi) * math.sin(a), math.sin(phi)))

    for a in (0.2, 0.2 + math.pi / 2, 0.2 + math.pi, 0.2 + 3 * math.pi / 2):
        seam([polar(-1.15 + i * 2.3 / 22, a) for i in range(23)])
    # Patch on the camera side: a domed disc following the surface, with stitches around its rim.
    axis = polar(0.45, 1.05)
    tu = axis.orthogonal().normalized()
    tv = axis.cross(tu)
    spokes = [axis + (tu * math.cos(k * 2 * math.pi / 9) + tv * math.sin(k * 2 * math.pi / 9)) * (0.34 + 0.05 * math.sin(k * 2.7))
              for k in range(9)]
    start, base = len(faces), len(verts)
    for lift in (0.006, -0.008):
        for d in [axis] + spokes:
            p, n = on_surface(d)
            verts.append(tuple(p + n * lift))
    for k in range(9):
        a, b = base + 1 + k, base + 1 + (k + 1) % 9
        faces.extend([(base, a, b), (base + 10, b + 10, a + 10), (a, a + 10, b + 10, b)])
        fm.extend([2, 2, 2])
    for k in range(9):
        p, n = on_surface(spokes[k])
        out = (p - on_surface(axis)[0]).normalized()
        start = len(faces)
        dash(verts, faces, fm, tuple(p + n * 0.005), tuple(out), 0.024, 0.007, 0.006, 1)
    body = make_mesh(root, "PART_BODY", verts, faces, fm, ["mat_leather_light", "mat_fiber", "mat_leather_dark"])
    tidy_normals(body)
    add_empty(root, "ANCHOR_GRIP", (0.0, 0.0, 0.295))
    finish_object(root, "leather_ball", [body], (0, 0, 0.14), 0.46)

# ============================================================
# ship_bell (diametro 0,30 x altura 0,34) - latao amassado, badalo
# ============================================================
def build_ship_bell():
    clear_scene()
    root = make_root("ship_bell")
    SEG = 11
    verts, faces, fm = [], [], []
    profile = [(0.150, 0.004), (0.151, 0.030), (0.138, 0.085), (0.120, 0.150),
               (0.098, 0.205), (0.072, 0.248), (0.047, 0.276), (0.020, 0.290)]
    starts = lathe(verts, faces, fm, profile, SEG,
                   lambda r, i: 1 if (r, i) in {(2, 4), (4, 8), (1, 9)} else 0,
                   seed=1.0, amp=0.035, flip=True,
                   dent=(2.2, 0.15, 0.07, 0.020))
    cap(verts, faces, fm, starts[-1], SEG, (0.004, -0.003, 0.296), 0, flip=False)
    # interior fechado: parede interna e cupula (sem badalo, sem buraco)
    inner = [(0.131, 0.006), (0.118, 0.070), (0.092, 0.135), (0.058, 0.185)]
    istarts = lathe(verts, faces, fm, inner, SEG, lambda r, i: 1,
                    seed=4.0, amp=0.03, flip=False)
    cap(verts, faces, fm, istarts[-1], SEG, (0.0, 0.0, 0.205), 1, flip=True)
    for i in range(SEG):  # aro da boca ligando fora/dentro
        a, b = starts[0] + i, starts[0] + (i + 1) % SEG
        c, d = istarts[0] + (i + 1) % SEG, istarts[0] + i
        faces.append((a, d, c, b))
        fm.append(1)
    # aneis levantados do corpo
    tube_loop(verts, faces, fm, (0, 0, 0.052), (1, 0, 0), (0, 1, 0),
              0.146, 0.146, 0.011, 1, path_n=14, tube_n=5, seed=1.0)
    tube_loop(verts, faces, fm, (0, 0, 0.222), (1, 0, 0), (0, 1, 0),
              0.086, 0.086, 0.009, 1, path_n=14, tube_n=5, seed=3.0)
    # alca em arco no topo, com pes grossos
    arc_pts = []
    for k in range(9):
        t = math.pi * k / 8
        arc_pts.append((-math.cos(t) * 0.052, 0.0, 0.288 + math.sin(t) * 0.052))
    arc_tube(verts, faces, fm, arc_pts, 0.0135, 6, 0, seed=2.0)
    bump(verts, faces, fm, (-0.052, 0, 0.282), (0.020, 0.020, 0.022), 1)
    bump(verts, faces, fm, (0.052, 0, 0.282), (0.020, 0.020, 0.022), 1)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_brass", "mat_brass_dark"])
    # badalo: origem no ponto de balanco, geometria relativa a ele
    verts, faces, fm = [], [], []
    rod = [ring_verts((0, 0, -0.01), (1, 0, 0), (0, 1, 0), 0.011, 0.011, 6, seed=1.0),
           ring_verts((0.004, 0, -0.10), (1, 0, 0), (0, 1, 0), 0.010, 0.010, 6,
                      twist=0.4, seed=2.0),
           ring_verts((0.006, 0, -0.165), (1, 0, 0), (0, 1, 0), 0.013, 0.013, 6,
                      twist=0.8, seed=3.0)]
    tube(verts, faces, fm, rod, 6, lambda r, i: 1,
         cap_start=((0, 0, 0.0), 1, True))
    ball_profile = [(0.012, -0.155), (0.034, -0.180), (0.040, -0.205),
                    (0.030, -0.232), (0.010, -0.246)]
    bstarts = lathe(verts, faces, fm, ball_profile, 9, lambda r, i: 0,
                    center=(0.006, 0.0), seed=5.0, amp=0.06, flip=True)
    cap(verts, faces, fm, bstarts[0], 9, (0.006, 0, -0.150), 0, flip=True)
    cap(verts, faces, fm, bstarts[-1], 9, (0.006, 0, -0.250), 0, flip=False)
    clapper = make_mesh(root, "PART_CLAPPER", verts, faces, fm,
                        ["mat_brass", "mat_brass_dark"])
    clapper.location = (0.0, 0.0, 0.262)  # pivo do balanco
    add_empty(root, "ANCHOR_GRIP", (0.0, 0.0, 0.342))
    add_empty(root, "ANCHOR_HIT", (0.0, 0.152, 0.115), (-90, 0, 0))
    add_empty(root, "SOCKET_ATTACHMENT_01", (0.0, 0.0, 0.342))
    finish_object(root, "ship_bell", [body, clapper], (0, 0, 0.16), 0.52)

# ============================================================
# buoy (diametro 0,36 x altura 0,55) - vermelha/branca desbotada
# ============================================================
def build_buoy():
    clear_scene()
    root = make_root("buoy")
    SEG = 11
    verts, faces, fm = [], [], []
    profile = [(0.030, 0.006), (0.095, 0.045), (0.150, 0.120), (0.176, 0.210),
               (0.180, 0.285), (0.162, 0.355), (0.122, 0.415), (0.072, 0.455),
               (0.046, 0.475)]
    # faixas de cor por altura, com desbotado (faces trocadas)
    def band_mat(r, i):
        base = 0 if r in (0, 1, 5, 6) else 1  # vermelho embaixo e no ombro
        if (r, i) in {(1, 3), (5, 7), (3, 9), (2, 5)}:
            return 1 - base
        return base
    starts = lathe(verts, faces, fm, profile, SEG, band_mat, seed=2.0, amp=0.04,
                   flip=True, dent=(4.0, 0.24, 0.08, 0.018))
    cap(verts, faces, fm, starts[0], SEG, (0.006, 0.004, -0.002), 0, flip=True)
    cap(verts, faces, fm, starts[-1], SEG, (0.0, 0.0, 0.482), 1, flip=False)
    # costuras levantadas nas fronteiras das faixas
    for z, r in ((0.158, 0.166), (0.322, 0.174), (0.438, 0.098)):
        tube_loop(verts, faces, fm, (0, 0, z), (1, 0, 0), (0, 1, 0),
                  r, r, 0.010, 2, path_n=14, tube_n=4, seed=z * 10)
    # amarra de corda no pescoco + alca de corda no topo
    tube_loop(verts, faces, fm, (0, 0, 0.462), (1, 0, 0), (0, 1, 0),
              0.058, 0.058, 0.014, 2, path_n=12, tube_n=5, seed=1.0)
    arc_pts = []
    for k in range(9):
        t = math.pi * k / 8
        arc_pts.append((-math.cos(t) * 0.048, 0.0, 0.470 + math.sin(t) * 0.078))
    arc_tube(verts, faces, fm, arc_pts, 0.015, 6, 2, seed=4.0)
    bump(verts, faces, fm, (-0.048, 0, 0.462), (0.022, 0.022, 0.024), 2)
    bump(verts, faces, fm, (0.048, 0, 0.462), (0.022, 0.022, 0.024), 2)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_paint_red", "mat_paint_white", "mat_fiber"])
    add_empty(root, "ANCHOR_GRIP", (0.0, 0.0, 0.548))
    add_empty(root, "SOCKET_ATTACHMENT_01", (0.0, 0.0, 0.548))
    finish_object(root, "buoy", [body], (0, 0, 0.26), 0.72)
# ============================================================
# old_boot (0,32 x 0,14 x 0,26) - couro escuro, sola descolando,
# cano aberto com parede e fundo. Biqueira para +Y (frente).
# ============================================================
def build_old_boot():
    clear_scene()
    root = make_root("old_boot")
    verts, faces, fm = [], [], []
    # cabedal: secoes em arco ao longo do pe
    sections = [(-0.155, 0.056, 0.100), (-0.105, 0.065, 0.118),
                (-0.030, 0.068, 0.088), (0.045, 0.067, 0.072),
                (0.110, 0.060, 0.055), (0.150, 0.045, 0.038),
                (0.168, 0.026, 0.024)]
    ARC = 7
    rings = []
    for si, (y, hw, h) in enumerate(sections):
        ring = []
        for i in range(ARC):
            a = math.pi - math.pi * i / (ARC - 1)
            x = math.cos(a) * hw * (1.0 + 0.05 * math.sin(si * 2.0 + i * 2.4))
            z = 0.026 + math.sin(a) ** 0.8 * h
            ring.append((x, y + 0.004 * math.sin(i * 3.0 + si), z))
        rings.append(ring)
    starts = []
    for ring in rings:
        starts.append(len(verts))
        verts.extend(ring)
    for r in range(len(rings) - 1):
        for i in range(ARC - 1):
            a, b = starts[r] + i, starts[r] + i + 1
            c, d = starts[r + 1] + i + 1, starts[r + 1] + i
            faces.append((a, b, c, d))
            fm.append(1 if (r, i) in {(2, 5), (4, 1)} else 0)
    cap(verts, faces, fm, starts[0], ARC, (0, -0.162, 0.075), 0, flip=True)
    cap(verts, faces, fm, starts[-1], ARC, (0, 0.174, 0.038), 0, flip=False)
    # sola principal (contorno do pe, com espessura), ate antes da biqueira
    outline = [(-0.058, -0.160), (-0.068, -0.100), (-0.071, -0.020),
               (-0.069, 0.055), (-0.060, 0.105), (0.060, 0.105),
               (0.069, 0.055), (0.071, -0.020), (0.068, -0.100),
               (0.058, -0.160)]
    extrude_polygon(verts, faces, fm, outline, 0.004, 0.028, 2, 2, 2)
    # salto gasto
    dash(verts, faces, fm, (0.0, -0.122, 0.020), (0, 1, 0.08),
         0.085, 0.105, 0.042, 2)
    # sola descolando na ponta: aba levantada com espessura
    flap_rows = [(0.088, 0.027, 0.058), (0.128, 0.042, 0.052), (0.170, 0.078, 0.038)]
    COLS = 5
    top_starts = []
    for y, z, hw in flap_rows:
        top_starts.append(len(verts))
        for i in range(COLS):
            x = -hw + 2 * hw * i / (COLS - 1)
            verts.append((x, y, z + 0.006 * (1 - (x / hw) ** 2)))
    bot_starts = []
    for y, z, hw in flap_rows:
        bot_starts.append(len(verts))
        for i in range(COLS):
            x = -hw + 2 * hw * i / (COLS - 1)
            verts.append((x, y, z - 0.013 + 0.006 * (1 - (x / hw) ** 2)))
    for r in range(len(flap_rows) - 1):
        for i in range(COLS - 1):
            a, b = top_starts[r] + i, top_starts[r] + i + 1
            c, d = top_starts[r + 1] + i + 1, top_starts[r + 1] + i
            faces.append((a, b, c, d)); fm.append(2)
            a, b = bot_starts[r] + i, bot_starts[r] + i + 1
            c, d = bot_starts[r + 1] + i + 1, bot_starts[r + 1] + i
            faces.append((a, d, c, b)); fm.append(0)
    for r in range(len(flap_rows)):
        for i in (0, COLS - 1):
            if r < len(flap_rows) - 1:
                faces.append((top_starts[r] + i, bot_starts[r] + i,
                              bot_starts[r + 1] + i, top_starts[r + 1] + i))
                fm.append(2)
    # cano aberto, tombado de leve: parede externa, borda, parede interna, fundo
    SEG = 11
    outer_spec = [(0.000, -0.078, 0.088, 0.063, 0.071),
                  (0.004, -0.080, 0.160, 0.066, 0.074),
                  (0.009, -0.084, 0.218, 0.068, 0.076),
                  (0.014, -0.088, 0.256, 0.070, 0.078)]
    outer_rings = []
    for ri, (cx, cy, z, rx, ry) in enumerate(outer_spec):
        ring = ring_verts((cx, cy, z), (1, 0, 0), (0, 1, 0), rx, ry, SEG,
                          twist=ri * 0.16, seed=ri * 2.0, amp=0.06)
        if ri == len(outer_spec) - 1:
            ring = [(x, y, z + 0.010 * math.sin(i * 2.6)) for i, (x, y, z) in enumerate(ring)]
        outer_rings.append(ring)
    ostarts = tube(verts, faces, fm, outer_rings, SEG,
                   lambda r, i: 1 if (r, i) in {(1, 8), (2, 3)} else 0, flip=True)
    inner_spec = [(0.013, -0.087, 0.248, 0.057, 0.065),
                  (0.008, -0.083, 0.185, 0.054, 0.062),
                  (0.004, -0.080, 0.128, 0.052, 0.060)]
    inner_rings = [ring_verts((cx, cy, z), (1, 0, 0), (0, 1, 0), rx, ry, SEG,
                              twist=0.48 - ri * 0.16, seed=6.0 + ri, amp=0.05)
                   for ri, (cx, cy, z, rx, ry) in enumerate(inner_spec)]
    istarts = tube(verts, faces, fm, inner_rings, SEG, lambda r, i: 1, flip=False)
    cap(verts, faces, fm, istarts[-1], SEG, (0.004, -0.080, 0.122), 1, flip=True)
    for i in range(SEG):  # borda do cano (espessura da parede)
        a, b = ostarts[-1] + i, ostarts[-1] + (i + 1) % SEG
        c, d = istarts[0] + (i + 1) % SEG, istarts[0] + i
        faces.append((a, b, c, d))
        fm.append(0)
    # costura da biqueira levantada + pontos ao longo da sola
    seam_pts = []
    for k in range(7):
        a = math.pi - math.pi * k / 6
        seam_pts.append((math.cos(a) * 0.058, 0.098,
                         0.030 + math.sin(a) ** 0.8 * 0.052))
    arc_tube(verts, faces, fm, seam_pts, 0.006, 5, 2, seed=1.0)
    for side in (-1, 1):
        for k in range(6):
            y = -0.12 + k * 0.042
            dash(verts, faces, fm, (side * 0.068, y, 0.034), (0, 1, 0.1),
                 0.024, 0.008, 0.008, 2)
    # alcinha de puxar atras do cano
    arc_tube(verts, faces, fm,
             [(0.012, -0.158, 0.225), (0.016, -0.182, 0.258), (0.018, -0.160, 0.262)],
             0.008, 5, 0, seed=3.0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_leather_dark", "mat_cloth_dark", "mat_fiber"])
    add_empty(root, "ANCHOR_GRIP", (0.075, -0.085, 0.220), (0, 90, 0))
    add_empty(root, "SOCKET_CONTENT", (0.004, -0.080, 0.130))
    finish_object(root, "old_boot", [body], (0, 0, 0.12), 0.52)

# ============================================================
# old_hat (diametro 0,42 x altura 0,16) - palha, aba desfiada,
# copa amassada, fita escura, interior com parede e fundo
# ============================================================
def build_old_hat():
    clear_scene()
    root = make_root("old_hat")
    SEG = 16
    verts, faces, fm = [], [], []
    # aba ondulada com espessura e entalhes de desfio na borda
    brim_spec = [(0.104, 0.078, 0.004), (0.144, 0.064, 0.008),
                 (0.180, 0.053, 0.012), (0.212, 0.046, 0.016)]
    def brim_ring(r, z, wave, dz=0.0):
        ring = []
        for i in range(SEG):
            a = i * 2 * math.pi / SEG
            rr = r * (1.0 + 0.03 * math.sin(i * 2.39))
            if r > 0.20 and i in (3, 9, 13):
                rr *= 0.90  # mordidas na aba
            ring.append((math.cos(a) * rr, math.sin(a) * rr,
                         z + dz + wave * math.sin(3 * a + 0.7)))
        return ring
    top_rings = [brim_ring(r, z, w) for r, z, w in brim_spec]
    bot_rings = [brim_ring(r, z, w, dz=-0.014) for r, z, w in brim_spec]
    tstarts = tube(verts, faces, fm, top_rings, SEG,
                   lambda r, i: 0, flip=True)
    bstarts = tube(verts, faces, fm, bot_rings, SEG, lambda r, i: 0, flip=False)
    for i in range(SEG):  # borda externa da aba
        a, b = tstarts[-1] + i, tstarts[-1] + (i + 1) % SEG
        c, d = bstarts[-1] + (i + 1) % SEG, bstarts[-1] + i
        faces.append((a, b, c, d))
        fm.append(0)
    # copa amassada (fora) + interior (parede e teto por dentro)
    crown = [(0.112, 0.066), (0.111, 0.108), (0.099, 0.146), (0.072, 0.160)]
    cstarts = lathe(verts, faces, fm, crown, SEG,
                    lambda r, i: 0,
                    seed=3.0, amp=0.045, flip=True, dent=(1.1, 0.13, 0.045, 0.020))
    cap(verts, faces, fm, cstarts[-1], SEG, (0.010, -0.006, 0.146), 0, flip=False)
    inner = [(0.094, 0.062), (0.090, 0.104), (0.078, 0.138)]
    istarts = lathe(verts, faces, fm, inner, SEG, lambda r, i: 1,
                    seed=7.0, amp=0.04, flip=False)
    cap(verts, faces, fm, istarts[-1], SEG, (0.006, -0.004, 0.144), 1, flip=True)
    # fita escura grossa em volta da copa
    band = [(0.119, 0.064), (0.121, 0.088), (0.115, 0.110)]
    lathe(verts, faces, fm, band, SEG, lambda r, i: 1, seed=9.0, amp=0.03, flip=True)
    # fiapos de palha na borda (cunhas grossas, nao laminas)
    for k, i in enumerate((1, 4, 6, 8, 11, 14)):
        a = i * 2 * math.pi / SEG + 0.12
        p = (math.cos(a) * 0.207, math.sin(a) * 0.207,
             0.046 + 0.016 * math.sin(3 * a + 0.7))
        dash(verts, faces, fm, p, (math.cos(a), math.sin(a), -0.25),
             0.022, 0.008, 0.006, 0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_straw", "mat_cloth_dark"])
    add_empty(root, "ANCHOR_GRIP", (0.195, 0.0, 0.055), (0, 90, 0))
    add_empty(root, "SOCKET_CONTENT", (0.0, 0.0, 0.085))
    finish_object(root, "old_hat", [body], (0, 0, 0.08), 0.58)
# ============================================================
# broken_mirror (0,30 x 0,24 x 0,03) - caco deitado, canto de
# moldura de madeira, trincas com volume
# ============================================================
def build_broken_mirror():
    clear_scene()
    root = make_root("broken_mirror")
    verts, faces, fm = [], [], []
    # contorno do caco: dois lados retos (moldura) e borda quebrada irregular
    outline = [(-0.150, -0.120), (0.150, -0.120), (0.150, 0.030),
               (0.085, 0.075), (0.105, 0.120), (0.020, 0.095),
               (-0.045, 0.120), (-0.095, 0.070), (-0.150, 0.095)]
    extrude_polygon(verts, faces, fm, outline, 0.004, 0.020, 0, 1, 1)
    # moldura de madeira num canto: duas barras grossas em L
    dash(verts, faces, fm, (0.0, -0.128, 0.017), (1, 0.02, 0),
         0.335, 0.034, 0.034, 1)
    dash(verts, faces, fm, (0.158, -0.045, 0.017), (0.02, 1, 0),
         0.200, 0.034, 0.034, 1)
    # cantoneira de latao sobre a juncao
    dash(verts, faces, fm, (0.150, -0.120, 0.037), (1, 1, 0),
         0.075, 0.030, 0.008, 2)
    for dx, dy in ((-0.012, -0.012), (0.012, 0.012)):
        bump(verts, faces, fm, (0.150 + dx, -0.120 + dy, 0.040),
             (0.007, 0.007, 0.007), 2)
    # trincas: filetes escuros finos mas com espessura, irradiando de um impacto
    impact = (0.055, 0.010)
    for ang_deg, length in ((15, 0.11), (70, 0.09), (130, 0.13),
                            (195, 0.10), (255, 0.085), (320, 0.12)):
        a = math.radians(ang_deg)
        mid = (impact[0] + math.cos(a) * length / 2,
               impact[1] + math.sin(a) * length / 2, 0.0215)
        dash(verts, faces, fm, mid, (math.cos(a), math.sin(a), 0),
             length, 0.005, 0.003, 1)
    bump(verts, faces, fm, (impact[0], impact[1], 0.020), (0.012, 0.012, 0.008), 1)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_mirror", "mat_wood_dark", "mat_brass"])
    add_empty(root, "ANCHOR_GRIP", (0.0, -0.02, 0.035))
    finish_object(root, "broken_mirror", [body], (0, 0, 0.02), 0.46)

# ============================================================
# old_coin (diametro 0,12 x 0,025) - grossa, borda irregular,
# simbolo original em relevo: estrela de 5 pontas dentro de anel
# ============================================================
def build_old_coin():
    clear_scene()
    root = make_root("old_coin")
    SEG = 15
    verts, faces, fm = [], [], []
    profile = [(0.052, 0.002), (0.059, 0.007), (0.060, 0.016), (0.054, 0.023)]
    starts = lathe(verts, faces, fm, profile, SEG,
                   lambda r, i: 1 if i in (4, 11) else 0,
                   seed=2.0, amp=0.022, flip=True)
    cap(verts, faces, fm, starts[0], SEG, (0.002, -0.002, 0.001), 1, flip=True)
    cap(verts, faces, fm, starts[-1], SEG, (-0.002, 0.002, 0.024), 0, flip=False)
    # anel em relevo
    tube_loop(verts, faces, fm, (0, 0, 0.024), (1, 0, 0), (0, 1, 0),
              0.042, 0.042, 0.0055, 0, path_n=18, tube_n=4, seed=1.0)
    # estrela extrudada (simbolo inventado, sem copiar moeda real)
    star = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        r = 0.030 if k % 2 == 0 else 0.0135
        star.append((math.cos(a) * r, math.sin(a) * r))
    extrude_polygon(verts, faces, fm, star, 0.022, 0.0275, 0, 1, 1)
    # pontinhos em relevo entre anel e borda
    for k in range(7):
        a = k * 2 * math.pi / 7 + 0.3
        bump(verts, faces, fm, (math.cos(a) * 0.051, math.sin(a) * 0.051, 0.022),
             (0.005, 0.005, 0.006), 0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_coin", "mat_brass_dark"])
    add_empty(root, "ANCHOR_GRIP", (0.0, 0.0, 0.032))
    finish_object(root, "old_coin", [body], (0, 0, 0.015), 0.24)

# ============================================================
# pipe_salvage (0,9 x diametro 0,09) - cano de ferro amassado,
# luva numa ponta, outra rasgada com furo visivel. Ao longo de X.
# ============================================================
def build_pipe_salvage():
    clear_scene()
    root = make_root("pipe_salvage")
    SEG = 9
    CZ = 0.052
    verts, faces, fm = [], [], []
    # (x, y, z, raio_y, raio_z) - amassado achata o meio
    spec = [(-0.360, 0.004, 0.000, 0.046, 0.045), (-0.240, -0.006, 0.004, 0.047, 0.046),
            (-0.110, 0.002, -0.002, 0.048, 0.040), (0.020, -0.004, -0.006, 0.049, 0.036),
            (0.150, 0.005, -0.003, 0.047, 0.041), (0.280, -0.003, 0.002, 0.046, 0.045),
            (0.400, 0.004, 0.004, 0.045, 0.044), (0.450, 0.000, 0.005, 0.044, 0.043)]
    rings = []
    for ri, (x, y, dz, ry, rz) in enumerate(spec):
        ring = ring_verts((x, y, CZ + dz), (0, 1, 0), (0, 0, 1), ry, rz, SEG,
                          twist=ri * 0.22, seed=ri * 2.0, amp=0.07)
        if ri == len(spec) - 1:  # boca rasgada: x varia por vertice
            ring = [(x + 0.018 * math.sin(i * 2.7) - 0.008, yy, zz)
                    for i, (x, yy, zz) in enumerate(ring)]
        rings.append(ring)
    rust = {(1, 3), (2, 3), (3, 7), (5, 2), (6, 5), (4, 0)}
    starts = tube(verts, faces, fm, rings, SEG,
                  lambda r, i: 1 if (r, i) in rust else 0)
    # interior da boca rasgada (furo visivel, parede com espessura)
    inner = [ring_verts((0.438, 0.000, CZ + 0.005), (0, 1, 0), (0, 0, 1),
                        0.034, 0.033, SEG, twist=1.54, seed=9.0, amp=0.08),
             ring_verts((0.340, 0.002, CZ + 0.003), (0, 1, 0), (0, 0, 1),
                        0.033, 0.032, SEG, twist=1.76, seed=11.0, amp=0.08),
             ring_verts((0.270, -0.002, CZ + 0.001), (0, 1, 0), (0, 0, 1),
                        0.030, 0.029, SEG, twist=1.98, seed=13.0, amp=0.10)]
    istarts = tube(verts, faces, fm, inner, SEG, lambda r, i: 1, flip=True)
    cap(verts, faces, fm, istarts[-1], SEG, (0.262, -0.002, CZ), 1, flip=False)
    for i in range(SEG):  # labio rasgado ligando fora/dentro
        a, b = starts[-1] + i, starts[-1] + (i + 1) % SEG
        c, d = istarts[0] + (i + 1) % SEG, istarts[0] + i
        faces.append((a, b, c, d))
        fm.append(1)
    # luva na outra ponta: tubo mais grosso, boca aberta com interior
    sleeve = [ring_verts((-0.455, 0.004, CZ), (0, 1, 0), (0, 0, 1),
                         0.063, 0.062, SEG, seed=3.0, amp=0.05),
              ring_verts((-0.395, 0.006, CZ + 0.002), (0, 1, 0), (0, 0, 1),
                         0.065, 0.064, SEG, twist=0.2, seed=5.0, amp=0.05),
              ring_verts((-0.305, 0.002, CZ + 0.001), (0, 1, 0), (0, 0, 1),
                         0.062, 0.061, SEG, twist=0.4, seed=7.0, amp=0.06)]
    sstarts = tube(verts, faces, fm, sleeve, SEG,
                   lambda r, i: 1 if (r, i) in {(0, 6), (1, 2)} else 0)
    sinner = [ring_verts((-0.452, 0.004, CZ), (0, 1, 0), (0, 0, 1),
                         0.050, 0.049, SEG, seed=4.0, amp=0.05),
              ring_verts((-0.380, 0.005, CZ + 0.002), (0, 1, 0), (0, 0, 1),
                         0.048, 0.047, SEG, twist=0.2, seed=6.0, amp=0.05)]
    sistarts = tube(verts, faces, fm, sinner, SEG, lambda r, i: 1, flip=True)
    cap(verts, faces, fm, sistarts[-1], SEG, (-0.372, 0.005, CZ), 1, flip=True)
    for i in range(SEG):
        a, b = sstarts[0] + i, sstarts[0] + (i + 1) % SEG
        c, d = sistarts[0] + (i + 1) % SEG, sistarts[0] + i
        faces.append((a, d, c, b))
        fm.append(0)
    # aneis levantados da luva + crostas de ferrugem com volume
    for x in (-0.425, -0.335):
        tube_loop(verts, faces, fm, (x, 0.004, CZ + 0.001), (0, 1, 0), (0, 0, 1),
                  0.064, 0.063, 0.008, 1, path_n=12, tube_n=4, seed=x * 20)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_iron", "mat_rust"])
    add_empty(root, "ANCHOR_GRIP", (-0.22, 0.0, CZ + 0.048))
    add_empty(root, "ANCHOR_GRIP_02", (0.22, 0.0, CZ + 0.048))
    add_empty(root, "SOCKET_ATTACHMENT_01", (-0.46, 0.004, CZ), (0, -90, 0))
    add_empty(root, "SOCKET_ATTACHMENT_02", (0.46, 0.0, CZ + 0.005), (0, 90, 0))
    finish_object(root, "pipe_salvage", [body], (0, 0, 0.05), 1.10)

# ============================================================
# imagem das oito juntas + boneco cinza de 1,7 m (so render)
# ============================================================
def build_group_preview():
    clear_scene()
    layout = [  # nome, posicao, rotacao Z em graus
        ("buoy", (-0.85, 0.45, 0.0), 0),
        ("ship_bell", (-0.15, 0.78, 0.0), 0),
        ("leather_ball", (0.55, 0.78, 0.0), 20),
        ("old_hat", (1.28, 0.38, 0.0), 0),
        ("pipe_salvage", (-0.78, -0.48, 0.0), 18),
        ("old_boot", (0.38, -0.58, 0.0), -28),
        ("broken_mirror", (1.02, -0.22, 0.0), 24),
        ("old_coin", (0.78, -0.88, 0.0), 0),
    ]
    for name, pos, rot_z in layout:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT_DIR, name + ".glb"))
        new = [o for o in bpy.data.objects if o not in before]
        for r in [o for o in new if o.parent is None]:
            r.location = pos
            r.rotation_euler = (0, 0, math.radians(rot_z))
    gray = bpy.data.materials.new("mannequin_gray")
    gray.use_nodes = True
    gray.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = \
        srgb_to_linear("#9AA0A6")
    gray.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    mx, my = 0.12, -0.12
    def prim(kind, loc, scale):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, location=loc)
        o = bpy.context.active_object
        o.scale = scale
        o.data.materials.append(gray)
        for p in o.data.polygons:
            p.use_smooth = False
    def limb(loc, radius, depth, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=radius, depth=depth,
                                            location=loc)
        o = bpy.context.active_object
        o.rotation_euler = tuple(math.radians(d) for d in rot)
        o.data.materials.append(gray)
        for p in o.data.polygons:
            p.use_smooth = False
    limb((mx - 0.11, my, 0.41), 0.075, 0.82)
    limb((mx + 0.11, my, 0.41), 0.075, 0.82)
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=0.145, radius2=0.205,
                                    depth=0.58, location=(mx, my, 1.10))
    torso = bpy.context.active_object
    torso.scale = (1.0, 0.72, 1.0)
    torso.data.materials.append(gray)
    for p in torso.data.polygons:
        p.use_smooth = False
    limb((mx - 0.29, my, 1.04), 0.055, 0.62, rot=(0, 12, 0))
    limb((mx + 0.29, my, 1.04), 0.055, 0.62, rot=(0, -12, 0))
    prim("sphere", (mx, my, 1.54), (0.16, 0.15, 0.17))
    render_preview("wilson_salvage_preview.png", Vector((0.10, 0.0, 0.42)),
                   3.7, 1400, 1000, 80)

if __name__ == "__main__":
    build_leather_ball()
    build_ship_bell()
    build_buoy()
    build_old_boot()
    build_old_hat()
    build_broken_mirror()
    build_old_coin()
    build_pipe_salvage()
    build_group_preview()
    print("OK: lote de achados completo em", OUT_DIR)
