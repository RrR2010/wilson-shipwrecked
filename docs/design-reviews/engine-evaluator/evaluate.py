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
P, R, SHOW = (load(HERE / f"{f}.json") for f in ("params", "rules", "presentation"))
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


def thing(spec, state=None, tasting=False):
    """A kind from the content, or {'traits': {...}, 'cues': {...}}. Returns numbers (truth) and cues (what he can see)."""
    if not spec: return {}, {}
    if isinstance(spec, dict):
        n, cues = dict(spec.get("traits", {})), dict(spec.get("cues", {}))
    else:
        if spec not in KINDS: raise ValueError(f"unknown kind '{spec}'")
        e, n, cues = KINDS[spec], {}, {"kind": spec}
        parts = e.get("parts") or [None]
        part = parts[0]
        if tasting and part and not R["extra_traits"].get(spec, {}).get("closed"):  # the part his mouth meets
            part = next((q for q in parts if MATS[q["material"]].get("food")), part)
        n["size"] = SIZE[part["size"]] if part else 1.0  # room to sit; never a cue
        n["weight"] = 1.0  # things with no parts are places or animals; extra_traits says otherwise
        if part:
            f, m = FORMS[part["form"]], MATS[part["material"]]
            n.update({k: v for k, v in {**f, **m}.items() if isinstance(v, (int, float)) and not isinstance(v, bool)})
            n["weight"] = SIZE[part["size"]] * (0.5 + 0.5 * m["density"])
            n["metal"] = float(part["material"] in ("iron", "brass"))
            n["rings"] = float(n["metal"] and f["cavity"] > .3)
            n["brittle"] = (1 - m["toughness"]) * float(m["breaks"] == "shatters")
            n["sways"] = float(part["form"] == "trunk" and len(parts) > 1)
            cues["material"] = part["material"].replace("green_", "")
        b = e.get("base_properties", {})
        n.update({k: v for k, v in b.items() if isinstance(v, (int, float)) and not isinstance(v, bool)})
        if "colour" in b: cues["colour"] = b["colour"] + " colour"
        n.update(R["extra_traits"].get(spec, {}))
        if n.get("satiety"): n.setdefault("edible_look", .7)
        if n.get("hydration_relief"): n.setdefault("liquid", .6)
        if tasting and n.get("satiety") and part and not MATS[part["material"]].get("food"): cues.pop("material")  # mussels, not their rock
    for s, v in (state or {}).items():
        n[s] = v
        if v > .4: cues["state:" + s] = s
    n["sharp"] = max(n.get("edge", 0), n.get("point", 0)) * n.get("hardness", 0)
    n["slippery"] = n.get("wet", 0) * max(n.get("flatness", 0), n.get("thinness", 0))
    n["spreads"] = n.get("thinness", 0) * float(n.get("hardness", 1) < .3 and n.get("weight", 0) > .3 and n.get("flatness", 0) > .3)
    n["inner"] = max(n.get("inner_water", 0), n.get("inner_food", 0))
    n["liftable"] = float(n.get("weight", .3) <= .65)
    n["soft"] = float(n.get("hardness", 1) < .45)
    if n.get("rotten", 0) > .4: n["flavour"] = 0
    # shape as he sees it, in words the rules also use; never the internal form or the size code
    for word, on in (("sharp", n["sharp"] > .5), ("round", n.get("roll", 0) > .4), ("hollow", n.get("cavity", 0) > .5 and n.get("roll", 0) < .4), ("flat", n.get("flatness", 0) > .5), ("thin", n.get("thinness", 0) > .9)):
        if on: cues["shape"] = word; break
    return n, cues


RARE = {}  # a common colour or material says less than a rare one


def rarity(cue):
    if not RARE:
        for k in KINDS:
            for c in set(thing(k)[1].values()): RARE[c] = RARE.get(c, 0) + 1
    return RARE.get(cue, 1) ** -.25


