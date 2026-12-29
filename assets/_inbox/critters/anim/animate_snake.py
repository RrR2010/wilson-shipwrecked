"""The snake, rebuilt so it can move like one: one skinned body that coils, slithers stretched out and changes over.

Run through ``animate_critters.py`` (Blender 5.2.1 or the ``bpy`` module). The coiled model of ``../glb/`` cannot
stretch (its coil is one rigid mesh), so this file skins a new body along a chain of bones; head, eyes, lids and
tongue are the model's own meshes.

How it works and how it was kept compact (step by step):
1. the body is one polyline of BONES equal segments, tail to head; every pose is just where its joints are;
2. coiled is the modelled coil and neck resampled; stretched is a serpenoid curve (the heading swings as a wave
   running to the tail), so it slithers without changing length;
3. coiling and uncoiling are head first: the body is a window sliding along a path (the slithering curve into the
   spiral, or off the spiral onto that curve), starting or ending at the speed and wave phase of "move";
4. after any blend the joints are re-spaced from the head, so the body never stretches;
5. the clips stay on the origin; how far the animal really moves is exported ("travel", "speed") for the engine;
6. one bone per segment (no parents, so a pose is a list of matrices) plus head, two lids and tongue; ring
   vertices blend between neighbouring bones, which bends smoothly.

Example, through the batch script:  python -c "import animate_critters as a; a.animate('snake')"
"""
from __future__ import annotations

from math import atan2, ceil, cos, pi, radians, sin
from pathlib import Path
from random import Random

import animate_critters as base
import generate_critters as c
import bpy
from mathutils import Matrix, Quaternion, Vector

BONES: int = 34
SIDES: int = 7
# Slithering: length of one wave (m), how far the heading swings, speed along the body (one wave per "move" loop).
WAVE: float = 0.95
SWING: float = radians(48)
SPEED: float = WAVE / 1.6
# Ground speed of "move" (m/s): the speed along the body times the mean forward share of the curve.
FORWARD: float = SPEED * sum(cos(SWING * sin(2 * pi * k / 100)) for k in range(100)) / 100
# Height of the bone chain in the bind pose; only the bind, never seen.
BIND_Z: float = 0.1
Points = list[Vector]


def coil_points(extra: int = 0) -> Points:
    """The modelled spiral, tail to inner end; ``extra`` points continue it inwards."""
    out: Points = []
    for i in range(27 + extra):
        r = min(0.045, 0.006 + 0.008 * i)
        turn = max(0.175 - 0.0045 * i, 0.04)
        out.append(Vector((turn * cos(i * 0.52), turn * sin(i * 0.52), r * 0.9 + 0.0026 * min(max(i - 8, 0), 22))))
    return out


SKULL: Vector = Vector((0, 0.070, 0.370))
COIL: Points = coil_points()
NECK: Points = [COIL[-1].lerp(Vector((0, -0.020, 0.200)), 0.7), Vector((0, -0.040, 0.270)),
                Vector((0, -0.005, 0.345)), SKULL]


def measure(path: Points) -> list[float]:
    """Distance along the path at every point."""
    total = [0.0]
    for a, b in zip(path, path[1:]):
        total.append(total[-1] + (b - a).length)
    return total


def along(path: Points, lengths: list[float], at: float) -> Vector:
    """Point at distance ``at`` along the path (clamped to its ends)."""
    for i in range(1, len(path)):
        if at <= lengths[i] or i == len(path) - 1:
            u = (at - lengths[i - 1]) / max(lengths[i] - lengths[i - 1], 1e-9)
            return path[i - 1].lerp(path[i], min(max(u, 0.0), 1.0))
    return path[0]


def window(path: Points, start: float, segment: float) -> Points:
    """The joints of a body whose tail is ``start`` metres along the path."""
    lengths = measure(path)
    return [along(path, lengths, start + i * segment) for i in range(BONES + 1)]


POSED: Points = [*COIL, *NECK]
LENGTH: float = measure(POSED)[-1]
SEGMENT: float = LENGTH / BONES
# Where the head is along the slithering curve when "uncoil" ends: whole waves, so "move" takes over in phase.
HEAD_END: float = WAVE * round(LENGTH / WAVE)
COILED: Points = window(POSED, 0.0, SEGMENT)


