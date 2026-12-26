"""Generate the Wilson Shipwrecked rock batch (16 assets) from scratch.

Brief: docs/art/briefs/BRIEF_LOTE_PEDRAS.md. Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_rocks.py
or, with the official ``bpy`` module installed,  python generate_rocks.py

How it stays compact:
- every mesh is a plain (vertices, triangles, material per triangle) list, so one edge split serves both
  the triangle budget and the light band;
- every rock is data (a list of cutting planes) fed to one function, not one function per asset;
- anchors are found by ray casting the finished surface instead of being typed per asset.
"""
from __future__ import annotations

from dataclasses import dataclass, field
from itertools import combinations
from math import atan2, cos, radians, sin
from pathlib import Path
from random import Random

# bpy must come first: with the pip module, bmesh and mathutils only exist after it is imported.
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import convex_hull_2d

# Output folders live next to this script, so the run does not depend on the current directory.
ROOT: Path = Path(__file__).resolve().parent
# World axes, reused everywhere instead of re-typing tuples (compaction: 3 constants).
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Direction from the target to the preview camera: azimuth 45, elevation 35 (brief section 7).
VIEW: Vector = Vector((sin(radians(45)) * cos(radians(35)), cos(radians(45)) * cos(radians(35)), sin(radians(35))))
# name: (linear RGB, roughness), exactly the material table of the brief.
MATERIALS: dict[str, tuple[tuple[float, float, float], float]] = {
    "mat_stone": ((0.275, 0.242, 0.195), 0.85), "mat_flint": ((0.078, 0.095, 0.114), 0.60),
    "mat_flint_edge": ((0.292, 0.352, 0.392), 0.35), "mat_stone_band": ((0.694, 0.610, 0.456), 0.25),
    "mat_crystal": ((0.050, 0.386, 0.352), 0.15), "mat_shell": ((0.018, 0.019, 0.027), 0.40)}


@dataclass
class Mesh:
    """Plain triangle mesh: vertices, triangles and one material name per triangle."""

    v: list[Vector]
    t: list[list[int]]
    m: list[str] = field(default_factory=list)

    def split_edge(self, a: int, b: int) -> int:
        """Insert the midpoint of edge a-b into every triangle using it (stays coplanar and watertight)."""
        # The new vertex index is the current vertex count.
        k = len(self.v)
        self.v.append((self.v[a] + self.v[b]) / 2)
        # Each triangle holding both ends becomes two, keeping winding and material.
        for i, tri in enumerate(list(self.t)):
            if a in tri and b in tri:
                j = next(j for j in range(3) if {tri[j], tri[(j + 1) % 3]} == {a, b})
                p, q, r = tri[j], tri[(j + 1) % 3], tri[(j + 2) % 3]
                self.t[i] = [p, k, r]
                self.t.append([k, q, r])
                self.m.append(self.m[i])
        return k

    def densify(self, minimum: int) -> Mesh:
        """Split the longest edge until the triangle budget minimum is met, without changing the shape."""
        # Ties are broken by vertex indices, which keeps the result deterministic.
        while len(self.t) < minimum:
            edges = sorted({tuple(sorted((tri[j], tri[(j + 1) % 3]))) for tri in self.t for j in range(3)})
            self.split_edge(*max(edges, key=lambda e: (round((self.v[e[0]] - self.v[e[1]]).length, 6), e)))
        return self

    def cut(self, normal: Vector, offset: float) -> Mesh:
        """Add an edge loop where the plane normal.p = offset crosses the surface."""
        # Only edges with ends strictly on both sides are split, one at a time.
        side = lambda i: self.v[i].dot(normal) - offset
        # Vertices within 2.5 mm are first snapped onto the plane, which avoids sliver triangles.
        self.v = [p - normal * (p.dot(normal) - offset) if abs(p.dot(normal) - offset) < 0.0025 else p for p in self.v]
        while True:
            hit = next(((t[j], t[(j + 1) % 3]) for t in self.t for j in range(3)
                        if side(t[j]) > 1e-6 and side(t[(j + 1) % 3]) < -1e-6), None)
            if hit is None:
                return self
            a, b = hit
            s = side(a) / (side(a) - side(b))
            k = self.split_edge(a, b)
            self.v[k] = self.v[a].lerp(self.v[b], s)

    def fit(self, size: tuple[float, float, float]) -> Mesh:
        """Scale to the exact bounding box, rest on Z = 0 and centre the ground contact on the origin."""
        # Scale each axis independently so the bounding box equals the requested size.
        lo = Vector([min(p[i] for p in self.v) for i in range(3)])
        hi = Vector([max(p[i] for p in self.v) for i in range(3)])
        self.v = [Vector([(p[i] - lo[i]) * size[i] / (hi[i] - lo[i]) for i in range(3)]) for p in self.v]
        # The contact centre is the middle of the vertices touching the ground.
        base = [p for p in self.v if p.z < 1e-6]
        mid = Vector([(min(p[i] for p in base) + max(p[i] for p in base)) / 2 for i in range(2)] + [0])
        self.v = [p - mid for p in self.v]
        return self

    def ray(self, origin: Vector, direction: Vector) -> tuple[Vector | None, Vector | None]:
        """Ray cast on the mesh, returning (hit point, face normal)."""
        hit = BVHTree.FromPolygons(self.v, self.t).ray_cast(origin, direction)
        return hit[0], hit[1]


