"""Throwaway: chains of steps for the engine evaluator, with a clock. Not game code.

  python sequence.py sequences.jsonl [id ...] [--seed 3]
Wilson picks each step himself from what occurs to him; needs, memory, emotion, liking and things carry over.
The chooser is a stand-in for the game's decision core. See README.md.
"""
import json, math, pathlib, sys
import evaluate as e

SEC = e.SHOW["seconds"]
ISLAND = {}


def island(o):
    if isinstance(o, dict):
        if "point" in o and "type" in o: ISLAND[o["id"]] = (o["type"], tuple(o["point"]))
        for v in o.values(): island(v)
    elif isinstance(o, list):
        for v in o: island(v)


island(e.load(e.ROOT / "content/first_island.json"))
RATE = {"hunger": .0020, "thirst": .0026, "energy": .0012, "boredom": .0035}  # a second, from content/core_needs.json
GOOD = {"thirst": "water", "hunger": "food", "energy": "rest", "boredom": "fun"}
BACK = {a: {v: k for k, v in t.items()} for a, t in {"eat": {"gives:food": "feels:hunger"}, "drink": {"gives:water": "feels:thirst"}, "sit": {"gives:rest": "feels:energy"}}.items()}
QUIET = ["looks at the sea", "looks at the sky", "admires the place"]


