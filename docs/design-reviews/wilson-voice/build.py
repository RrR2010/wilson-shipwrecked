"""Build the Wilson voice-line document from its text sources and estimate the ElevenLabs cost.

Usage: ``python build.py [copy.html]``. Reads ``lexico.txt``, ``falas.txt``, ``intencoes.txt`` and
``expressao.txt``, checks words, lengths and intensity levels, and writes ``README.md`` and
``falas.json`` (plus a self-contained HTML reading copy when a path is given). It spends nothing.
"""
# Step 1: standard library only, so it runs anywhere.
import html, json, re, sys
from pathlib import Path
from typing import NamedTuple

# Step 2: constants. Rates come from the connector's estimate_only on 2026-12-28 (55 chars -> 27 credits, 0.54 US cents).
HERE = Path(__file__).parent
ICONS = HERE / "../../../assets/icons/thought"
CREDITS_PER_CHAR, USD_PER_CREDIT, BALANCE, SHORT = 0.5, 0.0002, 28_243, 12
VOICE = {"voice_id": "VjgsT5aF5XmdS15rVG4F", "model_id": "eleven_v4"}
INTERJECTIONS = set("hmm mm oh ah ha haa hehe hup arrgh bleh wee hoo brr au toc wilson".split())


class Line(NamedTuple):
    """One voice line; ``grade`` is the intensity (1-3), ``tag`` the delivery and ``sound`` an extra."""

    kind: str
    key: str
    title: str
    intent: str
    pt: str
    speech: str
    icon: str = ""
    grade: int = 2
    tag: str = ""
    sound: str = ""

    @property
    def prompt(self) -> str:
        """Text sent to ElevenLabs; delivery tag and sounds are billed too."""
        # Step 3: a trailing ">" puts the sound after the words; neutral medium lines carry no tag.
        before, after = ("", self.sound[:-1]) if self.sound.endswith(">") else (self.sound, "")
        tag = "" if (self.key, self.grade) == ("neutral", 2) else f"[{self.tag}]"
        return " ".join(p for p in (tag, before, self.speech, after) if p)


def rows_of(name: str) -> list[str]:
    """Non-empty, non-comment rows of a source file."""
    return [r for r in (HERE / name).read_text(encoding="utf-8").splitlines() if r and not r.startswith("#")]


def load(name: str, kind: str, extras: dict[str, tuple[list[str], list[str]]]) -> list[Line]:
    """Parse ``@key|tag|title`` groups of ``intent|pt|speech[|icon]`` rows and attach level, tag and sound."""
    head: list[str] = []
    out: list[Line] = []
    index = 0
    for row in rows_of(name):
        if row.startswith("@"):
            head, index = row[1:].split("|"), 0
            continue
        # Step 4: the n-th line of a group takes the n-th token of the same group in expressao.txt.
        tags, tokens = extras[head[0]]
        grade, _, sound = tokens[index].partition(":")
        intent, pt, speech, *icon = row.split("|")
        out.append(Line(kind, head[0], head[2], intent, pt, speech, *(icon or [""]), int(grade), tags[int(grade) - 1], sound))
        index += 1
    return out


def words(text: str) -> list[str]:
    """Lower-cased words, with hyphenated words split."""
    return re.findall(r"[^\W\d_]+", text.lower())


def syllables(text: str) -> int:
    """Approximate spoken syllables: one per vowel group; accented í/ú start a new one; que/gui have a silent u."""
    clean = re.sub(r"([qg])u([eiéí])", r"\1\2", text.lower())
    return sum(len(re.findall(r"[aáàâãeéêoóôõíú][iu]?(?![íú])|[iuy]+|m{2,}", w)) for w in words(clean))


def check(lines: list[Line], lexicon: dict[str, tuple[str, str]], extras: dict) -> list[str]:
    """List two-meaning words, unknown words, far-off lengths, level mismatches and missing icons."""
    # Step 5: one meaning per word: a gloss lists no alternatives and no two words share it.
    meanings = [m for m, _ in lexicon.values()]
    bad = [f"two meanings: {w} = {m}" for w, (m, _) in lexicon.items() if set(",;/") & set(m) or meanings.count(m) > 1]
    # Step 6: a word is valid as listed, as an interjection, as a name, or as root + -lu/-ta.
    known = {w.lower() for w in lexicon} | INTERJECTIONS
    bad += [f"unknown '{w}' in: {l.speech}" for l in lines for w in words(l.speech)
            if not (w in known or (w[-2:] in ("lu", "ta") and w[:-2] in known))]
    # Step 7: lengths may differ by 2 syllables, or 35% on long lines (sounds and tags are not counted).
    bad += [f"length {syllables(l.pt)}/{syllables(l.speech)}: {l.pt} = {l.speech}" for l in lines
            if abs(syllables(l.pt) - syllables(l.speech)) > max(2, 0.35 * syllables(l.pt))]
    bad += [f"levels: {k} has {sum(l.key == k for l in lines)} lines, {len(t)} tokens" for k, (_, t) in extras.items()
            if sum(l.key == k for l in lines) != len(t)]
    return bad + [f"missing icon {l.icon}" for l in lines if l.icon and not (ICONS / f"{l.icon}.svg").exists()]


