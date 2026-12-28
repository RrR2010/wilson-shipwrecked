"""Drawing kit for the "patched sail" interface mock-ups: small functions that return SVG.

Example:
    render(svg(400, 200, sail(20, 20, 360, 160) + label(40, 80, "Dia 7", 40)), Path("demo.png"))
"""
from __future__ import annotations

import base64
import io
import math
import os
import random
import re
from pathlib import Path

import resvg_py
from PIL import Image

# WILSON_MOCKUP_WORK holds shots/, fonts/ttf/ and out/; WILSON_REPO is the game checkout (for its icons).
WORK = Path(os.environ.get("WILSON_MOCKUP_WORK", Path(__file__).parent))
ICONS = Path(os.environ.get("WILSON_REPO", "/home/claude/wilson-shipwrecked")) / "assets/icons"
# Palette: the ink and yellow the game already uses, plus canvas, rope, drift wood and his shirt red.
INK, CANVAS, SHADE, STITCH, ROPE = "#2B2320", "#F4E9CF", "#E4D2A8", "#9A7648", "#D3AE72"
WOOD, WOOD_DARK, RED, TEAL, SUN = "#A57B55", "#7E5B3E", "#D4482F", "#2F8F8B", "#EBC23C"
HEAD, HAND, BODY = "Shantell Sans", "Patrick Hand", "Fredoka"


def esc(text: str) -> str:
    """Escapes a string for an SVG text node."""
    return text.replace("&", "&amp;").replace("<", "&lt;")


def label(x: float, y: float, text: str, size: float, fill: str = INK, font: str = BODY,
          weight: int = 600, anchor: str = "start", extra: str = "") -> str:
    """One line of text whose baseline is at (x, y)."""
    return (f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" font-weight="{weight}" '
            f'fill="{fill}" text-anchor="{anchor}" {extra}>{esc(text)}</text>')


def torn(x: float, y: float, w: float, h: float, wave: float, seed: int) -> str:
    """Path of a rectangle whose edges sag and fray a little, like cut sail cloth."""
    rng = random.Random(seed)
    # 1. Walk the four sides in short steps, pushing each point slightly in or out.
    corners = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
    points: list[tuple[float, float]] = []
    for (ax, ay), (bx, by) in zip(corners, corners[1:] + corners[:1]):
        steps = max(2, int(math.dist((ax, ay), (bx, by)) / 26))
        nx, ny = (by - ay), -(bx - ax)
        norm = math.hypot(nx, ny)
        for i in range(steps):
            t = i / steps
            push = 0 if i == 0 else rng.uniform(-wave, wave) - math.sin(t * math.pi) * wave * 0.8
            points.append((ax + (bx - ax) * t + nx / norm * push, ay + (by - ay) * t + ny / norm * push))
    return "M" + "L".join(f"{px:.1f} {py:.1f}" for px, py in points) + "Z"


def sail(x: float, y: float, w: float, h: float, seed: int = 1, fill: str = CANVAS, wave: float = 3.5,
         patches: tuple[tuple[float, float, float, float], ...] = (), eyelets: bool = True) -> str:
    """A panel of sail cloth: drop shadow, weave, ink outline, stitched hem, patches and eyelets."""
    outline = torn(x, y, w, h, wave, seed)
    out = [f'<path d="{outline}" fill="#000" opacity="0.28" transform="translate(4 7)"/>',
           f'<path d="{outline}" fill="{fill}"/>', f'<path d="{outline}" fill="url(#weave)"/>']
    # Patches: a darker square with cross stitches, the mark of something mended.
    for px, py, pw, ph in patches:
        out.append(f'<g transform="rotate(-4 {px + pw / 2} {py + ph / 2})"><rect x="{px}" y="{py}" width="{pw}" '
                   f'height="{ph}" rx="4" fill="{SHADE}" stroke="{STITCH}" stroke-width="1.5"/>')
        for cx, cy in ((px, py), (px + pw, py), (px, py + ph), (px + pw, py + ph)):
            out.append(f'<path d="M{cx - 5} {cy - 5}l10 10M{cx + 5} {cy - 5}l-10 10" stroke="{STITCH}" stroke-width="2.2"/>')
        out.append("</g>")
    out.append(f'<path d="{outline}" fill="none" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>')
    out.append(f'<rect x="{x + 9}" y="{y + 9}" width="{w - 18}" height="{h - 18}" rx="9" fill="none" '
               f'stroke="{STITCH}" stroke-width="2" stroke-dasharray="9 7" opacity="0.75"/>')
    if eyelets:
        for cx, cy in ((x + 16, y + 16), (x + w - 16, y + 16), (x + 16, y + h - 16), (x + w - 16, y + h - 16)):
            out.append(f'<circle cx="{cx}" cy="{cy}" r="6.5" fill="#C9A24A" stroke="{INK}" stroke-width="2.5"/>'
                       f'<circle cx="{cx}" cy="{cy}" r="2.4" fill="{INK}"/>')
    return "".join(out)


