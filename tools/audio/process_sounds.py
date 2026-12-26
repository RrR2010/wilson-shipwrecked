"""Makes the level-adjusted copies the game plays, inside the private audio repository.

    python tools/audio/process_sounds.py <path to wilson-shipwrecked-audio>

Reads assets/audio/manifest.json there and writes assets/game/ (files and manifest).
The originals are not touched. Needs ffmpeg and ffprobe on PATH. Nothing made here
belongs in the public game repository.

One-shots are brought to a peak level, loops of ambience to a mean level (never past
the peak ceiling) with their end crossfaded into their start, and silence before a
one-shot is cut so that it sounds when it is asked for; one-shots are mono, since
they are placed in the world.
"""

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

# Peak of one-shots, dBFS.
PEAK = {"actors": -6.0, "world": -5.0, "voice": -4.0, "ambience": -6.0}
# Mean level of loops, dBFS, and the peak they may never pass.
BED_MEAN, BED_PEAK = -32.0, -3.0
SEAM_SECONDS = 2.0
# Bank name -> loops.
LOOPS = re.compile(r"^(amb_|rain_|spring_)")
# Ids the operator listened to and wants exactly as they are.
AS_IS = {"step_sand_05"}


def run(*args):
    return subprocess.run(list(args), capture_output=True, text=True, check=True)


def levels(path):
    out = run("ffmpeg", "-hide_banner", "-i", str(path), "-af", "volumedetect", "-f", "null", "-").stderr
    return tuple(float(re.search(key + r": (-?[\d.]+) dB", out).group(1)) for key in ("max_volume", "mean_volume"))


def seconds(path):
    return float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)).stdout)


def encode(path):
    return ["-c:a", "libvorbis", "-q:a", "5"] if path.suffix == ".ogg" else ["-c:a", "pcm_s16le"]


def main():
    root = Path(sys.argv[1])
    manifest = json.loads((root / "assets/audio/manifest.json").read_text(encoding="utf8"))
    out_root = root / "assets/game"
    made = []
    for entry in manifest["files"]:
        source = root / entry["file"]
        relative = Path(entry["file"]).relative_to("assets/audio")
        target = out_root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        bank = re.sub(r"_\d+$", "", entry["id"])
        peak, mean = levels(source)
        loop = bool(LOOPS.match(bank))
        if entry["id"] in AS_IS:
            shutil.copyfile(source, target)
            note, gain = "copied unchanged", 0.0
        elif loop:
            gain = min(BED_MEAN - mean, BED_PEAK - peak)
            length = seconds(source)
            graph = (f"[0]volume={gain:.2f}dB,asplit[a][b];[a]atrim=start={SEAM_SECONDS},asetpts=PTS-STARTPTS[main];"
                     f"[b]atrim=end={SEAM_SECONDS}[head];[main][head]acrossfade=d={SEAM_SECONDS}:c1=qsin:c2=qsin")
            run("ffmpeg", "-y", "-v", "error", "-i", str(source), "-filter_complex", graph, *encode(target), str(target))
            note = f"gain {gain:+.1f} dB, {SEAM_SECONDS:g} s loop seam ({length:.1f} s to {seconds(target):.1f} s)"
        else:
            gain = PEAK[relative.parts[0]] - peak
            # A step must land with the foot: more of its run-up goes.
            threshold = -30 if bank.startswith("step_") else -42
            # The high-pass takes out the rumble that a large gain would bring up.
            chain = f"highpass=f=70,volume={gain:.2f}dB,silenceremove=start_periods=1:start_threshold={threshold}dB:start_silence=0.01"
            run("ffmpeg", "-y", "-v", "error", "-i", str(source), "-af", chain, "-ac", "1", *encode(target), str(target))
            note = f"gain {gain:+.1f} dB, leading silence cut"
        new_peak, new_mean = levels(target)
        made.append({"file": "assets/game/" + relative.as_posix(), "id": entry["id"], "from": entry["file"],
                     "processing": note, "loop": loop, "duration_s": round(seconds(target), 2),
                     "peak_db": new_peak, "mean_db": new_mean})
        print(f"{entry['id']:34} {peak:6.1f} -> {new_peak:6.1f} dB peak, {mean:6.1f} -> {new_mean:6.1f} mean, {made[-1]['duration_s']:5.2f} s  {note}")
    (out_root / "manifest.json").write_text(json.dumps({"made_by": "tools/audio/process_sounds.py of the game repository", "files": made}, indent=1) + "\n", encoding="utf8", newline="\n")
    print(len(made), "files")


if __name__ == "__main__":
    main()
