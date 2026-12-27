"""Write the icons of the content pack, map the signs and draw the contact sheets.

    python3 tools/icon_forge/build.py                 # SVGs and icon_map.json
    python3 tools/icon_forge/build.py --sheets DIR    # also PNG sheets (needs cairosvg and pillow)

Run it from anywhere; paths are resolved from this file. It fails if a catalogue object or
work, or a form, material or state band of the composition core, has no drawing.
"""

import io
import itertools
import json
import sys
from pathlib import Path

from acts import ACT_OF, ACTS
from kit import HUE, svg
from objects import OBJECTS
from signs import SIGNS
from works import WORKS

ROOT: Path = Path(__file__).resolve().parents[2]
ICONS: Path = ROOT / "assets/icons"
PACK: Path = ROOT / "docs/design-reviews/content-pack"
MAP: Path = ICONS / "thought/icon_map.json"


def catalogue() -> tuple[dict[str, dict], dict[str, dict]]:
    """Objects and works of the pack, read from the one-line JSON sheets."""
    # Step 1: every sheet is a line starting with {"id"; objects have parts, works have slots.
    sheets = [dict(json.loads(line), theme=path.stem) for path in sorted(PACK.glob("*.md"))
              for line in path.read_text(encoding="utf-8").splitlines() if line.startswith('{"id"')]
    # Step 2: split them by which of the two keys they carry (feats have neither).
    return ({s["id"]: s for s in sheets if "parts" in s}, {s["id"]: s for s in sheets if "slots" in s and "scale" in s})


def sections() -> dict[str, dict[str, str]]:
    """Which sign stands for which trait, keyed like `ThingLikeness.signature`."""
    core = json.loads((ROOT / "content/core_composition.json").read_text(encoding="utf-8"))
    # Step 1: families whose key is simply the suffix of the file name.
    by_prefix = {family: {name[len(family) + 1:]: name for name in SIGNS if name.startswith(family + "_") and not name.startswith(family + "_family_")}
                 for family in ("form", "material", "size")}
    families = {f"{f}_family": {n[len(f) + 8:]: n for n in SIGNS if n.startswith(f + "_family_")} for f in ("form", "material")}
    # Step 2: state bands as "axis:band"; two of them reuse the icons that already exist.
    bands = {f"{axis['id']}:{b['id']}": f"band_{axis['id']}_{b['id']}" for axis in core["state_axes"] for b in axis["bands"]}
    bands.update({"moisture:soaked": "soaked", "decay:rotten": "rotten"})
    # Step 3: fail loudly if the composition core has something without a sign.
    missing = [f"form:{x['id']}" for x in core["forms"] if x["id"] not in by_prefix["form"]]
    missing += [f"material:{x['id']}" for x in core["materials"] if x["id"] not in by_prefix["material"]]
    missing += [k for k, v in bands.items() if v not in SIGNS and not (ICONS / f"thought/{v}.svg").exists()]
    assert not missing, f"without a sign: {missing}"
    return {
        "sign": {"similar": "similar"},
        "trait": {kind: f"trait_{kind}" for kind in ("colour", "shine", "form", "material", "state")},
        "look": {"round": "look_round", "shiny": "trait_shine"},
        "band": bands, **by_prefix, **families,
    }


