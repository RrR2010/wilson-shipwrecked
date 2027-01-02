"""Preview the island kit with the game camera: one labelled cell per model and all of them beside Wilson.

Run after generate_island_kit.py:  python sheet.py   (needs bpy and Pillow)

How it works and how it was kept compact (step by step):
1. scene, camera, light, grid and Wilson come from content_pack/contact_sheet.py, nothing is copied;
2. one loop renders a close cell per model; one layout table places the whole set around Wilson.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path[:0] = [str(ROOT), str(ROOT.parent / "content_pack")]
import contact_sheet as cs  # noqa: E402  (bpy is imported in there)
import generate_island_kit as kit  # noqa: E402

# id -> (Portuguese label, x, y, turn) of the group picture.
LAYOUT: dict[str, tuple[str, float, float, float]] = {
    "fishing_rod": ("vara de pesca", -1.9, 1.0, 180), "fishing_float": ("boia", -0.75, 0.55, 200),
    "spear": ("lança", -1.8, 0.35, 190), "shovel": ("pá", -1.25, -0.35, 195),
    "stone_knife": ("faca de pedra", -0.5, -0.5, 200), "leaf_bed": ("cama de folhas", 1.7, 0.95, 195),
    "oar": ("remo", 1.75, 0.05, 185), "broken_guitar": ("violão quebrado", 1.15, -0.55, 200)}


def main() -> None:
    """Render the close cells, the group with Wilson and nothing else."""
    cells = []
    for name, (label, *_) in LAYOUT.items():
        cs.new_scene()
        placed = cs.put(name, cs.facing(0, 0))
        file = cs.TMP / f"{name}.png"
        cs.shot(cs.corners(placed), file, (440, 330), 0.9)
        x, y, z = kit.common.size_of(kit.ASSETS[name][0]())
        cells.append((file, label, f"{name} · {x:.2f} × {y:.2f} × {z:.2f} m"))
    (ROOT / "previews").mkdir(exist_ok=True)
    cs.grid(cells, 2, "Ilha: objetos novos (câmera do jogo)", ROOT / "previews" / "kit.png")
    cs.new_scene()
    placed = [o for name, (_, x, y, turn) in LAYOUT.items() for o in cs.put(name, cs.facing(x, y, turn))]
    placed += cs.wilson(0.0, 0.0, 20)
    cs.shot(cs.corners(placed), ROOT / "previews" / "kit_scale.png", (1600, 900), 0.94)


if __name__ == "__main__":
    main()
