"""Makes the level-adjusted copies the game plays, inside the private audio repository.

    python tools/audio/process_sounds.py <path to wilson-shipwrecked-audio>

Reads assets/audio/manifest.json there and writes assets/game/ (files and manifest).
The originals are not touched. Needs ffmpeg and ffprobe on PATH. Nothing made here
belongs in the public game repository.

Levels are set by measured loudness (EBU R128), so that files of one kind sound equally
loud and the game's mix (content/sound_look.json) means what it says: one-shots by their
loudest 400 ms, loops of ambience by their integrated loudness. A limiter keeps the peaks
under a ceiling. Loops have their end crossfaded into their start; silence before a
one-shot is cut so that it sounds when it is asked for; one-shots are mono, since they
are placed in the world.
"""

import json
import re
import subprocess
import sys
from pathlib import Path

# Loudest 400 ms of a one-shot, LUFS, by folder; footsteps have their own.
LOUD = {"actors": -20.0, "world": -20.0, "voice": -17.0, "ambience": -18.0}
STEP_LOUD = -22.0
# Integrated loudness of a loop, LUFS.
BED_LOUD = -24.0
# Peak ceilings, dBFS.
CEILING, BED_CEILING = -1.5, -3.0
SEAM_SECONDS = 2.0
# Bank name -> loops.
LOOPS = re.compile(r"^(amb_|rain_|spring_|tide_|cave_)")
# Ids the operator listened to and wants as they are: they only change level.
AS_IS = {"step_sand_05"}
# The game applies no per-walker volume or fade: both are written into the files here.
# Footsteps of the critters, dB over Wilson's own (banks "<walker>_step_<ground>").
STEP_TRIM = {"turtle": -17.0, "hermit": -21.0, "monkey": -8.0, "boar": -5.0}
# Steps the operator wants soft (dry sand for everyone, every ground for the hermit crab):
# seconds of fade in, and the share of the file that fades out.
SOFT = re.compile(r"^((turtle_|monkey_|boar_)?step_sand|hermit_step_\w+)$")
FADE_IN, FADE_OUT = 0.05, 0.55


def run(*args):
    return subprocess.run(list(args), capture_output=True, text=True, check=True)


def levels(path):
    out = run("ffmpeg", "-hide_banner", "-i", str(path), "-af", "volumedetect", "-f", "null", "-").stderr
    return tuple(float(re.search(key + r": (-?[\d.]+) dB", out).group(1)) for key in ("max_volume", "mean_volume"))


def loudness(path):
    """(loudest 400 ms, integrated), LUFS. Padded, so that a short sound has a window."""
    out = run("ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "apad=pad_dur=0.5,ebur128=framelog=info", "-f", "null", "-").stderr
    moments = [float(value) for value in re.findall(r"M:\s*(-?[\d.]+)", out)]
    return max(moments), float(re.findall(r"I:\s*(-?[\d.]+) LUFS", out)[-1])


def limit(ceiling):
    return f"alimiter=limit={10 ** (ceiling / 20):.4f}:attack=2:release=60:level=false"


def seconds(path):
    return float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)).stdout)


def encode(path):
    return ["-c:a", "libvorbis", "-q:a", "5"] if path.suffix == ".ogg" else ["-c:a", "pcm_s16le"]


def shape(path, trim, soft):
    """Rewrites a levelled one-shot with its fades and its walker's volume."""
    length = seconds(path)
    fades = [f"afade=t=in:d={FADE_IN}:curve=qsin",
             f"afade=t=out:st={length * (1 - FADE_OUT):.3f}:d={length * FADE_OUT:.3f}:curve=qsin"] if soft else []
    shaped = path.with_name("shaped_" + path.name)
    run("ffmpeg", "-y", "-v", "error", "-i", str(path), "-af", ",".join([*fades, f"volume={trim:.2f}dB"]), *encode(shaped), str(shaped))
    shaped.replace(path)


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
        momentary, integrated = loudness(source)
        loop = bool(LOOPS.match(bank))
        step = bool(re.search(r"(^|_)step_", bank))
        wanted = STEP_LOUD if step else LOUD[relative.parts[0]]
        if loop:
            gain = BED_LOUD - integrated
            length = seconds(source)
            level = f"volume={gain:.2f}dB,{limit(BED_CEILING)}"
            # The file is opened twice: splitting one input gave ffmpeg 6.1 an empty crossfade on a 20 s loop.
            graph = (f"[0]{level},atrim=start={SEAM_SECONDS},asetpts=PTS-STARTPTS[main];"
                     f"[1]{level},atrim=end={SEAM_SECONDS}[head];[main][head]acrossfade=d={SEAM_SECONDS}:c1=qsin:c2=qsin")
            run("ffmpeg", "-y", "-v", "error", "-i", str(source), "-i", str(source), "-filter_complex", graph, *encode(target), str(target))
            note = f"gain {gain:+.1f} dB, {SEAM_SECONDS:g} s loop seam ({length:.1f} s to {seconds(target):.1f} s)"
        else:
            gain = wanted - momentary
            chain = [f"volume={gain:.2f}dB", limit(CEILING)]
            if entry["id"] not in AS_IS:
                # A step must land with the foot: more of its run-up goes.
                threshold = -30 if step else -42
                # The high-pass takes out the rumble that a large gain would bring up.
                chain = ["highpass=f=70", *chain, f"silenceremove=start_periods=1:start_threshold={threshold}dB:start_silence=0.01"]
            mono = [] if entry["id"] in AS_IS else ["-ac", "1"]
            run("ffmpeg", "-y", "-v", "error", "-i", str(source), "-af", ",".join(chain), *mono, *encode(target), str(target))
            note = f"gain {gain:+.1f} dB, limited" + ("" if entry["id"] in AS_IS else ", leading silence cut")
            trim = STEP_TRIM.get(bank.split("_step_")[0], 0.0) if step else 0.0
            soft = bool(SOFT.match(bank))
            if trim or soft:
                shape(target, trim, soft)
                note += (f", trim {trim:+.0f} dB" if trim else "") + (", faded in and out" if soft else "")
        new_peak, new_mean = levels(target)
        made.append({"file": "assets/game/" + relative.as_posix(), "id": entry["id"], "from": entry["file"],
                     "processing": note, "loop": loop, "duration_s": round(seconds(target), 2),
                     "peak_db": new_peak, "mean_db": new_mean, "loudness_lufs": loudness(target)[1 if loop else 0]})
        print(f"{entry['id']:34} {peak:6.1f} -> {new_peak:6.1f} dB peak, {mean:6.1f} -> {new_mean:6.1f} mean, {made[-1]['duration_s']:5.2f} s  {note}")
    (out_root / "manifest.json").write_text(json.dumps({"made_by": "tools/audio/process_sounds.py of the game repository", "files": made}, indent=1) + "\n", encoding="utf8", newline="\n")
    print(len(made), "files")


if __name__ == "__main__":
    main()
