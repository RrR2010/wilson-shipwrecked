"""Icons of the acts that used to borrow another picture: kick, balance, spread and drape.

Same grammar as the hand-written act icons (128x128, thick ink, flat fills): the act is shown
by the body part that does it plus the thing it is done to, so it still reads at 32 px.

How the code is kept compact: one dictionary entry per icon, built from the `kit` helpers;
`head` is shared by the two acts that happen on top of Wilson's head.
"""

from kit import C, D, HUE as H, INK, L, P, T, turn

# Skin tone of the figures already drawn in `dance` and `take`.
SKIN: str = "#F0C49A"


def head(x: float, y: float, r: float) -> str:
    """Wilson's head seen from the front: skin disc, two eyes and a small mouth."""
    # Step 1: the face features are placed as fractions of the radius, so any size works.
    return (C(x, y, r, SKIN) + D([(x - r * 0.38, y - r * 0.08), (x + r * 0.38, y - r * 0.08)], 4.5)
            + L(f"M{x - r * 0.3:g} {y + r * 0.42:g}Q{x:g} {y + r * 0.6:g} {x + r * 0.3:g} {y + r * 0.42:g}"))


# Act id of the content -> icon drawn for it; merged into the "intent" section of icon_map.json.
ACT_OF: dict[str, str] = {"kick": "kick", "balance_on_head": "balance", "spread": "spread", "drape_on_head": "drape"}

ACTS: dict[str, str] = {
    # Step 1: kick - whole figure as in `chase`, one leg swung up at a coconut that flies off with speed lines.
    "kick": (C(32, 22, 14, "#D9A27A")
             + L("M34 40L44 70L34 92L34 114M44 70L68 94L96 88L100 78M38 48L60 46L70 28M38 48L18 58L8 44", INK, 11)
             + C(102, 40, 20, H["brown"]) + D([(95, 34), (107, 32), (102, 45)], 3.5) + L("M82 60L76 70M96 66L94 74M112 64L116 72", INK, 7)),
    # Step 2: balance - tilted crate on the head, shoulders with arms held out, wobble arcs on both sides.
    "balance": (T("M20 96L46 114H82L108 96", SKIN, 9) + head(64, 86, 24)
                + turn(-11, P("M41 14H87V60H41Z", "#C98F4E") + L("M41 14L87 60M87 14L41 60", H["dark_brown"], 6))
                + L("M24 16C14 28 14 42 22 54M108 24C116 34 116 46 110 56", INK, 7)),
    # Step 3: spread - a sheet of cloth laid open on the ground, pulled to both sides by two arrows.
    "spread": (P("M32 58C46 50 56 66 70 58C80 52 90 54 96 58L118 106C102 98 88 116 68 106C48 96 32 116 10 106Z", H["cream"])
               + L("M46 60L34 102M82 58L96 104", H["faded_red"], 10) + T("M54 26H26", H["orange"], 8) + T("M74 26H102", H["orange"], 8)
               + P("M30 8L8 26L30 44Z", H["orange"]) + P("M98 8L120 26L98 44Z", H["orange"])),
    # Step 4: drape - the same striped cloth thrown over the head like a towel, one corner longer than the other.
    "drape": (head(64, 72, 32)
              + P("M10 114L22 44C28 20 44 10 66 12C90 14 104 26 108 48L116 92L94 84L92 54C72 42 52 44 34 58L36 102Z", H["cream"])
              + L("M30 36C50 22 80 22 102 36M20 92L36 86M98 70L112 74", H["faded_red"], 9)),
}
