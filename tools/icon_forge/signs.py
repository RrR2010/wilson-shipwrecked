"""The `similar` sign and the trait signs asked by the contemplation design.

A small visual grammar, so that a trait is never mistaken for a thing:
  material -> round swatch with its texture      form  -> bare silhouette in one neutral clay tone
  state    -> the change itself (drops, spots)   family -> several members side by side
"""

from kit import C, D, E, G, HUE as H, INK, L, P, R, T, drop, gleam, spark, turn
from objects import feather

# Neutral fill of every form sign (the tone of the existing `thing` icon).
CLAY: str = "#D9CDB4"


def swatch(colour: str, *texture: str) -> str:
    """Material sample: the same disc for all materials, only colour and texture change."""
    return C(64, 64, 54, colour) + "".join(texture)


def speckle(colour: str, r: float = 5) -> str:
    """Grain texture for granular materials, same scatter for all of them."""
    return D([(40, 34), (68, 28), (92, 44), (30, 62), (56, 56), (80, 68), (100, 74), (42, 86), (68, 94), (90, 94)], r, colour)



def apple(colour: str, *marks: str) -> str:
    """The fruit used by the states of food, same outline as the existing `rotten` icon."""
    return P("M64 44C36 32 20 56 28 82C34 104 52 110 64 102C76 110 94 104 100 82C108 56 92 32 64 44Z", colour) + L("M64 44C64 34 70 26 78 22", INK, 7) + "".join(marks)


def nut(colour: str, *marks: str) -> str:
    """Coconut with its cap: the fruit of the ripeness states."""
    return (P("M64 24C96 30 106 58 100 82C94 104 80 114 64 114C48 114 34 104 28 82C22 58 32 30 64 24Z", colour) + "".join(marks)
            + P("M42 34C48 24 56 26 64 12C72 26 80 24 86 34C72 44 56 44 42 34Z", H["dark_brown"], w=5))


def bar(level: int) -> str:
    """Size sign: three steps, the first `level` of them filled."""
    return "".join(R(x, y, 28, 112 - y, H["orange"] if i < level else CLAY, 5) for i, (x, y) in enumerate(((14, 80), (50, 52), (86, 18))))


