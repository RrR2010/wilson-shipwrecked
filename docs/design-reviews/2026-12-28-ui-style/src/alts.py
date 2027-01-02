"""The two alternative styles: "Caderno de campo" (field notebook) and "Vidro do mar" (sea glass).

Example:
    python3 alts.py               # writes out/A_caderno.png and out/B_vidro.png
"""
from __future__ import annotations

import math
import random

from PIL import Image, ImageChops, ImageFilter, ImageOps

from hud import face
from kit import HAND, HEAD, INK, WORK, icon, label, picture, render, svg, torn

OUT, SHOTS = WORK / "out", WORK / "shots"
LEAD, RED_PENCIL = "#4A443E", "#B4432F"
NEEDS = (("Comida", "hunger"), ("Água", "thirst"), ("Fôlego", "sleep"), ("Conforto", "rest"), ("Ânimo", "fun"))


def sketch() -> Image.Image:
    """Wilson's portrait turned into a pencil drawing on paper."""
    head = face("neutral")
    flat = Image.new("RGB", head.size, "#F1E4C6")
    flat.paste(head, mask=head.getchannel("A"))
    grey = ImageOps.grayscale(flat)
    # 1. Edges drawn dark, then the grey tones laid lightly under them.
    edges = ImageOps.invert(grey.filter(ImageFilter.GaussianBlur(.8)).filter(ImageFilter.FIND_EDGES).point(lambda v: min(255, v * 5)))
    tone = grey.point(lambda v: 140 + v * 115 // 255)
    drawing = ImageChops.multiply(edges, tone)
    return ImageOps.colorize(drawing.crop((4, 4, 376, 376)), black="#3C342C", white="#F3E7CB").convert("RGBA")


def hatch(cx: float, cy: float, r: float, level: float, colour: str, uid: str) -> str:
    """A pencil circle filled from the bottom with slanted strokes."""
    lines = "".join(f'<path d="M{cx - 2 * r + i * 8} {cy + r}l{2 * r} -{2 * r}" stroke="{colour}" stroke-width="3.2"/>' for i in range(14))
    return (f'<clipPath id="{uid}"><rect x="{cx - r}" y="{cy + r - 2 * r * level}" width="{2 * r}" height="{2 * r * level}"/></clipPath>'
            f'<clipPath id="{uid}o"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath>'
            f'<g clip-path="url(#{uid}o)"><g clip-path="url(#{uid})">{lines}</g></g>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{LEAD}" stroke-width="2.4"/>'
            f'<circle cx="{cx + 1.5}" cy="{cy - 1}" r="{r + 1.5}" fill="none" stroke="{LEAD}" stroke-width="1" opacity=".6"/>')


def notebook() -> str:
    """A naturalist's page taped to the side of the screen: you are studying him."""
    x, y, w, h = 1190, 40, 372, 820
    tape = lambda tx, ty, a: f'<rect x="{tx}" y="{ty}" width="120" height="34" fill="#E9D9A0" opacity=".82" transform="rotate({a} {tx + 60} {ty + 17})"/>'
    page = torn(x, y, w, h, 2.6, 31)
    out = [picture(SHOTS / "day.png", 0, 0, 1600, 900), f'<path d="{page}" fill="#000" opacity=".3" transform="translate(6 9)"/>',
           f'<path d="{page}" fill="#F3E7CB"/>']
    out += [f'<path d="M{x + 18} {v}H{x + w - 18}" stroke="#A9C0C4" stroke-width="1.3" opacity=".6"/>' for v in range(y + 70, y + h - 20, 34)]
    out += [f'<path d="M{x + 46} {y + 6}V{y + h - 6}" stroke="{RED_PENCIL}" stroke-width="1.6" opacity=".55"/>', tape(x - 40, y - 6, -34), tape(x + w - 80, y - 4, 31),
            label(x + 62, y + 58, "Caderno do náufrago", 27, INK, HEAD, 700), label(x + 62, y + 92, "dia 7 · de manhã · céu limpo", 21, LEAD, HAND, 400),
            f'<g transform="rotate(-2.5 {x + 210} {y + 236})"><rect x="{x + 94}" y="{y + 116}" width="232" height="250" fill="#FBF4E0" stroke="{LEAD}" stroke-width="2"/>'
            + picture(sketch(), x + 104, y + 124, 212, 212) + label(x + 210, y + 356, "o sujeito, curioso", 21, LEAD, HAND, 400, "middle") + "</g>",
            tape(x + 150, y + 104, -5),
            label(x + 62, y + 416, "Abrindo o caixote", 31, INK, HEAD, 800),
            label(x + 62, y + 450, "(quer saber o que tem dentro)", 22, LEAD, HAND, 400),
            f'<path d="M{x + 60} {y + 427}q115 9 250 -2" stroke="{RED_PENCIL}" stroke-width="3.5" fill="none" stroke-linecap="round"/>']
    for i, ((name, need), level, colour) in enumerate(zip(NEEDS, (.82, .18, .66, .74, .48), ("#C9822E", RED_PENCIL, "#B08C12", "#5E8A4A", "#8E5A96"))):
        cy = y + 500 + i * 52
        out += [hatch(x + 88, cy, 20, level, colour, f"h{i}"), icon(need, x + 118, cy - 18, 36), label(x + 164, cy + 8, name, 25, INK, HAND, 400)]
        if level < .25:
            out.append(label(x + 240, cy + 6, "anotar!", 25, RED_PENCIL, HAND, 400))
    for i, name in enumerate(("||", "›", "››", "››››")):
        bx = x + 80 + i * 74
        if i == 1:
            out.append(f'<ellipse cx="{bx}" cy="{y + 778}" rx="31" ry="23" fill="none" stroke="{RED_PENCIL}" stroke-width="3.5" transform="rotate(-8 {bx} {y + 778})"/>')
        out.append(label(bx, y + 789, name, 32, INK, HAND, 400, "middle"))
    # A margin note next to him, as a researcher would point at the subject.
    out += [f'<path d="M905 250Q862 290 836 372" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round"/><path d="M834 374l2 -20M834 374l17 -11" stroke="#fff" stroke-width="4" stroke-linecap="round"/>',
            label(912, 244, "espécime: Wilson", 34, "#FFFDF4", HAND, 400, "start", f'stroke="{INK}" stroke-width="6" paint-order="stroke"')]
    return svg(1600, 900, "".join(out))


def pebble(cx: float, cy: float, r: float, colour: str, opacity: float, seed: int) -> str:
    """An irregular, frosted piece of sea glass."""
    rng = random.Random(seed)
    points = [(cx + math.cos(a) * r * rng.uniform(.86, 1.12), cy + math.sin(a) * r * rng.uniform(.82, 1.06)) for a in (i * math.tau / 9 for i in range(9))]
    mid = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(points, points[1:] + points[:1])]
    path = f"M{mid[-1][0]:.1f} {mid[-1][1]:.1f}" + "".join(f"Q{p[0]:.1f} {p[1]:.1f} {m[0]:.1f} {m[1]:.1f}" for p, m in zip(points, mid)) + "Z"
    return (f'<path d="{path}" fill="#000" opacity=".22" transform="translate(2 5)"/><path d="{path}" fill="{colour}" opacity="{opacity}"/>'
            f'<path d="{path}" fill="none" stroke="#fff" stroke-width="2.4" opacity=".85"/>'
            f'<path d="M{cx - r * .55:.0f} {cy - r * .18:.0f}Q{cx - r * .45:.0f} {cy - r * .62:.0f} {cx:.0f} {cy - r * .64:.0f}" stroke="#fff" stroke-width="{r * .14:.1f}" fill="none" stroke-linecap="round" opacity=".8"/>')


