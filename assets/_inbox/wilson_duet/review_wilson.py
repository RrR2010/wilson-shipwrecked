"""Review side of generate_wilson.py: poses through bones, expressions, the two preview images and checks."""
from __future__ import annotations

from math import cos, radians, sin
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

from generate_wilson import HEAD_SCALE, K, fit

V = Vector
ROOT: Path = Path(__file__).resolve().parent
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def turn(rig: bpy.types.Object, name: str, axis: Vector, deg: float) -> None:
    """Rotate a pose bone about a world axis through its own head."""
    bone = rig.pose.bones[name]
    pivot = Matrix.Translation(bone.head)
    bone.matrix = pivot @ Matrix.Rotation(radians(deg), 4, axis) @ pivot.inverted() @ bone.matrix
    bpy.context.view_layer.update()


def aim(rig: bpy.types.Object, name: str, direction: tuple[float, float, float]) -> None:
    """Swing a pose bone so that it points along a world direction."""
    bone = rig.pose.bones[name]
    now = (bone.tail - bone.head).normalized()
    swing = now.rotation_difference(V(direction).normalized())
    axis, angle = swing.to_axis_angle()
    turn(rig, name, axis, angle * 180 / 3.141592653589793)


def move(rig: bpy.types.Object, name: str, delta: tuple[float, float, float]) -> None:
    """Translate a pose bone by a world offset."""
    bone = rig.pose.bones[name]
    bone.matrix = Matrix.Translation(V(delta)) @ bone.matrix
    bpy.context.view_layer.update()


def reset(rig: bpy.types.Object, body: bpy.types.Object) -> None:
    """Back to the T pose with a shut mouth."""
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    for block in body.data.shape_keys.key_blocks:
        block.value = 0
    bpy.context.view_layer.update()


def reach(rig: bpy.types.Object, side: str, wrist: Vector, elbow_hint: tuple[float, float, float]) -> None:
    """Two bone IK: put the wrist at a world point with the elbow swung towards a hint direction."""
    upper, fore = rig.pose.bones[side + "Arm"], rig.pose.bones[side + "ForeArm"]
    start, a, b = upper.head.copy(), upper.length, fore.length
    line = wrist - start
    length, u = min(line.length, a + b - .001), line.normalized()
    hint = V(elbow_hint)
    bend = (hint - u * hint.dot(u)).normalized()
    along = (a * a - b * b + length * length) / (2 * length)
    elbow = start + u * along + bend * max(0.0, a * a - along * along) ** .5
    aim(rig, side + "Arm", tuple(elbow - start))
    aim(rig, side + "ForeArm", tuple(wrist - fore.head))


def cup_point(rig: bpy.types.Object) -> Vector:
    """Where the drinking coconut sits: in front of the mouth socket of the posed head."""
    head = rig.pose.bones["Head"]
    return head.matrix @ rig.data.bones["Head"].matrix_local.inverted() @ fit(V((0, -.205, 1.300)), True)


def hands(rig: bpy.types.Object, side: str, curl: float) -> None:
    """Curl the finger chains of one hand (degrees per joint)."""
    s = 1 if side == "Left" else -1
    for finger, k in (("Thumb", .5), ("Index", .8), ("Middle", 1.0)):
        for i in (1, 2, 3):
            bone = rig.pose.bones[f"{side}Hand{finger}{i}"]
            along = (bone.tail - bone.head).normalized()
            palm = (rig.pose.bones[f"{side}Hand"].matrix.to_3x3()
                    @ rig.data.bones[f"{side}Hand"].matrix_local.to_3x3().inverted() @ -Z)
            axis = along.cross(palm)
            if axis.length > 1e-4:
                turn(rig, bone.name, axis.normalized(), curl * k)


