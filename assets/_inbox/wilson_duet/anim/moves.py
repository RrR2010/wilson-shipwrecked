"""Second animation batch: the gestures of section 12.3 of the interaction rules design, getting up, and variations.

Added by ``animate_wilson.clips`` on top of the first batch, with the same pose solver.

How it works and how it was kept compact (step by step):
1. every clip is a list of ``(normalised time, easing, pose)`` keys; a pose only states what differs from standing;
2. hands are given on the chest (``cL``/``cR``), on the head (``at_head``) or in the world, mirrored by ``both``;
3. a foot that changes place gets a lifted key in between, so no step drags along the sand;
4. a variation ``<clip>_b``/``_c`` starts and ends on the pose of ``<clip>``, with the same length and contact
   instant, so the engine may pick any of them at random without touching the timing.
"""
from __future__ import annotations

from typing import Callable

from animate_wilson import ANKLE, BALL, SIDES, Clip, Pose, Rig, V, arms, lying, rot, sitting, stand, vec, wave

Key = tuple[float, str, Pose]
Adder = Callable[..., None]
LEGS: dict[str, V] = {"kneeL": vec(0.35, -1, 0), "kneeR": vec(-0.35, -1, 0)}


def both(x: float, y: float, z: float, curl: float = 12.0, elbow: tuple[float, float, float] = (1, 0.3, -0.5),
         aim: tuple[float, float, float] | None = None, palm: tuple[float, float, float] | None = None, **over: object) -> Pose:
    """Mirrored arms (wrists chest relative), optionally with finger direction and palm normal."""
    pose = arms(x, y, z, curl, elbow, **over)
    for k, _, s in SIDES:
        for key, value in (("hdir", aim), ("palm", palm)):
            if value:
                pose[key + k] = vec(s * value[0], value[1], value[2])
    return pose


def at_head(rig: Rig, pose: Pose, k: str, point: V) -> Pose:
    """Copy of ``pose`` with hand ``k`` at a point that travels with the head."""
    out = dict(pose)
    out.pop("c" + k, None)
    out["hand" + k] = rig.on_head(out, point)
    return out


def chest_hand(rig: Rig, pose: Pose, **hands: object) -> Pose:
    """Copy of ``pose`` with entries replaced; ``cL``/``cR`` wrists are resolved on the chest of the result."""
    out = {**pose, **hands}
    for k, _, _ in SIDES:
        if "c" + k in out:
            out["hand" + k] = rig.chest(out, out.pop("c" + k))
    return out


def heel_up(k: str, x: float, y: float, deg: float) -> Pose:
    """Foot ``k`` on its toes: the ankle turns about the toe joint, so the toes stay flat where they are."""
    pivot = BALL - ANKLE
    ankle = vec(x, y, ANKLE.z) + vec(0, pivot.y, pivot.z) + rot(pitch=deg) @ vec(0, -pivot.y, -pivot.z)
    return {"foot" + k: ankle, "pitch" + k: -deg, "toe" + k: 0.0}


