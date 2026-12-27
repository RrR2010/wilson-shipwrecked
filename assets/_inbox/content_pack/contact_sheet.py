"""Contact sheets of the content pack, seen with the game's own camera (not committed to the engine).

Writes to previews/: catalogue.png (39 labelled models), works.png (the 30 works assembled on their moulds with real
models), camp.png (a camp at the exact framing the game starts with) and in_hand.png (small objects beside Wilson).

Run after generate_content_pack.py:  python contact_sheet.py  [catalogue|works|camp|small]   (needs bpy and Pillow)

How it works and how it was kept compact (step by step):
1. the camera copies diorama_camera.gd (55 degree lens, 38 degree tilt, no turn) and diorama.gd's day light and sand;
2. every model is a saved GLB, imported once per scene and instanced by copying its object tree;
3. a work is built from its sheet: each slot takes the next socket of its role and a model that meets its need;
4. all sheets are the same ``shot`` (place, frame, render) plus a Pillow grid with names.

Example:  python contact_sheet.py works
"""
from __future__ import annotations

import json
import sys
from math import atan2, cos, pi, radians, sin, tan
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_content_pack as pack  # noqa: E402  (bpy is imported in there)
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

ROOT: Path = pack.ROOT
INBOX: Path = ROOT.parent
REPO: Path = INBOX.parents[1]
SHEETS: Path = REPO / "docs" / "design-reviews" / "content-pack"
OUT: Path = ROOT / "previews"
TMP: Path = Path("/tmp/content_pack_cells")
# The game's camera (diorama_camera.gd): lens and tilt in degrees; turn 0 looks towards Blender +Y.
LENS, TILT, HEIGHT = 55.0, 38.0, 17.0
TOWARD_CAMERA = Vector((0, -cos(radians(TILT)), sin(radians(TILT))))
CACHE: dict[str, list] = {}


def linear(hex_color: str) -> tuple[float, float, float]:
    """sRGB "#rrggbb" to linear RGB."""
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
                 for v in (int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)))


def sheet_data() -> tuple[dict[str, dict], list[dict]]:
    """(new model id -> object sheet, work sheets) read from the content pack markdown."""
    objects, works = {}, []
    for path in sorted(SHEETS.glob("*.md")):
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith('{"id"'):
                data = json.loads(line)
                if "structure" in data:
                    works.append(data)
                elif "new" in data.get("model", {}):
                    objects[data["id"]] = data
    return objects, works


# ---------------------------------------------------------------- scene

