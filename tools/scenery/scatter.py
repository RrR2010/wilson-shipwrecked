"""Scatters the scenery of the first map and writes its ground file.

    python tools/scenery/scatter.py

The scenery is fixed content: this only spares writing every plant by hand. The same
script and map give the same file. It keeps trails, clearings and the surroundings of
every placed thing free. Points are metres, x east and y south, as in the map pack.
"""

import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / "content" / "first_island.json"
OUT = ROOT / "content" / "first_island_ground.json"
SEED = 17
TRIES = 16000

# From docs/design-reviews/2026-12-25-island-map.svg: quadratic curves, 11 px a metre.
PX, ORIGIN = 11.0, (470.0, 443.0)
OUTLINE = "68.5,278 85,212 145.5,162.5 206,113 305,124 404,135 481,113 558,91 657,102 756,113 805.5,162.5 855,212 871.5,311 888,410 877,509 866,608 822,668.5 778,729 657,751 536,773 415,767.5 294,762 206,729 118,696 90.5,608 63,520 57.5,432 52,344 68.5,278"
# Region patches, in metres, sampled from the same map.
PATCHES = [
    ["forest", [(-32.9, -18.6), (-30.9, -21.1), (-28.0, -23.5), (-24.3, -25.3), (-20.0, -26.2), (-15.0, -26.0), (-10.4, -24.9), (-7.2, -22.9), (-5.5, -20.0), (-4.9, -16.6), (-5.1, -12.9), (-6.0, -9.0), (-7.8, -5.4), (-10.4, -2.8), (-14.0, -1.0), (-18.0, -0.1), (-22.0, -0.1), (-26.0, -1.0), (-29.5, -2.6), (-32.0, -4.8), (-33.5, -7.5), (-34.2, -10.4), (-34.4, -13.3), (-34.0, -16.0)]],
    ["grove", [(-16.0, -3.0), (-13.5, -5.0), (-10.0, -7.0), (-5.9, -8.5), (-1.6, -9.0), (3.0, -8.5), (7.1, -7.1), (10.1, -4.9), (12.0, -2.0), (12.9, 1.3), (12.9, 4.4), (12.0, 7.5), (10.1, 10.1), (7.1, 11.9), (3.0, 13.0), (-1.5, 13.3), (-5.7, 12.8), (-9.5, 11.5), (-12.8, 9.7), (-15.3, 7.7), (-17.0, 5.5), (-17.9, 3.2), (-18.1, 1.1), (-17.5, -1.0)]],
    ["rock", [(18.0, -9.1), (20.5, -10.9), (24.0, -12.0), (27.7, -12.0), (30.7, -10.7), (33.0, -8.0), (34.6, -4.3), (35.2, 0.0), (35.0, 5.0), (33.9, 9.7), (31.9, 13.0), (29.0, 15.0), (25.8, 15.7), (23.0, 15.0), (20.5, 13.0), (18.4, 10.2), (16.9, 7.0), (16.0, 3.5), (15.6, -0.1), (15.8, -3.4), (16.5, -6.5)]],
    ["cliff", [(1.5, -27.3), (3.8, -28.4), (7.5, -29.2), (11.9, -29.8), (16.4, -29.6), (21.0, -28.8), (25.1, -27.6), (28.1, -25.8), (30.0, -23.5), (30.6, -20.7), (29.6, -18.2), (27.0, -16.0), (23.4, -14.4), (19.4, -13.8), (15.0, -14.0), (10.7, -14.9), (7.0, -16.2), (4.0, -18.0), (1.8, -20.1), (0.7, -22.4), (0.5, -25.0)]],
]
TRAILS = [
    [3.0, [(-4, 21), (-3.5, 16), (-2.6, 11), (-2, 5)]],
    [2.8, [(-2, 5), (-6, 0.5), (-10.5, -4.5), (-16, -10.5), (-22.5, -16.5)]],
    [2.8, [(-2, 5), (5, 5), (11, 3.2), (16.5, 2), (22, 1.5)]],
    [2.8, [(22, 1.5), (22.5, -5), (20.5, -12), (17, -16.2), (13.5, -18.5)]],
    [2.8, [(-4, 21), (5, 22.5), (14, 22), (21, 18), (24, 13), (23.5, 7), (22, 1.5)]],
]
# Centre and radius of what stays open around each place.
CLEARINGS = [((-4, 21), 7), ((-2, 5), 7.5), ((-22.5, -16.5), 5), ((22, 1.5), 4.5), ((13.5, -18.5), 5), ((-17, 22), 7)]
# How far from a thing's centre nobody can stand, by kind: scenery (at size 1) and placed things.
SOLID = {
    "boulder_a": 1.05, "boulder_b": 0.95, "boulder_c": 0.85, "ledge_a": 0.6, "ledge_b": 0.6,
    "tall_palm": 0.3, "tree": 0.4, "shrub": 0.55, "fern": 0.35, "tuft": 0.0,
}
SOLID_THINGS = {
    "big_palm": 0.45, "coconut_palm": 0.3, "frond_palm": 0.3, "young_palm": 0.25, "sea_rock": 2.4, "wreck_hull": 3.0,
    "cave_mouth": 3.2, "spring": 1.4, "tide_pool": 2.6, "crate": 0.55, "berry_bush": 0.6, "mussel_rock": 0.45,
    "rotten_log": 0.6, "old_stump": 0.4, "egg_nest": 0.3,
}
ZONES = {
    "forest": {"tree": 5, "tall_palm": 2, "shrub": 3, "fern": 5, "boulder_a": 0.4, "tuft": 2},
    "grove": {"tall_palm": 2, "fern": 3, "shrub": 1.2, "tuft": 3, "boulder_b": 0.3},
    "rock": {"boulder_a": 2, "boulder_b": 2, "ledge_a": 1.5, "ledge_b": 1.5, "fern": 1.5, "tuft": 1},
    "cliff": {"boulder_a": 3, "boulder_b": 3, "boulder_c": 3, "fern": 1, "shrub": 0.6},
    "belt": {"tree": 1.5, "tall_palm": 2, "shrub": 3, "fern": 5, "boulder_a": 0.7, "boulder_b": 0.7, "tuft": 2},
    "shore": {"tuft": 1, "ledge_a": 0.25, "boulder_b": 0.2, "tall_palm": 0.25, "fern": 0.4},
    "sea": {"boulder_a": 1, "boulder_b": 1, "boulder_c": 0.7},
}
SIZES = {"cliff": (1.1, 2.3), "sea": (0.7, 1.7), "rock": (0.5, 1.15)}