def cost(lines: list[Line]) -> list[tuple[str, int, float]]:
    """Scenarios as (name, characters billed, credits), with the 50% connector discount already applied."""
    size = lambda takes: sum(len(l.prompt) * takes(l) for l in lines)
    rows = [("1 tomada por fala", size(lambda l: 1)),
            ("2 tomadas (para escolher)", size(lambda l: 2)),
            ("recomendado: 2 tomadas, 3 nas falas curtas", size(lambda l: 3 if len(l.speech) <= SHORT else 2)),
            ("pior caso: 4 tomadas", size(lambda l: 4))]
    return [(name, chars, chars * CREDITS_PER_CHAR) for name, chars in rows]


def table(lines: list[Line]) -> dict[str, list[Line]]:
    """Group lines by emotion or action (soft and strong faces join their base), sorted by level."""
    out: dict[str, list[Line]] = {}
    for l in lines:
        out.setdefault(l.key.split("_")[0], []).append(l)
    return {k: sorted(g, key=lambda l: l.grade) for k, g in out.items()}


def title(group: list[Line]) -> str:
    """Title of the base group (not of its soft or strong variant)."""
    return next((l.title for l in group if "_" not in l.key), group[0].title)


INTRO = """# Wilson: falas de pensamento, língua inventada e custo

Status: **proposta**. Fonte: `lexico.txt`, `falas.txt`, `intencoes.txt`, `expressao.txt`; este arquivo sai de `build.py`.

Como gerar e estender: [GERAR.md](GERAR.md).

Cada linha tem o pensamento em português (vai ao lado do avatar), a fala que vai para o ElevenLabs (com tags e sons), o grau e a intenção. A "tradução" é de sentido, não palavra por palavra.

## Graus

| grau | quando | no rosto |
|---|---|---|
| 1 leve | intensidade abaixo de 0,4 | cara `_soft`, quando existe |
| 2 médio | entre 0,4 e 0,8 | cara base |
| 3 forte | 0,8 ou mais | cara `_strong`, quando existe |

São os mesmos cortes das caras do PR 285 (`grades` em `content/wilson_look.json`).

## Tags e sons (ElevenLabs `eleven_v4`)

| o quê | como escrever | exemplos |
|---|---|---|
| tom (emoção) | `[tag]` antes da fala; vale até a próxima tag | `[curious]`, `[excited]`, `[angry]`, `[sad]`, `[nervous]`, `[tired]` |
| entrega | `[tag]` em palavras simples, sem hífen | `[whispers]`, `[shouting]`, `[softly]`, `[slowly]`, `[raspy]`, `[trembling voice]` |
| som sem palavra | `[tag]` no ponto da fala | `[laughs]`, `[laughs harder]`, `[chuckles]`, `[giggles]`, `[sighs]`, `[exhales]`, `[gasps]`, `[clears throat]`, `[crying]`, `[snorts]`, `[gulps]` |
| som escrito | como texto, sem colchetes | `Arrgh!`, `Uff...`, `Hnnng!`, `Haa...`, `Hmm...`, `Ops...` |
| pausa e ênfase | pontuação | `...`, `!`, MAIÚSCULA em uma palavra |

Os exemplos de tag vêm da [guia do v4](https://elevenlabs.io/docs/best-practices/prompting/eleven-v4) e da guia do conector. As tags são livres, mas o modelo pode ignorar uma ou tocá-la como efeito sonoro; `[groans]`, `[grunts]`, `[yawns]`, `[sniffs]`, `[snores]`, `[hums softly]` e `[mumbling]` e os sons escritos não têm garantia na guia: ouvir antes. **Tags contam como caracteres cobrados.**

## A língua

- **De onde vem:** parte das falas já gravadas e do plano de som (`mabo`, `tikela`, `noma`, `ka nu`, `pelata`), então o áudio existente continua valendo.
- **Sons:** vogais a, e, i, o, u; consoantes principais p, b, t, k, m, n, l, r; s, d, w, h, y e G só em poucas palavras, nomes e interjeições.
- **Sílabas:** abertas (consoante + vogal). Nada de encontros consonantais, fora interjeições (`brr`, `arrgh`, `bleh`).
- **Tônica:** na penúltima sílaba (ti-KE-la, MA-bo).
- **Por que soa bem:** muita vogal, muito m/n/l, palavras de 1 a 3 sílabas e repetição.
- **Um sentido por palavra.** Verbo e substantivo da mesma ideia dividem a palavra (`muni` é comer e comida); `mi` e `ni` antes de um nome indicam posse; palavras juntas somam os sentidos (`toka paki`, chutar).
- **Sufixos:** `-lu` pequeno ou querido (`mabolu`, `bibilu`); `-ta` grande ou forte (`mabota`).
- **Repetir** intensifica (`lomi lomi`, `mo mo`). `ka` antes nega. `ke` no fim pergunta. `nu` no fim dá ênfase. `ru` é "e".
- **Para o ElevenLabs:** a voz pode puxar para o inglês (`me`, `no`, `to`). Se sair torto, escrever a sílaba com hífen.
"""


