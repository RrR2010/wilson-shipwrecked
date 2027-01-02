"""Measured mesh checks for exported GLB assets (read only: nothing is repaired).

Examples (both forms work, the second one needs the `bpy` module):
    blender --background --python tools/blender/check_mesh.py -- assets/models/props/salvage_chest.glb
    python tools/blender/check_mesh.py palm.glb --class vegetation --sheet "leaf*" --require ANCHOR_GRIP
    python tools/blender/check_mesh.py --self-test          # builds broken meshes and proves each check fires

Exit code 0 means no errors (warnings are allowed), 1 means at least one error.
"""
# How it works and how it was kept compact:
# 1. Import one GLB into an empty scene, so the exported file is measured and not the .blend.
# 2. Weld vertices per object, because glTF splits them at flat edges; topology checks need them joined.
# 3. Split each mesh into connected shells once; volume, open-edge and floating-part checks reuse them.
# 4. Every check appends to one `Report`, so there is a single place for counting and printing.
# 5. Hinged sockets (glTF extras of MODELING_CONVENTIONS.md, section 3) are rotated over their range in steps.
# 6. The self-test reuses the same `check_file` entry point on small generated examples.
from __future__ import annotations

import argparse
import fnmatch
import json
import math
import re
import sys
import tempfile
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

# `bpy` must come first: the other Blender modules only exist after it is loaded.
import bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# Triangle ranges from docs/VISUAL_GUIDE.md: guardrails, so they only ever warn.
CLASSES: dict[str, tuple[int, int]] = {"small": (20, 300), "common": (100, 1000), "vegetation": (300, 2000), "character": (0, 8000)}
# Godot import suffixes (docs/art/MODELING_CONVENTIONS.md, section 1): `loop`/`cycle` need no separator.
SUFFIX = re.compile(r"([-_$](col|convcol|colonly|convcolonly|rigid|navmesh|occ|occonly|vehicle|wheel|noimp|alpha|vcol)|loop|cycle)$")
TOLERANCE_GROUND, TOLERANCE_GAP, WELD = 0.002, 0.005, 1e-5
# Hinge sweep: angle step in degrees, and how close to the axis a still face counts as the pin itself.
SWEEP_STEP, PIVOT_CLEAR = 5, 0.02


@dataclass
class Report:
    """Findings of one file: check name -> offending items."""

    path: str
    triangles: int = 0
    errors: dict[str, list[str]] = field(default_factory=lambda: defaultdict(list))
    warnings: dict[str, list[str]] = field(default_factory=lambda: defaultdict(list))

    def lines(self) -> list[str]:
        """Human-readable summary, at most five items per check."""
        status = "FAIL" if self.errors else "PASS"
        out = [f"{status} {self.path} ({self.triangles} triangles)"]
        for label, found in (("error", self.errors), ("warning", self.warnings)):
            out += [f"  {label}: {name} [{len(items)}] {', '.join(items[:5])}" for name, items in sorted(found.items())]
        return out


