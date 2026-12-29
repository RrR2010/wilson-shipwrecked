"""Animate the six critters of side task 3.1: four clips each, as node animations (no skeleton).

Run with Blender 5.2.1 (``blender --background --python animate_critters.py``) or the ``bpy`` module; the model
files of the batch are only read, this writes ``glb/``, ``clips.json`` and ``NOTES.md`` next to itself.

How it works and how it was kept compact (step by step):
1. the models are rebuilt by ``generate_critters`` (never copied), so joints and pivots are exactly theirs;
2. a clip is a small table ``{node pattern: function(p, side, index) -> pose}`` with ``p`` running 0 to 1; a pose
   holds only what moves: ``x y z`` (degrees about the node's local axes), ``dx dy dz`` (metres in the parent),
   ``s`` (uniform scale) and ``lid`` (0 open, 1 shut, below 0 wide eyed);
3. three helpers write every motion: ``wave`` (sine), ``keys`` (eased keyframes) and ``step`` (a leg stride);
   patterns like ``PART_LEG_*`` write all legs once, ``side`` (+1 right, -1 left) mirrors them;
4. every clip keys every moving node, so switching clips never leaves a joint where the last one put it;
5. each clip is one NLA track per node with the clip's name, which the glTF exporter merges into one animation;
6. every frame is measured: a foot that would sink lifts the whole animal, and the worst lift goes to NOTES.md.

Example, one animal only:  python -c "import animate_critters as a; a.animate('turtle')"
"""
from __future__ import annotations

import json
import struct
import sys
from collections.abc import Callable
from fnmatch import fnmatch
from math import pi, radians, sin
from pathlib import Path

HERE: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
sys.dont_write_bytecode = True
import generate_critters as c  # noqa: E402  (bpy is imported in there, before mathutils)
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

FPS: int = 30
# Scale of a body that must not show: not zero, so that no matrix becomes singular.
GONE: float = 0.001
Pose = dict[str, float]
Track = Callable[[float, int, int], Pose]


def wave(p: float, times: float = 1.0, phase: float = 0.0) -> float:
    """Sine over the clip: ``times`` whole cycles, shifted by ``phase`` of a cycle."""
    return sin(2 * pi * (p * times + phase))


def keys(p: float, *points: tuple[float, float]) -> float:
    """Eased value through (time, value) points; holds the first and last values outside them."""
    if p <= points[0][0]:
        return points[0][1]
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        if p <= t1:
            u = (p - t0) / (t1 - t0)
            return v0 + (v1 - v0) * u * u * (3 - 2 * u)
    return points[-1][1]


def hold(p: float, start: float, stop: float, ramp: float = 0.08) -> float:
    """0 to 1 and back: up at ``start``, down again after ``stop``."""
    return keys(p, (start, 0), (start + ramp, 1), (stop, 1), (stop + ramp, 0))


def step(p: float, phase: float) -> tuple[float, float]:
    """One leg of a gait: (forward swing in -1..1, lift in 0..1 only while it goes forward)."""
    return wave(p, 1, phase), max(0.0, wave(p, 1, phase + 0.25))


def blink(p: float, at: float, width: float = 0.07) -> float:
    """A single blink centred on ``at``."""
    return max(0.0, 1.0 - abs(p - at) / (width / 2)) if abs(p - at) < width / 2 else 0.0


# ---------------------------------------------------------------- clips
# name -> (seconds, loops, sound cue in seconds, {node pattern: track}). "ROOT" is the whole animal.
Clip = tuple[float, bool, float, dict[str, Track]]


