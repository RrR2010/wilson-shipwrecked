"""Preview of the constructions: stills of each stage and a film of Wilson carrying every part to its socket.

How it works and how it was kept compact (step by step):
1. nothing is positioned here: the scene reads recipes.json, imports the site GLB and puts each part on the
   socket the GLB carries, so the film also proves that the exported data is enough to build in the engine;
2. every part is imported once and copied (linked mesh data) for each use;
3. Wilson is the game's own rigged GLB; his walk_carry and put_down clips are sampled frame by frame, and the part he
   holds is placed by its ANCHOR_GRIP between his two hand sockets;
4. one camera per construction, the same for stills and film, so progress is easy to compare.

Example: stills, then the film frames of one construction
    python render_builds.py stills /tmp/out
    python render_builds.py film /tmp/out drying_rack
"""
from __future__ import annotations

import json
import sys
from math import atan2, ceil, cos, pi, radians, sin
from pathlib import Path

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
import generate_builds as g  # noqa: E402  (bpy is imported in there)
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

FPS: int = 12
SIZE: tuple[int, int] = (480, 576)
# Construction -> (camera distance, height looked at, pile of parts, where Wilson ends[, azimuth, tilt]).
VIEWS: dict[str, tuple] = {
    "drying_rack": (5.3, 0.75, (-1.9, -0.7), (1.15, 0.35)), "campfire": (6.3, 0.45, (-1.8, -0.5), (1.2, 0.6)),
    "rain_catch": (6.2, 0.75, (-2.0, -0.7), (1.3, 0.7)), "hut": (9.4, 0.8, (-2.7, -1.0), (2.2, 0.5))}
SKIP = ("ANCHOR_", "SOCKET_")


def load(path: Path) -> list[bpy.types.Object]:
    """Import a GLB and return its new objects."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [o for o in bpy.data.objects if o not in before]


class Library:
    """Parts imported once, hidden, then copied wherever they are needed."""

    def __init__(self) -> None:
        self.parts: dict[str, list[tuple[bpy.types.Mesh, Matrix]]] = {}
        self.grips: dict[str, Vector] = {}

    def fetch(self, name: str) -> None:
        """Keep the meshes and the grip of a part."""
        if name in self.parts:
            return
        objs = load(g.glb_path(name))
        bpy.context.view_layer.update()
        self.parts[name] = [(o.data, o.matrix_world.copy()) for o in objs if o.type == "MESH"]
        grips = [o.matrix_world.translation.copy() for o in objs if o.name.startswith("ANCHOR_GRIP")]
        self.grips[name] = grips[0] if grips else Vector((0, 0, 0.05))
        for o in objs:
            bpy.data.objects.remove(o)

    def place(self, name: str, at: Matrix) -> list[tuple[bpy.types.Object, Matrix]]:
        """A new instance of the part at ``at``."""
        self.fetch(name)
        out = []
        for mesh, local in self.parts[name]:
            obj = bpy.data.objects.new(name, mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.matrix_world = at @ local
            out.append((obj, local))
        return out


def stage(key: str) -> bpy.types.Object:
    """Empty scene with sand, sky, sun and the construction's camera."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, -0.001))
    sand = bpy.data.materials.new("sand")
    sand.use_nodes = True
    sand.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.64, 0.47, 0.24, 1)
    sand.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    bpy.context.object.data.materials.append(sand)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    s.collection.objects.link(sun)
    sun.data.energy, sun.data.color, sun.data.angle = 3.2, (1.0, 0.94, 0.84), radians(4)
    sun.rotation_euler = (radians(42), radians(-32), 0)
    world = bpy.data.worlds.new("sky")
    s.world = world
    world.use_nodes = True
    back = world.node_tree.nodes["Background"]
    back.inputs[0].default_value, back.inputs[1].default_value = (0.50, 0.66, 0.85, 1), 0.75
    dist, height = VIEWS[key][:2]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    s.collection.objects.link(cam)
    s.camera = cam
    cam.data.lens = 55
    # The front of a construction is +Y: look from there, a bit to the side and from above.
    # A view may carry its own angles (degrees); looking into a doorway needs a lower, more frontal camera.
    azimuth, tilt = (radians(v) for v in (VIEWS[key][4:] or (24, 28)))
    target = Vector((0, 0, height))
    cam.location = target + Vector((-dist * cos(tilt) * sin(azimuth), dist * cos(tilt) * cos(azimuth),
                                    dist * sin(tilt)))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising, s.cycles.max_bounces = 6, True, 3
    s.render.image_settings.file_format, s.render.image_settings.quality = "JPEG", 92
    s.view_settings.view_transform = "Standard"
    s.render.use_persistent_data = True
    s.render.resolution_x, s.render.resolution_y = SIZE
    return cam


