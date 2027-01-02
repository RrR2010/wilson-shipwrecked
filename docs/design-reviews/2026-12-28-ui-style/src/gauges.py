"""The five need indicators: each one IS the thing it measures, fills like a level and reacts
when it needs attention (grows, shakes, turns red, rings and says what is wrong).

Example:
    body = gauge("food", 300, 200, 0.8) + gauge("water", 400, 200, 0.1, phase=1.0)
"""
from __future__ import annotations

import math

from kit import CANVAS, HAND, INK, RED, STITCH, label

# Order, name shown, what it says when urgent.
STATS = (("food", "Comida", "com fome!"), ("water", "Água", "com sede!"), ("rest", "Descanso", "com sono!"),
         ("comfort", "Conforto", "desconforto!"), ("mood", "Ânimo", "que tédio!"))
URGENT = 0.25
EMPTY, BONE = "#D9D2C2", "#FFF9EA"


def _clip(uid: str, path: str, body: str, x: float = -36, y: float = -36, w: float = 72, h: float = 72) -> str:
    """Draws `body` only inside `path` and inside the rectangle given (the part that is left)."""
    return (f'<clipPath id="{uid}p"><path d="{path}"/></clipPath><clipPath id="{uid}r"><rect x="{x}" y="{y}" width="{w}" height="{h}"/></clipPath>'
            f'<g clip-path="url(#{uid}p)"><g clip-path="url(#{uid}r)">{body}</g></g>')


def _line(path: str, fill: str = "none", width: float = 3.5) -> str:
    """An inked path, the outline every icon of the game has."""
    return f'<path d="{path}" fill="{fill}" stroke="{INK}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"/>'


def food(level: float, uid: str, low: bool) -> str:
    """A fish: hunger eats it from the tail, leaving the bones."""
    body = "M-34 0C-24 -22 4 -26 20 -6L34 -18Q30 0 34 18L20 6C4 26 -24 22 -34 0Z"
    edge = -36 + 72 * level
    bones = _line("M-20 0H28M-8 -12V12M3 -13V13M13 -9V9M28 0L34 -14M28 0L34 14", width=3.2)
    head = _line("M-34 0C-29 -12 -22 -17 -14 -18V18C-22 17 -29 12 -34 0Z", "#F08C3A" if not low else RED, 3.2)
    return (bones + _clip(uid, body, f'<path d="{body}" fill="{RED if low else "#F08C3A"}"/><path d="M-10 -20Q2 0 -10 20M6 -18Q16 0 6 18" stroke="#FBC27A" stroke-width="4" fill="none"/>', w=36 + edge)
            + (_line(body) if level > .5 else "") + head + f'<circle cx="-23" cy="-4" r="4" fill="#fff" stroke="{INK}" stroke-width="2"/><circle cx="-23" cy="-4" r="1.8" fill="{INK}"/>')


def water(level: float, uid: str, low: bool) -> str:
    """Half a coconut shell: the water in it goes down."""
    cup = "M-30 -12H30C30 14 16 30 0 30S-30 14 -30 -12Z"
    surface = 28 - 40 * level
    inside = (f'<path d="{cup}" fill="#FBF1DC"/>'
              f'<path d="M-32 {surface}q8 -5 16 0t16 0t16 0t16 0V34H-32Z" fill="{RED if low else "#3FA7D6"}"/>')
    husk = _line("M-34 -13H34C34 20 18 33 0 33S-34 20 -34 -13ZM-30 -12C-30 14 -16 30 0 30S30 14 30 -12", "#8A5A34", 2.5)
    cracks = _line("M-18 -12l6 9l-7 8M16 -12l-4 7", width=2.6) if low else ""
    drop = '<path d="M0 -33C6 -25 9 -21 9 -18a9 9 0 0 1 -18 0c0 -3 3 -7 9 -15Z" fill="none" stroke="#D4482F" stroke-width="3" stroke-dasharray="4 3"/>' if low else _line("M0 -33C6 -25 9 -21 9 -18a9 9 0 0 1 -18 0c0 -3 3 -7 9 -15Z", "#8FD0EE", 2.5)
    return husk + _clip(uid, cup, inside) + _line(cup) + cracks + drop


def rest(level: float, uid: str, low: bool) -> str:
    """An eye: the lid comes down as he gets tired."""
    eye = "M-33 0C-20 -24 20 -24 33 0C20 24 -20 24 -33 0Z"
    lid = -22 + 40 * (1 - level)
    inside = (f'<path d="{eye}" fill="#FFFDF6"/><circle r="13" fill="#7A4A2A"/><circle r="6" fill="{INK}"/><circle cx="4" cy="-4" r="3" fill="#fff"/>'
              f'<path d="M-36 -30H36V{lid}Q0 {lid + 12} -36 {lid}Z" fill="{"#F4A896" if low else "#F2CC4D"}"/>'
              f'<path d="M-36 {lid}Q0 {lid + 12} 36 {lid}" stroke="{INK}" stroke-width="3.5" fill="none"/>')
    lashes = _line("M-20 -17l-5 -8M0 -19v-9M20 -17l5 -8", width=3)
    zzz = label(20, -22, "z", 20, INK, HAND, 400) + label(31, -32, "Z", 25, INK, HAND, 400) if low else ""
    closed = _line(f"M-27 7Q0 {lid + 8} 27 7M-16 {lid - 1}l-4 10M0 {lid + 2}v11M16 {lid - 1}l4 10", width=3.5) if low else ""
    return _clip(uid, eye, inside) + _line(eye) + ("" if low else lashes) + closed + zzz