def new_scene() -> None:
    """Empty file with the game's sand, sun and sky light."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    CACHE.clear()
    scene = bpy.context.scene
    ground = bpy.data.meshes.new("ground")
    ground.from_pydata([(-90, -90, -0.001), (90, -90, -0.001), (90, 90, -0.001), (-90, 90, -0.001)], [], [(0, 1, 2, 3)])
    mat = bpy.data.materials.new("game_sand")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*linear("#DEC690"), 1)
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    ground.materials.append(mat)
    scene.collection.objects.link(bpy.data.objects.new("ground", ground))
    # Sun: Godot rotation (-52, -38, 0) converted to the direction towards the light in Blender axes.
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy, sun.color, sun.angle = 0.95 * pi, linear("#fff0d2"), radians(3)
    holder = bpy.data.objects.new("sun", sun)
    holder.rotation_euler = Vector((-0.379, -0.485, 0.788)).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(holder)
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    back = world.node_tree.nodes["Background"]
    back.inputs["Color"].default_value, back.inputs["Strength"].default_value = (*linear("#cfe0f2"), 1), 0.45
    scene.world = world
    scene.render.engine, scene.view_settings.view_transform = "BLENDER_EEVEE", "Standard"
    scene.eevee.taa_render_samples = 32


def path_of(name: str) -> Path:
    """GLB of a model anywhere in the inbox (variants like name_a count)."""
    for pattern in (f"*/glb/{name}.glb", f"*/glb/{name}_a.glb"):
        found = sorted(INBOX.glob(pattern))
        if found:
            return found[0]
    raise FileNotFoundError(name)


def load(name: str) -> list:
    """Import a GLB once and keep it out of the scene as the template to copy (parents first)."""
    if name not in CACHE:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(path_of(name)))
        bpy.context.view_layer.update()
        # The importer's bone display mesh ("Icosphere") is editor furniture, not part of the model.
        fresh = [o for o in bpy.data.objects if o not in before and not o.name.startswith("Icosphere")]
        depth = lambda o: 0 if o.parent is None else 1 + depth(o.parent)
        CACHE[name] = sorted(fresh, key=depth)
        for obj in fresh:
            for col in list(obj.users_collection):
                col.objects.unlink(obj)
    return CACHE[name]


def put(name: str, matrix: Matrix) -> list:
    """Copy of a model placed by a world matrix; returns its objects."""
    copies = {}
    for obj in load(name):
        twin = copies[obj] = obj.copy()
        bpy.context.scene.collection.objects.link(twin)
        if obj.parent in copies:
            twin.parent = copies[obj.parent]
            twin.matrix_parent_inverse = obj.matrix_parent_inverse.copy()
        else:
            twin.matrix_world = matrix @ obj.matrix_world
        for mod in twin.modifiers:
            if mod.type == "ARMATURE" and mod.object in copies:
                mod.object = copies[mod.object]
    bpy.context.view_layer.update()
    return list(copies.values())


def corners(objects: list) -> list[Vector]:
    """World vertices of the meshes (the importer's bone shape meshes are not linked, so they are skipped)."""
    graph = bpy.context.evaluated_depsgraph_get()
    return [o.matrix_world @ v.co for o in objects if o.type == "MESH" for v in o.evaluated_get(graph).data.vertices]


def facing(x: float, y: float, turn: float = 205.0, scale: float = 1.0) -> Matrix:
    """Place on the ground with the front (+Y) towards the camera, a little turned to show depth."""
    return Matrix.Translation((x, y, 0)) @ Matrix.Rotation(radians(turn), 4, "Z") @ Matrix.Scale(scale, 4)


def shot(points: list[Vector], file: Path, size: tuple[int, int], margin: float = 0.90,
         height: float | None = None, focus: Vector | None = None) -> float:
    """Render with the game camera. Without ``height`` the picture height is fitted around the points."""
    scene = bpy.context.scene
    right = Vector((1, 0, 0))
    up = TOWARD_CAMERA.cross(right).normalized()
    half = tan(radians(LENS) / 2)
    aspect = size[0] / size[1]
    low = Vector([min(p[i] for p in points) for i in range(3)])
    high = Vector([max(p[i] for p in points) for i in range(3)])
    look = focus or Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2))
    if height is None:
        # Shift the focus until the projected box is centred, then keep the smallest distance that holds it all.
        distance = 1.0
        for _ in range(4):
            a, b = 0.02, 400.0
            for _ in range(40):
                distance = (a + b) / 2
                eye = look + TOWARD_CAMERA * distance
                inside = all((depth := (eye - p).dot(TOWARD_CAMERA)) > 0.02 and
                             abs((p - eye).dot(right)) <= depth * half * aspect * margin and
                             abs((p - eye).dot(up)) <= depth * half * margin for p in points)
                a, b = (a, distance) if inside else (distance, b)
            distance = b
            eye = look + TOWARD_CAMERA * distance
            proj = [((p - eye).dot(right) / (eye - p).dot(TOWARD_CAMERA), (p - eye).dot(up) / (eye - p).dot(TOWARD_CAMERA))
                    for p in points]
            look += right * (min(u for u, _ in proj) + max(u for u, _ in proj)) / 2 * distance
            look += up * (min(v for _, v in proj) + max(v for _, v in proj)) / 2 * distance
        height = 2 * distance * half
    distance = height / 2 / half
    cam = bpy.data.cameras.new("eye")
    cam.sensor_fit, cam.angle = "VERTICAL", radians(LENS)
    cam.clip_start, cam.clip_end = 0.02, 2000
    eye = bpy.data.objects.new("eye", cam)
    eye.location = look + TOWARD_CAMERA * distance
    eye.rotation_euler = (radians(90 - TILT), 0, 0)
    scene.collection.objects.link(eye)
    scene.camera = eye
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = str(file)
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(eye)
    return height


