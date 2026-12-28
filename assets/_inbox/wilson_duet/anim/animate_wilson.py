"""Author Wilson's first animation batch on top of the model built by ``generate_wilson.py``.

Brief: docs/art/briefs/BRIEF_WILSON_ANIMACOES.md. Run with the official ``bpy`` module or with Blender 5.2.1:
    python animate_wilson.py              (model, clips, .blend, .glb and keyframe checks)
    blender --background --python animate_wilson.py

How it works and how it was kept compact (step by step):
1. a pose is a small dict of numbers (hips, spine, head, wrist targets, ankle targets), never bone rotations;
2. ``solve`` turns a pose into world rotations: forward kinematics for the trunk, two bone IK for arms and legs;
3. gaits are ONE function of time shared by every walk and run, so the footfall instants are identical by design;
4. the planted foot is defined first (it moves back at exactly the clip speed, rolling over heel and toe joint)
   and the leg is solved to reach it, which is what keeps it from sliding;
5. one shot clips are a short list of key poses, interpolated with easing and overshoot;
6. every frame is baked at 30 fps; only body bones get keys, never face bones or shape keys, never root motion;
7. a ground guard lifts resting poses that would sink into the sand, and the GLB is stripped of extra channels.
"""
from __future__ import annotations

import json
import struct
import sys
from math import cos, degrees, pi, radians, sin
from pathlib import Path
from typing import Callable, Union

HERE: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

# generate_wilson imports bpy first, which the pip module needs before mathutils exists.
import generate_wilson as model  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Quaternion, Vector as V  # noqa: E402

FPS = 30
WALK_SPEED, RUN_SPEED = 1.5, 3.0
FACE = ("Jaw", "LeftEye", "RightEye", "LeftLidUpper", "RightLidUpper", "LeftLidLower", "RightLidLower",
        "LeftBrow", "RightBrow")
SIDES = (("L", "Left", 1.0), ("R", "Right", -1.0))
Value = Union[float, V]
Pose = dict[str, Value]
Clip = Callable[[float], Pose]


def rot(pitch: float = 0.0, yaw: float = 0.0, roll: float = 0.0) -> Matrix:
    """World rotation from degrees. Positive: pitch leans forward, yaw turns left, roll leans left."""
    return Matrix.Rotation(radians(yaw), 3, "Z") @ Matrix.Rotation(radians(roll), 3, "Y") @ Matrix.Rotation(radians(pitch), 3, "X")


def frame(direction: V, pole: V) -> Matrix:
    """Orthonormal basis whose X follows ``direction`` and whose Y leans towards ``pole``."""
    x = direction.normalized()
    y = pole - x * pole.dot(x)
    if y.length < 1e-4:
        y = x.orthogonal()
    y.normalize()
    return Matrix((x, y, x.cross(y))).transposed()


class Rig:
    """Rest data of the armature plus the pose solver and a numpy skinning used for checks."""

    def __init__(self, rig: bpy.types.Object, parts: dict[str, bpy.types.Object]) -> None:
        """Read rest heads, rest axes, parents and the skin weights."""
        self.obj = rig
        bones = rig.data.bones
        self.head = {b.name: b.head_local.copy() for b in bones}
        self.rest = {b.name: b.matrix_local.to_3x3() for b in bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in bones}
        self.order = [b.name for b in bones]
        self.order.sort(key=lambda n: len(bones[n].parent_recursive))
        verts, weights = [], []
        for obj in parts.values():
            names = [g.name for g in obj.vertex_groups]
            for v in obj.data.vertices:
                verts.append(tuple(v.co))
                weights.append({names[g.group]: g.weight for g in v.groups})
        self.verts = np.array(verts)
        self.weights = {n: np.array([w.get(n, 0.0) for w in weights]) for n in self.order}
        self.weights = {n: w for n, w in self.weights.items() if w.any()}

    def limb(self, q: dict[str, Matrix], p: dict[str, V], upper: str, lower: str, end: str, target: V, pole: V,
             rest_pole: V) -> None:
        """Two bone IK: aim ``upper`` and ``lower`` so that ``end`` reaches ``target``, bending towards ``pole``."""
        h = self.head
        a, b = (h[lower] - h[upper]).length, (h[end] - h[lower]).length
        start = p[upper]
        line = target - start
        length = max(abs(a - b) + 0.02, min(line.length, a + b - 0.0008))
        u = line.normalized()
        bend = pole - u * pole.dot(u)
        bend = bend.normalized() if bend.length > 1e-4 else u.orthogonal().normalized()
        along = (a * a - b * b + length * length) / (2 * length)
        knee = start + u * along + bend * max(0.0, a * a - along * along) ** 0.5
        tip = start + u * length
        # The upper bone takes its twist from the bend side (never parallel to it); the lower bone is a hinge that
        # swings from the upper one. Framing each bone on the raw pole would flip 180 degrees when they line up.
        q[upper] = frame(knee - start, bend) @ frame(h[lower] - h[upper], rest_pole).transposed()
        p[lower] = knee
        now = q[upper] @ (h[end] - h[lower])
        q[lower] = now.rotation_difference(tip - knee).to_matrix() @ q[upper]
        p[end] = tip

    @staticmethod
    def blended(a: Matrix, b: Matrix, weight: float) -> Matrix:
        """Rotation between ``a`` and ``b``."""
        return a.to_quaternion().slerp(b.to_quaternion(), min(1.0, weight)).to_matrix()

    def trunk(self, s: Pose) -> tuple[dict[str, Matrix], dict[str, V]]:
        """Forward kinematics of hips, spine, neck, head and shoulders."""
        h = self.head
        q: dict[str, Matrix] = {"Hips": rot(*s["hrot"])}
        p: dict[str, V] = {"Hips": h["Hips"] + s["hips"]}
        third = s["spine"] / 3
        chain = [("Spine", "Hips", rot(*third)), ("Spine1", "Spine", rot(*third)), ("Spine2", "Spine1", rot(*third)),
                 ("Neck", "Spine2", rot(*(s["head"] * 0.4))), ("Head", "Neck", rot(*(s["head"] * 0.6))),
                 ("LeftShoulder", "Spine2", rot(roll=0) @ Matrix.Rotation(radians(-s["shL"]), 3, "Y")),
                 ("RightShoulder", "Spine2", Matrix.Rotation(radians(s["shR"]), 3, "Y"))]
        for name, parent, delta in chain:
            q[name] = q[parent] @ delta
            p[name] = p[parent] + q[parent] @ (h[name] - h[parent])
        for side in ("Left", "Right"):
            for name, parent in ((side + "Arm", side + "Shoulder"), (side + "UpLeg", "Hips")):
                p[name] = p[parent] + q[parent] @ (h[name] - h[parent])
        return q, p

    def solve(self, s: Pose) -> tuple[dict[str, Matrix], dict[str, V]]:
        """Pose dict -> world rotation delta and head position of every bone."""
        h = self.head
        q, p = self.trunk(s)
        for k, side, sx in SIDES:
            arm, fore, hand = side + "Arm", side + "ForeArm", side + "Hand"
            self.limb(q, p, arm, fore, hand, s["hand" + k], s["elb" + k], V((0, 1, 0)))
            q[hand] = q[fore]
            # hdir aims the fingers, palm (optional) also turns the wrist. The vector LENGTH is the blend weight, so
            # key poses with and without an explicit hand orientation interpolate without a pop.
            aim, palm = s["hdir" + k], s["palm" + k]
            if aim.length > 1e-3:
                now = q[fore] @ V((sx, 0, 0))
                q[hand] = self.blended(q[fore], now.rotation_difference(aim.normalized()).to_matrix() @ q[fore], aim.length)
                if palm.length > 1e-3:
                    full = frame(aim, palm) @ frame(V((sx, 0, 0)), V((0, 0, -1))).transposed()
                    q[hand] = self.blended(q[hand], full, palm.length)
            self.limb(q, p, side + "UpLeg", side + "Leg", side + "Foot", s["foot" + k], s["knee" + k], V((0, -1, 0)))
            q[side + "Foot"] = rot(yaw=s["fyaw" + k]) @ rot(pitch=-s["pitch" + k])
            q[side + "ToeBase"] = rot(yaw=s["fyaw" + k]) @ rot(pitch=-s["toe" + k])
            p[side + "ToeBase"] = p[side + "Foot"] + q[side + "Foot"] @ (h[side + "ToeBase"] - h[side + "Foot"])
        # Remaining bones (fingers and face) follow their parent; fingers add a curl about their own joint.
        for name in self.order:
            if name in q:
                continue
            parent = self.parent[name]
            p[name] = p[parent] + q[parent] @ (h[name] - h[parent])
            q[name] = q[parent]
            if "Hand" in name:
                k = "L" if name.startswith("Left") else "R"
                along = self.rest[name] @ V((0, 1, 0))
                axis = along.cross(V((0, 0, -1)))
                amount = s["curl" + k] * (0.5 if "Thumb" in name else 0.85 if "Index" in name else 1.0)
                if axis.length > 1e-4:
                    q[name] = q[parent] @ Matrix.Rotation(radians(amount), 3, axis.normalized())
        return q, p

    def skin(self, q: dict[str, Matrix], p: dict[str, V]) -> np.ndarray:
        """Linear blend skinning of every vertex, used to measure ground contact."""
        out = np.zeros_like(self.verts)
        for name, w in self.weights.items():
            m = np.array(q[name])
            out += w[:, None] * ((self.verts - np.array(self.head[name])) @ m.T + np.array(p[name]))
        return out

    def on_head(self, s: Pose, point: V) -> V:
        """A point given in rest coordinates, carried along by the posed head."""
        q, p = self.trunk(s)
        return p["Head"] + q["Head"] @ (point - self.head["Head"])

    def chest(self, s: Pose, point: V) -> V:
        """A point given in rest (T pose) coordinates, carried along by the posed chest."""
        q, p = self.trunk(s)
        return p["Spine2"] + q["Spine2"] @ (point - self.head["Spine2"])

    def key(self, q: dict[str, Matrix], p: dict[str, V], at: int, last: dict[str, Quaternion]) -> None:
        """Keyframe the solved pose on every body bone of the active action."""
        for name in self.order:
            if name in FACE:
                continue
            parent, bone = self.parent[name], self.obj.pose.bones[name]
            local = q[parent].transposed() @ q[name] if parent else q[name]
            quat = (self.rest[name].transposed() @ local @ self.rest[name]).to_quaternion()
            if name in last:
                quat.make_compatible(last[name])
            last[name] = quat
            bone.rotation_quaternion = quat
            bone.keyframe_insert("rotation_quaternion", frame=at, group=name)
            if not parent:
                bone.location = self.rest[name].transposed() @ (p[name] - self.head[name])
                bone.keyframe_insert("location", frame=at, group=name)