ITS_LOOK = "how it looks"  # the guess he starts with is one more cue, so mistakes correct it too


class Mind:
    """lines[effect][cue] = [weight, firm]. Starts with 'knows' and, where he knows nothing, with what the act seems to promise."""
    def __init__(self, knows, cues, act, sc):
        self.lines = {}
        a = R["acts"].get(act, {}); looks = looks_fit(a, sc)
        for eff, v in [("gives:" + x, h * looks) for x, h in hopes(a, sc).items() if not a.get("light")] + [(g, h * looks) for g, h in a.get("guesses", {}).items()] \
                + ([("hurts", .4 * sc["t.sharp"])] if a.get("group") in ("hit", "posture") and sc.get("t.sharp", 0) > .5 else []):
            if v > 0 and canon(eff, act) not in {canon(k, act) for k in knows or {}}: self.lines[canon(eff, act)] = {ITS_LOOK: [v, .2]}
        for eff, v in (knows or {}).items():
            eff = canon(eff, act)
            w, firm, cue = (v, .5, None) if not isinstance(v, dict) else (v["expect"], v.get("firm", .5), v.get("cue"))
            self.lines[eff] = {cue or next(iter(cues.values()), "act"): [w, firm]}

    def expect(self, eff, present):
        lo = -1 if eff == "pleases" else 0
        return clamp(sum(w for c, (w, _) in self.lines.get(eff, {}).items() if c in present), lo, 1)


def canon(eff, act):
    """Eating gives food by easing hunger: one effect, one name."""
    return {"eat": {"gives:food": "feels:hunger"}, "drink": {"gives:water": "feels:thirst"}, "sit": {"gives:rest": "feels:energy"}}.get(act, {}).get(eff, eff)


def looks_fit(a, sc):
    ramp = lambda k, lh: clamp((sc.get(k, 0) - lh[0]) / (lh[1] - lh[0]))
    if a.get("looks_any"): return max(ramp(k, v) for k, v in a["looks_any"].items())
    out = 1.0 if a.get("looks") else .3
    for k, v in a.get("looks", {}).items(): out *= ramp(k, v)
    return out


def hopes(a, sc):
    return {x: h for x, h in a.get("hopes", {}).items() if x not in a.get("hope_if", {}) or all(sc.get(k, 0) > .1 for k in a["hope_if"][x].split("+"))}


def why_cannot(act, case, sc, m):
    """What is physically or by skill out of reach. The same test guards the offer and the act."""
    a = R["acts"][act]
    if not case.get("target") and not a.get("no_target"): return "nothing there"
    if "tool" in a.get("needs", []) and not case.get("tool"): return "nothing in hand"
    if case.get("target"):
        if sc.get("t.animal") and not a.get("animals"): return "it is an animal"
        if sc.get("t.pool") and not a.get("pools"): return "it is water"
        if "liftable" in a.get("needs", []) and not sc["t.liftable"]: return "too heavy"
        if a.get("takes") and not any(sc.get(k, 0) > .1 for k in a["takes"]): return a["cannot"]
    if "legs" in a.get("needs", []) and m["legs_hurt"] > .5: return "leg hurts"
    if act in case.get("cannot", []): return "does not know how"


def felt_state(case, now=None):
    m = now or {**MODS, **case.get("mods", {})}
    p = {n: clamp(m[n]) ** P["need_curve"] for n in ("hunger", "thirst", "energy")}
    calm = 1.0
    for v in p.values(): calm *= 1 - P["distress_per_need"] * v
    m["distress"] = 1 - calm
    p.update(rest=max(p["energy"], clamp(m["fatigue"]) ** P["need_curve"]), boredom=clamp(m["boredom"]) ** P["need_curve"] * calm, heat=clamp(2 * m["hot"] - 1))
    m["heat"] = p["heat"]
    return m, p