def reactions(rig: Rig, one: Adder) -> None:
    """Shrug, laughs, blow on the head, tumble, embarrassment and relief."""
    # ---- shrug ("ue?"): dip, shoulders to the ears, palms up, head on one side, one small bounce.
    dip = stand(hips=vec(0, 0, -0.045), spine=vec(9, 0, 0), head=vec(9, 0, 0), shL=-7.0, shR=-7.0)
    up = both(0.39, -0.24, 0.89, 4, (0.1, 0.6, -1), aim=(0.75, -0.65, 0.05), palm=(0, 0, 1), hips=vec(0, 0.02, -0.01),
              spine=vec(-5, 0, 3), head=vec(-5, 8, 19), shL=32.0, shR=32.0)
    ask = chest_hand(rig, up, head=vec(-2, 10, 25), shL=17.0, shR=17.0, cL=vec(0.42, -0.22, 0.86), cR=vec(-0.42, -0.22, 0.86))
    again = chest_hand(rig, up, head=vec(-6, 6, 22), cL=vec(0.40, -0.25, 0.91), cR=vec(-0.40, -0.25, 0.91))
    one("shrug", 2.0, [(0, "smooth", stand()), (0.12, "smooth", dip), (0.32, "over", up), (0.50, "smooth", ask),
                       (0.64, "over", again), (0.76, "smooth", dict(again)), (1.0, "smooth", stand())],
        shown=(0, 0.12, 0.32, 0.5, 0.64, 0.88))
    # shrug_b: scratches the top of his head while the other palm asks.
    think = chest_hand(rig, stand(spine=vec(2, -6, -4), head=vec(6, -12, -16), shR=10.0, shL=16.0,
                                  elbL=vec(1, 0.2, 0), elbR=vec(-0.5, 0.4, -1), hdirR=vec(-0.8, -0.6, 0), palmR=vec(0, 0, 1),
                                  curlR=4.0, curlL=35.0, hdirL=vec(-1, 0, 0.3)), cR=vec(-0.45, -0.18, 0.90))
    scratch = [at_head(rig, think, "L", vec(0.31 + 0.012 * d, 0.0, 1.66 + 0.035 * d)) for d in (1, -1)]
    one("shrug_b", 2.0, [(0, "smooth", stand()), (0.12, "smooth", dip), (0.32, "over", scratch[0]), (0.42, "smooth", scratch[1]),
                         (0.52, "smooth", scratch[0]), (0.62, "smooth", scratch[1]), (0.74, "smooth", scratch[0]),
                         (1.0, "smooth", stand())], shown=(0, 0.12, 0.32, 0.5, 0.64, 0.88))

    # ---- laughs: hands on the belly, "ha ha" as fast back and forth of chest, shoulders and head.
    belly = dict(aim=(-1, -0.15, -0.1), palm=(0, 1, 0), curl=18, elbow=(1, 0.3, -0.2))

    def ha(back: float, open_: float, bend: float = 0.0) -> Pose:
        """One half of a laughing beat: ``back`` throws the head back, ``open_`` raises the shoulders."""
        return both(0.11, -0.19, 0.87, hips=vec(0, 0.02, -0.03 - 0.035 * (1 - open_) - bend * 0.002), spine=vec(bend - back * 0.5, 0, 0),
                    head=vec(-back + bend * 0.4, 0, 6 * open_), shL=15.0 * open_, shR=15.0 * open_, **belly, **LEGS)

    short = [(0.22 + 0.095 * i, "smooth", ha(20, 1) if i % 2 == 0 else ha(5, 0)) for i in range(6)]
    one("laugh_short", 2.0, [(0, "smooth", stand()), (0.10, "smooth", ha(-6, 1, 6)), *short, (0.82, "smooth", ha(2, 0, 8)),
                             (1.0, "smooth", stand())], shown=(0, 0.1, 0.22, 0.32, 0.6, 0.82))
    head_back = [(0.13 + 0.052 * i, "smooth", ha(24, 1) if i % 2 == 0 else ha(10, 0)) for i in range(5)]
    doubled = [(0.45 + 0.05 * i, "smooth", ha(8, 0, 40) if i % 2 == 0 else ha(-4, 1, 30)) for i in range(3)]
    knee = chest_hand(rig, ha(2, 0, 38), hips=vec(0, 0.05, -0.17), handR=vec(-0.13, -0.24, 0.50), hdirR=vec(0.2, -0.3, -1),
                      palmR=vec(0, 0.3, -1), elbR=vec(-1, 0.2, 0.2), curlR=0.0)
    knee_up = chest_hand(rig, knee, handR=vec(-0.30, -0.28, 0.80))
    eye = at_head(rig, stand(spine=vec(-2, 0, 0), head=vec(4, -8, 10), elbR=vec(-1, 0.1, -0.8), hdirR=vec(0.6, 0.2, 0.8),
                             curlR=45.0, handL=vec(0.21, -0.08, 0.72)), "R", vec(-0.16, -0.30, 1.40))
    wipe = at_head(rig, eye, "R", vec(-0.27, -0.27, 1.42))
    one("laugh_long", 3.5, [(0, "smooth", stand()), (0.07, "smooth", ha(-6, 1, 6)), *head_back, (0.40, "smooth", ha(0, 1, 20)),
                            *doubled, (0.59, "smooth", knee_up), (0.63, "in", knee), (0.67, "out", knee_up), (0.71, "in", knee),
                            (0.80, "smooth", eye), (0.85, "smooth", wipe), (0.90, "smooth", eye), (1.0, "smooth", stand())],
        shown=(0, 0.13, 0.45, 0.63, 0.8, 0.93))

    # ---- hit_head: the blow drives him down at once, then both hands hold the top of the head and one rubs it.
    crunch = both(0.30, -0.12, 1.00, 0, (1, 0.2, -0.2), hips=vec(0, 0.03, -0.16), spine=vec(15, 0, 0), head=vec(34, 0, 0),
                  shL=24.0, shR=24.0, **LEGS)

    def hold(x: float, y: float, roll: float, bend: float = 14.0, left: bool = True) -> Pose:
        """Hand(s) on the sore spot, offset (x, y) along the scalp."""
        pose = stand(hips=vec(-0.02 * roll / 12, 0.02, -0.07), spine=vec(bend, 0, -roll * 0.3), head=vec(12, 0, roll), shL=14.0, shR=14.0,
                     elbL=vec(1, -0.1, 0), elbR=vec(-1, -0.1, 0), hdirL=vec(-1, 0, 0.45), hdirR=vec(1, 0, 0.45),
                     curlL=20.0, curlR=20.0, **LEGS)
        pose = at_head(rig, pose, "R", vec(-0.25 + x, -0.04 + y, 1.66))
        return at_head(rig, pose, "L", vec(0.25 + x, -0.04 + y, 1.66)) if left else dict(pose, handL=vec(0.24, -0.06, 0.66))

    one("hit_head", 2.0, [(0, "smooth", stand()), (0.07, "in", crunch), (0.15, "out", dict(crunch, hips=vec(0, 0.02, -0.08), head=vec(14, 0, 8))),
                          (0.28, "over", hold(0, 0, -12, 22)), (0.40, "smooth", hold(0, 0, 13)), (0.52, "smooth", hold(0.04, 0.02, -9, left=False)),
                          (0.60, "smooth", hold(-0.03, -0.03, -6, left=False)), (0.68, "smooth", hold(0.04, 0.02, -9, left=False)),
                          (0.77, "smooth", stand(spine=vec(6, 0, 0), head=vec(8, 24, -6))), (0.85, "smooth", stand(head=vec(4, -20, 6))),
                          (1.0, "smooth", stand())], shown=(0, 0.07, 0.28, 0.4, 0.6, 0.77))

    # ---- tumble: the right foot shoots out, he lands seated, shakes his head and gets up.
    flail = both(0.52, -0.05, 1.30, 0, (0.4, 0.5, -1), hips=vec(0, 0.05, -0.02), hrot=vec(-14, 0, 6), spine=vec(-14, 0, 6),
                 head=vec(10, 0, -10), shL=18.0, shR=18.0, footL=vec(0.10, 0.02, 0.085), footR=vec(-0.10, -0.33, 0.30),
                 pitchR=25.0, toeR=25.0, **LEGS)
    air = both(0.50, -0.22, 1.22, 0, (0.5, 0.4, -1), hips=vec(0, 0.09, -0.27), hrot=vec(-24, 0, -4), spine=vec(-6, 0, -4),
               head=vec(16, 0, 8), shL=16.0, shR=16.0, footL=vec(0.17, -0.38, 0.30), footR=vec(-0.14, -0.43, 0.42),
               pitchL=30.0, pitchR=40.0, kneeL=vec(0.3, -0.3, 1), kneeR=vec(-0.2, -0.3, 1))
    land = dict(sitting(24, 18, drop=-0.01), footL=vec(0.19, -0.43, 0.12), footR=vec(-0.14, -0.46, 0.14))
    bounce = dict(sitting(2, -12, drop=0.055), footL=vec(0.19, -0.42, 0.19), footR=vec(-0.14, -0.45, 0.22))
    dazed = [sitting(12, 6, yaw) for yaw in (26, -24, 8)]
    gather = stand(hips=vec(0, 0.14, -0.40), hrot=vec(18, 0, 0), spine=vec(34, 0, 0), head=vec(-26, 0, 0), handL=vec(0.24, -0.26, 0.40),
                   handR=vec(-0.24, -0.26, 0.40), footL=vec(0.13, -0.03, 0.081), footR=vec(-0.13, -0.03, 0.081), **LEGS)
    tuck = dict(sitting(34, -12, drop=0.10), footL=vec(0.16, -0.20, 0.15), footR=vec(-0.13, -0.18, 0.16))
    one("tumble", 2.0, [(0, "smooth", stand()), (0.09, "out", flail), (0.18, "linear", air), (0.28, "in", land), (0.35, "out", bounce),
                        (0.42, "in", sitting(14, 8)), (0.49, "smooth", dazed[0]), (0.55, "smooth", dazed[1]), (0.60, "smooth", dazed[2]),
                        (0.69, "smooth", tuck), (0.79, "smooth", gather), (0.92, "over", stand(spine=vec(-5, 0, 0), head=vec(-4, 0, 0))),
                        (1.0, "smooth", stand())], shown=(0, 0.1, 0.19, 0.29, 0.52, 0.79))

    # ---- embarrassed: who saw that? looks both ways, then scratches the back of his neck and scuffs a toe.
    peek = stand(spine=vec(8, 0, 0), head=vec(10, 34, -5), shL=16.0, shR=16.0, cL=vec(0.17, -0.12, 0.74), cR=vec(-0.17, -0.12, 0.74))
    peek = chest_hand(rig, peek)
    other = chest_hand(rig, peek, head=vec(10, -34, 5), cL=vec(0.17, -0.12, 0.74), cR=vec(-0.17, -0.12, 0.74))

    def neck(d: float, look: float) -> Pose:
        """Right hand at the nape, left hand behind the back, toe scuffing the sand."""
        pose = stand(hips=vec(0.03, 0, -0.02), spine=vec(7, -5, 4), head=vec(16, look, 13), shR=14.0, shL=4.0,
                     elbR=vec(-1, -0.2, -0.1), hdirR=vec(0.9, 0.4, -0.2), curlR=28.0,
                     **heel_up("R", -0.081, 0.004, 30.0 + 4.0 * d))
        pose = chest_hand(rig, pose, cL=vec(0.08, 0.14, 0.78))
        return at_head(rig, pose, "R", vec(-0.15, 0.20 + 0.015 * d, 1.30 + 0.035 * d))

    swing = chest_hand(rig, other, cR=vec(-0.48, 0.02, 1.12), head=vec(13, -12, 8), elbR=vec(-1, -0.2, 0.2))
    one("embarrassed", 2.0, [(0, "smooth", stand()), (0.14, "smooth", peek), (0.24, "smooth", dict(peek)), (0.34, "smooth", other),
                             (0.41, "smooth", swing), (0.48, "over", neck(1, 10)), (0.56, "smooth", neck(-1, 6)), (0.64, "smooth", neck(1, -4)),
                             (0.72, "smooth", neck(-1, -18)), (0.82, "smooth", neck(1, 12)), (1.0, "smooth", stand())],
        shown=(0, 0.16, 0.34, 0.5, 0.72, 0.88))

    # ---- relief: fills the chest, lets everything drop, wipes his forehead.
    full = both(0.30, -0.02, 0.68, 30, hips=vec(0, 0, 0.008), spine=vec(-11, 0, 0), head=vec(-15, 0, 0), shL=22.0, shR=22.0)
    drop = both(0.20, -0.10, 0.54, 4, hips=vec(0, 0.03, -0.10), spine=vec(22, 0, 0), head=vec(22, 0, 0), shL=-13.0, shR=-13.0, **LEGS)
    brow = at_head(rig, stand(spine=vec(3, 0, 0), head=vec(-4, -4, 4), elbR=vec(-1, -0.1, -0.3), hdirR=vec(1, 0, 0.1),
                              curlR=8.0, shL=-4.0), "R", vec(-0.24, -0.27, 1.60))
    swept = at_head(rig, brow, "R", vec(0.04, -0.31, 1.61))
    one("relief", 2.0, [(0, "smooth", stand()), (0.22, "smooth", full), (0.33, "smooth", dict(full)), (0.50, "in", drop),
                        (0.58, "out", dict(drop, hips=vec(0, 0.02, -0.075))), (0.70, "smooth", brow), (0.82, "smooth", swept),
                        (1.0, "smooth", stand())], shown=(0, 0.22, 0.5, 0.58, 0.7, 0.82))


