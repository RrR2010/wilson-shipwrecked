"""The screens of the chosen style, "Vela remendada", composed over real captures of the game.

The interface is attached to the screen edges, the avatar is a second camera on Wilson's face and
each need is drawn as the thing it measures.

Example:
    python3 screens.py            # writes out/*.png and out/urgencia.gif
"""
from __future__ import annotations

import io
import math

import resvg_py
from PIL import Image, ImageFilter

from gauges import STATS, URGENT, gauge
from hud import balloon, cork, day_board, face_cam, knots, speech
from kit import (CANVAS, HAND, HEAD, ICONS, INK, RED, SHADE, STITCH, SUN, WORK, icon, label, picture, plank,
                 render, rope, sail, svg)

OUT = WORK / "out"
SHOTS = WORK / "shots"
# Height of the bottom strip and size of the face camera on a 1600 x 900 screen.
STRIP, CAM_W, CAM_H = 96, 272, 226


def note_button(x: float, y: float) -> str:
    """A folded note pinned to the sail: opens "why he is doing this"."""
    return (f'<g transform="rotate(-5 {x} {y})"><path d="M{x - 32} {y - 30}H{x + 16}L{x + 32} {y - 14}V{y + 30}H{x - 32}Z" fill="#FFFDF4" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>'
            f'<path d="M{x + 16} {y - 30}V{y - 14}H{x + 32}" fill="{SHADE}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
            + label(x, y + 4, "Por", 21, INK, HAND, 400, "middle") + label(x, y + 24, "quê?", 21, INK, HAND, 400, "middle")
            + f'<circle cx="{x - 4}" cy="{y - 26}" r="7" fill="{RED}" stroke="{INK}" stroke-width="2.5"/></g>')


def dock(w: int, h: int, action: str, detail: str, levels: tuple[float, ...], cam: str, phase: float = .6) -> str:
    """Bottom strip flush with the edge: face camera, what he does, needs, why and speed."""
    top = h - STRIP
    out = [sail(-30, top, w + 60, STRIP + 30, 2, patches=((520, top - 4, 36, 22), (1262, top + 54, 40, 30)), eyelets=False),
           label(CAM_W + 34, top + 46, action, 32, INK, HEAD, 800), label(CAM_W + 36, top + 76, detail, 20, "#5E4B3A", HAND, 400),
           rope(f"M718 {top + 12}Q710 {top + 52} 718 {h - 8}", 4)]
    # The urgent ones are drawn last so that they stand over their neighbours.
    for i, level in sorted(enumerate(levels), key=lambda item: item[1] < URGENT):
        out.append(gauge(STATS[i][0], 784 + i * 106, top + 42, level, .9, phase))
        if level >= URGENT:
            out.append(label(784 + i * 106, h - 7, STATS[i][1], 15, INK, HAND, 400, "middle"))
    out += [note_button(1296, top + 48), knots(w - 266, h - 72, 1, .72), face_cam(0, h - CAM_H, CAM_W, CAM_H, cam)]
    return "".join(out)


def corners(w: int, day: int, moment: str, weather: str, hour: float) -> str:
    """Day board and buttons, both glued to the top corners."""
    patch = sail(w - 262, -30, 292, 92, 41, eyelets=False)
    buttons = "".join(cork(w - 222 + i * 62, 29, kind, "", 24, kind == "follow") for i, kind in enumerate(("follow", "island", "sound", "menu")))
    return day_board(-12, -10, day, moment, weather, hour, .82) + patch + buttons


def playing(shot: str, cam: str, action: str, detail: str, levels, thought, icons, when, weather, hour, words: str = "", phase: float = .6) -> str:
    """A whole playing screen."""
    return svg(1600, 900, picture(SHOTS / f"{shot}.png", 0, 0, 1600, 900) + balloon(800, 352, thought, icons)
               + corners(1600, 7, when, weather, hour) + dock(1600, 900, action, detail, levels, cam, phase)
               + (speech(CAM_W + 40, 900 - CAM_H + 40, words) if words else ""))


