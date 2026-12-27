"""Throwaway evaluator for the interaction, experience and memory engine. Not game code.

  python evaluate.py cases.jsonl            readable text
  python evaluate.py cases.jsonl --json     one JSON result per line
  python evaluate.py --check                bounds and direction checks
Same case + same seed = same answer. See README.md for the case format.
"""
import hashlib, json, math, pathlib, sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
load = lambda p: json.loads(p.read_text(encoding="utf-8"))
P, R = load(HERE / "params.json"), load(HERE / "rules.json")
CORE = load(ROOT / "content/core_composition.json")
FORMS = {f["id"]: f["traits"] for f in CORE["forms"]}
MATS = {m["id"]: m["traits"] for m in CORE["materials"]}
KINDS = {e["id"]: e for f in ("catalogue", "first_island") for e in load(ROOT / f"content/{f}.json")["entities"]}
SIZE = {"S": 0.35, "M": 0.6, "L": 1.0}
clamp = lambda x, a=0.0, b=1.0: max(a, min(b, x))
sat = lambda x: 1 - math.exp(-P["saturation"] * max(0.0, x))
MODS = {"hunger": .2, "thirst": .2, "energy": .2, "mood": 0, "attention": .5, "fatigue": 0, "fear": 0, "skill": 0,
        "dark": 0, "company": 0, "boredom": .3, "superstition": .3, "hot": .5, "legs_hurt": 0}


def draw(*key):
    return int(hashlib.sha256("|".join(map(str, key)).encode()).hexdigest()[:12], 16) / 16 ** 12


def thing(spec, state=None):
    """A kind from the content, or {'traits': {...}, 'cues': {...}}. Returns numbers (truth) and cues (what he can see)."""
    if not spec: return {}, {}
    if isinstance(spec, dict):
        n, cues = dict(spec.get("traits", {})), dict(spec.get("cues", {}))
    else:
        if spec not in KINDS: raise ValueError(f"unknown kind '{spec}'")
        e, n, cues = KINDS[spec], {}, {"kind": spec}
        part = (e.get("parts") or [None])[0]
        if part:
            f, m = FORMS[part["form"]], MATS[part["material"]]
            n.update({k: v for k, v in {**f, **m}.items() if isinstance(v, (int, float)) and not isinstance(v, bool)})
            n["weight"] = SIZE[part["size"]] * (0.5 + 0.5 * m["density"])
            n["metal"] = float(part["material"] in ("iron", "brass"))
            n["rings"] = float(n["metal"] and f["cavity"] > .3)
            n["brittle"] = (1 - m["toughness"]) * float(m["breaks"] == "shatters")
            cues.update(form=part["form"], material=part["material"], size=part["size"])
        b = e.get("base_properties", {})
        n.update({k: v for k, v in b.items() if isinstance(v, (int, float)) and not isinstance(v, bool)})
        if "colour" in b: cues["colour"] = b["colour"]
        n.update(R["extra_traits"].get(spec, {}))
    for s, v in (state or {}).items():
        n[s] = v
        if v > .4: cues["state:" + s] = s
    n["sharp"] = max(n.get("edge", 0), n.get("point", 0)) * n.get("hardness", 0)
    n["slippery"] = n.get("wet", 0) * max(n.get("flatness", 0), n.get("thinness", 0))
    n["spreads"] = n.get("thinness", 0) * float(n.get("hardness", 1) < .3 and n.get("weight", 0) > .3)
    n["inner"] = max(n.get("inner_water", 0), n.get("inner_food", 0))
    if n.get("rotten", 0) > .4: n["flavour"] = 0
    return n, cues