def turtle() -> dict[str, Clip]:
    """Slow and sleepy; hides in the shell when startled."""
    def gait(p: float, side: int, i: int) -> Pose:
        """Diagonal pairs: front right with back left."""
        fwd, up = step(p, 0.0 if (side > 0) == (i == 0) else 0.5)
        return {"z": side * 20 * fwd, "y": -side * 16 * up, "dz": 0.012 * up}

    def tuck(p: float, side: int, i: int) -> Pose:
        """Legs pulled under the shell while the body drops."""
        k = keys(p, (0.03, 0), (0.12, 1), (0.66, 1), (0.9, 0))
        return {"dx": -side * 0.045 * k, "dz": 0.042 * k, "z": side * (-25 if i else 25) * k}

    hidden = ((0.02, 0), (0.10, 1), (0.52, 1), (0.64, 0.45), (0.76, 0.45), (0.92, 0))
    joy = (lambda p: hold(p, 0.08, 0.82, 0.12))
    return {
        "idle": (4.0, True, 2.6, {
            "body": lambda p, s, i: {"dz": 0.004 * wave(p)},
            "PART_HEAD": lambda p, s, i: {"z": 22 * keys(p, (0.12, 0), (0.28, 1), (0.52, 1), (0.68, -1), (0.84, -1),
                                                         (1.0, 0)), "x": 5 * wave(p, 2)},
            "PART_TAIL": lambda p, s, i: {"z": 10 * wave(p, 3)},
            "PART_LID_*": lambda p, s, i: {"lid": blink(p, 0.45, 0.16)}}),
        "walk": (2.0, True, 0.0, {
            "body": lambda p, s, i: {"z": 3 * wave(p), "y": 2.5 * wave(p, 1, 0.25), "dz": 0.006 * abs(wave(p, 2))},
            "PART_HEAD": lambda p, s, i: {"x": 6 * wave(p, 2), "z": -5 * wave(p)},
            "PART_TAIL": lambda p, s, i: {"z": 14 * wave(p)},
            "PART_LEG_*": gait}),
        "startle": (3.0, False, 0.05, {
            "body": lambda p, s, i: {"dz": keys(p, (0, 0), (0.05, 0.03), (0.13, -0.045), (0.68, -0.045), (0.9, 0))},
            "PART_HEAD": lambda p, s, i: {"dy": -0.11 * keys(p, *hidden), "dz": -0.018 * keys(p, *hidden),
                                          "z": 24 * hold(p, 0.64, 0.68, 0.04) - 24 * hold(p, 0.72, 0.76, 0.04)},
            "PART_TAIL": lambda p, s, i: {"dy": 0.03 * keys(p, *hidden)},
            "PART_LEG_*": tuck,
            "PART_LID_*": lambda p, s, i: {"lid": keys(p, (0, 0), (0.04, -0.6), (0.1, 0.9), (0.55, 0.9), (0.64, -0.3),
                                                       (0.86, -0.3), (1, 0))}}),
        "happy": (2.5, False, 0.3, {
            "body": lambda p, s, i: {"y": 6 * wave(p, 3) * joy(p), "dz": 0.012 * abs(wave(p, 3)) * joy(p)},
            "PART_HEAD": lambda p, s, i: {"x": 18 * joy(p), "y": 16 * wave(p, 3) * joy(p)},
            "PART_TAIL": lambda p, s, i: {"z": 30 * wave(p, 7) * joy(p)},
            "PART_LID_*": lambda p, s, i: {"lid": 0.65 * joy(p)}})}


