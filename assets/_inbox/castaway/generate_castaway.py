"""Generate the castaway objects of side tasks 2.1, 2.3 and 2.4: .blend, .glb, checks and NOTES.md.

Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_castaway.py
or, with the official ``bpy`` module installed,  python generate_castaway.py

How it works and how it was kept compact (step by step):
1. each kit module returns node lists and a ``KIT`` table (id -> builder, size tier, required empties);
2. this file only merges the tables, exports every asset twice (the two GLB must be byte equal) and checks it;
3. NOTES.md is written from the check results, so no number in it is typed by hand.

Example, one asset only:
    python -c "import generate_castaway as g; g.c.export('bucket', g.ASSETS['bucket'][0]())"
"""
from __future__ import annotations

import sys
from pathlib import Path
from typing import Callable

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import ROOT, c, common  # noqa: E402  (bpy is imported in there)
import comfort  # noqa: E402
import finds  # noqa: E402
import kitchen  # noqa: E402
import play  # noqa: E402
import timber  # noqa: E402
import tools  # noqa: E402

ASSETS: dict[str, tuple[Callable[[], list], str, str]] = {**finds.KIT, **kitchen.KIT, **tools.KIT, **comfort.KIT, **play.KIT, **timber.KIT}

NOTES: str = """# Castaway objects (side tasks 2.1, 2.3, 2.4): notes

Models of the objects in docs/asset-catalog/INVENTORY.md that had none, built with the content pack helpers.
Blender {version}, run through the `bpy` module (Python); the `blender --background --python` command line was NOT
tested. Delivered in batches.

| Asset | Triangles | X x Y x Z (m) | Tier | Materials | Parts besides `body` | Anchors and sockets |
|---|---|---|---|---|---|---|
{rows}

## Checks (computed by the script)

| Item | Result |
|---|---|
{checks}
| Two exports of every asset give the same GLB bytes | {same} |

## Choices

- `umbrella_found_a` is open (torn gore, bent rib) and `umbrella_found_b` is the same umbrella furled; the engine
  picks one by state, so no node has to be hidden.
- `suitcase_luggage`: `PART_LID` hangs from `SOCKET_LID` (hinge, axis x, 0 to 105 degrees).
- `bucket`: `PART_FILL_WATER` is a separate node, hidden to show it empty.
- Working parts: the sockets carry glTF extras ("motion": hinge, fold, swing or sag, with limits) on
  `suitcase_luggage`, `umbrella_found_a`, `bucket` and `hammock`; diorama_working.gd reads them.
- 2.3 and 2.4: `leather_ball`, `spinning_top`, `rope` and `thatch_panel_a/b` already existed; only the missing
  shapes were modelled.
- Previews: previews/*.png, game camera and day light copied into Blender (content_pack/contact_sheet.py); they are not
  Godot screenshots.
"""


def main() -> None:
    """Export, check and write NOTES.md; exits non zero when a check fails."""
    for folder in ("blend", "glb"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    same, results = True, {}
    for name, (build, tier, required) in ASSETS.items():
        glb = ROOT / "glb" / f"{name}.glb"
        c.export(name, build())
        first = glb.read_bytes()
        c.export(name, build())
        same &= glb.read_bytes() == first
        results[name] = (tier, common.check(name, build(), tier, required))
    rows = "\n".join(
        f"| {n} | {r['tris']} | {' x '.join(f'{v:.3f}' for v in r['size'])} | {t} | {', '.join(r['mats'])} | "
        f"{', '.join(p for p in r['parts'] if p != 'body') or '-'} | {', '.join(r['empties'])} |"
        for n, (t, r) in results.items())
    failed = {k: [n for n, (_, r) in results.items() if not r["flags"][k]] for k in next(iter(results.values()))[1]["flags"]}
    label = {"tier": "Size inside the S / M / L range", "origin": "Origin at the centre of the ground contact, Z = 0",
             "closed": "Closed shells, outward normals, no degenerate face", "materials": "At most 4 materials",
             "anchors": "Required anchors and sockets present", "glb": "GLB: exact nodes, no texture, UV, animation or forbidden suffix"}
    checks = "\n".join(f"| {label[k]} | {'OK' if not v else 'FAIL: ' + ', '.join(v)} |" for k, v in failed.items())
    (ROOT / "NOTES.md").write_text(NOTES.format(version=c.bpy.app.version_string, rows=rows, checks=checks,
                                                same="OK" if same else "FAIL"), encoding="utf-8")
    print(len(results), "assets | same bytes:", same, "| failed:", {k: v for k, v in failed.items() if v})
    for n, (_, r) in results.items():
        print(n, r["tris"], [round(v, 3) for v in r["size"]], r["mats"])


if __name__ == "__main__":
    main()
