"""Synthesises every sound of the plan that needs no service and no credits (rows "local synthesis" and "CC0 pack").

    python assets/generators/audio/free_sounds.py <out folder or wilson-shipwrecked-audio>

How it works and how it was kept compact (step by step):
1. a sound is a sum of a few primitives: `hiss` (band limited noise), `ring` (decaying partials) and `chirp`
   (a gliding tone), each shaped by one envelope;
2. a bank is one row of `BANKS`: how many variations, how long, and a function of (rng, seconds) that builds one;
3. variations differ only by the random generator, seeded from the file id, so every run gives the same files;
4. loops are drawn in the frequency domain over exactly one period, so they repeat with no seam;
5. in the private audio repository the files get their manifest entries, next to the other sounds.

Banks listed as CC0 packs are synthesised too: nothing is downloaded and there is no licence to track.
Example: python assets/generators/audio/free_sounds.py /tmp/free && ffplay /tmp/free/bell_ring_01.wav
"""
from __future__ import annotations

import hashlib
import json
import sys
import wave
import zlib
from collections.abc import Callable
from pathlib import Path

import numpy as np

RATE: int = 44100
Make = Callable[[np.random.Generator, float], np.ndarray]


def save(path: Path, sound: np.ndarray) -> None:
    """16 bit mono WAV."""
    with wave.open(str(path), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        file.writeframes((sound * 32767).astype("<i2").tobytes())


def hiss(rng: np.random.Generator, seconds: float, centre: float, width: float) -> np.ndarray:
    """Noise in a bell over log frequency (`width` in octaves), peak 1, periodic over `seconds`."""
    size = int(RATE * seconds)
    freq = np.fft.rfftfreq(size, 1 / RATE)
    shape = np.exp(-0.5 * (np.log2(np.maximum(freq, 1.0) / centre) / width) ** 2) * (freq > 25)
    out = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(freq.size)), size)
    return out / np.abs(out).max()


def env(seconds: float, attack: float, decay: float, at: float = 0.0) -> np.ndarray:
    """Envelope that starts at `at`, rises in `attack` and falls exponentially with time constant `decay`."""
    time = np.arange(int(RATE * seconds)) / RATE - at
    return np.where(time < 0, 0.0, np.clip(time / attack, 0, 1) * np.exp(-time / decay))


def ring(rng: np.random.Generator, seconds: float, base: float, ratios: tuple[float, ...], decay: float,
         at: float = 0.0) -> np.ndarray:
    """A struck body: partials at `base * ratio`, the higher ones fainter and shorter."""
    time = np.arange(int(RATE * seconds)) / RATE
    detune = rng.uniform(0.92, 1.08)
    return sum(np.sin(2 * np.pi * base * detune * ratio * rng.uniform(0.99, 1.01) * time + rng.random() * 6.28)
               * env(seconds, 0.002, decay / (1 + 0.6 * i), at) / (1 + i) for i, ratio in enumerate(ratios))


def chirp(seconds: float, start: float, end: float, at: float, length: float, harsh: float = 0.0) -> np.ndarray:
    """A tone gliding from `start` to `end` Hz with a soft bell shape; `harsh` adds overtones."""
    time = np.arange(int(RATE * seconds)) / RATE - at
    part = np.clip(time / length, 0, 1)
    phase = 2 * np.pi * np.cumsum(start + (end - start) * part) / RATE
    return (np.sin(phase) + harsh * np.sin(2 * phase) + harsh ** 2 * np.sin(3 * phase)) * np.sin(np.pi * part) ** 2


def knock(base: float, ratios: tuple[float, ...], decay: float, click: float, tone: float = 1.0) -> Make:
    """Maker of an impact: a short noise click plus a ringing body."""
    return lambda rng, s: (tone * ring(rng, s, base, ratios, decay)
                           + click * hiss(rng, s, base * 4, 1.2) * env(s, 0.001, 0.015))


def grains(centre: float, width: float, count: int, spread: float, decay: float) -> Make:
    """Maker of a rustle or scuff: `count` tiny bursts scattered over the first `spread` of the sound."""
    def make(rng: np.random.Generator, s: float) -> np.ndarray:
        shape = sum(env(s, 0.004, decay, rng.uniform(0, s * spread)) * rng.uniform(0.3, 1.0) for _ in range(count))
        return hiss(rng, s, centre * rng.uniform(0.85, 1.15), width) * shape
    return make


def calls(start: float, end: float, length: float, gap: float, harsh: float) -> Make:
    """Maker of a bird call: a few glides in a row, each a little different."""
    def make(rng: np.random.Generator, s: float) -> np.ndarray:
        pitch = rng.uniform(0.8, 1.25)
        return sum(chirp(s, start * pitch * rng.uniform(0.95, 1.05), end * pitch, 0.05 + i * (length + gap), length, harsh)
                   for i in range(rng.integers(2, max(3, int(s / (length + gap))))))
    return make