def radius(joint: int) -> float:
    """Body thickness: thin tail, thick middle, slimmer neck."""
    s = joint * SEGMENT
    return min(base.keys(s, (LENGTH - 0.5, 0.045), (LENGTH - 0.15, 0.034)), 0.006 + 0.10 * s)


def spaced(points: Points) -> Points:
    """Re-space the joints from the head so every segment keeps its length, and keep the belly on the sand."""
    out = [p.copy() for p in points]
    for i in range(BONES - 1, -1, -1):
        way = out[i] - out[i + 1]
        out[i] = out[i + 1] + (way.normalized() if way.length > 1e-6 else Vector((0, -1, 0))) * SEGMENT
        out[i].z = max(out[i].z, radius(i) * 0.9)
    return out


def mix(a: Points, b: Points, u: float) -> Points:
    """Blend two poses by the heading of each segment (not by joint positions, which crinkles the body)."""
    k = base.keys(u, (0, 0), (1, 1))
    out = [a[BONES].lerp(b[BONES], k)] * (BONES + 1)
    for i in range(BONES - 1, -1, -1):
        way = (a[i] - a[i + 1]).normalized()
        out[i] = out[i + 1] + way.slerp((b[i] - b[i + 1]).normalized(), k, way) * SEGMENT
    # Keep the middle of the body where a plain blend would have it.
    middle = sum((p.lerp(q, k) for p, q in zip(a, b)), Vector()) / len(a)
    drift = middle - sum(out, Vector()) / len(out)
    return [p + drift for p in out]


def heading(sigma: float) -> float:
    """Direction (radians off +Y) of the slithering curve ``sigma`` metres along it."""
    return -SWING * sin(2 * pi * sigma / WAVE)


def trail(anchor: Vector, length: float, back: bool = False, step: float = 0.02) -> Points:
    """The fixed curve a slithering body follows, ``length`` metres from ``anchor``, ahead of it or behind it."""
    out, sign = [anchor.copy()], -1 if back else 1
    for k in range(1, ceil(length / step) + 1):
        turn = heading(sign * (k - 0.5) * step)
        out.append(out[-1] + Vector((sin(turn), cos(turn), 0)) * step * sign)
    return out[::-1] if back else out


def stretched(p: float) -> Points:
    """Slithering on the spot, head to +Y, centred: ``p`` runs one wave down the body."""
    points = [Vector()] * (BONES + 1)
    for i in range(BONES - 1, -1, -1):
        back = (BONES - i - 0.5) * SEGMENT
        swing = SWING * min(0.3 + back / 0.45, 1.0) * sin(2 * pi * (back / WAVE - p))
        points[i] = points[i + 1] - Vector((sin(swing), cos(swing), 0)) * SEGMENT
    middle = sum(points, Vector()) / len(points)
    # The head is carried a little off the ground.
    return [Vector((q.x - middle.x, q.y - middle.y,
                    radius(i) * 0.9 + 0.085 * base.keys((BONES - i) * SEGMENT, (0.0, 1), (0.34, 0))))
            for i, q in enumerate(points)]


def centre(points: Points) -> Vector:
    """Middle of a pose on the ground."""
    middle = sum(points, Vector()) / len(points)
    return Vector((middle.x, middle.y, 0))


def hermite(u: float, distance: float, seconds: float, leaving: bool) -> float:
    """Metres slid after share ``u``: from rest to slithering speed (``leaving``), or from that speed to rest."""
    u = min(max(u, 0.0), 1.0)
    ramp = (u ** 3 - u ** 2) if leaving else (u ** 3 - 2 * u ** 2 + u)
    return distance * u * u * (3 - 2 * u) + SPEED * seconds * ramp


def slid(name: str, u: float) -> tuple[Points, float, Vector]:
    """A change of state at share ``u``: the body on its way (seen from the coil), its wave phase, and how far the
    whole animal has moved from the coil (the pose is drawn without it, so it stays on the origin)."""
    spiral, seconds = coil_points(14), CLIPS[name][0]
    if name == "uncoil":
        # Off the inner end of the coil, a short bend to +Y, then the slithering curve.
        bend = [spiral[-1].lerp(Vector((0.02, 0.24, 0.10)), k / 6) for k in range(1, 7)]
        away = trail(bend[-1], HEAD_END + 0.1)[1:]
        for k, q in enumerate(away):
            q.z = max(0.04, 0.10 - 0.004 * k)
        distance = measure(spiral + bend)[-1] + HEAD_END - LENGTH
        gone = hermite((u - 0.03) / 0.97, distance, 0.97 * seconds, True)
        world = window(spiral + bend + away, gone, SEGMENT)
        return world, (HEAD_END - distance + gone) / WAVE, centre(world) * base.keys(u, (0.1, 0), (0.6, 1))
    # Along the slithering curve into the outer end of the coil, and round it.
    approach = trail(spiral[0], LENGTH, True)
    gone = hermite(u, LENGTH, seconds, False)
    world = window(approach[:-1] + spiral, measure(approach)[-1] - LENGTH + gone, SEGMENT)
    return world, gone / WAVE, centre(world) * (1 - base.keys(u, (0.3, 0), (0.8, 1)))


