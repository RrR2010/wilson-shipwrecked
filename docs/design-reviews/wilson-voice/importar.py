"""Bring ElevenLabs takes of Wilson's lines into the private audio repository.

Usage::

    python importar.py <audio repo>                       # list the lines still without audio, in batches
    python importar.py <audio repo> status.json [...]     # download, convert and register finished takes
    python importar.py <audio repo> --page listen.html    # self-contained listening page (never publish it)

``status.json`` is the saved answer of ``creative_get_flow_run_status``; a saved answer of
``creative_get_generations`` may be added to supply links the first one left out. Needs ffmpeg and ffprobe.
Nothing here spends credits. Audio belongs only in the private repository.
"""
# Step 1: standard library only; loudness copies reuse the game's process_sounds.py.
import base64, hashlib, html, json, re, shutil, subprocess, sys, tempfile
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import urlopen

HERE = Path(__file__).resolve().parent
PROCESS = HERE / "../../../tools/audio/process_sounds.py"
# A run's status answer carries at most 20 download links, so a batch must not be larger.
VOICE_ID, MODEL, BATCH = "VjgsT5aF5XmdS15rVG4F", "eleven_v4", 20


def read(path: Path) -> dict:
    """Read a JSON file as UTF-8."""
    return json.loads(path.read_text(encoding="utf-8"))


def write(path: Path, data: dict) -> None:
    """Write a manifest the way the repository keeps it."""
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


def run(*args: str) -> str:
    """Run a command and return what it printed (stdout plus stderr)."""
    out = subprocess.run(list(args), capture_output=True, text=True, check=True)
    return out.stdout + out.stderr


def done(repo: Path) -> dict[str, str]:
    """Line id -> prompt of every line that already has audio."""
    return {e["id"]: e["text_or_prompt"] for e in read(repo / "assets/audio/manifest.json")["files"] if e["id"].startswith("line_")}


def pending(repo: Path, lines: list[dict]) -> None:
    """Print the lines with no audio, or whose text changed, ready to paste as text-list items."""
    # Step 2: a line needs audio when its id is new or its prompt no longer matches the recorded one.
    have = done(repo)
    todo = [l for l in lines if have.get(l["id"]) != l["prompt"]]
    print(f"{len(todo)} lines, {sum(len(l['prompt']) for l in todo)} characters, about {sum(len(l['prompt']) for l in todo) / 2:.0f} credits")
    for i in range(0, len(todo), BATCH):
        print(json.dumps([{"text": l["prompt"]} for l in todo[i:i + BATCH]], ensure_ascii=False))


def describe(path: Path) -> dict:
    """Duration, peak, mean level and total silence of an audio file, as the manifest records them."""
    out = run("ffmpeg", "-hide_banner", "-i", str(path), "-af", "volumedetect,silencedetect=noise=-50dB:d=0.1", "-f", "null", "-")
    seconds = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)))
    peak, mean = (float(re.search(k + r": (-?[\d.]+) dB", out)[1]) for k in ("max_volume", "mean_volume"))
    silent = sum(map(float, re.findall(r"silence_duration: ([\d.]+)", out)))
    flags = [name for name, bad in (("very_quiet", mean < -40), ("mostly_silent", silent > 0.6 * seconds)) if bad]
    return {"duration_s": round(seconds, 2), "peak_db": peak, "mean_db": mean, "silence_s": round(silent, 2), "check_flags": flags}


def download(urls: list[str], target: Path) -> None:
    """Save the first URL that answers."""
    for url in urls:
        try:
            with urlopen(url, timeout=60) as answer:
                target.write_bytes(answer.read())
            return
        except OSError:
            continue
    sys.exit(f"could not download {target.name}; ask for a fresh status.json (links expire)")


