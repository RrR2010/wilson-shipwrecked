"""One drawing per new object of the content pack (`docs/design-reviews/content-pack/`).

Variations of a kind share a shape function and differ by colour *and* one telling mark,
so that they can still be told apart at balloon size.
"""

from kit import C, D, E, G, HUE as H, INK, L, P, R, T, drop, flame, gleam, spark, turn


# --- shared shapes: each family is written once and reused by its variations ---


def heap(colour: str, *marks: str, peak: int = 40) -> str:
    """Loose pile of something, with its own marks on top."""
    return P(f"M10 104C22 94 26 70 44 {peak + 10}C52 {peak} 70 {peak - 6} 80 {peak + 8}C96 {peak + 26} 100 92 118 104C104 114 26 114 10 104Z", colour) + "".join(marks)


def bowl(colour: str, inside: str, *marks: str) -> str:
    """Open vessel seen slightly from above."""
    return P("M14 56C16 92 38 112 64 112C90 112 112 92 114 56Z", colour) + E(64, 56, 50, 17, inside) + "".join(marks)


def chunk(colour: str, *marks: str) -> str:
    """Faceted lump."""
    return P("M22 80L32 44L62 26L96 38L110 72L92 102L46 106Z", colour) + "".join(marks)


def pin(colour: str, *marks: str) -> str:
    """Skittle."""
    return P("M52 46C40 36 44 12 64 12C84 12 88 36 76 46C74 56 96 74 90 98C86 116 42 116 38 98C32 74 54 56 52 46Z", colour) + "".join(marks)


def egg(colour: str, *marks: str) -> str:
    """Egg."""
    return P("M64 14C88 14 104 52 104 76C104 100 86 114 64 114C42 114 24 100 24 76C24 52 40 14 64 14Z", colour) + "".join(marks)


def guava(colour: str, *marks: str) -> str:
    """Round fruit with a leaf and the little crown guavas keep."""
    return (C(62, 70, 38, colour) + P("M54 108L58 98M64 110V100M74 108L68 98") + L("M62 32C62 24 66 18 70 14")
            + P("M68 24C78 10 96 12 104 18C96 32 80 34 68 24Z", H["leaf"], w=5) + "".join(marks))


def grub(k: float, *marks: str) -> str:
    """Plump segmented larva curled like a comma; `k` is its size."""
    body = (P("M20 78C14 50 38 32 64 40C86 46 106 38 110 56C114 74 96 80 82 76C70 74 62 74 58 86C50 108 24 102 20 78Z", H["cream"])
            + L("M34 46C42 56 42 72 26 88M56 40C58 52 54 66 40 100M80 44C76 54 76 66 80 76") + D([(98, 56)], 5) + L("M100 70L108 68", INK, 4))
    return turn(0, body, scale=k) + "".join(marks)


def figure(colour: str, *marks: str) -> str:
    """Little modelled person."""
    return (P("M44 58C30 58 14 66 18 78C22 88 36 76 44 76L40 108C38 118 58 118 60 108L64 94L68 108C70 118 90 118 88 108L84 76C92 76 106 88 110 78C114 66 98 58 84 58Z", colour)
            + C(64, 36, 24, colour) + D([(55, 34), (73, 34)]) + L("M55 46C60 50 68 50 73 46") + "".join(marks))


def pot(colour: str, *marks: str) -> str:
    """Bellied jar with a narrow neck."""
    return (P("M46 30C46 44 20 52 20 80C20 102 38 114 64 114C90 114 108 102 108 80C108 52 82 44 82 30Z", colour)
            + E(64, 26, 24, 9, H["dark_brown"]) + "".join(marks))


def chime(colour: str, bits: str, ribs: str = "") -> str:
    """Three cords hanging from a stick, each ending in `bits` (a path drawn around x=0, y=0)."""
    drops = "".join(L(f"M{x} 24V{y}", H["tan"], 6) + G(f"translate({x} {y})", P(bits, colour, w=5), L(ribs, H["tan"], 4) if ribs else "") for x, y in ((28, 62), (64, 80), (100, 54)))
    return drops + T("M14 24H114", H["wood"], 8)


def stick(colour: str, d: str = "M26 106L102 22", w: float = 12) -> str:
    """Single rod."""
    return T(d, colour, w)


def rope_coil(colour: str, *marks: str) -> str:
    """Coil of rope seen from above, with one loose end."""
    return "".join(E(60, 68, rx, ry, s=INK, w=21) + E(60, 68, rx, ry, s=colour, w=10) for rx, ry in ((44, 34), (24, 17))) + T("M96 90C104 100 110 104 120 100", colour, 9) + "".join(marks)



def feather(colour: str) -> str:
    """Feather leaning to the right."""
    return (P("M28 104C24 66 56 22 108 14C112 50 96 88 58 98L66 82L44 94Z", colour) + L("M18 114C40 90 66 58 96 28") + L("M50 76L52 58M66 60L70 42M58 68L80 66", INK, 4))


def ladder(rails: str, rungs: str, *extra: str) -> str:
    """Ladder from two rail paths and a rung path."""
    return T(rails, H["tan"], 7) + T(rungs, H["wood"], 8) + "".join(extra)