def swell(centre: float, width: float, depth: float, waves: int) -> Make:
    """Maker of a loop bed: noise that breathes `waves` whole times per loop."""
    def make(rng: np.random.Generator, s: float) -> np.ndarray:
        turn = np.linspace(0, 2 * np.pi, int(RATE * s), endpoint=False)
        breath = 1 - depth + depth * (0.5 + 0.5 * np.sin(waves * turn + rng.random() * 6.28)) ** 2
        return hiss(rng, s, centre, width) * breath
    return make


# Bank -> (folder, variations, seconds, peak dBFS, maker).
BANKS: dict[str, tuple[str, int, float, float, Make]] = {
    "amb_surf_far": ("ambience", 1, 30, -12, swell(280, 1.3, 0.7, 4)),
    "rain_base": ("ambience", 1, 30, -12, swell(2400, 1.8, 0.15, 7)),
    "hit_stone": ("world", 5, 0.5, -3, knock(900, (1, 2.3, 3.9), 0.035, 1.4)),
    "hit_husk_hollow": ("world", 5, 0.6, -3, knock(260, (1, 1.55, 2.9), 0.09, 0.5)),
    "hit_wood": ("world", 5, 0.6, -3, knock(190, (1, 2.7, 5.1), 0.06, 0.8)),
    "hit_soft": ("world", 5, 0.5, -4, knock(90, (1, 1.6), 0.05, 0.3)),
    "hit_metal": ("world", 5, 1.5, -5, knock(620, (1, 2.76, 5.4, 8.9), 0.6, 0.6)),
    "hit_glass": ("world", 4, 0.8, -6, knock(2100, (1, 2.32, 4.25), 0.18, 0.5)),
    "hit_shell": ("world", 4, 0.6, -5, knock(1300, (1, 1.83, 3.1), 0.05, 0.9)),
    "swing_whoosh": ("world", 4, 0.5, -8, lambda r, s: hiss(r, s, r.uniform(500, 900), 0.7) * np.sin(np.linspace(0, np.pi, int(RATE * s))) ** 4),
    "step_grass": ("actors", 5, 0.5, -6, grains(3200, 1.1, 12, 0.4, 0.025)),
    "cloth_move": ("actors", 6, 0.6, -10, grains(1800, 1.3, 7, 0.7, 0.07)),
    "handle_pick": ("actors", 6, 0.5, -8, grains(1200, 1.4, 3, 0.3, 0.02)),
    "drip": ("world", 5, 1.0, -8, lambda r, s: chirp(s, r.uniform(500, 800), r.uniform(1400, 2000), 0.02, 0.07)),
    "bird_call": ("world", 8, 2.0, -9, calls(2400, 3600, 0.12, 0.09, 0.15)),
    "gull_cry": ("world", 6, 1.5, -8, calls(1500, 900, 0.28, 0.08, 0.55)),
    "balloon_pop": ("actors", 3, 0.5, -8, lambda r, s: chirp(s, r.uniform(350, 500), 1100, 0.0, 0.09) + 0.3 * hiss(r, s, 2500, 1) * env(s, 0.001, 0.01)),
    "ui_click": ("actors", 3, 0.5, -10, knock(1500, (1, 2), 0.012, 0.5)),
    "ui_speed": ("actors", 3, 0.5, -10, lambda r, s: chirp(s, 500, 900 * r.uniform(0.9, 1.2), 0.0, 0.1) + chirp(s, 700, 1300, 0.09, 0.1)),
    "bell_ring": ("world", 2, 3.0, -6, knock(520, (1, 2.0, 2.4, 3.0, 4.2), 1.1, 0.2)),
}


def main(folder: Path) -> None:
    """Writes every bank; in the audio repository also the manifest entries."""
    manifest_path = folder / "assets/audio/manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else None
    for bank, (kind, count, seconds, peak, make) in BANKS.items():
        for number in range(1, count + 1):
            name = f"{bank}_{number:02d}"
            sound = make(np.random.default_rng(zlib.crc32(name.encode())), seconds)
            path = (folder / "assets/audio" / kind if manifest else folder) / f"{name}.wav"
            path.parent.mkdir(parents=True, exist_ok=True)
            save(path, sound / np.abs(sound).max() * 10 ** (peak / 20))
            if manifest:
                entry = {"file": path.relative_to(folder).as_posix(), "id": bank, "kind": "effect", "source": "local",
                         "generator": "assets/generators/audio/free_sounds.py", "duration_s": float(seconds), "credits_reported": 0,
                         "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
                manifest["files"] = [e for e in manifest["files"] if e["file"] != entry["file"]] + [entry]
    if manifest:
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(sum(row[1] for row in BANKS.values()), "files")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