def actions(rig: Rig, one: Adder, add: Adder) -> None:
    """Throw, sniff, touch, slam and dance."""
    # ---- throw: wind up on the back leg, step in, let go at 0.5 s, follow through across the body.
    hold = stand(curlR=55.0, handR=vec(-0.20, -0.22, 0.84), elbR=vec(-1, 0.6, -0.4), hdirR=vec(0.2, -1, 0.1))
    wind = stand(hips=vec(-0.05, 0.06, -0.05), hrot=vec(-6, -22, 0), spine=vec(-14, -30, 0), head=vec(4, 44, 0), shR=16.0,
                 curlR=55.0, handR=vec(-0.40, 0.27, 1.34), elbR=vec(-1, 0.3, -0.5), hdirR=vec(0, 0.3, 1),
                 handL=vec(0.20, -0.44, 1.10), elbL=vec(1, 0.3, -0.6), curlL=6.0, footL=vec(0.10, -0.08, 0.16), pitchL=14.0, **LEGS)
    plant = dict(wind, footL=vec(0.12, -0.19, 0.081), pitchL=0.0, hips=vec(-0.03, 0.0, -0.07), handR=vec(-0.42, 0.20, 1.42))
    release = stand(hips=vec(0.02, -0.09, -0.08), hrot=vec(8, 12, 0), spine=vec(14, 20, 0), head=vec(-14, -24, 0), shR=20.0,
                    curlR=-4.0, handR=vec(-0.14, -0.55, 1.34), elbR=vec(-1, 0.3, -0.3), hdirR=vec(0, -1, 0.15),
                    handL=vec(0.34, 0.12, 0.82), footL=vec(0.12, -0.19, 0.081), **heel_up("R", -0.081, 0.004, 20.0), **LEGS)
    through = dict(release, hips=vec(0.03, -0.10, -0.12), spine=vec(30, 30, 0), head=vec(-24, -30, 0), handR=vec(0.13, -0.34, 0.66),
                   hdirR=vec(0.6, -0.5, -0.6), shR=4.0, **heel_up("R", -0.081, 0.004, 32.0))
    back = stand(hips=vec(0, -0.03, -0.03), footL=vec(0.11, -0.09, 0.14), head=vec(-4, -6, 0))
    one("throw", 1.0, [(0, "smooth", hold), (0.22, "smooth", wind), (0.36, "smooth", plant), (0.50, "in", release),
                       (0.64, "out", through), (0.82, "smooth", back), (1.0, "smooth", stand())], shown=(0, 0.22, 0.36, 0.5, 0.64, 0.82))

    # ---- sniff: leans in, wafts with the right hand, three quick pulls of the nose, then weighs the smell.
    def smell(dip: float, waft: float) -> Pose:
        """Bent towards the thing; ``dip`` pushes the nose down, ``waft`` brings the hand in."""
        pose = stand(hips=vec(0, 0.09, -0.07), hrot=vec(12, 0, 0), spine=vec(22 + dip * 0.4, 0, 0), head=vec(-12 + dip, 0, 4),
                     handL=vec(0.27, 0.10, 0.74), elbL=vec(1, 0.4, 0), elbR=vec(-1, 0.3, -0.4), hdirR=vec(0.4, -0.7, 0.4),
                     palmR=vec(1, 0.4, 0.3), curlR=6.0, **LEGS)
        return chest_hand(rig, pose, cR=vec(-0.17 + 0.07 * waft, -0.42 + 0.10 * waft, 0.97 + 0.07 * waft))

    ponder = stand(spine=vec(-5, 0, 0), head=vec(-14, 10, -12), handL=vec(0.27, 0.04, 0.70))
    one("sniff", 1.5, [(0, "smooth", stand()), (0.22, "smooth", smell(0, 0)), (0.34, "out", smell(11, 1)), (0.42, "smooth", smell(-2, 0.4)),
                       (0.50, "out", smell(12, 1)), (0.58, "smooth", smell(-2, 0.4)), (0.66, "out", smell(13, 1)),
                       (0.82, "over", ponder), (1.0, "smooth", stand())], shown=(0, 0.22, 0.34, 0.5, 0.66, 0.82))

    # ---- touch: hesitates, pokes at 0.5 s, pulls back, dares a second dab.
    def poke(reach: float, curl: float = 8.0) -> Pose:
        """Right hand ``reach`` (0..1) of the way out, body following."""
        return stand(hips=vec(0, 0.07 * reach, -0.10 * reach), hrot=vec(10 * reach, 6 * reach, 0), spine=vec(30 * reach, 10 * reach, 0),
                     head=vec(-20 * reach, -8 * reach, 6 * reach), handR=vec(-0.20 + 0.10 * reach, -0.16 - 0.30 * reach, 0.83 - 0.12 * reach),
                     elbR=vec(-1, 0.5, -0.2), hdirR=vec(0.15, -1, -0.25), curlR=curl, handL=vec(0.28, 0.02 + 0.10 * reach, 0.66), **LEGS)

    one("touch", 1.0, [(0, "smooth", stand()), (0.22, "smooth", poke(0.1, 40)), (0.50, "in", poke(1.0)), (0.62, "out", poke(0.45, 40)),
                       (0.74, "in", poke(0.9)), (1.0, "smooth", stand())], shown=(0, 0.22, 0.38, 0.5, 0.62, 0.74))

    # ---- slam: thing overhead in both hands, on his toes, then bangs it on the ground (contact 1.0 s) and checks it.
    grip = dict(curlL=50.0, curlR=50.0)
    hug = both(0.16, -0.30, 0.88, 50, aim=(-0.4, -1, 0), palm=(-1, 0, 0), spine=vec(4, 0, 0), head=vec(8, 0, 0))
    high = stand(hips=vec(0, 0.02, 0.012), spine=vec(-19, 0, 0), head=vec(-14, 0, 0), shL=24.0, shR=24.0,
                 **heel_up("L", 0.081, 0.004, 24.0), **heel_up("R", -0.081, 0.004, 24.0), handL=vec(0.22, 0.10, 1.57), handR=vec(-0.22, 0.10, 1.57),
                 elbL=vec(1, -0.3, 0), elbR=vec(-1, -0.3, 0), hdirL=vec(-0.4, 0.3, 1), hdirR=vec(0.4, 0.3, 1), **grip)
    smash = stand(hips=vec(0, 0.14, -0.31), hrot=vec(26, 0, 0), spine=vec(50, 0, 0), head=vec(-34, 0, 0), handL=vec(0.13, -0.47, 0.13),
                  handR=vec(-0.13, -0.47, 0.13), elbL=vec(1, 0.2, 0.3), elbR=vec(-1, 0.2, 0.3), hdirL=vec(-0.3, -1, -0.4),
                  hdirR=vec(0.3, -1, -0.4), palmL=vec(-1, 0, 0), palmR=vec(1, 0, 0), **grip, **LEGS)
    rebound = dict(smash, handL=vec(0.14, -0.45, 0.40), handR=vec(-0.14, -0.45, 0.40), spine=vec(36, 0, 0), hips=vec(0, 0.11, -0.23))
    check = dict(rebound, head=vec(-18, 18, 14), handL=vec(0.17, -0.42, 0.55), handR=vec(-0.17, -0.42, 0.55))
    one("slam", 2.0, [(0, "smooth", stand()), (0.14, "smooth", hug), (0.32, "smooth", high), (0.40, "smooth", dict(high, spine=vec(-23, 0, 0))),
                      (0.50, "in", smash), (0.57, "out", rebound), (0.63, "in", dict(smash)), (0.70, "out", rebound),
                      (0.82, "smooth", check), (1.0, "smooth", stand())], shown=(0, 0.14, 0.4, 0.5, 0.57, 0.82))

    # ---- dance (loop): four beats; hips swing, the arms pump in turn and the free heel lifts.
    def dance(t: float) -> Pose:
        """Pose at normalised time ``t``."""
        side, beat = wave(t, 2), abs(wave(t, 4))
        pose = stand(hips=vec(0.095 * side, 0, -0.11 + 0.085 * beat), hrot=vec(0, 20 * wave(t, 1), -12 * side),
                     spine=vec(-4 + 9 * beat, -34 * wave(t, 1), 20 * side), head=vec(-8 + 10 * beat, 14 * wave(t, 1, 0.1), -12 * wave(t, 2, 0.1)),
                     shL=10.0 + 10 * side, shR=10.0 - 10 * side, **LEGS)
        for k, _, s in SIDES:
            high_ = max(0.0, s * side)
            lift = max(0.0, -s * side)
            pose["hand" + k] = rig.chest(pose, vec(s * (0.30 + 0.18 * high_), -0.24 + 0.12 * high_ + 0.06 * beat, 0.82 + 0.76 * high_ + 0.06 * beat))
            pose.update({"elb" + k: vec(s, 0.3, -0.6), "curl" + k: 45.0, "foot" + k: vec(s * 0.11, 0.0, 0.081 + 0.15 * lift),
                         "pitch" + k: -34.0 * lift})
        return pose

    add("dance", 2.0, dance, True, (0, 0.125, 0.25, 0.5, 0.625, 0.75))