def markdown(lines: list[Line], lexicon: dict[str, tuple[str, str]]) -> str:
    """Render the whole document as Markdown; action rows show the game's thought icon."""
    md = [INTRO, f"## Mini dicionário ({len(lexicon)} palavras)\n\nOrigem: ✔ já está nas falas aprovadas, + nova.\n\n| palavra | sentido | origem |\n|---|---|---|"]
    md += [f"| `{w}` | {m} | {'✔' if o == 'h' else '+'} |" for w, (m, o) in lexicon.items()]
    for kind, head in (("emotion", "Falas por emoção (as 45 caras)"), ("intent", "Falas de intenção e interação")):
        md.append(f"\n## {head}")
        for key, group in table([l for l in lines if l.kind == kind]).items():
            icons = kind == "intent"
            md.append(f"\n### {title(group)} · `{key}`\n\n| grau | {'ícone | ' if icons else ''}intenção | pensamento | fala |\n|{'---|' * (5 if icons else 4)}")
            for l in group:
                icon = f"<img src=\"../../../assets/icons/thought/{l.icon}.svg\" width=\"28\" alt=\"{l.icon}\"> | " if icons else ""
                md.append(f"| {l.grade} | {icon}{l.intent} | {l.pt} | {l.prompt} |")
    extra = sum(len(l.prompt) - len(l.speech) for l in lines)
    total = sum(len(l.prompt) for l in lines)
    md.append(f"""
## Custo estimado no ElevenLabs

Modelo `eleven_v4`. {len(lines)} falas, {total:,} caracteres, dos quais {extra:,} ({100 * extra / total:.0f}%) são tags, sons e espaços entre eles. Taxa conferida em 2026-12-28 com `estimate_only` na voz Ozzy: 0,5 crédito por caractere, já com 50% de desconto do conector; sem o desconto, dobre.

| cenário | créditos | US$ aprox. | % do saldo |
|---|---|---|---|""")
    md += [f"| {n} | {c:,.0f} | {c * USD_PER_CREDIT:.2f} | {100 * c / BALANCE:.0f}% |" for n, _, c in cost(lines)]
    md.append(f"""
Saldo lido em 2026-12-28 antes do piloto: {BALANCE:,} de 31.037 créditos (renova em 2027-01-23). O valor em US$ usa o preço por crédito que o próprio `estimate_only` devolveu.

Premissas e limites:
- Refazer uma fala custa de novo; não há semente no v4.
- Falas muito curtas saem instáveis, por isso 3 tomadas nelas.
- O desconto de 50% não tem fim anunciado, mas pode acabar.
- Não inclui as ondas 2 e 3 de sons já listadas (PR 287); os resmungos daquela lista se sobrepõem em parte a estas falas.

## Ícones

Usam os de `assets/icons/thought/`. Sacudir, cheirar e lamber não têm ícone próprio: aqui usam `tap`, `find_out` e `eat`.
""")
    return "\n".join(md)


