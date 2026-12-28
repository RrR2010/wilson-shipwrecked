"""Render the expressions of ``content/wilson_look.json`` as the interface face camera sees them.

    python face_sheets.py --before OLD_TILES   # sheets and GIF in previews/ (OLD_TILES: PNGs of the old model)
    python face_sheets.py --only joy,anger --out DIR   # loose tiles only, for quick iteration

How it works and how it was kept compact (step by step):
1. the model is built by ``generate_wilson.build`` and lit by the review stage, so sheets match the model;
2. ``wear`` applies one expression exactly as ``wilson_body.gd::show_face`` would: shape keys by name, then brow
   lift (metres) and tilt (degrees, positive raises the inner ends) on the brow bones;
3. the camera copies the interface mock up (``facecam.gd``): 30 degree field of view, slightly to Wilson's right;
4. one ``sheet`` function lays out every grid, so before/after and new faces share it; labels are numbered for the
   operator to pick by number, in Portuguese because they are read by the operator (needs Pillow);
5. the GIF eases between expressions at the game's face speed and adds the blinks the game does not have yet.
"""
from __future__ import annotations

import argparse
import json
import sys
import tempfile
from math import exp, radians
from pathlib import Path

ROOT: Path = Path(__file__).resolve().parent
LOOK: Path = ROOT.parents[2] / "content" / "wilson_look.json"
sys.path.insert(0, str(ROOT))
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFont

import generate_wilson as gen
import review_wilson as review

SIZE: tuple[int, int] = (360, 360)
SKY = np.array((.66, .84, .86), np.float32)
PAPER, INK = (246, 237, 219), (58, 36, 20)
LABELS: dict[str, str] = {
    "neutral": "neutro", "happy": "bem", "low": "mal", "joy": "alegria", "surprise": "surpresa", "wonder": "encanto",
    "serenity": "serenidade", "fear": "medo", "anger": "raiva", "frustration": "frustração", "sadness": "tristeza",
    "longing": "saudade", "delight": "deleite", "pride": "orgulho", "pain": "dor", "sickness": "enjoo",
    "disgust": "nojo", "amusement": "achou graça", "relief": "alívio", "embarrassment": "vergonha",
    "joy_soft": "alegria leve", "joy_strong": "gargalhada", "sadness_soft": "chateado", "sadness_strong": "choro",
    "anger_soft": "irritado", "anger_strong": "furioso", "fear_soft": "apreensivo", "fear_strong": "pavor",
    "surprise_soft": "opa", "surprise_strong": "susto", "tired": "cansado", "yawn": "bocejo", "asleep": "dormindo",
    "thinking": "pensando", "focused": "concentrado", "suspicious": "desconfiado", "confused": "confuso",
    "mischief": "aprontando", "wink": "piscadela", "playful": "careta", "effort": "fazendo força",
    "determined": "decidido", "bored": "entediado", "chewing": "mastigando", "shy": "tímido"}
OLD_FACES = 20
# The GIF: (expression, seconds it is held, blink in the middle).
STORY = (("neutral", 1.0, True), ("surprise_soft", .7, False), ("delight", .9, False), ("joy_strong", 1.0, False),
         ("thinking", 1.1, True), ("mischief", .9, False), ("effort", .9, False), ("sadness_strong", 1.2, False),
         ("neutral", .6, True))


def camera(zoom: float = 0.74) -> bpy.types.Object:
    """The review lights with a perspective camera placed like the interface face camera."""
    cam = review.stage()
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = radians(30)
    head = bpy.data.objects["rig"].data.bones["Head"].head_local + Vector((0, 0, .19))
    off = Vector((-.45, -1.75, .10)) * zoom
    cam.location = head + off
    cam.rotation_euler = off.to_track_quat("Z", "Y").to_euler()
    return cam


def wear(rig: bpy.types.Object, body: bpy.types.Object, values: dict[str, float]) -> None:
    """Show one expression, with the arms hanging."""
    review.reset(rig, body)
    for side, s in (("Left", 1), ("Right", -1)):
        review.aim(rig, side + "Arm", (s * .25, 0, -.97))
        review.aim(rig, side + "ForeArm", (s * .2, -.05, -.98))
    keys = body.data.shape_keys.key_blocks
    for name, value in values.items():
        if name in keys:
            keys[name].value = min(1.0, max(0.0, value))
    for side, s in (("Left", 1), ("Right", -1)):
        review.move(rig, side + "Brow", (0, 0, values.get("brow_lift", 0.0)))
        review.turn(rig, side + "Brow", review.Y, s * values.get("brow_tilt", 0.0))