def rises(rig: Rig, one: Adder) -> None:
    """Getting up: from sitting (``stand_up``) and from sleep (``get_up``), authored instead of rewinding."""
    seat = sitting(9, 0)
    lean = dict(sitting(32, -8), handL=vec(0.27, 0.22, 0.09), handR=vec(-0.27, 0.22, 0.09))
    draw = dict(lean, hips=vec(0, 0.12, -0.56), footL=vec(0.17, -0.22, 0.17), footR=vec(-0.14, -0.26, 0.17),
                kneeL=vec(0.4, -0.6, 1), kneeR=vec(-0.3, -0.6, 1))
    feet = dict(footL=vec(0.13, -0.03, 0.081), footR=vec(-0.13, -0.03, 0.081))
    push = stand(hips=vec(0, 0.15, -0.44), hrot=vec(10, 0, 0), spine=vec(36, 0, 0), head=vec(-26, 0, 0), handL=vec(0.27, 0.30, 0.20),
                 handR=vec(-0.27, 0.30, 0.20), elbL=vec(0.3, 1, 0.2), elbR=vec(-0.3, 1, 0.2), hdirL=vec(0.8, 0.5, 0),
                 hdirR=vec(-0.8, 0.5, 0), palmL=vec(0, 0, -1), palmR=vec(0, 0, -1), **feet, **LEGS)
    butt = stand(hips=vec(0, 0.13, -0.22), hrot=vec(38, 0, 0), spine=vec(34, 0, 0), head=vec(-42, 0, 0), handL=vec(0.16, -0.20, 0.45),
                 handR=vec(-0.16, -0.20, 0.45), **feet, **LEGS)
    knees = stand(hips=vec(0, 0.08, -0.13), hrot=vec(16, 0, 0), spine=vec(26, 0, 0), head=vec(-18, 0, 0), handL=vec(0.13, -0.11, 0.48),
                  handR=vec(-0.13, -0.11, 0.48), hdirL=vec(-0.3, -0.4, -1), hdirR=vec(0.3, -0.4, -1), **feet, **LEGS)
    tall = stand(hips=vec(0, -0.01, 0.0), spine=vec(-12, 0, 0), head=vec(-12, 0, 0), shL=10.0, shR=10.0, handL=vec(0.30, 0.10, 0.66),
                 handR=vec(-0.30, 0.10, 0.66), **feet)
    dust = [stand(hips=vec(0, 0.01, -0.03), spine=vec(10, 0, 0), head=vec(10, 0, 0), handL=vec(0.20, 0.16 + d, 0.70),
                  handR=vec(-0.20, 0.16 - d, 0.70), curlL=0.0, curlR=0.0, **feet) for d in (0.05, -0.05)]
    narrow = stand(footL=vec(0.10, -0.01, 0.12), footR=vec(-0.081, 0.004, 0.081))
    one("stand_up", 1.5, [(0, "smooth", seat), (0.16, "smooth", lean), (0.30, "smooth", draw), (0.42, "smooth", push),
                          (0.54, "smooth", butt), (0.66, "smooth", knees), (0.78, "over", tall), (0.85, "smooth", dust[0]),
                          (0.90, "smooth", dust[1]), (0.95, "smooth", narrow), (1.0, "smooth", stand())],
        shown=(0, 0.16, 0.42, 0.54, 0.66, 0.78))

    # ---- get_up: wakes, stretches on his back, sits up heavy, yawns, rubs his eyes and clambers to his feet.
    bed = lying(rig)
    stretch = dict(bed, handL=vec(0.34, 0.80, 0.13), handR=vec(-0.34, 0.80, 0.13), elbL=vec(1, 0, 0.2), elbR=vec(-1, 0, 0.2),
                   hdirL=vec(0.2, 1, 0.15), hdirR=vec(-0.2, 1, 0.15), spine=vec(2, 0, 0), head=vec(17, 0, 0), curlL=45.0, curlR=45.0,
                   footL=vec(0.13, -0.49, 0.085), footR=vec(-0.13, -0.48, 0.085), pitchL=40.0, pitchR=40.0)
    wide = dict(bed, handL=vec(0.60, 0.40, 0.20), handR=vec(-0.60, 0.40, 0.20), elbL=vec(1, 0, 0.6), elbR=vec(-1, 0, 0.6),
                hdirL=vec(1, 0.3, 0), hdirR=vec(-1, 0.3, 0), palmL=vec(0, 0, -1), palmR=vec(0, 0, -1))
    loose = dict(sitting(20, 8, -2), hdirL=vec(0, 0, 0), hdirR=vec(0, 0, 0), palmL=vec(0, 0, 0), palmR=vec(0, 0, 0),
                 handL=vec(0.30, -0.10, 0.26), handR=vec(-0.30, -0.10, 0.26))
    crunch = dict(sitting(-6, 24), hips=vec(0, 0.11, -0.60), hrot=vec(-44, 0, 0), handL=vec(0.28, 0.46, 0.06), handR=vec(-0.28, 0.46, 0.06))
    groggy = dict(sitting(24, 24, 6), hdirL=vec(0.8, 0.5, 0), hdirR=vec(-0.8, 0.5, 0))
    yawn = both(0.48, -0.02, 1.48, 40, (1, 0.3, -0.2), **{k: seat[k] for k in ("hips", "hrot", "footL", "footR", "kneeL", "kneeR",
                "pitchL", "pitchR", "toeL", "toeR", "fyawL", "fyawR")}, spine=vec(-6, 0, 0), head=vec(-22, 0, 0), shL=20.0, shR=20.0)
    yawn = chest_hand(rig, yawn)
    rub = [at_head(rig, dict(sitting(14, 10, -4), elbR=vec(-1, -0.4, -0.5), hdirR=vec(0.5, 0.2, 0.9), palmR=vec(0, 0, 0), curlR=60.0),
                   "R", vec(-0.19 + d, -0.30, 1.40)) for d in (0.03, -0.03)]
    # Half way between the planted hands and the yawn: without it the arms cross a quarter turn in one frame.
    spread_ = chest_hand(rig, dict(groggy, hdirL=vec(0, 0, 0), hdirR=vec(0, 0, 0), palmL=vec(0, 0, 0), palmR=vec(0, 0, 0)),
                         cL=vec(0.55, -0.12, 0.90), cR=vec(-0.55, -0.12, 0.90))
    one("get_up", 3.5, [(0, "smooth", bed), (0.08, "smooth", dict(bed, head=vec(14, -10, 0))), (0.13, "smooth", wide), (0.18, "smooth", stretch),
                        (0.25, "smooth", dict(stretch)), (0.29, "smooth", dict(wide)), (0.34, "smooth", crunch), (0.42, "out", groggy), (0.47, "smooth", spread_), (0.53, "smooth", yawn),
                        (0.575, "smooth", dict(yawn)), (0.61, "smooth", spread_),
                        (0.645, "smooth", rub[0]), (0.667, "smooth", rub[1]), (0.69, "smooth", rub[0]),
                        (0.715, "smooth", loose), (0.74, "smooth", lean), (0.78, "smooth", draw), (0.82, "smooth", push), (0.86, "smooth", butt),
                        (0.90, "smooth", knees), (0.95, "over", tall), (1.0, "smooth", stand())],
        shown=(0, 0.18, 0.43, 0.52, 0.66, 0.86))


