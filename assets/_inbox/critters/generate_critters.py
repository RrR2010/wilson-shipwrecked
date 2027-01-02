"""Generate the critters batch (side task 3.1): six island animals picked for funny moments with Wilson.

Run with Blender 5.2.1 (``blender --background --python generate_critters.py``) or the ``bpy`` module.

How it works and how it was kept compact (step by step):
1. geometry, nodes, eyes, hinges, assembly, export and checks are imported from the animals generator, never copied;
2. shorthand helpers ``v`` (vector), ``limb`` (tube with a rounded root) and ``node`` (a jointed part) make each
   animal a short list of masses;
3. left and right pieces are written once inside ``for side in (1, -1)`` loops;
4. each animal has one gag built into its parts: the turtle retracts, the hermit's home is swappable, the monkey
   holds what it steals, the boar lowers its tusks, the snake lifts its neck and the puffer has a second body.

Example, one animal only:  python -c "import generate_critters as c; c.build('puffer')"
"""
from __future__ import annotations

import sys
from math import cos, pi, sin
from pathlib import Path
from random import Random

HERE: Path = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "animals"))
sys.dont_write_bytecode = True
import generate_animals as a  # noqa: E402
from generate_animals import X, Y, Z, Mesh, Part, Vector, axes, ball, blob, empty, eye, hinge, merge, solid, tube  # noqa: E402

# Slot name -> (colour, roughness); ":variant" keeps the slot and changes the colour.
a.land.MATERIALS.update({key: (a.linear(code), 0.8) for key, code in (
    ("mat_turtle_back", "#4E6B33"), ("mat_turtle_skin", "#9CB35A"), ("mat_turtle_belly", "#E3CD82"),
    ("mat_hermit_home", "#E9D3AE"), ("mat_hermit_stripe", "#B5653C"), ("mat_hermit_body", "#E2472C"),
    ("mat_fur", "#7A4A2B"), ("mat_fur_face", "#E8BE8C"), ("mat_boar", "#4A3A34"), ("mat_boar_mane", "#231B1A"),
    ("mat_snout", "#D98B7E"), ("mat_tusk", "#F3EBD2"), ("mat_snake", "#2FA66A"), ("mat_snake_band", "#F2C230"),
    ("mat_tongue", "#D7263D"), ("mat_puffer", "#F0B732"), ("mat_puffer_belly", "#F6EFD8"),
    ("mat_puffer_spot", "#7A5A1E"))})


def v(x: float, y: float, z: float) -> Vector:
    """Shorthand vector."""
    return Vector((x, y, z))


def limb(rng: Random, path: list[Vector], radii: list[float], mat: str, sides: int = 6) -> Mesh:
    """Tube with a rounded mass at its root, so a turning joint never opens a hole."""
    return merge(blob(rng, path[0], (radii[0] * 1.25,) * 3, mat, 14), tube(path, radii, sides, (mat,)))


def node(name: str, mesh: Mesh, parent: str, pivot: Vector, extras: dict | None = None,
         frame: Vector = X) -> Part:
    """A moving part with its joint; ``frame`` is the hinge axis."""
    return Part(name, mesh, parent=parent, pivot=pivot, basis=axes(frame), extras=extras or {})


def pair(parent: str, at: Vector, gaze: Vector, radius: float, lid: str, rest: float, roll: float,
         look: Vector | None = None) -> list[Part]:
    """Both eyes of a head, mirrored from the right one (``roll`` slants the lids: the mood)."""
    parts: list[Part] = []
    for side, suffix in ((1, "R"), (-1, "L")):
        parts += eye(parent, suffix, a.flip(at, side), a.flip(gaze, side), radius, "mat_eye", lid, rest, side * roll,
                     a.flip(look, side) if look else None)
    return parts


