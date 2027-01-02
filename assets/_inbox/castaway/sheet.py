"""Preview one batch with the game camera: one cell per model and the batch beside Wilson.

Run after generate_castaway.py:  python sheet.py <file stem> <model> [<model> ...]   (needs bpy and Pillow)
Example:  python sheet.py lote1 suitcase_luggage bucket

Scene, camera, light and grid come from content_pack/contact_sheet.py; nothing is copied.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT: Path = Path(__file__).resolve().parent
sys.path[:0] = [str(ROOT), str(ROOT.parent / "content_pack")]
import contact_sheet as cs  # noqa: E402  (bpy is imported in there)
import generate_castaway as pack  # noqa: E402

PT: dict[str, str] = {
    "suitcase_luggage": "mala", "umbrella_found_a": "guarda-chuva aberto", "umbrella_found_b": "guarda-chuva fechado",
    "bucket": "balde", "spoon_utensil": "colher", "tool_improvised_knife": "faca improvisada", "hammock": "rede",
    "sealed_metal_container": "lata lacrada", "sign_panel": "placa", "metal_scrap": "sucata", "garment_cloth_basic": "roupa",
    "bowling_ball_rare": "bola de boliche",
    "food_skewer": "espeto", "cooking_grate_support": "grelha", "coconut_meat_piece": "pedaço de coco",
    "fish_food_small_medium": "peixe", "food_piece_generic": "porção de comida", "tool_improvised_hammer": "martelo",
    "tool_handle_prepared": "cabo", "tool_head_heavy_stone": "pedra pesada", "digging_stick": "vara de cavar",
    "sleeping_mat": "esteira", "stool_crude": "banquinho", "bench_simple": "banco", "display_shelf": "prateleira",
    "bone_flute": "flauta de osso", "husk_ball": "bola de casca", "conch_horn": "concha que soa", "log_long": "tronco longo",
    "post_wood": "poste", "beam_wood": "viga", "brace_wood": "escora"}


def main(stem: str, names: list[str]) -> None:
    """Render the cells and the scale picture, then stack them in previews/<stem>.png."""
    cells = []
    for name in names:
        cs.new_scene()
        placed = cs.put(name, cs.facing(0, 0))
        file = cs.TMP / f"{name}.png"
        cs.shot(cs.corners(placed), file, (440, 330), 0.86)
        x, y, z = pack.common.size_of(pack.ASSETS[name][0]())
        cells.append((file, PT.get(name, name), f"{name} · {x:.2f} × {y:.2f} × {z:.2f} m"))
    cs.grid(cells, min(4, len(cells)), f"Bloco 2, {stem}: câmera do jogo, cada objeto de perto", ROOT / "previews" / f"{stem}.png")
    # Scale picture: everything on the sand around Wilson, big things behind.
    cs.new_scene()
    placed, x, far = [], 0.6, -2.6
    for name in sorted(names, key=lambda n: pack.common.size_of(pack.ASSETS[n][0]())[0]):
        wide = pack.common.size_of(pack.ASSETS[name][0]())[0]
        if wide > 1.2:
            placed += cs.put(name, cs.facing(far + wide / 2, 1.3))
            far += wide + 0.4
        else:
            placed += cs.put(name, cs.facing(x + wide / 2, -0.2))
            x += wide + 0.22
    placed += cs.wilson(0.0, 0.0, 20)
    cs.shot(cs.corners(placed), ROOT / "previews" / f"{stem}_escala.png", (1600, 800), 0.92)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
