"""Build the Wilson voice-line document from the three text sources and estimate its ElevenLabs cost.

Usage: ``python build.py [copy.html]``. Reads ``lexico.txt``, ``falas.txt`` and ``intencoes.txt``,
checks every invented word against the lexicon, and writes ``README.md`` and ``falas.json``
(plus a self-contained HTML reading copy when a path is given). It calls nothing and spends nothing.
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
    """One voice line: its group, intention, Portuguese text, invented text and optional icon."""

    kind: str
    key: str
    tag: str
    title: str
    intent: str
    pt: str
    speech: str
    icon: str = ""

    @property
    def prompt(self) -> str:
        """Text sent to ElevenLabs: the audio tag is billed too."""
        return f"[{self.tag}] {self.speech}"


def load(name: str, kind: str) -> list[Line]:
    """Parse one source file: ``@key|tag|title`` headers followed by ``intent|pt|speech[|icon]`` rows."""
    head: list[str] = []
    out: list[Line] = []
    for row in (HERE / name).read_text(encoding="utf-8").splitlines():
        # Step 3: a header changes the current group; comments and blanks are skipped.
        if row.startswith("@"):
            head = row[1:].split("|")
        elif row and not row.startswith("#"):
            out.append(Line(kind, *head, *row.split("|")))
    return out


def words(text: str) -> list[str]:
    """Lower-cased words, with hyphenated words split."""
    return re.findall(r"[^\W\d_]+", text.lower())


def syllables(text: str) -> int:
    """Approximate spoken syllables: one per vowel group; accented í/ú start a new one; que/gui have a silent u."""
    clean = re.sub(r"([qg])u([eiéí])", r"\1\2", text.lower())
    return sum(len(re.findall(r"[aáàâãeéêoóôõíú][iu]?(?![íú])|[iuy]+|m{2,}", w)) for w in words(clean))


def check(lines: list[Line], lexicon: dict[str, str]) -> list[str]:
    """List invented words missing from the lexicon (``-lu``/``-ta`` suffixes allowed) and far-off lengths."""
    # Step 4: a word is valid as listed, as an interjection, as a name, or as root + suffix.
    known = {w.lower() for w in lexicon} | INTERJECTIONS
    bad = [f"unknown '{w}' in: {l.speech}" for l in lines for w in words(l.speech)
           if not (w in known or (w[-2:] in ("lu", "ta") and w[:-2] in known))]
    # Step 5: lengths may differ by 2 syllables, or 35% on long lines.
    return bad + [f"length {syllables(l.pt)}/{syllables(l.speech)}: {l.pt} = {l.speech}" for l in lines
                  if abs(syllables(l.pt) - syllables(l.speech)) > max(2, 0.35 * syllables(l.pt))]


def cost(lines: list[Line]) -> list[tuple[str, int, float]]:
    """Scenarios as (name, characters billed, credits), with the 50% connector discount already applied."""
    size = lambda takes: sum(len(l.prompt) * takes(l) for l in lines)
    rows = [("1 tomada por fala", size(lambda l: 1)),
            ("2 tomadas (para escolher)", size(lambda l: 2)),
            ("recomendado: 2 tomadas, 3 nas falas curtas", size(lambda l: 3 if len(l.speech) <= SHORT else 2)),
            ("pior caso: 4 tomadas", size(lambda l: 4))]
    return [(name, chars, chars * CREDITS_PER_CHAR) for name, chars in rows]


INTRO = """# Wilson: falas de pensamento, língua inventada e custo

Status: **proposta, nada foi gerado**. Nenhum áudio e nenhum crédito gasto. Fonte: `lexico.txt`, `falas.txt`, `intencoes.txt`; este arquivo sai de `build.py`.

Cada linha tem o pensamento em português (vai ao lado do avatar), a fala que o Wilson diz e a intenção. A "tradução" é de sentido, não palavra por palavra.

## A língua