def gain(channel, m, **extra):
    v = {**m, "attention": 2 * m["attention"] - 1, **extra}
    return clamp(math.exp(sum(a * v.get(k, 0) for k, a in P["gain"][channel].items())), *P["gain_limits"])


def worth(x, case, p):
    base = p[P["worth"][x]] if x in P["worth"] else case.get("useful", {}).get(x, .15)
    return 1 - (1 - base) * (1 - (P["want_lifts"] if case.get("want") == x else 0))


def value(v, scope):
    if isinstance(v, dict):
        out = v["base"]
        for k in v.get("times", []): out *= scope.get(k, 0)
        for k, w in v.get("plus", {}).items(): out += w * scope.get(k, 0)
        return out
    return v


def scope_of(case, m):
    t, cues = thing(case.get("target"), case.get("state"), case.get("act") in ("eat", "lick"))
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
        why_not = why_cannot(act, case, sc, m)
        if why_not: cannot.append((act, why_not)); continue
        looks = looks_fit(a, sc) if case.get("target") else .3
        looks = looks ** (1 - .5 * d) if looks else 0.0
        known = case.get("knows_acts", {}).get(act, {})
        tried = act in case.get("knows_acts", {}) and not known.get("new")
        promises = hopes(a, sc)
        guess = lambda x, h: h * looks * (q["guess_after_trying"] if tried else 1)
        hope = sum((known["gives:" + x] if "gives:" + x in known else guess(x, h)) * worth(x, case, p) for x, h in promises.items())
        hope += sum(v * worth(e[6:], case, p) for e, v in known.items() if e.startswith("gives:") and e[6:] not in promises)
        useful = max([worth(x, case, p) for x in promises] or [0])  # need narrows curiosity to what may serve it
        parts = {"need or want": q["need"] * hope,
                 "curiosity": 0 if tried else q["curiosity"] * looks * (.5 + .5 * m["attention"]) * (1 - d * (1 - useful)) * (1 + .3 * m["mood"]) * (1 - .4 * m["dark"]) * (1 - clamp(hope)),
                 "whim": 0 if a.get("no_whim") else q["whim"] * m["boredom"] * (1 - looks) * (1 - d) ** 2 * (1 + .5 * m["mood"]),
                 "habit": q["habit"] * case.get("habits", {}).get(act, 0),
                 "taste for it": .3 * known.get("pleases", 0)}
        dread = max(q["dread_hurt"] * known.get("hurts", 0), q["dread_sick"] * known.get("sickens", 0)) * (1 - .7 * d)
        v = clamp((sum(parts.values()) - dread) * (1 - a.get("tires", 0) * m["fatigue"] ** 2))
        if any(p.get(P["worth"].get(x), 0) >= .64 for x in promises): v = max(v, q["last_resort"])  # harm never rules out relief of a great need
        out.append({"act": act, "looks_fit": round(looks, 2), "occurs": round(v, 2), "because": max(parts, key=parts.get), "held_back": round(dread, 2)})
    out.sort(key=lambda o: (-o["occurs"], o["act"]))
    return {"comes_to_mind": [o for o in out if o["occurs"] >= q["show_from"]][:q["at_most"]],
            "possible_but_does_not_occur": [o["act"] for o in out if o["occurs"] < q["show_from"]] + [o["act"] for o in [x for x in out if x["occurs"] >= q["show_from"]][q["at_most"]:]],
            "cannot": dict(cannot)}


# ---- Stage 1: the World ----
def act_of(case):
    return case.get("act") or "@" + case["occurrence"]


def luck(case, *key):
    """Keyed by the crossing, not by the case id or his state: two cases of a pair meet the same luck."""
    return draw(case.get("seed", 1), act_of(case), json.dumps([case.get(k) for k in ("target", "tool", "state")], sort_keys=True), *key)


