"""Make the critters' footsteps as audio files of their own: Wilson's takes per ground at each animal's pitch.

    python assets/_inbox/critters/anim/critter_steps.py <path to wilson-shipwrecked-audio>

How it works and how it was kept compact (step by step):
1. each source take ``step_<ground>_NN`` is resampled to the animal's pitch into ``<animal>_step_<ground>_NN``
   (sources carry pitch only; the originals are not touched);
2. the game's own ``process_sounds.py`` levels them and writes each walker's volume and the soft fades into the
   game copies, so the engine plays them as they are;
3. it runs in a temporary folder with only these takes and Wilson's soft ground (``step_sand``), so no other
   file of the audio repository changes;
4. both manifests get one entry per file; running it again replaces them. No credits are spent.

Example: python assets/_inbox/critters/anim/critter_steps.py ../wilson-shipwrecked-audio
"""
from __future__ import annotations

import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

GAME: Path = Path(__file__).resolve().parents[4]
# Smaller animals step higher.
PITCH: dict[str, float] = {"turtle": 0.75, "hermit": 1.7, "monkey": 1.2, "boar": 0.85}
# What this script owns in the manifests (``soft_step_`` is the draft's earlier name for the crab's steps).
OURS: re.Pattern = re.compile(r"^((turtle|hermit|monkey|boar)_step_|soft_step_)")


def run(*args: str) -> str:
    """Run a tool and return what it printed."""
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout


def merge(path: Path, entries: list[dict]) -> None:
    """Put ``entries`` into a manifest in place of the same files and of our earlier ones, keeping its layout."""
    text = path.read_text(encoding="utf-8")
    document = json.loads(text)
    new = {e["file"]: e for e in entries}
    kept = [new.pop(f["file"], f) for f in document["files"] if f["file"] in new or not OURS.match(f["id"])]
    document["files"] = kept + list(new.values())
    indent = len(text.split("\n")[1]) - len(text.split("\n")[1].lstrip())
    path.write_text(json.dumps(document, indent=indent, ensure_ascii="\\u" in text) + "\n", encoding="utf-8",
                    newline="\n")


def main(repo: Path) -> None:
    """Pitch, level and register every take."""
    work = Path(tempfile.mkdtemp())
    (work / "assets/audio/actors").mkdir(parents=True)
    listed = json.loads((repo / "assets/audio/manifest.json").read_text(encoding="utf-8"))["files"]
    takes = [e for e in listed if e["id"].startswith("step_")]
    entries: list[dict] = []
    for take in takes:
        rate = int(run("ffprobe", "-v", "error", "-show_entries", "stream=sample_rate", "-of", "csv=p=0",
                       str(repo / take["file"])))
        for animal, pitch in PITCH.items():
            name = f"{animal}_{Path(take['file']).stem}"
            source = repo / f"assets/audio/actors/{name}.wav"
            run("ffmpeg", "-v", "error", "-y", "-i", str(repo / take["file"]),
                "-af", f"asetrate={round(rate * pitch)},aresample={rate}", "-c:a", "pcm_s16le", str(source))
            entries.append({"file": f"assets/audio/actors/{name}.wav", "id": name.rsplit("_", 1)[0],
                            "kind": "effect", "source": "local", "from": take["file"], "pitch": pitch,
                            "generator": "assets/_inbox/critters/anim/critter_steps.py", "credits_reported": 0,
                            "sha256": hashlib.sha256(source.read_bytes()).hexdigest()})
    batch = entries + [t for t in takes if t["id"] == "step_sand"]
    for entry in batch:
        shutil.copy(repo / entry["file"], work / entry["file"])
    (work / "assets/audio/manifest.json").write_text(json.dumps({"files": batch}), encoding="utf-8")
    run(sys.executable, "-I", str(GAME / "tools/audio/process_sounds.py"), str(work))
    made = json.loads((work / "assets/game/manifest.json").read_text(encoding="utf-8"))["files"]
    for entry in made:
        shutil.copy(work / entry["file"], repo / entry["file"])
    # The crab's steps of the earlier draft are replaced by hermit_step_*.
    for old in repo.glob("assets/*/actors/soft_step_*.wav"):
        old.unlink()
    merge(repo / "assets/audio/manifest.json", entries)
    merge(repo / "assets/game/manifest.json", made)
    shutil.rmtree(work)
    print(len(made), "steps written;", sorted({e["id"] for e in made}))


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve())