def glass() -> str:
    """Almost nothing on screen: pieces of sea glass that only speak up when they must."""
    shade = ('<linearGradient id="fade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#062F38" stop-opacity="0"/>'
             '<stop offset="1" stop-color="#062F38" stop-opacity=".72"/></linearGradient>')
    white = lambda x, y, t, size, weight=600, anchor="start": label(x, y, t, size, "#F2FFFB", "Fredoka", weight, anchor, 'stroke="#06343C" stroke-width="5" paint-order="stroke"')
    out = [f"<defs>{shade}</defs>", picture(SHOTS / "day.png", 0, 0, 1600, 900), '<rect y="640" width="1600" height="260" fill="url(#fade)"/>']
    out += [pebble(92, 806, 58, "#7FD6C4", .85, 3), f'<clipPath id="g"><circle cx="92" cy="806" r="47"/></clipPath><g clip-path="url(#g)">{picture(face("happy"), 40, 752, 106, 106)}</g>',
            white(174, 800, "Abrindo o caixote", 34, 700), white(176, 838, "curioso com o que tem dentro", 22, 500)]
    colours = ("#F2B45A", "#FF6B52", "#F5E27A", "#9BDC8A", "#D9A2E4")
    for i, ((name, need), level) in enumerate(zip(NEEDS, (.82, .18, .66, .74, .48))):
        low = level < .25
        cx, r = 648 + i * 76, 38 if low else 27
        cy = 798 if low else 810
        if low:
            out += [f'<circle cx="{cx}" cy="{cy}" r="{r + k}" fill="none" stroke="#FF6B52" stroke-width="3" opacity="{o}"/>' for k, o in ((11, .65), (22, .3))]
            out.append(white(cx, cy - 72, "com sede", 24, 700, "middle"))
        out += [pebble(cx, cy, r, colours[i], .35 + .6 * level if not low else .95, 40 + i), icon(need, cx - r * .6, cy - r * .6, r * 1.2)]
    for i, name in enumerate(("II", "1×", "2×", "4×")):
        cx = 1330 + i * 68
        out += [pebble(cx, 810, 29, "#F4FFF9" if i == 1 else "#4FA9B4", .96 if i == 1 else .55, 60 + i),
                label(cx, 819, name, 24, INK if i == 1 else "#fff", "Fredoka", 700, "middle")]
    # "Why?" and the menu, the only two buttons.
    out += [pebble(1470, 62, 30, "#7FD6C4", .85, 80), label(1470, 74, "?", 34, INK, "Fredoka", 700, "middle"),
            pebble(1546, 62, 30, "#7FD6C4", .85, 81), f'<path d="M1533 52h26M1533 62h26M1533 72h26" stroke="{INK}" stroke-width="4.5" stroke-linecap="round"/>']
    out += [white(36, 58, "dia 7  ·  manhã  ·  céu limpo", 24, 500)]
    return svg(1600, 900, "".join(out))


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    render(notebook(), OUT / "A_caderno.png")
    render(glass(), OUT / "B_vidro_do_mar.png")