def comfort(level: float, uid: str, low: bool) -> str:
    """A thatched shelter: it colours from the floor up and loses leaves when he suffers."""
    hut = "M-34 -2L0 -31L34 -2H26V28H-26V-2Z"
    top = 28 - 59 * level
    inside = (f'<path d="{hut}" fill="{RED if low else "#8DBB5C"}"/>'
              f'<path d="M-30 -5l8 8M-20 -13l9 10M-9 -22l10 11M9 -22l-10 11M20 -13l-9 10M30 -5l-8 8" stroke="#3F6B2E" stroke-width="3"/>')
    door = _line("M-9 28V12a9 9 0 0 1 18 0V28Z", "#6E4A2C", 3)
    falling = (_line("M24 -30q10 -2 12 8q-10 2 -12 -8Z", "#C9A227", 2.5) + _line("M-36 8q-2 10 8 12q2 -10 -8 -12Z", "#C9A227", 2.5)
               + '<path d="M-22 -30l-4 10M-10 -36l-4 10" stroke="#3FA7D6" stroke-width="4" stroke-linecap="round"/>') if low else ""
    return f'<path d="{hut}" fill="{EMPTY}"/>' + _clip(uid, hut, inside, y=top, h=36 - top) + _line(hut) + _line("M-26 -2H26", width=2.5) + door + falling


def mood(level: float, uid: str, low: bool) -> str:
    """A beach ball: boredom lets the air out of it."""
    squash = .45 + .55 * min(1.0, level * 1.6)
    rx, ry = 28 * (1 + (1 - squash) * .45), 28 * squash
    cy = 29 - ry
    ball = f"M{-rx} {cy}a{rx} {ry} 0 1 0 {2 * rx} 0a{rx} {ry} 0 1 0 {-2 * rx} 0Z"
    stripes = (f'<path d="{ball}" fill="{RED if low else "#B96FBE"}"/>'
               f'<path d="M0 {cy - ry}Q{-rx * 1.1} {cy} 0 {cy + ry}Q{-rx * .35} {cy} 0 {cy - ry}Z" fill="{CANVAS}"/>'
               f'<path d="M0 {cy - ry}Q{rx * 1.1} {cy} 0 {cy + ry}Q{rx * .35} {cy} 0 {cy - ry}Z" fill="#F2CC4D"/>')
    top = 29 - 2 * ry * level
    puff = _line(f"M{rx + 3} {cy - 6}l9 -5M{rx + 4} {cy + 3}h11", width=3) if low else ""
    valve = f'<circle cy="{cy - ry * .55}" r="4" fill="{INK}"/>'
    return f'<path d="{ball}" fill="{EMPTY}"/>' + _clip(uid, ball, stripes, y=top, h=34 - top) + _line(ball) + valve + puff


DRAW = {"food": food, "water": water, "rest": rest, "comfort": comfort, "mood": mood}


def gauge(kind: str, cx: float, cy: float, level: float, s: float = 1.0, phase: float = 0.6, name: bool = False,
          alert: bool = True, uid: str = "") -> str:
    """One indicator centred at (cx, cy). Below URGENT it grows, shakes with `phase`, rings and speaks."""
    low = alert and level < URGENT
    uid = uid or f"{kind}{int(cx)}x{int(cy)}l{int(level * 100)}"
    title, cry = next((t, c) for k, t, c in STATS if k == kind)
    # 1. Attention: bigger, tilted to and fro, two rings beating around it.
    grow = s * (1.3 + .05 * math.sin(phase * 2)) if low else s
    tilt = 11 * math.sin(phase * 3.1) if low else 0
    lift = 10 * s if low else 0
    out = []
    if low:
        beat = (phase % math.tau) / math.tau
        out += [f'<circle cx="{cx}" cy="{cy - lift}" r="{(54 + 18 * ((beat + k) % 1)) * s}" fill="none" stroke="{RED}" '
                f'stroke-width="{3.5 * s}" opacity="{.8 * (1 - (beat + k) % 1) + .1:.2f}"/>' for k in (0, .5)]
    # 2. A light disc behind keeps it readable over any part of the island.
    out.append(f'<circle cx="{cx}" cy="{cy - lift}" r="{38 * grow}" fill="{"#FFE3DA" if low else "#FFF8E8"}" stroke="{INK}" stroke-width="{3 * s}"/>')
    out.append(f'<g transform="translate({cx} {cy - lift}) rotate({tilt:.1f}) scale({grow * .82})">{DRAW[kind](level, uid, low)}</g>')
    if low:
        out += [f'<path d="M{cx + side * 57 * s} {cy - lift - 16 * s}q{side * 9 * s} {16 * s} 0 {32 * s}" stroke="{INK}" stroke-width="{3.5 * s}" fill="none" stroke-linecap="round"/>' for side in (-1, 1)]
        out.append(label(cx, cy - lift - 64 * s, cry, 25 * s, "#fff", HAND, 400, "middle", f'stroke="{RED}" stroke-width="{7 * s}" paint-order="stroke" stroke-linejoin="round"'))
    if name:
        out.append(label(cx, cy + (66 if low else 56) * s, title, 17 * s, RED if low else INK, HAND, 400, "middle"))
    return "".join(out)