- **De onde vem:** parte das falas já gravadas e do plano de som (`mabo`, `tikela`, `noma`, `ti lu`, `ka nu`, `pelata`), então o áudio existente continua valendo.
- **Sons:** vogais a, e, i, o, u; consoantes principais p, b, t, k, m, n, l, r; s, d, w, h, y e G só em poucas palavras, nomes e interjeições.
- **Sílabas:** abertas (consoante + vogal). Nada de encontros consonantais, fora interjeições (`brr`, `arrgh`, `bleh`).
- **Tônica:** na penúltima sílaba (ti-KE-la, MA-bo).
- **Por que soa bem:** muita vogal, muito m/n/l, palavras de 1 a 3 sílabas e repetição.
- **Um sentido por palavra.** Verbo e substantivo da mesma ideia dividem a palavra (`muni` é comer e comida); `mi` e `ni` antes de um nome indicam posse; palavras juntas somam os sentidos (`toka paki`, chutar).
- **Sufixos:** `-lu` pequeno ou querido (`mabolu`, `bibilu`); `-ta` grande ou forte (`mabota`).
- **Repetir** intensifica (`lomi lomi`, `mo mo`). `ka` antes nega. `ke` no fim pergunta. `nu` no fim dá ênfase. `ru` é "e".
- **Ordem:** quem, o quê, ação (`Mi ti mabo kopa`), com folga: a melodia vale mais que a gramática.
- **Para o ElevenLabs:** a voz pode puxar para o inglês (`me`, `no`, `to`). Teste 10 falas antes do lote; se sair torto, escreva a sílaba com hífen.
"""


def table(lines: list[Line], esc=lambda s: s) -> dict[str, list[Line]]:
    """Group lines by title, keeping file order."""
    out: dict[str, list[Line]] = {}
    for l in lines:
        out.setdefault(l.title, []).append(l)
    return out


def markdown(lines: list[Line], lexicon: dict[str, tuple[str, str]]) -> str:
    """Render the whole document as Markdown; intention rows show the game's thought icon."""
    md = [INTRO, f"## Mini dicionário ({len(lexicon)} palavras)\n\nOrigem: ✔ já está nas falas aprovadas, + nova.\n\n| palavra | sentido | origem |\n|---|---|---|"]
    md += [f"| `{w}` | {m} | {'✔' if o == 'h' else '+'} |" for w, (m, o) in lexicon.items()]
    for kind, title in (("emotion", "Falas por emoção (as 45 caras)"), ("intent", "Falas de intenção e interação")):
        md.append(f"\n## {title}")
        for name, group in table([l for l in lines if l.kind == kind]).items():
            md.append(f"\n### {name} · `{group[0].key}` · tag `[{group[0].tag}]`\n\n| {'ícone | ' if kind == 'intent' else ''}intenção | pensamento | fala |\n|{'---|' * (4 if kind == 'intent' else 3)}")
            for l in group:
                icon = f"<img src=\"../../../assets/icons/thought/{l.icon}.svg\" width=\"28\" alt=\"{l.icon}\"> | " if l.icon else ""
                md.append(f"| {icon}{l.intent} | {l.pt} | {l.speech} |")
    md.append(f"""
## Custo estimado no ElevenLabs

Modelo `eleven_v4`, voz Ozzy (a aprovada). {len(lines)} falas, {sum(len(l.prompt) for l in lines):,} caracteres com as tags. Taxa conferida em 2026-12-28 com `estimate_only` (sem gerar): 0,5 crédito por caractere, já com 50% de desconto do conector; sem o desconto, dobre.

| cenário | créditos | US$ aprox. | % do saldo |
|---|---|---|---|""")
    md += [f"| {n} | {c:,.0f} | {c * USD_PER_CREDIT:.2f} | {100 * c / BALANCE:.0f}% |" for n, _, c in cost(lines)]
    md.append(f"""
Saldo lido em 2026-12-28: {BALANCE:,} de 31.037 créditos (renova em 2027-01-23). O valor em US$ usa o preço por crédito que o próprio `estimate_only` devolveu.

Premissas e limites:
- Refazer uma fala custa de novo; não há semente no v4.
- Falas muito curtas saem instáveis, por isso 3 tomadas nelas.
- O desconto de 50% não tem fim anunciado, mas pode acabar.
- Não inclui as ondas 2 e 3 de sons já listadas (PR 287); os resmungos daquela lista se sobrepõem em parte a estas falas.
- Sugestão: gerar primeiro um piloto de 10 falas (cerca de 320 créditos com 2 tomadas) e ouvir antes do lote.

## Ícones

Usam os de `assets/icons/thought/`. Sacudir, cheirar e lamber não têm ícone próprio: aqui usam `tap`, `find_out` e `eat`.
""")
    return "\n".join(md)