def turtle() -> list[Part]:
    """Slow friend with sleepy eyes: domed scuted back, stubby legs, head that slides home when startled."""
    rng, skin, back = Random("turtle"), "mat_turtle_skin", "mat_turtle_back"
    ring = [(sin(2 * pi * i / 10), cos(2 * pi * i / 10)) for i in range(10)]
    dome_ = solid([v(x * 0.17 * k, y * 0.21 * k - 0.01, z) for k, z in ((0.96, 0.09), (1.0, 0.115), (0.82, 0.18),
                  (0.50, 0.228)) for x, y in ring], back)
    # Raised scutes: one on top, six around.
    for i, (x, y, z) in enumerate(((0, -0.01, 0.228), *((0.105 * sin(i * pi / 3), 0.13 * cos(i * pi / 3) - 0.01, 0.19)
                                  for i in range(6)))):
        dome_.add(blob(rng, v(x, y, z), (0.050, 0.056, 0.022 if i else 0.028), back, 12, 0.10))
    dome_.add(solid([v(x * 0.165 * k, y * 0.20 * k - 0.01, z) for k, z in ((0.80, 0.070), (1.02, 0.100)) for x, y in ring],
                    "mat_turtle_belly"))
    neck, skull = v(0, 0.165, 0.125), v(0, 0.275, 0.175)
    head = merge(limb(rng, [neck, v(0, 0.225, 0.130), skull - Z * 0.02], [0.042, 0.038, 0.036], skin),
                 blob(rng, skull, (0.066, 0.070, 0.056), skin, 34, 0.04),
                 tube([v(-0.040, 0.325, 0.150), v(0, 0.345, 0.142), v(0.040, 0.325, 0.150)], [0.004, 0.006, 0.004], 4,
                      ("mat_dark",)))
    parts = [Part("body", dome_, pivot=v(0, 0, 0.12)),
             node("PART_HEAD", head, "body", neck, ball((-25, 40), (-45, 45)) | {"retract_m": 0.11})]
    parts += pair("PART_HEAD", v(0.036, 0.312, 0.205), v(0.45, 0.89, 0.08), 0.028, skin, 96, -10)
    for side, s in ((1, "R"), (-1, "L")):
        for y, end, tag in ((0.11, 0.165, "F"), (-0.14, -0.175, "B")):
            hip, foot = v(side * 0.115, y, 0.095), v(side * 0.185, end, 0.026)
            leg = merge(limb(rng, [hip, hip.lerp(foot, 0.55) + v(side * 0.015, 0, 0.010), foot], [0.042, 0.040, 0.034], skin),
                        blob(rng, foot + v(side * 0.006, 0.014, -0.006), (0.044, 0.048, 0.022), skin, 18))
            parts.append(node(f"PART_LEG_{s}_{tag}", a.floor(leg), "body", hip, hinge(-30, 30)))
    tail = limb(rng, [v(0, -0.19, 0.095), v(0, -0.25, 0.080)], [0.022, 0.004], skin)
    return parts + [node("PART_TAIL", tail, "body", v(0, -0.19, 0.095), hinge(-20, 30)),
                    empty("ANCHOR_SIT", "body", v(0, -0.01, 0.245))]


def hermit() -> list[Part]:
    """Tiny anxious hermit crab under a big striped spiral home, which it may trade for any hollow thing."""
    rng, red = Random("hermit"), "mat_hermit_body"
    # The home: a coil of shrinking tube that climbs backwards, with alternating stripes.
    path = [v(0, -0.030, 0.085), v(0, -0.070, 0.105), v(0.010, -0.105, 0.140), v(0.016, -0.118, 0.178),
            v(0.010, -0.128, 0.208), v(-0.004, -0.140, 0.232)]
    home = tube(path, [0.085, 0.082, 0.062, 0.042, 0.024, 0.004], 8, ("mat_hermit_home",))
    for i in range(1, 5):
        home.add(tube([path[i] - Z * 0.001, path[i].lerp(path[i + 1], 0.28)],
                      [(0.085, 0.082, 0.062, 0.042, 0.024)[i] * 1.07] * 2, 8, ("mat_hermit_stripe",)))
    front = v(0, 0.035, 0.062)
    body = merge(blob(rng, front, (0.050, 0.052, 0.034), red, 26), blob(rng, v(0, -0.012, 0.066), (0.040, 0.045, 0.030), red, 16))
    parts = [Part("body", body, pivot=v(0, 0, 0.05)),
             node("PART_HOME", home, "body", path[0], {"swappable": True, **hinge(-10, 25)})]
    for side, s in ((1, "R"), (-1, "L")):
        root, top = v(side * 0.022, 0.064, 0.080), v(side * 0.034, 0.090, 0.135)
        parts.append(node(f"PART_STALK_{s}", limb(rng, [root, top], [0.009, 0.008], red), "body", root,
                          ball((-35, 30), (0, 0), (-30, 30))))
        parts += eye(f"PART_STALK_{s}", s, top + v(0, 0.003, 0.014), v(side * 0.2, 0.98, 0.05), 0.025, "mat_eye", red,
                     132, side * -14)
        shoulder, wrist = v(side * 0.040, 0.066, 0.052), v(side * 0.066, 0.118, 0.040)
        size = 1.45 if side > 0 else 0.95
        claw = merge(limb(rng, [shoulder, wrist], [0.012, 0.012], red),
                     blob(rng, wrist + v(-side * 0.004, 0.022, 0), (0.022 * size, 0.030 * size, 0.020 * size), red, 18),
                     tube([wrist + v(-side * 0.004, 0.030, -0.006), wrist + v(-side * 0.016, 0.022 + 0.040 * size, -0.008)],
                          [0.009 * size, 0.002], 5, ("mat_hermit_stripe",)))
        parts.append(node(f"PART_CLAW_{s}", claw, "body", shoulder, hinge(-20, 55)))
        for i, (y, tip) in enumerate(((0.030, 0.062), (0.004, 0.002)), 1):
            hip, knee = v(side * 0.038, y, 0.056), v(side * 0.100, (y + tip) / 2, 0.072)
            leg = merge(limb(rng, [hip, knee], [0.009, 0.009], red),
                        limb(rng, [knee, v(side * 0.122, tip, 0.0)], [0.009, 0.003], red))
            parts.append(node(f"PART_LEG_{s}_{i:02d}", a.floor(leg), "body", hip, hinge(-20, 35), Y * side))
    return parts + [empty("SOCKET_HOME", "body", path[0])]