class Mind:
    """lines[effect][cue] = [weight, firm]. A case may start it with 'knows'."""
    def __init__(self, knows, cues):
        self.lines = {}
        for eff, v in (knows or {}).items():
            w, firm, cue = (v, .5, None) if not isinstance(v, dict) else (v["expect"], v.get("firm", .5), v.get("cue"))
            self.lines[eff] = {cue or next(iter(cues.values()), "act"): [w, firm]}

    def expect(self, eff, present):
        lo = -1 if eff == "pleases" else 0
        return clamp(sum(w for c, (w, _) in self.lines.get(eff, {}).items() if c in present), lo, 1)


def felt_state(case):
    m = {**MODS, **case.get("mods", {})}
    p = {n: clamp(m[n]) ** P["need_curve"] for n in ("hunger", "thirst", "energy")}
    calm = 1.0
    for v in p.values(): calm *= 1 - P["distress_per_need"] * v
    m["distress"] = 1 - calm
    return m, p


def gain(channel, m, **extra):
    v = {**m, "attention": 2 * m["attention"] - 1, **extra}
    return clamp(math.exp(sum(a * v[k] for k, a in P["gain"][channel].items())), *P["gain_limits"])


def worth(x, case, p):
    base = p[P["worth"][x]] if x in P["worth"] else case.get("useful", {}).get(x, .15)
    return max(base, .8 if case.get("want") == x else 0)


def value(v, scope):
    if isinstance(v, dict):
        out = v["base"]
        for k in v["times"]: out *= scope.get(k, 0)
        return out
    return v


def scope_of(case, m):
    t, cues = thing(case.get("target"), case.get("state"))
    o, ocues = thing(case.get("tool"))
    sc = {**{"t." + k: v for k, v in t.items()}, **{"o." + k: v for k, v in o.items()},
          **{"w." + k: v for k, v in case.get("world", {}).items()}, **{"s." + k: v for k, v in m.items()}}
    if "material" in ocues: cues["tool"] = "tool " + ocues["material"]
    for k in ("source", "weather", "just_did"):
        if case.get(k): cues[k] = case[k]
    return sc, cues


def fits(rule, act, sc):
    ops = {">": lambda a, b: a > b, "<": lambda a, b: a < b}
    return act in rule["acts"] and all(ops[o](sc.get(k, 0), v) for k, o, v in rule["if"])


# ---- Stage 0: what he can do, and what occurs to him ----
def offers(case):
    m, p = felt_state(case); sc, cues = scope_of(case, m); q = P["occurs"]; d = m["distress"]
    out, cannot = [], []
    for act, a in R["acts"].items():
        if a.get("no_target") and case.get("target"): continue
        why_not = None
        for need in a.get("needs", []):
            if need == "tool" and not case.get("tool"): why_not = "nothing in hand"
            if need == "liftable" and sc.get("t.weight", .3) > .6: why_not = "too heavy"
            if need == "legs" and m["legs_hurt"] > .5: why_not = "leg hurts"
        if a.get("effort", 0) and m["fatigue"] > .9: why_not = "too tired"
        if act in case.get("cannot", []): why_not = "does not know how"
        if why_not: cannot.append((act, why_not)); continue
        looks = 1.0 if a["looks"] else .3
        for k, (lo, hi) in a["looks"].items(): looks *= clamp((sc.get(k, 0) - lo) / (hi - lo))
        looks = looks ** (1 - .5 * d) if looks else 0.0
        known = case.get("knows_acts", {}).get(act, {})
        tried = act in case.get("knows_acts", {})
        hope = sum(max(known.get("gives:" + x, 0), 0 if tried else h * looks) * worth(x, case, p) for x, h in a.get("hopes", {}).items())
        hope += sum(v * worth(e[6:], case, p) for e, v in known.items() if e.startswith("gives:") and e[6:] not in a.get("hopes", {}))
        parts = {"need or want": q["need"] * hope,
                 "curiosity": 0 if tried else q["curiosity"] * looks * (.5 + .5 * m["attention"]) * (1 - d),
                 "whim": 0 if a.get("no_whim") else q["whim"] * m["boredom"] * (1 - looks) * (1 - d) ** 2,
                 "habit": q["habit"] * case.get("habits", {}).get(act, 0),
                 "taste for it": .3 * known.get("pleases", 0)}
        dread = q["dread"] * max(known.get("hurts", 0), known.get("sickens", 0)) * (1 - .6 * d)
        v = clamp(sum(parts.values()) - dread - .3 * a.get("effort", 0) * m["fatigue"])
        out.append({"act": act, "looks_fit": round(looks, 2), "occurs": round(v, 2), "because": max(parts, key=parts.get), "held_back": round(dread, 2)})
    out.sort(key=lambda o: (-o["occurs"], o["act"]))
    return {"comes_to_mind": [o for o in out if o["occurs"] >= q["show_from"]][:q["at_most"]],
            "possible_but_does_not_occur": [o["act"] for o in out if o["occurs"] < q["show_from"]] + [o["act"] for o in [x for x in out if x["occurs"] >= q["show_from"]][q["at_most"]:]],
            "cannot": dict(cannot)}