def hull(points: list[Vector], material: str = "mat_stone") -> Mesh:
    """Triangulated convex hull of a point cloud."""
    # bmesh builds the hull; interior vertices are dropped by only keeping the ones used by faces.
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    used = [v for v in bm.verts if v.link_faces]
    index = {v: i for i, v in enumerate(used)}
    mesh = Mesh([v.co.copy() for v in used], [[index[v] for v in f.verts] for f in bm.faces])
    bm.free()
    mesh.m = [material] * len(mesh.t)
    return mesh


Plane = tuple[float, float, float]


def polytope(planes: list[Plane], rng: Random, exact: int) -> tuple[Mesh, list[tuple[Vector, float]]]:
    """Convex rock from (azimuth, elevation, distance) cutting planes; each plane is one broad facet.

    The first ``exact`` planes are used as written (flat tops, bases, strike faces); the rest get seeded jitter.
    """
    # Turn every recipe entry into a (unit normal, distance) half space.
    half: list[tuple[Vector, float]] = []
    for i, (az, el, dist) in enumerate(planes):
        if i >= exact:
            az, el, dist = az + rng.uniform(-7, 7), el + rng.uniform(-5, 5), dist * rng.uniform(0.95, 1.05)
        a, e = radians(az), radians(el)
        half.append((Vector((cos(e) * cos(a), cos(e) * sin(a), sin(e))), dist))
    # Vertices are the triple-plane intersections that lie inside every half space.
    points: list[Vector] = []
    for (a, da), (b, db), (c, dc) in combinations(half, 3):
        det = a.dot(b.cross(c))
        if abs(det) > 1e-5:
            p = (b.cross(c) * da + c.cross(a) * db + a.cross(b) * dc) / det
            if all(n.dot(p) <= d + 1e-5 for n, d in half) and all((p - q).length > 1e-4 for q in points):
                points.append(p)
    return hull(points), half


def ring(azimuths: list[float], elevations: list[float], distance: float = 1.0) -> list[Plane]:
    """Compact way to write a band of side planes: one (azimuth, elevation) pair per facet."""
    return [(a, e, distance) for a, e in zip(azimuths, elevations)]


def rim(azimuths: list[float], elevations: list[float], radius: float) -> list[Plane]:
    """Side planes defined by where they meet the flat top, which keeps the usable top wide."""
    return [(a, e, radius * cos(radians(e)) + sin(radians(e))) for a, e in zip(azimuths, elevations)]


# Shared exact planes: flat top, flat base, strike face on +X and work edge on +Y.
TOP, BASE, EAST, FRONT = (0, 90, 1.0), (0, -90, 1.0), (0, 0, 1.0), (90, 0, 1.0)
# Sitting rocks pull the +Y face inwards so its edge is wide enough to sit on.
SEAT_EDGE = (90, 0, 0.80)