def face(rig: bpy.types.Object, body: bpy.types.Object, mouth: dict[str, float], upper: tuple[float, float],
         lower: tuple[float, float], brows: tuple[tuple[float, float], tuple[float, float]], gaze: float = 0.0,
         jaw: float = 0.0) -> None:
    """Set one expression: shape keys, lid closing angles, brow (lift, tilt) pairs, gaze and jaw."""
    for key, value in mouth.items():
        body.data.shape_keys.key_blocks[key].value = value
    for i, side in enumerate(("Left", "Right")):
        s = 1 if side == "Left" else -1
        turn(rig, side + "LidUpper", X, upper[i])
        turn(rig, side + "LidLower", X, -lower[i])
        lift, tilt = brows[i]
        move(rig, side + "Brow", (0, 0, lift * HEAD_SCALE))
        turn(rig, side + "Brow", Y, -s * tilt)
        turn(rig, side + "Eye", Z, gaze)
    turn(rig, "Jaw", X, jaw)


# Expressions of the reference sheet. Positive brow tilt raises the OUTER end; negative raises the inner end.
FACES = {
    "alegre": dict(mouth={"mouth_smile": 1.0, "mouth_open": .55}, upper=(-4, -4), lower=(4, 4),
                   brows=((.014, 4), (.014, 4))),
    "assustado": dict(mouth={"mouth_o": .8, "mouth_open": .6}, upper=(-12, -12), lower=(-6, -6),
                      brows=((.028, -8), (.028, -8))),
    "enjoado": dict(mouth={"mouth_frown": 1.0}, upper=(29, 29), lower=(8, 8), brows=((.010, -26), (.010, -26))),
    "desconfiado": dict(mouth={"mouth_smile": .35}, upper=(30, 27), lower=(18, 16),
                        brows=((-.016, 22), (.019, -6)), gaze=-17),
}


def pose(rig: bpy.types.Object, name: str) -> None:
    """Test poses, built with bone rotations only (the character faces -Y)."""
    if name == "andando":
        aim(rig, "LeftUpLeg", (0.02, -.50, -.87)); aim(rig, "LeftLeg", (0, -.20, -1)); aim(rig, "LeftFoot", (0, -1, -.25))
        aim(rig, "RightUpLeg", (-.02, .38, -.92)); aim(rig, "RightLeg", (0, .80, -.60)); aim(rig, "RightFoot", (0, -.45, -.90))
        turn(rig, "Spine1", Z, 6); turn(rig, "Spine", X, 5)
        aim(rig, "LeftArm", (.22, .45, -.87)); aim(rig, "LeftForeArm", (.14, .15, -.98))
        aim(rig, "RightArm", (-.22, -.45, -.87)); aim(rig, "RightForeArm", (-.12, -.82, -.56))
        for side in ("Left", "Right"):
            hands(rig, side, 16)
        move(rig, "Hips", (0, 0, -.012 * K))
    elif name == "sentado":
        move(rig, "Hips", (0, 0, -.64 * K))
        turn(rig, "Spine", X, -10); turn(rig, "Head", X, 8)
        for side, s in (("Left", 1), ("Right", -1)):
            aim(rig, side + "UpLeg", (s * .40, -.50, .77) if s > 0 else (s * .30, -.95, -.03))
            aim(rig, side + "Leg", (s * .02, -.70, -.71) if s > 0 else (s * .05, -1, -.05))
            aim(rig, side + "Foot", (s * .1, -.95, -.30) if s > 0 else (s * .2, -.35, .92))
            aim(rig, side + "Arm", (s * .50, .45, -.74)); aim(rig, side + "ForeArm", (s * .32, .62, -.72))
            aim(rig, side + "Hand", (s * .8, .55, -.2))
    elif name == "agachado":
        move(rig, "Hips", (0, .14 * K, -.402 * K))
        turn(rig, "Spine", X, 24); turn(rig, "Spine1", X, 12); turn(rig, "Head", X, -26)
        for side, s in (("Left", 1), ("Right", -1)):
            aim(rig, side + "UpLeg", (s * .34, -.92, .18)); aim(rig, side + "Leg", (-s * .08, .52, -.85))
            aim(rig, side + "Foot", (s * .12, -.95, -.28))
            aim(rig, side + "Arm", (s * .30, -.62, -.72)); aim(rig, side + "ForeArm", (-s * .10, -.90, -.42))
            hands(rig, side, 20)
    elif name == "bracos_para_cima":
        for side, s in (("Left", 1), ("Right", -1)):
            aim(rig, side + "Shoulder", (s, 0, .30)); aim(rig, side + "Arm", (s * .40, -.04, .92))
            aim(rig, side + "ForeArm", (s * .14, -.06, .99)); aim(rig, side + "Hand", (s * .18, -.06, .98))
        turn(rig, "Spine1", X, -5); turn(rig, "Head", X, -10)
    elif name == "bebendo":
        turn(rig, "Neck", X, -10); turn(rig, "Head", X, -16)
        cup = cup_point(rig)
        for side, s in (("Left", 1), ("Right", -1)):
            reach(rig, side, cup + V((s * .185, .040, -.140)), (s * .75, -.2, -.65))
            aim(rig, side + "Hand", (-s * .78, -.45, .44))
            hands(rig, side, 17)