# ---- Stage 1: the World ----
def world(case, m, sc, n):
    act = case.get("act") or "@" + case["occurrence"]
    if not act.startswith("@") and act not in R["acts"]: raise ValueError(f"unknown act '{act}'")
    by_group, came, chances = {}, [], {}
    for r in R["rules"]:
        if fits(r, act, sc): by_group.setdefault(r["group"], []).append(r)
    if act.startswith("@") and not by_group: raise ValueError(f"unknown occurrence '{act}'")
    force = case.get("force", {})
    for g, rules in by_group.items():
        roll, left = draw(case.get("seed", 1), case["id"], n, g), 1.0
        for r in rules:
            c = value(r.get("chance", 1.0), sc)
            if r.get("skill") or r.get("rare"):
                k = sum(v * m[x] for x, v in P["chance"].items())
                c *= math.exp(-k if r.get("rare") else k)
            if r.get("costly") and max(m["hunger"], m["thirst"]) > P["rare_cost_need_limit"]: c = 0
            c = clamp(c); chances[r["id"]] = round(c * left, 3)
            if r["id"] in force: hit = force[r["id"]]
            elif any(x["id"] in force and force[x["id"]] for x in rules): hit = False
            else: hit = roll < c * left; roll -= c * left
            left *= 1 - c
            if hit: came.append(r); break
    return act, came, chances


