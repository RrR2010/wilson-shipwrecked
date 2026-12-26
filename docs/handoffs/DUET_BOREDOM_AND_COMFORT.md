# Task for Claude Duet: boredom, discomfort and two animation fixes

Read AGENTS.md, docs/PROJECT_CONTROL.md and docs/WORKFLOW.md. Branch `runtime/boredom-comfort` from `main`, draft PR, no merge. One commit per step. Code and docs in English. Audio never goes into this repository.

## Step 0: faster tests (its own branch and PR, `tooling/faster-tests`)
The suite takes 35 to 40 minutes and slows everything down. Follow the new gate in AGENTS.md, and:
1. Add a GitHub Actions workflow that runs the full suite on each push to `main` (Godot 4.7.2, parallel jobs). Without the private audio repository the tests must still pass.
2. Run it once, report what the three blocks merged without running together broke (world answers, sound polish, animated Wilson), and fix it.
3. Measure the slowest and redundant tests and cut them, aiming under 10 minutes. List every test removed or weakened and why.

## What the operator sees
Wilson's boredom is always full. He spends ten minutes or more around the spring and may never visit the tide pool or the cave. Rain raises discomfort and nothing he does eases it.

## Boredom (approved design)
- **Low:** he focuses; continuity (line of thought, thread) is strong.
- **Rising:** staying on the same place or thing raises it and weakens continuity.
- **High:** distance weighs less; never-visited places and never-tried actions are preferred.
- **Relief:** novelty (a new place, thing, result or first try), with repetition relieving less each time. Today only a fixed list of acts relieves `stimulation` (`need_reliefs` in content/catalogue.json), and seeing or discovering relieves nothing.

## Discomfort (approved design)
Shelter comes from traits, not ids: cave, dense canopy, construction, a leaf on the head. When rained on or uncomfortable he looks for cover, and cover eases it. See `exposures` in content/catalogue.json.

## Animation fixes
- **Walking:** the simulation moves him at 3.0 m/s (`WALK_SPEED` in GodotRouteMotion and HeadlessMotion), so walk clips made for 1.5 m/s play at double rate. Walk at 1.5 m/s and run at 3.0 only when urgent (fright, strong need, chase). Longer travel changes pacing: measure and calibrate it together with boredom.
- **Getting up:** he lies down slowly and gets up instantly. Play a get-up (the lie and sit chain reversed is acceptable). See the figure and content/wilson_look.json.

## Rules
Generic systems and content data; no behaviour written for one object, place or moment (architecture guard). Keep determinism and exact restore. Values go in content files, and those worth tuning by hand go in content/tunables.json (the in-game panel, key T).

## Report
Measure before and after with tools/experience_trace/measure_behaviour.gd (several profiles and seeds, 15 minutes): boredom over time, places visited and time to first visit each, share of never-tried acts, time wet and discomfort, travel time, health and hunger (both already got a little worse with world answers). Say what the player will notice, what was not verified, and what needs the operator's decision. Run the tests of what changed before reporting, not the full suite.