# ---------------------------------------------------------------- base pose and helpers

# Ankle rest position, heel sole point and toe joint (the two pivots the foot rolls about).
ANKLE, HEEL, BALL = V((0.081, 0.004, 0.081)), V((0.081, 0.052, 0.0)), V((0.092, -0.138, 0.029))
ZERO = V((0, 0, 0))


def stand(**over: Value) -> Pose:
    """Relaxed standing pose; keyword arguments replace single entries."""
    pose: Pose = {"hips": V((0, 0, -0.012)), "hrot": V((0, 0, 0)), "spine": V((3, 0, 0)), "head": V((0, 0, 0)),
                  "shL": 0.0, "shR": 0.0}
    for k, _, s in SIDES:
        pose.update({"hand" + k: V((s * 0.245, -0.015, 0.605)), "elb" + k: V((s * 0.5, 1, 0)), "hdir" + k: ZERO.copy(),
                     "palm" + k: ZERO.copy(), "curl" + k: 14.0, "foot" + k: V((s * ANKLE.x, ANKLE.y, ANKLE.z)), "pitch" + k: 0.0,
                     "toe" + k: 0.0, "fyaw" + k: s * 6.0, "knee" + k: V((s * 0.12, -1, 0))})
    pose.update(over)
    return pose


def vec(x: float, y: float, z: float) -> V:
    """Short vector constructor."""
    return V((x, y, z))


def wave(t: float, cycles: float = 1.0, phase: float = 0.0) -> float:
    """Sine over the normalised clip time, so loops close exactly."""
    return sin(2 * pi * (t * cycles + phase))


EASE: dict[str, Callable[[float], float]] = {
    "smooth": lambda x: x * x * (3 - 2 * x),
    "in": lambda x: x ** 2.4,
    "out": lambda x: 1 - (1 - x) ** 2.4,
    "over": lambda x: 1 + 2.7 * (x - 1) ** 3 + 1.7 * (x - 1) ** 2,
    "linear": lambda x: x,
}


def keyed(rig: Rig, keys: list[tuple[float, str, Pose]]) -> Clip:
    """Interpolate key poses given as (normalised time, easing of the segment that ARRIVES there, pose)."""
    # Entries starting with "c" (cL, cR) are wrist points carried by the chest of that key pose.
    for _, _, pose in keys:
        for k, _, _ in SIDES:
            if "c" + k in pose:
                pose["hand" + k] = rig.chest(pose, pose.pop("c" + k))

    # Wrists travel on an ARC around the shoulder, not on a straight chord: a chord from the hip to the head passes
    # next to the shoulder, which folds the arm and spins it by 150 degrees in a single frame.
    shoulders = [{k: rig.trunk(pose)[1][side + "Arm"] for k, side, _ in SIDES} for _, _, pose in keys]

    def arc(a: V, b: V, x: float, least: float = 0.0) -> V:
        """``a`` turned and stretched into ``b`` by ``x`` (may overshoot 1). Finger and palm directions use it too:
        two opposite ones blended on a straight line would cross zero and flip the wrist."""
        if a.length < 1e-4 or b.length < 1e-4:
            return a.lerp(b, x)
        axis = a.cross(b)
        axis = axis if axis.length > 1e-6 else a.orthogonal()
        return (Matrix.Rotation(a.angle(b) * x, 3, axis.normalized()) @ a).normalized() * max(least, a.length + (b.length - a.length) * x)

    def support(pose: Pose, k: str) -> tuple[V, V]:
        """Heel and toe joint of foot ``k``: the two points that may stay planted."""
        turn = rot(yaw=pose["fyaw" + k]) @ rot(pitch=-pose["pitch" + k])
        return tuple(pose["foot" + k] + turn @ (pt * V((1 if k == "L" else -1, 1, 1)) - ANKLE * V((1 if k == "L" else -1, 1, 1)))
                     for pt in (HEEL, BALL))

    # A foot that changes place (neither heel nor toe joint stays) is LIFTED over the way, so no step drags along the
    # sand; when both feet step on the ground they take turns instead of hopping.
    steps: list[dict[str, float]] = []
    for (_, _, a), (_, _, b) in zip(keys, keys[1:]):
        moved = {k: min(((u - v).xy).length for u, v in zip(support(a, k), support(b, k))) for k, _, _ in SIDES}
        steps.append({k: d for k, d in moved.items() if d > 0.015 and min(a["foot" + k].z, b["foot" + k].z) < 0.12})

    def at(t: float) -> Pose:
        """Pose at normalised time ``t``."""
        for i, ((t0, _, a), (t1, ease, b)) in enumerate(zip(keys, keys[1:])):
            if t <= t1 + 1e-9:
                linear = max(0.0, min(1.0, (t - t0) / (t1 - t0)))
                x = EASE[ease](linear)
                pose = {n: a[n] + (b[n] - a[n]) * x for n in a}
                turns = len(steps[i]) == 2 and max(a["footL"].z, a["footR"].z, b["footL"].z, b["footR"].z) < 0.12
                for k, moved in steps[i].items():
                    u = max(0.0, min(1.0, (linear - (0.4 if turns and k == "R" else 0.0)) / (0.6 if turns else 1.0)))
                    for n in ("foot", "pitch", "toe", "fyaw"):
                        pose[n + k] = a[n + k] + (b[n + k] - a[n + k]) * EASE[ease](u)
                    pose["foot" + k] = pose["foot" + k] + V((0, 0, min(0.07, 0.03 + 0.2 * moved) * sin(pi * u) ** 0.6))
                now = rig.trunk(pose)[1]
                for k, side, _ in SIDES:
                    pose["hand" + k] = now[side + "Arm"] + arc(a["hand" + k] - shoulders[i][k], b["hand" + k] - shoulders[i + 1][k], x, 0.1)
                    pose["hdir" + k], pose["palm" + k] = arc(a["hdir" + k], b["hdir" + k], x), arc(a["palm" + k], b["palm" + k], x)
                return pose
        return dict(keys[-1][2])

    return at


