"""Totals the credits of elevenlabs_catalogue.json. It calls nothing and spends nothing.

The rates are what the ElevenLabs connector's estimate_only answered: speech per
character (tags count), effects and music per second, all
independent of the prompt, times the number of generations.
"""
import json
import pathlib

data = json.loads((pathlib.Path(__file__).parent / "elevenlabs_catalogue.json").read_text(encoding="utf-8"))
LIST = data["pricing"]["list"]
FACTOR = 1 - data["pricing"]["discount_percent"] / 100


def once(item, factor):
    if item["kind"] == "speech":
        return len(item["prompt"]) * LIST["speech_per_character"] * factor
    return item["duration_seconds"] * LIST[item["kind"] + "_per_second"] * factor


print("| wave | kind | items | files | one each: list | one each: 50% off | with spares: list | with spares: 50% off |")
print("|---|---|---|---|---|---|---|---|")
rows = [(w, k) for w in (1, 2, 3) for k in ("speech", "effect", "music")] + [(w, None) for w in (1, 2, 3)] + [(None, None)]
for wave, kind in rows:
    chosen = [i for i in data["items"] if (wave is None or i["wave"] == wave) and (kind is None or i["kind"] == kind)]
    if not chosen:
        continue
    cells = []
    for spare in (False, True):
        for factor in (1.0, FACTOR):
            total = 0
            for item in chosen:
                if item.get("already_generated"):
                    continue
                total += once(item, factor) * (item["generations"] if spare else item["takes"])
            cells.append(f"{total:,.0f}")
    print(f"| {wave or 'all'} | {kind or 'all'} | {len(chosen)} | {sum(i['takes'] for i in chosen)} | " + " | ".join(cells) + " |")
