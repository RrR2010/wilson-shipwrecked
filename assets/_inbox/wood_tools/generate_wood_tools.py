"""
Wilson Shipwrecked - lote madeira/ferramenta (5 objetos)
Rodar: blender --background --python build_wilson_batch.py
Gera ao lado deste script, para cada objeto: <nome>.glb, <nome>.blend,
<nome>_preview.png, e no fim wilson_batch_preview.png (os cinco juntos,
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
    "mat_wood": "#B08048", "mat_wood_dark": "#7A5230",
    "mat_wood_cut": "#D2A56C", "mat_wood_bleached": "#BFB29B",
    "mat_flint": "#555A60", "mat_fiber": "#B89A63", "mat_moss": "#6E8B3D",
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
    min_z = min(v.co.z for obj in meshes for v in obj.data.vertices)
    if min_z < 0:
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
        render_preview(name + "_preview.png", Vector(target), ortho, 900, 720, 64)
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

# ============================================================
# hatchet (0,6 m, 200-500 tri) - mesma peca aprovada
# ============================================================
def build_hatchet():
    clear_scene()
    root = make_root("hatchet")
    CZ = 0.047
    # cabo
    rings_spec = [
        (-0.300, 0.004, 0.002, 0.030, 0.00), (-0.225, -0.003, 0.005, 0.028, 0.18),
        (-0.145, 0.005, 0.001, 0.029, 0.31), (-0.060, 0.001, -0.003, 0.026, 0.47),
        (0.030, -0.004, 0.002, 0.025, 0.60), (0.115, 0.002, 0.004, 0.026, 0.78),
        (0.195, 0.000, 0.001, 0.024, 0.92), (0.250, -0.002, 0.000, 0.022, 1.05),
    ]
    verts, faces, fm = [], [], []
    rings = [ring_verts((ox, y, CZ + oz), (1, 0, 0), (0, 0, 1), r * 1.08, r * 0.94,
                        6, twist=tw, seed=ri * 1.3, amp=0.09)
             for ri, (y, ox, oz, r, tw) in enumerate(rings_spec)]
    dark = {(0, 2), (1, 2), (2, 3), (3, 1), (3, 2), (4, 1), (5, 4), (6, 0), (6, 5)}
    tube(verts, faces, fm, rings, 6, lambda r, i: 1 if (r, i) in dark else 0,
         cap_start=((0.010, -0.308, CZ - 0.002), 0, True),
         cap_end=((0.004, 0.256, CZ - 0.004), 0, False))
    bump(verts, faces, fm, (0.030, -0.146, CZ + 0.002), (0.014, 0.018, 0.020), 1)
    handle = make_mesh(root, "PART_HANDLE", verts, faces, fm,
                       ["mat_wood", "mat_wood_dark"])
    # cabeca de silex em cunha
    sections = [(-0.098, 0.208, 0.068, 0.035), (-0.035, 0.202, 0.082, 0.042),
                (0.045, 0.198, 0.077, 0.033), (0.118, 0.204, 0.072, 0.019),
                (0.178, 0.196, 0.066, 0.006)]
    verts, faces, fm = [], [], []
    rings = []
    for si, (x, cy, hy, hz) in enumerate(sections):
        ring = ring_verts((x, cy, CZ), (0, 1, 0), (0, 0, 1), hy, hz, 8,
                          twist=0.22, seed=si * 2.1, amp=0.10)
        ring = [list(p) for p in ring]
        if si == 3:
            ring[1][1] -= 0.018
        if si == 4:
            ring[0][1] -= 0.014
        rings.append([tuple(p) for p in ring])
    tube(verts, faces, fm, rings, 8, lambda r, i: 0, flip=True,
         cap_start=((-0.104, 0.216, CZ - 0.005), 0, False),
         cap_end=((0.182, 0.204, CZ - 0.005), 0, True))
    head = make_mesh(root, "PART_HEAD", verts, faces, fm, ["mat_flint"])
    # amarra de corda grossa
    verts, faces, fm = [], [], []
    def rope_loop(center, axis_u, axis_v, ru, rv, rope_r, tilt_u=0.0, tilt_v=0.0):
        path_n, tube_n = 9, 5
        start = len(verts)
        cu, cv = Vector(axis_u), Vector(axis_v)
        normal = cu.cross(cv).normalized()
        for i in range(path_n):
            t = i * 2 * math.pi / path_n
            p = (Vector(center) + cu * (math.cos(t) * ru) + cv * (math.sin(t) * rv)
                 + normal * (math.sin(t) * tilt_u + math.cos(t) * tilt_v))
            radial = (cu * math.cos(t) + cv * math.sin(t)).normalized()
            rr = rope_r * (1.0 + 0.16 * math.sin(i * 2.4))
            for j in range(tube_n):
                a = j * 2 * math.pi / tube_n + i * 0.55
                v = p + (radial * math.cos(a) + normal * math.sin(a)) * rr
                verts.append((v.x, v.y, max(v.z, 0.001)))
        for i in range(path_n):
            for j in range(tube_n):
                a = start + i * tube_n + j
                b = start + i * tube_n + (j + 1) % tube_n
                c = start + ((i + 1) % path_n) * tube_n + (j + 1) % tube_n
                d = start + ((i + 1) % path_n) * tube_n + j
                faces.append((a, b, c, d))
                fm.append(1 if (i + j) % 7 == 3 else 0)
    rope_loop((0.0, 0.045, CZ), (1, 0, 0), (0, 0, 1), 0.039, 0.034, 0.0155, tilt_u=0.012)
    rope_loop((0.0, 0.098, CZ), (1, 0, 0), (0, 0, 1), 0.040, 0.035, 0.0160, tilt_u=-0.013)
    rope_loop((-0.012, 0.200, CZ), (0, 1, 0), (0, 0, 1), 0.094, 0.050, 0.0140, tilt_v=0.014)
    bump(verts, faces, fm, (0.042, 0.072, CZ + 0.032), (0.016, 0.015, 0.020), 0)
    binding = make_mesh(root, "PART_BINDING", verts, faces, fm,
                        ["mat_fiber", "mat_wood_dark"])
    add_empty(root, "ANCHOR_GRIP", (0.0, -0.185, CZ), (-90, 0, 0))
    add_empty(root, "SOCKET_HANDLE", (0.0, 0.200, CZ), (-90, 0, 0))
    add_empty(root, "SOCKET_TOOL_HEAD", (0.030, 0.200, CZ), (0, 90, 0))
    add_empty(root, "SOCKET_BINDING", (0.0, 0.145, CZ), (-90, 0, 0))
    finish_object(root, "hatchet", [handle, head, binding], (0.02, -0.01, 0.04), 0.70)

# ============================================================
# driftwood (1,1 x 0,22 x 0,2 m, 150-400 tri)
# ============================================================
def tidy_normals(*objects) -> None:
    """Make every closed shell of the given mesh objects wind consistently, facing outwards."""
    for obj in objects:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()


def add_cracks(verts: list, faces: list, fm: list) -> None:
    """Long dark splits following the driftwood surface (closed wedges, so they read from the game camera).

    Step by step: 1) ray cast from the log axis outwards along each crack; 2) build a triangular section that
    is widest in the middle, its two lips just above the bark and its keel buried.
    """
    tree = BVHTree.FromPolygons([Vector(v) for v in verts], faces)
    # (start x, end x, angle around the log in degrees: 90 is the top, 0 the +Y side, largest width)
    for x0, x1, degrees, width in ((-0.50, -0.14, 72, 0.015), (-0.20, 0.30, 112, 0.012), (0.05, 0.40, 45, 0.016),
                                   (0.28, 0.54, 95, 0.011), (-0.46, -0.24, 25, 0.010), (-0.05, 0.18, 70, 0.008)):
        points = []
        for i in range(7):
            x = x0 + (x1 - x0) * i / 6
            a = math.radians(degrees + 5 * math.sin(i * 2.7 + x0 * 20))
            out = Vector((0, math.cos(a), math.sin(a)))
            hit, normal, _, _ = tree.ray_cast(Vector((x, 0, 0.095)), out)
            points.append((hit, normal))
        base = len(verts)
        for i, (p, n) in enumerate(points):
            side = n.cross(Vector((1, 0, 0))).normalized() * width / 2 * (0.15 + math.sin(math.pi * i / 6))
            verts.extend([tuple(p + n * 0.0035 - side), tuple(p + n * 0.0035 + side), tuple(p - n * 0.012)])
        first = len(faces)
        faces.append((base, base + 2, base + 1))
        for i in range(6):
            for j in range(3):
                a, b = base + i * 3 + j, base + i * 3 + (j + 1) % 3
                faces.append((a, b, b + 3, a + 3))
        faces.append((base + 18, base + 19, base + 20))
        fm.extend([1] * (len(faces) - first))


def build_driftwood():
    clear_scene()
    root = make_root("driftwood")
    # (x, y, z, raio_y, raio_z, torcao) - gasto, afunila nas pontas, leve curva
    spec = [
        (-0.55, 0.010, 0.085, 0.075, 0.070, 0.0), (-0.42, -0.012, 0.098, 0.098, 0.090, 0.25),
        (-0.28, 0.008, 0.105, 0.108, 0.098, 0.45), (-0.12, -0.006, 0.100, 0.102, 0.094, 0.70),
        (0.04, 0.012, 0.108, 0.110, 0.100, 0.95), (0.20, -0.010, 0.102, 0.104, 0.095, 1.20),
        (0.36, 0.006, 0.096, 0.096, 0.088, 1.45), (0.48, -0.004, 0.088, 0.084, 0.078, 1.65),
        (0.55, 0.008, 0.080, 0.068, 0.064, 1.85),
    ]
    verts, faces, fm = [], [], []
    rings = [ring_verts((x, y, z), (0, 1, 0), (0, 0, 1), ry, rz, 7,
                        twist=tw, seed=ri * 1.9, amp=0.13)
             for ri, (x, y, z, ry, rz, tw) in enumerate(spec)]
    # rachas longitudinais escuras + manchas gastas
    crack = set()  # racha vem da geometria/sombra, sem faixa pintada
    tube(verts, faces, fm, rings, 7, lambda r, i: 1 if (r, i) in crack else 0,
         cap_start=((-0.565, 0.018, 0.078), 2, False),
         cap_end=((0.562, 0.002, 0.086), 2, True))
    # tocos de galho quebrados
    stub(verts, faces, fm, (-0.30, 0.02, 0.17), (-0.35, 0.25, 1.0), 0.13, 0.042, 0.026,
         6, 0, 2, seed=1.0)
    stub(verts, faces, fm, (0.16, -0.05, 0.16), (0.45, -0.55, 0.85), 0.10, 0.036, 0.022,
         6, 0, 2, seed=3.0)
    stub(verts, faces, fm, (0.42, 0.05, 0.13), (0.7, 0.6, 0.45), 0.085, 0.030, 0.018,
         6, 0, 2, seed=5.0)
    # lascas nas pontas
    bump(verts, faces, fm, (-0.52, -0.05, 0.13), (0.05, 0.02, 0.03), 0)
    bump(verts, faces, fm, (0.50, 0.06, 0.05), (0.045, 0.018, 0.025), 1)
    add_cracks(verts, faces, fm)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_wood_bleached", "mat_wood_dark", "mat_wood_cut"])
    tidy_normals(body)
    add_empty(root, "ANCHOR_GRIP", (-0.25, 0.0, 0.20))
    add_empty(root, "ANCHOR_GRIP_02", (0.25, 0.0, 0.20))
    add_empty(root, "SOCKET_ATTACHMENT_01", (-0.56, 0.01, 0.085), (0, -90, 0))
    add_empty(root, "SOCKET_ATTACHMENT_02", (0.56, 0.008, 0.080), (0, 90, 0))
    finish_object(root, "driftwood", [body], (0, 0, 0.10), 1.35)

# ============================================================
# pole (1,2 m x diametro 0,07, 60-200 tri)
# ============================================================
def build_pole():
    clear_scene()
    root = make_root("pole")
    CZ = 0.036
    spec = [  # (y, x, z, raio, torcao) - levemente torta, afunila pra ponta
        (-0.60, 0.006, 0.000, 0.037, 0.0), (-0.45, -0.008, 0.004, 0.036, 0.22),
        (-0.30, 0.004, -0.002, 0.037, 0.42), (-0.14, -0.010, 0.003, 0.035, 0.65),
        (0.02, -0.002, -0.003, 0.034, 0.85), (0.18, 0.008, 0.002, 0.033, 1.05),
        (0.34, 0.002, -0.002, 0.032, 1.28), (0.48, -0.006, 0.001, 0.030, 1.48),
        (0.60, -0.002, 0.000, 0.028, 1.70),
    ]
    verts, faces, fm = [], [], []
    rings = [ring_verts((ox, y, CZ + oz), (1, 0, 0), (0, 0, 1), r * 1.06, r * 0.95,
                        6, twist=tw, seed=ri * 1.6, amp=0.10)
             for ri, (y, ox, oz, r, tw) in enumerate(spec)]
    dark = {(1, 3), (3, 1), (4, 1), (6, 4)}
    tube(verts, faces, fm, rings, 6, lambda r, i: 1 if (r, i) in dark else 0,
         cap_start=((0.012, -0.610, CZ - 0.005), 2, True),   # corte a golpes
         cap_end=((0.004, 0.608, CZ + 0.004), 2, False))
    bump(verts, faces, fm, (0.032, -0.22, CZ + 0.010), (0.012, 0.016, 0.016), 1)
    stub(verts, faces, fm, (-0.012, 0.26, CZ + 0.014), (-0.62, 0.15, 0.78), 0.072,
         0.021, 0.012, 5, 0, 2, seed=2.0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_wood", "mat_wood_dark", "mat_wood_cut"])
    add_empty(root, "ANCHOR_GRIP", (0.0, -0.35, CZ), (-90, 0, 0))
    add_empty(root, "SOCKET_TOOL_HEAD", (-0.002, 0.60, CZ), (-90, 0, 0))
    add_empty(root, "SOCKET_BINDING", (-0.004, 0.47, CZ), (-90, 0, 0))
    finish_object(root, "pole", [body], (0, 0, 0.04), 1.35)

# ============================================================
# old_stump (diametro 0,6 x altura 0,45, 250-600 tri) - banco
# ============================================================
def build_old_stump():
    clear_scene()
    root = make_root("old_stump")
    SIDES = 12
    # (z, raio_x, raio_y, torcao) - base abre em raizes, topo irregular
    spec = [(0.00, 0.345, 0.330, 0.0), (0.07, 0.315, 0.300, 0.14),
            (0.18, 0.295, 0.285, 0.28), (0.30, 0.288, 0.278, 0.42),
            (0.40, 0.292, 0.282, 0.55), (0.445, 0.298, 0.288, 0.66)]
    verts, faces, fm = [], [], []
    rings = []
    for ri, (z, rx, ry, tw) in enumerate(spec):
        ring = ring_verts((0.006 * math.sin(ri * 2.0), 0.005 * math.cos(ri * 1.6), z),
                          (1, 0, 0), (0, 1, 0), rx, ry, SIDES,
                          twist=tw, seed=ri * 2.3, amp=0.07)
        if ri == len(spec) - 1:  # corte irregular: altura varia por vertice
            ring = [(x, y, z + 0.012 * math.sin(i * 2.8)) for i, (x, y, z) in enumerate(ring)]
        rings.append(ring)
    bark = {(0, 3), (1, 3), (1, 8), (2, 8), (2, 5), (3, 5), (3, 10), (4, 1), (0, 7)}
    starts = tube(verts, faces, fm, rings, SIDES,
                  lambda r, i: 1 if (r, i) in bark else 0, flip=True)
    # topo: aneis concentricos em geometria, alternando corte/escuro
    top_ring = rings[-1]
    prev_start = starts[-1]
    for band, (scale, mat) in enumerate([(0.78, 2), (0.56, 1), (0.36, 2), (0.18, 1)]):
        ring = [(x * scale, y * scale, 0.448 + 0.010 * math.sin(i * 2.8 + band))
                for i, (x, y, z) in enumerate(top_ring)]
        start = len(verts)
        verts.extend(ring)
        for i in range(SIDES):
            a = prev_start + i
            b = prev_start + (i + 1) % SIDES
            c = start + (i + 1) % SIDES
            d = start + i
            faces.append((a, b, c, d))
            fm.append(mat)
        prev_start = start
    cap(verts, faces, fm, prev_start, SIDES, (0.008, -0.006, 0.452), 2, flip=False)
    # raizes curtas abrindo na base (cunhas radiais)
    for k, ang_deg in enumerate([15, 85, 150, 215, 290, 335]):
        a = math.radians(ang_deg)
        dx, dy = math.cos(a), math.sin(a)
        px, py = -dy, dx
        reach = 0.365 + 0.020 * math.sin(k * 2.6)
        w0, w1 = 0.105, 0.062
        base = len(verts)
        verts += [
            (dx * 0.24 + px * w0, dy * 0.24 + py * w0, 0.10),
            (dx * 0.24 - px * w0, dy * 0.24 - py * w0, 0.09),
            (dx * reach - px * w1, dy * reach - py * w1, 0.005),
            (dx * reach + px * w1, dy * reach + py * w1, 0.005),
            (dx * 0.32, dy * 0.32, 0.115),
        ]
        for f in [(0, 4, 3), (4, 2, 3), (1, 4, 0), (1, 2, 4), (0, 3, 2), (0, 2, 1)]:
            faces.append(tuple(base + i for i in f))
            fm.append(1 if k % 2 else 0)
    # toco de galho lateral + lasca
    stub(verts, faces, fm, (0.22, -0.13, 0.28), (0.78, -0.35, 0.52), 0.085,
         0.040, 0.027, 6, 0, 2, seed=4.0)
    bump(verts, faces, fm, (-0.27, 0.10, 0.22), (0.03, 0.035, 0.04), 1)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_wood", "mat_wood_dark", "mat_wood_cut"])
    add_empty(root, "ANCHOR_SIT", (0.0, 0.0, 0.46))
    add_empty(root, "ANCHOR_APPROACH", (0.0, 0.58, 0.0), (-90, 0, 0))
    add_empty(root, "ANCHOR_GROW_01", (0.36, 0.10, 0.08), (0, 90, 0))
    add_empty(root, "ANCHOR_GROW_02", (-0.36, -0.06, 0.08), (0, -90, 0))
    finish_object(root, "old_stump", [body], (0, 0, 0.22), 1.05)

# ============================================================
# rotten_log (1,6 x 0,45 x 0,4 m, 300-800 tri) - sem cogumelos
# ============================================================
def build_rotten_log():
    clear_scene()
    root = make_root("rotten_log")
    SIDES = 9
    spec = [  # (x, y, z, raio_y, raio_z, torcao)
        (-0.80, 0.012, 0.190, 0.205, 0.185, 0.0), (-0.62, -0.014, 0.205, 0.225, 0.200, 0.22),
        (-0.44, 0.008, 0.198, 0.218, 0.195, 0.44), (-0.26, -0.008, 0.210, 0.228, 0.202, 0.66),
        (-0.08, 0.010, 0.200, 0.220, 0.196, 0.88), (0.10, -0.012, 0.208, 0.226, 0.200, 1.10),
        (0.28, 0.006, 0.196, 0.216, 0.192, 1.32), (0.46, -0.006, 0.204, 0.222, 0.198, 1.54),
        (0.64, 0.010, 0.196, 0.214, 0.190, 1.76), (0.80, -0.004, 0.188, 0.200, 0.180, 1.98),
    ]
    verts, faces, fm = [], [], []
    rings = [ring_verts((x, y, z), (0, 1, 0), (0, 0, 1), ry, rz, SIDES,
                        twist=tw, seed=ri * 2.0, amp=0.11)
             for ri, (x, y, z, ry, rz, tw) in enumerate(spec)]
    # casca escura dominante, madeira aparecendo onde a casca caiu
    bare = {(1, 2), (2, 2), (4, 6), (5, 6), (7, 3), (3, 8), (6, 0)}
    starts = tube(verts, faces, fm, rings, SIDES,
                  lambda r, i: 1 if (r, i) in bare else 0,
                  cap_start=((-0.815, 0.020, 0.182), 2, False))
    # ponta oca (+X): aro, parede interna escura e fundo
    rim = ring_verts((0.795, -0.004, 0.188), (0, 1, 0), (0, 0, 1), 0.145, 0.128,
                     SIDES, twist=1.98, seed=9.0, amp=0.12)
    inner1 = ring_verts((0.66, 0.002, 0.190), (0, 1, 0), (0, 0, 1), 0.132, 0.116,
                        SIDES, twist=2.15, seed=11.0, amp=0.12)
    inner2 = ring_verts((0.55, -0.002, 0.186), (0, 1, 0), (0, 0, 1), 0.105, 0.092,
                        SIDES, twist=2.35, seed=13.0, amp=0.14)
    hollow_starts = []
    for ring in (rim, inner1, inner2):
        hollow_starts.append(len(verts))
        verts.extend(ring)
    for i in range(SIDES):  # aro da boca (madeira podre clara)
        a = starts[-1] + i
        b = starts[-1] + (i + 1) % SIDES
        c = hollow_starts[0] + (i + 1) % SIDES
        d = hollow_starts[0] + i
        faces.append((a, b, c, d))
        fm.append(2)
    connect(verts, faces, fm, hollow_starts, SIDES, lambda r, i: 0, flip=True)
    cap(verts, faces, fm, hollow_starts[-1], SIDES, (0.53, 0.0, 0.184), 0, flip=False)
    # placas de casca soltando (levantadas da superficie)
    for k, (x, ang) in enumerate([(-0.55, 0.9), (-0.20, 1.25), (0.18, 0.75),
                                  (0.52, 1.15), (-0.38, 0.35), (0.36, 0.30)]):
        cy, cz = math.cos(ang) * 0.215, 0.20 + math.sin(ang) * 0.195
        plate(verts, faces, fm, (x, cy, cz), (1, 0, 0),
              (0, -math.sin(ang), math.cos(ang)), 0.13, 0.075, 0.022, 0, seed=k * 2.2)
    # placas de musgo em cima
    for k, (x, y, r) in enumerate([(-0.58, 0.05, 0.13), (-0.30, -0.08, 0.16),
                                   (-0.02, 0.07, 0.12), (0.24, -0.05, 0.15),
                                   (0.50, 0.06, 0.11), (0.68, -0.04, 0.09),
                                   (-0.72, -0.03, 0.09)]):
        z = 0.20 + math.sqrt(max(0.0, 0.195 ** 2 - y ** 2)) - 0.012
        plate(verts, faces, fm, (x, y, z), (1, 0, 0), (0, 1, 0),
              r, r * 0.72, 0.018, 3, seed=k * 3.1)
    stub(verts, faces, fm, (-0.48, -0.16, 0.28), (-0.3, -0.7, 0.65), 0.12,
         0.045, 0.028, 6, 0, 2, seed=6.0)
    bump(verts, faces, fm, (0.05, 0.20, 0.16), (0.05, 0.025, 0.035), 0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_wood_dark", "mat_wood", "mat_wood_cut", "mat_moss"])
    add_empty(root, "ANCHOR_APPROACH", (0.0, 0.55, 0.0), (-90, 0, 0))
    add_empty(root, "ANCHOR_GROW_01", (-0.32, -0.04, 0.42))
    add_empty(root, "ANCHOR_GROW_02", (0.30, 0.03, 0.41))
    finish_object(root, "rotten_log", [body], (0, 0, 0.20), 1.95)

# ============================================================
# imagem dos cinco juntos + boneco cinza de 1,7 m (so render)
# ============================================================
def build_group_preview():
    clear_scene()
    layout = [  # nome, posicao, rotacao Z em graus
        ("rotten_log", (-1.18, 0.58, 0.0), 4),
        ("old_stump", (1.22, 0.48, 0.0), 0),
        ("driftwood", (-1.38, -0.28, 0.0), -7),
        ("pole", (0.02, -0.72, 0.0), 32),
        ("hatchet", (1.08, -0.64, 0.0), -24),
    ]
    for name, pos, rot_z in layout:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT_DIR, name + ".glb"))
        new = [o for o in bpy.data.objects if o not in before]
        roots = [o for o in new if o.parent is None]
        for r in roots:
            r.location = pos
            r.rotation_euler = (0, 0, math.radians(rot_z))
    # boneco cinza simples, 1,7 m
    gray = bpy.data.materials.new("mannequin_gray")
    gray.use_nodes = True
    gray.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = \
        srgb_to_linear("#9AA0A6")
    gray.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    mx, my = 0.38, 0.42
    def prim(kind, loc, scale, rot=(0, 0, 0)):
        if kind == "sphere":
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, location=loc)
        elif kind == "cone":
            bpy.ops.mesh.primitive_cone_add(vertices=10, location=loc)
        else:
            bpy.ops.mesh.primitive_cylinder_add(vertices=10, location=loc)
        o = bpy.context.active_object
        o.scale = scale
        o.rotation_euler = tuple(math.radians(d) for d in rot)
        o.data.materials.append(gray)
        for p in o.data.polygons:
            p.use_smooth = False
        return o
    def limb(loc, radius, depth, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=radius, depth=depth,
                                            location=loc)
        o = bpy.context.active_object
        o.rotation_euler = tuple(math.radians(d) for d in rot)
        o.data.materials.append(gray)
        for p in o.data.polygons:
            p.use_smooth = False
    limb((mx - 0.11, my, 0.41), 0.075, 0.82)                 # pernas
    limb((mx + 0.11, my, 0.41), 0.075, 0.82)
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=0.145, radius2=0.205,
                                    depth=0.58, location=(mx, my, 1.10))  # tronco
    torso = bpy.context.active_object
    torso.scale = (1.0, 0.72, 1.0)
    torso.data.materials.append(gray)
    for p in torso.data.polygons:
        p.use_smooth = False
    limb((mx - 0.29, my, 1.04), 0.055, 0.62, rot=(0, 12, 0))   # bracos
    limb((mx + 0.29, my, 1.04), 0.055, 0.62, rot=(0, -12, 0))
    prim("sphere", (mx, my, 1.54), (0.16, 0.15, 0.17))         # cabeca, topo ~1,71
    render_preview("wilson_batch_preview.png", Vector((0.0, 0.05, 0.35)),
                   4.15, 1400, 1000, 96)

if __name__ == "__main__":
    build_hatchet()
    build_driftwood()
    build_pole()
    build_old_stump()
    build_rotten_log()
    build_group_preview()
    print("OK: lote completo em", OUT_DIR)
