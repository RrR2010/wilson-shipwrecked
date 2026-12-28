"""Third animation batch (side task 4.1): crab pinch, trip while carrying, hug, lean and crouch to observe.

Uses the pose solver of ``animate_wilson`` and the helpers of ``moves``; ``animate_wilson.clips`` adds these clips last.

How it works and how it was kept compact (step by step):
1. each clip is one call to ``one`` with ``(normalised time, easing, pose)`` keys; a pose states only what differs from standing;
2. symmetric arm poses come from ``moves.both``; one-sided ones mirror nothing and name ``handL``/``handR``;
3. repeated beats (hops, rocking, breathing) are list comprehensions over alternating signs instead of typed keys.
"""
from __future__ import annotations

from animate_wilson import Clip, Pose, Rig, stand, vec
from moves import LEGS, Adder, both, chest_hand, heel_up


def pinched(rig: Rig, one: Adder) -> None:
    """A crab pinches his right toe: yelps, hops on the left foot holding it, shakes it off and glares down."""
    yelp = both(0.52, -0.08, 1.28, 0, (0.4, 0.5, -1), hips=vec(0.05, 0.02, 0.01), spine=vec(-12, 0, -6), head=vec(-16, 0, 0),
                shL=20.0, shR=20.0, footR=vec(-0.11, -0.20, 0.42), pitchR=30.0, toeR=30.0, kneeR=vec(-0.4, -1, 0.4))

    def hold(hop: float) -> Pose:
        """Both hands on the lifted foot; ``hop`` is 1 in the air and 0 on the ground."""
        return stand(hips=vec(0.07, 0.05, -0.12 + 0.14 * hop), spine=vec(34 - 6 * hop, -12, -4), head=vec(-8, -14, 6), shL=8.0, shR=8.0,
                     footL=vec(0.07, 0.01, 0.081 + 0.09 * hop), pitchL=16.0 * hop, footR=vec(-0.06, -0.19, 0.42 + 0.08 * hop),
                     kneeR=vec(-1, -0.7, 0.2), pitchR=20.0, fyawR=30.0, handL=vec(-0.01, -0.27, 0.46 + 0.10 * hop),
                     handR=vec(-0.19, -0.24, 0.45 + 0.10 * hop), elbL=vec(1, 0.2, 0.2), elbR=vec(-1, 0.4, 0), curlL=45.0, curlR=45.0)

    hops = [(0.24 + 0.085 * i, "out" if i % 2 else "in", hold(i % 2)) for i in range(6)]
    wag = [(0.81 + 0.035 * i, "smooth", stand(hips=vec(0.06, 0.02, -0.03), spine=vec(6, 0, -5), head=vec(22, -10, 0), cL=vec(0.46, -0.10, 0.85),
                                               footR=vec(-0.14 - 0.07 * d, -0.22, 0.20), kneeR=vec(-0.3, -1, 0.2), pitchR=25.0))
           for i, d in enumerate((1, -1, 1))]
    glare = stand(spine=vec(12, 0, 0), head=vec(30, -16, 0), elbL=vec(1, 0.3, 0), elbR=vec(-1, 0.3, 0), cL=vec(0.19, 0.0, 0.66),
                  cR=vec(-0.19, 0.0, 0.66), curlL=50.0, curlR=50.0)
    one("pinched", 2.5, [(0, "smooth", stand()), (0.09, "out", yelp), *hops, (0.71, "smooth", hold(0)), *wag,
                         (0.93, "smooth", chest_hand(rig, glare)), (1.0, "smooth", stand())], shown=(0, 0.09, 0.325, 0.41, 0.76, 0.9))