def load(path: Path) -> list[bpy.types.Object]:
    """Import a GLB into an empty scene and return its objects, without the importer's bone-shape helpers."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [o for o in bpy.context.scene.objects if not any(c.name == "glTF_not_exported" for c in o.users_collection)]


def shells(bm: bmesh.types.BMesh) -> list[list[bmesh.types.BMFace]]:
    """Connected groups of faces (flood fill across shared edges)."""
    seen: set[bmesh.types.BMFace] = set()
    groups = []
    for face in bm.faces:
        if face in seen:
            continue
        group, stack = [], [face]
        seen.add(face)
        while stack:
            current = stack.pop()
            group.append(current)
            fresh = [f for e in current.edges for f in e.link_faces if f not in seen]
            seen.update(fresh)
            stack += fresh
        groups.append(group)
    return groups


def volume(group: list[bmesh.types.BMFace]) -> float:
    """Signed volume of a closed shell: negative means its normals point inward."""
    return sum(f.verts[0].co.dot(f.verts[i].co.cross(f.verts[i + 1].co)) / 6 for f in group for i in range(1, len(f.verts) - 1))


def detached(parts: list[tuple[str, list[Vector], BVHTree]]) -> list[str]:
    """Names of shells that neither cross nor come within TOLERANCE_GAP of the largest connected cluster."""
    def touches(a: tuple, b: tuple) -> bool:
        return bool(a[2].overlap(b[2])) or any(t.find_nearest(v, TOLERANCE_GAP)[0] for s, t in ((a, b[2]), (b, a[2])) for v in s[1])

    clusters: list[list[int]] = []
    for index, part in enumerate(parts):
        linked = [c for c in clusters if any(touches(part, parts[other]) for other in c)]
        clusters = [c for c in clusters if c not in linked] + [sum(linked, [index])]
    main = max(clusters, key=len, default=[])
    return [parts[i][0] for c in clusters if c is not main for i in c]


def check_weights(obj: bpy.types.Object, report: Report) -> None:
    """Skinned meshes: 1 to 4 influences per vertex, summing to 1."""
    for vertex in obj.data.vertices:
        weights = [g.weight for g in vertex.groups if g.weight > 1e-4]
        problem = "unweighted" if not weights else "over 4 weights" if len(weights) > 4 else "weights do not sum to 1" if abs(sum(weights) - 1) > 1e-2 else ""
        if problem:
            report.errors[problem].append(f"{obj.name}#{vertex.index}")


def sweep(objects: list[bpy.types.Object], report: Report) -> None:
    """Rotate every `SOCKET_*` tagged `motion: hinge` (about its local X) and report where it newly cuts still meshes."""
    meshes = [o for o in objects if o.type == "MESH"]
    # Only object sockets: rig-like `PART_*` hinges (eyelids, legs, wings) overlap the body by design.
    for hinge in (o for o in objects if o.get("motion") == "hinge" and o.name.startswith("SOCKET_")):
        moving = [o for o in meshes if hinge in ancestors(o)]
        still = [(o, tree_of(o, Matrix())) for o in meshes if o not in moving]
        origin, axis = hinge.matrix_world.translation, hinge.matrix_world.to_3x3().col[0].normalized()
        # Faces on the axis are pins or knuckles: the moving part is meant to turn around them.
        pins = {(o.name, p.index) for o, _ in still for p in o.data.polygons if (o.matrix_world @ p.center - origin).cross(axis).length <= PIVOT_CLEAR}

        def crossed(angle: int) -> set[tuple[str, int]]:
            """Still faces cut by the moving parts at this angle."""
            turn = hinge.matrix_world @ Matrix.Rotation(math.radians(angle), 4, "X") @ hinge.matrix_world.inverted()
            return {(o.name, pair[1]) for part in moving for o, tree in still for pair in tree_of(part, turn).overlap(tree)}

        # Contact that already exists at rest (a latch sitting on the box) is intended too.
        allowed = pins | crossed(0)
        hits = [a for a in range(int(hinge.get("min_deg", 0)), int(hinge.get("max_deg", 0)) + 1, SWEEP_STEP) if crossed(a) - allowed]
        if hits:
            report.errors["moving part crosses a still one"].append(f"{hinge.name}: {len(hits)} angles from {hits[0]} to {hits[-1]} deg")


def ancestors(obj: bpy.types.Object) -> list[bpy.types.Object]:
    """Parents of an object, nearest first."""
    return [obj.parent, *ancestors(obj.parent)] if obj.parent else []


def tree_of(obj: bpy.types.Object, move: Matrix) -> BVHTree:
    """BVH of a mesh object in world space, after applying `move`."""
    matrix = move @ obj.matrix_world
    return BVHTree.FromPolygons([matrix @ v.co for v in obj.data.vertices], [list(p.vertices) for p in obj.data.polygons])


def check_file(path: Path, args: argparse.Namespace) -> Report:
    """Run every check on one GLB."""
    report = Report(str(path))
    objects = load(path)
    meshes = [o for o in objects if o.type == "MESH"]
    materials = {m.name for o in meshes for m in o.data.materials if m}
    lowest, parts = float("inf"), []

    # Names: Godot reads suffixes on nodes, meshes and materials; ".001" means a duplicate slipped in.
    for name in [o.name for o in objects] + [o.data.name for o in meshes] + list(materials):
        if SUFFIX.search(name):
            report.errors["Godot import suffix"].append(name)
        if re.search(r"\.\d{3}$", name):
            report.errors["numbered duplicate name"].append(name)

    # Roots: exactly one, at the origin, no rotation, scale 1.
    roots = [o for o in objects if o.parent is None]
    if len(roots) != 1:
        report.errors["expected one root"].append(", ".join(o.name for o in roots))
    for root in roots:
        location, rotation, scale = root.matrix_world.decompose()
        if location.length > 1e-4 or abs(rotation.angle) % 6.2831 > 1e-3 or (scale - Vector((1, 1, 1))).length > 1e-4:
            report.errors["root transform is not identity"].append(root.name)

    for obj in meshes:
        any(m.type == "ARMATURE" for m in obj.modifiers) and check_weights(obj, report)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.transform(obj.matrix_world)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=WELD)
        bm.faces.ensure_lookup_table()
        report.triangles += sum(len(f.verts) - 2 for f in bm.faces)
        lowest = min([lowest] + [v.co.z for v in bm.verts])
        sheet = any(fnmatch.fnmatch(obj.name, pattern) for pattern in args.sheet)
        counts = {
            "zero-area faces": sum(f.calc_area() < 1e-9 for f in bm.faces),
            "loose vertices or edges": sum(not v.link_faces for v in bm.verts) + sum(not e.link_faces for e in bm.edges),
            "open edges (declare real sheets with --sheet)": 0 if sheet else sum(len(e.link_faces) == 1 for e in bm.edges),
        }
        for name, count in counts.items():
            if count:
                report.errors[name].append(f"{obj.name}: {count}")
        crowded = sum(len(e.link_faces) > 2 for e in bm.edges)
        if crowded:
            report.warnings["edges with 3+ faces"].append(f"{obj.name}: {crowded}")
        # A mirrored object flips the winding, so the expected sign of the volume flips too.
        mirrored = obj.matrix_world.determinant() < 0
        for number, group in enumerate(shells(bm)):
            closed = all(len(e.link_faces) == 2 for f in group for e in f.edges)
            signed = volume(group) if closed else 0.0
            if abs(signed) > 1e-9 and (signed < 0) != mirrored:
                report.errors["inside-out shell (or internal cavity)"].append(f"{obj.name}[{number}]")
            points = list({v.co.copy().freeze() for f in group for v in f.verts})
            index = {p: i for i, p in enumerate(points)}
            tree = BVHTree.FromPolygons(points, [[index[v.co.copy().freeze()] for v in f.verts] for f in group])
            parts.append((f"{obj.name}[{number}]", points, tree))
        bm.free()

    # Whole-asset checks: materials, textures, ground contact, anchors, budget and floating parts.
    limit = args.max_materials or (9 if args.asset_class == "character" else 4)
    if len(materials) > limit:
        report.errors[f"more than {limit} materials"] += sorted(materials)
    if bpy.data.images and not args.allow_textures:
        report.warnings["embedded images"] += [i.name for i in bpy.data.images]
    if meshes and not args.no_ground and abs(lowest) > TOLERANCE_GROUND:
        report.errors["not resting on the ground (z = 0)"].append(f"lowest point {lowest:.4f} m")
    sweep(objects, report)
    required = {name for item in args.require for name in item.split(",") if name}
    missing = sorted(required - {o.name for o in objects})
    if missing:
        report.errors["missing required node"] += missing
    low, high = CLASSES.get(args.asset_class, (0, sys.maxsize))
    if not low <= report.triangles <= high:
        report.warnings[f"triangles outside {args.asset_class} range {low}-{high}"].append(str(report.triangles))
    loose = detached(parts)
    if loose:
        report.warnings["parts that touch nothing"] += loose
    return report


def self_test(parser: argparse.ArgumentParser) -> int:
    """Export tiny good and broken examples and assert that each one triggers exactly the expected check."""
    def cube(name: str = "box", at: tuple[float, float, float] = (0, 0, 0.5)) -> bpy.types.Object:
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
        obj = bpy.context.object
        obj.name = obj.data.name = name
        obj.data.transform(Matrix.Translation(at))
        return obj

    def edit(obj: bpy.types.Object, operation) -> None:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        operation(bm)
        bm.to_mesh(obj.data)
        bm.free()

    def swing(low: int, high: int) -> None:
        body, bar = cube("body"), cube("PART_BAR", (0, 0, 0))
        bar.data.transform(Matrix.Translation((0, 0.45, 0)) @ Matrix.Diagonal((0.1, 0.9, 0.1, 1)))
        hinge = bpy.data.objects.new("SOCKET_LID", None)
        bpy.context.scene.collection.objects.link(hinge)
        hinge.parent, hinge.location, bar.parent = body, (0, 0, 1.053), hinge
        hinge["motion"], hinge["min_deg"], hinge["max_deg"] = "hinge", low, high

    # example name -> (builder, expected error or warning; None means it must pass clean)
    cases = {
        "good": (lambda: cube(), None),
        "inverted": (lambda: edit(cube(), lambda bm: bmesh.ops.reverse_faces(bm, faces=bm.faces)), "inside-out"),
        "open": (lambda: edit(cube(), lambda bm: (bm.faces.ensure_lookup_table(), bm.faces.remove(bm.faces[0]))), "open edges"),
        "suffix": (lambda: cube("box_col"), "suffix"),
        "floating": (lambda: cube(at=(0, 0, 0.8)), "ground"),
        "two_parts": (lambda: setattr(cube("lid", (3, 0, 0.5)), "parent", cube()), "touch nothing"),
        "hinge_free": (lambda: swing(0, 90), None),
        "hinge_crossing": (lambda: swing(-90, 0), "crosses"),
    }
    failed = 0
    with tempfile.TemporaryDirectory() as folder:
        for name, (build, expected) in cases.items():
            bpy.ops.wm.read_factory_settings(use_empty=True)
            build()
            path = Path(folder) / f"{name}.glb"
            bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_extras=True)
            report = check_file(path, parser.parse_args([]))
            found = list(report.errors) + list(report.warnings)
            ok = not found if expected is None else any(expected in item for item in found)
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'} self-test {name}: expected {expected or 'clean'}, found {found or 'clean'}")
    return 1 if failed else 0


def main() -> int:
    """Parse arguments, check every file, print the report and return the exit code."""
    parser = argparse.ArgumentParser(description="Measured checks for exported GLB assets.")
    parser.add_argument("files", nargs="*", type=Path)
    parser.add_argument("--class", dest="asset_class", choices=tuple(CLASSES), default="")
    parser.add_argument("--max-materials", type=int, help="default: 4, or 9 for the character class")
    parser.add_argument("--sheet", action="append", default=[], help="object name pattern allowed to have open edges")
    parser.add_argument("--require", action="append", default=[], help="node names that must exist: repeat or separate by commas")
    parser.add_argument("--no-ground", action="store_true", help="for things that do not rest on z = 0")
    parser.add_argument("--allow-textures", action="store_true")
    parser.add_argument("--json", type=Path, help="also write the findings to this file")
    parser.add_argument("--self-test", action="store_true")
    # Under Blender the script arguments follow "--"; under plain Python they follow the script name.
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
    if args.self_test:
        return self_test(parser)
    if not args.files or any(not f.is_file() for f in args.files):
        parser.error("give one or more existing .glb files")
    reports = [check_file(f, args) for f in args.files]
    print("\n".join(line for r in reports for line in r.lines()))
    if args.json:
        args.json.write_text(json.dumps([vars(r) for r in reports], indent=2), encoding="utf-8")
    return 1 if any(r.errors for r in reports) else 0


if __name__ == "__main__":
    sys.exit(main())