def uncoiling(u: float) -> tuple[Points, float]:
    """Head first out of the coil, ending exactly on the first frame of "move", already at its speed."""
    world, phase, shift = slid("uncoil", u)
    pose = mix(COILED, [q - shift for q in world], u / 0.24)
    return spaced(mix(pose, stretched(phase), (u - 0.7) / 0.3)), phase


def coiling(u: float) -> tuple[Points, float]:
    """From the first frame of "move", still at its speed, head first into the spiral; then the neck rises."""
    world, phase, shift = slid("coil", u)
    pose = mix(stretched(phase), [q - shift for q in world], u / 0.25)
    return spaced(mix(pose, COILED, (u - 0.66) / 0.34)), phase


def travel(name: str, every: float = 0.1) -> list[list[float]]:
    """[seconds, x, z] (Godot axes, metres from where the clip starts): move the node by this while it plays."""
    seconds = CLIPS[name][0]
    times = [min(k * every, seconds) for k in range(round(seconds / every) + 1)]
    start = slid(name, 0.0)[2]
    moves = [slid(name, t / seconds)[2] - start for t in times]
    return [[round(t, 2), round(m.x, 3) + 0.0, round(-m.y, 3) + 0.0] for t, m in zip(times, moves)]


def raised(sway: float, lean: float) -> Points:
    """Coiled, with the neck swayed (degrees about up) and leaned (positive backwards)."""
    out = [p.copy() for p in COILED]
    first = BONES - round(0.36 / SEGMENT)
    for i in range(first + 1, BONES + 1):
        k = base.keys((i - first) / (BONES - first), (0, 0), (1, 1))
        turn = Matrix.Rotation(radians(sway * k), 3, "Z") @ Matrix.Rotation(radians(lean * k), 3, "X")
        out[i] = COILED[first] + turn @ (COILED[i] - COILED[first])
    return spaced(out)


def frame(points: Points, head: tuple[float, float, float] = (0, 0, 0), tongue: float = 0.0, lid: float = 0.0) -> dict:
    """One instant: joints, head (pitch, yaw, roll degrees), tongue out 0..1 and lids (1 shut)."""
    return {"points": points, "head": head, "tongue": tongue, "lid": lid}


def flick(p: float, *at: float) -> float:
    """Tongue out around each moment in ``at``."""
    return max(base.hold(p, t, t + 0.06, 0.03) for t in at)


def idle(p: float) -> dict:
    """Coiled, looking about, tasting the air."""
    return frame(raised(14 * base.wave(p), 4 * base.wave(p, 2)), (0, -9 * base.wave(p), 7 * base.wave(p, 1, 0.25)),
                 flick(p, 0.18, 0.27, 0.68), base.blink(p, 0.5))


def move(p: float) -> dict:
    """Stretched out, slithering."""
    return frame(stretched(p), (0, 9 * base.wave(p, 1, 0.3), 0), flick(p, 0.45), base.blink(p, 0.8))


def startle(p: float) -> dict:
    """Jerks back, trembling, tongue out."""
    scare = base.keys(p, (0.02, 0), (0.12, 1), (0.55, 1), (0.85, 0))
    shake = base.wave(p, 12) * base.hold(p, 0.14, 0.44)
    return frame(raised(7 * shake, 30 * scare), (4 * scare, 0, 8 * shake), scare,
                 base.keys(p, (0, 0), (0.08, -0.6), (0.6, -0.6), (0.85, 0.3), (1, 0)))


def curious(p: float) -> dict:
    """Leans in and tilts its head one way, then the other."""
    nose = base.hold(p, 0.06, 0.86, 0.12)
    tilt = base.keys(p, (0.08, 0), (0.22, 1), (0.42, 1), (0.56, -1), (0.76, -1), (0.92, 0))
    return frame(raised(10 * tilt, -22 * nose), (-8 * nose, 0, 32 * tilt), flick(p, 0.34, 0.66),
                 base.blink(p, 0.49, 0.1))