def hermit() -> dict[str, Clip]:
    """Anxious little crab: taps, scuttles, slams its home over its head and waves the big claw."""
    def gait(p: float, side: int, i: int) -> Pose:
        """Two tripods of two: neighbours take turns."""
        fwd, up = step(p, 0.5 * ((i + (side < 0)) % 2))
        return {"z": side * 24 * fwd, "x": -18 * up}

    hidden = ((0.02, 0), (0.10, 1), (0.60, 1), (0.82, 0))
    greet = (lambda p: hold(p, 0.08, 0.80, 0.12))
    return {
        "idle": (3.0, True, 0.9, {
            "body": lambda p, s, i: {"dz": 0.0015 * wave(p, 9) * hold(p, 0.5, 0.75)},
            "PART_STALK_*": lambda p, s, i: {"y": s * 10 * wave(p), "x": 10 * wave(p, 2, 0.25 * s)},
            "PART_CLAW_R": lambda p, s, i: {"x": 14 * max(0.0, wave(p, 6)) * hold(p, 0.25, 0.55)},
            "PART_LID_*": lambda p, s, i: {"lid": blink(p, 0.8 if s > 0 else 0.84)}}),
        "walk": (1.0, True, 0.0, {
            "body": lambda p, s, i: {"dz": 0.006 * abs(wave(p, 2)), "z": 3 * wave(p)},
            "PART_HOME": lambda p, s, i: {"x": 5 * wave(p, 2), "z": 5 * wave(p, 1, 0.3)},
            "PART_CLAW_*": lambda p, s, i: {"x": 7 * wave(p, 2, 0.25 * s)},
            "PART_STALK_*": lambda p, s, i: {"x": 6 * wave(p, 2)},
            "PART_LEG_*": gait}),
        "startle": (3.0, False, 0.05, {
            "body": lambda p, s, i: {"dz": keys(p, (0, 0), (0.05, 0.02), (0.12, -0.028), (0.62, -0.028), (0.82, 0))},
            "PART_HOME": lambda p, s, i: {"x": -10 * keys(p, *hidden), "dy": 0.050 * keys(p, *hidden),
                                          "dz": -0.006 * keys(p, *hidden), "s": 1 + 0.06 * keys(p, *hidden)},
            # One stalk peeks out long before the rest of him.
            "PART_STALK_*": lambda p, s, i: {
                "x": -35 * keys(p, *hidden), "s": 1 - 0.55 * keys(p, *(hidden if s < 0 else (
                    (0.02, 0), (0.10, 1), (0.40, 1), (0.50, 0)))),
                "dy": -0.035 * keys(p, *(hidden if s < 0 else ((0.02, 0), (0.10, 1), (0.40, 1), (0.50, 0)))),
                "y": 25 * wave(p, 8) * hold(p, 0.48, 0.60, 0.04) * (s > 0)},
            "PART_CLAW_*": lambda p, s, i: {"x": 38 * keys(p, *hidden), "dy": -0.035 * keys(p, *hidden),
                                            "z": s * 20 * keys(p, *hidden)},
            "PART_LEG_*": lambda p, s, i: {"dx": -s * 0.030 * keys(p, *hidden), "dz": 0.026 * keys(p, *hidden)},
            "PART_LID_*": lambda p, s, i: {"lid": keys(p, (0, 0), (0.04, -0.5), (0.11, 0.8), (0.4, 0.8), (0.5, -0.4),
                                                       (0.9, 0))}}),
        "wave": (2.0, False, 0.25, {
            "body": lambda p, s, i: {"y": -7 * greet(p), "dz": 0.008 * greet(p)},
            "PART_CLAW_R": lambda p, s, i: {"x": 50 * greet(p), "z": (22 * wave(p, 4) - 34) * greet(p), "dx": 0.014 * greet(p),
                                            "dz": 0.022 * greet(p)},
            "PART_CLAW_L": lambda p, s, i: {"x": 10 * max(0.0, wave(p, 5)) * greet(p)},
            "PART_STALK_*": lambda p, s, i: {"y": (12 + s * 6) * greet(p), "x": 6 * wave(p, 4) * greet(p)},
            "PART_LID_*": lambda p, s, i: {"lid": blink(p, 0.5, 0.12)}})}