def why_screen() -> str:
    """The note unrolled against the right edge: the reasons, weighed as brush strokes."""
    x, y = 1186, 92
    paper = [sail(x, y, 450, 684, 9, "#FBF2DA", 5, eyelets=False), plank(x - 20, y - 12, 480, 32, 4),
             label(x + 36, y + 80, "Quer descobrir", 36, INK, HEAD, 800), label(x + 36, y + 116, "Abrir · caixote", 24, "#5E4B3A", HAND, 400),
             label(x + 36, y + 178, "Por quê?", 24, RED, HEAD, 700)]
    for i, (text, share, good) in enumerate((("quer saber o que tem dentro", .92, True), ("já está por perto", .55, True),
                                              ("espanta o tédio", .34, True), ("dá trabalho", .22, False))):
        top = y + 210 + i * 66
        paper.append(label(x + 36, top + 8, ("+ " if good else "− ") + text, 23, INK, HAND, 400))
        paper.append(f'<path d="M{x + 40} {top + 26}q{share * 170} -7 {share * 330} 0" stroke="{"#5E8A4A" if good else RED}" '
                     f'stroke-width="12" stroke-linecap="round" fill="none" opacity="0.88"/>')
    paper += [f'<path d="M{x + 36} {y + 500}H{x + 390}" stroke="{STITCH}" stroke-width="2" stroke-dasharray="7 7"/>',
              label(x + 36, y + 540, "Também pensou em:", 20, "#5E4B3A", HAND, 400),
              label(x + 36, y + 570, "beber na nascente", 24, INK, HAND, 400)]
    base = picture(SHOTS / "day_b.png", 0, 0, 1600, 900) + balloon(800, 352, "think", ("find_out", "open")) + corners(1600, 7, "dia", "tempo aberto", .45)
    return svg(1600, 900, base + "".join(paper) + dock(1600, 900, "Abrindo o caixote", "quer saber o que tem dentro", (.62, .7, .66, .74, .48), "day_wonder"))