# name: (size in metres, triangle minimum, number of exact planes, plane recipe).
RECIPES: dict[str, tuple[tuple[float, float, float], int, int, list[Plane]]] = {
    # Pebbles: wedge, flattened and blocky silhouettes, all with a blunt face on +X.
    "pebble_a": ((0.145, 0.108, 0.090), 20, 2, [(0, -90, 0.62), EAST, *ring([42, 318, 5], [8, 4, 42], 0.86),
                 *ring([100, 262, 150, 215, 185], [15, 22, 8, 12, 45], 0.90), (200, 70, 0.80), (60, -35, 0.95)]),
    "pebble_b": ((0.152, 0.120, 0.078), 20, 2, [(0, -90, 0.60), EAST, *ring([55, 130, 195, 265, 320], [30, 38, 25, 35, 28], 0.92),
                 *ring([30, 110, 215, 290], [-30, -22, -35, -25], 0.95), (25, 78, 0.68), (210, 68, 0.78)]),
    "pebble_c": ((0.128, 0.110, 0.098), 20, 2, [(0, -90, 0.80), EAST, *ring([94, 178, 266], [6, -4, 8], 0.85),
                 (20, 76, 0.86), *ring([45, 135, 228, 312], [30, -28, 42, 20], 1.08), (190, 50, 1.00)]),
    # Flat stones: parallel top and base (stackable), exact +Y work edge.
    "flat_stone_a": ((0.565, 0.450, 0.138), 60, 3, [TOP, BASE, FRONT, *rim([0, 38, 142, 184, 228, 268, 322], [14, -14, 18, -10, 22, -14, 16], 0.95),
                     (20, 48, 1.22), (205, 45, 1.25), (300, -45, 1.25)]),
    "flat_stone_b": ((0.530, 0.475, 0.146), 60, 3, [TOP, BASE, FRONT, *rim([8, 172, 215, 258, 300, 345], [-12, 16, -18, 12, 20, -8], 0.95),
                     (50, 35, 1.26), (130, 45, 1.24), (240, 50, 1.26)]),
    # Sitting rocks: a flat seat; _a is a broad hexagonal block, _b overhangs like a low table.
    "flat_rock_a": ((1.340, 0.860, 0.455), 100, 3, [TOP, BASE, SEAT_EDGE, *rim([2, 48, 140, 186, 232, 272, 320], [6, 4, 10, 14, 5, 3, 9], 0.96),
                    (182, 55, 1.30), (330, 42, 1.34), (60, -40, 1.34)]),
    "flat_rock_b": ((1.260, 0.880, 0.430), 100, 3, [TOP, BASE, SEAT_EDGE, *rim([0, 48, 128, 180, 250, 308], [-14, -12, 6, 16, -10, -13], 0.98),
                    (158, 30, 1.34), (210, 48, 1.32), (335, 55, 1.38)]),
    # Boulders: no near-horizontal faces, so nothing reads as a seat.
    "boulder_a": ((2.300, 1.750, 1.720), 210, 1, [(0, -90, 0.85), *ring([0, 55, 112, 172, 238, 300], [6, 12, 2, 18, 8, 14]),
                  *ring([22, 104, 196, 282], [42, 36, 48, 38], 1.05), (150, 64, 1.10), (335, 56, 1.12), (75, -38, 1.10), (255, -40, 1.12)]),
    "boulder_b": ((2.080, 1.660, 1.880), 210, 1, [(0, -90, 0.90), (0, 34, 0.90), (178, 56, 0.98), *ring([88, 272], [8, 14], 0.82),
                  *ring([40, 135, 222, 318], [0, 6, 10, -4], 1.05), *ring([60, 250, 115], [50, 46, 30], 1.04), (20, -35, 1.12), (200, -30, 1.15)]),
    "boulder_c": ((1.820, 1.580, 3.050), 210, 1, [(0, -90, 1.0), *ring([0, 72, 144, 212, 290], [8, 5, 10, 7, 9], 0.82),
                  *ring([35, 165, 255], [52, 62, 44], 0.98), *ring([108, 320, 215], [22, 28, 18], 0.93), (60, -30, 1.15), (240, -35, 1.18)]),
    # Curious and mussel rocks start from simple masses and get their features afterwards.
    "curious_stone_a": ((0.132, 0.102, 0.088), 40, 1, [(0, -90, 0.70), *ring([0, 70, 135, 195, 255, 320], [8, 14, 4, 18, 6, 12], 0.95),
                        *ring([40, 160, 280], [48, 40, 52], 1.00), (100, 72, 0.95), (10, -35, 1.05)]),
    "curious_stone_c": ((0.132, 0.100, 0.092), 40, 2, [(0, -90, 0.70), (18, 50, 0.70), *ring([0, 100, 150, 205, 265, 320], [10, 8, 4, 16, 6, 12], 0.95),
                        *ring([120, 240, 340], [50, 42, 46], 1.00), (180, 70, 0.95)]),
    "mussel_rock_a": ((0.900, 0.710, 0.445), 130, 1, [(0, -90, 0.75), *ring([0, 62, 118, 180, 240, 305], [14, 22, 8, 16, 6, 18]),
                      (80, 48, 0.92), (20, 55, 1.05), (165, 42, 1.02), (265, 50, 1.05), (110, 72, 0.90)]),
}


def flint(name: str, rng: Random) -> Mesh:
    """Flint flake: flat butt on -X, blunt back on -Y, one continuous light edge on +Y, tip to +X."""
    # (x, y back, z back, y ridge, z ridge, y edge) stations from the butt towards the tip; _b has a belly.
    stations = {"flint_flake_a": [(-.090, -.040, .030, .006, .040, .034), (-.025, -.045, .032, .008, .040, .045),
                                  (.040, -.031, .025, .006, .031, .035)],
                "flint_flake_b": [(-.090, -.028, .024, .000, .032, .024), (-.038, -.040, .030, .004, .040, .038),
                                  (.022, -.048, .032, .008, .038, .047), (.066, -.028, .022, .006, .024, .030)]}[name]
    tip = Vector((0.090, 0.006 if name.endswith("a") else -0.006, 0.010))
    points = [tip]
    # Each station contributes back-bottom, back-top, ridge, edge and edge-bottom points (a 5-sided section).
    for x, yb, zb, yr, zr, ye in stations:
        j = 0.0 if x == -0.090 else rng.uniform(-0.002, 0.002)
        points += [Vector((x, yb * 0.9, 0)), Vector((x, yb + j, zb)), Vector((x, yr, zr + j)),
                   Vector((x, ye + j, 0.009)), Vector((x, ye * 0.72, 0))]
    mesh = hull(points, "mat_flint")
    # The light facet is every upward face that touches the +Y edge line (z = 0.009 on the +Y side).
    for i, tri in enumerate(mesh.t):
        a, b, c = (mesh.v[k] for k in tri)
        normal = (b - a).cross(c - a).normalized()
        if normal.z > 0.3 and all(p.y > -0.009 for p in (a, b, c)) and any(p.y > 0.02 and abs(p.z - 0.009) < 1e-6 for p in (a, b, c)):
            mesh.m[i] = "mat_flint_edge"
    return mesh.fit((0.182, 0.092, 0.040) if name.endswith("a") else (0.172, 0.096, 0.041))