def world(case, m, sc, n):
    act = act_of(case)
    if not act.startswith("@") and act not in R["acts"]: raise ValueError(f"unknown act '{act}'")
    if not act.startswith("@"):
        reason = why_cannot(act, case, sc, m)
        if reason: return act, None, reason
    by_group, came, chances = {}, [], {}
    for r in R["rules"]:
        if fits(r, act, sc): by_group.setdefault(r["group"], []).append(r)
    if act.startswith("@") and not by_group: raise ValueError(f"unknown occurrence '{act}'")
    force = case.get("force", {})
    for g, rules in by_group.items():
        roll, left = luck(case, n, g), 1.0
        for r in rules:
            c = value(r.get("chance", 1.0), sc)
            if r.get("skill") or r.get("rare") or r.get("mishap"):
                k = sum(v * m[x] for x, v in P["chance"].items())
                c *= math.exp(k if r.get("skill") else -k)
            spared = r.get("costly") and max(m["hunger"], m["thirst"]) > P["rare_cost_need_limit"]  # then it simply does not break this time
            c = clamp(c); chances[r["id"]] = round(c * left, 3)
            if r["id"] in force: hit = force[r["id"]]
            elif any(x["id"] in force and force[x["id"]] for x in rules): hit = False
            else: hit = roll < c * left; roll -= c * left
            left *= 1 - c
            if hit:
                if not spared or r["id"] in force: came.append(r)
                break
    return act, came, chances