def render(path: Path, size: tuple[int, int] = SIZE) -> np.ndarray:
    """Render the current view over a plain sky; rows are stored bottom up."""
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(path), check_existing=False)
    px = np.empty(size[0] * size[1] * 4, np.float32)
    image.pixels.foreach_get(px)
    bpy.data.images.remove(image)
    px = px.reshape(size[1], size[0], 4)
    rgb = px[..., :3] * px[..., 3:] + SKY * (1 - px[..., 3:])
    return np.dstack((rgb, np.ones(rgb.shape[:2], np.float32)))


def save(pixels: np.ndarray, path: Path) -> None:
    """Write an array of rows (stored bottom up) as a PNG."""
    image = bpy.data.images.new(path.stem, pixels.shape[1], pixels.shape[0], alpha=True)
    image.pixels.foreach_set(np.ascontiguousarray(pixels, np.float32).ravel())
    image.filepath_raw, image.file_format = str(path), "PNG"
    image.save()
    bpy.data.images.remove(image)


def caption_font(size: int) -> ImageFont.ImageFont:
    """A font with accented letters where one is installed, else Pillow's own."""
    try:
        return ImageFont.truetype("DejaVuSans.ttf", size)
    except OSError:
        return ImageFont.load_default(size)


def sheet(cells: list[tuple[str, list[Path]]], columns: int, side: int, path: Path) -> None:
    """Grid of captioned cells; each cell shows one or more tiles side by side."""
    per, head = len(cells[0][1]), side // 8
    w, h, gap = per * side, side + head, side // 20
    rows = -(-len(cells) // columns)
    page = Image.new("RGB", (columns * (w + gap) + gap, rows * (h + gap) + gap), PAPER)
    draw, font = ImageDraw.Draw(page), caption_font(head * 2 // 3)
    for i, (caption, tiles) in enumerate(cells):
        x, y = gap + i % columns * (w + gap), gap + i // columns * (h + gap)
        draw.text((x + 4, y + head // 8), caption, font=font, fill=INK)
        for k, tile in enumerate(tiles):
            page.paste(Image.open(tile).convert("RGB").resize((side, side)), (x + k * side, y + head))
    page.save(path)


def gif(rig: bpy.types.Object, body: bpy.types.Object, faces: dict[str, dict], tmp: Path, path: Path, fps: int = 10) -> None:
    """Ease from expression to expression as the game does (7 per second), with blinks."""
    shown: dict[str, float] = {}
    frames: list[Image.Image] = []
    for name, seconds, blink in STORY:
        count = round(seconds * fps)
        for f in range(count):
            wanted = faces[name]
            for key in set(shown) | set(wanted):
                shown[key] = shown.get(key, 0.0) + (wanted.get(key, 0.0) - shown.get(key, 0.0)) * (1 - exp(-14 / fps))
            now = dict(shown)
            if blink and f in (count // 2, count // 2 + 1):
                now["blink_l"] = now["blink_r"] = 1.0 if f == count // 2 else .5
            wear(rig, body, now)
            save(render(tmp / "frame.png", (300, 300)), tmp / "frame.png")
            frames.append(Image.open(tmp / "frame.png").convert("RGB"))
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=1000 // fps, loop=0, optimize=True)


def main() -> None:
    """Render the tiles, then the before/after sheet, the new faces sheet and the GIF."""
    args = argparse.ArgumentParser()
    args.add_argument("--only", default="")
    args.add_argument("--out", type=Path, default=None)
    args.add_argument("--before", type=Path, default=None)
    opts = args.parse_args()
    every = json.loads(LOOK.read_text())["faces"]
    names = opts.only.split(",") if opts.only else list(every)
    tmp = Path(tempfile.mkdtemp())
    out = opts.out or tmp
    out.mkdir(parents=True, exist_ok=True)
    rig, parts = gen.build()
    camera()
    for name in names:
        wear(rig, parts["body"], every[name])
        save(render(out / f"{name}.png"), out / f"{name}.png")
    if opts.only:
        return
    previews = ROOT / "previews"
    # LABELS lists the faces the game already had first, then the intensities and the new ones.
    order = list(LABELS)
    current, new = order[:OLD_FACES], order[OLD_FACES:]
    if opts.before:
        sheet([(f"{i}. {LABELS[n]}: antes | depois", [opts.before / f"{n}.png", out / f"{n}.png"])
               for i, n in enumerate(current, 1)], 4, 300, previews / "faces_1_antes_depois.png")
    sheet([(f"{i}. {LABELS[n]}", [out / f"{n}.png"]) for i, n in enumerate(new, len(current) + 1)], 5, 360,
          previews / "faces_2_novas.png")
    gif(rig, parts["body"], every, tmp, previews / "faces.gif")


if __name__ == "__main__":
    main()