def grid(cells: list[tuple[Path, str, str]], columns: int, title: str, file: Path) -> None:
    """Paste the rendered cells in a grid, each with a name and a smaller line."""
    font = lambda s, bold=False: ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSans{'-Bold' if bold else ''}.ttf", s)
    w, h = Image.open(cells[0][0]).size
    label, head = 46, 70
    rows = (len(cells) + columns - 1) // columns
    page = Image.new("RGB", (columns * (w + 6) + 6, head + rows * (h + label + 6)), (58, 48, 38))
    draw = ImageDraw.Draw(page)
    draw.text((18, 18), title, font=font(30, True), fill=(250, 238, 210))
    for i, (path, name, detail) in enumerate(cells):
        x, y = 6 + (i % columns) * (w + 6), head + (i // columns) * (h + label + 6)
        page.paste(Image.open(path).convert("RGB"), (x, y))
        draw.text((x + 8, y + h + 3), name, font=font(17, True), fill=(250, 238, 210))
        draw.text((x + 8, y + h + 25), detail, font=font(13), fill=(205, 188, 155))
    page.save(file, optimize=True)


# ---------------------------------------------------------------- sheets

MOULD_PT = {"heap": "molde: monte", "platform": "molde: estrado", "stake": "molde: estaca", "frame": "molde: moldura",
            "lashing": "molde: amarração", "pit": "molde: cova"}


def catalogue() -> None:
    """One labelled cell per model: new objects theme by theme, then the moulds."""
    objects, _ = sheet_data()
    cells = []
    for name, (build, _, _) in pack.ASSETS.items():
        new_scene()
        placed = put(name, facing(0, 0))
        file = TMP / f"{name}.png"
        shot(corners(placed), file, (360, 270), 0.86)
        x, y, z = pack.common.size_of(build())
        title = objects[name]["name_pt"] if name in objects else MOULD_PT[name.removeprefix("work_")]
        cells.append((file, title, f"{name} · {x:.2f} × {y:.2f} × {z:.2f} m"))
    grid(cells, 7, "Content pack: 33 objetos novos + 6 moldes de obra (câmera do jogo, cada um enquadrado de perto)",
         OUT / "catalogue.png")


# Need of a slot -> models that satisfy it, used in turn. (name, scale)
NEEDS: dict[str, list[tuple[str, float]]] = {
    "structural_member": [("stake", 1.0)], "stony": [("round_stone_a", 1.3), ("round_stone_b", 1.1), ("round_stone_a", 1.6)],
    "shiny": [("old_coin", 1.8), ("broken_mirror", 0.6), ("old_coin", 1.5)], "covering": [("thatch_panel_a", 0.9)],
    "keeps_off": [("thatch_bundle_a", 1.0)], "binding_component": [("knot_wrap_a", 1.0)], "fuel": [("stake", 0.8)],
    "liquid_container": [("gourd", 1.2), ("coconut_half_a", 1.1)], "container": [("husk_cup_a", 1.2), ("woven_basket", 0.8)],
    "receives_impact": [("coconut_pin", 1.0)], "impact_surface": [("round_stone_a", 1.6)], "sittable": [("chopping_block", 0.75)],
    "work_surface": [("flat_stone_a", 1.0)], "pigment": [("clay_figure", 0.45), ("resin_lump", 1.0)],
    "rolls": [("leather_ball", 0.8)], "edible": [("wild_guava", 1.4)], "earthy": [("black_soil", 0.28)]}
# Works where a particular model tells the story better: (work, slot) -> (name, scale).
PICK: dict[tuple[str, str], tuple[str, float]] = {
    ("raft", "logs"): ("pole", 1.0), ("raft", "floats"): ("buoyant_cask", 0.75), ("raft", "sail"): ("sailcloth", 0.7),
    ("raft", "figurehead"): ("ship_lantern", 0.9), ("balance_beam", "beam"): ("plank", 1.2), ("woodpile", "rails"): ("driftwood", 1.0),
    ("woodpile", "posts"): ("stake", 1.0), ("drum_circle", "drum"): ("hollow_log", 0.45), ("drum_circle", "charm"): ("shell_chime", 0.6),
    ("gerald_table", "top"): ("flat_stone_a", 1.3), ("gerald_table", "offer"): ("limpets", 0.8), ("gerald_bell", "bell"): ("ship_kettle", 0.5),
    ("lookout_mast", "pole"): ("pole", 1.0), ("lookout_mast", "flag"): ("blanket_scrap", 0.7), ("lookout_mast", "shine"): ("ship_lantern", 0.8),
    ("captain_lounge", "roof"): ("sailcloth", 0.75), ("captain_lounge", "seat"): ("salvage_trunk", 0.45),
    ("hammock", "bed"): ("cloth_draped_a", 0.75), ("cliff_ladder", "rails"): ("rope", 0.8), ("shell_chime_post", "shines"): ("conch", 0.6),
    ("monument", "spire"): ("pole", 0.8), ("practice_post", "target"): ("coconut_half_a", 1.0), ("cistern", "lid"): ("thatch_panel_b", 0.8),
    ("cistern", "liner"): ("thatch_bundle_a", 0.8), ("weaving_frame", "warp"): ("fiber_vine", 0.8), ("view_frame", "beam"): ("stake", 1.3),
    ("pantry", "bin"): ("woven_basket", 1.0), ("bench", "seat"): ("plank", 1.1), ("campfire", "fuel"): ("stake", 0.55),
    ("signal_pyre", "base"): ("driftwood", 0.8), ("signal_pyre", "fuel"): ("thatch_bundle_a", 0.8)}
PREFIX = {"support": "SUPPORT", "covering": "COVER", "decoration": "DECOR", "vessel": "VESSEL", "binding": "BINDING"}


def build_work(work: dict, at: Matrix) -> list:
    """Mould of the work plus one model per slot part, each on the next socket of its role."""
    mould = put(f"work_{work['structure']}", at)
    sockets = {o.name.split(".")[0]: o.matrix_world.copy() for o in mould if o.name.startswith("SOCKET_")}
    placed, used = list(mould), {}
    for slot in work["slots"]:
        need = list(slot["needs"].values())[0]
        for i in range(slot["count"]):
            role = PREFIX.get(slot["role"], slot["role"].upper())
            used[role] = used.get(role, 0) + 1
            # A missing socket would raise here: the sheet asks for more than the mould offers.
            socket = sockets[f"SOCKET_{role}_{used[role]:02d}"]
            name, scale = PICK.get((work["id"], slot["id"]), NEEDS[need][i % len(NEEDS[need])])
            pts = corners(load(name))
            span = [max(p[k] for p in pts) - min(p[k] for p in pts) for k in range(2)]
            long_x = Matrix.Rotation(radians(-90), 4, "Z") if span[1] > span[0] * 1.15 else Matrix()
            placed += put(name, socket @ long_x @ Matrix.Scale(scale, 4))
    return placed


def works() -> None:
    """The 30 works as they would look complete, one cell each."""
    _, sheets = sheet_data()
    cells = []
    for work in sheets:
        new_scene()
        placed = build_work(work, facing(0, 0, 200))
        file = TMP / f"work_{work['id']}.png"
        shot(corners(placed), file, (420, 315), 0.90)
        cells.append((file, work["name_pt"], f"{work['id']} · {MOULD_PT[work['structure']]} · {work['scale']}"))
    grid(cells, 5, "Surpresa: as 30 obras montadas sobre os 6 moldes (prova dos encaixes, com peças que atendem cada vaga)",
         OUT / "works.png")


def wilson(x: float, y: float, turn: float, clip: str = "idle_happy") -> list:
    """Wilson in a pose of one of his clips, imported straight into the scene (a skin is not copied)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(INBOX / "wilson_duet" / "anim" / "glb" / "wilson_anim.glb"))
    fresh = [o for o in bpy.data.objects if o not in before and not o.name.startswith("Icosphere")]
    for obj in (o for o in bpy.data.objects if o not in before and o.name.startswith("Icosphere")):
        bpy.data.objects.remove(obj)
    rig = next(o for o in fresh if o.type == "ARMATURE")
    action = bpy.data.actions[next(a.name for a in bpy.data.actions if a.name.startswith(clip))]
    rig.animation_data_create()
    for track in list(rig.animation_data.nla_tracks):
        rig.animation_data.nla_tracks.remove(track)
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(int(action.frame_range[0]) + 20)
    for root in (o for o in fresh if o.parent is None):
        root.matrix_world = facing(x, y, turn) @ root.matrix_world
    bpy.context.view_layer.update()
    return fresh


def camp() -> None:
    """A camp at the framing the game starts with: 17 m of picture height, 1920 x 1080."""
    new_scene()
    _, sheets = sheet_data()
    by_id = {w["id"]: w for w in sheets}
    # Positions were laid out loose; this pulls the camp together without moving anything through anything.
    TIGHT = 0.82
    for name, x, y, turn in (("campfire", 0, 0.4, 200), ("bench", -0.4, -2.3, 30), ("captain_lounge", -5.2, 2.6, 190),
                             ("pantry", 2.6, 4.3, 190), ("raft", 8.0, -1.6, 250), ("shell_chime_post", 4.6, -3.6, 200),
                             ("garden_bed", -5.6, -2.6, 195), ("lookout_mast", 7.6, 4.6, 200), ("gerald_table", 3.4, 0.6, 210),
                             ("monument", -9.6, 0.2, 200), ("hammock", -1.8, 4.8, 185), ("drum_circle", -9.0, 4.6, 200)):
        build_work(by_id[name], facing(x * TIGHT, y * TIGHT, turn))
    for name, x, y, turn in (("salvage_trunk", 1.0, 2.6, 205), ("chopping_block", 1.8, -1.3, 200), ("sand_castle", 2.2, -4.6, 200),
                             ("cliff_nest", -10.4, -3.8, 200), ("hollow_log", -2.9, -5.2, 30), ("drip_spike", 11.2, 3.6, 200),
                             ("wrack_heap", 10.6, -4.8, 0), ("black_soil", -8.2, -5.0, 0), ("drift_net", 6.0, -5.6, 15),
                             ("clay_pot", 1.3, 0.9, 200), ("ship_kettle", -0.2, 1.5, 200), ("woven_basket", -2.0, 0.6, 200),
                             ("torch", 1.0, -0.7, 40), ("clay_figure", -2.7, -1.1, 190), ("nest_ladder", -12.0, 2.0, 70),
                             ("ship_lantern", -3.7, 1.2, 200), ("buoyant_cask", 4.4, 2.7, 200)):
        put(name, facing(x * TIGHT, y * TIGHT, turn))
    wilson(-1.0, -1.5, 25)
    shot([Vector((0, 0, 0))], OUT / "camp.png", (1920, 1080), height=HEIGHT, focus=Vector((0, -0.4, 0)))


def small() -> None:
    """Hand sized objects on a row beside Wilson, to judge them against him."""
    new_scene()
    objects, _ = sheet_data()
    names = [n for n, (_, tier, _) in pack.ASSETS.items() if tier == "S"]
    placed = []
    for i, name in enumerate(names):
        placed += put(name, facing((i % 8) * 0.48 - 1.45, -(i // 8) * 0.55 + 0.45))
    placed += wilson(-2.2, 0.3, 20)
    shot(corners(placed), OUT / "in_hand.png", (1600, 900), 0.93)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    TMP.mkdir(exist_ok=True)
    for job in sys.argv[1:] or ("catalogue", "works", "camp", "small"):
        {"catalogue": catalogue, "works": works, "camp": camp, "small": small}[job]()