# ---- Stages 2 to 7: him ----
def live(case, mind, m, p, sc, cues, n):
    act, came, chances = world(case, m, sc, n)
    if came is None: return {"n": n + 1, "cannot": chances}
    m = {**m, "liking": mind.expect("pleases", set(cues.values()) | {act})}
    present = set(cues.values()) | {act, ITS_LOOK}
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
            s = add("startles", k, body[k] * S[k], -1); feats["threat"] = max(feats["threat"], (body[k] * s if k == "startle" else .3 * s)); feats["violation"] = max(feats["violation"], min(1, 2 * body[k]))
            if k == "throw_down": feats["fall"] = 1
    if body.get("soothe"): add("feels:soothed", "soothe", body["soothe"] * S["soothe"], 1)
    for k, v in body.items():
        if k.startswith("relief."): add("feels:" + k[7:], "relief", v * S["relief"] * (P["relevance"][0] + P["relevance"][1] * p["rest" if k == "relief.energy" else k[7:]]), 1)
    for x in dict.fromkeys(gives): add("gives:" + x, "gives", S["gives"] * rel(x) / (1 if x == case.get("want") or len(gives) == 1 else 1.5), 1)
    for x in dict.fromkeys(loses):
        effects.add("loses:" + x); s = surprise["loses:" + x] = clamp((1 - mind.expect("loses:" + x, present)) * gain("surprise", m))
        bad.append((S["loses"] * rel(x) / len(loses), F["loses"], s)); feats["loss"] = 1
    promised = {canon("gives:" + x, act) for x in hopes(R["acts"].get(act, {}), sc) if not R["acts"][act].get("light")}  # a lick or a sniff is not an attempt
    done = [surprise[e] for e in promised if e in effects]
    if done: good.append((S["mastery"], F["mastery"], max(done)))  # it worked: fades once he is sure
    missed = {e: mind.expect(e, present) for e in mind.lines if e not in effects and e != "pleases" and mind.expect(e, present) > 0}
    want = case.get("want")
    if want:
        goal = canon("gives:" + want, act)
        if goal in effects: feats["goal"] = 1; good.append((S["goal"], F["goal"], surprise[goal]))
        elif goal in promised or goal in missed:  # he tried for it and it did not come
            feats["blocked"] = max(P["blocked_at_least"], missed.get(goal, 0)); bad.append((S["blocked"] * feats["blocked"], 1, 1))
    gg, gb = gain("good", m), gain("bad", m)
    shown = lambda L, g: sat(g * sum(x * (f + (1 - f) * s) for x, f, s in L))
    raw = lambda L, g: sat(g * sum(x for x, _, _ in L))
    good_shown, bad_shown = shown(good, gg), shown(bad, gb)
    v_raw = raw(good, gg) - raw(bad, gb)
    hoped_miss = max([v for e, v in missed.items() if e.startswith(("gives", "feels"))] or [0])
    s_all = max([*surprise.values(), *missed.values()] or [0])
    f = {**m, **feats, "good": good_shown, "bad": bad_shown, "eased": good_shown if feats["goal"] or any(k.startswith("relief.") for k in body) or any(p.get(P["worth"].get(x), 0) > .5 for x in gives) else 0, "agent": P["agent"].get(agent, P["agent"]["unknown"]),
         "novel": max([v for e, v in surprise.items() if e.startswith(("gives", "startles", "tastes"))] or [0]), "violation": feats["violation"] * s_all, "fall": feats["fall"], "missed": hoped_miss if hoped_miss >= .6 else 0}
    emo = {k: clamp(f[e["of"]] * f.get(e.get("times"), 1) * (e["base"] + sum(c * f[x] for x, c in e.items() if x not in ("of", "base", "times")))) for k, e in P["emotion"].items()}
    v_raw = clamp(v_raw + P["laugh_softens"] * emo["amusement"], -1, 1)  # what made him laugh is held against nobody
    emo = {k: round(v, 2) for k, v in sorted(emo.items(), key=lambda kv: -kv[1]) if v >= .1}
    top = max(emo.values() or [0]); arousal = 1 - (1 - good_shown) * (1 - bad_shown) * (1 - .4 * s_all)
    v_shown = clamp(good_shown - bad_shown + P["laugh_softens"] * emo.get("amusement", 0), -1, 1)
    mood_change = P["learn"]["mood_step"] * v_shown * (1 - max(0, m["mood"] * (1 if v_shown > 0 else -1)))  # what he feels, and less the further he already is
    M = gain("memory", m, arousal=arousal - P["arousal_centre"])
    # memory: one shared error per effect, spread over the cues that caught his attention
    q, learned = P["learn"], {}
    nc = q["cues_narrow"] if arousal >= q["narrow_at"] else q["cues"]
    typed = {"act": act, **cues, "look": ITS_LOOK}
    event = act.startswith("@")
    wanted = {**{e: 1.0 for e in effects}, **{e: 0.0 for e in missed}}
    if effects: wanted["pleases"] = v_raw
    before_like = mind.expect("pleases", present)
    for eff, came_v in sorted(wanted.items()):
        line, table = mind.lines.setdefault(eff, {}), P["salience"]["gives" if eff.startswith("loses") else eff.split(":")[0]]
        err = came_v - mind.expect(eff, present)
        def sal(kind, cue):
            base = table.get(kind.split(":")[0], .2) * (rarity(cue) if kind in ("colour", "material", "shape") else 1)
            if event and kind == "act": base = 3.0            # the event itself is the first suspect
            elif event and agent == "nature" and kind not in ("just_did", "weather", "source"): base *= .2
            return max(.01, base) ** ((1 - .8 * m["superstition"]) * (1.5 if nc < q["cues"] else 1)) * (1 + 2 * abs(line.get(cue, [0])[0]))
        # weighted draw without replacement, sorted by a keyed number
        ranked = [c for _, c in sorted(((luck(case, n, eff, c) ** (1 / sal(k, c)), c) for k, c in typed.items() if c != ITS_LOOK or c in line), reverse=True)]
        if eff in missed:  # those that promised it, plus one new suspect
            chosen = [c for c in ranked if c in line and line[c][0] > 0] + [c for c in ranked if c not in line and c != ITS_LOOK][:1]
        else: chosen = ranked[:nc]
        for c in chosen:
            w, firm = line.get(c, [0.0, 0.0])
            rate = min(q["rate_cap"], (q["rate"] - q["rate_firm"] * firm) * M) * (q["liking"] if eff == "pleases" else 1)
            w = clamp(w + err * rate / len(chosen), -1, 1); firm = clamp(firm + min(.9, q["firm"] * M ** q["firm_power"]) * (1 - firm))
            line[c] = [w, firm]
            learned.setdefault(eff, {})[R["labels"].get(c, c)] = {"weight": round(w, 2), "firm": round(firm, 2), "half_life_days": round(min(40, q["half_life_days"] * q["half_life_base"] ** firm), 1)}
    return {"n": n + 1, "chances": chances, "happened": [r["id"] for r in came] or ["nothing"], "on_target": target,
            "on_wilson": {k: round(v, 2) for k, v in body.items()}, "gives": gives, "loses": loses, "surprise": round(s_all, 2),
            "good": round(good_shown, 2), "bad": round(bad_shown, 2), "emotions": emo,
            "impact": "long" if top >= P["impact"]["long"] else "short" if top >= P["impact"]["short"] else "face only" if top else "none",
            "memory_strength": round(M, 2), "episode": arousal >= q["episode_at"], "learned": learned,
            "liking": [round(before_like, 2), round(mind.expect("pleases", present), 2)], "mood_change": round(mood_change, 2)}