def shell_fan(x: float, y: float, k: float, colour: str) -> str:
    """Scallop shell used on its own."""
    return G(f"translate({x} {y}) scale({k})", P("M0 24L-26 -2C-24 -28 24 -28 26 -2Z", colour, w=7 / k), L("M0 20L-13 -14M0 20V-20M0 20L13 -14", INK, 4 / k))


# --- the catalogue, one entry per object id ---

OBJECTS: dict[str, str] = {
    # camp
    "coir_tuft": P("M14 92L28 78L12 66L34 62L24 40L48 50L48 24L64 42L78 18L82 46L106 32L98 58L120 62L100 76L114 94L88 92C78 108 46 108 36 94Z", H["brown"]) + L("M40 80C38 62 60 58 62 72C64 84 48 86 48 76M66 66C72 50 94 58 88 72C84 84 70 82 74 74M52 92C62 100 78 98 84 88M42 58L50 66M76 46L70 56", H["tan"], 5),
    "woven_basket": bowl(H["tan"], H["dark_brown"], L("M20 76C44 90 84 90 108 76M30 96C50 106 78 106 98 96M40 78L44 106M64 84V110M88 78L84 106", H["dark_brown"], 5)),
    "torch": stick(H["wood"], "M34 114L68 66") + turn(36, P("M46 62C36 46 40 30 54 28H76C90 32 92 48 82 62Z", H["charred"]), L("M46 50H82", H["tan"], 7)) + flame(92, 34, 0.8),
    "chopping_block": P("M20 46V96C20 106 40 114 64 114C88 114 108 106 108 96V46Z", H["wood"]) + E(64, 46, 44, 18, H["pale"]) + E(64, 46, 24, 9, s=H["wood"], w=5) + L("M34 78V98M94 70V92", H["dark_brown"]) + L("M70 40L92 30", INK, 7),
    "sea_salt": heap(H["white"], P("M48 60L58 50L68 60L58 70Z", "#FFFFFF", w=4), P("M70 82L82 72L92 84L80 94Z", "#FFFFFF", w=4), P("M30 90L40 82L50 92L40 100Z", "#FFFFFF", w=4), spark(98, 38, 15, "#FFFFFF")),
    "big_basket": P("M20 56C10 56 8 28 30 34M108 56C118 56 120 28 98 34", w=8) + P("M10 50L24 108C40 118 88 118 104 108L118 50Z", H["tan"]) + E(64, 50, 54, 14, H["dark_brown"]) + L("M24 68L60 110M44 66L84 112M68 66L102 100M104 68L68 110M84 66L44 112M60 66L26 100", H["dark_brown"], 5),
    "leaf_tinder": "".join(G(f"rotate({a} 64 104)", P("M64 104C40 80 46 40 64 18C82 40 88 80 64 104Z", H["gold"]), L("M64 96V36", H["brown"], 4)) for a in (-44, 44, 0)) + T("M46 96H82", H["brown"], 6),
    "frond_torch": stick(H["green"], "M38 116L68 70", 13) + L("M46 104L52 108M56 90L62 94", INK, 4) + "".join(G(f"rotate({a} 70 68)", P("M70 68C58 52 60 30 70 14C80 30 82 52 70 68Z", H["gold"])) for a in (8, 74, 42)) + T("M60 62L80 76", H["brown"], 6),
    "carapace_bowl": P("M10 54L4 40L22 44M118 54L124 40L106 44", H["orange"]) + bowl(H["orange"], "#F6B26B", D([(40, 82), (88, 82), (64, 96)], 6, "#C45A1C"), gleam(26, 70)),
    "kindling": T("M18 96L104 40M80 56L88 30", H["pale"], 7) + T("M28 36L110 100M48 52L30 66", H["wood"], 7) + T("M58 114L70 14M66 46L90 30", H["tan"], 7),
    "wax_stick": P("M46 46C40 70 52 88 44 112H80C86 92 74 70 82 46Z", H["beige"]) + E(64, 46, 18, 7, H["cream"]) + P("M48 48C46 58 44 68 50 68C56 68 54 56 56 52", H["cream"], w=5) + L("M64 44C60 34 66 28 62 20") + flame(62, 24, 0.45),
    "iron_pan": P("M10 68V80C14 94 36 104 64 104C92 104 114 94 118 80V68Z", "#59616A") + E(64, 68, 54, 28, H["iron"]) + E(64, 68, 38, 18, s="#59616A", w=5) + D([(46, 64), (54, 72), (86, 62)], 6, H["rust"]) + D([(20, 68), (108, 68)], 4),
    "fiber_mat": P("M32 30H114L96 100H14Z", H["tan"]) + L("M27 48H109M22 66H105M18 84H100M52 32L34 98M72 32L54 98M92 32L74 98", H["dark_brown"], 4) + L("M16 108L12 118M36 108L34 118M56 108V118M76 108L78 118M94 108L98 118", H["tan"], 5),
    # games
    "shell_chime": chime(H["white"], "M0 -10L19 10C18 30 -18 30 -19 10Z", "M0 -6L-10 20M0 -6V23M0 -6L10 20"),
    "coconut_pin": pin(H["brown"], L("M46 74C50 84 48 96 52 104M76 72C80 84 76 92 80 102M58 22C54 28 54 34 58 40", H["dark_brown"]), L("M54 48H74", H["cream"], 6)),
    "clay_figure": figure(H["ochre"]),
    "bone_die": P("M64 12L110 38V90L64 116L18 90V38Z", H["ivory"]) + L("M18 38L64 64L110 38M64 64V116", INK, 6) + D([(64, 38)], 8) + D([(32, 62), (50, 92)], 6) + D([(78, 74), (87, 84), (96, 94)], 6),
    "spinning_top": turn(14, P("M26 58C26 80 52 96 64 116C76 96 102 80 102 58Z", H["red"]), E(64, 56, 42, 14, "#E57A62"), T("M64 52V22", H["wood"], 9), L("M40 80C54 88 74 88 88 80", H["cream"], 6)) + L("M8 92C10 104 20 112 32 114M116 30C122 40 122 52 118 60", INK, 5),
    "glass_chime": chime(H["sea_green"], "M-4 -10L15 6L4 30L-15 12Z") + spark(108, 100, 13, "#FFFFFF"),
    "stone_pin": pin(H["stone"], D([(56, 74), (74, 90), (52, 96), (68, 26), (76, 68)], 4, H["soot"]), L("M62 56L70 68L62 78L70 88", INK, 4)),
    "wood_pin": pin("#E0BC7E", L("M46 72H82M42 86H86", H["red"], 8), L("M54 46H74", H["brown"], 6)),
    "fired_figure": figure(H["glazed"], gleam(46, 20), gleam(46, 68, 0.8), L("M52 84H76", H["cream"], 6)),
    "husk_ball": C(64, 66, 46, H["wood"]) + L("M30 46C52 56 72 80 76 110M46 26C74 36 98 56 108 80M22 70C40 78 52 92 54 108M74 22C86 28 96 36 100 44", H["dark_brown"], 5) + L("M22 40L10 32M100 98L112 108M64 20L62 8", H["dark_brown"], 5),
    "skipping_stone": E(70, 50, 38, 16, H["stone"]) + gleam(46, 40, 0.7) + L("M24 30L10 22M22 48H6M28 68L14 76", INK, 5) + "".join(E(70, 100, rx, ry, s=H["blue"], w=5) for rx, ry in ((18, 5), (46, 15))),
    # cave
    "crystal_geode": P("M14 74C10 40 40 18 68 20C98 22 118 46 114 74C108 108 24 112 14 74Z", H["stone"]) + P("M30 72C28 50 48 36 68 38C88 40 100 54 98 72C92 96 36 96 30 72Z", H["charred"], w=5) + P("M36 80L44 56L54 78L64 46L76 78L86 54L92 80C78 92 50 92 36 80Z", H["violet"], w=4) + spark(98, 26, 16),
    "drip_spike": P("M34 116L48 100L46 86L54 74L58 52C60 42 70 42 72 52L76 72L84 84L80 98L96 116Z", H["cream"]) + L("M54 76C62 80 70 78 76 74M47 98C58 104 72 102 80 96", H["tan"], 5) + P("M64 6C70 16 75 22 75 28A11 11 0 0 1 53 28C53 22 58 16 64 6Z", H["water"], w=5) + L("M44 46L36 40M84 46L92 40", H["water"], 5),
    "clay_pot": pot(H["ochre"], L("M28 70C50 80 78 80 100 70", H["dark_brown"], 6), L("M32 84L42 94L52 84L64 96L76 84L86 94L96 84", H["dark_brown"], 5)),
    "glow_fungus": L("M14 46L4 40M26 24L20 14M58 12V2M100 20L108 10M116 50L126 46", "#7FBF5A", 6) + "".join(P(f"M{x - 7} 112L{x - 4} {y}H{x + 4}L{x + 7} 112Z", H["cream"], w=5) + P(f"M{x - r} {y}C{x - r} {y - r * 1.2} {x + r} {y - r * 1.2} {x + r} {y}Z", H["pale_green"]) for x, y, r in ((34, 74, 22), (98, 86, 18), (66, 60, 32))) + D([(56, 46), (76, 50), (30, 66)], 4, "#FFFFFF"),
    "drawn_stone": P("M12 96L22 34L56 18L108 28L118 92L88 110L34 110Z", H["grey_ochre"]) + L("M38 46A7 7 0 1 0 38 45M38 53V70M38 70L30 84M38 70L46 84M38 60L28 50M38 60L48 52M62 80H102L94 92H70ZM80 80V44L100 70Z", "#8A3F1E", 5),
    "small_pot": G("translate(14 30) scale(.78)", P("M46 40C46 52 24 58 24 82C24 102 42 114 64 114C86 114 104 102 104 82C104 58 82 52 82 40Z", H["sand"], w=8.5), E(64, 36, 26, 10, H["dark_brown"], w=8.5), L("M30 80H98", H["clay"], 9)),
    "glazed_pot": P("M50 30C52 42 30 48 30 70C30 90 44 102 48 116H80C84 102 98 90 98 70C98 48 76 42 78 30Z", "#35323A") + E(64, 26, 20, 8, H["soot"]) + gleam(40, 56, 1.6) + L("M82 96L88 86", "#FFFFFF", 6),
    "crystal_chip": turn(-8, P("M66 8L92 44L82 106L58 120L38 92L42 42Z", H["violet"]), L("M66 8L62 48L42 42M62 48L92 44M62 48L58 120", "#E7D6F5", 5)) + spark(104, 90, 18) + spark(24, 24, 12),
    "ochre_stone": P("M20 84L24 50L50 26L84 32L104 56L96 90L62 100Z", H["ochre"]) + L("M24 50L58 58L84 32M58 58L62 100", "#8A5F1E", 5) + D([(20, 108), (36, 114), (54, 112), (100, 104), (112, 112)], 6, H["ochre"]),
    "clay_lump": P("M18 82C14 62 30 50 44 46C52 28 88 26 96 48C114 56 118 80 106 94C88 114 34 110 18 82Z", H["clay"]) + E(52, 70, 11, 8, "#94583A", w=4) + E(82, 62, 9, 7, "#94583A", w=4) + L("M62 90C72 94 84 92 92 86", "#94583A", 6),
    "clay_lamp": P("M12 72C16 98 38 108 60 108C82 108 98 98 102 82L122 66L100 64Z", H["clay"]) + E(58, 68, 46, 15, H["soot"]) + L("M108 66L114 54") + L("M112 44C104 34 118 28 110 16", H["grey"], 5) + D([(36, 88), (48, 96), (66, 90)], 6, H["soot"]),
    "flint_nodule": chunk(H["black"], L("M62 26L60 62L32 44M60 62L110 72M60 62L46 106", "#77757F", 5), gleam(40, 50, 0.8)) + spark(106, 28, 18, H["yellow"]) + spark(20, 24, 11, H["orange"]),
    # coast
    "sand_castle": P("M14 112V70H30V80H42V34H52V44H60V34H70V44H78V34H88V80H98V70H114V112Z", H["sand"]) + D([(56, 62), (74, 58)], 6) + P("M58 112V94C58 82 74 82 74 94V112Z", H["dark_brown"], w=5) + L("M20 96H30M100 92L108 94", H["ochre"], 5) + L("M65 34V12") + P("M65 12L86 18L65 26Z", H["red"], w=4),
    "drift_net": P("M16 26C44 40 84 40 112 22C104 54 106 82 116 108C84 96 48 98 12 112C24 82 22 54 16 26Z", "#DDE3D3", "none") + L("M24 36L96 100M48 40L108 92M80 36L108 62M20 62L60 100M104 34L32 104M74 38L20 92M46 38L22 60M108 68L80 98", H["grey_green"], 5) + P("M16 26C44 40 84 40 112 22C104 54 106 82 116 108C84 96 48 98 12 112C24 82 22 54 16 26Z", "none", INK, 9) + D([(16, 26), (112, 22), (116, 108), (12, 112)], 9, H["tan"]),
    "limpets": "".join(P(f"M{x - r} {y}C{x - r * .6} {y - r * .5} {x - r * .3} {y - r} {x} {y - r}C{x + r * .3} {y - r} {x + r * .6} {y - r * .5} {x + r} {y}C{x + r * .5} {y + r * .35} {x - r * .5} {y + r * .35} {x - r} {y}Z", H["grey_white"]) + L(f"M{x} {y - r}L{x - r * .5} {y + r * .15}M{x} {y - r}V{y + r * .2}M{x} {y - r}L{x + r * .5} {y + r * .15}", H["soot"], 5) for x, y, r in ((40, 62, 28), (92, 68, 24), (62, 104, 34))),
    "sealed_note": turn(-32, P("M10 64C10 46 22 40 40 40H76C90 40 92 52 100 52H112V76H100C92 76 90 88 76 88H40C22 88 10 82 10 64Z", H["amber"]), R(30, 52, 48, 24, H["cream"], 6, 5), L("M46 52V76", H["red"], 6), R(110, 50, 12, 28, H["brown"], 3, 6), gleam(22, 46, 0.8)),
    "glass_float": C(64, 70, 46, H["sea_green"]) + L("M30 40C46 60 50 92 44 110M98 40C82 60 78 92 84 110M20 66C44 78 84 78 108 66M64 24V116", H["tan"], 6) + gleam(34, 46) + T("M52 24C52 8 76 8 76 24", H["tan"], 5),
    "dried_kelp": T("M22 118C48 100 24 82 50 68C78 54 54 38 80 28C90 24 100 22 108 10", H["olive"], 13) + "".join(E(x, y, 11, 15, "#A5A24A", w=5) for x, y in ((24, 82), (76, 76), (52, 34), (106, 42))) + L("M32 90L40 94M66 70L58 64M60 40L68 46M98 36L90 28", INK, 5),
    "coral_chunk": P("M22 96C10 84 14 64 30 62C24 40 46 26 60 38C68 18 98 24 96 48C116 48 124 76 108 88C112 106 90 116 76 106C62 118 38 114 40 100C32 106 26 102 22 96Z", H["pink_white"]) + "".join(E(x, y, 8, 7, "#C77F80", w=4) for x, y in ((44, 58), (76, 46), (66, 78), (94, 72), (42, 86), (84, 94))),
    "coral_stick": T("M58 118C62 92 56 76 64 56C70 40 66 28 70 12M62 78C46 70 40 58 40 40M40 58L22 46M66 52C82 50 92 40 94 24M86 42L108 46M60 96L84 88", H["pink"], 9) + D([(64, 56), (62, 78), (60, 96)], 4, "#A8474F"),
    "sea_glass": P("M40 22L84 16C96 26 112 50 110 62L92 100C82 110 56 112 46 106L18 72C18 58 30 30 40 22Z", "#A6DDB9") + P("M46 36L80 32L94 62L80 90L52 92L34 68Z", "#7FCB9D", "none") + D([(56, 50), (72, 46), (78, 70), (60, 76), (48, 66)], 4, "#E8F7EC") + spark(106, 104, 15, "#FFFFFF"),
    "scraper_shell": P("M14 96C30 40 74 16 116 18C106 30 108 40 98 46C104 56 92 62 90 68C92 80 78 80 74 88C64 100 40 108 14 96Z", H["white"]) + L("M24 92C44 66 68 48 98 34M40 96C54 82 68 72 86 64M22 80C36 56 58 40 82 30", H["tan"], 5) + L("M20 112C46 120 70 112 84 100", H["iron"], 6),
    "cuttlebone": turn(38, P("M64 6C88 24 98 56 92 90C88 110 76 120 64 122C52 120 40 110 36 90C30 56 40 24 64 6Z", H["white"]), L("M46 52L64 42L82 52M42 70L64 58L86 70M42 88L64 76L86 88M48 104L64 96L80 104", H["tan"], 5)),
    "hermit_shell": turn(-24, P("M8 66C24 58 30 56 34 46C46 46 50 36 56 30C70 32 76 22 88 24C112 30 122 54 118 76C112 98 90 102 72 94C52 92 26 84 8 66Z", H["ochre"]), L("M34 46C44 58 42 72 36 80M56 30C70 46 68 76 56 90M88 24C102 46 98 78 84 96", H["dark_brown"], 6), E(100, 66, 13, 22, H["pink_white"], w=5)) + D([(16, 112), (32, 104), (38, 120)], 5, H["dark_brown"]),
    "red_buoy": P("M34 46C20 62 22 96 46 108H82C106 96 108 62 94 46C82 32 46 32 34 46Z", H["red"]) + P("M42 70C50 62 60 68 54 76C48 82 38 78 42 70ZM78 88C86 84 92 92 86 96C80 100 72 94 78 88Z", H["cream"], "none") + L("M28 72C50 82 78 82 100 72", H["white"], 8) + T("M50 36C50 8 78 8 78 36", H["iron"], 7) + L("M10 112C22 104 34 120 46 112C58 104 70 120 82 112C94 104 106 120 118 112", H["blue"], 7),
    # garden
    "black_soil": heap(H["dark_brown"], D([(46, 68), (66, 56), (80, 76), (38, 92), (62, 90), (92, 96)], 6, "#38261A"), L("M70 46C70 36 80 34 80 26", H["pink"], 7)),
    "seed_heap": heap(H["sand"], "".join(E(x, y, 5, 7, H["dark_brown"], w=3) for x, y in ((56, 56), (74, 64), (46, 76), (64, 80), (86, 88), (34, 94), (58, 98), (78, 100))), peak=46) + E(108, 76, 6, 8, H["dark_brown"], w=4) + E(20, 78, 6, 8, H["dark_brown"], w=4),
    "wrack_heap": heap("#7A5B2E", T("M22 100C40 80 30 62 48 52M56 106C70 84 54 68 72 48M84 104C78 86 100 80 90 66", "#9B7C3A", 7), gleam(50, 46, 0.9)) + L("M100 44C106 36 96 30 102 22M26 46C20 38 30 32 24 24", H["olive"], 6),
    "grub_log": turn(-10, P("M22 52H96V102H22C8 102 8 52 22 52Z", "#D8BC8A"), E(98, 77, 16, 25, H["pale"]), E(98, 77, 6, 11, s=H["wood"], w=5), D([(34, 68), (50, 88), (68, 66)], 7, H["dark_brown"])) + T("M62 60C58 40 72 28 86 32", H["cream"], 13) + D([(84, 28)], 4),
    "seed_bag": P("M46 44C26 58 16 82 22 100C28 118 100 118 106 100C112 82 102 58 82 44L92 20C80 28 72 12 64 20C56 12 48 28 36 20Z", H["faded_red"]) + T("M42 44H86", H["tan"], 8) + L("M86 46C98 50 100 60 96 68", H["tan"], 6) + "".join(E(x, y, 5, 7, H["cream"], w=3) for x, y in ((52, 78), (68, 90), (80, 74))),
    "clay_soil": heap("#A7A39B", L("M46 66C56 54 70 52 78 60M32 90C48 82 66 96 98 88", "#7F7B74", 6), gleam(42, 52, 1.2), gleam(78, 76, 0.8)),
    "soil_mound": P("M24 108C30 80 46 66 64 66C82 66 98 80 104 108C88 118 40 118 24 108Z", H["dark_brown"]) + D([(46, 92), (70, 86), (86, 102), (58, 104)], 5, "#38261A") + T("M64 68V30", H["wood"], 6) + P("M64 40C52 24 36 26 30 32C38 46 54 48 64 40ZM64 30C72 12 90 12 98 18C90 34 76 38 64 30Z", H["leaf"], w=5),
    "ash_heap": heap(H["grey_white"], D([(48, 72), (72, 66), (62, 94), (88, 92), (34, 96)], 5, H["grey"]), D([(58, 80), (78, 82)], 6, H["orange"]), L("M66 34C56 24 78 20 68 8M90 46C84 38 98 34 92 24", H["grey"], 6), peak=48),
    "green_seeds": "".join(G(f"rotate({a} {x} {y})", E(x, y, 17, 25, H["green"]), L(f"M{x} {y - 14}C{x + 5} {y - 4} {x + 5} {y + 6} {x} {y + 14}", "#CBE07E", 5)) for x, y, a in ((64, 42, 8), (36, 84, -40), (92, 84, 40))),
    "grub_twig": stick(H["wood"], "M16 108L78 56M52 78L48 52", 13) + D([(46, 84)], 6, H["dark_brown"]) + T("M76 58C76 30 96 24 108 36", H["cream"], 15) + L("M82 40L90 46M94 30L96 40", INK, 4) + D([(108, 38)], 4),
    "gourd_pail": T("M38 58C8 4 120 4 90 58", H["tan"], 6) + P("M54 28C40 32 40 54 50 62C28 66 18 80 20 92C24 110 42 118 64 118C86 118 104 110 108 92C110 80 100 66 78 62C88 54 88 32 74 28Z", H["ochre"]) + E(64, 29, 13, 6, H["water"], w=5) + L("M50 62C60 66 68 66 78 62", H["dark_brown"], 5) + L("M32 90C32 100 38 106 46 108", "#E5B86A", 7) + drop(108, 100, 0.41, w=5),
    "dibber": turn(32, T("M46 20H82", H["wood"], 11), P("M54 24H74L72 82L64 108L56 82Z", H["wood"]), P("M56 72H72L71.5 82L64 108L56.5 82Z", H["dark_brown"], w=5)) + D([(24, 112), (56, 118), (100, 100)], 7, H["dark_brown"]),
    # forest
    "hollow_log": turn(-8, P("M30 38H98C112 38 112 96 98 96H30Z", H["wood"]), E(30, 67, 18, 29, H["pale"]), E(30, 67, 10, 19, H["charred"], w=5), P("M46 38C50 52 60 46 64 56C70 46 80 56 84 44C90 50 96 44 98 38Z", H["mossy"], w=5), L("M56 76H86M68 86H98", H["dark_brown"], 5)) + L("M14 108H112", H["mossy"], 8),
    "wild_guava": guava(H["yellow_green"], gleam(38, 50)),
    "orchid": T("M64 120C62 100 66 90 64 78", H["leaf"], 7) + P("M62 118C40 112 30 96 30 84C46 88 58 100 62 118ZM66 118C86 114 98 100 100 88C84 92 70 102 66 118Z", H["leaf"], w=5) + "".join(G(f"rotate({a} 64 50)", E(64, 26, 16, 24, H["lilac"])) for a in (0, 72, 144, 216, 288)) + C(64, 50, 12, H["yellow"]) + D([(60, 48), (68, 52)], 3, H["purple"]),
    "resin_lump": P("M64 14C70 34 100 52 102 72C104 92 88 98 78 94C78 110 66 112 64 98C54 104 22 100 26 76C30 52 58 36 64 14Z", H["amber"]) + gleam(40, 58, 1.2) + D([(72, 114)], 7, H["amber"]),
    "wood_grub": grub(1.0),
    "bark_plate": P("M26 20C54 10 86 14 108 26C100 56 100 84 106 108C80 118 46 116 20 106C30 80 32 50 26 20Z", H["brown"]) + L("M46 22C40 40 54 52 46 70C40 86 50 96 46 110M70 20C78 36 62 56 72 74C80 90 68 100 72 112M92 32C86 46 94 58 86 74", H["charred"], 7),
    "husk_slab": turn(-18, P("M20 36H108L100 46L112 54L100 62L112 72L100 80L108 92H20L28 82L16 72L28 62L16 54L28 46Z", H["dark_brown"]), L("M34 48H92M30 60H78M44 72H98M34 82H86", "#B98A58", 5)),
    "dark_resin": P("M46 18C52 34 72 44 76 58C90 52 116 66 112 88C108 108 80 118 62 108C44 118 14 108 16 82C18 60 40 42 46 18Z", H["dark_amber"]) + L("M58 62C66 76 64 94 62 108", "#6E3C10", 6) + gleam(28, 62) + gleam(80, 68, 0.8),
    "fat_grub": turn(0, P("M22 64C22 30 58 18 86 28C112 36 120 66 104 80C94 90 80 82 80 72C80 58 54 54 54 72C54 86 72 82 74 96C76 118 22 114 22 64Z", H["cream"]), L("M28 46C40 50 50 56 56 66M56 24C62 32 64 42 66 54M92 32C86 40 82 50 80 60M22 78C34 78 44 74 54 72M30 104C40 96 50 92 62 90", INK, 5), D([(98, 62)], 5), L("M94 76L104 72", INK, 4)),
    "sour_guava": guava("#6F9A33", L("M36 58L46 66L36 74M88 58L78 66L88 74", INK, 6), L("M46 90C52 82 58 94 64 86C70 80 74 92 80 86", INK, 6)),
    "guava_seed": P("M64 20C92 22 108 50 102 78C96 104 72 112 52 106C26 98 18 72 30 48C38 30 50 20 64 20Z", "#A8773F") + L("M48 34C34 52 38 82 52 98M70 30C58 50 60 84 72 102M90 46C82 62 84 82 90 90", H["dark_brown"], 7),
    "giant_leaf": P("M12 116C6 60 46 10 120 8C122 40 116 56 106 64L84 62L100 74C86 100 56 116 12 116Z", H["deep_green"]) + L("M14 114C40 84 72 48 112 14", "#A9CC70", 7) + L("M38 86L34 56M58 66L60 36M78 46L86 30M42 82L72 88M62 62L90 54", "#A9CC70", 5),
    "vine_coil": rope_coil(H["leaf"], P("M30 34C24 18 8 20 6 24C10 36 22 40 30 34ZM88 40C92 22 108 18 114 22C112 36 100 44 88 40Z", "#9CC25A", w=5), L("M20 70L28 62M94 58L104 66M56 30L66 38M52 54L60 48", H["deep_green"], 5)),
    # wreck
    "ship_lantern": T("M44 30C44 2 84 2 84 30", H["brass"], 6) + C(64, 70, 30, "#FFF2B8") + flame(64, 82, 0.55) + L("M64 34V106M42 44C22 62 22 78 42 96M86 44C106 62 106 78 86 96", H["verdigris"], 9) + R(36, 28, 56, 14, H["verdigris"]) + R(34, 98, 60, 18, H["brass"]),
    "ship_kettle": T("M18 58C18 0 110 0 110 58", H["iron"], 7) + P("M12 56C10 96 32 116 64 116C96 116 118 96 116 56Z", H["iron"]) + E(64, 56, 52, 14, "#3F464E") + D([(34, 86), (48, 100), (92, 80)], 8, H["rust"]) + gleam(26, 70),
    "salvage_trunk": P("M14 56C14 24 36 18 64 18C92 18 114 24 114 56Z", H["faded_blue"]) + R(14, 56, 100, 54, H["faded_blue"]) + L("M34 24V108M94 24V108", H["iron"], 9) + R(52, 46, 24, 28, H["iron"]) + D([(64, 58)], 5) + L("M64 58V66", INK, 5),
    "buoyant_cask": P("M36 14H92C110 40 110 88 92 114H36C18 88 18 40 36 14Z", "#4B4048") + E(64, 16, 28, 9, H["soot"]) + L("M27 42C50 52 78 52 101 42M27 86C50 96 78 96 101 86", H["grey_white"], 9) + L("M50 58V80M78 58V80", "#2B2320", 4),
    "iron_hook": T("M64 26V76C64 108 22 108 24 74L34 82", H["rust"], 13) + E(64, 18, 12, 12, "none", INK, 16) + E(64, 18, 12, 12, "none", H["iron"], 7) + L("M58 46L70 52M58 60L70 66", INK, 5) + spark(102, 56, 14, "#FFFFFF"),
    "rattling_crate": turn(-8, R(24, 36, 80, 76, H["dark"]), L("M24 52H104M24 96H104", INK, 6), P("M64 60L76 74L64 88L52 74Z", H["yellow"], w=4)) + L("M16 34L6 24M14 54H2M112 34L122 24M114 54H126M64 20V8", INK, 6),
    "waxed_rag": P("M16 40C40 46 52 20 76 28C92 34 100 24 114 30C104 50 118 74 108 96C92 88 80 116 60 104C48 96 30 112 18 98C30 80 10 62 16 40Z", H["faded_yellow"]) + L("M42 44C58 58 50 76 66 94M84 40C76 56 94 66 88 84", "#B99C43", 6) + gleam(28, 54) + gleam(72, 42, 0.8),
    "torn_sail": T("M32 6V122", H["wood"], 7) + P("M38 14C76 28 110 62 118 96L98 92L94 106L82 96L72 110L62 98L50 108L38 100Z", H["bleached"]) + P("M62 58L76 64L66 72L72 80L58 76Z", H["charred"], w=4) + L("M40 44C58 48 72 56 82 66M40 76C58 76 80 80 100 88", H["tan"], 5),
    "rubber_boot": P("M38 14H80L78 68C90 76 114 76 116 94V104H36C30 80 40 60 38 14Z", "#3A373F") + R(30, 100, 90, 14, H["soot"], 6) + L("M38 28H80", H["yellow"], 7) + gleam(46, 38, 1.4) + L("M90 86L100 88", "#FFFFFF", 6),
    "brass_buckle": turn(-14, E(64, 64, 52, 40, H["gold"]), E(64, 64, 28, 20, H["cream"], w=6), T("M64 44V64H112", H["brass"], 7)) + spark(24, 26, 16, "#FFFFFF"),
    "glass_marble": C(64, 66, 40, H["sea_green"]) + P("M34 78C46 50 70 90 92 52C90 82 60 104 34 78Z", H["cream"], "none") + L("M40 86C56 70 70 90 92 62", H["blue"], 6) + gleam(40, 40) + L("M14 114H50M76 114H86", INK, 5),
    "brass_cup": T("M94 52C124 48 122 92 92 88", H["bronze"], 8) + P("M22 32L28 102C32 116 90 116 94 102L100 32Z", H["bronze"]) + E(61, 32, 39, 12, "#7A5326") + L("M26 58C46 68 76 68 98 58", "#F0CB7E", 7) + L("M44 82L54 90L48 96", "#7A5326", 5),
    "rope_coil": rope_coil(H["tan"], L("M20 54L30 62M40 36L46 46M72 34L68 46M98 52L88 60M40 100L46 90M76 100L70 90", H["brown"], 4)),
    # nesting cliff
    "cliff_nest": P("M6 118L18 90L44 96L60 86L92 94L112 84L122 118Z", H["stone"]) + P("M16 58C20 90 40 102 64 102C88 102 108 90 112 58Z", H["tan"]) + E(64, 58, 48, 15, H["dark_brown"]) + G("translate(48 4) scale(.5) rotate(20 64 64)", feather(H["white"])) + E(56, 56, 12, 15, H["grey_white"], w=5) + L("M14 66L40 90M34 70L68 96M62 74L96 88M112 64L84 92", H["brown"], 5) + D([(28, 108), (100, 104)], 6, H["white"]),
    "nest_ladder": ladder("M44 6C36 40 52 76 40 122M88 6C80 40 96 76 84 122", "M42 40H86M44 86H88", D([(43, 40), (85, 40), (44, 86), (87, 86)], 8, H["brown"])),
    "gull_egg": egg(H["speckled"], D([(52, 42), (78, 56), (48, 76), (72, 90), (86, 80), (60, 58)], 6, "#6E5A40"), D([(64, 32), (40, 92), (90, 100), (56, 102)], 4, "#6E5A40")),
    "bone_whistle": T("M44 58C14 12 -4 74 34 94", H["dark_brown"], 4) + turn(-22, P("M20 50H108C118 50 118 78 108 78H20L32 64Z", H["ivory"]), E(108, 64, 7, 14, H["beige"], w=5), D([(52, 64), (72, 64), (90, 64)], 5), L("M40 50V78", H["brown"], 6)) + L("M100 16L106 6M112 28L124 22M116 44H126", INK, 5),
    "gull_guano": P("M14 104C10 92 26 88 36 88C34 72 50 70 58 72C58 56 86 56 84 74C98 70 106 80 102 88C116 88 124 100 114 108C96 118 30 118 14 104Z", "#FBF8EE") + D([(52, 92), (76, 84), (90, 100), (38, 102)], 5, H["grey"]) + P("M70 10C76 22 82 28 82 36A11 11 0 0 1 60 36C60 28 64 22 70 10Z", "#FBF8EE", w=5) + L("M46 16L44 34M98 20L96 40", H["grey"], 5),
    "gull_feather": feather(H["grey_white"]) + L("M80 30L92 46M70 40L86 58", H["grey"], 7),
    "blue_egg": turn(24, egg("#8CC4E0", D([(52, 46), (80, 70), (50, 86), (74, 98)], 7, H["blue"])), gleam(40, 48, 1.2)) + spark(104, 28, 14, "#FFFFFF"),
    "short_ladder": turn(30, ladder("M46 30L40 112M82 30L88 112", "M45 50H83M43 72H85M41 94H87")),
    "bone_flute": turn(-40, P("M6 50H116C126 50 126 76 116 76H6C-2 76 -2 50 6 50Z", H["ivory"]), L("M22 50V76M108 50V76", H["brown"], 6), D([(38, 63), (52, 63), (66, 63), (80, 63), (94, 63)], 5)) + L("M88 104V76L110 70V96", INK, 6) + E(81, 105, 9, 7, INK) + E(103, 97, 9, 7, INK),
    "ringed_pebble": P("M16 74C16 48 38 34 66 34C96 34 114 52 112 76C110 98 88 106 62 106C34 106 16 96 16 74Z", H["grey_ring"]) + P("M44 37C30 56 32 88 48 104L66 106C50 90 46 56 62 34Z", "#FFFFFF", w=4) + gleam(78, 48),
    "blue_bead": C(64, 66, 40, H["blue"]) + E(64, 52, 16, 9, "#24415A", w=5) + gleam(34, 58) + T("M10 108C34 112 48 86 62 54", H["tan"], 5) + spark(104, 28, 14, "#FFFFFF"),
    "forked_branch": T("M64 118V74C62 56 36 50 30 14M64 74C68 58 90 50 98 14", H["pale"], 13) + L("M58 96L70 90M40 42L50 40", H["wood"], 5),
}