def monkey() -> list[Part]:
    """Cheeky thief: huge ears and face, long curled tail, long arms with a socket for the stolen thing."""
    rng, fur, skin = Random("monkey"), "mat_fur", "mat_fur_face"
    body = merge(blob(rng, v(0, -0.015, 0.235), (0.090, 0.080, 0.110), fur, 36, 0.06, -12),
                 blob(rng, v(0, 0.045, 0.215), (0.060, 0.040, 0.075), skin, 22))
    neck, skull = v(0, 0.010, 0.320), v(0, 0.030, 0.420)
    head = merge(blob(rng, skull, (0.115, 0.100, 0.104), fur, 52, 0.04), blob(rng, neck, (0.052,) * 3, fur, 16),
                 blob(rng, v(0, 0.110, 0.382), (0.070, 0.048, 0.048), skin, 26, 0.04),
                 tube([v(-0.038, 0.153, 0.372), v(0, 0.163, 0.356), v(0.038, 0.153, 0.372)], [0.004, 0.006, 0.004], 4,
                      ("mat_dark",)),
                 blob(rng, v(0, 0.157, 0.396), (0.016, 0.010, 0.010), "mat_dark", 10))
    for side in (1, -1):
        head.add(blob(rng, v(side * 0.036, 0.098, 0.442), (0.047, 0.030, 0.048), skin, 20, 0.04))
        head.add(blob(rng, v(side * 0.128, 0.022, 0.430), (0.032, 0.026, 0.054), fur, 18))
        head.add(blob(rng, v(side * 0.132, 0.042, 0.430), (0.022, 0.014, 0.038), skin, 14))
    for x, h in ((-0.022, 0.050), (0.004, 0.072), (0.030, 0.042)):
        head.add(tube([skull + v(x, 0.010, 0.085), skull + v(x * 1.8, -0.004, 0.085 + h)], [0.016, 0.002], 5, (fur,)))
    parts = [Part("body", body, pivot=v(0, -0.01, 0.20)),
             node("PART_HEAD", head, "body", neck, ball((-30, 35), (-75, 75), (-30, 30)))]
    parts += pair("PART_HEAD", v(0.036, 0.122, 0.442), v(0.22, 0.97, 0.0), 0.030, skin, 122, 14, v(0.05, 1, -0.05))
    for side, s in ((1, "R"), (-1, "L")):
        sh, el, hand = v(side * 0.078, 0.000, 0.300), v(side * 0.160, 0.012, 0.205), v(side * 0.150, 0.082, 0.120)
        parts.append(node(f"PART_ARM_{s}", limb(rng, [sh, el], [0.026, 0.020], fur), "body", sh, hinge(-40, 120)))
        parts.append(node(f"PART_HAND_{s}", merge(limb(rng, [el, hand], [0.020, 0.016], fur),
                          blob(rng, hand, (0.028, 0.034, 0.024), skin, 16)), f"PART_ARM_{s}", el, hinge(-20, 110)))
        hip, knee, ankle = v(side * 0.054, -0.030, 0.165), v(side * 0.110, 0.042, 0.110), v(side * 0.078, 0.004, 0.026)
        leg = merge(limb(rng, [hip, knee, ankle], [0.034, 0.024, 0.018], fur),
                    blob(rng, ankle + v(side * 0.004, 0.038, -0.010), (0.030, 0.056, 0.018), skin, 18))
        parts.append(node(f"PART_LEG_{s}", a.floor(leg), "", hip, hinge(-35, 55)))
    # The tail leaves the rump and curls up into a question mark.
    curl = [v(0, -0.075, 0.180), v(0, -0.170, 0.130), v(0, -0.255, 0.170), v(0, -0.280, 0.265), v(0, -0.245, 0.340),
            v(0, -0.185, 0.340), v(0, -0.175, 0.295), v(0, -0.205, 0.280)]
    parts.append(node("PART_TAIL", limb(rng, curl, [0.020, 0.019, 0.018, 0.017, 0.016, 0.015, 0.012, 0.007], fur),
                      "body", curl[0], hinge(-30, 40)))
    return parts + [empty("SOCKET_ATTACHMENT_01", "PART_HAND_R", v(0.150, 0.110, 0.120))]