def write_icons(objects: dict, works: dict) -> None:
    """Write every SVG and add the new sections and colour names to the icon map."""
    # Step 1: the drawings must match the catalogue exactly, in both directions.
    for name, drawn, wanted in (("object", OBJECTS, objects), ("work", WORKS, works)):
        assert set(drawn) == set(wanted), f"{name}: missing {sorted(set(wanted) - set(drawn))}, extra {sorted(set(drawn) - set(wanted))}"
    # Step 2: signs live beside the other thought icons; objects and works in folders named by id.
    for folder, drawings in (("thought", SIGNS | ACTS), ("objects", OBJECTS), ("works", WORKS)):
        (ICONS / folder).mkdir(exist_ok=True)
        for name, body in drawings.items():
            (ICONS / folder / f"{name}.svg").write_text(svg(body), encoding="utf-8", newline="\n")
    # Step 3: merge into the map without touching an existing key (dump keeps its tab layout).
    data = json.loads(MAP.read_text(encoding="utf-8"))
    data.update(sections())
    data["intent"].update(ACT_OF)
    used = {o["properties"].get("colour") for o in objects.values()} - {None}
    assert used <= set(HUE), f"colour without a value: {sorted(used - set(HUE))}"
    data["colours"].update({name: HUE[name] for name in sorted(used) if name not in data["colours"]})
    MAP.write_text(json.dumps(data, indent="\t", ensure_ascii=False), encoding="utf-8", newline="\n")