# ---------------------------------------------------------------- shared poses

def sitting(lean: float, nod: float, turn_head: float = 0.0, breathe: float = 0.0, drop: float = 0.0) -> Pose:
    """Sitting on the sand, legs forward, hands planted behind."""
    return stand(hips=vec(0, 0.10, -0.604 + drop), hrot=vec(-10, 0, 0), spine=vec(lean + breathe, 0, 0), head=vec(nod, turn_head, 0),
                 footL=vec(0.19, -0.43, 0.085), footR=vec(-0.14, -0.47, 0.085), kneeL=vec(0.35, -0.2, 1), kneeR=vec(-0.1, 0, 1),
                 pitchL=42.0, pitchR=62.0, toeL=42.0, toeR=62.0, fyawL=18.0, fyawR=-12.0,
                 handL=vec(0.25, 0.37, 0.055), handR=vec(-0.25, 0.37, 0.055), elbL=vec(0.3, 1, 0.2), elbR=vec(-0.3, 1, 0.2),
                 hdirL=vec(0.8, 0.5, 0), hdirR=vec(-0.8, 0.5, 0), palmL=vec(0, 0, -1), palmR=vec(0, 0, -1), curlL=0.0, curlR=0.0)


def lying(rig: Rig, breathe: float = 0.0, nod: float = 0.0) -> Pose:
    """On the back, one hand on the belly, one knee up."""
    pose = stand(hips=vec(0, 0.10, -0.587), hrot=vec(-90, 0, 0), spine=vec(3 - breathe, 0, 0), head=vec(16 + nod, 12, 0),
                 footL=vec(0.15, -0.46, 0.085), footR=vec(-0.11, -0.27, 0.10), kneeL=vec(0.3, 0, 1), kneeR=vec(-0.15, 0, 1),
                 pitchL=72.0, pitchR=12.0, toeL=72.0, toeR=12.0, fyawL=24.0, fyawR=-6.0,
                 handL=vec(0.36, 0.22, 0.05), elbL=vec(1, 0, 0.3), elbR=vec(-1, 0, 0.6), hdirL=vec(0.6, -0.8, -0.1),
                 hdirR=vec(0.95, -0.2, -0.1), palmL=vec(0, 0, -1), palmR=vec(0, 0, -1), curlL=0.0, curlR=10.0)
    pose["handR"] = rig.chest(pose, vec(-0.09, -0.16 - breathe * 0.004, 0.90))
    return pose


def arms(x: float, y: float, z: float, curl: float = 40.0, elbow: tuple[float, float, float] = (1, 0.2, -0.4),
         **over: Value) -> Pose:
    """Standing pose with both wrists mirrored at a chest relative point."""
    return stand(cL=vec(x, y, z), cR=vec(-x, y, z), elbL=vec(elbow[0], elbow[1], elbow[2]),
                 elbR=vec(-elbow[0], elbow[1], elbow[2]), curlL=curl, curlR=curl, **over)


# ---------------------------------------------------------------- gaits

class Gait:
    """Timing and leg style of one locomotion clip. Left heel lands at 0, right heel at half the cycle."""

    def __init__(self, speed: float, frames: int, duty: float, lift: float, heel: float, push: float, width: float,
                 toe_out: float = 6.0, ahead: float = 0.0) -> None:
        """Store speed (m/s), cycle length (frames), stance fraction, foot lift (m) and roll angles (degrees)."""
        self.speed, self.frames, self.duty, self.lift = speed, frames, duty, lift
        self.heel, self.push, self.width, self.toe_out, self.ahead = heel, push, width, toe_out, ahead
        self.period = frames / FPS
        self.stance = speed * duty * self.period

    def planted(self, u: float, s: float) -> tuple[V, float, float]:
        """Ankle position, foot pitch and toe pitch at stance fraction ``u`` (0 heel strike, 1 toe off)."""
        base = V((s * self.width, ANKLE.y - self.stance / 2 - self.ahead + self.speed * u * self.duty * self.period, ANKLE.z))
        if u < 0.18:
            pitch = self.heel * (1 - EASE["smooth"](u / 0.18))
            pivot = HEEL - ANKLE
        elif u > 0.60:
            pitch = -self.push * EASE["smooth"]((u - 0.60) / 0.40)
            pivot = BALL - ANKLE
        else:
            return base, 0.0, 0.0
        # Rotate the ankle about the planted pivot; the pivot itself only travels with the ground.
        arm = V((0, -pivot.y, -pivot.z))
        ankle = base + V((0, pivot.y, pivot.z)) + rot(pitch=-pitch) @ arm
        return ankle, pitch, pitch if u < 0.18 else 0.0

    def foot(self, t: float, side: int) -> tuple[V, float, float]:
        """Foot of one side (0 left, 1 right) at normalised cycle time ``t``."""
        s = 1.0 if side == 0 else -1.0
        u = (t - 0.5 * side) % 1.0
        if u <= self.duty:
            return self.planted(u / self.duty, s)
        # Swing: Hermite curve from toe off to the next heel strike, matching the ground speed at both ends.
        x = (u - self.duty) / (1 - self.duty)
        a, pa, _ = self.planted(1.0, s)
        b, pb, _ = self.planted(0.0, s)
        span = self.speed * (1 - self.duty) * self.period
        x2, x3 = x * x, x * x * x
        y = (2 * x3 - 3 * x2 + 1) * a.y + (x3 - 2 * x2 + x) * span + (-2 * x3 + 3 * x2) * b.y + (x3 - x2) * span
        z = a.z + (b.z - a.z) * EASE["smooth"](x) + self.lift * sin(pi * x) ** 1.0
        pitch = pa + (pb - pa) * EASE["smooth"](x)
        ankle = V((a.x, y, z))
        # Never let heel, toe joint or toe tip dip under the ground while swinging.
        turn = rot(pitch=-pitch)
        low = min((ankle + turn @ (pt - ANKLE)).z for pt in (HEEL, BALL - V((0, 0, BALL.z)), V((ANKLE.x, -0.222, 0.0))))
        ankle.z -= min(0.0, low - 0.012 * sin(pi * x))
        return ankle, pitch, pitch * min(1.0, x * 2.5) if pitch < 0 else pitch


def reach_height(rig: Rig, pose: Pose) -> float:
    """How far the hips must come down so that both legs can reach their ankle targets."""
    q, p = rig.trunk(pose)
    h = rig.head
    total = (h["LeftLeg"] - h["LeftUpLeg"]).length + (h["LeftFoot"] - h["LeftLeg"]).length - 0.003
    drop = 0.0
    for k, side, _ in SIDES:
        d = p[side + "UpLeg"] - pose["foot" + k]
        flat = d.x * d.x + d.y * d.y
        drop = max(drop, d.z - max(0.0, total * total - flat) ** 0.5)
    return drop