def holed_stone(rng: Random, size: tuple[float, float, float]) -> Mesh:
    """Curious stone b: an irregular thick ring whose hole faces the 3/4 camera, with a flattened base."""
    # Local frame: w is the hole axis, u is horizontal, v completes the right-handed set.
    w = Vector((1, 1, 0.75)).normalized()
    u = Z.cross(w).normalized()
    v = w.cross(u)
    # Closed cross-section (radius, depth), revolved around w in 8 uneven steps: 80 triangles.
    profile = [(0.025, 0.015), (0.050, 0.020), (0.066, 0.000), (0.049, -0.019), (0.025, -0.014)]
    points: list[Vector] = []
    for i in range(8):
        angle, bulge = radians(i * 45 + rng.uniform(-14, 14)), (0.82, 1.22, 0.94, 1.30, 0.86, 1.05, 1.24, 0.90)[i]
        points += [(u * cos(angle) + v * sin(angle)) * (r * (bulge * rng.uniform(0.92, 1.08) if r > 0.04 else rng.uniform(0.85, 1.1)))
                   + w * (d * rng.uniform(0.7, 1.45)) for r, d in profile]
    faces = [[i * 5 + k, ((i + 1) % 8) * 5 + k, ((i + 1) % 8) * 5 + (k + 1) % 5, i * 5 + (k + 1) % 5]
             for i in range(8) for k in range(5)]
    mesh = Mesh(points, [tri for f in faces for tri in ([f[0], f[1], f[2]], [f[0], f[2], f[3]])])
    # Fix the winding if the signed volume came out negative, so normals point outwards.
    if sum(mesh.v[a].dot(mesh.v[b].cross(mesh.v[c])) for a, b, c in mesh.t) < 0:
        mesh.t = [t[::-1] for t in mesh.t]
    # Flatten the bottom so the stone rests naturally.
    floor = min(p.z for p in mesh.v) + 0.010
    for p in mesh.v:
        p.z = max(p.z, floor)
    mesh.m = ["mat_stone"] * len(mesh.t)
    mesh.fit(size)
    # One smooth shiny facet: the two front triangles that best face upwards and the camera.
    front = sorted((i for i in range(80) if i % 10 < 2), key=lambda i: -(mesh.v[mesh.t[i][0]].z + mesh.v[mesh.t[i][1]].z))
    pair = front[0] - front[0] % 2
    mesh.m[pair] = mesh.m[pair + 1] = "mat_stone_band"
    return mesh


def crystallise(mesh: Mesh, plane: tuple[Vector, float], size: tuple[float, float, float]) -> Mesh:
    """Curious stone c: colour one flat cut face as crystal and grow three blunt crystal points out of it."""
    # Mark the triangles lying on the cut plane while still in recipe space, then scale to metres.
    normal, dist = plane
    face = [k for k, t in enumerate(mesh.t) if all(abs(mesh.v[i].dot(normal) - dist) < 1e-4 for i in t)]
    for k in face:
        mesh.m[k] = "mat_crystal"
    mesh.fit((size[0], size[1], size[2] * 0.78))
    # Centre and (re-measured) normal of the coloured face after the non-uniform scale.
    centre = sum((mesh.v[i] for k in face for i in mesh.t[k]), Vector()) / (3 * len(face))
    a, b, c = (mesh.v[i] for i in mesh.t[face[0]])
    out = (b - a).cross(c - a).normalized()
    side = Z.cross(out).normalized()
    # (sideways offset, radius, length): three pentagonal prisms with short pyramid tips, bases buried in the stone.
    for offset, radius, length in ((-0.004, 0.017, 0.052), (0.024, 0.012, 0.034), (-0.029, 0.011, 0.028)):
        axis = (out * 0.6 + Z + side * offset * 9).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        root = centre + side * offset - out * 0.008
        rim_points = [root + axis * h + (u * cos(radians(72 * i)) + v * sin(radians(72 * i))) * radius
                      for h in (0, length) for i in range(5)]
        prism = hull(rim_points + [root + axis * (length + radius * 0.9)], "mat_crystal")
        base = len(mesh.v)
        mesh.v += prism.v
        mesh.t += [[base + i for i in t] for t in prism.t]
        mesh.m += prism.m
    return mesh.fit(size)