def take_in(repo: Path, lines: list[dict], status_files: list[str]) -> None:
    """Download finished takes, keep the original, add the OGG copy, the manifest entry and the game copy."""
    by_prompt = {l["prompt"]: l for l in lines}
    manifest = read(repo / "assets/audio/manifest.json")
    have, new = done(repo), []
    statuses = [read(Path(name)) for name in status_files]
    # Step 3: collect every link first, since an answer may describe a take and another one locate it.
    links = {}
    for status in statuses:
        links |= {g["generation_id"]: [g["fallback_download_url"], g["download_url"]] for g in status.get("generation_links", [])}
        for g in status["generations"]:
            if "preview_url" in g:
                links.setdefault(g["generation_id"], [g["preview_url"]])
    for status in statuses:
        voices = {m["generation_id"]: m.get("voice", {}).get("voice_id") for m in status.get("media", [])}
        for gen in status["generations"]:
            # Another voice may have spoken the same text (the pilot did): only Wilson's voice counts.
            line = by_prompt.get(gen.get("prompt")) if voices.get(gen.get("id"), VOICE_ID) == VOICE_ID else None
            # Skip the list's own entry, unfinished takes, other texts, lines already in and takes with no link.
            if gen["status"] != "completed" or not line or have.get(line["id"]) == line["prompt"] or gen["id"] not in links:
                continue
            ident, urls = line["id"], links[gen["id"]]
            source, copy = repo / f"assets/source/audio/{ident}.mp3", repo / f"assets/audio/voice/{ident}.ogg"
            download(urls, source)
            run("ffmpeg", "-y", "-v", "error", "-i", str(source), "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(copy))
            new.append({"file": f"assets/audio/voice/{ident}.ogg", "original": f"assets/source/audio/{ident}.mp3", "id": ident,
                        "kind": "speech", "source": "elevenlabs", "sha256": hashlib.sha256(copy.read_bytes()).hexdigest(),
                        "original_sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "text_or_prompt": line["prompt"],
                        "pt": line["pt"], "model": gen.get("model_id", MODEL), "voice_id": VOICE_ID, "settings": {},
                        "generation_id": gen["id"], "session_id": re.search(r"content_generation/([^/]+)/", urls[0])[1],
                        "generated_utc": datetime.fromtimestamp(gen["created_at_unix_ms"] / 1000, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                        "credits_reported": round(gen.get("price", {}).get("credits", 0), 1), "plan": "starter",
                        "processing": "format conversion only (ffmpeg); no trim, loudness or loop editing", **describe(copy)})
            have[ident] = line["prompt"]
    ids = {e["id"] for e in new}
    manifest["files"] = [e for e in manifest["files"] if e["id"] not in ids] + sorted(new, key=lambda e: e["id"])
    write(repo / "assets/audio/manifest.json", manifest)
    if new:
        game_copies(repo, new)
    missing = [l["id"] for l in lines if have.get(l["id"]) != l["prompt"]]
    print(f"imported {len(new)}; flagged {[e['id'] for e in new if e['check_flags']]}; still missing {len(missing)}")


def game_copies(repo: Path, new: list[dict]) -> None:
    """Level the new files with the game's own processor, without rewriting the older game files."""
    # Step 4: process a throw-away tree holding only the new entries, then merge its result.
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        (work / "assets/audio/voice").mkdir(parents=True)
        for e in new:
            shutil.copy(repo / e["file"], work / e["file"])
        write(work / "assets/audio/manifest.json", {"files": new})
        run(sys.executable, str(PROCESS), str(work))
        made = read(work / "assets/game/manifest.json")["files"]
        for e in made:
            (repo / e["file"]).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(work / e["file"], repo / e["file"])
    game = read(repo / "assets/game/manifest.json")
    ids = {e["id"] for e in made}
    game["files"] = [e for e in game["files"] if e["id"] not in ids] + made
    write(repo / "assets/game/manifest.json", game)


def page(repo: Path, lines: list[dict], out: str) -> None:
    """One HTML file with every recorded line and its levelled audio embedded, grouped by face or action."""
    have, groups = done(repo), {}
    for l in lines:
        if l["id"] in have:
            groups.setdefault(l.get("face") or l["interaction"], []).append(l)
    e = html.escape
    def clip(l: dict) -> str:
        data = base64.b64encode((repo / f"assets/game/voice/{l['id']}.ogg").read_bytes()).decode()
        return (f"<p><b>{e(l['pt'])}</b> {'●' * l['grade']}<br><i>{e(l['prompt'])}</i><br><small>{l['id']}</small><br>"
                f"<audio controls preload=none src='data:audio/ogg;base64,{data}'></audio></p>")
    body = "".join(f"<details><summary>{e(k)} ({len(g)})</summary>{''.join(map(clip, g))}</details>" for k, g in groups.items())
    Path(out).write_text("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Ouvir o Wilson</title>"
                         "<style>body{font:16px system-ui;margin:12px}summary{font-weight:700;padding:10px 0}audio{width:100%}</style>"
                         f"<h2>Wilson: {len(have)} falas</h2>{body}", encoding="utf-8")


def main() -> None:
    """Pick the mode from the arguments."""
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    repo, rest, lines = Path(sys.argv[1]), sys.argv[2:], read(HERE / "falas.json")["lines"]
    if not rest:
        pending(repo, lines)
    elif rest[0] == "--page":
        page(repo, lines, rest[1])
    else:
        take_in(repo, lines, rest)


if __name__ == "__main__":
    main()
