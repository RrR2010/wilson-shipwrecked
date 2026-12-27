"""Tiny SVG drawing kit in the style of the thought icons: 128x128, thick ink outline, flat fills.

Only paths, circles, ellipses, rects and `g` transforms are emitted (no gradients, filters,
text or CSS), which is the subset the existing hand-written icons already use.

How the code is kept compact: each icon is one dictionary line built from a few helpers
(`P`, `C`, `E`, `T`...); families with variations (pins, heaps, pots, fruit...) share one
shape function and pass only colour and marks; works reuse object drawings, scaled.
"""

from collections.abc import Iterable

# Outline colour and default width of the existing thought icons.
INK: str = "#2B2320"
W: int = 7

# Colour names of the catalogue (and the few the map already had), one place for all drawings.
# Compaction: a single whitespace-separated string is split into a dict instead of 60 quoted pairs.
HUE: dict[str, str] = dict(pair.split(":") for pair in """
red:#D0432F orange:#E8842C yellow:#EBC23C green:#7DA03A blue:#4C87B8 purple:#7C5593 brown:#96663A black:#2B2B30
white:#F2EADF grey:#8F877A tan:#C9A46B straw:#CFA255 rust:#A35A35 cream:#EFE3C2 ochre:#C08A35 pale:#E3CF9F
dark_brown:#5E4128 gold:#E5B53A violet:#9A6BC0 amber:#E39A2E speckled:#CDBFA5 charred:#4A3A31 beige:#DFC99A
ivory:#F4ECD2 glazed:#4F9C97 pale_green:#BFE3A6 grey_ochre:#A89A7C sand:#E8CF97 soot:#6D625A grey_green:#8A9A7A
olive:#7C7B32 pink_white:#F3D3CE pink:#E58F93 faded_red:#C4665A mossy:#6F8F45 yellow_green:#B9C948 lilac:#B99AD6
dark_amber:#A8621E deep_green:#3F7438 verdigris:#5FA08C faded_blue:#7C9DB5 dark:#6B4A2F faded_yellow:#E6CF7E
bleached:#E7DFCB sea_green:#57B59A bronze:#B98142 grey_white:#D5D3CC grey_ring:#9A958C
wood:#B98142 leaf:#6E9A3C flesh:#EC8E62 stone:#A49C90 iron:#7D8790 brass:#D6AA45 water:#6FC0E6 clay:#B9764A
""".split())


def _el(tag: str, f: str | None = None, s: str | None = None, w: float | None = None, **attrs: object) -> str:
    """Build one SVG element, adding fill/stroke/width only when they differ from the group defaults."""
    # Optional paint attributes are filtered in one comprehension instead of three `if`s.
    paint = {"fill": f, "stroke": s, "stroke-width": w}
    body = " ".join(f'{k}="{v}"' for k, v in {**attrs, **paint}.items() if v is not None)
    return f"<{tag} {body}/>"


def P(d: str, f: str | None = None, s: str | None = None, w: float | None = None) -> str:
    """Path."""
    return _el("path", f, s, w, d=d)


def C(x: float, y: float, r: float, f: str | None = None, s: str | None = None, w: float | None = None) -> str:
    """Circle."""
    return _el("circle", f, s, w, cx=x, cy=y, r=r)


def E(x: float, y: float, rx: float, ry: float, f: str | None = None, s: str | None = None, w: float | None = None) -> str:
    """Ellipse."""
    return _el("ellipse", f, s, w, cx=x, cy=y, rx=rx, ry=ry)


def R(x: float, y: float, wide: float, high: float, f: str | None = None, r: float = 4, w: float | None = None) -> str:
    """Rounded rectangle."""
    return _el("rect", f, None, w, x=x, y=y, width=wide, height=high, rx=r)


def G(transform: str, *parts: str) -> str:
    """Group under an SVG transform."""
    return f'<g transform="{transform}">{"".join(parts)}</g>'


def turn(angle: float, *parts: str, scale: float = 1.0) -> str:
    """Rotate (and optionally scale) parts around the icon centre."""
    return G(f"translate(64 64) rotate({angle}) scale({scale}) translate(-64 -64)", *parts)


def T(d: str, colour: str, w: float = 11) -> str:
    """Thick outlined stroke (rope, stick, stem): ink stroke underneath, colour stroke on top."""
    return P(d, s=INK, w=w + 11) + P(d, s=colour, w=w)


def D(points: Iterable[tuple[float, float]], r: float = 4, f: str = INK) -> str:
    """Dots without outline."""
    return "".join(C(x, y, r, f, "none") for x, y in points)


def L(d: str, colour: str = INK, w: float = 5) -> str:
    """Open detail line, thinner than the outline."""
    return P(d, "none", colour, w)


def gleam(x: float, y: float, k: float = 1.0) -> str:
    """White curved highlight for glossy things."""
    return L(f"M{x} {y + 14 * k}C{x} {y + 6 * k} {x + 6 * k} {y} {x + 14 * k} {y}", "#FFFFFF", 6)


def spark(x: float, y: float, r: float, f: str = "#FFF1A8") -> str:
    """Four-point sparkle."""
    q = r * 0.28
    return P(f"M{x} {y - r}L{x + q} {y - q}L{x + r} {y}L{x + q} {y + q}L{x} {y + r}L{x - q} {y + q}L{x - r} {y}L{x - q} {y - q}Z", f, w=4)


def flame(x: float, y: float, k: float = 1.0) -> str:
    """Small two-tone flame whose base is centred on (x, y)."""
    def tongue(a: float, colour: str, w: float) -> str:
        return P(f"M{x} {y}C{x - 20 * a} {y} {x - 22 * a} {y - 20 * a} {x - 6 * a} {y - 32 * a}C{x - 6 * a} {y - 22 * a} {x} {y - 22 * a} {x + 2 * a} {y - 44 * a}"
                 f"C{x + 12 * a} {y - 32 * a} {x + 24 * a} {y - 18 * a} {x + 16 * a} {y - 6 * a}C{x + 12 * a} {y - 1 * a} {x + 6 * a} {y} {x} {y}Z", colour, w=w)
    return tongue(k, HUE["orange"], 6) + tongue(k * 0.5, HUE["yellow"], 0)


def drop(x: float, y: float, k: float, colour: str = HUE["water"], w: float | None = None) -> str:
    """Water drop with its tip at (x, y) and size `k`."""
    return P(f"M{x} {y}C{x + 8 * k:g} {y + 18 * k:g} {x + 22 * k:g} {y + 30 * k:g} {x + 22 * k:g} {y + 44 * k:g}A{22 * k:g} {22 * k:g} 0 0 1 {x - 22 * k:g} {y + 44 * k:g}"
             f"C{x - 22 * k:g} {y + 30 * k:g} {x - 8 * k:g} {y + 18 * k:g} {x} {y}Z", colour, w=w)


def svg(*parts: str) -> str:
    """Wrap parts in the same header and default paint as the existing icons."""
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
            f'<g fill="none" stroke="{INK}" stroke-width="{W}" stroke-linecap="round" stroke-linejoin="round">{"".join(parts)}</g></svg>\n')