def mussel(rng: Random) -> Mesh:
    """One closed faceted mussel shell, about 17 cm long (oversized to read), pointing to local +X."""
    pts = [(.072, 0, .012), (-.066, 0, .016), (-.012, 0, .056), (.038, 0, .040), (-.022, .036, .018), (-.022, -.036, .018),
           (.032, .029, .015), (.032, -.029, .015), (-.034, .020, -.010), (-.034, -.020, -.010), (.030, .017, -.010), (.030, -.017, -.010)]
    return hull([Vector(p) * 1.25 * rng.uniform(0.94, 1.06) for p in pts], "mat_shell")


def frame(z_axis: Vector, y_hint: Vector) -> Matrix:
    """Rotation matrix whose local +Z is z_axis and local +Y is as close as possible to y_hint."""
    z = z_axis.normalized()
    y = (y_hint - z * y_hint.dot(z)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


Anchor = tuple[str, Vector, Matrix]
Part = tuple[str, Mesh, Matrix]


def rect_fits(top: list[Vector], cx: float, cy: float, w: float, d: float) -> bool:
    """True when the axis-aligned w x d rectangle lies inside the convex top polygon."""
    # Keep only the 2D outline (densified tops also have inner vertices), sorted counter-clockwise.
    outline = [top[i] for i in convex_hull_2d([(p.x, p.y) for p in top])]
    mid = sum(outline, Vector()) / len(outline)
    poly = sorted(outline, key=lambda p: atan2(p.y - mid.y, p.x - mid.x))
    corners = [(cx + i * w / 2, cy + j * d / 2) for i in (-1, 1) for j in (-1, 1)]
    return all((b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x) >= 0 for a, b in zip(poly, poly[1:] + poly[:1]) for x, y in corners)


def seats_and_work(mesh: Mesh) -> list[tuple[str, Vector]]:
    """Place ANCHOR_SIT (near +Y), ANCHOR_WORK and, if there is room, ANCHOR_SIT_02 on the flat top."""
    # Top polygon = vertices at maximum height; candidate centres come from a 1 cm grid.
    height = max(p.z for p in mesh.v)
    top = [p for p in mesh.v if height - p.z < 1e-5]
    grid = [(x / 100, y / 100) for x in range(-70, 71) for y in range(-50, 51)]
    clear = lambda a, b: abs(a[0] - b[0]) >= (a[2] + b[2]) / 2 or abs(a[1] - b[1]) >= (a[3] + b[3]) / 2
    seats = [(x, y, 0.45, 0.40) for x, y in grid if rect_fits(top, x, y, 0.45, 0.40)]
    works = [(x, y, 0.35, 0.35) for x, y in grid if rect_fits(top, x, y, 0.35, 0.35)]
    # Best seat: as far forward (+Y) as possible while still leaving room for the work area.
    seat = max((s for s in seats if any(clear(s, w) for w in works)), key=lambda s: (s[1], s[0]))
    work = max((w for w in works if clear(seat, w)), key=lambda w: (abs(w[0] - seat[0]), -abs(w[1])))
    found = [("ANCHOR_SIT", Vector((seat[0], seat[1] + 0.10, height))), ("ANCHOR_WORK", Vector((work[0], work[1], height)))]
    second = [s for s in seats if clear(s, seat) and clear(s, work)]
    if second:
        s = max(second, key=lambda s: (s[1], -s[0]))
        found.append(("ANCHOR_SIT_02", Vector((s[0], s[1] + 0.10, height))))
    return found


def build(name: str) -> tuple[list[Part], list[Anchor]]:
    """Return the meshes (name, data, placement) and anchors (name, position, rotation) of one asset."""
    # Seeded per asset: same input, same geometry.
    rng = Random(name)
    level, east, up = frame(Z, Y), frame(X, Y), Matrix.Identity(3)
    anchors: list[Anchor] = []
    if name.startswith("flint"):
        mesh = flint(name, rng)
        butt = [p for p in mesh.v if p.x - min(q.x for q in mesh.v) < 1e-5]
        tip = max(mesh.v, key=lambda p: p.x)
        back, _ = mesh.ray(Vector((-0.01, -1, 0.014)), Y)
        anchors = [("ANCHOR_GRIP", back, east), ("ANCHOR_HIT", tip.copy(), east),
                   ("SOCKET_HANDLE", sum(butt, Vector()) / len(butt), east)]
    elif name == "curious_stone_b":
        mesh = holed_stone(rng, (0.130, 0.102, 0.092))
    else:
        size, minimum, exact, recipe = RECIPES[name]
        mesh, planes = polytope(recipe, rng, exact)
        if name == "curious_stone_c":
            mesh = crystallise(mesh, planes[1], size)
        else:
            mesh.fit(size)
        if name == "curious_stone_a":
            # A wide tilted band: two cuts, then every triangle between them gets the light material.
            axis = Vector((1, 0.25, 0.45)).normalized()
            mid = Vector((0.004, 0, size[2] / 2)).dot(axis)
            mesh.cut(axis, mid - 0.019).cut(axis, mid + 0.019)
            for i, t in enumerate(mesh.t):
                if abs(sum((mesh.v[k] for k in t), Vector()).dot(axis) / 3 - mid) < 0.019:
                    mesh.m[i] = "mat_stone_band"
            # Snapping may move the base by a hair, so restore the exact size and ground contact.
            mesh.fit(size)
        mesh.densify(minimum)
    parts: list[Part] = [("body", mesh, Matrix.Identity(4))]
    h = max(p.z for p in mesh.v)
    front = max(p.y for p in mesh.v)
    approach = ("ANCHOR_APPROACH", Vector((0, front + 0.5, 0)), up)
    # Each family places its anchors by probing the finished surface.
    if name.startswith(("pebble", "curious")):
        anchors = [("ANCHOR_GRIP", Vector((0, 0, h / 2)), east)]
        if name.startswith("pebble"):
            anchors.append(("ANCHOR_HIT", mesh.ray(Vector((1, 0, h / 2)), -X)[0], east))
    elif name.startswith("flat_stone"):
        anchors = [("ANCHOR_GRIP", mesh.ray(Vector((2, 0, h / 2)), -X)[0], level),
                   ("ANCHOR_GRIP_02", mesh.ray(Vector((-2, 0, h / 2)), X)[0], level),
                   ("ANCHOR_WORK", Vector((0, 0, h)), up),
                   ("ANCHOR_HIT", mesh.ray(Vector((0, 2, h / 2)), -Y)[0], frame(Y, Z))]
    elif name.startswith("flat_rock"):
        anchors = [(n, p, up) for n, p in seats_and_work(mesh)]
        anchors.append(("ANCHOR_APPROACH", Vector((anchors[0][1].x, front + 0.5, 0)), up))
    elif name.startswith("boulder"):
        anchors = [approach]
    elif name.startswith("mussel"):
        spots: list[Vector] = []
        # Five shells dropped from above onto the front half, sunk a few mm, aligned with the surface.
        for i, (x, y) in enumerate([(-0.17, 0.17), (-0.03, 0.25), (0.11, 0.16), (0.02, 0.08), (0.23, 0.07)], 1):
            point, normal = mesh.ray(Vector((x, y, 2)), -Z)
            yaw = Matrix.Rotation(radians(rng.uniform(-50, 50) + 90), 3, "Z") @ X
            turn = frame(normal, normal.cross(yaw.cross(normal)).cross(normal)).to_4x4()
            parts.append((f"PART_UNIT_{i:02d}", mussel(rng), Matrix.Translation(point + normal * 0.008) @ turn))
            spots.append(point + normal * 0.06)
        anchors = [approach, ("ANCHOR_REACH", sum(spots, Vector()) / 5, up)]
    return parts, anchors


def material(name: str) -> bpy.types.Material:
    """Get or create a flat Principled material with the brief's colour and roughness."""
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        if mat.node_tree is None:
            mat.use_nodes = True
        rgb, rough = MATERIALS[name]
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        for socket, value in (("Base Color", (*rgb, 1)), ("Roughness", rough), ("Metallic", 0.0)):
            bsdf.inputs[socket].default_value = value
        mat.diffuse_color = (*rgb, 1)
    return mat


def new_object(name: str, data: bpy.types.ID | None, parent: bpy.types.Object | None,
               collection: bpy.types.Collection) -> bpy.types.Object:
    """Create, link and parent one object (no operators, so no selection or active-object dependency)."""
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    obj.parent = parent
    return obj


def mesh_data(name: str, mesh: Mesh) -> bpy.types.Mesh:
    """Convert a Mesh into flat-shaded Blender mesh data with material slots."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(p) for p in mesh.v], [], mesh.t)
    slots = list(dict.fromkeys(mesh.m))
    for slot in slots:
        data.materials.append(material(slot))
    for poly, used in zip(data.polygons, mesh.m):
        poly.material_index, poly.use_smooth = slots.index(used), False
    data.update()
    return data


def assemble(name: str, offset: Vector = Vector()) -> tuple[bpy.types.Object, list[Part], list[Anchor]]:
    """Create the ASSET_<name> collection with root, meshes and anchors in the current scene."""
    parts, anchors = build(name)
    collection = bpy.data.collections.new(f"ASSET_{name}")
    bpy.context.scene.collection.children.link(collection)
    root = new_object(name, None, None, collection)
    root.location = offset
    for part, mesh, placement in parts:
        obj = new_object(part, mesh_data(part if part != "body" else f"{name}_body", mesh), root, collection)
        # Bake the placement into the vertices so every object ships with identity transforms (brief section 2).
        obj.data.transform(placement)
    for anchor, position, rotation in anchors:
        empty = new_object(anchor, None, root, collection)
        empty.empty_display_type, empty.empty_display_size = "PLAIN_AXES", max(stats(parts)[1]) * 0.1
        empty.location, empty.rotation_euler = position, rotation.to_euler()
    return root, parts, anchors


def empty_scene() -> None:
    """Start from a blank file; refuses to run inside an interactive session so no user data is lost."""
    if not bpy.app.background:
        raise RuntimeError("Run with --background: this script starts from an empty file.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0


def studio(points: list[Vector]) -> None:
    """Add the shared preview setup (camera, sun, fill, sand ground, EEVEE) framing the given points."""
    scene = bpy.context.scene
    # Orthographic camera along VIEW, centred and scaled on the projection of the points.
    right = (-VIEW).cross(Z).normalized()
    up = right.cross(-VIEW)
    u, v = [p.dot(right) for p in points], [p.dot(up) for p in points]
    centre = right * (min(u) + max(u)) / 2 + up * (min(v) + max(v)) / 2
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type, cam_data.ortho_scale = "ORTHO", max(max(u) - min(u), (max(v) - min(v)) * 16 / 9) * 1.15
    cam = new_object("cam", cam_data, None, scene.collection)
    cam.location, cam.rotation_euler = centre + VIEW * 60, VIEW.to_track_quat("Z", "Y").to_euler()
    cam_data.clip_end, scene.camera = 200, cam
    # Key sun from the front-left and a weak shadowless fill, identical for every preview.
    for name, energy, direction, shadow in (("sun", 2.6, (0.1, 0.65, 0.75), True), ("fill", 0.5, (0.9, -0.2, 0.4), False)):
        light = bpy.data.lights.new(name, "SUN")
        light.energy, light.angle, light.use_shadow = energy, radians(12), shadow
        new_object(name, light, None, scene.collection).rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    world = bpy.data.worlds.new("world")
    if world.node_tree is None:
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.8, 0.9, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = world
    # Sand ground slightly below Z = 0 to avoid z-fighting with the flat bases.
    sand = bpy.data.materials.new("preview_sand")
    if sand.node_tree is None:
        sand.use_nodes = True
    sand.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.638, 0.521, 0.366, 1)
    sand.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    ground = bpy.data.meshes.new("ground")
    ground.from_pydata([(-99, -99, -0.001), (99, -99, -0.001), (99, 99, -0.001), (-99, 99, -0.001)], [], [[0, 1, 2, 3]])
    ground.materials.append(sand)
    new_object("ground", ground, None, scene.collection)
    # Standard view transform keeps the material table colours recognisable.
    scene.render.engine, scene.view_settings.view_transform = "BLENDER_EEVEE", "Standard"
    scene.eevee.taa_render_samples = 16
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720


def render(stem: str) -> None:
    """Render <stem>_color.png and derive <stem>_gray.png from its Rec.709 luminance."""
    color = ROOT / "previews" / f"{stem}_color.png"
    bpy.context.scene.render.filepath = str(color)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(color))
    px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
    # Decode sRGB, weigh the channels, encode again.
    lin = np.where(px[:, :3] <= 0.04045, px[:, :3] / 12.92, ((px[:, :3] + 0.055) / 1.055) ** 2.4)
    y = lin @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    px[:, :3] = np.where(y <= 0.0031308, y * 12.92, 1.055 * y ** (1 / 2.4) - 0.055)[:, None]
    gray = bpy.data.images.new("gray", *image.size, alpha=True)
    gray.pixels = px.ravel()
    gray.filepath_raw, gray.file_format = str(color).replace("_color", "_gray"), "PNG"
    gray.save()
    bpy.data.images.remove(gray)
    bpy.data.images.remove(image)


def world_points(parts: list[Part], offset: Vector = Vector()) -> list[Vector]:
    """All mesh vertices of an asset in world space, for camera framing."""
    return [placement @ p + offset for _, mesh, placement in parts for p in mesh.v]


def mannequin(position: Vector) -> list[Vector]:
    """Grey 1.7 m block figure for scale; returns its extremes for framing."""
    mat = bpy.data.materials.new("preview_gray")
    if mat.node_tree is None:
        mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.2, 0.2, 0.2, 1)
    # (centre, size) of legs, torso, arms and head.
    boxes = [((-.1, 0, .375), (.14, .16, .75)), ((.1, 0, .375), (.14, .16, .75)), ((0, 0, 1.05), (.40, .24, .60)),
             ((-.27, 0, 1.0), (.11, .13, .62)), ((.27, 0, 1.0), (.11, .13, .62)), ((0, 0, 1.53), (.30, .30, .34))]
    for i, (c, s) in enumerate(boxes):
        box = hull([Vector(c) + Vector((a * s[0], b * s[1], d * s[2])) / 2 for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)])
        data = bpy.data.meshes.new(f"man_{i}")
        data.from_pydata([tuple(p) for p in box.v], [], box.t)
        data.materials.append(mat)
        new_object(f"man_{i}", data, None, bpy.context.scene.collection).location = position
    return [position + Vector((x, 0, z)) for x in (-.33, .33) for z in (0, 1.7)]


def lineup(stem: str, rows: list[list[str]], gap: float, figure: bool) -> None:
    """Render several assets together at one scale, one screen row per list (back row first)."""
    empty_scene()
    right = (-VIEW).cross(Z).normalized()
    toward = Vector((VIEW.x, VIEW.y, 0)).normalized()
    points: list[Vector] = []
    depth = 0.0
    for r, names in enumerate(rows):
        built = {n: build(n)[0] for n in names}
        # Screen width of each item = its extent along the camera's right axis.
        spans = {n: [p.dot(right) for p in world_points(built[n])] for n in names}
        deep = {n: [p.dot(toward) for p in world_points(built[n])] for n in names}
        widths = [max(s) - min(s) for s in spans.values()] + ([0.7] if figure and r == 0 else [])
        cursor = -(sum(widths) + gap * (len(widths) - 1)) / 2
        back = min(min(d) for d in deep.values())
        depth += -back if r else 0.0
        for n in names:
            offset = right * (cursor - min(spans[n])) + toward * depth
            assemble(n, offset)
            points += world_points(built[n], offset)
            cursor += max(spans[n]) - min(spans[n]) + gap
        if figure and r == 0:
            points += mannequin(right * (cursor + 0.35) + toward * depth)
        depth += max(max(d) for d in deep.values()) + gap * 2
    studio(points)
    render(stem)


def stats(parts: list[Part]) -> tuple[int, list[float]]:
    """Total triangles and overall bounding-box size of an asset."""
    pts = world_points(parts)
    return sum(len(m.t) for _, m, _ in parts), [max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3)]


ASSETS: list[str] = ["pebble_a", "pebble_b", "pebble_c", "flint_flake_a", "flint_flake_b", "flat_stone_a", "flat_stone_b",
                     "flat_rock_a", "flat_rock_b", "boulder_a", "boulder_b", "boulder_c", "curious_stone_a",
                     "curious_stone_b", "curious_stone_c", "mussel_rock_a"]

NOTES: str = """# Rock batch 1: notes

Blender {version}, run through the `bpy` module (Python). The `blender --background --python` command line was not tested.

| Asset | Triangles | X x Y x Z (m) | Materials | Anchors |
|---|---|---|---|---|
{rows}

Choices made (see the approved plan):
- Large rocks reach the minimum triangle count by splitting facets in their own plane, so the shape keeps few broad planes.
- `curious_stone_c` has a crystal face with three crystal points that break the silhouette; material colours follow the brief table.
- The hole of `curious_stone_b` points towards the 3/4 camera.
- Extra previews `lineup_small_*` show the hand-sized stones at a readable size.
- Previews use EEVEE (on Linux without a GPU it needs Mesa's software EGL), the Standard view transform; gray images are Rec.709 luminance.

Pending:
- Engine (Godot) import was not tested.
- `SOCKET_HANDLE` on the flake butt suits a knife or spear; a hatchet mount would need the handle across the flake.
- `ANCHOR_APPROACH` keeps rotation 0 as in the brief; the conventions say Wilson faces the asset root.
"""


def main() -> None:
    """Generate blend, GLB, previews, lineups and NOTES.md for every asset."""
    for folder in ("blend", "glb", "previews"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    (ROOT.parent / ".gdignore").touch()
    rows: list[str] = []
    for name in ASSETS:
        empty_scene()
        root, parts, anchors = assemble(name)
        # Save the asset alone first; preview objects are added only afterwards.
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blend" / f"{name}.blend"), compress=True)
        for obj in bpy.context.scene.objects:
            obj.select_set(obj == root or obj.parent == root)
        bpy.ops.export_scene.gltf(filepath=str(ROOT / "glb" / f"{name}.glb"), export_format="GLB", use_selection=True,
                                  export_yup=True, export_extras=True, export_apply=True,
                                  export_animations=False, export_cameras=False, export_lights=False)
        tris, size = stats(parts)
        used = sorted({m for _, mesh, _ in parts for m in mesh.m})
        rows.append(f"| {name} | {tris} | {' x '.join(f'{s:.3f}' for s in size)} | {', '.join(used)} | "
                    f"{', '.join(a for a, _, _ in anchors)} |")
        studio(world_points(parts))
        render(name)
    # Back row: landmarks and the 1.7 m figure; middle: medium rocks; front: hand-sized stones.
    lineup("lineup", [ASSETS[9:12], ["flat_rock_a", "flat_rock_b", "mussel_rock_a", "flat_stone_a", "flat_stone_b"],
                      ASSETS[:5] + ASSETS[12:15]], 0.25, True)
    lineup("lineup_small", [ASSETS[:5], ASSETS[12:15]], 0.04, False)
    (ROOT / "NOTES.md").write_text(NOTES.format(version=bpy.app.version_string, rows="\n".join(rows)), encoding="utf-8")


if __name__ == "__main__":
    main()