def stumble_carry(rig: Rig, one: Adder) -> None:
    """Trips with a load in his arms, juggles it, saves it and hugs it to the chest; starts and ends carrying."""
    def load(y: float, z: float, x: float = 0.19, **over: object) -> Pose:
        """Hands at both sides of the load, chest relative."""
        return chest_hand(rig, both(x, y, z, 30, (1, 0.4, -0.5), aim=(-0.15, -1, 0.05), palm=(-1, 0, 0.2), **over))

    held = load(-0.33, 0.86, head=vec(6, 0, 0))
    snag = load(-0.36, 0.90, hips=vec(0, -0.10, -0.06), spine=vec(20, 0, 5), head=vec(-6, 0, 0),
                **heel_up("R", -0.081, 0.11, 46.0), **LEGS)
    pitch = load(-0.56, 1.10, 0.23, hips=vec(0.01, -0.20, -0.20), hrot=vec(24, 0, 4), spine=vec(30, 6, 8), head=vec(-34, 0, 0),
                 footL=vec(0.12, -0.30, 0.20), footR=vec(-0.09, 0.22, 0.22), pitchR=-55.0, **LEGS)
    catch = load(-0.42, 0.72, 0.21, hips=vec(0.01, -0.17, -0.30), hrot=vec(18, -5, -3), spine=vec(32, -8, -6), head=vec(-20, 6, 0),
                 footL=vec(0.13, -0.42, 0.081), footR=vec(-0.09, 0.14, 0.14), pitchR=-35.0, **LEGS)
    bobble = load(-0.44, 1.04, 0.20, hips=vec(-0.04, -0.14, -0.17), spine=vec(8, 10, 10), head=vec(-26, -8, 0),
                  footL=vec(0.13, -0.42, 0.081), footR=vec(-0.11, -0.04, 0.16), **LEGS)
    safe = load(-0.24, 0.90, 0.16, hips=vec(0, -0.04, -0.09), spine=vec(-6, 0, 0), head=vec(14, 0, -10))
    sigh = load(-0.27, 0.80, 0.17, spine=vec(12, 0, 0), head=vec(16, 0, 0), shL=-8.0, shR=-8.0)
    one("stumble_carry", 2.0, [(0, "smooth", held), (0.12, "smooth", snag), (0.23, "in", pitch), (0.34, "out", catch),
                               (0.46, "out", bobble), (0.58, "smooth", dict(catch, head=vec(-6, 0, 0))), (0.72, "smooth", safe),
                               (0.85, "smooth", sigh), (1.0, "smooth", dict(held))], shown=(0, 0.12, 0.23, 0.34, 0.46, 0.72))


def hug(rig: Rig, one: Adder) -> None:
    """Opens his arms, closes them round what is in front, cheek to it, rocks twice and lets go."""
    wide = both(0.56, -0.20, 1.10, 6, (1, 0.3, -0.6), aim=(0.6, -0.8, 0), palm=(-1, -0.3, 0), spine=vec(-8, 0, 0), head=vec(-6, 0, 0))

    def clasp(sway: float, squeeze: float) -> Pose:
        """Arms round a thing about half a metre across; ``sway`` rocks, ``squeeze`` closes."""
        pose = stand(hips=vec(0.035 * sway, -0.05, -0.07 - 0.02 * squeeze), hrot=vec(6, 0, -3 * sway),
                     spine=vec(13 + 4 * squeeze, 4 * sway, -7 * sway), head=vec(6, -34, -14 - 5 * sway), shL=8.0 + 8 * squeeze,
                     shR=8.0 + 8 * squeeze, footL=vec(0.13, -0.10, 0.081), elbL=vec(1, 0.1, -0.1), elbR=vec(-1, 0.1, -0.1),
                     hdirL=vec(-1, -0.25, 0), hdirR=vec(1, -0.25, 0), palmL=vec(0, 1, 0), palmR=vec(0, 1, 0), curlL=28.0, curlR=28.0, **LEGS)
        return chest_hand(rig, pose, cL=vec(0.10 - 0.04 * squeeze, -0.54, 0.94), cR=vec(-0.10 + 0.04 * squeeze, -0.56, 0.82))

    rocking = [(0.34 + 0.12 * i, "smooth", clasp(d, 1.0 if i == 2 else 0.3)) for i, d in enumerate((0, 1, -1, 1, 0))]
    one("hug", 3.0, [(0, "smooth", stand()), (0.14, "smooth", wide), *rocking, (0.90, "smooth", wide), (1.0, "smooth", stand())],
        shown=(0, 0.14, 0.34, 0.46, 0.58, 0.9))