def evaluate(case):
    m, p = felt_state(case); sc, cues = scope_of(case, m); out = {"id": case["id"], "distress": round(m["distress"], 2)}
    if case.get("offer"): out["offer"] = offers(case)
    if case.get("act") or case.get("occurrence"):
        mind, out["steps"] = Mind(case.get("knows"), cues, act_of(case), sc), []
        for n in range(case.get("repeat", 1)):
            step = live(case, mind, m, p, sc, cues, n); out["steps"].append(step)
            if "cannot" in step: break
            for k, v in step["on_wilson"].items():  # what he gained is no longer needed next time
                if k.startswith("relief."): m[k[7:]] = clamp(m[k[7:]] - v)
            if "fun" in step["gives"]: m["boredom"] = clamp(m["boredom"] - .3)
            m, p = felt_state(case, m)
    return out


def viewer(case, s, first):
    """What reaches the viewer for one step, and how long it holds him. 'first' = first try of this act on this kind."""
    sec, act = SHOW["seconds"], case.get("act")
    out, secs = {}, {"act": SHOW["acts"][act][0] if act else 0.0, "react": 0.0, "look": 0.0}
    if act: _, clip, sign, sound = SHOW["acts"][act]; out["act"] = f"gesture: {clip}; balloon: {sign}" + (f"; sound: {sound}" if sound else "")
    seen = [SHOW["results"][x] for x in s["happened"] if x in SHOW["results"]]
    if seen: out["result"] = "; ".join(seen)
    level = s["impact"]
    if s["emotions"]:
        top = next(iter(s["emotions"])); face, sign, *rest = SHOW["emotions"][top]
        out["feeling"] = f"{top} ({level}) face: {face}"
        if level != "face only":
            secs["react"] = sec[level]; i = 0 if level == "short" else 2
            out["feeling"] += f"; balloon: {sign}; gesture: {rest[i]}; voice: {rest[i + 1]}"
    if s["episode"]: out["blame"] = SHOW["blame"]
    # the look at the result: only for something new, and a stronger moment replaces it
    look = 0 if secs["react"] or "confusion" in s["emotions"] else sec["look"] * (1 if s["surprise"] >= .4 else .5) if first else sec["look"] * s["surprise"] if s["surprise"] >= .5 else 0
    if look >= .4: secs["look"] = round(look, 1); out["look"] = "looks at the result: look_closer, now"
    return out, secs