class Day:
    def __init__(self, scene, seed):
        self.scene, self.seed, self.t, self.i = scene, seed, 0.0, 0
        self.m = {**e.MODS, **scene.get("mods", {})}
        self.pos, self.things = tuple(scene.get("at", [0, 8])), {}
        for name in scene["things"]:
            kind, at = ISLAND[name]; self.things[name] = {"kind": kind, "at": at, "left": 2 if kind == "coconut_palm" else 3, "state": dict(scene.get("states", {}).get(name, {}))}
        self.lines, self.look_shift, self.tried, self.given = {}, {}, set(), set()
        for key, effects in scene.get("knows", {}).items():
            act, kind = key.split("|"); self.tried.add((act, kind))
            self.given |= {(act, e.canon(x, act), kind) for x in effects}
            for eff, w in effects.items(): self.lines.setdefault(act, {}).setdefault(e.canon(eff, act), {})[kind] = [w, .7]
        self.held, self.want, self.fails = None, scene.get("want"), 0
        self.last, self.last_quiet, self.last_pause, self.rows, self.spent = None, -99, -200, [], dict.fromkeys(("walk", "act", "react", "look", "quiet"), 0.0)
        self.acts, self.beats, self.whole = [], [], 0

    def pass_time(self, s, what):
        self.t += s; self.spent[what] += s
        for k, v in RATE.items(): self.m[k] = e.clamp(self.m[k] + v * s)
        self.m["fear"] *= math.exp(-s / 180); self.m["mood"] *= math.exp(-s / 300)
        self.m["fatigue"] = e.clamp(self.m["energy"] - .4)

    def mind(self, act, sc, cues):
        """His lines for this act, with the first guess from the look of this thing."""
        mind = e.Mind(None, cues, act, sc)
        mind.lines = {x: l for x, l in mind.lines.items() if (act, x, cues.get("kind")) not in self.given}  # he knows better than its look
        for eff, line in mind.lines.items():
            line[e.ITS_LOOK][0] = e.clamp(line[e.ITS_LOOK][0] + self.look_shift.get((act, eff), 0), -1, 1)
        for eff, line in self.lines.get(act, {}).items():
            mind.lines.setdefault(eff, {}).update({c: list(v) for c, v in line.items()})
        return mind

    def case(self, act, name):
        th = self.things.get(name, {})
        c = {"id": "s", "seed": self.seed, "mods": self.m, "target": th.get("kind"), "state": {**th.get("state", {}), **({"hanging": 0} if th.get("kind") == "coconut_palm" and not th["left"] else {})}}
        tool = self.held or self.nearest_tool(name)
        if tool in self.things and tool != name: c["tool"] = self.things[tool]["kind"]
        if act: c["act"] = act
        if self.want: c["want"] = self.want
        return c, tool

    def nearest_tool(self, but):
        near = [(math.dist(self.pos, t["at"]), n) for n, t in self.things.items() if t["kind"] in ("round_stone", "sharp_flint") and n != but]
        return min(near)[1] if near else None

    def options(self):
        out = []
        for name in [*self.things, None]:
            c, tool = self.case(None, name); kind = c["target"]; sc, cues = e.scope_of(c, e.felt_state(c)[0]); known = {}
            for act in sorted(set(self.lines) | {a for a, k in self.tried if k == kind}):
                mind = self.mind(act, sc, cues); present = set(cues.values()) | {act, e.ITS_LOOK}
                known[act] = {BACK.get(act, {}).get(x, x): mind.expect(x, present) for x in mind.lines}
                if (act, kind) not in self.tried: known[act]["new"] = 1
            c["knows_acts"] = known
            for o in e.offers(c)["comes_to_mind"]:
                need = {"eat": "hunger", "drink": "thirst"}.get(o["act"])
                if need and self.m[need] < .15 and (o["act"], kind) in self.tried: continue  # satisfied_at, content/core_needs.json
                way = [self.things[tool]["at"]] if "tool" in e.R["acts"][o["act"]].get("needs", []) and tool != self.held else []
                far = sum(math.dist(a, b) for a, b in zip([self.pos, *way], [*way, self.things[name]["at"]])) if name else 0
                v = o["occurs"] * math.exp(-far / 60) * (1.15 if name and name == self.last else 1) * .5 ** sum(a == (o["act"], kind) for a in self.acts[-4:-1])
                out.append((v, o["act"], name, tool if way else None, far, o["because"]))
        calm = 1 - e.felt_state({"mods": self.m})[0]["distress"]
        out.append(((.12 + .15 * calm) * (.2 if self.t - self.last_quiet < 60 else 1), "quiet", None, None, 0, "nothing presses"))
        return sorted(out, key=lambda o: (-o[0], o[1], o[2] or ""))[:6]

    def choose(self):
        o = [x for x in self.options() if x[0] >= .05] or [(.05, "quiet", None, None, 0, "nothing comes to mind")]
        roll = e.draw(self.seed, "choice", self.i) * sum(x[0] ** 2 for x in o)
        for x in o:
            roll -= x[0] ** 2
            if roll <= 0: return x
        return o[-1]

    def row(self, start, what, show=(), result=""):
        self.rows.append(f"{int(start) // 60:02d}:{int(start) % 60:02d}  {what}" + (f"\n         -> {result}" if result else "") + "".join(f"\n         {k}: {v}" for k, v in dict(show).items()))

    def feel(self, act, name, case):
        """One step of the engine, then what carries over."""
        m, p = e.felt_state(case); sc, cues = e.scope_of(case, m); mind = self.mind(act, sc, cues)
        pressing = max(GOOD, key=lambda k: self.m[k])
        if not case.get("want") and self.m[pressing] >= .5: case["want"] = GOOD[pressing]
        seeds = {x: l[e.ITS_LOOK][0] for x, l in mind.lines.items() if e.ITS_LOOK in l}
        s = e.live(case, mind, m, p, sc, cues, self.i)
        if "cannot" in s: return s, {}, {"act": 1.0, "react": 0.0, "look": 0.0}
        for eff, line in mind.lines.items():
            if eff in seeds: self.look_shift[act, eff] = self.look_shift.get((act, eff), 0) + line[e.ITS_LOOK][0] - seeds[eff]
            self.lines.setdefault(act, {})[eff] = {c: v for c, v in line.items() if c != e.ITS_LOOK}
        first = (act, case.get("target")) not in self.tried; self.tried.add((act, case.get("target")))
        for k, v in s["on_wilson"].items():
            if k.startswith("relief."): self.m[k[7:]] = e.clamp(self.m[k[7:]] - v)
        self.m["boredom"] = e.clamp(self.m["boredom"] - (.3 if "fun" in s["gives"] else 0) - .2 * s["surprise"])
        self.m["mood"] = e.clamp(self.m["mood"] + s["mood_change"], -1, 1)
        self.m["fear"] = max(self.m["fear"], .6 * s["emotions"].get("fear", 0))
        self.m["energy"] = e.clamp(self.m["energy"] + .02 * e.R["acts"].get(act, {}).get("tires", 0))
        if s["impact"] in ("short", "long"): self.beats.append(self.t)
        show, secs = e.viewer(case, s, first)
        if secs["react"] and "missing" not in show["feeling"] and "like" not in show["feeling"]: self.whole += 1
        return s, show, secs

    def change(self, act, name, tool, s):
        """What the step did to the things of the scene."""
        th = self.things.get(name); came = s["happened"]
        if not th: return
        def new(kind, n=1):
            for _ in range(n): self.things[f"{kind}_new{len(self.things)}_{self.i}"] = {"kind": kind, "at": (th["at"][0] + .6, th["at"][1] + .4), "left": 3, "state": {}}
        if "fruit_drops" in came: th["left"] -= 1; new("green_coconut")
        if any(x.startswith("shell_splits") for x in came): new("coconut_half" if th["kind"] == "green_coconut" else "dry_coconut_half", 2)
        if any(x.startswith(("shell_", "brittle")) for x in came): del self.things[name]
        elif act == "drink" and th["kind"] == "coconut_half": th["kind"] = "drained_half"
        elif act == "eat" and "eating_feeds" in came:
            th["left"] -= 3 if "half" in th["kind"] or "heart" in th["kind"] else 1
            if th["left"] <= 0: del self.things[name]
        elif {"rolls_off", "small_thing_flies", "animal_runs"} & set(came): th["at"] = (th["at"][0] + 4, th["at"][1] + 2)
        if "tool_shatters" in came and tool in self.things: del self.things[tool]; self.held = None

    def step(self):
        self.i += 1; start = self.t
        for ev in self.scene.get("events", []):
            if not ev.get("done") and self.t >= ev["at"]:
                ev["done"] = 1; act = "@" + ev["occurrence"]; case = {**self.case(None, None)[0], **{k: v for k, v in ev.items() if k not in ("at", "done")}}; case.pop("tool", None)
                s, show, secs = self.feel(act, None, case); self.pass_time(secs["react"], "react"); self.pass_time(secs["look"], "look")
                return self.row(start, f"EVENT {ev['occurrence']} ({secs['react'] + secs['look']:.1f} s)", show, self.told(s))
        v, act, name, tool, far, why = self.choose()
        if act == "quiet":
            long = self.t - self.last_pause >= 240 and max(self.m[k] for k in ("hunger", "thirst", "energy")) < .45
            s = SEC["pause" if long else "quiet"]; self.pass_time(s, "quiet"); self.m["boredom"] = e.clamp(self.m["boredom"] - .05); self.last_quiet = self.t
            if long: self.last_pause = self.t
            self.acts.append(("quiet", None)); self.last = None
            return self.row(start, f"{QUIET[self.i % 3]} ({s:.0f} s)" + (" thinking, with thoughts in the balloon: designed, missing" if long else " gesture and face, now"))
        kind = self.things[name]["kind"] if name else None
        hurry = max(self.m["hunger"], self.m["thirst"]) >= .65 or self.m["fear"] >= .3
        walk = max(0, far - 1) / SEC["run" if hurry else "walk"]
        if name != self.last or not name: self.pass_time(SEC["notice"], "look")
        self.pass_time(walk, "walk")
        if tool: self.pass_time(SEC["take"], "act"); self.held = tool
        case, _ = self.case(act, name); s, show, secs = self.feel(act, name, case)
        for k in secs: self.pass_time(secs[k], k)
        if name: self.pos = self.things[name]["at"]
        if "cannot" not in s: self.change(act, name, self.held, s)
        else: s = {"happened": ["cannot: " + str(s["cannot"])], "emotions": {}, "gives": []}
        wanted = case.get("want")
        if wanted:
            got = wanted in s["gives"] or e.canon("gives:" + wanted, act).replace("feels:", "relief.") in s.get("on_wilson", {})
            self.fails = 0 if got else self.fails + 1
            if got and self.want and act in ("eat", "drink", "sit", "dance", "kick"): self.want = None
        self.last = name if name in self.things else None; self.acts.append((act, kind))
        parts = ([f"fetches {self.things[tool]['kind'] if tool in self.things else 'a tool'}"] if tool else []) + ([f"{'runs' if hurry else 'walks'} {far:.0f} m, {walk:.0f} s"] if walk >= 1 else []) + [f"{act} {kind or ''}".strip() + f" {sum(secs.values()):.1f} s"]
        self.row(start, ", ".join(parts) + f"   [{why} {v:.2f}]", show, self.told(s))

    def told(self, s):
        need = " ".join(f"{k} {self.m[k]:.2f}" for k in ("thirst", "hunger", "energy", "boredom", "mood", "fear"))
        return f"{', '.join(s['happened'])}; feels " + (", ".join(f"{k} {v}" for k, v in list(s["emotions"].items())[:2]) or "nothing much") + f"   | {need}"

    def run(self):
        while self.t < 60 * self.scene.get("minutes", 3) and self.i < 400: self.step()
        return self

    def numbers(self):
        T, a = max(1, self.t), [x for x in self.acts if x[0] != "quiet"]
        gaps = [b - c for b, c in zip([*self.beats, self.t], [0, *self.beats])]
        run = best = 1
        for x, y in zip(self.acts, self.acts[1:]): run = run + 1 if x == y else 1; best = max(best, run)
        return {"minutes": round(T / 60, 1), "share": {k: f"{v / T:.0%}" for k, v in self.spent.items()}, "acts_per_minute": round(len(a) / T * 60, 1), "different_crossings": f"{len(set(a))} of {len(a)}",
                "same_crossing_in_a_row": best, "reactions_per_minute": round(len(self.beats) / T * 60, 1), "reactions_with_all_their_art_today": f"{self.whole} of {len(self.beats)}", "longest_time_without_a_reaction_s": round(max(gaps))}


if __name__ == "__main__":
    args = sys.argv[2:]; seed = int(args[args.index("--seed") + 1]) if "--seed" in args else None
    ids = [a for i, a in enumerate(args) if a != "--seed" and (i == 0 or args[i - 1] != "--seed")]
    for line in pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
        if not line.strip(): continue
        scene = json.loads(line)
        if ids and scene["id"] not in ids: continue
        d = Day(scene, seed or scene.get("seed", 1)).run()
        print(f"## {scene['id']}  {scene.get('about', '')}\nseed {d.seed}  start " + json.dumps(scene.get("mods", {})) + "\n" + "\n".join(d.rows) + "\nnumbers: " + json.dumps(d.numbers()) + "\n")