def variations(rig: Rig, out: dict[str, tuple[float, bool, Clip, tuple[float, ...]]], one: Adder) -> None:
    """Alternatives for what plays most: standing, sitting, looking, eating, drinking and shaking."""
    def around(name: str, variant: str, keys: list[Key], shown: tuple[float, ...]) -> None:
        """Register ``variant`` of clip ``name``: same length, and both ends exactly on its first pose."""
        seconds, _, base, _ = out[name]
        start = base(0.0)
        one(variant, seconds, [(0, "smooth", dict(start)), *keys, (1.0, "smooth", dict(start))], shown=shown)

    # idle_neutral_b: looks far with a hand as a visor, then scratches his belly.
    visor = at_head(rig, stand(spine=vec(-3, 16, 0), head=vec(-4, 26, 0), elbR=vec(-1, -0.2, 0), hdirR=vec(1, -0.25, 0.15),
                               palmR=vec(0, 0, -1), curlR=0.0, shR=10.0), "R", vec(-0.24, -0.24, 1.66))
    scan = at_head(rig, dict(visor, spine=vec(-3, -18, 0), head=vec(-4, -30, 0)), "R", vec(-0.24, -0.24, 1.66))
    itch = [chest_hand(rig, stand(spine=vec(-4, 0, 3), head=vec(12, 6, 4), elbL=vec(1, 0.4, -0.2), hdirL=vec(-1, -0.1, 0.1),
                                  curlL=35.0), cL=vec(0.09, -0.19, 0.84 + d)) for d in (0.05, -0.02)]
    around("idle_neutral", "idle_neutral_b", [(0.14, "over", visor), (0.28, "smooth", dict(visor)), (0.44, "smooth", scan),
           (0.54, "smooth", dict(scan)), (0.64, "smooth", itch[0]), (0.69, "smooth", itch[1]), (0.74, "smooth", itch[0]),
           (0.79, "smooth", itch[1]), (0.84, "smooth", itch[0])], (0, 0.14, 0.44, 0.64, 0.74, 0.9))
    # idle_neutral_c: a whole body stretch and yawn.
    up = chest_hand(rig, stand(hips=vec(0, 0, 0.006), spine=vec(-14, 0, 0), head=vec(-24, 0, 0), shL=22.0, shR=22.0,
                               elbL=vec(1, 0.2, 0), elbR=vec(-1, 0.2, 0), curlL=50.0, curlR=50.0),
                    cL=vec(0.34, 0.02, 1.54), cR=vec(-0.34, 0.02, 1.54))
    left, right = (dict(up, spine=vec(-10, 0, 17 * d), head=vec(-16, 0, 10 * d), hips=vec(-0.045 * d, 0, -0.012)) for d in (1, -1))
    for side_pose in (left, right):
        side_pose.update(chest_hand(rig, side_pose, cL=vec(0.34, 0.02, 1.54), cR=vec(-0.34, 0.02, 1.54)))
    slump = stand(hips=vec(0, 0.02, -0.06), spine=vec(14, 0, 0), head=vec(14, 0, 0), shL=-9.0, shR=-9.0, curlL=0.0, curlR=0.0)
    around("idle_neutral", "idle_neutral_c", [(0.24, "smooth", up), (0.40, "smooth", left), (0.56, "smooth", right),
           (0.66, "smooth", up), (0.80, "in", slump)], (0, 0.24, 0.4, 0.56, 0.8, 0.92))

    # sit_idle_b: watches something cross the sky, one hand shading the eyes.
    sky = dict(sitting(-8, -24, 24), elbR=vec(-1, -0.2, -0.1), hdirR=vec(1, -0.2, 0.2), palmR=vec(0, 0, -1))
    first = at_head(rig, sky, "R", vec(-0.24, -0.25, 1.66))
    then = at_head(rig, dict(sky, head=vec(-28, -22, 0), spine=vec(-8, -8, 0)), "R", vec(-0.24, -0.25, 1.66))
    aside = dict(sitting(2, -10, 12), handR=vec(-0.62, 0.02, 0.55), elbR=vec(-1, 0.3, -0.4), hdirR=vec(-1, -0.2, 0),
                 palmR=vec(0, 0, -1))
    around("sit_idle", "sit_idle_b", [(0.10, "smooth", aside), (0.20, "over", first), (0.40, "smooth", dict(first)), (0.62, "smooth", then),
           (0.76, "smooth", dict(then)),
           (0.88, "smooth", dict(aside))], (0, 0.2, 0.4, 0.62, 0.76, 0.92))
    # sit_idle_c: pulls his knees up, hugs them and rocks.
    def rock(lean: float, nod: float) -> Pose:
        """Arms round the knees, leaning by ``lean``."""
        return dict(sitting(lean, nod), footL=vec(0.12, -0.20, 0.085), footR=vec(-0.12, -0.20, 0.085), pitchL=0.0, pitchR=0.0,
                    toeL=0.0, toeR=0.0, fyawL=8.0, fyawR=-8.0, kneeL=vec(0.15, -0.1, 1), kneeR=vec(-0.15, -0.1, 1),
                    handL=vec(0.06, -0.26, 0.34), handR=vec(-0.06, -0.26, 0.36), elbL=vec(1, 0, 0), elbR=vec(-1, 0, 0),
                    hdirL=vec(-1, -0.2, 0), hdirR=vec(1, -0.2, 0), palmL=vec(0, 1, 0), palmR=vec(0, 1, 0), curlL=30.0, curlR=30.0)

    lifted = dict(sitting(20, 4), footL=vec(0.16, -0.32, 0.16), footR=vec(-0.13, -0.33, 0.16), handL=vec(0.20, -0.02, 0.30),
                  handR=vec(-0.20, -0.02, 0.30), kneeL=vec(0.2, -0.2, 1), kneeR=vec(-0.2, -0.2, 1))
    around("sit_idle", "sit_idle_c", [(0.10, "smooth", lifted), (0.20, "smooth", rock(30, 4)), (0.36, "smooth", rock(20, -10)),
           (0.52, "smooth", rock(32, 8)), (0.68, "smooth", rock(20, -8)), (0.80, "smooth", rock(30, 4)), (0.90, "smooth", lifted)],
           (0, 0.1, 0.2, 0.36, 0.68, 0.9))

    # look_closer_b: hand on the chin, head from side to side, thinking it over.
    def chin(roll: float, lean: float) -> Pose:
        """Thinker's pose with the head tilted by ``roll``."""
        pose = stand(hips=vec(0.035 * roll / 14, 0.02, -0.04), spine=vec(lean, 0, -roll * 0.3), head=vec(8, -roll * 0.5, roll),
                     elbR=vec(-1, 0.1, -1), elbL=vec(1, 0.3, -0.3), hdirR=vec(0.6, -0.1, 0.8), hdirL=vec(-1, 0, 0), curlR=40.0, curlL=30.0)
        pose = chest_hand(rig, pose, cL=vec(0.02, -0.17, 0.83))
        return at_head(rig, pose, "R", vec(-0.11, -0.23, 1.18))

    aha = chest_hand(rig, stand(spine=vec(-6, 0, 0), head=vec(-14, 0, 0), elbR=vec(-1, 0.2, -0.8), hdirR=vec(0, -0.3, 1),
                                curlR=20.0), cR=vec(-0.30, -0.24, 1.22))
    around("look_closer", "look_closer_b", [(0.24, "over", chin(14, 8)), (0.44, "smooth", chin(14, 10)), (0.60, "smooth", chin(-14, 12)),
           (0.72, "smooth", chin(-12, 10)), (0.84, "over", aha)], (0, 0.24, 0.44, 0.6, 0.72, 0.84))

    # drink_b: one handed, the other on the hip; wipes his mouth and smacks his lips.
    def swig(tilt: float) -> Pose:
        """Right hand tips the cup at the mouth."""
        pose = stand(hips=vec(0.03, 0, -0.015), spine=vec(-tilt * 0.4, 0, 3), head=vec(-tilt, -6, 0), elbR=vec(-1, -0.2, -0.6),
                     elbL=vec(1, 0.5, 0), hdirR=vec(0.55, -0.55, 0.6), palmR=vec(1, 0.3, 0.35), curlR=30.0, handL=vec(0.19, 0.04, 0.76),
                     hdirL=vec(-0.4, -0.3, -1))
        return at_head(rig, pose, "R", vec(-0.13, -0.25, 1.17))

    ready = stand(spine=vec(4, 0, 0), head=vec(10, 0, 0), handR=vec(-0.18, -0.36, 0.90), elbR=vec(-1, 0.3, -0.5),
                  hdirR=vec(0.35, -0.9, 0.2), palmR=vec(1, 0, 0.3), curlR=30.0, handL=vec(0.19, 0.04, 0.76))
    lip = at_head(rig, stand(head=vec(0, -14, -4), elbR=vec(-1, 0, -0.5), hdirR=vec(1, 0, 0.1), curlR=8.0), "R", vec(-0.22, -0.27, 1.27))
    swipe = at_head(rig, dict(lip, head=vec(0, 14, 4)), "R", vec(0.08, -0.27, 1.27))
    around("drink", "drink_b", [(0.20, "smooth", ready), (0.38, "smooth", swig(6)), (0.50, "smooth", swig(24)), (0.66, "smooth", swig(32)),
           (0.74, "smooth", ready), (0.82, "smooth", lip), (0.89, "out", swipe)], (0, 0.2, 0.5, 0.66, 0.82, 0.89))

    # eat_b: food in both hands, one big bite on the beat and then squirrel nibbles.
    def nibble(nod: float, away: float) -> Pose:
        """Both hands at the mouth, ``away`` metres off it."""
        pose = stand(hips=vec(0, 0.02, -0.03), spine=vec(10, 0, 0), head=vec(nod, 0, 0), shL=8.0, shR=8.0, elbL=vec(1, 0, -0.8),
                     elbR=vec(-1, 0, -0.8), hdirL=vec(-0.6, -0.3, 0.7), hdirR=vec(0.6, -0.3, 0.7), palmL=vec(-1, 0.3, 0),
                     palmR=vec(1, 0.3, 0), curlL=40.0, curlR=40.0)
        for k, _, s in SIDES:
            pose = at_head(rig, pose, k, vec(s * (0.11 + away * 0.3), -0.26 - away, 1.14 - away * 0.5))
        return pose

    around("eat", "eat_b", [(0.24, "smooth", nibble(0, 0.12)), (0.42, "smooth", nibble(-10, 0.07)), (0.50, "in", nibble(14, 0.0)),
           (0.58, "out", nibble(-8, 0.08)), (0.64, "smooth", nibble(8, 0.01)), (0.69, "smooth", nibble(-2, 0.05)),
           (0.74, "smooth", nibble(9, 0.01)), (0.79, "smooth", nibble(-2, 0.05)), (0.85, "smooth", nibble(6, 0.09))],
           (0, 0.24, 0.42, 0.5, 0.64, 0.85))

    # shake_b: same grip as shake, but side to side with the hips swinging against the hands.
    def sway(dx: float, open_: float = 55.0) -> Pose:
        """Hands on the trunk, offset ``dx`` sideways."""
        return stand(hips=vec(-dx * 0.8, -0.02, -0.08), spine=vec(9, dx * 60, dx * 110), head=vec(-4, -dx * 70, -dx * 120),
                     handL=vec(0.17 + dx * 1.7, -0.40, 0.94 - abs(dx)), handR=vec(-0.17 + dx * 1.7, -0.40, 0.94 - abs(dx)),
                     elbL=vec(1, 0.3, -0.7), elbR=vec(-1, 0.3, -0.7), hdirL=vec(-0.25, -1, 0.1), hdirR=vec(0.25, -1, 0.1),
                     palmL=vec(-1, 0, 0), palmR=vec(1, 0, 0), curlL=open_, curlR=open_,
                     footL=vec(0.14, -0.02, 0.081), footR=vec(-0.14, 0.02, 0.081), **LEGS)

    swings = [(0.34 + 0.08 * i, "smooth", sway(0.062 * (-1) ** i)) for i in range(6)]
    around("shake", "shake_b", [(0.20, "smooth", sway(0, 0)), (0.28, "out", sway(0)), *swings, (0.83, "smooth", sway(0))],
           (0, 0.2, 0.34, 0.42, 0.58, 0.9))


def add_all(rig: Rig, out: dict[str, tuple[float, bool, Clip, tuple[float, ...]]], add: Adder, one: Adder) -> None:
    """Register the whole second batch in ``out`` (the table of the first one)."""
    reactions(rig, one)
    actions(rig, one, add)
    rises(rig, one)
    variations(rig, out, one)


NEW: tuple[str, ...] = ("shrug", "laugh_short", "laugh_long", "hit_head", "tumble", "embarrassed", "relief", "throw", "sniff",
                        "touch", "slam", "dance", "stand_up", "get_up")
VARIANTS: tuple[str, ...] = ("shrug_b", "idle_neutral_b", "idle_neutral_c", "sit_idle_b", "sit_idle_c", "look_closer_b",
                             "drink_b", "eat_b", "shake_b")
__all__ = ["add_all", "NEW", "VARIANTS"]