def monkey() -> dict[str, Clip]:
    """Cheeky thief: scratches, hops, grabs and laughs at Wilson."""
    scratch = (lambda p: hold(p, 0.48, 0.80, 0.08))
    hop = (lambda p: max(0.0, wave(p)))
    grab = (lambda p: keys(p, (0.08, 0), (0.28, 1), (0.34, 1), (0.50, 0)))
    loot = (lambda p: hold(p, 0.36, 0.86, 0.12))
    ha = (lambda p: hold(p, 0.08, 0.84, 0.10))
    return {
        "idle": (4.0, True, 2.0, {
            "body": lambda p, s, i: {"dz": 0.003 * wave(p, 2)},
            "PART_HEAD": lambda p, s, i: {"z": 35 * keys(p, (0.05, 0), (0.16, 1), (0.30, 1), (0.38, -1), (0.46, -1),
                                                         (0.54, 0)), "y": 14 * scratch(p)},
            "PART_ARM_R": lambda p, s, i: {"x": 115 * scratch(p), "y": 28 * scratch(p)},
            "PART_HAND_R": lambda p, s, i: {"x": (80 + 18 * wave(p, 12)) * scratch(p)},
            "PART_TAIL": lambda p, s, i: {"x": 10 * wave(p, 2), "z": 14 * wave(p)},
            "PART_LID_*": lambda p, s, i: {"lid": max(blink(p, 0.34), 0.35 * scratch(p))}}),
        "walk": (0.8, True, 0.0, {
            "ROOT": lambda p, s, i: {"dz": 0.065 * hop(p)},
            "body": lambda p, s, i: {"x": -9, "dz": -0.012 * max(0.0, -wave(p))},
            "PART_HEAD": lambda p, s, i: {"x": 9 + 6 * wave(p, 1, 0.2)},
            "PART_ARM_*": lambda p, s, i: {"x": 35 * wave(p, 1, 0.25 + (0.04 if s > 0 else 0))},
            "PART_HAND_*": lambda p, s, i: {"x": 18 + 18 * wave(p)},
            "PART_LEG_*": lambda p, s, i: {"x": -28 * wave(p, 1, 0.25), "dz": 0.012 * max(0.0, -wave(p))},
            "PART_TAIL": lambda p, s, i: {"x": -18 * wave(p, 1, 0.15)}}),
        "steal": (3.0, False, 0.75, {
            "ROOT": lambda p, s, i: {"dz": 0.11 * abs(wave((p - 0.56) / 0.30, 1)) * (0.56 < p < 0.86)},
            "body": lambda p, s, i: {"x": -20 * grab(p) + 7 * loot(p)},
            "PART_HEAD": lambda p, s, i: {"x": 14 * grab(p) + 6 * loot(p), "z": 26 * wave(p, 6) * loot(p),
                                          "y": -10 * grab(p)},
            "PART_ARM_R": lambda p, s, i: {"x": 92 * grab(p) + 112 * loot(p)},
            "PART_HAND_R": lambda p, s, i: {"x": keys(p, (0.08, 0), (0.24, -18), (0.34, 75), (0.5, 40), (0.86, 40), (1, 0))},
            "PART_ARM_L": lambda p, s, i: {"x": -30 * grab(p) + 25 * loot(p), "y": -18 * loot(p)},
            "PART_TAIL": lambda p, s, i: {"z": 28 * wave(p, 5) * loot(p), "x": 20 * grab(p)},
            "PART_LID_*": lambda p, s, i: {"lid": 0.45 * grab(p) + 0.3 * loot(p)}}),
        "laugh": (2.5, False, 0.2, {
            "body": lambda p, s, i: {"x": 10 * ha(p), "dz": 0.018 * abs(wave(p, 6)) * ha(p)},
            "PART_HEAD": lambda p, s, i: {"x": (22 + 8 * wave(p, 12)) * ha(p)},
            "PART_ARM_*": lambda p, s, i: {"x": 68 * ha(p), "y": s * (26 + 20 * wave(p, 6)) * ha(p)},
            "PART_HAND_*": lambda p, s, i: {"x": 55 * ha(p)},
            "PART_TAIL": lambda p, s, i: {"x": 18 * wave(p, 6) * ha(p)},
            "PART_LID_*": lambda p, s, i: {"lid": 0.85 * ha(p)}})}


def boar() -> dict[str, Clip]:
    """Grumpy and round: sniffs, trots, paws the ground before a charge and jumps at his own shadow."""
    def trot(p: float, side: int, i: int) -> Pose:
        """Diagonal pairs: front right with back left."""
        fwd, up = step(p, 0.0 if (side > 0) == (i == 0) else 0.5)
        return {"x": 26 * fwd, "dz": 0.028 * up}

    sniff = (lambda p: hold(p, 0.18, 0.52, 0.10))
    angry = (lambda p: hold(p, 0.08, 0.84, 0.10))
    jump = (lambda p: keys(p, (0.02, 0), (0.18, 1), (0.34, 0.85), (0.50, 0)))
    return {
        "idle": (4.0, True, 1.0, {
            "body": lambda p, s, i: {"dz": 0.004 * wave(p, 2)},
            "PART_HEAD": lambda p, s, i: {"x": (-17 + 3 * wave(p, 14)) * sniff(p),
                                          "z": 12 * hold(p, 0.66, 0.82)},
            "PART_TAIL": lambda p, s, i: {"x": 24 * wave(p, 10) * hold(p, 0.62, 0.86), "z": 10 * wave(p, 2)},
            "PART_LID_*": lambda p, s, i: {"lid": max(blink(p, 0.6), 0.3 * sniff(p))}}),
        "walk": (0.8, True, 0.0, {
            "body": lambda p, s, i: {"dz": 0.010 * abs(wave(p, 2)), "y": 2 * wave(p)},
            "PART_HEAD": lambda p, s, i: {"x": 6 * wave(p, 2, 0.15)},
            "PART_TAIL": lambda p, s, i: {"x": 22 * wave(p, 2)},
            "PART_LEG_*": trot}),
        "grumpy": (3.0, False, 0.3, {
            "body": lambda p, s, i: {"x": -5 * angry(p), "z": 3 * wave(p, 9) * hold(p, 0.66, 0.80, 0.04)},
            "PART_HEAD": lambda p, s, i: {"x": -19 * angry(p), "z": 13 * wave(p, 9) * hold(p, 0.66, 0.80, 0.04)},
            "PART_LEG_R_F": lambda p, s, i: {"x": 30 * wave(p, 5) * hold(p, 0.14, 0.56),
                                             "dz": 0.045 * max(0.0, wave(p, 5, 0.25)) * hold(p, 0.14, 0.56)},
            "PART_TAIL": lambda p, s, i: {"x": -18 * angry(p), "z": 30 * wave(p, 6) * angry(p)},
            "PART_LID_*": lambda p, s, i: {"lid": 0.4 * angry(p)}}),
        "startle": (2.0, False, 0.1, {
            "ROOT": lambda p, s, i: {"dz": 0.13 * jump(p)},
            "body": lambda p, s, i: {"x": 6 * jump(p), "z": 4 * wave(p, 10) * hold(p, 0.55, 0.75)},
            "PART_HEAD": lambda p, s, i: {"x": 28 * jump(p)},
            "PART_LEG_*": lambda p, s, i: {"x": (-30 if i else 30) * jump(p), "y": -s * 12 * jump(p)},
            "PART_TAIL": lambda p, s, i: {"x": -20 * hold(p, 0.05, 0.6)},
            "PART_LID_*": lambda p, s, i: {"lid": -0.6 * hold(p, 0.02, 0.7)}})}