def lean(rig: Rig, one: Adder) -> None:
    """Leans his right shoulder on something beside him, crosses the left leg, folds his arms and breathes."""
    def rest(breath: float, look: float) -> Pose:
        """Weight on the right foot and the right shoulder (about 0.4 m to that side)."""
        pose = stand(hips=vec(-0.13, 0.0, -0.04), hrot=vec(0, 0, -9), spine=vec(1 - 2 * breath, 0, -13), head=vec(2 - 3 * breath, look, 12),
                     shR=16.0, shL=2.0 * breath, footR=vec(-0.11, 0.004, 0.081), elbL=vec(1, -0.1, -0.7), elbR=vec(-1, -0.1, -0.7),
                     hdirL=vec(-1, 0.1, 0.1), hdirR=vec(1, 0.1, -0.1), palmL=vec(0, 1, 0), palmR=vec(0, 1, 0), curlL=30.0, curlR=30.0,
                     kneeL=vec(0.2, -1, 0), **heel_up("L", -0.02, -0.16, 40.0))
        return chest_hand(rig, pose, cL=vec(-0.07, -0.23, 0.93), cR=vec(0.09, -0.19, 0.88))

    held = [(0.22 + 0.11 * i, "smooth", rest(i % 2, look)) for i, look in enumerate((0, 0, 26, 26, -18, 0))]
    one("lean", 4.0, [(0, "smooth", stand()), *held, (1.0, "smooth", stand())], shown=(0, 0.22, 0.44, 0.55, 0.66, 0.9))


def crouch_look(rig: Rig, one: Adder) -> None:
    """Squats on his heels to watch something at his feet, head to one side and the other, chin on the hand."""
    def squat(tilt: float, yaw: float, nod: float = 14.0, chin: bool = False) -> Pose:
        """Deep squat with the forearms on the knees; ``chin`` brings the right hand under the chin."""
        pose = stand(hips=vec(0, 0.17, -0.47), hrot=vec(14, 0, 0), spine=vec(30, yaw * 0.3, 0), head=vec(nod, yaw, tilt),
                     footL=vec(0.19, -0.04, 0.081), footR=vec(-0.19, -0.04, 0.081), fyawL=22.0, fyawR=-22.0,
                     kneeL=vec(0.6, -1, 0.1), kneeR=vec(-0.6, -1, 0.1), handL=vec(0.17, -0.37, 0.50), handR=vec(-0.17, -0.37, 0.50),
                     elbL=vec(1, 0.3, -0.2), elbR=vec(-1, 0.3, -0.2), hdirL=vec(-0.5, -0.8, -0.4), hdirR=vec(0.5, -0.8, -0.4),
                     curlL=22.0, curlR=22.0)
        if chin:
            q, p = rig.trunk(pose)
            pose.update(handR=p["Head"] + q["Head"] @ (vec(-0.08, -0.22, 1.33) - rig.head["Head"]), hdirR=q["Head"] @ vec(0.7, -0.1, 0.7),
                        curlR=55.0, elbR=vec(-0.7, -0.4, -1))
        return pose

    one("crouch_look", 4.0, [(0, "smooth", stand()), (0.17, "smooth", squat(0, 0)), (0.30, "smooth", squat(20, 10)),
                             (0.40, "smooth", squat(20, 12, 20)), (0.52, "smooth", squat(-18, -12, 18)),
                             (0.64, "smooth", squat(6, 0, 10, True)), (0.76, "smooth", squat(-6, 0, 16, True)),
                             (0.84, "smooth", squat(0, 0, -10)), (1.0, "smooth", stand())], shown=(0, 0.17, 0.3, 0.52, 0.64, 0.84))


NEW: tuple[str, ...] = ("pinched", "stumble_carry", "hug", "lean", "crouch_look")


def add_all(rig: Rig, one: Adder) -> None:
    """Register the third batch."""
    for make in (pinched, stumble_carry, hug, lean, crouch_look):
        make(rig, one)


__all__ = ["add_all", "NEW"]