def curve(text):
    points = [tuple(float(v) for v in pair.split(",")) for pair in text.split()]
    result, start = [], points[0]
    for index in range(1, len(points) - 1, 2):
        bend, end = points[index], points[index + 1]
        for step in range(1, 5):
            t = step / 4
            result.append(tuple(
                round(((1 - t) ** 2 * start[k] + 2 * t * (1 - t) * bend[k] + t * t * end[k] - ORIGIN[k]) / PX, 2) for k in (0, 1)))
        start = end
    return result


def inside(point, shape):
    x, y = point
    odd = False
    for (ax, ay), (bx, by) in zip(shape, shape[1:] + shape[:1]):
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
            odd = not odd
    return odd


def to_line(point, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((point[0] - a[0]) * dx + (point[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.dist(point, (a[0] + t * dx, a[1] + t * dy))


def main():
    rng = random.Random(SEED)
    outline = curve(OUTLINE)
    pack = json.loads(PACK.read_text(encoding="utf8"))
    things = [(p["point"], SOLID_THINGS.get(p["type"], 0.2)) for p in pack["scenario"]["placements"]]
    placed = []
    for _ in range(TRIES):
        point = (rng.uniform(-44, 44), rng.uniform(-37, 36))
        shore = min(to_line(point, a, b) for a, b in zip(outline, outline[1:] + outline[:1]))
        if inside(point, outline):
            zone = next((name for name, shape in reversed(PATCHES) if inside(point, shape)), None)
            if zone is None:
                zone = "belt" if shore > 5.5 and point[1] < 17 else "shore"
            if zone == "shore" and rng.random() > 0.12:
                continue
            if zone != "cliff" and shore < 1.2:
                continue
        else:
            # Rocks in the sea, off the east and north-east.
            if shore > 6 or point[0] < 14 or point[1] > 14 or rng.random() > 0.35:
                continue
            zone = "sea"
        kinds = ZONES[zone]
        kind = rng.choices(list(kinds), list(kinds.values()))[0]
        low, high = SIZES.get(zone, (0.8, 1.25))
        size = rng.uniform(low, high) if kind[:4] in ("boul", "ledg") else rng.uniform(0.8, 1.25)
        radius = max(SOLID[kind] * size, 0.25)
        if any(to_line(point, a, b) < width / 2 + radius + 0.5 for width, line in TRAILS for a, b in zip(line, line[1:])):
            continue
        if any(math.dist(point, centre) < reach + radius for centre, reach in CLEARINGS):
            continue
        # Plants of a clearing's rim leave a way around each thing.
        if any(math.dist(point, spot) < solid + radius + 1.3 for spot, solid in things):
            continue
        # Nothing hides the view from the rock by the sea, or its approach.
        if point[0] > 25 and abs(point[1] + 2) < 3.5:
            continue
        crowd = 0.8 if zone in ("cliff", "sea") else 1.35 if zone in ("forest", "belt") else 1.9
        if any(math.dist(point, other[1:3]) < (radius + other[5]) * crowd + (0.15 if crowd > 1 else 0) for other in placed):
            continue
        placed.append([kind, round(point[0], 2), round(point[1], 2), rng.randrange(0, 360), round(size, 2), radius])
    rows = lambda items: ",\n".join("\t\t" + json.dumps(item) for item in items)
    OUT.write_text(
        "{\n\t\"outline\": %s,\n\t\"patches\": [\n%s\n\t],\n\t\"trails\": [\n%s\n\t],\n\t\"solid\": %s,\n\t\"scenery\": [\n%s\n\t]\n}\n" % (
            json.dumps(outline), rows([{"ground": n, "points": s} for n, s in PATCHES]),
            rows([{"width": w, "points": l} for w, l in TRAILS]), json.dumps({**SOLID, **SOLID_THINGS}),
            rows([item[:5] for item in placed])), encoding="utf8", newline="\n")
    counts = {}
    for item in placed:
        counts[item[0]] = counts.get(item[0], 0) + 1
    print(len(placed), counts)


if __name__ == "__main__":
    main()