def snake() -> dict[str, Clip]:
    """More surprised than dangerous. The coil is one piece, so it sways instead of slithering."""
    def flick(p: float, *at: float) -> Pose:
        """Tongue kept in, darting out and trembling around each moment in ``at``."""
        out = max(hold(p, t, t + 0.06, 0.03) for t in at)
        return {"dy": -0.092 * (1 - out), "x": 12 * wave(p, 24) * out}

    scare = (lambda p: keys(p, (0.02, 0), (0.12, 1), (0.55, 1), (0.85, 0)))
    nose = (lambda p: hold(p, 0.06, 0.86, 0.12))
    tilt = (lambda p: keys(p, (0.08, 0), (0.22, 1), (0.42, 1), (0.56, -1), (0.76, -1), (0.92, 0)))
    return {
        "idle": (4.0, True, 0.7, {
            "PART_NECK": lambda p, s, i: {"z": 14 * wave(p), "x": 4 * wave(p, 2)},
            "PART_HEAD": lambda p, s, i: {"z": -9 * wave(p), "y": 7 * wave(p, 1, 0.25)},
            "PART_TONGUE": lambda p, s, i: flick(p, 0.18, 0.27, 0.68),
            "PART_LID_*": lambda p, s, i: {"lid": blink(p, 0.5)}}),
        "move": (1.6, True, 0.0, {
            "body": lambda p, s, i: {"z": 7 * wave(p), "dx": 0.014 * wave(p, 1, 0.25), "dz": 0.004 * abs(wave(p, 2))},
            "PART_NECK": lambda p, s, i: {"z": -12 * wave(p, 1, 0.1), "x": -5 + 4 * wave(p, 2)},
            "PART_HEAD": lambda p, s, i: {"z": 6 * wave(p, 1, 0.2)},
            "PART_TONGUE": lambda p, s, i: flick(p, 0.45)}),
        "startle": (2.5, False, 0.08, {
            "body": lambda p, s, i: {"dz": keys(p, (0, 0), (0.08, 0.05), (0.18, 0))},
            "PART_NECK": lambda p, s, i: {"x": 30 * scare(p), "z": 7 * wave(p, 12) * hold(p, 0.14, 0.44)},
            "PART_HEAD": lambda p, s, i: {"x": -26 * scare(p), "y": 8 * wave(p, 12) * hold(p, 0.14, 0.44)},
            "PART_TONGUE": lambda p, s, i: {"dy": -0.092 * (1 - scare(p)), "x": 16 * wave(p, 22) * scare(p)},
            "PART_LID_*": lambda p, s, i: {"lid": keys(p, (0, 0), (0.08, -0.6), (0.6, -0.6), (0.85, 0.3), (1, 0))}}),
        "curious": (3.0, False, 0.45, {
            "PART_NECK": lambda p, s, i: {"x": -22 * nose(p), "z": 10 * tilt(p)},
            "PART_HEAD": lambda p, s, i: {"x": 14 * nose(p), "y": 32 * tilt(p)},
            "PART_TONGUE": lambda p, s, i: flick(p, 0.34, 0.66),
            "PART_LID_*": lambda p, s, i: {"lid": blink(p, 0.49, 0.1)}})}