def boar() -> list[Part]:
    """Grumpy round wild pig: tiny eyes under angry lids, big snout disc, curved tusks and a bristle ridge."""
    rng, hide, mane = Random("boar"), "mat_boar", "mat_boar_mane"
    body = merge(blob(rng, v(0, -0.060, 0.295), (0.165, 0.245, 0.165), hide, 58, 0.06),
                 blob(rng, v(0, 0.075, 0.335), (0.150, 0.130, 0.160), hide, 40, 0.06))
    for i in range(9):
        y = 0.16 - 0.048 * i
        z = 0.485 - 0.004 * i - (0.012 * max(i - 4, 0))
        body.add(tube([v(0, y, z - 0.035), v(0, y - 0.045, z + 0.075 - 0.005 * i)], [0.022, 0.002], 5, (mane,)))
    neck, skull = v(0, 0.170, 0.310), v(0, 0.265, 0.285)
    head = merge(blob(rng, skull, (0.110, 0.115, 0.108), hide, 42, 0.05),
                 tube([skull - Z * 0.02, v(0, 0.400, 0.245)], [0.078, 0.056], 8, (hide,)),
                 tube([v(0, 0.395, 0.246), v(0, 0.428, 0.240)], [0.068, 0.064], 9, ("mat_snout",)))
    for side in (1, -1):
        head.add(blob(rng, v(side * 0.024, 0.430, 0.242), (0.011, 0.007, 0.018), "mat_dark", 10))
        head.add(tube([v(side * 0.052, 0.355, 0.212), v(side * 0.092, 0.392, 0.222), v(side * 0.100, 0.396, 0.285)],
                      [0.019, 0.014, 0.002], 6, ("mat_tusk",)))
        head.add(solid([v(side * x, y, z) for x, y, z in ((0.052, 0.235, 0.365), (0.112, 0.225, 0.350),
                        (0.080, 0.262, 0.362), (0.135, 0.205, 0.475), (0.090, 0.215, 0.380))], hide))
    parts = [Part("body", body, pivot=v(0, 0, 0.28)),
             node("PART_HEAD", head, "body", neck, ball((-20, 40), (-35, 35)))]
    parts += pair("PART_HEAD", v(0.058, 0.348, 0.336), v(0.50, 0.86, 0.05), 0.022, hide, 100, 30)
    for side, s in ((1, "R"), (-1, "L")):
        for y, tag in ((0.085, "F"), (-0.195, "B")):
            hip, foot = v(side * 0.092, y, 0.200), v(side * 0.100, y + 0.012, 0.026)
            leg = merge(limb(rng, [hip, foot], [0.050, 0.027], hide),
                        tube([foot + Z * 0.012, foot - Z * 0.034], [0.031, 0.034], 6, ("mat_dark",)))
            parts.append(node(f"PART_LEG_{s}_{tag}", a.floor(leg), "body", hip, hinge(-35, 35)))
    tail = merge(limb(rng, [v(0, -0.290, 0.330), v(0, -0.345, 0.360), v(0, -0.355, 0.305)], [0.014, 0.010, 0.006], hide),
                 blob(rng, v(0, -0.355, 0.300), (0.022, 0.022, 0.030), mane, 12, 0.2))
    return parts + [node("PART_TAIL", tail, "body", v(0, -0.290, 0.330), hinge(-20, 50)),
                    empty("SOCKET_ATTACHMENT_01", "PART_HEAD", v(0, 0.445, 0.225))]