def locomotion(rig: Rig, gait: Gait, body: Callable[[float], Pose]) -> Clip:
    """Combine a gait (legs) with an upper body style; hands of the style are chest relative (cL, cR)."""
    def legs(t: float) -> Pose:
        """Body style plus feet, without the reach correction."""
        pose = body(t)
        for k, _, s in SIDES:
            ankle, pitch, toe = gait.foot(t, 0 if s > 0 else 1)
            pose.update({"foot" + k: ankle, "pitch" + k: pitch, "toe" + k: toe, "fyaw" + k: 0.0,
                         "knee" + k: V((s * 0.04, -1, 0))})
        return pose

    # The reach limit is smoothed over the cycle so the hips never pop down on a single frame.
    n = gait.frames
    need = [reach_height(rig, legs(i / n)) for i in range(n)]
    wide = [max(need[(i + d) % n] for d in (-1, 0, 1)) for i in range(n)]
    soft = [sum(wide[(i + d) % n] * w for d, w in ((-2, 1), (-1, 2), (0, 3), (1, 2), (2, 1))) / 9 for i in range(n)]
    drops = [max(a, b) for a, b in zip(soft, need)]

    def at(t: float) -> Pose:
        """Full pose at normalised cycle time."""
        pose = legs(t)
        x = (t % 1.0) * n
        i = int(x) % n
        drop = drops[i] + (drops[(i + 1) % n] - drops[i]) * (x - int(x))
        pose["hips"] = pose["hips"] - V((0, 0, drop))
        for k, _, _ in SIDES:
            pose["hand" + k] = rig.chest(pose, pose.pop("c" + k))
        return pose

    return at


def walker(mood: str) -> Callable[[float], Pose]:
    """Upper body of the walks: neutral, happy (bouncy, loose), low (hunched) or carry (hands in front)."""
    bob, sway, lean, yaw, swing, head_p, chest_up = {
        "neutral": (0.030, 0.030, 7, 11, 1.25, 0, 0), "happy": (0.052, 0.040, 1, 15, 1.75, -7, 5),
        "low": (0.016, 0.034, 23, 6, 0.45, 15, -6), "carry": (0.022, 0.028, -3, 6, 0.0, 6, 0)}[mood]

    def body(t: float) -> Pose:
        """Hips, spine, head and arms at cycle time ``t`` (left heel strike at 0)."""
        # "down" sits just after each contact and "up" at the passing pose; the head and chest follow one beat late.
        twice = cos(4 * pi * (t - 0.045))
        lag = cos(4 * pi * (t - 0.14))
        pose = stand(hips=vec(sway * wave(t, 1, 0.02), 0, -0.022 - bob * twice - (0.018 if mood == "low" else 0)),
                     hrot=vec(lean * 0.35, -yaw * cos(2 * pi * t), 5.5 * wave(t)),
                     spine=vec(lean * 0.65 + 3.5 * lag - chest_up, 1.8 * yaw * cos(2 * pi * t), -7 * wave(t)),
                     head=vec(head_p - lean * 0.5 - 5.0 * lag + (0 if mood != "happy" else 3 * wave(t, 2)),
                              -0.7 * yaw * cos(2 * pi * t), (7 if mood == "happy" else 2) * wave(t, 1, 0.08)))
        for k, _, s in SIDES:
            # Arm swing opposes the leg of the same side: the left arm goes back when the left heel lands.
            a = s * cos(2 * pi * (t - 0.04))
            if mood == "carry":
                pose.update({"c" + k: vec(s * 0.19, -0.33 + 0.008 * lag, 0.86 - 0.012 * lag), "elb" + k: vec(s, 0.4, -0.5),
                             "hdir" + k: vec(-s * 0.15, -1, 0.05), "palm" + k: vec(-s, 0, 0.2), "curl" + k: 30.0})
                continue
            out = {"neutral": 0.245, "happy": 0.34, "low": 0.205, "carry": 0.0}[mood]
            front = -0.015 + 0.17 * swing * a - (0.07 if mood == "low" else 0)
            up = 0.615 + 0.045 * swing * abs(a) + 0.085 * swing * max(0.0, -a)
            pose["sh" + k] = 4.0 * swing * a - (5.0 if mood == "low" else 0.0)
            pose.update({"c" + k: vec(s * (out + 0.02 * abs(a) * swing), front, up), "elb" + k: vec(s * 0.6, 1, 0.1),
                         "curl" + k: 30.0 if mood == "low" else 12.0,
                         "hdir" + k: vec(s * (0.35 if mood == "happy" else 0.05), 0.22 * swing * cos(2 * pi * (t - 0.17)) * s, -1)})
        return pose

    return body


def runner(t: float) -> Pose:
    """Upper body of the run: leaning in, elbows bent, arms pumping."""
    lag = cos(4 * pi * (t - 0.1))
    pose = stand(hips=vec(0.012 * wave(t), 0, -0.042 - 0.030 * cos(4 * pi * (t - 0.16))),
                 hrot=vec(7, -10 * cos(2 * pi * t), 3 * wave(t)), spine=vec(13 + 3 * lag, 18 * cos(2 * pi * t), -4 * wave(t)),
                 head=vec(-12 - 3 * lag, -7 * cos(2 * pi * t), 2 * wave(t)))
    for k, _, s in SIDES:
        a = s * cos(2 * pi * (t - 0.03))
        pose.update({"c" + k: vec(s * 0.23, -0.09 + 0.22 * a, 0.83 - 0.09 * a), "elb" + k: vec(s * 0.7, 0.8, -0.2),
                     "curl" + k: 46.0})
    return pose


# ---------------------------------------------------------------- clips

