"""
Wilson Shipwrecked - hatchet (primeira peca do lote, para aprovacao)
Rodar: blender --background --python build_hatchet.py
Gera, ao lado deste script: hatchet.glb, hatchet.blend, hatchet_preview.png
Convencao: 1 unidade = 1 m, Z para cima, +Y frente, +X direita.
Objeto deitado, origem no centro do contato com o chao, Z minimo = 0.
Semente fixa: toda a irregularidade vem de listas deterministicas abaixo.
"""
import bpy
import math
import os
from mathutils import Vector

OUT_DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.getcwd()

# ---------- cena limpa ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1.0

# ---------- materiais (sRGB -> linear, roughness alta, metallic 0) ----------
def srgb_to_linear(hex_color):
    h = hex_color.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out) + (1.0,)

def make_material(name, hex_color, roughness=0.92):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = srgb_to_linear(hex_color)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.0
    return mat

MAT = {
    "mat_wood": make_material("mat_wood", "#B08048"),
    "mat_wood_dark": make_material("mat_wood_dark", "#7A5230"),
    "mat_flint": make_material("mat_flint", "#555A60", roughness=0.85),
    "mat_fiber": make_material("mat_fiber", "#B89A63", roughness=0.98),
}

def make_mesh_object(name, verts, faces, face_mats, mat_names, parent):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for mn in mat_names:
        mesh.materials.append(MAT[mn])
    for poly, mi in zip(mesh.polygons, face_mats):
        poly.material_index = mi
        poly.use_smooth = False  # flat shading
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj

# raiz
root = bpy.data.objects.new("hatchet", None)
root.empty_display_type = "PLAIN_AXES"
root.empty_display_size = 0.08
bpy.context.collection.objects.link(root)

CZ = 0.047  # altura do eixo do cabo (amarra encosta no chao, Z min = 0)

# ============================================================
# PART_HANDLE - cabo de galho: tubo irregular, torto, afunilando
# ============================================================
# (y, deslocamento x, deslocamento z, raio, torcao em rad)
rings = [
    (-0.300,  0.004, 0.002, 0.030, 0.00),
    (-0.225, -0.003, 0.005, 0.028, 0.18),
    (-0.145,  0.005, 0.001, 0.029, 0.31),   # no / inchaco
    (-0.060,  0.001, -0.003, 0.026, 0.47),
    ( 0.030, -0.004, 0.002, 0.025, 0.60),
    ( 0.115,  0.002, 0.004, 0.026, 0.78),
    ( 0.195,  0.000, 0.001, 0.024, 0.92),
    ( 0.250, -0.002, 0.000, 0.022, 1.05),   # ponta inteira sob cabeca/amarra
]
SIDES = 6
# jitter radial deterministico por vertice (facetas desiguais)
jitter = [1.00, 0.88, 1.10, 0.94, 1.06, 0.90,
          0.92, 1.08, 0.96, 1.12, 0.89, 1.03,
          1.09, 0.95, 1.04, 0.90, 1.11, 0.97]
verts, faces, face_mats = [], [], []
for ri, (y, ox, oz, r, twist) in enumerate(rings):
    for si in range(SIDES):
        a = twist + si * 2 * math.pi / SIDES
        jr = r * jitter[(ri * SIDES + si) % len(jitter)]
        # secao levemente oval, mais larga em X
        verts.append((ox + math.cos(a) * jr * 1.08, y, CZ + oz + math.sin(a) * jr * 0.94))
for ri in range(len(rings) - 1):
    for si in range(SIDES):
        a = ri * SIDES + si
        b = ri * SIDES + (si + 1) % SIDES
        c = (ri + 1) * SIDES + (si + 1) % SIDES
        d = (ri + 1) * SIDES + si
        faces.append((a, b, c, d))
        # casca escura em manchas + uma racha curta no trecho do meio
        dark = (ri, si) in {(0, 2), (1, 2), (2, 3), (3, 1), (3, 2), (4, 1), (5, 4), (6, 0), (6, 5)}
        face_mats.append(1 if dark else 0)