def puffer() -> dict[str, Clip]:
    """Calm it paddles; scared it becomes three times the fish."""
    def body(calm: float = 1.0, puffed: float = 0.0) -> dict[str, Track]:
        """Which of the two bodies shows, and how big (0 hides it)."""
        return {"PART_BODY_CALM": lambda p, s, i: {"s": max(GONE, calm)},
                "PART_BODY_PUFFED": lambda p, s, i: {"s": max(GONE, puffed)}}

    def fins(amount: float, times: float) -> Track:
        """Paddling fins."""
        return lambda p, s, i: {"x": amount * wave(p, times), "z": s * amount * 0.4 * wave(p, times, 0.25)}

    # The swap is one frame wide: calm squashes, puffed springs out past its size and settles.
    calm = (lambda p: keys(p, (0, 1), (0.08, 0.82), (0.139, 0.82), (0.14, 0), (0.779, 0), (0.78, 0.85), (0.86, 1.1),
                           (0.93, 1)))
    big = (lambda p: keys(p, (0.139, 0), (0.14, 0.62), (0.20, 1.16), (0.26, 0.94), (0.31, 1), (0.66, 1), (0.779, 0.66),
                          (0.78, 0)))
    wide = (lambda p: keys(p, (0.139, 0), (0.20, 1), (0.66, 1), (0.779, 0.15), (0.80, 0)))
    joy = (lambda p: hold(p, 0.05, 0.85, 0.10))
    return {
        "idle": (3.0, True, 1.2, body() | {
            "body": lambda p, s, i: {"dz": 0.014 * wave(p), "y": 4 * wave(p, 1, 0.25)},
            "PART_FIN_*": fins(24, 4),
            "PART_TAIL": lambda p, s, i: {"z": 15 * wave(p, 3)},
            "PART_BEAK": lambda p, s, i: {"x": 8 * max(0.0, wave(p, 2)) * hold(p, 0.3, 0.7)},
            "PART_LID_*": lambda p, s, i: {"lid": blink(p, 0.75)}}),
        "swim": (1.2, True, 0.0, body() | {
            "body": lambda p, s, i: {"z": 7 * wave(p, 2), "x": -5, "dz": 0.008 * wave(p, 2, 0.25)},
            "PART_FIN_*": fins(32, 3),
            "PART_TAIL": lambda p, s, i: {"z": -34 * wave(p, 2)}}),
        "puff": (3.5, False, 0.40, {
            "PART_BODY_CALM": lambda p, s, i: {"s": max(GONE, calm(p))},
            "PART_BODY_PUFFED": lambda p, s, i: {"s": max(GONE, big(p))},
            "body": lambda p, s, i: {"dz": 0.05 * wide(p), "z": 3 * wave(p, 22) * hold(p, 0.32, 0.56),
                                     "y": 12 * wave(p, 2) * wide(p)},
            # Fins and tail ride out on the bigger body.
            "PART_FIN_*": lambda p, s, i: {"dx": s * 0.062 * wide(p), "x": 30 * wave(p, 14) * wide(p)},
            "PART_TAIL": lambda p, s, i: {"dy": -0.066 * wide(p), "z": 22 * wave(p, 10) * wide(p)},
            "PART_BEAK": lambda p, s, i: {"x": 10 * wide(p)},
            "PART_EYE_*": lambda p, s, i: {"dy": 0.016 * wide(p), "dz": 0.008 * wide(p)},
            "PART_LID_*": lambda p, s, i: {"lid": -0.7 * wide(p) + 0.5 * hold(p, 0.82, 0.9, 0.04),
                                           "dy": 0.016 * wide(p), "dz": 0.008 * wide(p)}}),
        "happy": (2.0, False, 0.2, body() | {
            "body": lambda p, s, i: {"z": 360 * keys(p, (0.15, 0), (0.75, 1)), "dz": 0.045 * joy(p),
                                     "x": 8 * wave(p, 4) * joy(p)},
            "PART_FIN_*": fins(34, 6),
            "PART_TAIL": lambda p, s, i: {"z": 30 * wave(p, 6) * joy(p)},
            "PART_LID_*": lambda p, s, i: {"lid": 0.55 * joy(p)}})}


CLIPS: dict[str, Callable[[], dict[str, Clip]]] = {
    "turtle": turtle, "hermit": hermit, "monkey": monkey, "boar": boar, "snake": snake, "puffer": puffer}


# ---------------------------------------------------------------- baking, checking and export

