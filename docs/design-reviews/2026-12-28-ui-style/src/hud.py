"""The pieces of the "patched sail" HUD: life-buoy portrait, need bottles, knot speed rope,
day board, round cork buttons and the three thought balloons.

Example:
    body = buoy(120, 700, 90, "happy") + bottle(300, 640, "Água", "thirst", 0.2)
"""
from __future__ import annotations

import math

from PIL import Image

from kit import (BODY, CANVAS, HAND, HEAD, INK, RED, ROPE, STITCH, SUN, TEAL, WORK, icon, label, picture,
                 plank, rope, sail)

# Liquid colour of each need's bottle.
LIQUID = {"hunger": "#E59A3A", "thirst": "#3FA7D6", "sleep": "#F2CC4D", "rest": "#7FB35A", "fun": "#B96FBE"}
NEEDS = (("Comida", "hunger"), ("Água", "thirst"), ("Fôlego", "sleep"), ("Conforto", "rest"), ("Ânimo", "fun"))


def face(name: str) -> Image.Image:
    """The real Wilson model's head with one of its faces, cut square."""
    return Image.open(WORK / f"shots/face_{name}.png").crop((66, 44, 446, 424))


def buoy(cx: float, cy: float, r: float, mood: str, uid: str = "b", badge: str = "") -> str:
    """Portrait inside a life buoy: the sea behind him, red and white ring, rope loops."""
    inner = r * 0.74
    out = [f'<circle cx="{cx + 4}" cy="{cy + 7}" r="{r}" fill="#000" opacity="0.28"/>',
           f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{CANVAS}" stroke="{INK}" stroke-width="4"/>']
    # 1. The four red bands of the ring.
    for start in (20, 110, 200, 290):
        a, b = math.radians(start), math.radians(start + 42)
        out.append(f'<path d="M{cx + r * math.cos(a):.1f} {cy + r * math.sin(a):.1f}A{r} {r} 0 0 1 '
                   f'{cx + r * math.cos(b):.1f} {cy + r * math.sin(b):.1f}L{cx + inner * math.cos(b):.1f} '
                   f'{cy + inner * math.sin(b):.1f}A{inner} {inner} 0 0 0 {cx + inner * math.cos(a):.1f} '
                   f'{cy + inner * math.sin(a):.1f}Z" fill="{RED}" stroke="{INK}" stroke-width="2.5"/>')
    # 2. The window with the sea and his face.
    out.append(f'<clipPath id="{uid}"><circle cx="{cx}" cy="{cy}" r="{inner}"/></clipPath>'
               f'<g clip-path="url(#{uid})"><rect x="{cx - r}" y="{cy - r}" width="{2 * r}" height="{2 * r}" fill="#A9DDE0"/>'
               f'<path d="M{cx - r} {cy + r * .34}q{r * .25} -{r * .14} {r * .5} 0t{r * .5} 0t{r * .5} 0t{r * .5} 0V{cy + r}H{cx - r}Z" fill="{TEAL}"/>'
               f'{picture(face(mood), cx - inner * 1.12, cy - inner * 1.02, inner * 2.24, inner * 2.24)}</g>'
               f'<circle cx="{cx}" cy="{cy}" r="{inner}" fill="none" stroke="{INK}" stroke-width="4"/>')
    # 3. The rope tied around the outside.
    loops = "".join(f'{"M" if i == 0 else "Q"}' + (
        f'{cx + (r + 4) * math.cos(math.radians(-25)):.1f} {cy + (r + 4) * math.sin(math.radians(-25)):.1f}' if i == 0 else
        f'{cx + (r + 17) * math.cos(math.radians(i * 90 - 70)):.1f} {cy + (r + 17) * math.sin(math.radians(i * 90 - 70)):.1f} '
        f'{cx + (r + 4) * math.cos(math.radians(i * 90 - 25)):.1f} {cy + (r + 4) * math.sin(math.radians(i * 90 - 25)):.1f}') for i in range(5))
    out.append(rope(loops, 4))
    # 4. A badge with the emotion's own icon, readable even when the face is tiny.
    if badge:
        out.append(f'<circle cx="{cx + r * .72}" cy="{cy - r * .72}" r="{r * .3}" fill="{CANVAS}" stroke="{INK}" stroke-width="3"/>'
                   + icon(badge, cx + r * .5, cy - r * .94, r * .44))
    return "".join(out)


def bottle(x: float, y: float, title: str, need: str, level: float, s: float = 1.0, names: bool = True) -> str:
    """A corked bottle 56 by 82 whose liquid is what is left of a need; low turns red."""
    low = level < 0.25
    shape = "M20 14H36V24C36 30 54 30 54 44V72Q54 82 44 82H12Q2 82 2 72V44C2 30 20 30 20 24Z"
    surface = 80 - 46 * max(level, 0.07)
    colour = RED if low else LIQUID[need]
    out = [f'<g transform="translate({x} {y}) scale({s})"><path d="{shape}" fill="#000" opacity="0.2" transform="translate(3 5)"/>',
           f'<path d="{shape}" fill="#EAF7F4"/><clipPath id="c{need}{int(x)}{int(y)}"><path d="{shape}"/></clipPath>',
           f'<path clip-path="url(#c{need}{int(x)}{int(y)})" d="M0 {surface}q14 -6 28 0t28 0V84H0Z" fill="{colour}"/>',
           f'<path d="{shape}" fill="none" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>',
           f'<rect x="19" y="4" width="18" height="12" rx="3" fill="#C08A55" stroke="{INK}" stroke-width="3"/>',
           f'<path d="M10 46V66" stroke="#fff" stroke-width="4" stroke-linecap="round" opacity="0.85"/>',
           f'<circle cx="29" cy="58" r="16" fill="{CANVAS}" stroke="{INK}" stroke-width="2"/>{icon(need, 16, 45, 26)}']
    if low:
        out.append(f'<path d="M-6 30l-8 -6M62 30l8 -6M28 -4v-10" stroke="{RED}" stroke-width="4" stroke-linecap="round"/>')
    out.append("</g>")
    if names:
        out.append(label(x + 28 * s, y + 101 * s, title, 16 * s, RED if low else INK, HAND, 400, "middle"))
    return "".join(out)


def knots(x: float, y: float, on: int = 1, s: float = 1.0) -> str:
    """Time speed as sailors count it: an anchor pauses, one, two or four knots run."""
    out = [f'<g transform="translate({x} {y}) scale({s})">', plank(0, 0, 366, 92, 8)]
    for index, (count, name) in enumerate(((0, "Parar"), (1, "1×"), (2, "2×"), (4, "4×"))):
        left = 30 + index * 80
        active = index == on
        out.append(f'<rect x="{left - 4}" y="8" width="76" height="76" rx="14" fill="{SUN if active else CANVAS}" '
                   f'stroke="{INK}" stroke-width="{4 if active else 2.5}"/>')
        if count == 0:
            out.append(f'<g transform="translate({left + 34} 40)" fill="none" stroke="{INK}" stroke-width="4.5" stroke-linecap="round">'
                       f'<circle cy="-18" r="5.5"/><path d="M0 -12V20M-11 -5H11M-19 5Q-17 21 0 21Q17 21 19 5"/></g>')
        else:
            out.append(rope(f"M{left + 2} 40H{left + 66}", 5))
            for k in range(count):
                cx = left + 34 + (k - (count - 1) / 2) * (13 if count == 4 else 22)
                out.append(f'<ellipse cx="{cx}" cy="40" rx="{6.5 if count == 4 else 9}" ry="11" fill="{ROPE}" stroke="{INK}" stroke-width="3"/>'
                           f'<path d="M{cx - 4} 33L{cx + 4} 47" stroke="{STITCH}" stroke-width="3"/>')
        out.append(label(left + 34, 76, name, 17, anchor="middle", font=HAND, weight=400))
    return "".join(out) + "</g>"


def day_board(x: float, y: float, day: int, moment: str, weather: str, hour: float, s: float = 1.0) -> str:
    """The days scratched on drift wood in groups of five, with a sun or moon on its way."""
    out = [f'<g transform="translate({x} {y}) scale({s})">', plank(0, 0, 330, 94, 5, -1.5)]
    night = moment == "noite"
    out.append(f'<circle cx="62" cy="47" r="33" fill="{"#25355C" if night else "#A9DDE0"}" stroke="{INK}" stroke-width="3.5"/>'
               f'<path d="M30 56q16 -8 32 0t32 0A33 33 0 0 1 30 56Z" fill="{TEAL}" stroke="{INK}" stroke-width="2.5"/>')
    angle = math.radians(180 + 180 * hour)
    out.append(f'<circle cx="{62 + 21 * math.cos(angle):.0f}" cy="{52 + 23 * math.sin(angle):.0f}" r="9" '
               f'fill="{"#E8ECF5" if night else SUN}" stroke="{INK}" stroke-width="2.5"/>')
    out.append(label(108, 40, f"Dia {day}", 30, INK, HEAD, 800))
    out.append(label(108, 70, f"{moment} · {weather}", 20, CANVAS, HAND, 400))
    # Tally marks: four upright scratches and the fifth across them.
    for i in range(day):
        group, one = divmod(i, 5)
        gx = 228 + group * 34
        path = f"M{gx - 4} {36}L{gx + 26} {20}" if one == 4 else f"M{gx + one * 8} 16l{(-1) ** i} 24"
        out.append(f'<path d="{path}" stroke="{CANVAS}" stroke-width="3.5" stroke-linecap="round"/>')
    return "".join(out) + "</g>"


def cork(cx: float, cy: float, kind: str, name: str = "", r: float = 34, on: bool = False) -> str:
    """A round wooden button with a drawn sign: spyglass, island, shell or wheel."""
    signs = {
        "follow": '<g fill="#C9A24A"><path d="M-18 8L-12 18L4 6L-2 -4Z"/><path d="M-2 -4L4 6L18 -5L11 -15Z"/></g>',
        "island": '<path d="M-18 12Q0 2 18 12Z" fill="#E8CB85"/><path d="M0 8Q4 -4 0 -14" fill="none"/><path d="M0 -14Q-12 -18 -15 -8Q-6 -14 0 -12Q4 -22 14 -16Q6 -16 0 -12Q10 -12 13 -3Q6 -10 0 -12Z" fill="#6FAE4E"/>',
        "sound": '<path d="M-16 10Q-20 -16 0 -17Q20 -16 16 10L6 16H-6Z" fill="#F2B8A0"/><path d="M0 16V-15M-6 15L-13 -9M6 15L13 -9" fill="none"/>',
        "menu": '<circle r="12" fill="none"/><circle r="3" fill="#2B2320"/><path d="M0 -19V19M-19 0H19M-13.5 -13.5L13.5 13.5M13.5 -13.5L-13.5 13.5" fill="none"/>',
    }
    out = (f'<circle cx="{cx + 3}" cy="{cy + 6}" r="{r}" fill="#000" opacity="0.28"/>'
           f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{SUN if on else CANVAS}" stroke="{INK}" stroke-width="3.5"/>'
           f'<circle cx="{cx}" cy="{cy}" r="{r - 7}" fill="none" stroke="{STITCH}" stroke-width="1.8" stroke-dasharray="6 6"/>'
           f'<g transform="translate({cx} {cy}) scale({r / 34})" stroke="{INK}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">{signs[kind]}</g>')
    if name:
        out += label(cx, cy + r + 21, name, 18, CANVAS, HAND, 400, "middle", f'stroke="{INK}" stroke-width="4" paint-order="stroke"')
    return out


def balloon(x: float, y: float, mode: str, icons: tuple[str, ...], s: float = 1.0) -> str:
    """Thought balloon whose tail points at (x, y): foam (think), photo (remember), burst (feel)."""
    w, h = 28 + 62 * len(icons), 80
    left, top = x - w / 2, y - h - 38
    out = [f'<g transform="translate({x} {y}) scale({s}) translate({-x} {-y})">']
    if mode == "think":
        # Sea foam: bubbles merged into one cloud.
        ring = [(left + i * w / 6, top + e) for i in range(7) for e in (6, h - 6)] + [(left + e, top + h / 2) for e in (4, w - 4)]
        out += [f'<circle cx="{a}" cy="{b}" r="20" fill="{INK}"/>' for a, b in ring]
        out += [f'<circle cx="{a}" cy="{b}" r="16.5" fill="#FBFFFD"/>' for a, b in ring]
        out.append(f'<rect x="{left}" y="{top}" width="{w}" height="{h}" fill="#FBFFFD"/>')
        out += [f'<circle cx="{x + dx}" cy="{y + dy}" r="{r}" fill="#FBFFFD" stroke="{INK}" stroke-width="3.5"/>' for dx, dy, r in ((6, -16, 8), (-2, 0, 5))]
    elif mode == "remember":
        # A faded photograph held with tape, a little askew.
        out.append(f'<g transform="rotate(-3 {x} {top + h / 2})"><rect x="{left - 12}" y="{top - 10}" width="{w + 24}" height="{h + 30}" '
                   f'fill="#FBF5E6" stroke="{INK}" stroke-width="3.5"/><rect x="{left}" y="{top}" width="{w}" height="{h}" fill="#E6D3AC"/>'
                   f'<rect x="{x - 30}" y="{top - 22}" width="60" height="22" fill="#F0E2B6" opacity="0.85" transform="rotate(4 {x} {top - 11})"/></g>'
                   f'<circle cx="{x}" cy="{y - 4}" r="6" fill="#FBF5E6" stroke="{INK}" stroke-width="3"/>')
    else:
        # A splash with points, filled with the colour of what he feels.
        cx, cy, n = x, top + h / 2, 22
        points = [(cx + math.cos(i / n * 6.2832) * (w / 2 + (30 if i % 2 == 0 else 8)),
                   cy + math.sin(i / n * 6.2832) * (h / 2 + (24 if i % 2 == 0 else 6))) for i in range(n)]
        out.append(f'<path d="M{x - 12} {top + h - 6}L{x} {y}L{x + 16} {top + h}Z" fill="#FFD9C9" stroke="{INK}" stroke-width="4"/>'
                   f'<path d="M{"L".join(f"{a:.0f} {b:.0f}" for a, b in points)}Z" fill="#FFD9C9" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    out += [icon(name, left + 17 + i * 62, top + 14, 52) for i, name in enumerate(icons)]
    return "".join(out) + "</g>"