def sockets_of(site: str) -> dict[str, Matrix]:
    """Import the site and read every socket and approach point it carries."""
    objs = load(ROOT / "glb" / f"{site}.glb")
    bpy.context.view_layer.update()
    found = {o.name: o.matrix_world.copy() for o in objs if o.name.startswith(SKIP)}
    for o in objs:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    return found


def pieces(row: dict, sockets: dict[str, Matrix]) -> list[tuple[str, Matrix]]:
    """Parts placed by one step with their final transforms."""
    out = [(row["part"], sockets[row["socket"]] @ Matrix.Scale(row.get("scale", 1.0), 4))]
    return out + [(e["part"], sockets[e["socket"]]) for e in row.get("with", [])]


def render(path: Path) -> None:
    """Render the current scene to a file."""
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def stills(out: Path, recipes: dict) -> None:
    """One picture per step of every construction (the progress as the player would see it)."""
    for key, build in recipes.items():
        if len(sys.argv) > 3 and key not in sys.argv[3:]:
            continue
        stage(key)
        lib, sockets = Library(), sockets_of(build["site"])
        render(out / f"{key}_00.jpg")
        for row in build["steps"]:
            for name, at in pieces(row, sockets):
                lib.place(name, at)
            render(out / f"{key}_{row['step']:02d}.jpg")


class Wilson:
    """The game's character: walks carrying, then bends and puts the part down."""

    def __init__(self) -> None:
        objs = load(g.ASSETS / "models" / "characters" / "wilson" / "wilson.glb")
        self.rig = next(o for o in objs if o.type == "ARMATURE")
        self.root = self.rig.parent or self.rig
        # The importer adds a helper shape for the bones: it is not part of the character.
        for o in [o for o in objs if o.parent is None and o is not self.root]:
            objs.remove(o)
            bpy.data.objects.remove(o)
        self.hands = [o for o in objs if o.name.startswith("SOCKET_HAND")]
        self.rig.animation_data_create()
        self.root.rotation_mode = "XYZ"
        bpy.context.scene.frame_set(1)

    def pose(self, clip: str, seconds: float, position: Vector, heading: float) -> Vector:
        """Show ``clip`` at ``seconds``, standing at ``position`` facing ``heading``; returns the point between hands."""
        action = bpy.data.actions[clip]
        data = self.rig.animation_data
        data.action = action
        if action.slots:
            data.action_slot = action.slots[0]
        first, last = action.frame_range
        rate = bpy.context.scene.render.fps
        frame = first + (seconds * rate) % max(last - first, 1)
        bpy.context.scene.frame_set(int(frame), subframe=frame % 1)
        self.root.location = position
        # The imported model faces -Y in Blender axes.
        self.root.rotation_euler = (0, 0, heading + pi / 2)
        bpy.context.view_layer.update()
        return sum((h.matrix_world.translation for h in self.hands), Vector()) / len(self.hands)

    def length(self, clip: str) -> float:
        """Seconds of a clip."""
        first, last = bpy.data.actions[clip].frame_range
        return (last - first) / bpy.context.scene.render.fps