def part_of(name: str) -> tuple[int, int]:
    """(side, index) read from a node name: right is +1, left -1; back legs have index 1."""
    tokens = name.split("_")
    side = -1 if "L" in tokens else 1
    index = 1 if tokens[-1] == "B" else int(tokens[-1]) - 1 if tokens[-1].isdigit() else 0
    return side, index


def pose_of(tracks: dict[str, Track], name: str, p: float) -> Pose:
    """Sum of every track whose pattern matches the node (scale: the last one wins)."""
    pose: Pose = {}
    for pattern, track in tracks.items():
        if fnmatch(name, pattern):
            for key, value in track(p, *part_of(name)).items():
                pose[key] = value if key == "s" else pose.get(key, 0.0) + value
    return pose


def rest_as_modelled(made: Path, model: Path) -> None:
    """Give ``made`` the node transforms of ``model``: the exporter takes them from the current frame of a clip.

    Only the JSON chunk of the GLB is rewritten; the puffed puffer body rests hidden.
    """
    def chunks(path: Path) -> tuple[dict, bytes]:
        """The JSON document of a GLB and every byte after it."""
        raw = path.read_bytes()
        size = struct.unpack_from("<I", raw, 12)[0]
        return json.loads(raw[20:20 + size]), raw[20 + size:]

    (doc, tail), modelled = chunks(made), {n["name"]: n for n in chunks(model)[0]["nodes"]}
    for node in doc["nodes"]:
        for key in ("translation", "rotation", "scale"):
            node.pop(key, None)
            if key in modelled[node["name"]]:
                node[key] = modelled[node["name"]][key]
        if node["name"] == "PART_BODY_PUFFED":
            node["scale"] = [GONE] * 3
    body = json.dumps(doc, separators=(",", ":")).encode()
    body += b" " * (-len(body) % 4)
    made.write_bytes(struct.pack("<4sII", b"glTF", 2, 20 + len(body) + len(tail))
                     + struct.pack("<I4s", len(body), b"JSON") + body + tail)