def clips(rig: Rig) -> dict[str, tuple[float, bool, Clip, tuple[float, ...]]]:
    """Name -> (seconds, loops, pose function of normalised time, key times shown on the sheet)."""
    out: dict[str, tuple[float, bool, Clip, tuple[float, ...]]] = {}

    def add(name: str, seconds: float, fn: Clip, loops: bool = False,
            shown: tuple[float, ...] = (0, 0.2, 0.35, 0.5, 0.7, 0.88)) -> None:
        """Register one clip."""
        out[name] = (seconds, loops, fn, shown)

    def idle(mood: str) -> Clip:
        """Breathing, weight shift and a look around; the feet never move."""
        def at(t: float) -> Pose:
            breath, shift = wave(t, 2), wave(t, 1)
            pose = stand(hips=vec(0.022 * shift, 0, -0.016 - 0.006 * breath), hrot=vec(0, 0, -2 * shift),
                         spine=vec(3 + 2 * breath, 2 * wave(t, 1, 0.2), 3 * shift),
                         head=vec(2 * wave(t, 2, -0.1), 14 * wave(t, 1, 0.1) ** 3, 2 * shift))
            if mood == "happy":
                pose["hips"] = pose["hips"] + vec(0, 0, -0.018 * abs(wave(t, 4)) + 0.008)
                pose.update(spine=vec(-3 + 2 * breath, 7 * wave(t, 2), 4 * wave(t, 2)),
                            head=vec(-7 + 3 * wave(t, 4), 14 * wave(t, 1), 8 * wave(t, 2, 0.12)), shL=4.0, shR=4.0)
            if mood == "low":
                pose["hips"] = pose["hips"] + vec(0, 0.015, -0.02)
                pose.update(spine=vec(23 + 3 * breath, 2 * wave(t), 3 * shift),
                            head=vec(17 + 3 * wave(t, 1, 0.3), 8 * wave(t, 1), 5 * shift), shL=-5.0, shR=-5.0)
            for k, _, s in SIDES:
                hang = {"neutral": vec(s * (0.245 + 0.008 * breath), -0.015, 0.608 + 0.006 * breath),
                        "happy": vec(s * (0.31 + 0.03 * wave(t, 4)), -0.02 + 0.07 * s * wave(t, 2), 0.64 + 0.025 * wave(t, 4, 0.1)),
                        "low": vec(s * 0.19, -0.09 + 0.012 * wave(t, 1, 0.1 * s), 0.60)}[mood]
                pose["hand" + k] = rig.chest(pose, hang)
            return pose
        return at

    for mood in ("neutral", "happy", "low"):
        add("idle_" + mood, 4.0, idle(mood), True, (0, 0.17, 0.33, 0.5, 0.67, 0.83))
    gait_shown = (0, 0.15, 0.3, 0.5, 0.65, 0.8)
    gaits = {"walk_neutral": (Gait(WALK_SPEED, 24, 0.52, 0.105, 22, 40, 0.078, ahead=0.012), walker("neutral")),
             "walk_happy": (Gait(WALK_SPEED, 24, 0.50, 0.170, 24, 44, 0.085, ahead=0.012), walker("happy")),
             "walk_low": (Gait(WALK_SPEED, 24, 0.55, 0.045, 11, 30, 0.090, ahead=0.012), walker("low")),
             "walk_carry": (Gait(WALK_SPEED, 24, 0.52, 0.085, 17, 36, 0.090, ahead=0.012), walker("carry")),
             "run": (Gait(RUN_SPEED, 16, 0.30, 0.170, 8, 42, 0.066, ahead=0.015), runner)}
    for name, (gait, body) in gaits.items():
        add(name, gait.period, locomotion(rig, gait, body), True, gait_shown)
        GAITS[name] = gait

    def one(name: str, seconds: float, keys: list[tuple[float, str, Pose]], loops: bool = False,
            shown: tuple[float, ...] = (0, 0.2, 0.35, 0.5, 0.7, 0.88)) -> None:
        """Register a key pose clip."""
        add(name, seconds, keyed(rig, keys), loops, shown)

    # take / put_down: the right hand (engine corrects it) meets a point in front, at half the clip.
    low = stand(hips=vec(0, 0.07, -0.19), hrot=vec(18, 6, 0), spine=vec(32, 10, 0), head=vec(-22, -6, 0),
                handR=vec(-0.07, -0.36, 0.37), elbR=vec(-1, 0.6, 0.2), hdirR=vec(0.1, -0.7, -0.7), curlR=6.0,
                cL=vec(0.30, 0.04, 0.66), kneeL=vec(0.35, -1, 0), kneeR=vec(-0.35, -1, 0))
    grab = dict(low, curlR=52.0)
    held = stand(hips=vec(0, 0, -0.03), spine=vec(0, -4, 0), head=vec(6, -6, 0), handR=vec(-0.16, -0.22, 0.83), elbR=vec(-1, 0.7, -0.3),
                 hdirR=vec(0.2, -1, 0.1), curlR=52.0)
    wind = stand(hips=vec(0, -0.01, 0.0), spine=vec(-5, -6, 0), head=vec(4, 5, 0), handR=vec(-0.27, 0.05, 0.70), curlR=4.0)
    one("take", 1.0, [(0, "smooth", stand()), (0.18, "smooth", wind), (0.46, "in", low), (0.54, "linear", grab),
                      (0.84, "over", held), (1.0, "smooth", dict(held))], shown=(0, 0.18, 0.34, 0.5, 0.68, 1.0))
    one("put_down", 0.5, [(0, "smooth", dict(held)), (0.5, "out", dict(grab)), (0.6, "linear", dict(low)),
                          (1.0, "smooth", stand())], shown=(0, 0.25, 0.5, 0.66, 0.83, 1.0))

    grip = {"curlR": 62.0, "curlL": 30.0}
    ready = stand(**grip, handR=vec(-0.22, -0.16, 0.86), elbR=vec(-1, 0.5, -0.4), hdirR=vec(0, -0.6, 0.8))
    up = stand(**grip, hips=vec(-0.02, 0.03, -0.01), hrot=vec(-4, -12, 0), spine=vec(-17, -24, 0), head=vec(4, 22, 0),
               handR=vec(-0.34, 0.14, 1.46), elbR=vec(-1, -0.2, -0.2), hdirR=vec(0.1, 0.5, 1), shR=12.0,
               handL=vec(0.17, -0.36, 1.02), elbL=vec(1, 0.3, -0.6))
    hit = stand(**grip, hips=vec(0.0, -0.05, -0.12), hrot=vec(12, 12, 0), spine=vec(30, 18, 0), head=vec(-18, -18, 0),
                handR=vec(-0.05, -0.43, 0.66), elbR=vec(-1, 0.3, 0.4), hdirR=vec(0.15, -1, -0.45),
                handL=vec(0.34, 0.10, 0.74), kneeL=vec(0.3, -1, 0), kneeR=vec(-0.3, -1, 0))
    bounce = dict(hit, handR=vec(-0.08, -0.40, 0.80), spine=vec(22, 14, 0), hips=vec(0, -0.04, -0.09))
    one("strike", 2.0, [(0, "smooth", stand(**grip)), (0.14, "smooth", ready), (0.34, "out", up), (0.41, "smooth",
        dict(up, handR=vec(-0.33, 0.19, 1.49), spine=vec(-20, -26, 0))), (0.50, "in", hit), (0.57, "out", bounce),
        (0.68, "smooth", dict(hit, handR=vec(-0.06, -0.41, 0.68))), (1.0, "smooth", stand(**grip))],
        shown=(0, 0.14, 0.4, 0.5, 0.57, 0.85))

    load = stand(hips=vec(0.065, 0.01, -0.035), hrot=vec(4, -10, -5), spine=vec(10, -6, -4), head=vec(6, 8, 0),
                 footR=vec(-0.10, 0.20, 0.215), pitchR=-45.0, toeR=-30.0, kneeR=vec(-0.1, -1, 0),
                 handL=vec(0.29, -0.24, 0.78), handR=vec(-0.34, 0.12, 0.74))
    kick = stand(hips=vec(0.06, 0.0, -0.02), hrot=vec(-10, 14, -4), spine=vec(-9, 10, -5), head=vec(16, -12, 0),
                 footR=vec(-0.07, -0.44, 0.27), pitchR=18.0, toeR=28.0, kneeR=vec(-0.1, -0.6, 1),
                 handL=vec(0.34, 0.16, 0.80), handR=vec(-0.33, -0.25, 0.90))
    follow = dict(kick, footR=vec(-0.05, -0.43, 0.38), pitchR=30.0, toeR=40.0, spine=vec(-13, 12, -5))
    land = stand(hips=vec(0.02, -0.01, -0.06), spine=vec(9, 0, 0), head=vec(2, 0, 0))
    one("kick", 1.5, [(0, "smooth", stand()), (0.30, "smooth", load), (0.50, "in", kick), (0.58, "out", follow),
                      (0.82, "smooth", land), (1.0, "over", stand())], shown=(0, 0.3, 0.42, 0.5, 0.6, 0.85))

    def trunk_grip(dx: float, dy: float, lean: float) -> Pose:
        """Both hands on a trunk in front, shaken by an offset."""
        return stand(hips=vec(dx * 0.5, -0.02 + dy * 0.7, -0.07), spine=vec(lean, dx * 120, 0), head=vec(-lean * 0.5, -dx * 90, dx * 130),
                     handL=vec(0.17 + dx, -0.40 + dy, 0.93), handR=vec(-0.17 + dx, -0.40 + dy, 0.93),
                     elbL=vec(1, 0.3, -0.7), elbR=vec(-1, 0.3, -0.7), hdirL=vec(-0.25, -1, 0.1), hdirR=vec(0.25, -1, 0.1),
                     palmL=vec(-1, 0, 0), palmR=vec(1, 0, 0),
                     curlL=55.0, curlR=55.0, footL=vec(0.12, -0.07, 0.081), footR=vec(-0.12, 0.09, 0.081))

    open_hands = dict(trunk_grip(0, -0.01, 6), curlL=0.0, curlR=0.0)
    shakes = [(0.34 + 0.08 * i, "smooth", trunk_grip(0.030 * (-1) ** i, 0.055 * (-1) ** i, 8 - 7 * (-1) ** i)) for i in range(6)]
    one("shake", 1.5, [(0, "smooth", stand()), (0.20, "smooth", open_hands), (0.28, "out", trunk_grip(0, 0, 10)), *shakes,
                       (0.83, "smooth", trunk_grip(0, 0, 8)), (1.0, "smooth", stand())], shown=(0, 0.2, 0.34, 0.5, 0.58, 0.9))

    def cup(tilt: float, height: float = 0.0) -> Pose:
        """Both hands holding a cup at the mouth, head tilted back by ``tilt``."""
        pose = stand(spine=vec(-tilt * 0.35, 0, 0), head=vec(-tilt, 0, 0), elbL=vec(0.8, -0.1, -0.7), elbR=vec(-0.8, -0.1, -0.7),
                     hdirL=vec(-0.45, -0.7, 0.55), hdirR=vec(0.45, -0.7, 0.55), palmL=vec(-1, 0.3, 0.35),
                     palmR=vec(1, 0.3, 0.35), curlL=24.0, curlR=24.0)
        q, p = rig.trunk(pose)
        lip = p["Head"] + q["Head"] @ (vec(0, -0.205, 1.285 + height) - rig.head["Head"])
        pose["handL"], pose["handR"] = lip + vec(0.17, 0.05, -0.12), lip + vec(-0.17, 0.05, -0.12)
        return pose

    offer = stand(spine=vec(6, 0, 0), head=vec(14, 0, 0), handL=vec(0.18, -0.36, 0.88), handR=vec(-0.18, -0.36, 0.88),
                  elbL=vec(1, 0.3, -0.5), elbR=vec(-1, 0.3, -0.5), hdirL=vec(-0.35, -0.9, 0.2), hdirR=vec(0.35, -0.9, 0.2),
                  palmL=vec(-1, 0, 0.3), palmR=vec(1, 0, 0.3),
                  curlL=22.0, curlR=22.0)
    one("drink", 2.0, [(0, "smooth", stand()), (0.20, "smooth", offer), (0.38, "smooth", cup(4)), (0.50, "smooth", cup(20)),
                       (0.62, "smooth", cup(27, -0.01)), (0.70, "smooth", cup(21)), (0.77, "smooth", cup(29)),
                       (0.88, "smooth", offer), (1.0, "smooth", stand())])

    def bite(head_p: float, away: float) -> Pose:
        """Right hand with food at the mouth; ``away`` pulls it off along the bite."""
        pose = stand(spine=vec(6, -4, 0), head=vec(head_p, -6, 3), elbR=vec(-1, 0.1, -0.7), hdirR=vec(0.55, -0.35, 0.75),
                     curlR=42.0, handL=vec(0.20, -0.10, 0.70))
        q, p = rig.trunk(pose)
        mouth = p["Head"] + q["Head"] @ (vec(0, -0.19, 1.28) - rig.head["Head"])
        pose["handR"] = mouth + vec(-0.085 - away, 0.005 - away, -0.11 - away * 0.6)
        return pose

    one("eat", 2.0, [(0, "smooth", stand()), (0.25, "smooth", bite(2, 0.09)), (0.44, "smooth", bite(-7, 0.035)),
                     (0.50, "in", bite(10, 0.0)), (0.58, "out", bite(-4, 0.07)), (0.66, "smooth", bite(5, 0.08)),
                     (0.74, "smooth", bite(-3, 0.085)), (0.82, "smooth", bite(5, 0.08)), (1.0, "smooth", stand())],
        shown=(0, 0.25, 0.44, 0.5, 0.58, 0.74))

    def peer(roll: float, deeper: float) -> Pose:
        """Bent over with hands behind the back, studying something."""
        return stand(hips=vec(0, 0.11, -0.085), hrot=vec(19, 0, 0), spine=vec(34 + deeper, 0, 0), head=vec(-33 - deeper * 0.5, 0, roll),
                     cL=vec(0.07, 0.17, 0.76), cR=vec(-0.05, 0.18, 0.74), elbL=vec(1, 0.3, 0.2), elbR=vec(-1, 0.3, 0.2),
                     hdirL=vec(-1, 0.1, -0.2), hdirR=vec(1, 0.1, -0.2), kneeL=vec(0.3, -1, 0), kneeR=vec(-0.3, -1, 0))

    one("look_closer", 2.0, [(0, "smooth", stand()), (0.12, "smooth", stand(spine=vec(-6, 0, 0), head=vec(-6, 0, 0))),
                             (0.34, "over", peer(0, 0)), (0.50, "smooth", peer(13, 5)), (0.68, "smooth", peer(-11, 9)),
                             (0.80, "smooth", peer(-6, 4)), (1.0, "smooth", stand())])

    def balance(t: float) -> Pose:
        """Arms out, wobbling hips, head kept level under the load."""
        a, b = wave(t), wave(t, 2, 0.15)
        pose = stand(hips=vec(0.035 * a, 0.012 * b, -0.04 - 0.008 * abs(b)), hrot=vec(0, 5 * b, -5 * a),
                     spine=vec(1, -5 * b, 8 * a + 3 * b), head=vec(-1 - b, 0, -3 * a - 3 * b), shL=6.0, shR=6.0,
                     footL=vec(0.095, 0.0, 0.081), footR=vec(-0.095, 0.0, 0.081), curlL=2.0, curlR=2.0)
        for k, _, s in SIDES:
            pose["hand" + k] = rig.chest(pose, vec(s * 0.62, -0.03 + 0.05 * s * b, 1.09 + s * (0.11 * a + 0.04 * wave(t, 3))))
            pose["elb" + k] = vec(0, 0.6, -1)
        return pose

    add("balance_on_head", 2.0, balance, True, (0, 0.17, 0.33, 0.5, 0.67, 0.83))

    # ---- sitting and lying on the ground
    # sit_down is also played BACKWARDS by the game to stand up, so every key reads in both directions: weight over
    # the feet with arms forward, hands reach for the sand behind, butt down, legs slide out with the heels lifted.
    squat = stand(hips=vec(0, 0.12, -0.33), hrot=vec(20, 0, 0), spine=vec(34, 0, 0), head=vec(-30, 0, 0),
                  footL=vec(0.13, -0.02, 0.081), footR=vec(-0.13, -0.02, 0.081), kneeL=vec(0.4, -1, 0.2), kneeR=vec(-0.4, -1, 0.2),
                  handL=vec(0.20, -0.40, 0.62), handR=vec(-0.20, -0.40, 0.62), elbL=vec(1, 0.3, -0.4), elbR=vec(-1, 0.3, -0.4),
                  curlL=4.0, curlR=4.0)
    brace = dict(squat, hips=vec(0, 0.15, -0.45), hrot=vec(4, 0, 0), spine=vec(26, 0, 0), head=vec(-22, 0, 0),
                 handL=vec(0.26, 0.36, 0.16), elbL=vec(0.3, 1, 0.2), elbR=vec(-0.3, 1, 0.2), hdirL=vec(0.8, 0.5, 0),
                 handR=vec(-0.26, 0.36, 0.16), hdirR=vec(-0.8, 0.5, 0), palmL=vec(0, 0, -1), palmR=vec(0, 0, -1))
    landed = dict(sitting(20, 6), footL=vec(0.16, -0.22, 0.085), footR=vec(-0.14, -0.20, 0.085), kneeL=vec(0.4, -0.6, 1),
                  kneeR=vec(-0.3, -0.5, 1), pitchL=10.0, pitchR=12.0, toeL=0.0, toeR=0.0)
    slide = dict(sitting(2, -5), footL=vec(0.19, -0.37, 0.15), footR=vec(-0.14, -0.39, 0.16))
    one("sit_down", 1.5, [(0, "smooth", stand()), (0.12, "smooth", stand(hips=vec(0, -0.01, -0.035), spine=vec(-4, 0, 0))),
                          (0.36, "smooth", squat), (0.52, "smooth", brace), (0.66, "in", landed), (0.80, "smooth", slide),
                          (0.90, "smooth", sitting(12, 3)), (1.0, "smooth", sitting(9, 0))],
        shown=(0, 0.36, 0.52, 0.66, 0.8, 1.0))
    add("sit_idle", 4.0, lambda t: sitting(9, 2 * wave(t, 2, -0.1), 26 * wave(t, 1) ** 3, 2.2 * wave(t, 2)), True,
        (0, 0.17, 0.33, 0.5, 0.67, 0.83))

    recline = dict(sitting(-4, 16), hips=vec(0, 0.11, -0.60), hrot=vec(-48, 0, 0), handL=vec(0.28, 0.46, 0.06),
                   handR=vec(-0.28, 0.46, 0.06), hdirR=vec(-0.2, 1, 0))
    one("lie_down", 2.0, [(0, "smooth", sitting(9, 0)), (0.20, "smooth", sitting(19, 6)), (0.48, "smooth", recline),
                          (0.60, "smooth", dict(recline, hips=vec(0, 0.11, -0.595), hrot=vec(-70, 0, 0), handL=vec(0.42, 0.30, 0.10),
                                                handR=vec(-0.46, 0.16, 0.34), elbR=vec(-1, 0, 0.6))),
                          (0.72, "in", lying(rig, 0, 10)), (0.84, "out", lying(rig, 0, -8)), (1.0, "smooth", lying(rig))],
        shown=(0, 0.2, 0.48, 0.72, 0.84, 1.0))
    add("sleep", 4.0, lambda t: lying(rig, 3.0 * wave(t), 1.5 * wave(t, 1, -0.15)), True, (0, 0.17, 0.33, 0.5, 0.67, 0.83))

    # ---- reactions
    legs = {"kneeL": vec(0.35, -1, 0), "kneeR": vec(-0.35, -1, 0)}
    crouch = arms(0.22, -0.20, 0.80, 60, hips=vec(0, 0.03, -0.15), spine=vec(24, 0, 0), head=vec(-4, 0, 0), **legs)
    jump = arms(0.36, -0.05, 1.56, 55, (1, 0.3, 0.2), hips=vec(0, -0.01, 0.17), spine=vec(-12, 0, 0), head=vec(-16, 0, 0),
                shL=14.0, shR=14.0, footL=vec(0.13, 0.05, 0.30), footR=vec(-0.13, 0.11, 0.37), pitchL=-30.0, pitchR=-40.0,
                toeL=-20.0, toeR=-30.0, **legs)
    squash = arms(0.38, -0.08, 1.33, 55, hips=vec(0, 0.02, -0.13), spine=vec(13, 0, 0), head=vec(6, 0, 0), **legs)
    pump_down = arms(0.25, -0.20, 0.98, 70, hips=vec(0, 0, -0.07), spine=vec(8, 0, 0), head=vec(2, 0, 0))
    pump_up = arms(0.37, -0.08, 1.50, 70, hips=vec(0, 0, 0.0), spine=vec(-8, 0, 0), head=vec(-10, 0, 6), shL=10.0, shR=10.0)
    swing_up = arms(0.34, -0.40, 1.12, 55, spine=vec(4, 0, 0), head=vec(-8, 0, 0))
    one("cheer", 2.4, [(0, "smooth", stand()), (0.17, "smooth", crouch), (0.25, "in", swing_up), (0.33, "out", jump), (0.47, "in", squash),
                       (0.57, "over", pump_up), (0.65, "smooth", pump_down), (0.74, "over", pump_up), (0.83, "smooth", pump_up),
                       (1.0, "smooth", stand())], shown=(0, 0.17, 0.33, 0.47, 0.65, 0.74))

    fists = arms(0.19, -0.17, 0.88, 72, hips=vec(0, 0, -0.05), spine=vec(18, 0, 0), head=vec(12, 0, 0), shL=12.0, shR=12.0)
    sky = arms(0.33, -0.10, 1.50, 8, (1, 0.3, 0), spine=vec(-12, 0, 0), head=vec(-24, 0, 0), shL=12.0, shR=12.0)
    slam = arms(0.23, -0.10, 0.60, 70, hips=vec(0, 0, -0.10), spine=vec(30, 0, 0), head=vec(18, 0, 0), **legs)
    reach_out = arms(0.32, -0.44, 1.10, 40, spine=vec(4, 0, 0), head=vec(-6, 0, 0))
    stomp_up = dict(fists, footR=vec(-0.12, -0.05, 0.30), pitchR=-12.0, toeR=-6.0, hips=vec(0.05, 0, -0.03), kneeR=vec(-0.3, -1, 0))
    stomp = dict(fists, hips=vec(-0.01, 0, -0.09), spine=vec(23, 0, 0))
    no_left, no_right = dict(slam, head=vec(14, 24, -5)), dict(slam, head=vec(14, -24, 5))
    one("frustrated", 2.6, [(0, "smooth", stand()), (0.11, "smooth", fists), (0.17, "smooth", reach_out), (0.25, "out", sky),
                            (0.30, "in", reach_out), (0.36, "out", slam),
                            (0.43, "smooth", stomp_up), (0.49, "in", stomp), (0.56, "out", stomp_up), (0.62, "in", stomp),
                            (0.70, "smooth", no_left), (0.78, "smooth", no_right), (0.85, "smooth", no_left),
                            (1.0, "smooth", stand())], shown=(0, 0.24, 0.34, 0.43, 0.62, 0.78))

    jolt = arms(0.40, -0.22, 1.20, -6, (1, 0.4, -0.6), hips=vec(0, 0.07, 0.09), hrot=vec(-9, 0, 0), spine=vec(-18, 0, 0),
                head=vec(-9, 0, 0), shL=20.0, shR=20.0, footL=vec(0.20, -0.02, 0.19), footR=vec(-0.20, 0.06, 0.23),
                pitchL=-14.0, pitchR=-22.0, toeL=0.0, toeR=-8.0, **legs)
    cower = arms(0.22, -0.25, 1.08, 30, hips=vec(0, 0.09, -0.11), spine=vec(2, 0, 0), head=vec(9, 0, 0), shL=18.0, shR=18.0,
                 footL=vec(0.15, 0.0, 0.081), footR=vec(-0.15, 0.09, 0.081), hdirL=vec(-0.15, -0.5, 0.85),
                 hdirR=vec(0.15, -0.5, 0.85), **legs)
    wary = dict(cower, head=vec(3, 22, 8), hips=vec(0, 0.08, -0.09))
    one("startled", 2.0, [(0, "smooth", stand()), (0.07, "smooth", stand(hips=vec(0, 0, -0.07), spine=vec(10, 0, 0))),
                          (0.20, "out", jolt), (0.34, "in", cower), (0.48, "smooth", dict(cower, hips=vec(0.006, 0.09, -0.10))),
                          (0.66, "smooth", wary), (0.76, "smooth", wary), (1.0, "smooth", stand())],
        shown=(0, 0.07, 0.2, 0.34, 0.66, 0.88))

    def dizzy(t: float) -> Pose:
        """Head and hips circling with loose arms; fades in and out from the standing pose."""
        k = min(1.0, t / 0.18, (1 - t) / 0.2)
        k = EASE["smooth"](max(0.0, k))
        a, b = sin(2 * pi * 2.5 * t), cos(2 * pi * 2.5 * t)
        pose = stand(hips=vec(0.050 * a * k, 0.040 * b * k, -0.012 - 0.04 * k), hrot=vec(5 * b * k, 0, -5 * a * k),
                     spine=vec(3 + (4 - 10 * b) * k, 0, 12 * a * k), head=vec(16 * b * k, 10 * a * k, -18 * a * k),
                     curlL=14.0 - 8 * k, curlR=14.0 - 8 * k)
        for side, _, s in SIDES:
            # One foot at a time steps out to widen the stance, and back in at the end.
            late = 0.0 if s > 0 else 0.1
            out = max(0.0, min(1.0, (t - late) / 0.1, (1.0 - late - t) / 0.1))
            pose["foot" + side] = vec(s * (0.081 + 0.06 * EASE["smooth"](out)), 0.004, 0.081 + 0.05 * sin(pi * out) ** 0.6)
            pose["hand" + side] = rig.chest(pose, vec(s * (0.245 + 0.17 * k + 0.05 * k * sin(2 * pi * (2.5 * t - 0.2))),
                                                     -0.015 - 0.10 * k * cos(2 * pi * (2.5 * t - 0.2)), 0.605 + 0.14 * k))
        return pose

    add("dizzy", 3.0, dizzy, False, (0, 0.22, 0.36, 0.5, 0.64, 0.78))

    def sick(bend: float, mouth: bool, nod: float) -> Pose:
        """Hunched with the left hand on the belly and the right one on the belly or at the mouth."""
        pose = stand(hips=vec(0, 0.05, -0.05 - bend * 0.001), spine=vec(bend, 0, 3), head=vec(nod, -5, 8), shL=8.0, shR=8.0,
                     elbL=vec(1, 0.2, -0.3), elbR=vec(-1, 0.1, -0.5), curlL=10.0, curlR=16.0, **legs)
        pose["handL"] = rig.chest(pose, vec(0.14, -0.17, 0.80))
        pose["handR"] = rig.chest(pose, vec(-0.11, -0.18, 0.93))
        pose["hdirL"], pose["hdirR"] = vec(-1, -0.1, -0.1), vec(1, -0.1, 0.1)
        if mouth:
            q, p = rig.trunk(pose)
            pose["handR"] = p["Head"] + q["Head"] @ (vec(-0.10, -0.20, 1.20) - rig.head["Head"])
            pose["hdirR"] = q["Head"] @ vec(0.85, -0.1, 0.5)
        return pose

    one("nauseous", 3.0, [(0, "smooth", stand()), (0.15, "smooth", sick(18, False, 6)), (0.30, "smooth", sick(12, True, -8)),
                          (0.40, "in", sick(38, True, 16)), (0.48, "out", sick(16, True, -6)), (0.58, "in", sick(46, True, 20)),
                          (0.68, "out", sick(22, True, 0)), (0.82, "smooth", sick(20, False, 10)), (1.0, "smooth", stand())],
        shown=(0, 0.15, 0.3, 0.4, 0.58, 0.82))
    moves.add_all(rig, out, add, one)
    moves_extra.add_all(rig, one)
    return out


