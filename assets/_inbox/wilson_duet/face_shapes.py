"""Shape keys of Wilson's face apart from the mouth: lids, gaze, brows, cheeks, nose and cartoon marks.

How it works and how it was kept compact (step by step):
1. ``generate_wilson.py`` names every head vertex with the part it belongs to (``lidUpperLeft``, ``irisRight``,
   ``browLeft``, ``skull``, ``nose``, or the name of a mark such as ``tear``);
2. one function, ``offset(key, label, p)``, moves a vertex of that part for that key, so a new expression control is
   one branch here and nothing else;
3. lids turn about the eye centre (the same hinge as the lid bones), by an angle that depends on the side of the lid,
   which gives blinks, happy arches and angry or sad slants from the same sheets;
4. marks (tear, sweat, blush) rest shrunk inside the head and their key brings them to the skin;
5. every control is a shape key, so the game only has to set numbers: no new bone code.
"""
from __future__ import annotations

from math import asin, atan2, cos, degrees, hypot, radians, sin

import numpy as np
from mathutils import Vector

V = Vector
# Eye centre of the left eye (+X) and the radius of the eye ball, in authoring space (same values as the model).
EYE_X, EYE_Y, EYE_Z = 0.050, -0.071, 1.486
HIDE = V((0.0, 0.02, 1.45))
EFFECTS = ("tear", "sweat", "blush")
LIDS = ("blink_l", "blink_r", "eye_wide", "eye_half", "eye_smile", "lid_angry", "lid_sad")
GAZE = ("look_left", "look_right", "look_up", "look_down")
# How far (share of the radius) the iris sinks while a lid covers it.
CLOSING = {"blink_l": .035, "blink_r": .035, "eye_half": .012, "eye_smile": .018, "lid_angry": .012, "lid_sad": .012}
KEYS = LIDS + GAZE + ("brow_knit", "brow_up_l", "brow_up_r", "cheek_puff", "nose_wrinkle") + EFFECTS


def rest(p: Vector, label: str) -> Vector:
    """Basis position: marks wait shrunk inside the head, everything else stays where it was modelled."""
    return HIDE + (p - HIDE) * 0.02 if label in EFFECTS else p


def lid_turn(key: str, upper: bool, side: int, outer: float) -> float:
    """Degrees a lid turns at its free edge (positive is up); ``outer`` runs -1 (nose side) to 1 (temple side)."""
    if key in ("blink_l", "blink_r"):
        if (side > 0) != key.endswith("_l"):
            return 0.0
        return -50.0 if upper else 40.0
    if key == "eye_wide":
        return 16.0 if upper else -11.0
    if key == "eye_half":
        return -27.0 if upper else 5.0
    if key == "eye_smile":
        # Highest in the middle: the lower lid becomes an arch.
        return -6.0 if upper else 42.0 - 24.0 * outer * outer
    if key == "lid_angry":
        return -4.0 - 40.0 * float(np.clip(0.5 - 0.8 * outer, 0, 1)) if upper else 8.0
    if key == "lid_sad":
        return -4.0 - 36.0 * float(np.clip(0.5 + 0.8 * outer, 0, 1)) if upper else 7.0
    # The upper lid follows the gaze a little.
    if upper and key in ("look_up", "look_down"):
        return 9.0 if key == "look_up" else -13.0
    return 0.0


def around_eye(p: Vector, side: int, pitch: float = 0.0, yaw: float = 0.0) -> Vector:
    """Offset of a point turned about the centre of one eye (degrees; positive pitch up, positive yaw to +X)."""
    c = V((side * EYE_X, EYE_Y, EYE_Z))
    r = p - c
    if pitch:
        radius, a = hypot(r.y, r.z), atan2(r.z, -r.y) + radians(pitch)
        r = V((r.x, -radius * cos(a), radius * sin(a)))
    if yaw:
        a = radians(yaw)
        r = V((r.x * cos(a) - r.y * sin(a), r.x * sin(a) + r.y * cos(a), r.z))
    return c + r - p


def offset(key: str, label: str, p: Vector) -> Vector:
    """How far (authoring metres) one vertex of a part moves when a shape key is fully on."""
    zero = V((0, 0, 0))
    side = 1 if label.endswith("Left") else -1
    if label.startswith("lid"):
        upper = label.startswith("lidUpper")
        r = p - V((side * EYE_X, EYE_Y, EYE_Z))
        pitch = degrees(atan2(r.z, -r.y))
        lateral = degrees(asin(float(np.clip(r.x / max(r.length, 1e-6), -1, 1))))
        # The free edge turns fully, the hidden far edge stays, so the top of the eye is never uncovered.
        share = float(np.interp(pitch, (33, 62, 98, 140), (1, .72, .25, 0)) if upper else
                      np.interp(-pitch, (48, 72, 100, 140), (1, .72, .25, 0)))
        turn = lid_turn(key, upper, side, float(np.clip(side * lateral / 70, -1, 1))) * share
        return around_eye(p, side, pitch=turn) if turn else zero
    if label.startswith("iris") and key in CLOSING:
        # The iris sinks a little as the lid comes over it, so its glint never shows through.
        if key.startswith("blink") and (side > 0) != key.endswith("_l"):
            return zero
        return (V((side * EYE_X, EYE_Y, EYE_Z)) - p) * CLOSING[key]
    if label.startswith("iris") and key in GAZE:
        yaw = {"look_left": 24.0, "look_right": -24.0}.get(key, 0.0)
        pitch = {"look_up": 19.0, "look_down": -21.0}.get(key, 0.0)
        return around_eye(p, side, pitch=pitch, yaw=yaw)
    if label.startswith("brow"):
        x = abs(p.x)
        inner = float(np.clip(1 - (x - .012) / .06, 0, 1))
        if key == "brow_knit":
            return V((-side * .007 * inner, -.002 * inner, -.013 * inner + .002 * (1 - inner)))
        if key == ("brow_up_l" if side > 0 else "brow_up_r"):
            arch = max(0.0, 1 - ((x - .058) / .055) ** 2)
            return V((0, -.001, .010 + .013 * arch))
        return zero
    if label == "skull" and p.y < -.02:
        cheek = .064 < abs(p.x) < .115 and 1.30 < p.z < 1.45 and p.y > -.097
        out = V((1 if p.x > 0 else -1, 0, 0))
        if key == "cheek_puff" and cheek:
            k = float(np.interp(p.z, (1.30, 1.335, 1.362, 1.40, 1.44), (.5, 1, 1, .45, 0)))
            return (out * .018 + V((0, -.011, 0))) * k
        if key in ("mouth_smile", "eye_smile") and cheek:
            k = float(np.interp(p.z, (1.335, 1.362, 1.40, 1.445), (.25, .8, 1, 0)))
            return (out * .004 + V((0, -.006, .008))) * k
        if key == "nose_wrinkle" and abs(p.x) < .04 and 1.335 < p.z < 1.36 and p.y < -.095:
            return V((0, -.001, .009))
    if label == "nose" and key == "nose_wrinkle":
        k = float(np.interp(p.z, (1.36, 1.40, 1.47), (1, 1, 0)))
        return V((0.10 * p.x * k, 0, .013 * k))
    return zero
