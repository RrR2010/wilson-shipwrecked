"""Make the hermit crab's soft footsteps from Wilson's: the same takes per ground, faded in and out.

    python assets/_inbox/critters/anim/soft_steps.py <path to wilson-shipwrecked-audio>

How it works and how it was kept compact (step by step):
1. each ``step_<ground>_NN`` game copy is read and given a short fade in and a longer fade out with ffmpeg,
   which takes the hard attack and the dry end away;
2. the faded files become sources named ``soft_step_<ground>_NN`` (not ``step_``, whose silence cut would eat
   the fade in);
3. the game's own ``process_sounds.py`` levels them in a temporary folder, so no earlier file changes;
4. both manifests get one entry per file; running it again replaces them. No credits are spent.

Example: python assets/_inbox/critters/anim/soft_steps.py ../wilson-shipwrecked-audio
"""
from __future__ import annotations

import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

GAME: Path = Path(__file__).resolve().parents[4]
# Seconds of fade in, and the share of the file that fades out.
FADE_IN: float = 0.05
FADE_OUT: float = 0.55


def run(*args: str) -> str:
    """Run a tool and return what it printed."""
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout


def merge(path: Path, entries: list[dict]) -> None:
    """Replace the ``soft_step_`` entries of a manifest, keeping its indentation."""
    text = path.read_text(encoding="utf-8")
    document = json.loads(text)
    document["files"] = [f for f in document["files"] if not f["id"].startswith("soft_step_")] + entries
    indent = len(text.split("\n")[1]) - len(text.split("\n")[1].lstrip())
    path.write_text(json.dumps(document, indent=indent, ensure_ascii="\\u" in text) + "\n", encoding="utf-8",
                    newline="\n")


def main(repo: Path) -> None:
    """Fade, level and register every take."""
    work = Path(tempfile.mkdtemp())
    (work / "assets/audio/actors").mkdir(parents=True)
    entries: list[dict] = []
    for step in sorted((repo / "assets/game/actors").glob("step_*.wav")):
        name = f"soft_{step.stem}"
        source = repo / f"assets/audio/actors/{name}.wav"
        length = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(step)))
        fade = (f"afade=t=in:d={FADE_IN}:curve=qsin,"
                f"afade=t=out:st={length * (1 - FADE_OUT):.3f}:d={length * FADE_OUT:.3f}:curve=qsin")
        run("ffmpeg", "-v", "error", "-y", "-i", str(step), "-af", fade, "-c:a", "pcm_s16le", str(source))
        shutil.copy(source, work / f"assets/audio/actors/{name}.wav")
        entries.append({"file": f"assets/audio/actors/{name}.wav", "id": name.rsplit("_", 1)[0], "kind": "effect",
                        "source": "local", "generator": "assets/_inbox/critters/anim/soft_steps.py",
                        "duration_s": round(length, 2), "credits_reported": 0,
                        "sha256": hashlib.sha256(source.read_bytes()).hexdigest()})
    (work / "assets/audio/manifest.json").write_text(json.dumps({"files": entries}), encoding="utf-8")
    run(sys.executable, "-I", str(GAME / "tools/audio/process_sounds.py"), str(work))
    made = json.loads((work / "assets/game/manifest.json").read_text(encoding="utf-8"))["files"]
    for entry in made:
        shutil.copy(work / entry["file"], repo / entry["file"])
    merge(repo / "assets/audio/manifest.json", entries)
    merge(repo / "assets/game/manifest.json", made)
    shutil.rmtree(work)
    print(len(made), "soft steps;", sorted({e["id"] for e in entries}))


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve())
