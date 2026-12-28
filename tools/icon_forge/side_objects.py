"""Icons of the castaway objects of side tasks 2.1 and 2.3 that had none, one per id (task 7.1).

Kept apart from ``objects.py`` because ``build.py`` requires that table to match the content pack exactly.

How it works and how it was kept compact (step by step):
1. every icon is one entry of ``CASTAWAY`` drawn with the shared kit (same outline, palette and 128 grid);
2. long thin things are drawn upright and turned as a group, so they fill the square on the diagonal;
3. running the file writes the SVG files; ``--sheet FILE`` also rasterises them at 96 and 32 px for review.

Example:
    python tools/icon_forge/side_objects.py --sheet /tmp/castaway_icons.png
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import C, D, E, HUE as H, INK, L, P, R, T, gleam, svg, turn  # noqa: E402

OUT: Path = Path(__file__).resolve().parents[2] / "assets" / "icons" / "objects"


def wraps(x: float, *ys: float, half: float = 12) -> str:
    """Fibre turns around an upright stick at ``x``."""
    return "".join(T(f"M{x - half} {y}L{x + half} {y + 3}", H["straw"], 4) for y in ys)


def stone(points: str, *marks: str) -> str:
    """Faceted grey lump."""
    return P(points, H["stone"]) + "".join(marks)


CASTAWAY: dict[str, str] = {
    "suitcase_luggage": P("M46 42V28Q46 20 54 20H74Q82 20 82 28V42") + R(12, 40, 104, 72, H["brown"], 10)
    + T("M36 44V108", H["dark_brown"], 7) + T("M92 44V108", H["dark_brown"], 7) + R(27, 56, 18, 14, H["gold"], 3)
    + R(83, 56, 18, 14, H["gold"], 3) + P("M50 78L74 72L80 92L56 98Z", H["cream"], w=5),
    "umbrella_found": T("M64 60V100Q64 114 52 114Q42 114 42 104", H["wood"], 7)
    + P("M10 66C12 32 36 12 64 12C92 12 116 32 118 66C106 56 94 56 91 66C82 56 68 56 64 66C60 56 46 56 37 66C34 56 22 56 10 66Z", H["red"])
    + P("M64 12C46 22 38 44 37 66C46 56 60 56 64 66Z", H["cream"], w=5) + P("M64 12C82 22 90 44 91 66C106 56 114 58 118 66C114 34 92 14 64 12Z", H["cream"], w=5),
    "bucket": L("M26 50C24 4 104 4 102 50", INK, 9) + P("M24 50L36 114H92L104 50Z", H["wood"]) + E(64, 50, 40, 13, H["water"])
    + L("M31 78C52 88 76 88 97 78", H["rust"], 10) + L("M35 100C54 108 74 108 93 100", H["rust"], 10),
    "sealed_metal_container": R(28, 30, 72, 86, H["rust"], 9) + E(64, 30, 40, 12, H["dark_brown"]) + L("M28 62H100M28 94H100", INK, 7)
    + T("M64 26L84 34V56", H["gold"], 6) + C(84, 66, 10, H["red"]),
    "sign_panel": T("M60 74V116", H["dark"], 14) + P("M8 24H120L108 52L118 84H8Z", H["wood"]) + L("M14 44H44M86 66H108", H["dark_brown"], 4)
    + P("M26 46H64V34L96 55L64 76V62H26Z", H["red"]),
    "metal_scrap": P("M12 82L30 30L66 40L78 18L116 66L96 74L104 106L48 112L54 94Z", H["rust"]) + P("M44 76L112 50L74 96Z", H["grey_white"])
    + D([(32, 48), (34, 80), (66, 56), (90, 96)], 6),
    "garment_cloth_basic": P("M44 14L14 32L28 58L40 50V114H88V50L100 58L114 32L84 14C78 30 50 30 44 14Z", H["cream"])
    + L("M42 60H86M42 80H86M42 100H86", H["red"], 11) + L("M22 45L34 38M94 38L106 45", H["red"], 10),
    "bowling_ball_rare": C(64, 64, 52, H["blue"]) + D([(64, 40), (87, 46), (72, 62)], 8) + gleam(28, 40, 1.4)
    + L("M20 88C44 76 76 100 104 96", H["white"], 7),
    "spoon_utensil": turn(42, T("M64 66V118", H["wood"], 11), E(64, 38, 27, 34, H["wood"]), E(64, 40, 15, 21, H["tan"], w=4), wraps(64, 96, 106, half=9)),
    "food_skewer": turn(-38, T("M6 64H122", H["wood"], 5), R(22, 44, 26, 40, H["flesh"], 8), R(52, 42, 26, 44, H["pink"], 8),
                        R(82, 44, 26, 40, H["flesh"], 8), L("M30 52L40 62M62 70L70 78M90 54L98 62", H["charred"], 7)),
    "cooking_grate_support": E(26, 96, 20, 17, H["stone"]) + E(102, 96, 20, 17, H["stone"]) + E(64, 104, 14, 11, H["soot"])
    + P("M24 36H104L122 76H6Z", "none", INK, 17) + P("M24 36H104L122 76H6Z", "none", H["rust"], 6)
    + "".join(T(f"M{a} 40L{b} 72", H["rust"], 4) for a, b in ((42, 32), (64, 64), (86, 96))),
    "coconut_meat_piece": P("M8 46C12 92 36 116 64 116C92 116 116 92 120 46C96 62 32 62 8 46Z", H["brown"])
    + P("M8 46C32 62 96 62 120 46C112 80 90 98 64 98C38 98 16 80 8 46Z", H["white"]) + L("M36 74L44 76M82 76L90 72", H["beige"], 6),
    "fish_food_small_medium": P("M82 64L120 34L112 64L120 94Z", H["orange"]) + P("M46 40L62 18L82 42Z", H["orange"])
    + P("M8 68C22 36 66 30 92 62C66 100 24 98 8 68Z", H["glazed"]) + P("M16 74C34 84 62 84 82 74C62 96 32 94 16 74Z", H["grey_white"], w=4)
    + C(32, 60, 8, H["white"], w=4) + D([(32, 60)], 4) + L("M50 48C58 58 58 72 50 82"),
    "food_piece_generic": P("M6 92C26 68 90 66 122 84C100 116 32 118 6 92Z", H["leaf"]) + L("M14 92H112", H["deep_green"])
    + P("M26 70L40 36L72 26L100 46L96 82L58 90Z", H["clay"]) + L("M46 50L58 66M66 42L80 58", H["charred"], 8),
    "tool_improvised_knife": turn(45, P("M50 74V34L70 4L82 30L78 74Z", H["iron"]), P("M52 72V36L68 10L62 34V72Z", H["grey_white"], w=4),
                                  R(52, 72, 24, 52, H["wood"], 7), wraps(64, 76, 86, 96, half=13)),
    "tool_improvised_hammer": turn(45, T("M64 34V122", H["wood"], 13), stone("M22 22L40 6H90L108 22L96 48H34Z"),
                                   T("M50 10L78 46M78 10L50 46", H["straw"], 5), wraps(64, 54, 64, half=13)),
    "tool_handle_prepared": turn(45, T("M64 120V36L48 8M64 36L80 8", H["pale"], 14), T("M50 40H78", H["dark_brown"], 7),
                                 wraps(64, 84, 94, 104, half=13)),
    "tool_head_heavy_stone": stone("M10 78L24 40L56 22L96 30L118 62L104 96L62 110L26 102Z", T("M66 26C52 50 52 80 68 107", H["soot"], 9))
    + L("M28 56L40 44M84 52L96 66", H["grey_white"], 6),
    "digging_stick": turn(45, T("M66 6C56 40 74 64 62 96", H["wood"], 12), T("M66 52L86 38", H["dark"], 8),
                          P("M52 94H74L60 126Z", H["charred"]), wraps(65, 16, 26, half=12)),
    "hammock": T("M26 116L12 20", H["wood"], 11) + T("M102 116L116 20", H["wood"], 11) + L("M14 36L32 52M114 36L96 52", INK, 5)
    + P("M30 50C46 78 82 78 98 50C102 96 82 104 64 104C46 104 26 96 30 50Z", H["cream"]) + P("M56 86L74 82L78 100L60 102Z", H["blue"], w=4),
    "sleeping_mat": P("M8 92L34 38H108L92 98Z", H["straw"]) + L("M24 74H98M16 84H94M30 58H102M44 42L30 94M66 42L54 96M88 42L76 96", H["dark_brown"], 4)
    + E(104, 68, 17, 34, H["tan"]) + L("M104 56C96 62 96 76 104 80C110 74 108 66 104 68"),
    "stool_crude": T("M40 66L26 116", H["wood"], 11) + T("M88 66L102 116", H["wood"], 11) + T("M64 68V106", H["dark"], 11)
    + P("M14 42V62C14 74 36 82 64 82C92 82 114 74 114 62V42Z", H["brown"]) + E(64, 42, 50, 20, H["tan"]) + E(64, 42, 26, 9, "none", w=4),
    "bench_simple": T("M22 64L40 108M40 64L22 108", H["wood"], 9) + T("M88 64L106 108M106 64L88 108", H["wood"], 9)
    + P("M6 44H122L114 70H14Z", H["brown"]) + P("M6 44L20 30H108L122 44Z", H["tan"]),
    "display_shelf": T("M22 118V8", H["wood"], 10) + T("M106 118V8", H["wood"], 10) + R(8, 46, 112, 12, H["tan"], 3)
    + R(8, 90, 112, 12, H["tan"], 3) + C(48, 34, 12, H["blue"], w=5) + P("M70 44C70 24 96 24 96 44Z", H["pink"], w=5)
    + P("M42 90L50 68H66L74 90Z", H["clay"], w=5),
    "conch_horn": P("M8 66L22 56C34 30 62 20 88 28L116 44L122 66L104 88C82 108 46 104 30 86L12 76Z", H["cream"])
    + P("M44 74C62 62 92 62 110 74C96 100 62 100 44 74Z", H["pink"]) + L("M34 50C48 62 48 74 40 86M62 30C76 40 80 50 76 62", INK, 5)
    + P("M64 26L72 6L82 26Z", H["cream"], w=5) + P("M90 32L108 18L106 42Z", H["cream"], w=5) + T("M18 58L24 80", H["straw"], 6),
}


def sheet(file: Path) -> None:
    """Rasterise every icon on balloon paper at 96 and 32 px and report the closest pairs against the whole set."""
    import io
    import itertools

    import cairosvg
    from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

    paper = (255, 250, 238, 255)

    def icon(path: Path, size: int) -> Image.Image:
        png = cairosvg.svg2png(url=str(path), output_width=size, output_height=size)
        return Image.alpha_composite(Image.new("RGBA", (size, size), paper), Image.open(io.BytesIO(png)).convert("RGBA"))

    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    page = Image.new("RGBA", (6 * 170, (len(CASTAWAY) + 5) // 6 * 150), paper)
    pen = ImageDraw.Draw(page)
    for i, name in enumerate(CASTAWAY):
        x, y = (i % 6) * 170, (i // 6) * 150
        page.paste(icon(OUT / f"{name}.svg", 96), (x + 8, y + 10))
        page.paste(icon(OUT / f"{name}.svg", 32), (x + 122, y + 42))
        pen.text((x + 8, y + 116), name, font=font, fill=INK)
    page.convert("RGB").save(file, optimize=True)
    paths = sorted(p for folder in ("objects", "works", "places") for p in (OUT.parent / folder).glob("*.svg"))
    tiny = {p: icon(p, 32).convert("RGB") for p in paths}
    gaps = sorted((sum(ImageStat.Stat(ImageChops.difference(tiny[a], tiny[b])).mean) / 3, a.stem, b.stem)
                  for a, b in itertools.combinations(paths, 2) if a.stem in CASTAWAY or b.stem in CASTAWAY)
    print("closest pairs at 32 px:", [(round(g, 1), a, b) for g, a, b in gaps[:6]])


def main() -> None:
    """Write the SVG files and, with ``--sheet FILE``, the review picture."""
    for name, body in CASTAWAY.items():
        (OUT / f"{name}.svg").write_text(svg(body), encoding="utf-8", newline="\n")
    print(len(CASTAWAY), "icons written")
    if "--sheet" in sys.argv:
        sheet(Path(sys.argv[sys.argv.index("--sheet") + 1]))


if __name__ == "__main__":
    main()
