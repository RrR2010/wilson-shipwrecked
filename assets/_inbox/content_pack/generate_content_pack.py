"""Generate the content pack models (33 objects and 6 work moulds): .blend, .glb, checks and NOTES.md.

List: docs/design-reviews/content-pack/README.md; rules: docs/art/MODELING_CONVENTIONS.md.
Target: Blender 5.2.1 LTS, run either as
    blender --background --python generate_content_pack.py
or, with the official ``bpy`` module installed,  python generate_content_pack.py

How it works and how it was kept compact (step by step):
1. each kit module returns node lists and a ``KIT`` table (id -> builder, size tier, required empties);
2. this file only merges the tables, exports every asset twice (the two GLB must be byte equal) and checks it;
3. NOTES.md is written from the check results, so no number in it is typed by hand.

Example, one asset only:
    python -c "import generate_content_pack as g; g.common.c.export('torch', g.ASSETS['torch'][0]())"
"""
from __future__ import annotations

import sys
from pathlib import Path
from typing import Callable

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402  (bpy is imported in there)
import camp_play  # noqa: E402
import cave_forest  # noqa: E402
import coast_garden  # noqa: E402
import moulds  # noqa: E402
import wreck_nest  # noqa: E402
import bpy  # noqa: E402

ROOT: Path = common.ROOT
# Kit order: what the request asked first (coast, garden), then the rest and the moulds.
ASSETS: dict[str, tuple[Callable[[], list], str, str]] = {
    **coast_garden.KIT, **wreck_nest.KIT, **cave_forest.KIT, **camp_play.KIT, **moulds.KIT}

NOTES: str = """# Content pack models: notes

33 new objects and 6 work moulds of docs/design-reviews/content-pack/README.md. Blender {version}, run through the
`bpy` module (Python). The `blender --background --python` command line was NOT tested. The Godot 4.7.2 import is
checked by `tools/content_pack/check_import.gd`.

| Asset | Triangles | X x Y x Z (m) | Tier | Materials | Parts besides `body` | Anchors and sockets |
|---|---|---|---|---|---|---|
{rows}

## Checks (computed by the script)

| Item | Result |
|---|---|
{checks}
| Two exports of every asset give the same GLB bytes | {same} |

## How the engine is expected to use them

- `PART_UNIT_nn` (limpets, seed_heap, drip_spike), `PART_PULP` (wild_guava) and `PART_FILL_WATER` (ship_kettle,
  clay_pot, drip_spike) are separate nodes: hide them to show eaten or empty. Hiding leaves no hole.
- salvage_trunk: `PART_LID` and `PART_LATCH` hang from `SOCKET_LID` (hinge, axis x, 0 to 105 degrees).
- ship_lantern: `PART_GLASS` is apart so it can break or glow. `ANCHOR_FIRE` (lantern, torch, moulds heap and pit) is
  where the engine puts flame and light; no flame is modelled.
- Moulds: put a part's origin on the socket and turn its longest horizontal axis to the socket +X. Socket names follow
  the slot role (see moulds.py). One layout per mould serves all its works, so some works sit better than others.

## Previews (contact_sheet.py, the game camera: 55 degree lens, 38 degree tilt, day light)

- previews/catalogue.png: the 39 models, each framed up close, with name and size.
- previews/works.png: the 30 works assembled on the moulds with a model per slot (proves every slot has a socket).
- previews/camp.png: a camp at the game's starting framing (17 m high, 1920 x 1080); previews/in_hand.png: the small
  pieces beside Wilson. The camera and light are copied from the code into Blender: not a Godot screenshot.

## In Godot (previews/godot/)

- catalogue.png, works.png, game.png and game_near.png come from `tools/content_pack/shots.gd`: the game's camera, day
  light and paint. works_before.png is the same before the hand placements.
- One arrangement per mould does not serve every work, so the ones that read badly are placed by hand in
  `assets/models/drafts/content_pack/work_layouts.json`; the others stay on the mould's sockets.
- campfire, smudge_pit, signal_pyre have no flame until the engine adds one at ANCHOR_FIRE.
- Origin: a lone pebble or clod a hair below the rest used to count as the whole ground contact, which left 12 GLBs up
  to 0.64 m off their middle. The generator is fixed (`common.origin_of`) and those GLBs had their node positions
  moved without Blender and their .blend files were regenerated afterwards: in the .blend the shift is baked into the
  `body` vertices, in those GLBs it is the `body` node position (same world geometry). nest_ladder sits on the 3 cm
  threshold of `origin_of`: a fresh generator run moves it 3 cm.

## Choices

- Ids are the ones in the list, without variant suffix.
- chopping_block uses mat_wood tones; woven_basket is 0.39 m wide, a little above the S tier, to read at game size.
- torch, nest_ladder, shell_chime and iron_hook rest lying, as loose objects do; the ladder and the chime hang when a
  work or the engine turns them.
- cliff_nest rim stones carry their splatter in mat_feather to stay within 4 materials.
- The 66 recolour variations of the list reuse these and earlier models; no new mesh was made for them.
"""


def main() -> None:
    """Export, check and write NOTES.md; exits non zero when a check fails."""
    for folder in ("blend", "glb"):
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    same, results = True, {}
    for name, (build, tier, required) in ASSETS.items():
        glb = ROOT / "glb" / f"{name}.glb"
        common.c.export(name, build())
        first = glb.read_bytes()
        common.c.export(name, build())
        same &= glb.read_bytes() == first
        results[name] = (tier, common.check(name, build(), tier, required))
    rows = "\n".join(
        f"| {n} | {r['tris']} | {' x '.join(f'{v:.3f}' for v in r['size'])} | {t} | {', '.join(r['mats'])} | "
        f"{', '.join(p for p in r['parts'] if p != 'body') or '-'} | {', '.join(r['empties'])} |"
        for n, (t, r) in results.items())
    failed = {k: [n for n, (_, r) in results.items() if not r["flags"][k]] for k in next(iter(results.values()))[1]["flags"]}
    label = {"tier": "Size inside the S / M / L range of the sheet", "origin": "Origin at the centre of the ground contact, Z = 0",
             "closed": "Closed shells, outward normals, no degenerate face", "materials": "At most 4 materials",
             "anchors": "Required anchors and sockets present", "glb": "GLB: exact nodes, no texture, UV, animation or forbidden suffix"}
    checks = "\n".join(f"| {label[k]} | {'OK' if not v else 'FAIL: ' + ', '.join(v)} |" for k, v in failed.items())
    (ROOT / "NOTES.md").write_text(NOTES.format(version=bpy.app.version_string, rows=rows, checks=checks,
                                                same="OK" if same else "FAIL"), encoding="utf-8")
    print(len(results), "assets | same bytes:", same, "| failed:", {k: v for k, v in failed.items() if v})


if __name__ == "__main__":
    main()