def sheets(folder: Path, objects: dict, works: dict) -> None:
    """Contact sheets, balloon mock-up and small-size check, rasterised with cairosvg."""
    # Imported here so that writing the icons needs nothing but the standard library.
    import cairosvg
    from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

    ground, ink, paper = "#D1BFA3", "#2B2320", "#FFFDF7"
    folder.mkdir(parents=True, exist_ok=True)

    def font(size: int, bold: bool = False) -> "ImageFont.FreeTypeFont":
        return ImageFont.truetype(f"DejaVuSans{'-Bold' if bold else ''}.ttf", size)

    def icon(path: str, size: int) -> "Image.Image":
        data = cairosvg.svg2png(url=str(ICONS / f"{path}.svg"), output_width=size, output_height=size)
        return Image.open(io.BytesIO(data)).convert("RGBA")

    def grid(title: str, groups: list[tuple[str, list[tuple[str, str]]]], file: str, columns: int = 10) -> None:
        """Titled rows of labelled icons, each also shown at 32 px in its corner."""
        cell_w, cell_h = 142, 152
        height = 70 + sum(40 + cell_h * -(-len(items) // columns) for _, items in groups)
        sheet = Image.new("RGB", (cell_w * columns + 20, height), ground)
        pen, y = ImageDraw.Draw(sheet), 70
        pen.text((16, 18), title, ink, font(28, True))
        for heading, items in groups:
            pen.text((16, y + 8), f"{heading}  ({len(items)})", ink, font(20, True))
            y += 40
            for i, (path, label) in enumerate(items):
                x, top = 10 + i % columns * cell_w, y + i // columns * cell_h
                big, small = icon(path, 96), icon(path, 32)
                sheet.paste(big, (x + 12, top), big)
                sheet.paste(small, (x + 108, top + 66), small)
                words = label if pen.textlength(label, font(12)) <= cell_w - 4 else label.replace(" ", "\n", 1)
                pen.multiline_text((x + cell_w / 2, top + 102), words, ink, font(12), "ma", 2, "center")
            y += cell_h * -(-len(items) // columns)
        sheet.save(folder / file, optimize=True)

    themes = {"acampamento": "Acampamento", "brincadeiras": "Brincadeiras", "caverna": "Caverna", "costa": "Costa",
              "horta": "Horta", "mata": "Mata", "naufragio": "Naufrágio", "ninhal": "Ninhal"}
    grid("Objetos novos (grande = 96 px, canto = 32 px)",
         [(themes[t], [(f"objects/{i}", o["name_pt"]) for i, o in objects.items() if o["theme"] == t]) for t in themes], "objetos.png")
    labels = {"sign": "Parecido", "trait": "Tipos de traço", "material": "Materiais", "form": "Formas", "band": "Estados",
              "look": "Aparência", "material_family": "Famílias de material", "form_family": "Famílias de forma", "size": "Tamanhos"}
    chosen = sections()
    grid("Parecido e traços", [(labels[s], [(f"thought/{name}", key) for key, name in chosen[s].items()]) for s in labels], "tracos.png")
    grid("Obras (imagem do objetivo no balão de sonho)", [("Obras", [(f"works/{i}", w["name_pt"]) for i, w in works.items()])], "obras.png")
    # The new act icons next to the pictures the same acts used before, for comparison.
    words = json.loads((ROOT / "content/words_pt.json").read_text(encoding="utf-8"))["acts"]
    grid("Atos (96 px e 32 px)",
         [("Novos", [(f"thought/{icon_name}", words[act]) for act, icon_name in ACT_OF.items()]),
          ("Antes, emprestados de outros atos", [("thought/tap", "Chutar (batia)"), ("thought/dance", "Equilibrar (dançava)"),
                                                 ("thought/build", "Estender (construía)"), ("thought/dance", "Pôr na cabeça (dançava)")])],
         "atos.png", 4)

    # Balloon mock-up: same proportions as thought_balloon.gd (icon 96, gap 14, pad 26), drawn with pillow.
    stories = [("reparar: a coisa e o traço", "#FFFDF7", ["objects/sea_glass", "thought/trait_shine"]),
               ("lembrar (papel sépia): o que sobrou e a emoção", "#F4E6C8", ["thought/material_glass", "thought/anger"]),
               ("ligar: uma coisa, parecido, outra", paper, ["objects/glass_float", "thought/similar", "objects/blue_bead"]),
               ("ligar e ter ideia", paper, ["objects/coconut_pin", "thought/similar", "objects/wood_pin", "thought/idea"]),
               ("sonhar: o objetivo e o que falta", paper, ["works/campfire", "thought/material_stone"]),
               ("sonhar: a jangada e o que falta", paper, ["works/raft", "objects/torn_sail"]),
               ("estado como obstáculo", paper, ["objects/woven_basket", "thought/band_moisture_dry", "thought/doubt"])]
    mock = Image.new("RGB", (1080, 60 + 4 * 230), ground)
    pen = ImageDraw.Draw(mock)
    pen.text((16, 14), "No balão (maquete, não é o renderizador do jogo)", ink, font(26, True))
    for n, (caption, tone, row) in enumerate(stories):
        x, y = 20 + n % 2 * 540, 60 + n // 2 * 230
        wide = 52 + len(row) * 96 + (len(row) - 1) * 14
        pen.text((x, y), caption, ink, font(17))
        pen.rounded_rectangle((x, y + 30, x + wide, y + 166), 34, tone, ink, 5)
        for bx, by, r in ((40, 180, 10), (24, 198, 6)):
            pen.ellipse((x + bx - r, y + by - r, x + bx + r, y + by + r), tone, ink, 4)
        for i, path in enumerate(row):
            picture = icon(path, 96)
            mock.paste(picture, (x + 26 + i * 110, y + 50), picture)
    mock.save(folder / "balao.png", optimize=True)

    # Small-size check: at 32 px on balloon paper, list the closest pairs of the whole set.
    paths = [f"objects/{i}" for i in OBJECTS] + [f"works/{i}" for i in WORKS] + [f"thought/{i}" for i in SIGNS | ACTS]
    tiny = {p: Image.alpha_composite(Image.new("RGBA", (32, 32), paper), icon(p, 32)).convert("RGB") for p in paths}
    gaps = sorted((sum(ImageStat.Stat(ImageChops.difference(tiny[a], tiny[b])).mean) / 3, a, b) for a, b in itertools.combinations(paths, 2))
    print(f"{len(paths)} icons; closest pairs at 32 px (mean channel difference 0-255):")
    for gap, a, b in gaps[:12]:
        print(f"  {gap:5.1f}  {a}  ~  {b}")


if __name__ == "__main__":
    found_objects, found_works = catalogue()
    write_icons(found_objects, found_works)
    print(f"{len(OBJECTS)} objects, {len(WORKS)} works, {len(SIGNS)} signs and {len(ACTS)} act icons written")
    if "--sheets" in sys.argv:
        sheets(Path(sys.argv[sys.argv.index("--sheets") + 1]), found_objects, found_works)