def snake() -> list[Part]:
    """Coiled banded snake with a lifted neck: more surprised than dangerous, tongue always out."""
    rng, green, band = Random("snake"), "mat_snake", "mat_snake_band"
    radii = [min(0.045, 0.006 + 0.008 * i) for i in range(27)]
    # The coil rests on the sand (height follows the thickness) and climbs gently towards the neck.
    coil = [v((0.175 - 0.0045 * i) * cos(i * 0.52), (0.175 - 0.0045 * i) * sin(i * 0.52), radii[i] * 0.9 + 0.0026 * max(i - 8, 0))
            for i in range(27)]
    body = tube(coil, radii, 7, (green,))
    for i in range(3, 25, 3):
        body.add(tube([coil[i], coil[i].lerp(coil[i + 1], 0.55)], [radii[i] * 1.06] * 2, 7, (band,)))
    start, skull = coil[-1], v(0, 0.070, 0.370)
    rise = [start, start.lerp(v(0, -0.020, 0.200), 0.7), v(0, -0.040, 0.270), v(0, -0.005, 0.345), skull]
    neck = limb(rng, rise, [0.044, 0.042, 0.038, 0.034, 0.034], green, 7)
    neck.add(tube([rise[2], rise[2].lerp(rise[3], 0.35)], [0.041, 0.040], 7, (band,)))
    head = merge(blob(rng, skull + v(0, 0.022, 0), (0.062, 0.072, 0.042), green, 34, 0.04),
                 tube([v(-0.034, 0.140, 0.352), v(0, 0.166, 0.350), v(0.034, 0.140, 0.352)], [0.003, 0.005, 0.003], 4,
                      ("mat_dark",)))
    tongue = merge(tube([v(0, 0.135, 0.348), v(0, 0.205, 0.336)], [0.008, 0.006], 4, ("mat_tongue",)),
                   *(tube([v(0, 0.200, 0.337), v(sx * 0.026, 0.240, 0.326)], [0.006, 0.0015], 4, ("mat_tongue",))
                     for sx in (1, -1)))
    parts = [Part("body", a.floor(body), pivot=v(0, 0, 0.05)),
             node("PART_NECK", neck, "body", start, ball((-35, 30), (-40, 40))),
             node("PART_HEAD", head, "PART_NECK", skull, ball((-30, 30), (-55, 55), (-35, 35))),
             node("PART_TONGUE", tongue, "PART_HEAD", v(0, 0.135, 0.348), {"motion": "slide", "slide_m": 0.07})]
    return parts + pair("PART_HEAD", v(0.040, 0.100, 0.404), v(0.45, 0.88, 0.1), 0.029, green, 128, 8)