# ---- Stages 2 to 7: him ----
def live(case, mind, m, p, sc, cues, n):
    act, came, chances = world(case, m, sc, n)
    present = set(cues.values()) | {act}
    rel = lambda x: P["relevance"][0] + P["relevance"][1] * worth(x, case, p)
    S, F = P["size"], P["floor"]
    good, bad, effects, body, target, feats = [], [], set(), {}, [], {k: 0.0 for k in ("pain", "disgust", "threat", "violation", "fall", "loss", "goal", "blocked")}
    agent = None if act.startswith("@") else "self"
    gives, loses = [], []
    for r in came:
        target += r.get("target", []); gives += r.get("gives", []); loses += r.get("loses", [])
        agent = r.get("agent", agent)
        if r.get("odd") or r.get("rare"): feats["violation"] = 1
        for k, v in r.get("wilson", {}).items(): body[k] = body.get(k, 0) + value(v, sc)
    if "hurt" in body: body["hurt"] = min(body["hurt"], .20)
    inner = {"water": sc.get("t.inner_water"), "food": sc.get("t.inner_food")}
    if any(inner.values()):
        gives, loses = ([x for x in l if x not in inner or inner[x]] for l in (gives, loses))
    if "tool" in loses and not case.get("tool"): loses.remove("tool")
    surprise = {}
    def add(name, kind, size, sign):
        """Records an effect; its surprise comes from what he expected of it."""
        effects.add(name); s = surprise.setdefault(name, clamp((1 - mind.expect(name, present)) * gain("surprise", m)))
        (good if sign > 0 else bad).append((size, F[kind], s)); return s
    if body.get("hurt"):
        s = add("hurts", "hurt", body["hurt"] * S["hurt"], -1); feats["pain"] = clamp(body["hurt"] * S["hurt"] * (.35 + .65 * s) * 1.5); feats["threat"] = max(feats["threat"], feats["pain"] * s)
    if body.get("sicken"):
        s = add("sickens", "sicken", body["sicken"] * S["sicken"], -1); feats["disgust"] = body["sicken"] * S["sicken"] * (.35 + .65 * s)
    if body.get("taste"):
        v = body["taste"]; hungry = .5 + .5 * max(p["hunger"], p["thirst"]) if v > 0 else 1
        s = add("tastes:" + ("good" if v > 0 else "bad"), "taste", abs(v) * S["taste"] * hungry, v)
        if v < 0: feats["disgust"] = clamp(feats["disgust"] + abs(v) * (.35 + .65 * s))
    if body.get("wet"): add("feels:wet", "wet", S["wet"] * (.3 + .7 * abs(2 * m["hot"] - 1)), 1 if m["hot"] > .5 else -1)
    for k in ("throw_down", "startle"):
        if body.get(k):
            s = add("startles", k, body[k] * S[k], -1); feats["threat"] = max(feats["threat"], (body[k] * s if k == "startle" else .3 * s)); feats["violation"] = 1
            if k == "throw_down": feats["fall"] = 1
    if body.get("soothe"): add("feels:soothed", "soothe", body["soothe"] * S["soothe"], 1)
    for k, v in body.items():
        if k.startswith("relief."): add("feels:" + k[7:], "relief", v * S["relief"] * (P["relevance"][0] + P["relevance"][1] * p[k[7:]]), 1)
    for x in dict.fromkeys(gives): add("gives:" + x, "gives", S["gives"] * rel(x) / (1 if x == case.get("want") or len(gives) == 1 else 1.5), 1)
    for x in dict.fromkeys(loses):
        effects.add("loses:" + x); s = surprise["loses:" + x] = clamp((1 - mind.expect("loses:" + x, present)) * gain("surprise", m))
        bad.append((S["loses"] * rel(x) / len(loses), F["loses"], s)); feats["loss"] = 1
    missed = {e: mind.expect(e, present) for e in mind.lines if e not in effects and e != "pleases" and mind.expect(e, present) > 0}
    want = case.get("want")
    if want:
        got = "gives:" + want in effects or "feels:" + P["worth"].get(want, "-") in effects
        if got: feats["goal"] = 1; good.append((S["goal"], F["goal"], max(surprise.get("gives:" + want, 0), surprise.get("feels:" + P["worth"].get(want, "-"), 0))))
        elif "gives:" + want in missed: feats["blocked"] = missed["gives:" + want]; bad.append((S["blocked"] * feats["blocked"], F["blocked"], feats["blocked"]))
    gg, gb = gain("good", m), gain("bad", m)
    shown = lambda L, g: sat(g * sum(x * (f + (1 - f) * s) for x, f, s in L))
    raw = lambda L, g: sat(g * sum(x for x, _, _ in L))
    good_shown, bad_shown = shown(good, gg), shown(bad, gb)
    v_raw = raw(good, gg) - raw(bad, gb)
    hoped_miss = max([v for e, v in missed.items() if e.startswith(("gives", "feels"))] or [0])
    s_all = max([*surprise.values(), *missed.values()] or [0])
    f = {**m, **feats, "good": good_shown, "bad": bad_shown, "agent": P["agent"].get(agent, P["agent"]["unknown"]),
         "novel": s_all if effects else 0, "violation": feats["violation"] * s_all, "fall": feats["fall"], "missed": hoped_miss if hoped_miss >= .6 else 0}
    emo = {k: clamp(f[e["of"]] * (e["base"] + sum(c * f[x] for x, c in e.items() if x not in ("of", "base")))) for k, e in P["emotion"].items()}
    v_raw = clamp(v_raw + P["laugh_softens"] * emo["amusement"], -1, 1)  # what made him laugh is held against nobody
    emo = {k: round(v, 2) for k, v in sorted(emo.items(), key=lambda kv: -kv[1]) if v >= .1}
    top = max(emo.values() or [0]); arousal = 1 - (1 - good_shown) * (1 - bad_shown) * (1 - .4 * s_all)
    M = gain("memory", m, arousal=arousal - P["arousal_centre"])
    # memory: one shared error per effect, spread over the cues that caught his attention
    q, learned = P["learn"], {}
    nc = q["cues_narrow"] if arousal >= q["narrow_at"] else q["cues"]
    typed = {"act": act, **cues}
    wanted = {**{e: 1.0 for e in effects}, **{e: 0.0 for e in missed}}
    if effects: wanted["pleases"] = v_raw
    before_like = mind.expect("pleases", present)
    for eff, came_v in sorted(wanted.items()):
        line, table = mind.lines.setdefault(eff, {}), P["salience"]["gives" if eff.startswith("loses") else eff.split(":")[0]]
        err = came_v - mind.expect(eff, present)
        def sal(kind, cue):
            return max(.01, table.get(kind.split(":")[0], .2)) ** ((1 - .8 * m["superstition"]) * (1.5 if nc < q["cues"] else 1)) * (1 + 2 * abs(line.get(cue, [0])[0]))
        # weighted draw without replacement, sorted by a keyed number
        ranked = [c for _, c in sorted(((draw(case.get("seed", 1), case["id"], n, eff, c) ** (1 / sal(k, c)), c) for k, c in typed.items()), reverse=True)]
        if eff in missed:  # those that promised it, plus one new suspect
            chosen = [c for c in ranked if c in line and line[c][0] > 0] + [c for c in ranked if c not in line][:1]
        else: chosen = ranked[:nc]
        for c in chosen:
            w, firm = line.get(c, [0.0, 0.0])
            rate = min(q["rate_cap"], (q["rate"] - q["rate_firm"] * firm) * M) * (q["liking"] if eff == "pleases" else 1)
            w = clamp(w + err * rate / len(chosen), -1, 1); firm = clamp(firm + min(.9, q["firm"] * M ** q["firm_power"]) * (1 - firm))
            line[c] = [w, firm]
            learned.setdefault(eff, {})[c] = {"weight": round(w, 2), "firm": round(firm, 2), "half_life_days": round(min(40, q["half_life_days"] * q["half_life_base"] ** firm), 1)}
    return {"n": n + 1, "chances": chances, "happened": [r["id"] for r in came] or ["nothing"], "on_target": target,
            "on_wilson": {k: round(v, 2) for k, v in body.items()}, "gives": gives, "loses": loses, "surprise": round(s_all, 2),
            "good": round(good_shown, 2), "bad": round(bad_shown, 2), "emotions": emo,
            "impact": "long" if top >= P["impact"]["long"] else "short" if top >= P["impact"]["short"] else "face only" if top else "none",
            "memory_strength": round(M, 2), "episode": arousal >= q["episode_at"], "learned": learned,
            "liking": [round(before_like, 2), round(mind.expect("pleases", present), 2)], "mood_change": round(q["mood_step"] * v_raw, 2)}