# tampas (corte claro, centro deslocado = corte irregular)
for ri, flip in ((0, True), (len(rings) - 1, False)):
    y, ox, oz, r, _ = rings[ri]
    ci = len(verts)
    verts.append((ox + 0.006, y + (-0.008 if flip else 0.006), CZ + oz - 0.004))
    for si in range(SIDES):
        a = ri * SIDES + si
        b = ri * SIDES + (si + 1) % SIDES
        faces.append((ci, b, a) if flip else (ci, a, b))
        face_mats.append(0)  # corte: mat_wood (limite de 4 materiais/objeto)
# no saliente (piramide baixa, material escuro) no lado +X
base = len(verts)
verts += [(0.024, -0.165, CZ - 0.012), (0.030, -0.128, CZ + 0.004),
          (0.022, -0.150, CZ + 0.018), (0.044, -0.146, CZ + 0.002)]
for f in [(0, 1, 3), (1, 2, 3), (2, 0, 3)]:
    faces.append(tuple(base + i for i in f))
    face_mats.append(1)
handle = make_mesh_object("PART_HANDLE", verts, faces, face_mats,
                          ["mat_wood", "mat_wood_dark"], root)

# ============================================================
# PART_HEAD - cunha de silex lascado (secoes ao longo de X)
# ============================================================
# (x, centro y, meia-altura y, meia-espessura z)
sections = [
    (-0.098, 0.208, 0.068, 0.035),
    (-0.035, 0.202, 0.082, 0.042),
    ( 0.045, 0.198, 0.077, 0.033),
    ( 0.118, 0.204, 0.072, 0.019),
    ( 0.178, 0.196, 0.066, 0.006),   # fio largo, nao pontudo
]
HSIDES = 8
verts, faces, face_mats = [], [], []
for si, (x, cy, hy, hz) in enumerate(sections):
    for pi in range(HSIDES):
        a = pi * 2 * math.pi / HSIDES + 0.22
        jy = 1.0 + 0.10 * math.sin(si * 2.7 + pi * 1.9)
        jz = 1.0 + 0.12 * math.cos(si * 1.8 + pi * 2.3)
        y = cy + math.cos(a) * hy * jy
        z = CZ + math.sin(a) * hz * jz
        if si == 3 and pi == 1:
            y -= 0.018  # lasca tirada da borda
        if si == 4 and pi == 0:
            y -= 0.014  # fio irregular, com mordida
        verts.append((x, y, z))
for si in range(len(sections) - 1):
    for pi in range(HSIDES):
        a = si * HSIDES + pi
        b = si * HSIDES + (pi + 1) % HSIDES
        c = (si + 1) * HSIDES + (pi + 1) % HSIDES
        d = (si + 1) * HSIDES + pi
        faces.append((a, d, c, b))
        face_mats.append(0)
for si, flip in ((0, False), (len(sections) - 1, True)):
    x, cy, hy, hz = sections[si]
    ci = len(verts)
    verts.append((x + (-0.006 if not flip else 0.004), cy + 0.008, CZ - 0.005))
    for pi in range(HSIDES):
        a = si * HSIDES + pi
        b = si * HSIDES + (pi + 1) % HSIDES
        faces.append((ci, a, b) if flip else (ci, b, a))
        face_mats.append(0)
head = make_mesh_object("PART_HEAD", verts, faces, face_mats, ["mat_flint"], root)

# ============================================================
# PART_BINDING - corda grossa: 2 voltas no cabo + 1 cruzada na cabeca + no
# ============================================================
verts, faces, face_mats = [], [], []

def rope_loop(center, axis_u, axis_v, ru, rv, rope_r, tilt_u=0.0, tilt_v=0.0):
    """Tubo fechado ao longo de uma elipse; axis_u/axis_v sao os eixos do plano."""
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
            a = j * 2 * math.pi / tube_n + i * 0.55  # torcao da corda
            v = p + (radial * math.cos(a) + normal * math.sin(a)) * rr
            verts.append((v.x, v.y, max(v.z, 0.001)))
    for i in range(path_n):
        for j in range(tube_n):
            a = start + i * tube_n + j
            b = start + i * tube_n + (j + 1) % tube_n
            c = start + ((i + 1) % path_n) * tube_n + (j + 1) % tube_n
            d = start + ((i + 1) % path_n) * tube_n + j
            faces.append((a, b, c, d))
            face_mats.append(1 if (i + j) % 7 == 3 else 0)  # sombra/gasto pontual