def uncoil(p: float) -> dict:
    """From coiled to stretched out; the head picks up the sway of "move" as it arrives."""
    points, phase = uncoiling(p)
    return frame(points, (0, 9 * base.wave(phase, 1, 0.3) * base.keys(p, (0.7, 0), (1, 1)), 0),
                 flick(p, 0.3), base.blink(p, 0.6))


def coil(p: float) -> dict:
    """From stretched out to coiled."""
    points, phase = coiling(p)
    return frame(points, (0, 9 * base.wave(phase, 1, 0.3) * base.keys(p, (0, 1), (0.3, 0)), 0),
                 flick(p, 0.85), base.blink(p, 0.9))


# name -> (seconds, loops, sound cue in seconds, pose function). "idle" comes last: its first frame is the rest pose.
CLIPS: dict[str, tuple] = {
    "move": (1.6, True, 0.0, move), "uncoil": (2.6, False, 0.25, uncoil), "coil": (3.2, False, 0.3, coil),
    "startle": (2.5, False, 0.08, startle), "curious": (3.0, False, 0.45, curious), "idle": (4.0, True, 0.7, idle)}


def build() -> tuple[bpy.types.Object, dict[str, Matrix], dict]:
    """Armature and skinned mesh in the bind pose; returns the armature, bind matrices and lid hinges."""
    parts = {n.name: n for n in c.snake()}
    rng = Random("snake-body")
    mesh, weights = c.a.land.Mesh(), []

    def place(y_index: float) -> Vector:
        """Bind position of a (fractional) joint: a straight line along +Y."""
        return Vector((0, y_index * SEGMENT - LENGTH / 2, BIND_Z))

    # Rings: two per segment, plus a point at each end; every third pair of rings is a yellow band.
    rings = [(k / 2, radius(round(k / 2)) if k % 2 == 0 else (radius(k // 2) + radius(k // 2 + 1)) / 2)
             for k in range(2 * BONES + 1)]
    for at, r in rings:
        mesh.v += [place(at) + Vector((sin(2 * pi * s / SIDES), 0, cos(2 * pi * s / SIDES))) * r *
                   rng.uniform(0.97, 1.03) for s in range(SIDES)]
        low = min(max(int(at - 0.5), 0), BONES - 1)
        share = min(max(at - 0.5 - low, 0.0), 1.0)
        high = min(low + 1, BONES - 1)
        weights += [{f"body_{low:02d}": 1 - share, f"body_{high:02d}": share} if high != low else
                    {f"body_{low:02d}": 1.0}] * SIDES
    for k in range(len(rings) - 1):
        colour = "mat_snake_band" if k % 8 == 4 and k > 4 else "mat_snake"
        for s in range(SIDES):
            a0, a1 = k * SIDES + s, k * SIDES + (s + 1) % SIDES
            mesh.t += [[a0, a0 + SIDES, a1 + SIDES], [a0, a1 + SIDES, a1]]
            mesh.m += [colour, colour]
    for ring, end, flip_ in ((0, -0.15, False), (len(rings) - 1, BONES + 0.15, True)):
        tip = len(mesh.v)
        mesh.v.append(place(end))
        weights.append({f"body_{0 if ring == 0 else BONES - 1:02d}": 1.0})
        for s in range(SIDES):
            tri = [tip, ring * SIDES + s, ring * SIDES + (s + 1) % SIDES]
            mesh.t.append(tri[::-1] if flip_ else tri)
            mesh.m.append("mat_snake")
    # The model's own head, eyes, lids and tongue, moved to the head end of the bind pose.
    head_at = place(BONES)
    binds = {f"body_{i:02d}": Matrix.Translation(place(i)) for i in range(BONES)}
    binds["head"] = Matrix.Translation(head_at)
    hinges: dict[str, tuple[Vector, Vector]] = {}
    for name, part in parts.items():
        if name in ("body", "PART_NECK"):
            continue
        bone = {"PART_LID_R": "lid_R", "PART_LID_L": "lid_L", "PART_TONGUE": "tongue"}.get(name, "head")
        offset = head_at - SKULL
        if bone.startswith("lid"):
            binds[bone] = Matrix.Translation(part.pivot + offset)
            hinges[bone] = (part.pivot - SKULL, part.basis.col[0].copy())
        if bone == "tongue":
            binds[bone] = Matrix.Translation(part.pivot + offset)
            hinges[bone] = (part.pivot - SKULL, Vector((0, 1, 0)))
        start = len(mesh.v)
        mesh.add(part.mesh.moved(lambda q: q + offset))
        weights += [{bone: 1.0}] * (len(mesh.v) - start)
    hinges["closed"] = {s: parts[f"PART_LID_{s}"].extras["closed_deg"] for s in "RL"}
    armature = c.a.land.new_object("snake", bpy.data.armatures.new("snake"))
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for name, bind in binds.items():
        bone = armature.data.edit_bones.new(name)
        bone.head = bind.translation
        bone.tail = bind.translation + Vector((0, SEGMENT, 0))
        bone.roll = 0.0
    bpy.ops.object.mode_set(mode="OBJECT")
    skin = c.a.land.new_object("body", c.a.land.mesh_data("snake_body", mesh), armature)
    groups = {name: skin.vertex_groups.new(name=name) for name in binds}
    for index, share in enumerate(weights):
        for name, weight in share.items():
            if weight > 0:
                groups[name].add([index], weight, "REPLACE")
    skin.modifiers.new("armature", "ARMATURE").object = armature
    return armature, binds, hinges


def targets(pose: dict, hinges: dict) -> dict[str, Matrix]:
    """Where every bone is for one instant (armature space)."""
    points = pose["points"]
    way = points[BONES] - points[BONES - 2]
    heading = Matrix.Rotation(atan2(-way.x, way.y), 3, "Z")
    out: dict[str, Matrix] = {}
    # Carry the head's frame down the body, turning only as much as the body bends, so the skin never twists.
    turn: Quaternion = heading.to_quaternion()
    for i in range(BONES - 1, -1, -1):
        step = points[i + 1] - points[i]
        turn = (turn @ Vector((0, 1, 0))).rotation_difference(step.normalized()) @ turn
        out[f"body_{i:02d}"] = Matrix.Translation(points[i]) @ turn.to_matrix().to_4x4()
    pitch, yaw, roll = pose["head"]
    head = Matrix.Translation(points[BONES]) @ (heading @ Matrix.Rotation(radians(yaw), 3, "Z")
                                               @ Matrix.Rotation(radians(pitch), 3, "X")
                                               @ Matrix.Rotation(radians(roll), 3, "Y")).to_4x4()
    out["head"] = head
    for side in "RL":
        at, axis = hinges[f"lid_{side}"]
        out[f"lid_{side}"] = head @ Matrix.Translation(at) @ Matrix.Rotation(
            radians(pose["lid"] * hinges["closed"][side]), 4, axis)
    out["tongue"] = head @ Matrix.Translation(hinges["tongue"][0] + Vector((0, -0.092 * (1 - pose["tongue"]), 0)))
    return out


def animate(out: Path) -> tuple[list[str], float]:
    """Write ``snake.glb``; returns the clip names and the ground lift (none: the belly is held on the sand)."""
    c.a.land.empty_scene()
    armature, binds, hinges = build()
    bpy.context.scene.render.fps = base.FPS
    armature.animation_data_create()
    for clip, (seconds, _, _, pose_at) in CLIPS.items():
        frames = round(seconds * base.FPS)
        armature.animation_data.action = bpy.data.actions.new(f"snake_{clip}")
        last: dict[str, Quaternion] = {}
        for index in range(frames + 1):
            for name, target in targets(pose_at(index / frames), hinges).items():
                bone = armature.pose.bones[name]
                bone.rotation_mode = "QUATERNION"
                local = binds[name].inverted() @ target
                quat = local.to_quaternion()
                if name in last:
                    quat.make_compatible(last[name])
                bone.rotation_quaternion = last[name] = quat
                bone.location = local.translation
                for path in ("location", "rotation_quaternion"):
                    bone.keyframe_insert(path, frame=index)
        track = armature.animation_data.nla_tracks.new()
        track.name = clip
        track.strips.new(clip, 0, armature.animation_data.action)
        armature.animation_data.action = None
    bpy.context.scene.frame_set(0)
    for obj in bpy.context.scene.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out / "snake.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_extras=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                              export_optimize_animation_size=False, export_cameras=False, export_lights=False)
    return list(CLIPS), 0.0