def evaluate(case):
    m, p = felt_state(case); sc, cues = scope_of(case, m); out = {"id": case["id"], "distress": round(m["distress"], 2)}
    if case.get("offer"): out["offer"] = offers(case)
    if case.get("act") or case.get("occurrence"):
        mind = Mind(case.get("knows"), cues)
        out["steps"] = [live(case, mind, m, p, sc, cues, n) for n in range(case.get("repeat", 1))]
    return out


def text(case, r):
    L = [f"## {r['id']}", "case: " + json.dumps({k: v for k, v in case.items() if k != "id"}), f"distress {r['distress']}"]
    if "offer" in r:
        o = r["offer"]; L += ["comes to mind: " + "; ".join(f"{x['act']} {x['occurs']} ({x['because']}, looks fit {x['looks_fit']}" + (f", held back {x['held_back']}" if x["held_back"] else "") + ")" for x in o["comes_to_mind"]),
              "possible, does not occur to him: " + ", ".join(o["possible_but_does_not_occur"]), "cannot: " + ", ".join(f"{a} ({w})" for a, w in o["cannot"].items())]
    for s in r.get("steps", []):
        L += [f"[{s['n']}] happened: {', '.join(s['happened'])}   chances {s['chances']}", f"    on target: {s['on_target']}  on Wilson: {s['on_wilson']}  gives {s['gives']}  loses {s['loses']}",
              f"    surprise {s['surprise']}  good {s['good']}  bad {s['bad']}  -> {s['emotions']}  [{s['impact']}]", f"    memory x{s['memory_strength']}{'  kept as a moment' if s['episode'] else ''}"]
        L += [f"      {e}: " + "; ".join(f"{c} {v['weight']:+} (firm {v['firm']}, {v['half_life_days']} d)" for c, v in cs.items()) for e, cs in s["learned"].items()]
        L.append(f"    liking {s['liking'][0]} -> {s['liking'][1]}   mood {s['mood_change']:+}")
    return "\n".join(L)