# voltas ao redor do cabo (plano X-Z), inclinadas em sentidos opostos
rope_loop((0.0, 0.045, CZ), (1, 0, 0), (0, 0, 1), 0.039, 0.034, 0.0155, tilt_u=0.012)
rope_loop((0.0, 0.098, CZ), (1, 0, 0), (0, 0, 1), 0.040, 0.035, 0.0160, tilt_u=-0.013)
# volta cruzada abracando o pescoco da cabeca (plano Y-Z)
rope_loop((-0.012, 0.200, CZ), (0, 1, 0), (0, 0, 1), 0.094, 0.050, 0.0140, tilt_v=0.014)
# no grosso na frente
base = len(verts)
kx, ky, kz = 0.042, 0.072, CZ + 0.032
verts += [(kx - 0.016, ky - 0.014, kz), (kx + 0.014, ky - 0.010, kz + 0.006),
          (kx + 0.010, ky + 0.016, kz - 0.004), (kx - 0.012, ky + 0.012, kz + 0.010),
          (kx, ky, kz + 0.020), (kx - 0.002, ky + 0.002, kz - 0.016)]
for f in [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4),
          (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)]:
    faces.append(tuple(base + i for i in f))
    face_mats.append(0)
binding = make_mesh_object("PART_BINDING", verts, faces, face_mats,
                           ["mat_fiber", "mat_wood_dark"], root)

# ============================================================
# Empties de encaixe (filhos da raiz)
# ============================================================
def add_empty(name, location, rotation_deg=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "ARROWS"
    e.empty_display_size = 0.05
    e.location = location
    e.rotation_euler = tuple(math.radians(d) for d in rotation_deg)
    bpy.context.collection.objects.link(e)
    e.parent = root
    return e

add_empty("ANCHOR_GRIP", (0.0, -0.185, CZ), (-90, 0, 0))        # Z local -> +Y (rumo a cabeca)
add_empty("SOCKET_HANDLE", (0.0, 0.200, CZ), (-90, 0, 0))       # eixo do cabo
add_empty("SOCKET_TOOL_HEAD", (0.030, 0.200, CZ), (0, 90, 0))   # Z local -> +X (fio)
add_empty("SOCKET_BINDING", (0.0, 0.145, CZ), (-90, 0, 0))

# ---------- contagem de triangulos ----------
total = 0
for obj in (handle, head, binding):
    obj.data.calc_loop_triangles()
    n = len(obj.data.loop_triangles)
    total += n
    print(f"{obj.name}: {n} triangulos")
print(f"hatchet TOTAL: {total} triangulos (alvo 200-500)")

# ---------- salvar .blend limpo (so o objeto) e exportar GLB ----------
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, "hatchet.blend"))
bpy.ops.object.select_all(action="DESELECT")
root.select_set(True)
for child in root.children:
    child.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.export_scene.gltf(
    filepath=os.path.join(OUT_DIR, "hatchet.glb"),
    export_format="GLB",
    use_selection=True,
    export_yup=True,
)

# ============================================================
# Render de conferencia (nao entra no GLB nem no .blend salvo)
# camera ortografica 3/4, elevacao ~35 graus
# ============================================================
ground_mat = make_material("preview_ground", "#E6DCC4", roughness=1.0)
bpy.ops.mesh.primitive_plane_add(size=4.0, location=(0, 0, -0.001))
ground = bpy.context.active_object
ground.data.materials.append(ground_mat)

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
cam_data.ortho_scale = 0.70
cam = bpy.data.objects.new("preview_cam", cam_data)
bpy.context.collection.objects.link(cam)
target = Vector((0.02, -0.01, 0.04))
cam.location = target + Vector((0.62, 0.86, 0.74))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam

scene.render.engine = "CYCLES"  # funciona headless, sem GPU
scene.cycles.samples = 160
scene.cycles.use_denoising = False
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = 1000
scene.render.resolution_y = 800
scene.render.filepath = os.path.join(OUT_DIR, "hatchet_preview.png")
bpy.ops.render.render(write_still=True)
print("OK: hatchet.glb, hatchet.blend, hatchet_preview.png em", OUT_DIR)