def page(lines: list[Line], lexicon: dict[str, tuple[str, str]]) -> str:
    """Self-contained HTML copy for phone reading, with the SVG icons embedded."""
    e = html.escape
    def icon(name: str) -> str:
        return re.sub(r"<\?xml.*?\?>", "", (ICONS / f"{name}.svg").read_text(encoding="utf-8")).replace("<svg", "<svg class=i", 1) if name else ""
    rows = lambda group: "".join(f"<div class=c>{icon(l.icon)}<div>{'●' * l.grade}{'○' * (3 - l.grade)} <b>{e(l.pt)}</b><br><i>{e(l.prompt)}</i><br><small>{e(l.intent)}</small></div></div>" for l in group)
    body = "".join(f"<details><summary>{e(title(g))} ({len(g)})</summary>{rows(g)}</details>" for g in table(lines).values())
    words_ = "".join(f"<div class=c><div><b>{e(w)}</b> {e(m)}</div></div>" for w, (m, _) in lexicon.items())
    prices = "".join(f"<div class=c><div>{e(n)}: <b>{c:,.0f} créditos</b> (US$ {c * USD_PER_CREDIT:.2f})</div></div>" for n, _, c in cost(lines))
    return ("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Falas do Wilson</title>"
            "<style>body{font:16px system-ui;margin:12px;background:#fffdf7;color:#2b2320}.c{display:flex;gap:10px;padding:8px 0;border-top:1px solid #ddd}"
            ".i{width:36px;height:36px;flex:none}summary{font-weight:700;padding:10px 0}</style>"
            f"<h2>Falas do Wilson ({len(lines)})</h2><p>Proposta. ● leve, ●● médio, ●●● forte.</p>{body}<details><summary>Dicionário ({len(lexicon)})</summary>{words_}</details>"
            f"<details open><summary>Custo estimado</summary>{prices}<p>Saldo antes do piloto: {BALANCE:,} créditos.</p></details>")


def main() -> None:
    """Load, check, and write the outputs; stop if any check fails."""
    lexicon = {r.split("|")[0]: tuple(r.split("|")[1:3]) for r in rows_of("lexico.txt")}
    # Step 8: expressao.txt alternates a "@group|tag|tag|tag" header and its token row.
    spec = rows_of("expressao.txt")
    extras = {h[1:].split("|")[0]: (h[1:].split("|")[1:], t.split("; ")) for h, t in zip(spec[::2], spec[1::2])}
    lines = load("falas.txt", "emotion", extras) + load("intencoes.txt", "intent", extras)
    if problems := check(lines, lexicon, extras):
        sys.exit("\n".join(problems))
    # Step 9: ids follow the face or action, numbered in file order.
    seen: dict[str, int] = {}
    items = []
    for l in lines:
        seen[l.key] = seen.get(l.key, 0) + 1
        items.append({"id": f"line_{l.key}_{seen[l.key]:02d}", "face" if l.kind == "emotion" else "interaction": l.key,
                      "grade": l.grade, "intent": l.intent, "pt": l.pt, "prompt": l.prompt, "icon": l.icon or None})
    # Step 10: say which recorded ids changed text or vanished, so their audio is redone.
    if (HERE / "falas.json").exists():
        new = {i["id"]: i["prompt"] for i in items}
        if changed := [i["id"] for i in json.loads((HERE / "falas.json").read_text(encoding="utf-8"))["lines"] if new.get(i["id"]) != i["prompt"]]:
            print(f"changed or removed since the last build (redo their audio): {', '.join(changed)}")
    # Step 11: the game's catalogue: one key per feeling or act (the grade already says soft or strong).
    game = [{"id": i["id"], "key": re.sub(r"_(soft|strong)$", "", i.get("face") or i["interaction"]), "grade": i["grade"], "pt": i["pt"], "icon": i["icon"]} for i in items]
    (HERE / "../../../content/wilson_lines.json").write_text('{"lines": [\n' + ",\n".join(json.dumps(g, ensure_ascii=False) for g in game) + "\n]}\n", encoding="utf-8", newline="\n")
    (HERE / "falas.json").write_text(json.dumps({**VOICE, "lines": items}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    (HERE / "README.md").write_text(markdown(lines, lexicon), encoding="utf-8")
    if sys.argv[1:]:
        Path(sys.argv[1]).write_text(page(lines, lexicon), encoding="utf-8")
    print(f"{len(lines)} lines, {sum(len(l.prompt) for l in lines)} chars, levels {[sum(l.grade == g for l in lines) for g in (1, 2, 3)]}")
    for name, chars, credits in cost(lines):
        print(f"{name}: {credits:,.0f} credits")


if __name__ == "__main__":
    main()