def check():
    """Bounds over random states, repetition without runaway, and the direction of each modifier."""
    acts = [a for a in R["acts"]] + ["@falls_on_head", "@rain", "@thunder", "@gull_steals"]; kinds = sorted(KINDS); n = 0
    for i in range(4000):
        g = lambda k: draw("check", i, k)
        a, c = acts[int(g("a") * len(acts))], {"id": f"r{i}", "target": kinds[int(g("k") * len(kinds))], "tool": "round_stone" if g("t") > .5 else None, "repeat": 6, "offer": True,
             "state": {s: 1 for s in ("wet", "rotten", "damp") if g(s) > .7}, "mods": {k: g(k) * (2 if k == "mood" else 1) - (k == "mood") for k in MODS}}
        c.update({"occurrence": a[1:]} if a[0] == "@" else {"act": a}); r = evaluate(c); n += 1
        assert r == evaluate(c), "not deterministic"
        for s in r["steps"]:
            assert all(0 <= v <= 1 for v in s["emotions"].values()) and .5 <= s["memory_strength"] <= 2 and all(-1 <= v <= 1 for v in s["liking"]) and abs(s["mood_change"]) <= .15, c
            assert all(-1 <= v["weight"] <= 1 and 0 <= v["firm"] <= 1 for cs in s["learned"].values() for v in cs.values()), c
    base = {"id": "d", "occurrence": "falls_on_head", "target": "green_coconut", "source": "coconut_palm"}
    f = lambda **m: evaluate({**base, "mods": m})["steps"][0]
    low = f(hunger=.8, thirst=.8, energy=.8)
    assert low["emotions"]["anger"] > f()["emotions"]["anger"] and low["memory_strength"] > f()["memory_strength"]
    assert f(mood=1)["bad"] < f(mood=-1)["bad"] and f(company=1)["bad"] < f()["bad"] and f(attention=1)["memory_strength"] > f(attention=0)["memory_strength"]
    print(f"ok: {n} random cases x 6 repeats in bounds and repeatable; directions right")


if __name__ == "__main__":
    if "--check" in sys.argv: check(); sys.exit()
    for line in pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
        if not line.strip(): continue
        case = json.loads(line)
        try: r = evaluate(case)
        except (ValueError, KeyError) as e: r = {"id": case.get("id"), "error": f"{type(e).__name__}: {e}"}
        print(json.dumps(r) if "--json" in sys.argv else r["id"] + " ERROR " + r["error"] if "error" in r else text(case, r) + "\n")