def text(case, r):
    L = [f"## {r['id']}", "case: " + json.dumps({k: v for k, v in case.items() if k != "id"}), f"distress {r['distress']}"]
    if "offer" in r:
        o = r["offer"]; L += ["comes to mind: " + "; ".join(f"{x['act']} {x['occurs']} ({x['because']}, looks fit {x['looks_fit']}" + (f", held back {x['held_back']}" if x["held_back"] else "") + ")" for x in o["comes_to_mind"]),
              "possible, does not occur to him: " + ", ".join(o["possible_but_does_not_occur"]), "cannot: " + ", ".join(f"{a} ({w})" for a, w in o["cannot"].items())]
    for s in r.get("steps", []):
        if "cannot" in s: L.append(f"[{s['n']}] he cannot: {s['cannot']}"); continue
        L += [f"[{s['n']}] happened: {', '.join(s['happened'])}   chances {s['chances']}", f"    on target: {s['on_target']}  on Wilson: {s['on_wilson']}  gives {s['gives']}  loses {s['loses']}",
              f"    surprise {s['surprise']}  good {s['good']}  bad {s['bad']}  -> {s['emotions']}  [{s['impact']}]", f"    memory x{s['memory_strength']}{'  kept as a moment' if s['episode'] else ''}"]
        L += [f"      {e}: " + "; ".join(f"{c} {v['weight']:+} (firm {v['firm']}, {v['half_life_days']} d)" for c, v in cs.items()) for e, cs in s["learned"].items()]
        show, secs = viewer(case, s, s["n"] == 1 and not case.get("knows"))
        L += [f"    viewer, {sum(secs.values()):.1f} s (act {secs['act']}, reaction {secs['react']}, look {secs['look']})"] + [f"      {k}: {v}" for k, v in show.items()]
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
            if "cannot" in s: continue
            assert all(0 <= v <= 1 for v in s["emotions"].values()) and .5 <= s["memory_strength"] <= 2 and all(-1 <= v <= 1 for v in s["liking"]) and abs(s["mood_change"]) <= .15, c
            assert all(-1 <= v["weight"] <= 1 and 0 <= v["firm"] <= 1 for cs in s["learned"].values() for v in cs.values()), c
    base = {"id": "d", "occurrence": "falls_on_head", "target": "green_coconut", "source": "coconut_palm"}
    f = lambda **m: evaluate({**base, "mods": m})["steps"][0]
    low = f(hunger=.8, thirst=.8, energy=.8)
    assert low["emotions"]["anger"] > f()["emotions"]["anger"] and low["memory_strength"] > f()["memory_strength"]
    assert f(mood=1)["bad"] < f(mood=-1)["bad"] and f(company=1)["bad"] < f()["bad"] and f(attention=1)["memory_strength"] > f(attention=0)["memory_strength"]
    # the World must not know how he feels
    for k in KINDS:
        for a in ("strike", "shake", "sit", "eat", "tap", "slam"):
            w = [[[h for h in s.get("happened", []) if "bursts" not in h and h != "nothing"] for s in evaluate({"id": str(i), "act": a, "target": k, "tool": "round_stone", "mods": v})["steps"]] for i, v in enumerate(({}, {"hunger": 1, "thirst": 1, "energy": 1, "mood": -1, "fear": 1, "boredom": 1}))]
            assert w[0] == w[1], (a, k, w)
    codes = set(FORMS) - {"net"} | set(SIZE)
    assert not {c for k in KINDS for c in thing(k)[1].values()} & (codes - set(KINDS)), "internal code shown as a cue"
    print(f"ok: {n} random cases x 6 repeats in bounds and repeatable; directions right")


if __name__ == "__main__":
    if "--check" in sys.argv: check(); sys.exit()
    for line in pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
        if not line.strip(): continue
        case = json.loads(line)
        try: r = evaluate(case)
        except (ValueError, KeyError) as e: r = {"id": case.get("id"), "error": f"{type(e).__name__}: {e}"}
        print(json.dumps(r) if "--json" in sys.argv else r["id"] + " ERROR " + r["error"] if "error" in r else text(case, r) + "\n")