GAITS: dict[str, Gait] = {}


# ---------------------------------------------------------------- bake and export

def bake(rig: Rig, table: dict[str, tuple[float, bool, Clip, tuple[float, ...]]]) -> dict[str, dict[str, float]]:
    """One action per clip, each on its own muted NLA track; returns ground statistics."""
    obj, stats = rig.obj, {}
    obj.animation_data_create()
    for bone in obj.pose.bones:
        bone.rotation_mode = "QUATERNION"
    for name, (seconds, loops, fn, _) in table.items():
        action = bpy.data.actions.new(name)
        obj.animation_data.action = action
        total = round(seconds * FPS)
        last: dict[str, Quaternion] = {}
        lowest, worst, lifted, jump, before = 1.0, 0.0, 0.0, 0.0, {}
        for i in range(total + 1):
            pose = fn(0.0 if loops and i == total else i / total)
            q, p = rig.solve(pose)
            # Ground guard: a body part resting on the sand must not sink into it, so lift the pose by the overlap.
            under = float(rig.skin(q, p)[:, 2].min())
            if under < -0.006:
                lift = V((0, 0, -under - 0.004))
                pose = dict(pose, hips=pose["hips"] + lift, handL=pose["handL"] + lift, handR=pose["handR"] + lift)
                q, p = rig.solve(pose)
                lifted = max(lifted, lift.z)
            rig.key(q, p, i, last)
            jump = max([jump] + [before[n].rotation_difference(last[n]).angle for n in before])
            before = {n: v.copy() for n, v in last.items()}
            low = float(rig.skin(q, p)[:, 2].min())
            lowest = min(lowest, low)
            # Distance by which an ankle target stayed out of reach.
            worst = max(worst, max((p[side + "Foot"] - pose["foot" + k]).length for k, side, _ in SIDES))
        stats[name] = {"frames": total, "lowest": lowest, "leg_miss": worst, "lifted": lifted, "jump": min(degrees(jump), 360 - degrees(jump))}
        track = obj.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        strip.name = name
        track.mute = True
        obj.animation_data.action = None
    for bone in obj.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    return stats


