"""Keyframe sheets and a motion preview of Wilson's clips, rendered from the baked actions.

    python render_sheets.py               (three sheets and the GIF)
    python render_sheets.py --gif-only

Step by step: build and bake through ``animate_wilson.main``, replay each action on the rig, render its key times
with the lights and camera of ``review_wilson``, then label and stack the tiles with Pillow (one row per clip).
"""
from __future__ import annotations

import sys
from pathlib import Path

import animate_wilson as anim
import bpy
import numpy as np
import review_wilson as review
from mathutils import Matrix, Vector as V
from PIL import Image, ImageDraw, ImageFont

HERE: Path = Path(__file__).resolve().parent
TILE, LABEL = (300, 340), 210
# Camera azimuth per clip (0 = front, 90 = from his left side); gaits and ground poses read better from the side.
AZIMUTH = {"walk": 62, "run": 70, "take": 50, "put": 50, "strike": 48, "kick": 66, "shake": 58, "look": 62,
           "sit": 55, "lie": 66, "sleep": 66, "eat": 24, "drink": 30, "stand_up": 55, "get_up": 58, "tumble": 55, "throw": 52,
           "slam": 58, "touch": 52, "pinched": 42, "stumble": 62, "hug": 48, "lean": 14, "crouch": 40, "sniff": 55, "stand": 55, "get": 58}
SHEETS = (("keyframes_1_locomotion", ("idle_neutral", "idle_happy", "idle_low", "walk_neutral", "walk_happy",
                                      "walk_low", "walk_carry", "run")),
          ("keyframes_2_actions", ("take", "put_down", "strike", "kick", "shake", "drink", "eat", "look_closer",
                                   "balance_on_head")),
          ("keyframes_3_ground_reactions", ("sit_down", "sit_idle", "lie_down", "sleep", "cheer", "frustrated",
                                            "startled", "dizzy", "nauseous")),
          ("keyframes_4_new_reactions", ("shrug", "shrug_b", "laugh_short", "laugh_long", "hit_head", "tumble",
                                         "embarrassed", "relief")),
          ("keyframes_5_new_actions", ("throw", "sniff", "touch", "slam", "dance", "stand_up", "get_up")),
          ("keyframes_6_variations", ("idle_neutral_b", "idle_neutral_c", "sit_idle_b", "sit_idle_c", "look_closer_b",
                                      "drink_b", "eat_b", "shake_b")),
          ("keyframes_7_side_task", ("pinched", "stumble_carry", "hug", "lean", "crouch_look")))


def show(rig: bpy.types.Object, name: str, at: float) -> None:
    """Put the rig in the baked pose of clip ``name`` at frame ``at``."""
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    action = bpy.data.actions[name]
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(int(at), subframe=at - int(at))


def tile(cam: bpy.types.Object, name: str, size: tuple[int, int], height: float = 2.35) -> Image.Image:
    """Render the current pose from the clip's camera side."""
    azimuth = AZIMUTH.get(name.split("_")[0], 28)
    # Lying down stretches Wilson backwards, so the camera follows the body there.
    back = 0.34 if name.startswith(("lie", "sleep", "get_up")) else 0.0
    pixels = review.shot(cam, azimuth, 14, V((0, back, 0.86)), height, size)
    return Image.fromarray((np.clip(pixels[::-1, :, :3], 0, 1) * 255).astype(np.uint8))


