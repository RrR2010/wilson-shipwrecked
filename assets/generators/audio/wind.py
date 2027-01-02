"""Synthesises the wind ambience (`amb_wind`, `amb_wind_strong`): no service, no credits.

    python assets/generators/audio/wind.py <out folder or wilson-shipwrecked-audio>

How it works and how it was kept compact (step by step):
1. every layer is noise drawn in the frequency domain over exactly one loop, so it repeats with no seam;
2. gusts are a few slow sines with a whole number of cycles per loop, so they repeat too;
3. a wind is a table of layers (centre frequency, width, gain, how hard it follows the gusts), so a new
   kind of wind is one more row of `WINDS`;
4. with the private audio repository as the folder, files go to assets/audio/ambience as Ogg (ffmpeg) and
   the manifest gets their entries; anywhere else they are plain WAV files. Audio is never committed to the game.

Example:
    python assets/generators/audio/wind.py /tmp/wind && ffplay /tmp/wind/amb_wind_01.wav
"""
from __future__ import annotations

import hashlib
import json
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE: int = 44100
SECONDS: int = 25
SIZE: int = RATE * SECONDS
# Layer: (centre Hz, width in octaves, gain, gust power; 0 keeps it steady).
WINDS: dict[str, dict] = {
    "amb_wind": {"seed": 11, "floor": 0.35, "peak": -9.0, "layers": [(90, 1.0, 0.55, 1.0), (380, 0.9, 1.0, 1.5), (2600, 0.8, 0.16, 3.0),
                                                                   (620, 0.09, 0.22, 4.0), (880, 0.07, 0.12, 6.0)]},
    "amb_wind_strong": {"seed": 29, "floor": 0.55, "peak": -6.0, "layers": [(70, 1.0, 1.0, 1.0), (300, 1.0, 1.0, 1.2), (1100, 1.0, 0.45, 2.0),
                                                                          (3400, 0.7, 0.18, 2.5), (560, 0.08, 0.45, 3.0), (940, 0.06, 0.3, 5.0)]},
}


def noise(rng: np.random.Generator, centre: float, width: float) -> np.ndarray:
    """One loop of band-limited noise (unit RMS): a bell over log frequency with random phases."""
    freq = np.fft.rfftfreq(SIZE, 1 / RATE)
    shape = np.exp(-0.5 * (np.log2(np.maximum(freq, 1.0) / centre) / width) ** 2)
    shape[freq < 25] = 0.0
    signal = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(freq.size)), SIZE)
    return signal / np.sqrt(np.mean(signal ** 2))


def gusts(rng: np.random.Generator) -> np.ndarray:
    """Slow swell from 0 to 1 that ends where it starts."""
    turn = np.linspace(0, 2 * np.pi, SIZE, endpoint=False)
    swell = sum(np.sin(cycles * turn + rng.random() * 2 * np.pi) / cycles ** 0.6 for cycles in (1, 2, 3, 5, 8))
    return (swell - swell.min()) / np.ptp(swell)


def wind(spec: dict) -> np.ndarray:
    """Stereo loop (SIZE, 2): same gusts on both sides a moment apart, different noise."""
    rng = np.random.default_rng(spec["seed"])
    swell = gusts(rng)
    out = np.zeros((SIZE, 2))
    for centre, width, gain, power in spec["layers"]:
        # Narrow layers whistle only in their own gusts; broad ones share the main swell.
        own = swell if width > 0.5 else swell * gusts(rng)
        for side, late in enumerate((0, int(0.35 * RATE))):
            level = spec["floor"] * (width > 0.5) + (1 - spec["floor"] * (width > 0.5)) * np.roll(own, late) ** power
            out[:, side] += gain * level * noise(rng, centre, width)
    return out / np.abs(out).max() * 10 ** (spec["peak"] / 20)


def save(path: Path, sound: np.ndarray) -> None:
    """16 bit WAV."""
    with wave.open(str(path), "wb") as file:
        file.setnchannels(sound.shape[1])
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


def main(folder: Path) -> None:
    """Writes the loops; in the audio repository also their manifest entries."""
    manifest_path = folder / "assets/audio/manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else None
    target = folder / "assets/audio/ambience" if manifest else folder
    target.mkdir(parents=True, exist_ok=True)
    for name, spec in WINDS.items():
        path = target / f"{name}_01.wav"
        save(path, wind(spec))
        if manifest:
            # Same quality as the other copies made by tools/audio/process_sounds.py.
            wav, path = path, path.with_suffix(".ogg")
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5", str(path)], check=True)
            wav.unlink()
        print(path)
        if manifest:
            entry = {"file": path.relative_to(folder).as_posix(), "id": name, "kind": "effect", "source": "local", "generator": "assets/generators/audio/wind.py",
                     "settings": spec, "duration_s": float(SECONDS), "credits_reported": 0, "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
            manifest["files"] = [e for e in manifest["files"] if e["file"] != entry["file"]] + [entry]
    if manifest:
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