def page(lines: list[Line], lexicon: dict[str, tuple[str, str]]) -> str:
    """Self-contained HTML copy for phone reading, with the SVG icons embedded."""
    e = html.escape
    def icon(name: str) -> str:
        return re.sub(r"<\?xml.*?\?>", "", (ICONS / f"{name}.svg").read_text(encoding="utf-8")).replace("<svg", "<svg class=i", 1) if name else ""
    rows = lambda group: "".join(f"<div class=c>{icon(l.icon)}<div><b>{e(l.pt)}</b><br><i>{e(l.speech)}</i><br><small>{e(l.intent)}</small></div></div>" for l in group)
    body = "".join(f"<details><summary>{e(n)} ({len(g)})</summary>{rows(g)}</details>" for n, g in table(lines).items())
    words_ = "".join(f"<div class=c><div><b>{e(w)}</b> {e(m)}</div></div>" for w, (m, _) in lexicon.items())
    prices = "".join(f"<div class=c><div>{e(n)}: <b>{c:,.0f} créditos</b> (US$ {c * USD_PER_CREDIT:.2f})</div></div>" for n, _, c in cost(lines))
    return ("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Falas do Wilson</title>"
            "<style>body{font:16px system-ui;margin:12px;background:#fffdf7;color:#2b2320}.c{display:flex;gap:10px;padding:8px 0;border-top:1px solid #ddd}"
            ".i{width:36px;height:36px;flex:none}summary{font-weight:700;padding:10px 0}</style>"
            f"<h2>Falas do Wilson ({len(lines)})</h2><p>Proposta. Nenhum áudio gerado.</p>{body}<details><summary>Dicionário ({len(lexicon)})</summary>{words_}</details>"
            f"<details open><summary>Custo estimado</summary>{prices}<p>Saldo: {BALANCE:,} créditos.</p></details>")


def main() -> None:
    """Load, check, and write the outputs; stop if any check fails."""
    lexicon = {r.split("|")[0]: tuple(r.split("|")[1:3]) for r in (HERE / "lexico.txt").read_text(encoding="utf-8").splitlines() if r and r[0] != "#"}
    lines = load("falas.txt", "emotion") + load("intencoes.txt", "intent")
    # One meaning per word: a gloss lists no alternatives and no two words share it.
    meanings = [m for m, _ in lexicon.values()]
    problems = [f"two meanings: {w} = {m}" for w, (m, _) in lexicon.items() if set(",;/") & set(m) or meanings.count(m) > 1]
    problems += check(lines, lexicon) + [f"missing icon {l.icon}" for l in lines if l.icon and not (ICONS / f"{l.icon}.svg").exists()]
    if problems:
        sys.exit("\n".join(problems))
    # Step 6: ids follow the group, numbered in file order.
    seen: dict[str, int] = {}
    items = []
    for l in lines:
        seen[l.key] = seen.get(l.key, 0) + 1
        items.append({"id": f"line_{l.key}_{seen[l.key]:02d}", "face" if l.kind == "emotion" else "interaction": l.key,
                      "intent": l.intent, "pt": l.pt, "prompt": l.prompt, "icon": l.icon or None})
    (HERE / "falas.json").write_text(json.dumps({**VOICE, "generated": False, "lines": items}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    (HERE / "README.md").write_text(markdown(lines, lexicon), encoding="utf-8")
    if sys.argv[1:]:
        Path(sys.argv[1]).write_text(page(lines, lexicon), encoding="utf-8")
    print(f"{len(lines)} lines, {sum(len(l.prompt) for l in lines)} chars, {len({l.key for l in lines if l.kind == 'emotion'})} faces")
    for name, chars, credits in cost(lines):
        print(f"{name}: {credits:,.0f} credits")


if __name__ == "__main__":
    main()