def export() -> None:
    """Write the .blend and one .glb holding the character and every clip."""
    (HERE / "blend").mkdir(exist_ok=True)
    (HERE / "glb").mkdir(exist_ok=True)
    bpy.context.scene.render.fps = FPS
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "blend" / "wilson_anim.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(HERE / "glb" / "wilson_anim.glb"), export_format="GLB", export_yup=True,
                              export_extras=True, export_skins=True, export_morph=True, export_morph_animation=False,
                              export_apply=False, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=False, export_optimize_animation_size=False)


def strip_channels(path: Path) -> None:
    """Keep only what the brief allows: body bone rotations plus the hips translation, then compact the buffer.

    The glTF exporter writes translation, rotation and scale for EVERY bone, face bones included; those channels
    would override the engine's face layer.
    """
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc, blob = json.loads(raw[20:20 + size]), raw[28 + size:]
    for clip in doc["animations"]:
        kept = [c for c in clip["channels"] if (bone := doc["nodes"][c["target"]["node"]]["name"]) not in FACE
                and (c["target"]["path"] == "rotation" or (bone == "Hips" and c["target"]["path"] == "translation"))]
        clip["samplers"] = [clip["samplers"][c["sampler"]] for c in kept]
        clip["channels"] = [dict(c, sampler=i) for i, c in enumerate(kept)]
    # Every place that names an accessor, as (container, key), so unused animation data can be dropped.
    refs = [(prim["attributes"], k) for m in doc["meshes"] for prim in m["primitives"] for k in prim["attributes"]]
    refs += [(prim, "indices") for m in doc["meshes"] for prim in m["primitives"] if "indices" in prim]
    refs += [(t, k) for m in doc["meshes"] for prim in m["primitives"] for t in prim.get("targets", []) for k in t]
    refs += [(skin, "inverseBindMatrices") for skin in doc["skins"]]
    refs += [(smp, k) for clip in doc["animations"] for smp in clip["samplers"] for k in ("input", "output")]
    used = sorted({box[k] for box, k in refs})
    for box, k in refs:
        box[k] = used.index(box[k])
    accessors = [doc["accessors"][i] for i in used]
    # Buffer views are named by accessors and, for sparse morph targets, by their sparse index and value blocks.
    holders = [h for a in accessors for h in (a, *(a.get("sparse", {}).get(k) for k in ("indices", "values")))
               if h and "bufferView" in h]
    needed = sorted({h["bufferView"] for h in holders})
    views, out = [], bytearray()
    for old in needed:
        view = doc["bufferViews"][old]
        start = view.get("byteOffset", 0)
        views.append(dict(view, byteOffset=len(out)))
        out += blob[start:start + view["byteLength"]]
        out += bytes(-len(out) % 4)
    for h in holders:
        h["bufferView"] = needed.index(h["bufferView"])
    doc.update(accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(out)}])
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)) + struct.pack("<I4s", len(text), b"JSON")
                     + text + struct.pack("<I4s", len(out), b"BIN\0") + out)