def rope(points: str, width: float = 7) -> str:
    """A twisted rope along the SVG path `points`."""
    return (f'<path d="{points}" fill="none" stroke="{INK}" stroke-width="{width + 4}" stroke-linecap="round"/>'
            f'<path d="{points}" fill="none" stroke="{ROPE}" stroke-width="{width}" stroke-linecap="round"/>'
            f'<path d="{points}" fill="none" stroke="{STITCH}" stroke-width="{width}" stroke-dasharray="2.5 7"/>')


def plank(x: float, y: float, w: float, h: float, seed: int = 3, tilt: float = 0) -> str:
    """A piece of drift wood with grain, cracks and two nails."""
    rng = random.Random(seed)
    outline = torn(x, y, w, h, 3.0, seed)
    grain = "".join(f'<path d="M{x + rng.uniform(8, w * .4):.0f} {y + h * f:.0f}q{w * .2:.0f} {rng.uniform(-5, 5):.0f} '
                    f'{rng.uniform(w * .25, w * .55):.0f} 0" stroke="{WOOD_DARK}" stroke-width="2" fill="none" '
                    f'stroke-linecap="round"/>' for f in (.18, .42, .66, .86))
    nails = "".join(f'<circle cx="{cx}" cy="{y + h / 2}" r="4.5" fill="#6E6A66" stroke="{INK}" stroke-width="2"/>'
                    for cx in (x + 12, x + w - 12))
    return (f'<g transform="rotate({tilt} {x + w / 2} {y + h / 2})">'
            f'<path d="{outline}" fill="#000" opacity="0.28" transform="translate(4 7)"/>'
            f'<path d="{outline}" fill="{WOOD}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>{grain}{nails}</g>')


def icon(name: str, x: float, y: float, size: float, folder: str = "thought") -> str:
    """One of the game's own SVG icons, placed with its top left corner at (x, y)."""
    body = re.sub(r"^.*?<svg[^>]*>|</svg>\s*$", "", (ICONS / folder / f"{name}.svg").read_text(), flags=re.S)
    return f'<g transform="translate({x} {y}) scale({size / 128})">{body}</g>'


def picture(path: Path | Image.Image, x: float, y: float, w: float, h: float, extra: str = "") -> str:
    """A bitmap (file or PIL image) embedded in the SVG."""
    image = path if isinstance(path, Image.Image) else Image.open(path)
    buffer = io.BytesIO()
    image.save(buffer, "PNG")
    data = base64.b64encode(buffer.getvalue()).decode()
    return (f'<image x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="xMidYMid slice" '
            f'href="data:image/png;base64,{data}" {extra}/>')


def svg(w: int, h: int, body: str) -> str:
    """The whole document, with the cloth weave pattern every panel uses."""
    weave = (f'<pattern id="weave" width="7" height="7" patternUnits="userSpaceOnUse">'
             f'<path d="M0 1.5H7" stroke="{STITCH}" stroke-width="1" opacity="0.13"/>'
             f'<path d="M1.5 0V7" stroke="#fff" stroke-width="1.4" opacity="0.28"/></pattern>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{weave}</defs>{body}</svg>'


def render(document: str, out: Path) -> None:
    """Renders an SVG document to a PNG file with the downloaded open fonts."""
    data = resvg_py.svg_to_bytes(svg_string=document, font_dirs=[str(WORK / "fonts/ttf")], skip_system_fonts=True)
    out.write_bytes(bytes(data))