def main() -> None:
    """Render the keyframe sheets, the GIF of the gaits and the GIF of the new gestures.

    ``--only=a,b`` renders just the sheets whose name contains one of the given words."""
    rig, table, _, _ = anim.main()
    (HERE / "previews").mkdir(exist_ok=True)
    review.ROOT = HERE
    cam = review.stage()
    bpy.context.scene.eevee.taa_render_samples = 8
    review.ground()
    font, small = ImageFont.load_default(22), ImageFont.load_default(16)
    only = [w for a in sys.argv if a.startswith("--only=") for w in a[7:].split(",")]
    wanted = [s for s in SHEETS if not only or any(w in s[0] for w in only)]
    for sheet_name, names in () if "--gif-only" in sys.argv else wanted:
        sheet = Image.new("RGB", (LABEL + 6 * TILE[0], len(names) * TILE[1]), (246, 237, 219))
        draw = ImageDraw.Draw(sheet)
        for row, name in enumerate(names):
            seconds, loops, _, shown = table[name]
            y = row * TILE[1]
            for i, t in enumerate(shown):
                show(rig.obj, name, t * round(seconds * anim.FPS))
                sheet.paste(tile(cam, name, TILE), (LABEL + i * TILE[0], y))
                draw.text((LABEL + i * TILE[0] + 8, y + 8), f"{t * seconds:.2f} s", fill=(110, 90, 70), font=small)
            draw.text((12, y + 130), name, fill=(40, 25, 15), font=font)
            draw.text((12, y + 162), f"{seconds:.2f} s" + (", loop" if loops else ""), fill=(110, 90, 70), font=small)
            draw.line((0, y, sheet.width, y), fill=(200, 180, 150), width=2)
        sheet.save(HERE / "previews" / f"{sheet_name}.png", optimize=True)
    if only:
        return
    # Real time preview of the gestures: a grid where every clip repeats on its own length.
    picks = ("shrug", "laugh_short", "laugh_long", "hit_head", "tumble", "throw", "embarrassed", "relief",
             "sniff", "touch", "slam", "dance", "stand_up", "get_up")
    size, columns = (220, 260), 7
    loops: dict[str, list[Image.Image]] = {}
    for name in picks:
        loops[name] = []
        for i in range(0, round(table[name][0] * anim.FPS), 2):
            show(rig.obj, name, i)
            loops[name].append(tile(cam, name, size, 2.5))
    grid = []
    for i in range(round(7.0 * anim.FPS / 2)):
        image = Image.new("RGB", (size[0] * columns, size[1] * ((len(picks) + columns - 1) // columns)), (246, 237, 219))
        draw = ImageDraw.Draw(image)
        for n, name in enumerate(picks):
            x, y = size[0] * (n % columns), size[1] * (n // columns)
            # Each clip holds its last frame for half a second before starting again.
            image.paste(loops[name][min(i % (len(loops[name]) + 7), len(loops[name]) - 1)], (x, y))
            draw.text((x + 8, y + 8), name, fill=(40, 25, 15), font=small)
        grid.append(image.quantize(64, dither=Image.Dither.NONE))
    grid[0].save(HERE / "previews" / "gestures.gif", save_all=True, append_images=grid[1:], duration=66, loop=0, optimize=True)
    # Motion preview: the three walks, the carry and the run side by side, two walk cycles, in place.
    gaits = ("walk_neutral", "walk_happy", "walk_low", "walk_carry", "run")
    takes = {}
    for name in gaits:
        frames = round(table[name][0] * anim.FPS)
        takes[name] = []
        for i in range(frames):
            show(rig.obj, name, i)
            takes[name].append(tile(cam, name, (220, 300), 2.25))
    frames_out = []
    # 48 frames close both cycles (walk 24, run 16), so the GIF loops without a hitch.
    for i in range(48):
        image = Image.new("RGB", (220 * len(gaits), 300), (246, 237, 219))
        draw = ImageDraw.Draw(image)
        for c, name in enumerate(gaits):
            image.paste(takes[name][i % len(takes[name])], (220 * c, 0))
            draw.text((220 * c + 10, 10), name, fill=(40, 25, 15), font=small)
        # A small shared palette keeps the GIF light.
        frames_out.append(image.quantize(64, dither=Image.Dither.NONE))
    frames_out[0].save(HERE / "previews" / "gaits.gif", save_all=True, append_images=frames_out[1:], duration=33, loop=0, optimize=True)


if __name__ == "__main__":
    main()