def mast_screen(title: str, buttons: tuple[str, ...], big: bool) -> str:
    """Pause and title: a sail hoisted on a mast, each choice a stitched patch."""
    back = Image.open(SHOTS / ("map.png" if big else "day_b.png")).convert("RGB")
    if not big:
        back = back.filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * .62))
    x, w, top = (110, 500, 92) if big else (550, 500, 92)
    height = 250 + len(buttons) * 82
    out = [picture(back, 0, 0, 1600, 900), plank(x + w / 2 - 17, 20, 34, 900, 11), plank(x - 50, top - 22, w + 100, 34, 12, -1.2),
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
    series = (("#E0782A", (30, 52, 40, 70, 48, 62, 35, 58, 44, 66, 52, 72, 40, 55, 62)),
              ("#2E8FC0", (60, 42, 66, 30, 55, 25, 48, 20, 52, 34, 58, 22, 40, 30, 36)),
              ("#C99A12", (80, 72, 64, 55, 82, 74, 66, 58, 85, 76, 68, 60, 84, 74, 66)),
              ("#6A9B45", (70, 70, 30, 32, 60, 72, 74, 38, 30, 66, 72, 74, 30, 62, 74)),
              ("#A45AAA", (55, 62, 48, 40, 30, 32, 66, 58, 50, 44, 70, 64, 40, 52, 48)))
    for i, ((kind, name, _), (colour, values)) in enumerate(zip(STATS, series)):
        base = 290 + i * 114
        line = "L".join(f"{340 + k * 30} {base - v * .8:.0f}" for k, v in enumerate(values))
        out += [gauge(kind, 262, base - 50, values[-1] / 100, .72, alert=False), label(262, base + 4, name, 20, INK, HAND, 400, "middle"),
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
    """A phone held sideways (844 x 390 units at 2x): the same strip, bigger touch targets."""
    back = Image.open(SHOTS / "day_b.png").crop((0, 80, 1600, 820)).resize((1688, 780))
    w, h, strip, cw, ch = 1688, 780, 116, 290, 236
    top = h - strip
    out = [picture(back, 0, 0, w, h), balloon(844, 300, "think", ("find_out", "open"), 1.25), day_board(-14, -12, 7, "dia", "aberto", .45, 1.0),
           sail(w - 250, -40, 290, 142, 43, eyelets=False), cork(w - 170, 48, "island", "", 44), cork(w - 62, 48, "menu", "", 44),
           sail(-30, top, w + 60, strip + 30, 2, eyelets=False), label(cw + 24, top + 50, "Abrindo o", 30, INK, HEAD, 800),
           label(cw + 24, top + 88, "caixote", 30, INK, HEAD, 800)]
    levels = (.62, .12, .66, .74, .48)
    for i, level in sorted(enumerate(levels), key=lambda item: item[1] < URGENT):
        out.append(gauge(STATS[i][0], 572 + i * 118, top + 56, level, 1.08, .6))
    out += [note_button(1180, top + 58), knots(w - 425, h - 107, 1, 1.16), face_cam(0, h - ch, cw, ch, "day_wonder")]
    return svg(w, h, "".join(out))


def lookout_screen() -> str:
    """Desk at work with the game as a porthole stuck to the corner of the screen: "Modo vigia"."""
    out = ['<rect width="1600" height="900" fill="#33566B"/>',
           '<rect x="70" y="60" width="940" height="760" rx="14" fill="#F7F7F5"/><rect x="70" y="60" width="940" height="48" rx="14" fill="#DADAD6"/>']
    out += [f'<circle cx="{98 + i * 26}" cy="84" r="8" fill="#B9B9B4"/>' for i in range(3)]
    out.append('<rect x="150" y="160" width="430" height="30" rx="6" fill="#55585C"/>')
    out += [f'<rect x="150" y="{226 + i * 34}" width="{[780, 732, 800, 500, 0, 794, 758, 786, 390, 0, 800, 710, 772, 550][i % 14]}" height="13" rx="6" fill="#C9CBCD"/>' for i in range(16)]
    cx, cy, r = 1340, 640, 252
    island = Image.open(SHOTS / "day_b.png").crop((500, 80, 1100, 680))
    out += [f'<path d="M{cx - r - 28} 900V{cy}A{r + 28} {r + 28} 0 0 1 {cx} {cy - r - 28}H1600V900Z" fill="#C9A24A" stroke="{INK}" stroke-width="5"/>',
            f'<clipPath id="port"><path d="M{cx - r} 900V{cy}A{r} {r} 0 0 1 {cx} {cy - r}H1600V900Z"/></clipPath>'
            f'<g clip-path="url(#port)">{picture(island, cx - r, cy - r, 600, 600)}</g>',
            f'<path d="M{cx - r} 900V{cy}A{r} {r} 0 0 1 {cx} {cy - r}H1600" fill="none" stroke="{INK}" stroke-width="6"/>']
    out += [f'<circle cx="{cx + (r + 14) * math.cos(math.radians(a)):.0f}" cy="{cy + (r + 14) * math.sin(math.radians(a)):.0f}" r="7" fill="#8E7231" stroke="{INK}" stroke-width="2.5"/>' for a in range(186, 270, 26)]
    out += [balloon(cx + 26, cy - 62, "think", ("find_out", "open"), .72), face_cam(cx - r - 28, 900 - 160, 190, 160, "day_wonder", 9),
            gauge("water", cx - r + 6, cy - 84, .12, 1.0)]
    out += [label(1300, 160, "Modo vigia", 58, CANVAS, HEAD, 800, "middle"),
            label(1300, 204, "a ilha grudada no canto da tela:", 26, CANVAS, HAND, 400, "middle"),
            label(1300, 238, "só o que precisa de um olhar aparece", 26, CANVAS, HAND, 400, "middle")]
    return svg(1600, 900, "".join(out))


def states_sheet() -> str:
    """Every need at four levels, the last one asking for attention."""
    out = ['<rect width="1600" height="1100" fill="#CDBB96"/>', label(56, 74, "Cada status é a própria coisa", 46, INK, HEAD, 800),
           label(58, 112, "o colorido é o que resta; abaixo de um quarto ele cresce, treme, solta anéis e diz o que falta", 25, INK, HAND, 400)]
    for j, name in enumerate(("cheio", "bom", "baixando", "urgente")):
        out.append(label(540 + j * 270, 156, name, 30, RED if j == 3 else INK, HEAD, 700, "middle"))
    for i, ((kind, name, _), story) in enumerate(zip(STATS, ("o peixe vira espinha", "a cuia de coco seca e racha", "a pálpebra vai caindo",
                                                              "a cabana descolore e solta folhas", "a bola murcha"))):
        cy = 290 + i * 172
        out += [label(56, cy - 6, name, 34, INK, HEAD, 800), label(58, cy + 28, story, 23, "#5E4B3A", HAND, 400)]
        out += [gauge(kind, 540 + j * 270, cy, level, 1.25, .6) for j, level in enumerate((1.0, .65, .38, .1))]
    return svg(1600, 1100, "".join(out))


def camera_sheet() -> str:
    """The face camera at several moments, with what he says."""
    out = ['<rect width="1600" height="760" fill="#CDBB96"/>', label(56, 74, "A câmera no rosto dele", 46, INK, HEAD, 800),
           label(58, 112, "segunda câmera dentro do próprio jogo: rosto, luz e cenário de verdade (as falas são exemplos)", 25, INK, HAND, 400)]
    for i, (shot, name, words) in enumerate((("day_wonder", "curioso", "Hmm?"), ("day_joy", "alegria", "Ihá!"), ("day_surprise", "susto", "Ué!"),
                                             ("work_serenity", "calma", "Ahhh..."), ("work_anger", "raiva", "Grrr!"), ("dusk_sadness", "tristeza", "Ai, ai..."))):
        x, y = 56 + (i % 3) * 512, 150 + (i // 3) * 300
        out += [face_cam(x, y, 300, 250, shot), label(x + 150, y + 284, name, 25, INK, HAND, 400, "middle"), speech(x + 322, y + 70, words)]
    return svg(1600, 760, "".join(out))


def urgency_animation() -> None:
    """A short loop of the strip while hunger runs out: level, then growing and shaking."""
    frames: list[Image.Image] = []
    total = 48
    back = Image.open(SHOTS / "day_b.png").crop((0, 620, 1600, 900))
    for n in range(total):
        hunger = max(.08, .72 - n * .032)
        body = picture(back, 0, 620, 1600, 280) + dock(1600, 900, "Abrindo o caixote", "quer saber o que tem dentro", (hunger, .7, .66, .74, .48), "day_wonder", n * .55)
        document = svg(1600, 900, body).replace('height="900" viewBox="0 0 1600 900"', 'height="260" viewBox="0 640 1600 260"')
        data = resvg_py.svg_to_bytes(svg_string=document, font_dirs=[str(WORK / "fonts/ttf")], skip_system_fonts=True)
        frames.append(Image.open(io.BytesIO(bytes(data))).convert("RGB").resize((1200, 195), Image.LANCZOS))
    # One palette for all frames keeps the colours still between them.
    palette = frames[-1].quantize(colors=255, method=Image.MEDIANCUT)
    ready = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
    ready[0].save(OUT / "urgencia.gif", save_all=True, append_images=ready[1:], duration=[90] * (total - 1) + [900], loop=0, optimize=True)


def main() -> None:
    """Writes every screen of the chosen style."""
    OUT.mkdir(exist_ok=True)
    screens = {
        "1_jogando": playing("day_b", "day_wonder", "Abrindo o caixote", "quer saber o que tem dentro", (.1, .7, .66, .74, .48),
                             "think", ("find_out", "open"), "dia", "tempo aberto", .45, "Hmm... o que tem aí?"),
        "2_entardecer": playing("dusk", "dusk_sadness", "Procurando água", "a sede apertou, a nascente fica longe", (.55, .1, .36, .4, .3),
                                "feel", ("sadness", "thirst"), "entardecer", "chuva", .9, "Ai, que sede...", 2.1),
        "3_por_que": why_screen(),
        "4_inicial": mast_screen("", ("Começar", "Configurações", "Controles", "Sair do jogo"), True),
        "5_pausa": mast_screen("Pausa", ("Continuar", "Configurações", "Controles", "Tela inicial", "Sair do jogo"), False),
        "6_diario": logbook(), "7_celular": phone_screen(), "8_modo_vigia": lookout_screen(),
        "9_status": states_sheet(), "10_camera": camera_sheet(),
    }
    for name, document in screens.items():
        render(document, OUT / f"{name}.png")
    urgency_animation()


if __name__ == "__main__":
    main()