# --- the sign of "similar": two waves, the sign people already read as "almost equal" ---
SIGNS: dict[str, str] = {
    "similar": T("M20 50C34 28 50 34 64 46C78 58 94 64 108 42", H["orange"], 12) + T("M20 90C34 68 50 74 64 86C78 98 94 104 108 82", H["blue"], 12),
    # the five kinds of trait the design names
    "trait_colour": C(64, 40, 28, H["red"]) + C(40, 82, 28, H["yellow"]) + C(88, 82, 28, H["blue"]),
    "trait_shine": spark(54, 68, 48) + spark(100, 28, 22) + spark(102, 104, 14),
    "trait_form": P("M36 14L64 62H8Z", CLAY) + C(92, 42, 28, CLAY) + R(38, 70, 48, 46, CLAY, 4),
    "trait_material": G("translate(-4 6)", C(48, 76, 34, H["wood"]) + L("M48 56A20 20 0 1 0 68 76M48 68A8 8 0 1 0 56 76", H["dark_brown"]), C(86, 42, 30, H["stone"]) + L("M72 34L86 44L82 56M86 44L104 38", H["soot"])),
    "trait_state": L("M24 52C32 14 92 12 106 50M104 76C96 114 36 116 22 78", INK, 9) + P("M112 30L110 58L86 46Z", INK) + P("M16 98L18 70L42 82Z", INK) + D([(64, 64)], 16, H["orange"]),
    # materials
    "material_wood": swatch(H["wood"], L("M64 40A24 24 0 1 0 88 64M64 52A12 12 0 1 0 76 64M64 24A40 40 0 1 0 104 64", H["dark_brown"], 6)),
    "material_leaf": swatch(H["leaf"], L("M30 100C50 72 74 48 100 28M52 76L44 48M68 60L66 32M64 66L94 66M46 86L76 90", "#CBE07E", 6)),
    "material_fiber": swatch(H["tan"], L("M20 46C50 34 80 58 108 46M16 66C46 54 82 80 112 66M22 88C50 76 78 100 104 88M32 26C56 18 74 32 96 28", H["brown"], 7)),
    "material_husk": swatch("#7A5532", L("M30 36L46 56M56 22L62 46M90 32L78 52M20 66L46 70M62 66L68 90M84 74L108 66M36 92L52 80M80 100L92 84M46 56L36 60", "#E3C08A", 6)),
    "material_green_husk": swatch("#8DAE45", L("M30 36L44 54M56 22L62 46M88 30L80 52M22 66L46 70M62 64L68 88M84 72L106 66M36 90L52 100M78 98L90 86", "#4F6B22", 6)),
    "material_flesh": swatch(H["flesh"], C(64, 64, 30, "#F7C39A", w=4), D([(56, 56), (74, 58), (64, 76)], 6, H["dark_brown"])),
    "material_fungus": swatch("#D9C3A5", E(46, 46, 14, 11, "#A5744E", w=4), E(84, 60, 17, 14, "#A5744E", w=4), E(54, 90, 12, 10, "#A5744E", w=4)),
    "material_meat": swatch("#D4685F", L("M24 46C48 34 56 64 80 52C94 46 100 54 108 52M20 78C42 66 56 96 82 82C94 76 100 84 108 80", "#F6D5C8", 9)),
    "material_cloth": swatch("#C9BBA5", L("M38 22V106M64 12V116M90 22V106M22 38H106M12 64H116M22 90H106", "#8E7F69", 5)),
    "material_leather": swatch("#A0673C", L("M24 40C50 24 82 24 104 40M24 88C50 104 82 104 104 88", "#EFD9B4", 5), D([(46, 60), (70, 52), (86, 70), (58, 78), (36, 72)], 3, "#6E4222")),
    "material_paper": swatch("#FBF6E6", L("M28 44H100M22 64H106M28 84H80", "#8FA8BC", 6)),
    "material_stone": swatch(H["stone"], L("M34 30L52 56L44 82M52 56L80 62L104 46M80 62L88 98", H["soot"], 6)),
    "material_flint": swatch("#45434C", L("M20 50L66 30L78 70L40 96M66 30L104 46L78 70L96 100", "#9D9AA8", 6)),
    "material_coral": swatch(H["pink"], "".join(E(x, y, 9, 8, "#C25C66", w=4) for x, y in ((44, 38), (80, 36), (62, 62), (34, 74), (94, 68), (62, 94), (88, 94)))),
    "material_glass": swatch("#BFE4EA", L("M28 70C28 44 44 28 70 28M42 76C44 60 52 50 66 46", "#FFFFFF", 10), spark(90, 88, 16, "#FFFFFF")),
    "material_sand": swatch(H["sand"], speckle(H["ochre"], 4), L("M22 76C38 66 50 82 66 74C82 66 94 80 108 72", H["ochre"], 5)),
    "material_earth": swatch(H["dark_brown"], speckle("#38261A", 7), L("M62 74C74 66 70 46 84 44", H["pink"], 7)),
    "material_clay": swatch("#C4633F", L("M30 46C46 30 62 40 70 30M28 76C50 56 72 74 98 50M46 100C64 84 80 96 100 80", "#8C3D24", 12)),
    "material_ceramic": swatch(H["glazed"], L("M14 56C44 72 84 72 114 56M14 76C44 92 84 92 114 76", H["cream"], 8), gleam(32, 22, 1.4)),
    "material_ash": swatch("#C9C6BE", speckle("#77726A"), D([(66, 68), (48, 48)], 6, H["orange"])),
    "material_salt": swatch("#FBFAF4", "".join(turn(a, R(x, y, 18, 18, "#DCEAF0", 2, 4)) for x, y, a in ((34, 30, 0), (70, 46, 8), (40, 70, -10), (76, 82, 0)))),
    "material_shell": swatch("#F1DCC2", L("M64 108L24 50M64 108L46 24M64 108V14M64 108L82 24M64 108L104 50", "#B98E6A", 6)),
    "material_bone": swatch(H["ivory"], speckle("#CBB98F", 4), turn(-40, T("M40 64H88", "#FFFFFF", 12), D([(36, 56), (36, 72), (92, 56), (92, 72)], 10, "#FFFFFF"))),
    "material_feather": swatch("#AFC9D6", G("translate(10 10) scale(.84)", feather(H["white"]))),
    "material_iron": swatch(H["iron"], D([(34, 34), (94, 34), (34, 94), (94, 94)], 8), L("M42 72L72 42", "#FFFFFF", 7), D([(72, 82), (82, 72)], 7, H["rust"])),
    "material_brass": swatch(H["brass"], D([(34, 34), (94, 34), (34, 94), (94, 94)], 8), L("M42 72L72 42M58 86L86 58", "#FFF1B8", 8)),
    "material_rubber": swatch("#45414A", L("M30 38L98 38M20 56H108M20 74H108M30 92H98", "#77737F", 7)),
    "material_wax": swatch(H["beige"], P("M14 46C22 16 106 16 114 46C106 52 104 74 94 74C86 74 90 54 78 54C68 54 72 96 58 96C46 96 52 56 40 56C30 56 30 66 22 62C16 60 14 54 14 46Z", H["cream"], w=5)),
    # forms: silhouettes only, all in the same clay tone
    "form_chunk": P("M22 82L30 46L62 24L98 38L110 74L90 104L44 106Z", CLAY),
    "form_block": P("M20 44L44 20H110V84L86 108H20Z", CLAY) + L("M20 44H86V108M86 44L110 20", INK, 6),
    "form_sphere": C(64, 64, 50, CLAY) + gleam(34, 34, 1.2),
    "form_plate": E(64, 74, 56, 24, CLAY) + E(64, 62, 56, 24, CLAY),
    "form_shard": P("M76 8L104 66L68 120L58 82L24 70Z", CLAY),
    "form_spike": P("M64 6L86 110C72 120 56 120 42 110Z", CLAY),
    "form_log": turn(-24, P("M30 40H98C116 40 116 92 98 92H30Z", CLAY), E(30, 66, 16, 26, "#EDE5D2")),
    "form_rod": T("M24 106L104 22", CLAY, 14),
    "form_hook": T("M72 14V78C72 112 24 112 28 74", CLAY, 16),
    "form_sheet": P("M18 30C44 14 72 44 112 26V94C74 114 46 84 18 100Z", CLAY),
    "form_cord": T("M14 92C40 116 66 92 52 72C38 52 58 28 80 44C102 60 112 40 112 18", CLAY, 9),
    "form_net": L("M20 30L96 108M44 18L110 84M16 62L64 112M20 98L98 20M16 66L64 16M44 110L110 44", INK, 7),
    "form_tuft": "".join(T(f"M64 108C{a} 80 {b} 54 {c} {d}", CLAY, 5) for a, b, c, d in ((50, 24, 14, 50), (56, 36, 34, 22), (64, 66, 64, 14), (72, 92, 94, 22), (78, 104, 114, 50))),
    "form_heap": P("M10 104C24 94 30 68 48 50C58 38 72 36 82 50C98 68 100 94 118 104C104 114 26 114 10 104Z", CLAY),
    "form_bowl": P("M14 52C16 92 38 112 64 112C90 112 112 92 114 52Z", CLAY) + E(64, 52, 50, 16, "#A89A7C"),
    "form_flask": P("M48 14V42C28 50 20 66 22 82C26 104 44 114 64 114C84 114 102 104 106 82C108 66 100 50 80 42V14Z", CLAY) + E(64, 16, 16, 6, "#A89A7C"),
    "form_box": P("M16 46H112V110H16Z", CLAY) + P("M16 46L34 22H94L112 46Z", "#A89A7C"),
    "form_sack": P("M46 40C24 58 18 80 22 98C28 118 100 118 106 98C110 80 104 58 82 40L94 16C82 24 74 10 64 18C54 10 46 24 34 16Z", CLAY) + L("M44 42H84", INK, 9),
    "form_tube": turn(-30, P("M30 40H100C114 40 114 90 100 90H30Z", CLAY), E(30, 65, 15, 25, "#EDE5D2"), E(30, 65, 7, 13, INK)),
    "form_trunk": P("M44 14H82L86 92L104 114H24L42 92Z", CLAY) + L("M48 38H62M66 62H80M46 82H60", INK, 5),
    "form_crown": "".join(G(f"rotate({a} 64 72)", P("M64 72C50 54 52 26 64 10C76 26 78 54 64 72Z", CLAY)) for a in (-110, -55, 0, 55, 110)) + T("M64 74V114", "#A89A7C", 9),
    # form families: two or three members together
    "form_family_solid": C(40, 84, 30, CLAY) + R(62, 58, 52, 52, CLAY) + P("M34 20L62 8L84 28L70 52L40 46Z", CLAY),
    "form_family_flat": "".join(P(f"M14 {y}L48 {y - 18}H116L82 {y}Z", CLAY) for y in (112, 82, 52)),
    "form_family_sharp": P("M28 12L48 108L12 92Z", CLAY) + P("M66 6L80 116H52Z", CLAY) + P("M102 20L118 92L88 108Z", CLAY),
    "form_family_long": T("M24 104L48 20", CLAY, 10) + T("M54 108L78 24", CLAY, 10) + T("M84 112L108 28", CLAY, 10),
    "form_family_soft": P("M16 24C44 10 68 40 112 22V66C76 82 48 56 16 70Z", CLAY) + T("M16 104C40 84 62 120 86 100C98 90 106 94 114 100", CLAY, 8),
    "form_family_loose": D([(30, 40), (64, 24), (98, 42), (44, 70), (84, 74), (24, 98), (62, 102), (104, 100)], 11, INK) + D([(30, 40), (64, 24), (98, 42), (44, 70), (84, 74), (24, 98), (62, 102), (104, 100)], 7, CLAY),
    "form_family_hollow": P("M10 40C12 78 28 92 46 92C64 92 80 78 82 40Z", CLAY) + E(46, 40, 36, 12, "#A89A7C") + P("M74 62H120V114H74Z", CLAY) + E(97, 62, 23, 8, "#A89A7C"),
    "form_family_standing": T("M36 112V44", CLAY, 14) + T("M92 112V30", CLAY, 14) + C(36, 34, 22, CLAY) + C(92, 24, 18, CLAY) + L("M8 114H120", INK),
    # material families
    "material_family_plant": T("M64 116V60", H["leaf"], 8) + P("M62 74C26 78 12 50 16 28C48 24 66 46 62 74ZM66 62C62 30 86 10 114 12C116 44 98 66 66 62Z", H["leaf"]),
    "material_family_food": G("translate(-6 8) scale(.82)", apple("#D9553B")) + P("M84 30C116 34 124 74 106 104L90 112C80 86 74 52 84 30Z", H["orange"]) + L("M90 26L88 10M98 30L112 16", H["leaf"], 8),
    "material_family_cloth": P("M14 30C40 40 56 20 80 28C94 32 104 24 116 26L108 102C82 92 64 116 42 104C32 100 24 102 16 108Z", "#C9BBA5") + L("M40 40L38 96M66 36L64 98M92 40L88 92M22 62H108M20 84H106", "#8E7F69", 4),
    "material_family_mineral": P("M10 108L24 66L52 54L70 78L66 108Z", H["stone"]) + P("M62 108L66 50L88 12L110 46L116 108Z", "#BFE4EA") + L("M88 12L86 108M66 50L110 46", INK, 4),
    "material_family_earth": P("M8 106C24 96 30 70 46 52C58 40 72 38 82 52C98 70 104 96 120 106C104 116 24 116 8 106Z", H["clay"]) + speckle(H["dark_brown"], 4).replace('cy="28"', 'cy="60"').replace('cy="34"', 'cy="66"').replace('cy="44"', 'cy="74"'),
    "material_family_animal": "".join(E(x, y, 13, 17, H["brown"]) for x, y in ((24, 56), (48, 30), (80, 30), (104, 56))) + P("M64 58C86 58 104 98 88 110C76 118 72 106 64 106C56 106 52 118 40 110C24 98 42 58 64 58Z", H["brown"]),
    "material_family_metal": P("M8 104L22 76H62L76 104Z", H["iron"]) + P("M54 104L68 76H108L122 104Z", H["brass"]) + P("M30 74L44 46H84L98 74Z", "#B9C2C7") + spark(96, 30, 18, "#FFFFFF"),
    "material_family_other": C(64, 64, 52, "#6E6A78") + L("M46 48C46 24 84 24 84 48C84 66 64 62 64 80", H["white"], 12) + D([(64, 100)], 9, H["white"]),
    # looks
    "look_round": C(64, 64, 42, H["orange"]) + L("M10 44C16 26 28 14 46 8M118 84C112 102 100 114 82 120", INK, 7) + gleam(40, 40),
    # states (bands of the three axes; `soaked` and `rotten` already have their icons)
    "band_moisture_dry": swatch(H["sand"], L("M20 40L46 54L40 78L62 92L58 116M46 54L74 46L84 20M74 46L92 66L116 70M62 92L88 92L96 110", H["dark_brown"], 6)),
    "band_moisture_damp": drop(64, 20, 1.5, "#A9D8EE") + D([(50, 86), (66, 96)], 5, "#FFFFFF"),
    "band_decay_fresh": apple("#D9553B", P("M68 30C80 18 96 20 100 24C92 38 78 38 68 30Z", H["leaf"]), gleam(38, 58)) + spark(104, 56, 17, "#FFFFFF"),
    "band_decay_stale": apple("#B9784A", L("M44 62C52 70 46 80 54 88M80 58C74 68 84 76 78 90", "#7A4A2A", 6)),
    "band_decay_gone": P("M14 108C28 92 48 100 56 88C72 80 78 98 92 96C104 94 110 102 116 108Z", "#4F5526") + L("M64 76C64 56 58 46 64 26M64 44L48 34M64 58L82 46", INK, 6) + L("M28 62C36 54 22 46 30 36M100 66C108 58 94 50 102 40", "#6F7A2E", 6),
    "band_ripeness_green": nut("#7DA03A", gleam(40, 52)),
    "band_ripeness_turning": nut("#7DA03A", P("M100 62C76 62 66 80 44 100C50 110 56 114 64 114C80 114 94 104 100 82C102 76 102 68 100 62Z", "#B98142")),
    "band_ripeness_dry": nut("#A8773F", L("M46 54C40 70 44 88 54 102M64 52V106M82 54C88 70 84 88 74 102", "#6E4A2A", 6)),
    # sizes, in case only the size is left of a memory
    "size_s": bar(1), "size_m": bar(2), "size_l": bar(3),
}