def animate(animal: str, out: Path = HERE / "glb") -> tuple[list[str], float]:
    """Write ``<animal>.glb`` with its four clips; returns the clip names and the largest ground lift (m)."""
    c.a.land.empty_scene()
    nodes = c.a.land.ASSETS[animal]()
    objects = c.a.assemble(animal, nodes)
    bpy.context.scene.render.fps = FPS
    moving = {o.name if i else "ROOT": o for i, o in enumerate(objects) if not i or o.type == "MESH"}
    rest = {name: (o.location.copy(), o.rotation_euler.to_matrix()) for name, o in moving.items()}
    lifted = 0.0
    for clip, (seconds, _, _, tracks) in CLIPS[animal]().items():
        frames = round(seconds * FPS)
        last: dict = {}
        for name, obj in moving.items():
            obj.rotation_mode = "QUATERNION"
            obj.animation_data_create().action = bpy.data.actions.new(f"{animal}_{clip}_{name}")
        for frame in range(frames + 1):
            for name, obj in moving.items():
                pose = pose_of(tracks, name, frame / frames)
                base, turn = rest[name]
                local = turn @ Matrix.Rotation(radians(pose.get("z", 0)), 3, "Z") \
                    @ Matrix.Rotation(radians(pose.get("x", 0)), 3, "X") \
                    @ Matrix.Rotation(radians(pose.get("y", 0)), 3, "Y")
                if "lid" in pose:
                    local = local @ Matrix.Rotation(radians(pose["lid"] * obj["closed_deg"]), 3, "X")
                quat = local.to_quaternion()
                if name in last:
                    quat.make_compatible(last[name])
                last[name] = obj.rotation_quaternion = quat
                obj.location = base + Vector([pose.get(k, 0.0) for k in ("dx", "dy", "dz")])
                obj.scale = (pose.get("s", 1.0),) * 3
            bpy.context.view_layer.update()
            # Feet: if anything that can be seen goes under the ground, the whole animal rides up.
            sunk = -min(0.0, min((o.matrix_world @ v.co).z for o in moving.values()
                                 if o.type == "MESH" and o.scale.x > 0.01 for v in o.data.vertices))
            moving["ROOT"].location.z += sunk
            lifted = max(lifted, sunk)
            for obj in moving.values():
                for path in ("location", "rotation_quaternion", "scale"):
                    obj.keyframe_insert(path, frame=frame)
        for obj in moving.values():
            data = obj.animation_data
            track = data.nla_tracks.new()
            track.name = clip
            track.strips.new(clip, 0, data.action)
            data.action = None
    out.mkdir(parents=True, exist_ok=True)
    for obj in bpy.context.scene.objects:
        obj.select_set(obj in objects)
    bpy.ops.export_scene.gltf(filepath=str(out / f"{animal}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_extras=True, export_apply=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                              export_optimize_animation_size=False,
                              export_optimize_animation_keep_anim_object=True, export_cameras=False, export_lights=False)
    rest_as_modelled(out / f"{animal}.glb", HERE.parent / "glb" / f"{animal}.glb")
    return list(CLIPS[animal]()), lifted


# Sound bank of each clip: only where the real animal makes a noise. Banks are in the private audio repository.
SOUNDS: dict[str, dict[str, str]] = {
    "turtle": {"startle": "critter_turtle_hiss"},
    "hermit": {"startle": "critter_hermit_knock", "wave": "crab_snip"},
    "monkey": {"idle": "critter_monkey_calm", "steal": "critter_monkey_happy", "laugh": "critter_monkey_happy"},
    "boar": {"idle": "critter_boar_calm", "grumpy": "critter_boar_angry", "startle": "critter_boar_scared"},
    "snake": {"move": "critter_snake_slither", "startle": "critter_snake_hiss", "curious": "critter_snake_hiss_soft"},
    "puffer": {"puff": "critter_puffer_gulp"}}
# The two animals whose voice changes with the mood: feeling -> bank (two takes each).
MOODS: dict[str, dict[str, str]] = {
    animal: {mood: f"critter_{animal}_{mood}" for mood in moods.split()}
    for animal, moods in (("monkey", "calm happy angry scared"), ("boar", "calm content angry scared"))}
# Walks sound with Wilson's step of the ground under them: when a foot lands (share of the clip), how much
# louder than his step (dB) and at which pitch (small animals higher).
STEPS: dict[str, dict] = {
    "turtle": {"at": [0.25, 0.75], "db": -9, "pitch": 0.75}, "hermit": {"at": [0.25, 0.75], "db": -14, "pitch": 1.7},
    "monkey": {"at": [0.5], "db": -8, "pitch": 1.2}, "boar": {"at": [0.25, 0.75], "db": -5, "pitch": 0.85}}


def main() -> None:
    """Export the six animals, the clip table for the engine and the notes."""
    rows, table = [], {}
    for animal in CLIPS:
        names, lifted = animate(animal)
        inside = c.a.glb_tree(HERE / "glb" / f"{animal}.glb")[0]
        rows.append(f"| {animal} | {', '.join(names)} | {lifted:.3f} | {len(inside)} |")
        table[animal] = {}
        for clip, (seconds, loop, at, _) in CLIPS[animal]().items():
            row = table[animal][clip] = {"seconds": seconds, "loop": loop}
            if clip == "walk" and animal in STEPS:
                row["steps"] = STEPS[animal]
            elif clip in SOUNDS[animal]:
                row |= {"sound": SOUNDS[animal][clip], "sound_at": at}
    table["_moods"] = MOODS
    (HERE / "clips.json").write_text(json.dumps(table, indent=1) + "\n", encoding="utf-8")
    (HERE / "NOTES.md").write_text(NOTES + "\n".join(rows) + "\n", encoding="utf-8")
    print("\n".join(rows))


NOTES = """# Critter animations (side task 3.1, part two)

Four clips per animal as node animations: no skeleton, models and rest poses of `../glb/` unchanged, except that
the puffer's rest pose hides `PART_BODY_PUFFED` by scale. Written by `animate_critters.py`; `shoot_critters.gd`
renders them in Godot with their sounds. `clips.json` says which clips loop, which sound goes with each and when;
most clips have none, as the real animal is quiet there. Walks use Wilson's `step_*` banks of the ground they are
on (`steps`), and `_moods` names the monkey's and the boar's calls per feeling. **Nothing in the game creates or plays these yet**: that needs content and code, outside this asset batch.

Limits: the snake's coil is one mesh, so it sways and does not slither; the hermit's home does not collide with
anything; loop modes have to be set in the engine. Each clip keeps only what it moves once imported: the editor's
default import handles that, but loading with `GLTFDocument.generate_scene` needs `remove_immutable_tracks` off,
or a joint one clip leaves alone drops to zero in it. The sounds are the `critter_*` banks in the private
audio repository, beside Wilson's `step_*` and `crab_snip`.

| asset | clips | largest lift to keep feet out of the ground (m) | child nodes |
|---|---|---|---|
"""

if __name__ == "__main__":
    main()
