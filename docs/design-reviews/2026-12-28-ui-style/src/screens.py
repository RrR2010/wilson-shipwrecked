"""The screens of the main proposal, composed over real captures of the game.

Example:
    python3 screens.py            # writes out/*.png
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageFilter

from hud import LIQUID, NEEDS, balloon, bottle, buoy, cork, day_board, knots
from kit import (CANVAS, HAND, HEAD, ICONS, INK, RED, ROPE, SHADE, STITCH, SUN, TEAL, WORK, icon, label, picture,
                 plank, render, rope, sail, svg)

OUT = WORK / "out"
SHOTS = WORK / "shots"
LEVELS = (0.82, 0.18, 0.66, 0.74, 0.48)


def note_button(x: float, y: float) -> str:
    """The message in a bottle: opens "why he is doing this"."""
    return (f'<g transform="translate({x} {y}) rotate(-28)"><path d="M-44 -18H16C28 -18 26 -8 40 -8H50V8H40C26 8 28 18 16 18H-44Q-52 18 -52 10V-10Q-52 -18 -44 -18Z" '
            f'fill="#BFE8DC" stroke="{INK}" stroke-width="3.5"/><rect x="50" y="-9" width="11" height="18" rx="3" fill="#C08A55" stroke="{INK}" stroke-width="3"/>'
            f'<rect x="-36" y="-11" width="42" height="22" rx="4" fill="{CANVAS}" stroke="{INK}" stroke-width="2.5"/>'
            f'<path d="M-30 -3H0M-30 4H-6" stroke="{STITCH}" stroke-width="2.5"/></g>')


def bar(y: float, action: str, detail: str, levels=LEVELS, mood: str = "happy", badge: str = "wonder") -> str:
    """The bottom bar of item 6.2 with the portrait of item 6.3."""
    out = [sail(130, y, 960, 132, 2, patches=((1032, y + 74, 40, 34), (512, y - 3, 34, 24))),
           label(248, y + 56, action, 35, INK, HEAD, 800), label(250, y + 92, detail, 22, "#5E4B3A", HAND, 400),
           rope(f"M612 {y + 18}Q604 {y + 66} 612 {y + 114}", 4)]
    out += [bottle(632 + i * 68, y + 17, title, need, levels[i], 0.94) for i, (title, need) in enumerate(NEEDS)]
    out += [note_button(1030, y + 48), label(1030, y + 104, "Por quê?", 19, INK, HAND, 400, "middle"), buoy(132, y + 52, 96, mood, "bar", badge)]
    return "".join(out)


def top_right(x: float = 1360) -> str:
    """Camera, map, sound and menu as round wooden buttons."""
    return "".join(cork(x + i * 62 * 1.3, 56, kind, name, 33, kind == "follow")
                   for i, (kind, name) in enumerate((("follow", "Seguir"), ("island", "Ilha"), ("sound", "Som"))[:3])) \
        + cork(x + 3 * 80.6, 56, "menu", "Menu", 33)


def playing(shot: str, badge: str, mood: str, action: str, detail: str, levels, thought, icons, when, weather, hour) -> str:
    """A whole playing screen."""
    return svg(1600, 900, picture(SHOTS / f"{shot}.png", 0, 0, 1600, 900)
               + balloon(800, 352, thought, icons)
               + day_board(22, 20, 7, when, weather, hour) + top_right(1302)
               + bar(742, action, detail, levels, mood, badge) + knots(1206, 782, 1))


def why_screen() -> str:
    """The note from the bottle unrolled: the reasons, weighed as brush strokes."""
    base = picture(SHOTS / "day.png", 0, 0, 1600, 900) + day_board(22, 20, 7, "dia", "tempo aberto", .45) + top_right(1302)
    x, y = 1000, 214
    paper = [sail(x, y, 440, 476, 9, "#FBF2DA", 6, eyelets=False),
             plank(x - 22, y - 26, 484, 36, 4), plank(x - 22, y + 462, 484, 36, 6),
             label(x + 36, y + 66, "Quer descobrir", 36, INK, HEAD, 800), label(x + 36, y + 102, "Abrir · caixote", 24, "#5E4B3A", HAND, 400),
             label(x + 36, y + 150, "Por quê?", 24, RED, HEAD, 700)]
    for i, (text, share, good) in enumerate((("quer saber o que tem dentro", .92, True), ("já está por perto", .55, True),
                                              ("espanta o tédio", .34, True), ("dá trabalho", .22, False))):
        top = y + 176 + i * 56
        paper.append(label(x + 36, top + 8, ("+ " if good else "− ") + text, 23, INK, HAND, 400))
        paper.append(f'<path d="M{x + 40} {top + 24}q{share * 180} -7 {share * 340} 0" stroke="{"#5E8A4A" if good else RED}" '
                     f'stroke-width="11" stroke-linecap="round" fill="none" opacity="0.88"/>')
    paper += [f'<path d="M{x + 36} {y + 406}H{x + 404}" stroke="{STITCH}" stroke-width="2" stroke-dasharray="7 7"/>',
              label(x + 36, y + 437, "Também pensou em: beber na nascente", 19, "#5E4B3A", HAND, 400)]
    return svg(1600, 900, base + balloon(800, 352, "think", ("find_out", "open")) + "".join(paper)
               + bar(742, "Abrindo o caixote", "quer saber o que tem dentro") + knots(1206, 782, 1))


def mast_screen(title: str, buttons: tuple[str, ...], big: bool) -> str:
    """Pause and title: a sail hoisted on a mast, each choice a stitched patch."""
    back = Image.open(SHOTS / ("map.png" if big else "day.png")).convert("RGB")
    if not big:
        back = back.filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * .62))
    x, w = (110, 500) if big else (550, 500)
    top = 92
    height = 250 + len(buttons) * 82
    out = [picture(back, 0, 0, 1600, 900),
           plank(x + w / 2 - 17, 20, 34, 900, 11), plank(x - 50, top - 22, w + 100, 34, 12, -1.2),
           sail(x, top, w, height, 14, wave=9, patches=((x + 34, top + height - 92, 66, 52), (x + w - 104, top + 26, 58, 44))),
           rope(f"M{x - 34} {top - 6}Q{x - 6} {top + 30} {x + 14} {top + 14}", 6),
           rope(f"M{x + w + 34} {top - 12}Q{x + w + 6} {top + 30} {x + w - 14} {top + 14}", 6),
           rope(f"M{x + 14} {top + height - 14}Q{x - 40} {top + height + 60} {x - 76} 900", 6),
           rope(f"M{x + w - 14} {top + height - 14}Q{x + w + 40} {top + height + 60} {x + w + 76} 900", 6)]
    if big:
        out += [label(x + w / 2, top + 98, "Wilson", 84, INK, HEAD, 800, "middle"),
                label(x + w / 2, top + 158, "SHIPWRECKED", 40, RED, HEAD, 800, "middle", 'letter-spacing="3"')]
    else:
        out += [label(x + w / 2, top + 100, title, 66, INK, HEAD, 800, "middle"),
                label(x + w / 2, top + 142, "o Wilson espera (sem pressa)", 24, "#5E4B3A", HAND, 400, "middle")]
    for i, name in enumerate(buttons):
        by = top + 196 + i * 82
        first = i == 0
        out.append(f'<g transform="rotate({(-1) ** i * .8} {x + w / 2} {by + 32})"><rect x="{x + 66}" y="{by}" width="{w - 132}" height="64" rx="12" '
                   f'fill="{RED if first else "#FBF2DA"}" stroke="{INK}" stroke-width="4"/>'
                   f'<rect x="{x + 74}" y="{by + 8}" width="{w - 148}" height="48" rx="7" fill="none" stroke="{CANVAS if first else STITCH}" stroke-width="2" stroke-dasharray="9 7"/>'
                   + label(x + w / 2, by + 43, name, 30, CANVAS if first else INK, HEAD, 700, "middle") + "</g>")
    if big:
        out.append(buoy(x + w - 14, top + height - 6, 86, "joy"))
    return svg(1600, 900, "".join(out))


def logbook() -> str:
    """The statistics as the pages of a log book, with ribbon tabs."""
    back = Image.open(SHOTS / "later.png").convert("RGB").point(lambda v: int(v * .7))
    out = [picture(back, 0, 0, 1600, 900), '<rect x="168" y="96" width="1264" height="756" rx="26" fill="#6E3F2C" stroke="#2B2320" stroke-width="5"/>']
    for i, (name, colour) in enumerate((("Resumo", CANVAS), ("Atividades", CANVAS), ("Ações", CANVAS), ("Lugares", CANVAS),
                                        ("Necessidades", SUN), ("Obras", CANVAS), ("Ritmo", CANVAS), ("Acontecimentos", CANVAS))):
        lx = 204 + i * 150
        high = 66 if colour == SUN else 52
        out.append(f'<path d="M{lx} 118V{112 - high}H{lx + 144}V118L{lx + 72} 106Z" fill="{colour}" stroke="{INK}" stroke-width="3.5"/>'
                   + label(lx + 72, 138 - high, name, 20, INK, HAND, 400, "middle"))
    out += [f'<rect x="190" y="118" width="610" height="712" rx="8" fill="#FBF4DF" stroke="{INK}" stroke-width="3"/>',
            f'<rect x="800" y="118" width="610" height="712" rx="8" fill="#FBF4DF" stroke="{INK}" stroke-width="3"/>',
            '<path d="M800 118V830" stroke="#B59C72" stroke-width="16" opacity="0.45"/>']
    out += [f'<path d="M214 {y}H776M824 {y}H1386" stroke="#9BB8C4" stroke-width="1.4" opacity="0.55"/>' for y in range(196, 812, 34)]
    out += [label(228, 176, "Diário de bordo · dia 7", 32, INK, HEAD, 800), label(838, 176, "Como ele tem passado", 32, INK, HEAD, 800)]
    series = {"Comida": (LIQUID["hunger"], (30, 52, 40, 70, 48, 62, 35, 58, 44, 66, 52, 72, 40, 55, 62)),
              "Água": (LIQUID["thirst"], (60, 42, 66, 30, 55, 25, 48, 20, 52, 34, 58, 22, 40, 18, 16)),
              "Fôlego": ("#C99A12", (80, 72, 64, 55, 82, 74, 66, 58, 85, 76, 68, 60, 84, 74, 66)),
              "Conforto": (LIQUID["rest"], (70, 70, 30, 22, 60, 72, 74, 28, 20, 66, 72, 74, 30, 62, 74)),
              "Ânimo": (LIQUID["fun"], (55, 62, 48, 40, 30, 22, 66, 58, 50, 44, 70, 64, 40, 52, 48))}
    for i, (name, (colour, values)) in enumerate(series.items()):
        base = 290 + i * 114
        line = "L".join(f"{340 + k * 30} {base - v * .8:.0f}" for k, v in enumerate(values))
        out += [icon(NEEDS[i][1], 224, base - 74, 44), label(224, base - 2, name, 24, INK, HAND, 400),
                f'<path d="M340 {base}L{line}L{340 + 14 * 30} {base}Z" fill="{colour}" opacity="0.2"/>',
                f'<path d="M{line}" fill="none" stroke="{colour}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>']
    for i, (title, note, sign) in enumerate((("Abriu o caixote", "dia 1, de manhã", "open"), ("Achou a nascente", "dia 1, à tarde", "thirst"),
                                             ("Primeiro coco aberto", "dia 2 · todo orgulhoso", "pride"), ("Tomou um susto", "dia 4, na chuva", "surprise"),
                                             ("Dormiu na gruta", "dia 6, à noite", "sleep"))):
        top = 204 + i * 112
        name = sign if (ICONS / "thought" / f"{sign}.svg").exists() else "joy"
        out += [f'<g transform="rotate({(-1) ** i * 1.4} 1100 {top + 46})"><rect x="838" y="{top}" width="534" height="92" fill="#FFFDF6" stroke="{INK}" stroke-width="2.5"/>'
                f'<rect x="1060" y="{top - 10}" width="92" height="22" fill="#EBDCA8" opacity="0.85"/>' + icon(name, 856, top + 17, 58)
                + label(934, top + 44, title, 28, INK, HEAD, 700) + label(934, top + 74, note, 21, "#5E4B3A", HAND, 400) + "</g>"]
    out += [cork(1500, 140, "menu", "", 34), label(1500, 202, "Fechar (G)", 21, CANVAS, HAND, 400, "middle", 'stroke="#2B2320" stroke-width="5" paint-order="stroke"')]
    return svg(1600, 900, "".join(out))


def phone_screen() -> str:
    """A phone held sideways (844 x 390 units at 2x): fewer words, bigger touch targets."""
    back = Image.open(SHOTS / "day.png").crop((0, 80, 1600, 820)).resize((1688, 780))
    out = [picture(back, 0, 0, 1688, 780), balloon(844, 300, "think", ("find_out", "open"), 1.25),
           day_board(20, 18, 7, "dia", "aberto", .45, 1.15),
           cork(1520, 72, "island", "", 48), cork(1630, 72, "menu", "", 48),
           sail(150, 626, 838, 138, 2), label(292, 684, "Abrindo o caixote", 40, INK, HEAD, 800)]
    out += [bottle(296 + i * 78, 690, title, need, LEVELS[i], 0.86, False) for i, (title, need) in enumerate(NEEDS)]
    out += [note_button(880, 696), buoy(134, 662, 108, "happy"), knots(1188, 646, 1, 1.3)]
    return svg(1688, 780, "".join(out))


def lookout_screen() -> str:
    """Desk at work with the game as a round porthole window in the corner: "Modo vigia"."""
    out = ['<rect width="1600" height="900" fill="#33566B"/>',
           '<rect x="70" y="60" width="980" height="760" rx="14" fill="#F7F7F5"/><rect x="70" y="60" width="980" height="48" rx="14" fill="#DADAD6"/>']
    out += [f'<circle cx="{118 + i * 26}" cy="84" r="8" fill="#B9B9B4"/>' for i in range(3)]
    out.append('<rect x="170" y="160" width="430" height="30" rx="6" fill="#55585C"/>')
    out += [f'<rect x="170" y="{226 + i * 34}" width="{[800, 752, 820, 500, 0, 814, 778, 806, 390, 0, 820, 730, 792, 570][i % 14]}" height="13" rx="6" fill="#C9CBCD"/>' for i in range(16)]
    cx, cy, r = 1320, 600, 228
    island = Image.open(SHOTS / "day.png").crop((500, 80, 1100, 680)).resize((600, 600))
    out += [f'<circle cx="{cx + 8}" cy="{cy + 14}" r="{r + 26}" fill="#000" opacity="0.35"/>',
            f'<circle cx="{cx}" cy="{cy}" r="{r + 26}" fill="#C9A24A" stroke="{INK}" stroke-width="5"/>',
            f'<clipPath id="port"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath><g clip-path="url(#port)">{picture(island, cx - r, cy - r, 2 * r, 2 * r)}</g>',
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{INK}" stroke-width="6"/>']
    for i in range(10):
        a = math.radians(i * 36 + 18)
        out.append(f'<circle cx="{cx + (r + 13) * math.cos(a):.0f}" cy="{cy + (r + 13) * math.sin(a):.0f}" r="7" fill="#8E7231" stroke="{INK}" stroke-width="2.5"/>')
    out += [balloon(cx, cy - 52, "think", ("find_out", "open"), 0.72),
            bottle(cx + 182, cy + 92, "Água", "thirst", .18, 1.05, False),
            rope(f"M{cx - 70} {cy + 222}L{cx - 64} {cy + 256}M{cx + 70} {cy + 222}L{cx + 64} {cy + 256}", 4),
            plank(cx - 138, cy + 250, 276, 46, 15), label(cx, cy + 281, "Abrindo o caixote", 26, CANVAS, HEAD, 700, "middle"),
            buoy(cx - 196, cy - 176, 62, "happy", "port-b")]
    out += [label(1320, 160, "Modo vigia", 58, CANVAS, HEAD, 800, "middle"),
            label(1320, 204, "a ilha numa escotilha no canto da tela:", 26, CANVAS, HAND, 400, "middle"),
            label(1320, 238, "só o que precisa de um olhar aparece", 26, CANVAS, HAND, 400, "middle")]
    return svg(1600, 900, "".join(out))


def kit_sheet() -> str:
    """The pieces side by side: needs, speed, portrait moods, day board and balloon frames."""
    out = ['<rect width="1600" height="1100" fill="#CDBB96"/>', label(48, 70, "Vela remendada · as peças", 46, INK, HEAD, 800)]
    head = lambda x, y, t: label(x, y, t, 27, INK, HEAD, 700)
    out += [head(48, 130, "Garrafas: o que resta de cada necessidade (vermelha quando falta)"), sail(48, 150, 940, 190, 21)]
    out += [bottle(86 + i * 98, 182, title, need, LEVELS[i], 1.1) for i, (title, need) in enumerate(NEEDS)]
    out += [bottle(690 + i * 96, 182, t, "thirst", v, 1.1) for i, (t, v) in enumerate((("cheia", 1.0), ("meia", .5), ("falta", .08)))]
    out += [head(1032, 130, "Nós: a velocidade do tempo"), knots(1040, 152, 1, 1.4)]
    out += [head(48, 400, "Retrato: o rosto do próprio modelo, numa boia")]
    out += [buoy(132 + i * 196, 506, 76, mood, f"k{i}", badge) + label(132 + i * 196, 624, name, 22, INK, HAND, 400, "middle")
            for i, (mood, name, badge) in enumerate((("neutral", "normal", ""), ("joy", "alegria", "joy"), ("sadness", "tristeza", "sadness"), ("anger", "raiva", "anger"),
                                                     ("surprise", "susto", "surprise"), ("sickness", "enjoo", "rotten"), ("serenity", "calma", "serenity"), ("fear", "medo", "fear")))]
    out += [head(48, 700, "Balões: um desenho por modo")]
    for i, (mode, name, icons) in enumerate((("think", "pensar: espuma do mar", ("find_out", "open")),
                                             ("remember", "lembrar: foto presa com fita", ("food", "joy")),
                                             ("feel", "sentir: respingo", ("anger", "hunger")))):
        out += [balloon(220 + i * 340, 880, mode, icons, 1.15), label(220 + i * 340, 925, name, 23, INK, HAND, 400, "middle")]
    out += [head(1090, 700, "Os dias riscados na madeira")]
    out += [day_board(1100, 730 + i * 116, day, when, sky, hour, 1.15) for i, (day, when, sky, hour) in
            enumerate(((3, "dia", "tempo aberto", .3), (7, "entardecer", "chuva", .88), (12, "noite", "tempestade", .5)))]
    out += [head(48, 990, "Botões")]
    out += [cork(90 + i * 110, 1042, kind, "", 36, i == 0) for i, kind in enumerate(("follow", "island", "sound", "menu"))]
    return svg(1600, 1100, "".join(out))


def main() -> None:
    """Writes every screen of the main proposal."""
    OUT.mkdir(exist_ok=True)
    render(playing("day", "wonder", "happy", "Abrindo o caixote", "quer saber o que tem dentro", LEVELS, "think", ("find_out", "open"), "dia", "tempo aberto", .45), OUT / "1_jogando.png")
    render(playing("dusk", "sadness", "sadness", "Procurando água", "a sede apertou, a nascente fica longe", (.55, .12, .36, .4, .3), "feel", ("sadness", "thirst"), "entardecer", "chuva", .9), OUT / "2_entardecer.png")
    render(why_screen(), OUT / "3_por_que.png")
    render(mast_screen("", ("Começar", "Configurações", "Controles", "Sair do jogo"), True), OUT / "4_inicial.png")
    render(mast_screen("Pausa", ("Continuar", "Configurações", "Controles", "Tela inicial", "Sair do jogo"), False), OUT / "5_pausa.png")
    render(logbook(), OUT / "6_diario.png")
    render(phone_screen(), OUT / "7_celular.png")
    render(lookout_screen(), OUT / "8_modo_vigia.png")
    render(kit_sheet(), OUT / "9_pecas.png")


if __name__ == "__main__":
    main()