def prop(rig: bpy.types.Object) -> list[bpy.types.Object]:
    """Preview only coconut half (from the coconut batch) held for the drinking pose, if present."""
    path = ROOT.parent / "coconut" / "glb" / "coconut_half_a.glb"
    if not path.exists():
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    new = [o for o in bpy.data.objects if o not in before]
    for obj in new:
        if obj.parent not in new:
            obj.matrix_world = (Matrix.Translation(cup_point(rig) - V((0, 0, .06))) @ Matrix.Rotation(radians(-42), 4, "X")
                                @ obj.matrix_world)
    return new


# ---------------------------------------------------------------- rendering

def stage() -> bpy.types.Object:
    """Cream backdrop, soft key and fill lights, orthographic camera, EEVEE."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 24
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (.80, .74, .66, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = .55
    scene.world = world
    for name, energy, rx, rz, colour in (("key", 2.6, 48, -35, (1, .95, .88)), ("rim", 1.0, 60, 140, (.85, .9, 1))):
        light = bpy.data.lights.new(name, "SUN")
        light.energy, light.color, light.angle = energy, colour, radians(25)
        obj = bpy.data.objects.new(name, light)
        obj.rotation_euler = (radians(rx), 0, radians(rz))
        scene.collection.objects.link(obj)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def shot(cam: bpy.types.Object, azimuth: float, elevation: float, target: Vector, height: float,
         size: tuple[int, int]) -> np.ndarray:
    """Render one orthographic view (azimuth 0 = from the front) over the cream background."""
    scene = bpy.context.scene
    a, e = radians(azimuth), radians(elevation)
    direction = V((sin(a) * cos(e), -cos(a) * cos(e), sin(e)))
    cam.location = target + direction * 5
    cam.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    cam.data.ortho_scale = height * max(size) / size[1]
    scene.render.resolution_x, scene.render.resolution_y = size
    path = ROOT / "previews" / "_shot.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(path), check_existing=False)
    pixels = np.empty(size[0] * size[1] * 4, np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    path.unlink()
    pixels = pixels.reshape(size[1], size[0], 4)
    paper = np.array((.965, .930, .860), np.float32)
    rgb = pixels[..., :3] * pixels[..., 3:] + paper * (1 - pixels[..., 3:])
    return np.dstack((rgb, np.ones(rgb.shape[:2], np.float32)))


def save(pixels: np.ndarray, name: str) -> None:
    """Write a composed sheet (rows stored bottom up, as Blender does)."""
    image = bpy.data.images.new(name, pixels.shape[1], pixels.shape[0], alpha=True)
    image.pixels.foreach_set(np.ascontiguousarray(pixels, np.float32).ravel())
    image.filepath_raw, image.file_format = str(ROOT / "previews" / f"{name}.png"), "PNG"
    image.save()


def ground(size: float = 60) -> bpy.types.Object:
    """Flat sand floor for the pose sheet."""
    mesh = bpy.data.meshes.new("floor")
    mesh.from_pydata([(-size, -size, -.001), (size, -size, -.001), (size, size, -.001), (-size, size, -.001)], [],
                     [(0, 1, 2, 3)])
    mat = bpy.data.materials.new("preview_sand")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.72, .62, .44, 1)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new("floor", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


# Test poses of the second sheet: name and camera azimuth.
POSES = (("andando", 62), ("sentado", 58), ("agachado", 48), ("bracos_para_cima", 22), ("bebendo", 38))


def render(rig: bpy.types.Object, parts: dict[str, bpy.types.Object]) -> None:
    """Sheet 1: front/side/back T pose and four faces. Sheet 2: five test poses. Sheet 3: 150 px readability."""
    (ROOT / "previews").mkdir(exist_ok=True)
    cam, body = stage(), parts["body"]
    reset(rig, body)
    views = [shot(cam, a, 0, V((0, 0, .93)), 1.92, size) for a, size in ((0, (1100, 1100)), (90, (460, 1100)), (180, (1100, 1100)))]
    top = np.hstack(views)
    faces = []
    for name, settings in FACES.items():
        reset(rig, body)
        face(rig, body, **settings)
        for side, s in (("Left", 1), ("Right", -1)):
            aim(rig, side + "Arm", (s * .25, 0, -.97)); aim(rig, side + "ForeArm", (s * .2, -.05, -.98))
        faces.append(shot(cam, 0, 0, V((0, 0, 1.44)), .86, (665, 800)))
    save(np.vstack((np.hstack(faces), top)), "wilson_tpose_expressoes")
    floor, tiles = ground(), []
    for name, azimuth in POSES:
        reset(rig, body)
        pose(rig, name)
        extra = prop(rig) if name == "bebendo" else []
        tiles.append(shot(cam, azimuth, 12, V((0, -.10, .98)), 2.30, (640, 1000)))
        for obj in extra:
            bpy.data.objects.remove(obj)
    save(np.hstack(tiles), "wilson_poses")
    bpy.data.objects.remove(floor)
    reset(rig, body)
    small(cam, rig, parts)


def small(cam: bpy.types.Object, rig: bpy.types.Object, parts: dict[str, bpy.types.Object], tall: int = 150) -> None:
    """Readability sheet at native size: four faces and the walk with Wilson ``tall`` pixels high.

    Top row looks from the front, bottom row from the game camera (38 degrees down, 45 around).
    """
    body, (w, h) = parts["body"], (120, 180)
    rows = []
    for elevation, turned in ((0, None), (38, 45)):
        tiles = []
        for name in (*FACES, "andando"):
            reset(rig, body)
            if name in FACES:
                face(rig, body, **FACES[name])
                for side, s in (("Left", 1), ("Right", -1)):
                    aim(rig, side + "Arm", (s * .28, 0, -.96)); aim(rig, side + "ForeArm", (s * .2, -.08, -.98))
            else:
                pose(rig, name)
            azimuth = 62 if name == "andando" and turned is None else turned or 0
            # Frame by the posed vertices, so the figure spans exactly ``tall`` pixels on screen.
            a, e = radians(azimuth), radians(elevation)
            back = V((sin(a) * cos(e), -cos(a) * cos(e), sin(e)))
            right = V((cos(a), sin(a), 0))
            up = back.cross(right)
            graph = bpy.context.evaluated_depsgraph_get()
            points = [v.co for o in parts.values() for v in o.evaluated_get(graph).data.vertices]
            ys, xs = [p.dot(up) for p in points], [p.dot(right) for p in points]
            centre = up * ((min(ys) + max(ys)) / 2) + right * ((min(xs) + max(xs)) / 2)
            tiles.append(shot(cam, azimuth, elevation, centre, (max(ys) - min(ys)) * h / tall, (w, h)))
        rows.append(np.hstack(tiles))
    save(np.vstack(rows[::-1]), "wilson_150px")
    reset(rig, body)


def run(rig: bpy.types.Object, parts: dict[str, bpy.types.Object], images: bool = True) -> None:
    """Render the sheets (optional) and print the measured checklist."""
    if images:
        render(rig, parts)
    import check_wilson
    check_wilson.run(rig, parts)
