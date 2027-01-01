# Decision map

The decision core asked about many states, no time passing. It reads the exact
probability of each choice; it draws nothing and tunes nothing. It is the offline
balancing tool: the game never runs it.

```
godot --headless --path . --script tools/decision_map/decision_map.gd -- [--out=temp/decision_map] [--config=res://path.json] [--layers=sweep,pair,random] [--samples=N] [--rotations=N] [--jobs=N]
```

Run `godot --headless --path . --import` once in a fresh checkout. `--jobs`
defaults to two thirds of the logical processors (on the laptop it was measured
on, more processes were slower). The output does not depend on the number of
processes.

Two optional settings of a configuration: `variant` applies one of the pack's `variants`, and
`"planned": true` values the options with the backward planner as well, as the shadow run does
(`coconut_scene_map.json` uses both; its figures are not what the live game chooses).

## Two layers

**Layer 1, per scenario** (world, history, profile, and optionally weather and
daylight): the run is bootstrapped through the common bootstrap, and the game's
candidate sources derive the options once: bindings and steps of each act, its
cues, kinds, rung and hunch chances. Expensive; kept in the process.

**Layer 2, per variation:** needs, vitality, monotony, emotions, traits and
suggestion are set, those owners are made again by the bootstrapper's own rules,
and the game's sources value the kept options and `DecisionCore` weighs them.
No formula is copied into the tool.

| varies in layer 2 | what it changes | how it is handled |
|---|---|---|
| needs | need, consequence, effort and project values; which projects are unlocked; focus and reach | values computed again; unlocked projects asked again |
| emotions | which options exist; danger, emotion values, rungs; reach | the emotion-opened options are added per variation |
| curiosity, risk, independence | curiosity, danger, suggestion values; reach | values computed again |
| vitality, monotony | effort; reach | values computed again |
| suggestion | one option's value | applied over the options |

Everything else is fixed per scenario. Weather and daylight can be swept, and
then count as part of the scenario. `decision` (the decision number, which moves
the sources' caps over different subjects) changes the option list: sweep and
pair points average `rotations` of them (`decision = -1`); each random variation
takes one, spread evenly, and its probabilities are exact for that one.

The kept results live in a `memo` on the sources, which the game never sets.
`tests/headless/decision_map_reuse_test.gd` compares points against from-scratch
evaluation (`MapRunner.reuse = false`), value for value. When a source starts
reading something new, check what the memo is keyed by and extend that test.

## Configuration

Axes, values, pairs, profiles, histories, the pack and the random seed are in
`study_map.json`. Every scenario gets the same variations; `--samples=N` (or
`random.samples`) is the number of random ones per scenario. Without a
`scenarios` list, every history is a scenario under every profile. A list may
also restrict the world:

```json
"scenarios": [
  {"id": "shore", "history": "arrived", "profile": "explorer",
   "placements": ["spring_1", "coconut_1", "gerald_1"], "weather": "rain"}
]
```

Each new world and history costs a few seconds once per process.

## Output

All tables are CSV with a header.

| file | one row per | columns |
|---|---|---|
| `points.csv` | point | `point`, `scenario`, `layer`, `varied`, `history`, `profile`, `decision`, one column per axis, `focus`, `reach`, `top`, `top_p`, `entropy_bits`, `open_choices`, `busy_switch_share`, `busy_switch_to` |
| `choices.csv` | point x choice with a chance above 0 | `point`, `choice_id`, `p`, `peak_window_p`, `worth`, `rung` |
| `choice_ids.csv` | choice | `choice_id`, `choice`, `act` |
| `rungs.csv` | rung | `rung`, `name` |
| `scenarios.csv` | scenario | `scenario`, `history`, `profile`, `weather`, `daylight`, `placements` |
| `coverage.csv` | scenario x act x term | `scenario`, `act`, `term`, `points`: points where an offered act had that term; an empty term counts it being offered |
| `acts.csv`, `summary.md` | totals | written only up to 50 000 points: they need every point in memory |

A choice missing from a point has `p = 0`. `choice_id` is a hash of the choice's
text, so tables of different runs can be joined (a collision stops the run).

## Loading with pandas

```python
import pandas as pd

folder = "temp/decision_map"
points = pd.read_csv(f"{folder}/points.csv", index_col="point",
                     dtype={c: "category" for c in ["scenario", "layer", "varied", "history", "profile"]})
choices = pd.read_csv(f"{folder}/choices.csv",
                      dtype={"point": "int32", "choice_id": "uint32", "p": "float32",
                             "peak_window_p": "float32", "worth": "float32", "rung": "int8"})
names = pd.read_csv(f"{folder}/choice_ids.csv", index_col="choice_id")
table = choices.join(names.act, on="choice_id").join(points[["profile", "hunger"]], on="point")

# Mean chance of each act by profile; absent rows count as 0.
per_point = table.groupby(["point", "act"])["p"].sum().unstack(fill_value=0)
print(per_point.groupby(points["profile"], observed=True).mean().T)
```

For a table that does not fit in memory, pass `chunksize=` to `read_csv`.

`gate_rows.gd` reads rows 2 to 4 of the first slice's gate from `coconut_scene_map.json`; `hunch_lives.gd` counts in how many lives he learns by himself to open what is shut. Usage is in each file.
