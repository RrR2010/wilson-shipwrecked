"""One picture per work of the content pack, for the `dream` balloon (the goal's picture).

Every work stands on the same patch of sand, so that a goal reads as "something built there"
and never as a thing that can be picked up.
"""

from kit import C, D, E, G, HUE as H, INK, L, P, R, T, flame, gleam, spark, turn
from objects import OBJECTS, chime, shell_fan

# The shared ground patch; every entry is drawn over it.
GROUND: str = E(64, 108, 58, 14, H["sand"], w=5)


def stones(*spots: tuple[float, float, float], colour: str = H["stone"]) -> str:
    """Rounded stones at (x, y, radius)."""
    return "".join(E(x, y, r, r * 0.75, colour, w=5) for x, y, r in spots)


def posts(*xs: float, top: float = 24, colour: str = H["wood"]) -> str:
    """Upright stakes reaching the ground."""
    return "".join(T(f"M{x} 108V{top}", colour, 8) for x in xs)


def mini(object_id: str, x: float, y: float, k: float) -> str:
    """Reuse an object drawing, scaled, as a part of a work (no drawing is written twice)."""
    return f'<g transform="translate({x} {y}) scale({k})" stroke-width="{round(5 / k)}">{OBJECTS[object_id]}</g>'


def _works() -> dict[str, str]:
    """Build the drawings; kept in one function so the helpers stay out of the catalogue."""
    logs = T("M28 100L100 84M28 84L100 100", H["wood"], 11)
    ring = stones((26, 104, 13), (52, 112, 13), (80, 112, 13), (104, 103, 13))
    return {
        # camp
        "campfire": logs + flame(64, 90, 1.7) + ring,
        "woodpile": posts(22, 106, top=30) + P("M8 40L64 12L120 40Z", H["straw"]) + "".join(C(x, y, 12, H["pale"], w=5) + C(x, y, 4, s=H["wood"], w=3) for x, y in ((44, 96), (70, 96), (96, 96), (34, 74), (57, 74), (82, 74), (69, 53))),
        "weaving_frame": posts(24, 104, top=14) + T("M24 30H104M24 92H104", H["wood"], 7) + L("M40 30V92M56 30V92M72 30V92M88 30V92", H["tan"], 6) + L("M28 72H100M28 84H100", H["leaf"], 7),
        "bench": T("M34 108L42 68M94 108L86 68", H["wood"], 9) + R(10, 52, 108, 20, H["pale"], 6) + L("M24 62H62M76 62H104", H["wood"], 5),
        "signal_pyre": T("M20 106L60 26M108 106L68 26M44 108L68 40M84 108L60 40", H["wood"], 8) + T("M28 86H100M40 62H88", H["pale"], 7) + flame(64, 34, 0.7) + L("M92 30C104 26 96 14 110 10", H["grey"], 7),
        # games
        "pin_lane": posts(12, 116, top=62) + mini("wood_pin", 6, 42, 0.5) + mini("coconut_pin", 32, 42, 0.5) + mini("stone_pin", 58, 42, 0.5) + C(64, 114, 10, H["red"], w=5),
        "drum_circle": P("M32 62H92C106 62 106 94 92 94H32Z", H["wood"]) + E(32, 78, 12, 16, H["charred"]) + T("M54 58L30 22M76 58L100 22", H["pale"], 6) + C(30, 22, 8, H["tan"], w=5) + C(100, 22, 8, H["tan"], w=5) + stones((20, 108, 14), (108, 108, 14)) + L("M58 16V32M72 20V34", INK, 6),
        "balance_beam": posts(24, 104, top=52) + R(8, 40, 112, 18, H["pale"], 8) + P("M42 108C34 92 52 86 58 100C62 82 86 90 80 108Z", H["leaf"], w=5) + L("M54 26L64 16L74 26", INK, 6),
        "practice_post": posts(64, top=20) + C(64, 46, 34, H["cream"]) + C(64, 46, 20, H["red"]) + D([(64, 46)], 8, H["cream"]) + T("M112 14L76 42", H["tan"], 5),
        "monument": stones((64, 102, 30), (58, 76, 24), (72, 54, 18), (62, 36, 13)) + T("M64 30L76 8", H["wood"], 5) + spark(28, 40, 15) + spark(106, 60, 13) + spark(100, 18, 10),
        "gerald_table": T("M30 106V78M94 106V78", H["wood"], 8) + R(14, 66, 92, 14, H["pale"], 6) + E(38, 60, 17, 6, H["white"], w=5) + E(76, 60, 17, 6, H["white"], w=5) + D([(36, 56), (78, 56)], 7, H["orange"]) + mini("gull_feather", 86, 14, 0.36) + R(108, 90, 16, 18, H["wood"]),
        # cave
        "drip_basin": P("M28 66C30 92 44 104 64 104C84 104 98 92 100 66Z", H["clay"]) + E(64, 66, 36, 11, H["water"]) + stones((24, 104, 18), (106, 104, 18)) + P("M64 10C70 22 76 28 76 36A12 12 0 0 1 52 36C52 28 58 22 64 10Z", H["water"], w=5),
        "ochre_mural": posts(14, 114, top=12) + P("M22 30L44 16L100 20L108 98L26 102Z", H["stone"]) + L("M46 40A8 8 0 1 0 46 39M46 48V70L38 84M46 70L54 84M46 56L32 44M46 56L60 44M46 60L62 66", "#8A3F1E", 6) + L("M72 70C80 54 92 66 98 52", H["ochre"], 8) + D([(80, 36), (92, 82)], 8, H["red"]),
        "knapping_bench": stones((34, 100, 20), (92, 100, 20)) + P("M10 72L22 56H108L118 72L104 84H24Z", H["stone"]) + P("M30 56C44 68 66 68 80 56Z", H["brown"], w=5) + turn(20, P("M62 34L82 40L76 54L58 50Z", "#6D6A75", w=5)) + spark(96, 28, 15, H["yellow"]) + C(40, 40, 13, H["stone"], w=5),
        # coast
        "raft": T("M62 82V12", H["wood"], 7) + P("M68 14C96 26 104 48 104 66H68Z", H["bleached"]) + R(80, 40, 14, 14, H["tan"], 2, 4) + "".join(R(x, 80, 24, 20, H["wood"], 9) for x in (10, 34, 58, 82)) + R(106, 80, 16, 20, H["wood"], 7) + L("M10 90H120", H["tan"], 5) + L("M8 112C20 104 32 120 44 112C56 104 68 120 80 112C92 104 104 120 118 112", H["blue"], 7),
        "stone_wall": stones((22, 102, 17), (50, 108, 17), (80, 108, 17), (108, 100, 17), (34, 80, 16), (64, 84, 17), (94, 78, 16), (50, 60, 14), (78, 60, 14)),
        "shell_chime_post": posts(20, top=14) + G("translate(26 0) scale(.76)", chime(H["white"], "M0 26L-17 6C-16 -12 16 -12 17 6Z")) + L("M20 18H40", H["wood"], 8),
        # garden
        "garden_bed": P("M8 64H120L110 112H18Z", H["wood"]) + P("M20 62H108L102 92H26Z", H["dark_brown"], w=5) + "".join(T(f"M{x} 80V56", H["leaf"], 5) + P(f"M{x} 60C{x - 16} 38 {x - 22} 56 {x} 60C{x + 2} 36 {x + 22} 42 {x} 60Z", H["leaf"], w=4) for x in (40, 64, 90)),
        "smudge_pit": E(64, 94, 40, 16, H["charred"]) + D([(52, 94), (66, 98), (78, 92)], 7, H["orange"]) + stones((24, 94, 12), (40, 110, 12), (64, 114, 12), (90, 110, 12), (104, 94, 12)) + L("M54 76C34 60 68 52 50 34C38 22 56 12 66 10M80 72C98 58 70 46 92 30", H["grey"], 11),
        "gourd_trellis": posts(20, 108, top=12) + T("M20 24H108M20 56H108", H["wood"], 6) + L("M42 24V100M64 24V100M86 24V100", H["tan"], 5) + T("M24 100C40 60 30 40 62 26C80 18 96 40 104 30", H["leaf"], 5) + mini("gourd_pail", 28, 38, 0.42) + mini("gourd_pail", 66, 56, 0.42),
        # forest
        "cistern": E(64, 92, 52, 22, H["stone"]) + E(64, 90, 36, 13, H["water"]) + gleam(42, 82, 0.8) + turn(-24, P("M20 42C46 14 86 18 106 30C86 52 46 58 20 42Z", H["leaf"]), L("M24 42H100", H["deep_green"], 5)) + T("M22 80V60M108 80V60", H["wood"], 6),
        "grub_nursery": T("M20 104H108M28 88H100", H["wood"], 13) + P("M24 80C38 46 90 46 108 74C86 84 48 90 24 80Z", H["leaf"]) + L("M30 78C54 66 80 62 102 72", H["deep_green"], 5) + mini("wood_grub", 62, 12, 0.5),
        "view_frame": T("M24 108V22H104V108", H["wood"], 10) + R(32, 30, 64, 46, "#CFE8F2", 2, 5) + C(78, 46, 9, H["yellow"], w=4) + P("M32 62C44 54 52 68 64 62C76 56 86 68 96 60V76H32Z", H["blue"], w=4) + D([(24, 22), (104, 22)], 8, H["tan"]),
        # wreck
        "pantry": posts(24, 104, top=40) + R(30, 52, 68, 52, H["wood"]) + L("M64 52V104M30 78H98", H["dark_brown"], 5) + D([(56, 66), (72, 66)], 5) + P("M8 46C36 30 46 14 64 12C82 14 94 30 120 46C100 40 90 54 74 44C62 54 46 40 34 50C28 42 18 42 8 46Z", H["bleached"]),
        "lookout_mast": T("M64 108V14", H["wood"], 10) + T("M42 108L62 70M86 108L66 70", H["wood"], 6) + T("M44 34H84", H["wood"], 6) + P("M68 14C86 8 92 26 114 18C110 30 116 36 104 44C90 46 84 34 68 40Z", H["faded_red"]) + spark(30, 22, 16),
        "captain_lounge": R(8, 92, 112, 16, H["wood"]) + P("M28 92V40C28 22 76 22 76 40V92Z", H["faded_red"]) + R(20, 62, 16, 30, "#A84F45", 7) + R(68, 62, 16, 30, "#A84F45", 7) + R(34, 68, 36, 18, "#D98778", 6) + mini("brass_cup", 80, 46, 0.38) + spark(104, 22, 16) + spark(16, 22, 11),
        "hammock": posts(14, 114, top=28) + P("M16 46C36 70 92 70 112 46C108 96 20 96 16 46Z", H["bleached"]) + L("M22 62C44 84 84 84 106 62M40 66L48 82M64 70V86M88 66L80 82", H["tan"], 4) + L("M84 36H100L84 50H100M62 18H74L62 28H74", INK, 5),
        # nesting cliff
        "gull_perch": T("M28 108L46 40M58 108L46 40M100 108L82 40M70 108L82 40", H["wood"], 7) + T("M20 40H108", H["pale"], 9) + shell_fan(40, 66, 0.55, H["white"]) + L("M40 44V54", H["tan"], 4) + mini("gull_feather", 72, 36, 0.4) + L("M56 26L64 16L72 26", INK, 6),
        "gerald_bell": posts(26, top=16) + T("M26 22H92", H["wood"], 7) + L("M88 24V40", H["tan"], 5) + P("M66 82C74 74 70 42 88 40C106 42 102 74 112 82Z", H["gold"]) + C(89, 90, 8, H["brass"], w=5) + L("M52 56C48 64 48 70 52 76M118 50C124 58 124 66 120 72", INK, 6),
        "cliff_ladder": P("M58 108L66 62L56 46L70 22H118V108Z", H["stone"]) + T("M22 112L58 20M46 112L82 20", H["tan"], 6) + T("M30 92H54M38 72H62M46 52H70M54 32H78", H["wood"], 6) + mini("gull_egg", 84, 2, 0.34),
    }


WORKS: dict[str, str] = {name: GROUND + body for name, body in _works().items()}