def film(out: Path, recipes: dict, key: str, only: set[int] | None = None) -> None:
    """Numbered frames of one construction plus a text file saying which step each frame shows."""
    build = recipes[key]
    stage(key)
    lib, sockets = Library(), sockets_of(build["site"])
    wilson = Wilson()
    px, py = VIEWS[key][2]
    pile = Vector((px, py, 0))
    frames, labels = 0, []

    def shoot(text: str) -> None:
        nonlocal frames
        if only is None or frames in only:
            render(out / f"{key}_{frames:04d}.jpg")
        labels.append(text)
        frames += 1

    total = len(build["steps"])
    previous = ""
    for row in build["steps"]:
        placed = pieces(row, sockets)
        stand = sockets[row["approach"]].translation.copy()
        stand.z = 0
        final = placed[0][1]
        lib.fetch(placed[0][0])
        grip = lib.grips[placed[0][0]]
        way = stand - pile
        heading = atan2(way.y, way.x)
        text = f"{row['step']}/{total}  {row['label']}"
        held = [lib.place(name, m) for name, m in placed]
        rot, loc_scale = final.to_quaternion(), final.to_scale()

        def carry(hand: Vector, facing: float, blend: float) -> None:
            """Part held by its grip (blend 0) easing into its final pose (blend 1)."""
            # Long parts are carried across the body, level.
            holding = Matrix.Rotation(facing + pi / 2, 4, "Z")
            start_pos = hand - holding @ Vector((grip.x * loc_scale.x, grip.y * loc_scale.y, grip.z * loc_scale.z))
            start_rot = holding.to_quaternion()
            pos = start_pos.lerp(final.translation, blend)
            now = Matrix.LocRotScale(pos, start_rot.slerp(rot, blend), loc_scale)
            shift = now @ final.inverted()
            for group, (_, m) in zip(held, placed):
                for obj, local in group:
                    obj.matrix_world = shift @ m @ local

        # The second and later copies of a part arrive faster, so long roofs do not drag.
        repeated = row["part"].rstrip("ab") == previous
        previous = row["part"].rstrip("ab")
        walk = 0.35 if repeated else min(max(way.length / 2.4, 0.5), 1.0)
        for i in range(ceil(walk * FPS)):
            t = i / ceil(walk * FPS)
            carry(wilson.pose("walk_carry", i / FPS * 1.2, pile.lerp(stand, t), heading), heading, 0.0)
            shoot(text)
        towards = final.translation - stand
        face = atan2(towards.y, towards.x) if towards.xy.length > 0.05 else heading
        bend = 0.7 if repeated else min(wilson.length("put_down"), 1.1)
        for i in range(ceil(bend * FPS)):
            t = i / max(ceil(bend * FPS) - 1, 1)
            hand = wilson.pose("put_down", t * wilson.length("put_down") * 0.98, stand, face)
            ease = min(max((t - 0.25) / 0.45, 0.0), 1.0)
            carry(hand, face, ease * ease * (3 - 2 * ease))
            shoot(text)
        carry(Vector(), face, 1.0)
    # Hold the finished construction, with Wilson stepping aside to admire it.
    side = Vector((*VIEWS[key][3], 0))
    face = atan2(-side.y, -side.x)
    for i in range(FPS * 2):
        wilson.pose("cheer" if i < FPS else "idle_happy", i / FPS, side, face)
        shoot(f"{total}/{total}  Pronto")
    (out / f"{key}_labels.json").write_text(json.dumps(labels, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    mode, target = sys.argv[1], Path(sys.argv[2])
    target.mkdir(parents=True, exist_ok=True)
    data = json.loads((ROOT / "recipes.json").read_text(encoding="utf-8"))
    # A list of frame numbers after the id renders just those, to check the staging quickly.
    only = {int(n) for n in sys.argv[4:]} or None
    stills(target, data) if mode == "stills" else film(target, data, sys.argv[3], only)
