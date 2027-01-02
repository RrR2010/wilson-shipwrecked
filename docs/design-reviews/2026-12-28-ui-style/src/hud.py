"""The pieces of the "patched sail" HUD that sit on the screen edges: the face camera, the knot
speed rope, the day board, the round buttons and the three thought balloons.

Example:
    body = face_cam(0, 660, 270, 240, "day_wonder") + knots(1336, 826, 1, 0.72)
"""
from __future__ import annotations

import math

from PIL import Image

from kit import (CANVAS, HAND, HEAD, INK, ROPE, SHADE, STITCH, SUN, TEAL, WOOD, WORK, icon, label, picture,
                 plank, rope)


def face(name: str) -> Image.Image:
    """The Wilson model's head alone with one of its faces (used by the alternative styles)."""
    return Image.open(WORK / f"shots/face_{name}.png").crop((66, 44, 446, 424))


def face_cam(x: float, y: float, w: float, h: float, shot: str, frame: float = 11) -> str:
    """The second camera on his face, in a wooden frame glued to the bottom left of what holds it."""
    # 1. The live picture, cut to the frame's shape without stretching.
    image = Image.open(WORK / f"shots/cam_{shot}.png")
    want = w / h
    cut_x = int(max(0.0, image.width - image.height * want) / 2)
    cut_y = int(max(0.0, image.height - image.width / want) / 2)
    out = [picture(image.crop((cut_x, cut_y, image.width - cut_x, image.height - cut_y)), x, y, w, h)]
    # 2. Only the two sides away from the screen edge need a frame, tied with a bit of rope.
    edge = f"M{x} {y}H{x + w}V{y + h}"
    out += [f'<path d="{edge}" fill="none" stroke="{INK}" stroke-width="{frame + 7}" stroke-linejoin="round"/>',
            f'<path d="{edge}" fill="none" stroke="{WOOD}" stroke-width="{frame}" stroke-linejoin="round"/>',
            rope(f"M{x + w - 34} {y - 8}L{x + w + 4} {y + 32}", 5), rope(f"M{x + w - 48} {y - 8}L{x + w + 4} {y + 46}", 5),
            f'<circle cx="{x + 16}" cy="{y}" r="4.5" fill="#6E6A66" stroke="{INK}" stroke-width="2"/>']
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
    out = [f'<g transform="translate({x} {y}) scale({s})">', plank(0, 0, 330, 94, 5, 0)]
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
    out = (f'<circle cx="{cx + 2}" cy="{cy + 4}" r="{r}" fill="#000" opacity="0.28"/>'
           f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{SUN if on else CANVAS}" stroke="{INK}" stroke-width="3.5"/>'
           f'<circle cx="{cx}" cy="{cy}" r="{r - 6}" fill="none" stroke="{STITCH}" stroke-width="1.6" stroke-dasharray="5 5"/>'
           f'<g transform="translate({cx} {cy}) scale({r / 34})" stroke="{INK}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">{signs[kind]}</g>')
    if name:
        out += label(cx, cy + r + 21, name, 18, CANVAS, HAND, 400, "middle", f'stroke="{INK}" stroke-width="4" paint-order="stroke"')
    return out


def speech(x: float, y: float, text: str) -> str:
    """What he says, caught by the face camera: a paper scrap pointing back at the frame."""
    width = max(118, 48 + len(text) * 11)
    return (f'<path d="M{x} {y - 26}H{x + width}Q{x + width + 14} {y} {x + width} {y + 24}H{x + 22}L{x - 16} {y + 40}L{x + 2} {y + 10}Q{x - 8} {y - 12} {x} {y - 26}Z" '
            f'fill="#FFFDF4" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>' + label(x + 20, y + 8, f"“{text}”", 26, INK, HAND, 400))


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
                   f'fill="#FBF5E6" stroke="{INK}" stroke-width="3.5"/><rect x="{left}" y="{top}" width="{w}" height="{h}" fill="{SHADE}"/>'
                   f'<rect x="{x - 30}" y="{top - 22}" width="60" height="22" fill="#F0E2B6" opacity="0.85" transform="rotate(4 {x} {top - 11})"/></g>'
                   f'<circle cx="{x}" cy="{y - 4}" r="6" fill="#FBF5E6" stroke="{INK}" stroke-width="3"/>')
    else:
        # A splash with points, filled with the colour of what he feels.
        cx, cy, n = x, top + h / 2, 22
        points = [(cx + math.cos(i / n * math.tau) * (w / 2 + (30 if i % 2 == 0 else 8)),
                   cy + math.sin(i / n * math.tau) * (h / 2 + (24 if i % 2 == 0 else 6))) for i in range(n)]
        out.append(f'<path d="M{x - 12} {top + h - 6}L{x} {y}L{x + 16} {top + h}Z" fill="#FFD9C9" stroke="{INK}" stroke-width="4"/>'
                   f'<path d="M{"L".join(f"{a:.0f} {b:.0f}" for a, b in points)}Z" fill="#FFD9C9" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    out += [icon(name, left + 17 + i * 62, top + 14, 52) for i, name in enumerate(icons)]
    return "".join(out) + "</g>"