def main() -> tuple[Rig, dict[str, tuple[float, bool, Clip, tuple[float, ...]]], dict[str, dict[str, float]], dict[str, bpy.types.Object]]:
    """Build the model, bake every clip, export and print the ground statistics."""
    armature, parts = model.build()
    # New shape keys may start at 1, which would ship Wilson with all four mouth shapes on: rest them at 0.
    for block in parts["body"].data.shape_keys.key_blocks:
        block.value = 0.0
    bpy.context.scene.render.fps = FPS
    rig = Rig(armature, parts)
    table = clips(rig)
    stats = bake(rig, table)
    export()
    strip_channels(HERE / "glb" / "wilson_anim.glb")
    for name, s in stats.items():
        print(f"{name:16s} frames {int(s['frames']):4d}  lowest {s['lowest']:+.3f} m  leg miss {s['leg_miss'] * 1000:5.1f} mm  lifted {s['lifted'] * 1000:4.0f} mm  max turn/frame {s['jump']:5.1f} deg")
    return rig, table, stats, parts


# Imported last: the second batch builds on the helpers above.
if __name__ == "__main__":
    sys.modules["animate_wilson"] = sys.modules[__name__]
import moves  # noqa: E402
import moves_extra  # noqa: E402

if __name__ == "__main__":
    main()
