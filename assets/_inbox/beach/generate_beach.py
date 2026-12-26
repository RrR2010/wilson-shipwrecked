"""
Wilson Shipwrecked - lote praia e coleta (10 objetos)
Rodar: blender --background --python build_beach_batch.py
Gera ao lado deste script, para cada objeto: <nome>.glb, <nome>.blend,
<nome>_preview.png, e no fim wilson_beach_preview.png (as dez juntas,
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
from mathutils import Euler, Vector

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
    "mat_shell": "#E8D9C4", "mat_shell_pink": "#D9928A",
    "mat_husk_ochre": "#B88A3A", "mat_husk_dark": "#7A5B28",
    "mat_feather": "#EDEAE0", "mat_egg": "#D8D2B8",
    "mat_egg_spot": "#7A6248", "mat_straw": "#C9AC62",
    "mat_wood_dark": "#7A5230", "mat_leaf": "#5E8A2A",
    "mat_leaf_light": "#80A238", "mat_root": "#D8BE8E",
    "mat_soil": "#6A4E36", "mat_water": "#8FCBE0",
    "mat_fiber": "#B89A63", "mat_cloth": "#CFC3A6",
    "mat_cloth_blue": "#4F6E94", "mat_metal": "#5A5D62",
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

# ---------------- helpers do lote praia ----------------
def grid_solid(verts, faces, fm, rows_pts, thickness, mat_top, mat_bottom=None,
               mat_fn=None):
    """Grade de pontos (linhas x colunas) com espessura: topo, fundo e bordas."""
    if mat_bottom is None:
        mat_bottom = mat_top
    nrows, ncols = len(rows_pts), len(rows_pts[0])
    top, bot = [], []
    for row in rows_pts:
        trow, brow = [], []
        for p in row:
            trow.append(len(verts)); verts.append(tuple(p))
            brow.append(len(verts)); verts.append((p[0], p[1], p[2] - thickness))
        top.append(trow); bot.append(brow)
    for r in range(nrows - 1):
        for c in range(ncols - 1):
            faces.append((top[r][c], top[r][c + 1], top[r + 1][c + 1], top[r + 1][c]))
            fm.append(mat_fn(r, c) if mat_fn else mat_top)
            faces.append((bot[r][c], bot[r + 1][c], bot[r + 1][c + 1], bot[r][c + 1]))
            fm.append(mat_bottom)
    edge = ([(0, c) for c in range(ncols)] + [(r, ncols - 1) for r in range(1, nrows)]
            + [(nrows - 1, c) for c in range(ncols - 2, -1, -1)]
            + [(r, 0) for r in range(nrows - 2, 0, -1)])
    for k in range(len(edge)):
        r1, c1 = edge[k]
        r2, c2 = edge[(k + 1) % len(edge)]
        faces.append((bot[r1][c1], bot[r2][c2], top[r2][c2], top[r1][c1]))
        fm.append(mat_bottom)

def leaf_solid(verts, faces, fm, base, direction, length, width, arch, mat,
               thickness=0.008, droop=0.35, cup=0.25, seed=0.0):
    """Folha grossa em forma de ponta, arqueada, com nervura central levantada."""
    d = Vector(direction).normalized()
    side = Vector((-d.y, d.x, 0))
    if side.length < 0.01:
        side = Vector((1, 0, 0))
    side.normalize()
    rows = []
    NROWS, NCOLS = 5, 3
    for r in range(NROWS):
        t = r / (NROWS - 1)
        w = width * math.sin(math.pi * min(1.0, 0.12 + t * 0.95)) ** 0.75
        center = (Vector(base) + d * (length * t)
                  + Vector((0, 0, arch * math.sin(math.pi * t * 0.85)
                            - droop * arch * t * t)))
        row = []
        for c in range(NCOLS):
            s = -1.0 + 2.0 * c / (NCOLS - 1)
            p = center + side * (s * w)
            p.z += cup * width * s * s + 0.010 * (1 - abs(s)) \
                + 0.004 * math.sin(seed + r * 2.0 + c * 3.0)
            row.append(tuple(p))
        rows.append(row)
    grid_solid(verts, faces, fm, rows, thickness, mat)

def water_disc(verts, faces, fm, center, radius, mat, squash_y=1.0, seed=0.0):
    """Superficie de agua com espessura, borda irregular."""
    SEG = 13
    rings = []
    for ri, (r, dz) in enumerate([(radius, 0.0), (radius * 0.72, 0.004),
                                  (radius * 0.38, 0.007)]):
        ring = []
        for i in range(SEG):
            a = i * 2 * math.pi / SEG
            j = 1.0 + 0.04 * math.sin(seed + ri * 2.0 + i * 2.39)
            ring.append((center[0] + math.cos(a) * r * j,
                         center[1] + math.sin(a) * r * j * squash_y,
                         center[2] + dz))
        rings.append(ring)
    starts = tube(verts, faces, fm, rings, SEG, lambda r, i: mat, flip=True)
    cap(verts, faces, fm, starts[-1], SEG,
        (center[0], center[1], center[2] + 0.009), mat, flip=False)
    lower = [(x, y, z - 0.012) for x, y, z in rings[0]]
    lstart = len(verts)
    verts.extend(lower)
    for i in range(SEG):
        a, b = starts[0] + i, starts[0] + (i + 1) % SEG
        c, d = lstart + (i + 1) % SEG, lstart + i
        faces.append((a, b, c, d))
        fm.append(mat)

def soil_mound(verts, faces, fm, radius, height, mat, seed=0.0):
    profile = [(radius, 0.002), (radius * 0.88, height * 0.45),
               (radius * 0.62, height * 0.80), (radius * 0.34, height * 0.97)]
    starts = lathe(verts, faces, fm, profile, 13, lambda r, i: mat,
                   seed=seed, amp=0.09, flip=True)
    cap(verts, faces, fm, starts[-1], 13, (0.01, -0.008, height), mat, flip=False)
    cap(verts, faces, fm, starts[0], 13, (0, 0, -0.002), mat, flip=True)
    for k in range(6):
        a = k * 2.4 + seed
        r = radius * (0.45 + 0.35 * math.sin(k * 3.1) ** 2)
        bump(verts, faces, fm,
             (math.cos(a) * r, math.sin(a) * r, height * (0.55 + 0.3 * math.cos(k * 2.0))),
             (0.035, 0.030, 0.022), mat)

# ============================================================
# conch (0,32 x 0,20 x 0,18) - espiral, abertura rosada visivel
# eixo ao longo de X, espira em -X, abertura para +Y (frente)
# ============================================================
def tidy_normals(*objects) -> None:
    """Make every closed shell of the given mesh objects wind consistently, facing outwards."""
    for obj in objects:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()


def build_conch() -> None:
    """Conch lying on its side: stepped spiral spire, knobbed shoulder, flared pink lip and short siphon canal.

    Step by step: 1) a lathe along +Y whose radius saws with the angle, which draws the spiral sutures;
    2) knobs on the shoulder; 3) a wide curled lip plate whose upper face is pink (the aperture side).
    """
    clear_scene()
    root = make_root("conch")
    verts, faces, fm = [], [], []
    sides, lift_z = 14, 0.090
    # Base radius along the axis: (s from spire tip to canal end, radius).
    profile = [(0.0, 0.004), (0.10, 0.024), (0.22, 0.044), (0.34, 0.064), (0.46, 0.086), (0.56, 0.088),
               (0.68, 0.068), (0.80, 0.043), (0.90, 0.027), (1.0, 0.018)]

    def radius(s: float, a: float) -> float:
        """Surface radius: the base profile plus a saw tooth that winds four times along the spire."""
        for (s0, r0), (s1, r1) in zip(profile, profile[1:]):
            if s <= s1:
                break
        base = 0.90 * (r0 + (r1 - r0) * (s - s0) / (s1 - s0))
        step = (s * 6.5 - a / (2 * math.pi)) % 1.0
        return base * (1.0 + (0.22 if s < 0.50 else 0.05) * (step - 0.5))

    def surface(s: float, a: float, grow: float = 0.0) -> Vector:
        """Point on the shell; angle 0 points to +X and 90 degrees to +Z."""
        r = radius(s, a) + grow
        return Vector((r * math.cos(a), -0.165 + 0.325 * s, lift_z + r * 0.90 * math.sin(a)))

    rings = [[tuple(surface(i / 34, k * 2 * math.pi / sides)) for k in range(sides)] for i in range(35)]
    # A pink line follows the suture, so the spiral reads from the game camera.
    tube(verts, faces, fm, rings, sides, lambda r, i: 1 if r < 17 and (r / 34 * 6.5 - i / sides) % 1.0 < 0.17 else 0,
         cap_start=((0.0, -0.170, lift_z), 0, True), cap_end=((0.0, 0.166, lift_z), 0, False))
    # Knobs: closed pyramids on the shoulder (large) and along the spire (small).
    knobs = [(0.47, math.radians(d), 0.026) for d in (35, 70, 105, 140, 175)]
    knobs += [(0.32, math.radians(d), 0.016) for d in (50, 115, 180)] + [(0.20, math.radians(90), 0.011)]
    for s, a, size in knobs:
        start = len(faces)
        base = len(verts)
        foot = [surface(s - size, a, -0.004), surface(s, a + size * 9, -0.004), surface(s + size, a, -0.004),
                surface(s, a - size * 9, -0.004)]
        verts.extend(tuple(p) for p in foot + [surface(s, a, size)])
        faces.append((base, base + 1, base + 2, base + 3))
        faces.extend((base + i, base + (i + 1) % 4, base + 4) for i in range(4))
        fm.extend([0] * 5)
    # Flared lip on the camera side: rows along the body, three points from the root to the curled edge.
    rows = []
    for i, (s, width) in enumerate(((0.44, 0.008), (0.50, 0.062), (0.58, 0.092), (0.66, 0.090), (0.74, 0.070),
                                    (0.82, 0.042), (0.90, 0.010))):
        root_p = surface(s, math.radians(12), -0.006)
        wave = 0.006 * (i % 2)
        rows.append([root_p, root_p + Vector((width * 0.62 + wave, 0.0, -width * 0.02)),
                     root_p + Vector((width * 1.05 + wave, 0.004, width * 0.14))])
    start, base = len(faces), len(verts)
    n = len(rows)
    for layer in (0.0045, -0.0045):
        verts.extend(tuple(p + Vector((0, 0, layer))) for row in rows for p in row)
    for i in range(n - 1):
        for j in range(2):
            a, b, c, d = base + i * 3 + j, base + i * 3 + j + 1, base + i * 3 + j + 4, base + i * 3 + j + 3
            faces.append((a, b, c, d))
            fm.append(1)
            faces.append(tuple(v + n * 3 for v in (a, d, c, b)))
            fm.append(0)
    edge = [base + j for j in (0, 1, 2)] + [base + i * 3 + 2 for i in range(1, n)]
    edge += [base + (n - 1) * 3 + j for j in (1, 0)] + [base + i * 3 for i in range(n - 2, 0, -1)]
    for a, b in zip(edge, edge[1:] + edge[:1]):
        faces.append((b, a, a + n * 3, b + n * 3))
        fm.append(1)
    body = make_mesh(root, "PART_BODY", verts, faces, fm, ["mat_shell", "mat_shell_pink"])
    tidy_normals(body)
    add_empty(root, "ANCHOR_GRIP", (0.0, 0.0, 0.180))
    finish_object(root, "conch", [body], (0, 0, 0.09), 0.50)

# ============================================================
# shell_bowl (diametro 0,30 x 0,10) - meia concha tigela + agua
# ============================================================
def build_shell_bowl():
    clear_scene()
    root = make_root("shell_bowl")
    SEG = 14
    verts, faces, fm = [], [], []
    outer = [(0.030, 0.002), (0.085, 0.010), (0.128, 0.034), (0.148, 0.072)]
    orings = []
    for ri, (r, z) in enumerate(outer):
        ring = ring_verts((0, 0, z), (1, 0, 0), (0, 1, 0), r, r * 0.94, SEG,
                          twist=ri * 0.12, seed=ri * 2.0, amp=0.05)
        if ri == len(outer) - 1:  # borda ondulada
            ring = [(x, y, z + 0.011 * math.sin(i * 2.24)) for i, (x, y, z) in enumerate(ring)]
        orings.append(ring)
    ostarts = tube(verts, faces, fm, orings, SEG, lambda r, i: 0, flip=True)
    cap(verts, faces, fm, ostarts[0], SEG, (0.004, -0.003, -0.001), 0, flip=True)
    inner = [(0.136, 0.070), (0.112, 0.042), (0.072, 0.026), (0.034, 0.020)]
    irings = []
    for ri, (r, z) in enumerate(inner):
        ring = ring_verts((0, 0, z), (1, 0, 0), (0, 1, 0), r, r * 0.94, SEG,
                          twist=0.36 - ri * 0.12, seed=6.0 + ri, amp=0.04)
        if ri == 0:
            ring = [(x, y, z + 0.011 * math.sin(i * 2.24)) for i, (x, y, z) in enumerate(ring)]
        irings.append(ring)
    istarts = tube(verts, faces, fm, irings, SEG, lambda r, i: 1, flip=False)
    cap(verts, faces, fm, istarts[-1], SEG, (0.002, -0.002, 0.018), 1, flip=True)
    for i in range(SEG):  # borda com espessura
        a, b = ostarts[-1] + i, ostarts[-1] + (i + 1) % SEG
        c, d = istarts[0] + (i + 1) % SEG, istarts[0] + i
        faces.append((a, b, c, d))
        fm.append(0)
    bowl = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_shell", "mat_shell_pink"])
    verts, faces, fm = [], [], []
    water_disc(verts, faces, fm, (0, 0, 0.056), 0.122, 0, squash_y=0.94, seed=3.0)
    water = make_mesh(root, "PART_FILL_WATER", verts, faces, fm, ["mat_water"])
    add_empty(root, "ANCHOR_GRIP", (0.145, 0.0, 0.075), (0, 90, 0))
    add_empty(root, "SOCKET_CONTENT", (0.0, 0.0, 0.024))
    add_empty(root, "SOCKET_CONTENT_FULL", (0.0, 0.0, 0.062))
    finish_object(root, "shell_bowl", [bowl, water], (0, 0, 0.05), 0.48)

# ============================================================
# gourd (diametro 0,22 x altura 0,32) - cabaca torta, boca aberta
# ============================================================
def build_gourd():
    clear_scene()
    root = make_root("gourd")
    SEG = 11
    verts, faces, fm = [], [], []
    # (cx, cy, z, raio): bojo, cintura, pescoco torto
    spec = [(0.000, 0.000, 0.004, 0.038), (0.002, 0.001, 0.035, 0.088),
            (0.004, 0.002, 0.095, 0.110), (0.006, 0.002, 0.155, 0.104),
            (0.010, 0.001, 0.205, 0.070), (0.016, 0.000, 0.248, 0.052),
            (0.022, -0.001, 0.288, 0.054), (0.027, -0.002, 0.314, 0.063)]
    rings = [ring_verts((cx, cy, z), (1, 0, 0), (0, 1, 0), r, r * 0.95, SEG,
                        twist=ri * 0.18, seed=ri * 2.0, amp=0.045)
             for ri, (cx, cy, z, r) in enumerate(spec)]
    starts = tube(verts, faces, fm, rings, SEG,
                  lambda r, i: 1 if (r, i) in {(2, 5), (3, 9), (5, 2)} else 0,
                  flip=True)
    cap(verts, faces, fm, starts[0], SEG, (0.002, 0.001, -0.001), 1, flip=True)
    # interior: parede interna do pescoco ate o fundo
    inner_spec = [(0.026, -0.002, 0.306, 0.050), (0.020, -0.001, 0.262, 0.042),
                  (0.012, 0.000, 0.205, 0.058), (0.006, 0.001, 0.130, 0.082),
                  (0.003, 0.001, 0.070, 0.062)]
    irings = [ring_verts((cx, cy, z), (1, 0, 0), (0, 1, 0), r, r * 0.95, SEG,
                         twist=1.26 - ri * 0.18, seed=8.0 + ri, amp=0.04)
              for ri, (cx, cy, z, r) in enumerate(inner_spec)]
    istarts = tube(verts, faces, fm, irings, SEG, lambda r, i: 1, flip=False)
    cap(verts, faces, fm, istarts[-1], SEG, (0.003, 0.001, 0.062), 1, flip=True)
    for i in range(SEG):  # borda da boca
        a, b = starts[-1] + i, starts[-1] + (i + 1) % SEG
        c, d = istarts[0] + (i + 1) % SEG, istarts[0] + i
        faces.append((a, b, c, d))
        fm.append(0)
    # aneis de amarra no pescoco e na cintura, encostados
    tube_loop(verts, faces, fm, (0.019, 0.0, 0.268), (1, 0, 0), (0, 1, 0),
              0.055, 0.052, 0.009, 2, path_n=12, tube_n=4, seed=1.0)
    tube_loop(verts, faces, fm, (0.009, 0.001, 0.200), (1, 0, 0), (0, 1, 0),
              0.072, 0.068, 0.008, 1, path_n=12, tube_n=4, seed=3.0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_husk_ochre", "mat_husk_dark", "mat_fiber"])
    verts, faces, fm = [], [], []
    water_disc(verts, faces, fm, (0.018, 0.0, 0.238), 0.040, 0, seed=5.0)
    water = make_mesh(root, "PART_FILL_WATER", verts, faces, fm, ["mat_water"])
    add_empty(root, "ANCHOR_GRIP", (0.105, 0.0, 0.140), (0, 90, 0))
    add_empty(root, "SOCKET_CONTENT", (0.004, 0.001, 0.070))
    add_empty(root, "SOCKET_CONTENT_FULL", (0.018, 0.0, 0.244))
    finish_object(root, "gourd", [body, water], (0, 0, 0.16), 0.52)

# ============================================================
# feather (0,35 x 0,09 x 0,03) - pena branca curvada, haste, cortes
# comprimento ao longo de Y, ponta para +Y
# ============================================================
def build_feather():
    clear_scene()
    root = make_root("feather")
    verts, faces, fm = [], [], []
    NROWS, NCOLS = 8, 5
    rows = []
    for r in range(NROWS):
        t = r / (NROWS - 1)
        y = -0.175 + 0.35 * t
        bend_x = 0.035 * math.sin(t * math.pi * 0.9)
        half_w = 0.052 * math.sin(math.pi * (0.10 + t * 0.88)) ** 0.8
        z_arch = 0.006 + 0.020 * math.sin(math.pi * t)
        row = []
        for c in range(NCOLS):
            s = -1.0 + 2.0 * c / (NCOLS - 1)
            w = half_w * (1.0 if s >= 0 else 0.82)  # lados desiguais
            if c in (0, NCOLS - 1) and r in (3, 6, 8):
                w *= 0.62  # cortes na borda
            x = bend_x + s * w
            z = z_arch - 0.012 * s * s + 0.003 * math.sin(r * 2.0 + c * 2.4)
            row.append((x, y, z))
        rows.append(row)
    grid_solid(verts, faces, fm, rows, 0.005, 0,
               mat_fn=lambda r, c: 0)
    # haste central grossa seguindo a curva, encostada na lamina
    shaft_pts = []
    for r in range(NROWS):
        t = r / (NROWS - 1)
        shaft_pts.append((0.035 * math.sin(t * math.pi * 0.9),
                          -0.185 + 0.365 * t,
                          0.008 + 0.020 * math.sin(math.pi * t)))
    arc_tube(verts, faces, fm, shaft_pts, 0.0048, 6, 1, seed=1.0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_feather", "mat_straw", "mat_husk_dark"])
    add_empty(root, "ANCHOR_GRIP", (0.0, -0.150, 0.020))
    finish_object(root, "feather", [body], (0, 0, 0.02), 0.52)
# ============================================================
# egg_nest (diametro 0,45 x 0,15) - gravetos e capim, 2 ovos
# ============================================================
def build_egg_nest():
    clear_scene()
    root = make_root("egg_nest")
    verts, faces, fm = [], [], []
    # base do ninho: tigela baixa de capim com interior
    # Flat base exactly on the ground.
    outer = [(0.085, 0.0), (0.150, 0.018), (0.205, 0.055), (0.225, 0.105)]
    orings = []
    for ri, (r, z) in enumerate(outer):
        ring = ring_verts((0, 0, z), (1, 0, 0), (0, 1, 0), r, r * 0.95, 13,
                          twist=ri * 0.2, seed=ri * 2.0, amp=0.08)
        if ri == len(outer) - 1:
            ring = [(x, y, z + 0.016 * math.sin(i * 2.7)) for i, (x, y, z) in enumerate(ring)]
        orings.append(ring)
    ostarts = tube(verts, faces, fm, orings, 13, lambda r, i: 0, flip=True)
    cap(verts, faces, fm, ostarts[0], 13, (0.004, -0.003, 0.0), 0, flip=True)
    inner = [(0.205, 0.100), (0.165, 0.068), (0.100, 0.052)]
    irings = [ring_verts((0, 0, z), (1, 0, 0), (0, 1, 0), r, r * 0.95, 13,
                         twist=0.6 - ri * 0.2, seed=7.0 + ri, amp=0.07)
              for ri, (r, z) in enumerate(inner)]
    istarts = tube(verts, faces, fm, irings, 13, lambda r, i: 0, flip=False)
    cap(verts, faces, fm, istarts[-1], 13, (0.002, -0.002, 0.048), 1, flip=True)
    for i in range(13):
        a, b = ostarts[-1] + i, ostarts[-1] + (i + 1) % 13
        c, d = istarts[0] + (i + 1) % 13, istarts[0] + i
        faces.append((a, b, c, d))
        fm.append(0)
    # gravetos entrelacados na borda, encostados uns nos outros
    for k in range(7):
        a0 = k * 2 * math.pi / 7 + 0.15 * math.sin(k * 3.0)
        pts = []
        for j in range(5):
            a = a0 + j * 0.16
            r = 0.215 + 0.014 * math.sin(k * 2.0 + j * 1.8)
            pts.append((math.cos(a) * r, math.sin(a) * r * 0.95,
                        0.098 + 0.020 * math.sin(k * 3.1 + j * 2.2)))
        arc_tube(verts, faces, fm, pts, 0.011, 4, 1 if k % 2 else 0, seed=k * 1.3)
    # tufos de capim saindo da borda
    for k in range(6):
        a = k * 2 * math.pi / 6 + 0.4
        base = (math.cos(a) * 0.20, math.sin(a) * 0.19, 0.085)
        leaf_solid(verts, faces, fm, base,
                   (math.cos(a), math.sin(a), 0.55), 0.095, 0.015, 0.028,
                   0, thickness=0.005, droop=0.7, seed=k * 2.0)
    nest = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_straw", "mat_wood_dark"])
    # ovos pintados, malhas separadas
    eggs = []
    for idx, (ex, ey, tilt) in enumerate([(-0.062, 0.018, 0.30), (0.058, -0.030, -0.38)]):
        verts, faces, fm = [], [], []
        profile = [(0.008, 0.000), (0.034, 0.018), (0.046, 0.052),
                   (0.042, 0.088), (0.028, 0.118), (0.010, 0.136)]
        starts = lathe(verts, faces, fm, profile, 10, lambda r, i: 0,
                       seed=idx * 3.0, amp=0.03, flip=True)
        cap(verts, faces, fm, starts[0], 10, (0, 0, -0.003), 0, flip=True)
        cap(verts, faces, fm, starts[-1], 10, (0.002, 0, 0.140), 0, flip=False)
        # pintas grossas encostadas na casca
        for k in range(7):
            a = k * 2.4 + idx * 1.7
            z = 0.035 + 0.075 * (0.5 + 0.5 * math.sin(k * 3.3))
            r = 0.045 * math.sin(math.pi * (0.15 + z / 0.17)) + 0.004
            bump(verts, faces, fm,
                 (math.cos(a) * r * 0.97, math.sin(a) * r * 0.97, z), (0.007, 0.007, 0.005), 1)
        egg = make_mesh(root, f"PART_UNIT_0{idx + 1}", verts, faces, fm,
                        ["mat_egg", "mat_egg_spot"])
        # The tilt is baked into the mesh: a rotated node made box based checks read the egg below the ground.
        egg.data.transform(Euler((tilt, tilt * 0.6, idx * 1.2)).to_matrix().to_4x4())
        egg.location = (ex, ey, 0.022)
        eggs.append(egg)
    tidy_normals(nest, *eggs)
    add_empty(root, "ANCHOR_REACH", (0.0, 0.0, 0.190))
    add_empty(root, "ANCHOR_APPROACH", (0.0, 0.42, 0.0), (-90, 0, 0))
    finish_object(root, "egg_nest", [nest] + eggs, (0, 0, 0.08), 0.68)

# ============================================================
# root_patch (diametro 0,6 x altura 0,25) - moita com 4 raizes
# ============================================================
def build_root_patch():
    clear_scene()
    root = make_root("root_patch")
    verts, faces, fm = [], [], []
    soil_mound(verts, faces, fm, 0.32, 0.048, 2, seed=2.0)
    # folhas grandes da moita
    for k in range(7):
        a = k * 2 * math.pi / 7 + 0.25 * math.sin(k * 2.0)
        base = (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.075)
        leaf_solid(verts, faces, fm, base,
                   (math.cos(a), math.sin(a), 0.45), 0.26 + 0.04 * math.sin(k * 3.0),
                   0.070, 0.085, 0 if k % 2 else 1, thickness=0.008,
                   droop=0.55, cup=0.35, seed=k * 1.9)
    bush = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_leaf", "mat_leaf_light", "mat_soil"])
    # raizes grossas claras saindo da terra, malhas separadas
    roots = []
    for idx in range(4):
        a = idx * math.pi / 2 + 0.55
        verts, faces, fm = [], [], []
        # corpo da raiz: tubo curvado afunilando, ponta para fora e para baixo
        pts_r = [(0.00, 0.030), (0.05, 0.038), (0.11, 0.036),
                 (0.17, 0.028), (0.225, 0.016)]
        rings = []
        for ri, (dist, r) in enumerate(pts_r):
            cx = math.cos(a) * (0.10 + dist)
            cy = math.sin(a) * (0.10 + dist)
            cz = 0.105 - 0.055 * (dist / 0.225) ** 1.5
            rings.append(ring_verts((cx, cy, cz), (-math.sin(a), math.cos(a), 0),
                                    (0, 0, 1), r, r * 0.92, 8,
                                    twist=ri * 0.3, seed=idx * 3.0 + ri, amp=0.08))
        tube(verts, faces, fm, rings, 8,
             lambda r, i: 0,
             cap_start=((math.cos(a) * 0.095, math.sin(a) * 0.095, 0.108), 0, True),
             cap_end=((math.cos(a) * 0.335, math.sin(a) * 0.335, 0.046), 0, False))
        # folhinhas no topo da raiz (vao junto na colheita)
        for j in range(1):
            la = a + (j - 0.5) * 0.7
            leaf_solid(verts, faces, fm,
                       (math.cos(a) * 0.115, math.sin(a) * 0.115, 0.125),
                       (math.cos(la), math.sin(la), 0.85), 0.13, 0.034, 0.05,
                       1, thickness=0.006, droop=0.4, seed=idx * 2.0 + j)
        root_obj = make_mesh(root, f"PART_UNIT_0{idx + 1}", verts, faces, fm,
                             ["mat_root", "mat_leaf"])
        roots.append(root_obj)
    add_empty(root, "ANCHOR_REACH", (0.0, 0.0, 0.260))
    add_empty(root, "ANCHOR_APPROACH", (0.0, 0.52, 0.0), (-90, 0, 0))
    finish_object(root, "root_patch", [bush] + roots, (0, 0, 0.13), 0.85)

# ============================================================
# dew_leaf (diametro 0,6 x altura 0,35) - folha-concha com orvalho
# ============================================================
def build_dew_leaf():
    clear_scene()
    root = make_root("dew_leaf")
    verts, faces, fm = [], [], []
    soil_mound(verts, faces, fm, 0.24, 0.040, 2, seed=5.0)
    # caule grosso curvado ate a folha grande
    arc_tube(verts, faces, fm,
             [(0.0, -0.05, 0.04), (0.01, -0.03, 0.14), (0.0, 0.0, 0.225)],
             0.020, 6, 0, seed=1.0)
    # folha grande em concha: grade oval com bordas levantadas e canal
    NROWS, NCOLS = 8, 7
    rows = []
    for r in range(NROWS):
        t = r / (NROWS - 1)  # da base (-Y) a ponta (+Y)
        y = -0.24 + 0.50 * t
        half_w = 0.19 * math.sin(math.pi * (0.08 + t * 0.90)) ** 0.8
        row = []
        for c in range(NCOLS):
            s = -1.0 + 2.0 * c / (NCOLS - 1)
            x = s * half_w + 0.02 * math.sin(t * 3.0)
            z = (0.235 + 0.055 * math.sin(math.pi * t) + 0.075 * s * s
                 - 0.030 * t + 0.004 * math.sin(r * 2.0 + c * 3.0))
            row.append((x, y, z))
        rows.append(row)
    grid_solid(verts, faces, fm, rows, 0.010, 0,
               mat_fn=lambda r, c: 1 if c in (0, NCOLS - 1) else 0)
    # nervura central levantada seguindo o canal
    rib_pts = [(0.02 * math.sin((r / (NROWS - 1)) * 3.0),
                -0.24 + 0.50 * (r / (NROWS - 1)),
                0.240 + 0.055 * math.sin(math.pi * (r / (NROWS - 1)))
                - 0.030 * (r / (NROWS - 1))) for r in range(NROWS)]
    arc_tube(verts, faces, fm, rib_pts, 0.009, 5, 1, seed=2.0)
    # folhas menores na base
    for k, a in enumerate((2.4, 3.6, 5.2)):
        leaf_solid(verts, faces, fm,
                   (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.055),
                   (math.cos(a), math.sin(a), 0.5), 0.24, 0.060, 0.08,
                   1 if k % 2 else 0, thickness=0.007, droop=0.6, seed=k * 2.3)
    plant = make_mesh(root, "PART_BODY", verts, faces, fm,
                      ["mat_leaf", "mat_leaf_light", "mat_soil"])
    # duas gotas grossas no canal da folha, malhas separadas
    drops = []
    for idx, (dx, dy, dz, scale) in enumerate([(0.005, 0.02, 0.272, 1.0),
                                               (-0.010, 0.145, 0.262, 0.78)]):
        verts, faces, fm = [], [], []
        profile = [(0.006, 0.000), (0.030, 0.012), (0.038, 0.034),
                   (0.028, 0.058), (0.012, 0.078), (0.003, 0.090)]
        profile = [(r * scale, z * scale) for r, z in profile]
        starts = lathe(verts, faces, fm, profile, 8, lambda r, i: 0,
                       seed=idx * 2.0, amp=0.04, flip=True)
        cap(verts, faces, fm, starts[0], 8, (0, 0, -0.002), 0, flip=True)
        cap(verts, faces, fm, starts[-1], 8, (0, 0, 0.092 * scale), 0, flip=False)
        drop = make_mesh(root, f"PART_UNIT_0{idx + 1}", verts, faces, fm,
                         ["mat_water"])
        drop.location = (dx, dy, dz)
        drops.append(drop)
    add_empty(root, "ANCHOR_REACH", (0.0, 0.05, 0.360))
    add_empty(root, "ANCHOR_APPROACH", (0.0, 0.48, 0.0), (-90, 0, 0))
    finish_object(root, "dew_leaf", [plant] + drops, (0, 0, 0.18), 0.85)
# ============================================================
# rope (diametro 0,45 x 0,14) - rolo de corda torcida, ponta solta
# ============================================================
def build_rope():
    clear_scene()
    root = make_root("rope")
    verts, faces, fm = [], [], []
    # espiral de 3 voltas empilhadas, tubo grosso com torcao no material
    pts = []
    TURNS, NPTS = 3.0, 54
    for i in range(NPTS + 1):
        t = i / NPTS
        a = t * TURNS * 2 * math.pi + 0.6
        r = 0.195 - 0.115 * t
        z = 0.034 + 0.072 * t + 0.004 * math.sin(i * 1.7)
        pts.append((math.cos(a) * r, math.sin(a) * r, z))
    # tubo ao longo da espiral com faixas alternadas (torcido)
    rings = []
    vpts = [Vector(p) for p in pts]
    for i, p in enumerate(vpts):
        if i == 0:
            tangent = (vpts[1] - vpts[0]).normalized()
        elif i == len(vpts) - 1:
            tangent = (vpts[-1] - vpts[-2]).normalized()
        else:
            tangent = (vpts[i + 1] - vpts[i - 1]).normalized()
        u = tangent.cross(Vector((0, 0, 1))).normalized()
        v = tangent.cross(u).normalized()
        rr = 0.033 * (1.0 + 0.10 * math.sin(i * 2.6))
        rings.append(ring_verts(p, u, v, rr, rr * 0.92, 6, twist=i * 0.55,
                                seed=i * 0.7, amp=0.07))
    tube(verts, faces, fm, rings, 6,
         lambda r, i: 1 if (r + i) % 4 == 0 else 0,
         cap_start=(tuple(vpts[0]), 0, True), cap_end=(tuple(vpts[-1]), 0, False))
    # ponta solta saindo do rolo para a frente, desfiada
    loose = [(0.150, 0.150, 0.040), (0.235, 0.225, 0.034),
             (0.300, 0.270, 0.030), (0.345, 0.295, 0.028)]
    arc_tube(verts, faces, fm, loose, 0.028, 6, 0, seed=3.0)
    for k, (dx, dy) in enumerate([(0.055, 0.020), (0.048, -0.018), (0.060, 0.002)]):
        arc_tube(verts, faces, fm,
                 [(0.345, 0.295, 0.028),
                  (0.345 + dx * 0.6, 0.295 + dy * 0.6, 0.024),
                  (0.345 + dx, 0.295 + dy, 0.020)],
                 0.009, 5, 0 if k % 2 else 1, seed=k * 2.0)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_fiber", "mat_husk_dark"])
    add_empty(root, "ANCHOR_GRIP", (0.0, 0.0, 0.145))
    add_empty(root, "SOCKET_ATTACHMENT_01", (0.395, 0.300, 0.030), (0, 90, 0))
    add_empty(root, "SOCKET_ATTACHMENT_02", (pts[-1][0], pts[-1][1], 0.135))
    finish_object(root, "rope", [body], (0.05, 0.05, 0.07), 0.85)

# ============================================================
# sailcloth (1,4 x 1,0 x 0,15) - vela amarrotada no chao, ilhos
# ============================================================
def build_sailcloth():
    clear_scene()
    root = make_root("sailcloth")
    verts, faces, fm = [], [], []
    NROWS, NCOLS = 8, 11
    def cloth_z(x, y):
        return (0.018
                + 0.085 * math.exp(-(((x + 0.28) / 0.30) ** 2 + ((y - 0.10) / 0.26) ** 2))
                + 0.065 * math.exp(-(((x - 0.34) / 0.26) ** 2 + ((y + 0.18) / 0.22) ** 2))
                + 0.040 * math.exp(-(((x - 0.05) / 0.20) ** 2 + ((y - 0.32) / 0.18) ** 2))
                + 0.012 * math.sin(x * 9.0 + y * 5.0))
    rows = []
    for r in range(NROWS):
        row = []
        for c in range(NCOLS):
            x = -0.70 + 1.40 * c / (NCOLS - 1)
            y = -0.50 + 1.00 * r / (NROWS - 1)
            if r in (0, NROWS - 1) or c in (0, NCOLS - 1):
                x += 0.020 * math.sin(r * 3.1 + c * 2.3)
                y += 0.020 * math.cos(r * 2.2 + c * 3.4)
            if r == NROWS - 1 and c >= NCOLS - 2:
                x -= 0.13 * (c - (NCOLS - 3))  # canto rasgado
                y -= 0.10 * (c - (NCOLS - 3))
            row.append((x, y, cloth_z(x, y)))
        rows.append(row)
    grid_solid(verts, faces, fm, rows, 0.013, 0,
               mat_fn=lambda r, c: 3 if (r, c) in {(5, 8), (6, 8)} else 0)
    # costuras levantadas seguindo a superficie (encostadas)
    for seam_y in (-0.17, 0.17):
        pts = []
        for k in range(9):
            x = -0.62 + 1.24 * k / 8
            pts.append((x, seam_y + 0.015 * math.sin(k * 2.0),
                        cloth_z(x, seam_y) - 0.002))
        arc_tube(verts, faces, fm, pts, 0.006, 4, 1, seed=seam_y * 20)
    # remendo azul acompanhando o amarrotado
    patch_rows = []
    for r in range(3):
        row = []
        for c in range(4):
            x = 0.18 + 0.11 * c
            y = -0.38 + 0.10 * r
            row.append((x, y, cloth_z(x, y) + 0.008))
        patch_rows.append(row)
    grid_solid(verts, faces, fm, patch_rows, 0.008, 3)
    # ilhos de metal num canto: anel grosso com furo escuro no meio
    ex, ey = -0.60, -0.40
    ez = cloth_z(ex, ey) + 0.006
    tube_loop(verts, faces, fm, (ex, ey, ez), (1, 0, 0), (0, 1, 0),
              0.034, 0.034, 0.011, 2, path_n=12, tube_n=5, seed=1.0)
    disc = [(ex + math.cos(i * 2 * math.pi / 10) * 0.026,
             ey + math.sin(i * 2 * math.pi / 10) * 0.026) for i in range(10)]
    extrude_polygon(verts, faces, fm, disc, ez - 0.008, ez - 0.002, 2, 2, 2)
    body = make_mesh(root, "PART_BODY", verts, faces, fm,
                     ["mat_cloth", "mat_fiber", "mat_metal", "mat_cloth_blue"])
    add_empty(root, "ANCHOR_GRIP", (0.0, -0.48, 0.045), (-90, 0, 0))
    add_empty(root, "SOCKET_ATTACHMENT_01", (-0.60, -0.40, ez + 0.012))
    add_empty(root, "SOCKET_ATTACHMENT_02", (0.62, 0.42, 0.050))
    finish_object(root, "sailcloth", [body], (0, 0, 0.06), 1.65)

# ============================================================
# blanket_scrap (0,7 x 0,55 x 0,10) - cobertor azul dobrado, listra
# ============================================================
def build_blanket_scrap() -> None:
    """Blue blanket folded once: bottom layer, round fold at the back, wrinkled top layer with one corner turned up.

    Step by step: 1) a (y, z) path follows the cloth from the front edge, around the fold and forward again;
    2) each of nine columns across X bends that path with its own wrinkles; 3) the two faces are the path
    offset along its normal, and walls close the rim; 4) two pale stripes and a frayed fringe.
    """
    clear_scene()
    root = make_root("blanket_scrap")
    verts, faces, fm = [], [], []
    thick, bend = 0.022, 0.034
    low = thick / 2
    # Path points (y, z): bottom layer, half circle fold, top layer descending onto the bottom one.
    path = [(0.262, low), (0.13, low), (-0.02, low), (-0.17, low)]
    path += [(-0.215 - bend * math.sin(a), low + bend * (1 - math.cos(a)))
             for a in (math.radians(d) for d in (0, 45, 90, 135, 180))]
    path += [(-0.12, low + 0.056), (-0.02, low + 0.040), (0.07, low + 0.030), (0.14, low + 0.024)]
    normals = []
    for i in range(len(path)):
        a, b = Vector(path[max(i - 1, 0)]), Vector(path[min(i + 1, len(path) - 1)])
        t = (b - a).normalized()
        normals.append((t.y, -t.x))
    columns = [-0.35 + 0.0875 * c for c in range(9)]
    sheets = ([], [])
    for c, x in enumerate(columns):
        for i, ((y, z), (ny, nz)) in enumerate(zip(path, normals)):
            top_layer = i >= 8
            wrinkle = 0.007 * math.sin(c * 2.3 + i * 1.7) if i not in (0, 1, 2, 3) else 0.0015 * (1 + math.sin(c * 2.1 + i))
            # The right hand corner of the top layer is pulled back and curls up.
            pull = max(0.0, (x - 0.08) / 0.27) if top_layer else 0.0
            yy = y - pull * (0.20 if i == len(path) - 1 else 0.07 if i == len(path) - 2 else 0.0)
            yy += 0.010 * math.sin(c * 1.9 + i) * (i in (0, len(path) - 1))
            zz = z + (wrinkle if top_layer or 3 < i < 9 else wrinkle)
            zz += pull * (0.045 if i == len(path) - 1 else 0.012 if i == len(path) - 2 else 0.0)
            for side, sheet in zip((1, -1), sheets):
                sheet.append(len(verts))
                verts.append((x + 0.006 * math.sin(i * 2.6) * (c in (0, 8)), yy + side * ny * thick / 2,
                              max(zz + side * nz * thick / 2, 0.0)))
    rows = len(path)
    top, under = sheets
    for c in range(len(columns) - 1):
        for i in range(rows - 1):
            a, b, d, e = c * rows + i, (c + 1) * rows + i, (c + 1) * rows + i + 1, c * rows + i + 1
            mat = 1 if c in (1, 6) else 0
            faces.append((top[a], top[b], top[d], top[e]))
            faces.append((under[a], under[e], under[d], under[b]))
            fm.extend([mat, mat])
    last = len(columns) - 1
    rim = [(0, i) for i in range(rows)] + [(c, rows - 1) for c in range(1, last + 1)]
    rim += [(last, i) for i in range(rows - 2, -1, -1)] + [(c, 0) for c in range(last - 1, 0, -1)]
    ids = [c * rows + i for c, i in rim]
    for a, b in zip(ids, ids[1:] + ids[:1]):
        faces.append((top[b], top[a], under[a], under[b]))
        fm.append(0)
    # Frayed fringe on the front edge of the bottom layer.
    for k in range(8):
        x = -0.31 + k * 0.088
        arc_tube(verts, faces, fm, [(x, 0.255, 0.014), (x + 0.012 * math.sin(k * 3.0), 0.300, 0.010),
                                    (x + 0.022 * math.sin(k * 2.0), 0.335, 0.008)], 0.007, 4, 2 if k % 2 else 0, seed=k * 1.7)
    body = make_mesh(root, "PART_BODY", verts, faces, fm, ["mat_cloth_blue", "mat_cloth", "mat_fiber"])
    tidy_normals(body)
    add_empty(root, "ANCHOR_GRIP", (0.0, -0.20, 0.100))
    finish_object(root, "blanket_scrap", [body], (0, 0, 0.05), 0.95)

# ============================================================
# imagem das dez juntas + boneco cinza de 1,7 m (so render)
# ============================================================
def build_group_preview():
    clear_scene()
    layout = [
        ("dew_leaf", (-1.15, 0.62, 0.0), 15),
        ("root_patch", (-0.25, 0.78, 0.0), 0),
        ("egg_nest", (0.62, 0.72, 0.0), 0),
        ("gourd", (1.25, 0.55, 0.0), 0),
        ("sailcloth", (-0.95, -0.55, 0.0), 12),
        ("rope", (0.05, -0.62, 0.0), 0),
        ("blanket_scrap", (0.95, -0.55, 0.0), -14),
        ("conch", (-0.55, 0.05, 0.0), -20),
        ("shell_bowl", (0.30, 0.08, 0.0), 0),
        ("feather", (0.95, 0.02, 0.0), 55),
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
    mx, my = -0.08, -0.18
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
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8,
                                         location=(mx, my, 1.54))
    head = bpy.context.active_object
    head.scale = (0.16, 0.15, 0.17)
    head.data.materials.append(gray)
    for p in head.data.polygons:
        p.use_smooth = False
    render_preview("wilson_beach_preview.png", Vector((0.05, 0.0, 0.42)),
                   3.9, 1400, 1000, 80)

if __name__ == "__main__":
    build_conch()
    build_shell_bowl()
    build_gourd()
    build_feather()
    build_egg_nest()
    build_root_patch()
    build_dew_leaf()
    build_rope()
    build_sailcloth()
    build_blanket_scrap()
    build_group_preview()
    print("OK: lote praia e coleta completo em", OUT_DIR)