def puffer() -> list[Part]:
    """Round pop-eyed pool fish with two bodies: calm, and three times the fright covered in spikes."""
    rng, gold, belly, spot = Random("puffer"), "mat_puffer", "mat_puffer_belly", "mat_puffer_spot"

    def fish(centre: Vector, radius: float, spikes: int) -> Mesh:
        """One body: back, pale belly, spots and optional spikes."""
        mesh = merge(blob(rng, centre, (radius * 0.95, radius * 1.05, radius * 0.9), gold, 56, 0.03),
                     blob(rng, centre + v(0, radius * 0.10, -radius * 0.34), (radius * 0.86, radius * 0.92, radius * 0.62),
                          belly, 40, 0.03))
        for d in a.land.dome(14, 0.35):
            mesh.add(blob(rng, centre + d * radius * 0.90, (radius * 0.10,) * 3, spot, 8, 0.15))
        for d in a.land.dome(spikes, -0.55):
            if d.y < 0.55:
                mesh.add(tube([centre + d * radius * 0.82, centre + d * radius * 1.34], [radius * 0.09, 0.002], 4, (belly,)))
        return mesh

    centre = v(0, 0, 0.130)
    parts = [Part("body", blob(rng, centre, (0.050,) * 3, gold, 16), pivot=centre),
             node("PART_BODY_CALM", fish(centre, 0.098, 0), "body", centre, {"shown": "calm"}),
             node("PART_BODY_PUFFED", fish(centre, 0.160, 44), "body", centre, {"shown": "puffed"})]
    lips = tube([v(0, 0.085, 0.112), v(0, 0.182, 0.112)], [0.032, 0.022], 7, ("mat_snout",))
    lips.add(blob(rng, v(0, 0.182, 0.112), (0.012, 0.006, 0.008), "mat_dark", 10))
    parts.append(node("PART_BEAK", lips, "body", v(0, 0.085, 0.112), hinge(0, 10)))
    # Eyes sit far forward, so both bodies show them.
    parts += pair("body", v(0.062, 0.128, 0.182), v(0.45, 0.89, 0.1), 0.040, gold, 135, -8)
    for side, s in ((1, "R"), (-1, "L")):
        root = v(side * 0.085, -0.010, 0.120)
        fin = merge(limb(rng, [root * 1.0, root + v(side * 0.040, -0.010, 0)], [0.014, 0.012], gold),
                    a.feather(root + v(side * 0.030, -0.008, 0), root + v(side * 0.135, -0.065, 0.010), 0.090, Z, gold, 0.008))
        parts.append(node(f"PART_FIN_{s}", fin, "body", root, hinge(-40, 40), Y * side))
    tail = merge(limb(rng, [v(0, -0.085, 0.130), v(0, -0.185, 0.130)], [0.024, 0.016], gold),
                 *(a.feather(v(0, -0.170, 0.130), v(0, -0.275, 0.130 + dz), 0.085, X, gold, 0.008) for dz in (0.060, -0.055)))
    return parts + [node("PART_TAIL", tail, "body", v(0, -0.085, 0.130), ball((0, 0), (-35, 35)))]


CRITTERS = {"turtle": turtle, "hermit": hermit, "monkey": monkey, "boar": boar, "snake": snake, "puffer": puffer}
# The swimming puffer keeps its height above the origin; the others are moved so the ground contact is the origin.
a.land.assemble = a.assemble
a.land.ASSETS.update({name: (lambda n=name: CRITTERS[n]() if n == "puffer" else a.grounded(CRITTERS[n]))
                      for name in CRITTERS})


def build(name: str) -> str:
    """Export one animal to blend/ and glb/ and return its measured row."""
    a.ROOT = HERE
    nodes = a.land.ASSETS[name]()
    a.export(name, nodes)
    mesh = a.world(nodes, ("PART_BODY_PUFFED",))
    size = [max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v) for i in range(3)]
    open_ = [n.name for n in nodes if n.mesh and not a.closed_and_outward(n.mesh)]
    parents = a.glb_tree(HERE / "glb" / f"{name}.glb")[0]
    tree = all(parents[n.name] == (n.parent or name) for n in nodes)
    return (f"| {name} | {sum(len(n.mesh.t) for n in nodes if n.mesh)} | {size[0]:.2f} x {size[1]:.2f} x {size[2]:.2f} "
            f"| {sum(1 for n in nodes if n.mesh and n.name != 'body')} | {'all closed' if not open_ else open_} "
            f"| {'ok' if tree else 'WRONG'} |")


def main() -> None:
    """Export every animal and render one colour (plus gray) lineup."""
    rows = [build(name) for name in CRITTERS]
    print("\n".join(rows))
    (HERE / "NOTES.md").write_text(NOTES + "\n".join(rows) + "\n", encoding="utf-8")
    a.land.preview(HERE / "previews" / "lineup_color.png", [["boar", "monkey", "snake"], ["turtle", "puffer", "hermit"]],
                   gap=0.12, row_gap=0.25, azimuth=32, elevation=28, hide=("PART_BODY_PUFFED",))
    a.land.preview(HERE / "previews" / "puffed_color.png", [["puffer"]], azimuth=32, elevation=20,
                   hide=("PART_BODY_CALM",))


NOTES = """# Critters batch (side task 3.1)

Species chosen by the agent at the owner's request, for funny moments. Models only: no content rule creates them yet.
No skeleton, no baked animation; node extras describe each joint, as in the animals batch.
Gags: turtle head retracts (`retract_m`), hermit `PART_HOME` is swappable, monkey `SOCKET_ATTACHMENT_01` holds loot,
puffer shows `PART_BODY_CALM` or `PART_BODY_PUFFED` (one at a time), snake tongue slides.

| asset | triangles | X x Y x Z (m) | moving nodes | meshes | GLB tree |
|---|---|---|---|---|---|
"""

if __name__ == "__main__":
    main()
