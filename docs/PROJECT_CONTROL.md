# Project Control

Status: OPERATIONAL INDEX — reviewed 2026-12-25. This is **not** a technical specification, a test-result claim, or an implementation backlog.

## Current product question

Stage 3 — **Entertaining autonomous diorama** (canonical maturity gate: [DEVELOPMENT_STAGES.md](DEVELOPMENT_STAGES.md)).

Can a short autonomous run yield legible, memorable causal situations, including quiet preference, experiment/discovery, actor interference, history-dependent decisions, post-project life, and readable semantic reactions?

## Control plane

- **Product intent and stage gate:** `PRODUCT.md`, `DEVELOPMENT_STAGES.md`.
- **Durable technical decisions:** owning architecture/domain/art documents (see [documentation map](README.md)).
- **Verified integrated implementation:** `DISCOVERY_STATUS.md`, source and tests; do not conflate main HEAD with last validated runtime SHA.
- **Work assignment:** GitHub Issues, one EPIC and bounded child TASKs; labels and Issue links carry live status.
- **Code/art execution:** short-lived task branch + PR against `main`.
- **Evidence:** PR validation record and operator smoke outcome, using [WORKFLOW.md](WORKFLOW.md).
- **Handoffs/reviews:** historical context and bounded transitions, not active backlog or competing authority.

## Two permitted delivery lanes

- **Runtime:** staged, integration-controlled tasks; only one owner per conflicting contract/scene hotspot.
- **Asset Factory:** separate parallel Blender-capable local agent, **individual asset modeling**, each preceded by Richard's brief functional consultation; a bounded art PR may combine individually accepted assets. No mandatory Godot import/gameplay integration. Priority queue, state tracking and acceptance live in [art/FUNCTIONAL_ASSET_FACTORY.md](art/FUNCTIONAL_ASSET_FACTORY.md).

## Integration queue (triage required, not permission to merge)

| Work | State at 2026-12-24 | Next action |
| --- | --- | --- |
| [PR #79](https://github.com/RrR2010/wilson-shipwrecked/pull/79) camp props | Open, not draft; 4 commits ahead and 12 behind `main`; six additions deferred from Godot import | Accept as art-library scope after visual confirmation; Godot integration is intentionally deferred until runtime demand |
| PR #108 and PR #109 (merged) | Final-head operator V4/V5 not run or granted for #108; an earlier operator V4 smoke of the post-#109 integration is recorded in #106 comments (2026-12-04). Neither has final acceptance. See [DISCOVERY_STATUS.md](DISCOVERY_STATUS.md) | Final visual smoke on current HEAD, then V5 review; record the result on the Issues |
| Follow-ups #110, #111, #112, #113 | Open GitHub Issues, named as follow-ups from PR #108 (not part of it) | Plan as separate tasks; order decided with the operator |
| `runtime/88-opaque-chest-transfers` | Remote branch: 9 ahead and 5 behind `main`; PR #96 closed unmerged; chest work re-entered `main` through PR #101 | Compare unique commits with `main` before any deletion |
| `runtime/representative-gameplay-semantics` | Remote branch: 0 ahead, 39 behind `main`; no open PR | Likely obsolete; check any local work before deletion |
| `assets/modeling-pilot-batch-01` | Remote branch: 2 ahead, 40 behind `main`; no open PR | Inspect the two tooling edits for applicability before cherry-pick/rewrite; avoid deleting without local check |
| Local uncommitted or unpushed work | UNKNOWN: GitHub cannot see operator filesystem | Run read-only local audit (below); decide explicitly what to commit/push |

Merged since the previous review (no longer queue items): PR #78, #98, #101, #104, #108, #109, #122, #126, #127, #130, #134, #135, #139, #157–#172 (EPIC #131 steps, see build order).

These observations are snapshots. Refresh against GitHub before any operation; avoid maintaining a second manual running issue tracker in this file.

## Decision / delegation policy

1. The macro architect selects a product risk, resolves ownership and dependency questions, and issues acceptance criteria.
2. An implementation agent executes only a **bounded TASK**; scope discoveries become proposed follow-ups, not automatic expansion.
3. Prefer a vertical causal slice with one observable outcome over building a new general subsystem.
4. Plan acceptance at both **semantic/TDD** and **operator/game-feel** levels.
5. Code or asset branches remain isolated. No unapproved direct `main` commits, stacked branches, or merges.
6. On task completion, update the linked Issue/PR evidence. Update a canonical document **only if its contract changed**.
7. Refresh this cockpit when priority, blocking state, or the next integration decision actually changes.

## Immediate execution order

1. Local audit: the 2026-10-11 observation (camp-props worktree clean; two `.blend` sources under `assets/generated/props/camp/` still to be added in a separate asset PR) is not re-verified; refresh it with the commands below.
2. Triage PR #79 and the remaining remote branches against current `main`.
3. Final operator visual smoke on current HEAD for PR #108 and #109, then V5 review (earlier V4 smoke is recorded in #106 comments; no final acceptance yet).
4. Current runtime queue: **EPIC #131**, in the build order below. #111 remainder, #124 and #83 attach to steps 11, 2 and 9. Do not assume any of #95, #99 or #106 is complete (see [DISCOVERY_STATUS.md](DISCOVERY_STATUS.md)).
5. Resume runtime and art work in small isolated PRs following [WORKFLOW.md](WORKFLOW.md).

## Operator decisions and frozen path (2026-12-25)

Source: [design-reviews/2026-12-25-architecture-audit.md](design-reviews/2026-12-25-architecture-audit.md) (still OPEN; phase 0 is this change).

- **Refactor, not restart.** The audit's phased plan runs before build step 19: single assembly root, needs inside the cycle, a navigable island, owner registry.
- **Old path frozen.** `DecisionRouter`, the `PROTOTYPE(#156)` sources and `tools/living_simulation/` take no new features and are deleted right after step 19. Director, player intervention and death are frozen as well.
- **Island target.** Navigable, larger than one screen, with discoverable places such as a cave; well over 50 objects. Observation speed above 4x is not needed.
- **Profiles.** Particular abilities per profile (for example faster healing, never catching fire, wider sight) are of interest, as data. Professions are not planned at the start.
- **Saves.** Saved games need not survive updates.
- **Island scale.** Change-driven perception, spatial regions and slower updates of distant objects are now required. Their design is pending a brainstorm with the operator; nothing is decided yet.

## Build order (#131, accepted 2026-12-24)

State column verified on 2026-12-24 against `origin/main` (acde5c9) and merged PRs (`gh pr list --state merged`). This is a status index, not a test-result claim. "Headless" means the rules are covered by tests only; the running scene does not necessarily use them (see `DISCOVERY_STATUS.md`).

One reviewable PR per step (split a step if it grows). Each proves its rules headless; strict suite and architecture guard pass every time. The current scene stays until step 19 passes.

| # | Step (state, merged PR / issue) | Acceptance |
|---|---|---|
| 1 | Persisted run seed, decision counter, keyed draws — **done** (PR #158, #140) | same key gives same number; snapshot round trip |
| 2 | Content-only entity declarations, perceivable tags, loader gaps (#124) — **done** (PR #157, #141); #124 still open | headless test island loads from data; closed contents yield no claim |
| 3 | Decision core: named terms, merging, two questions, draw, trace — **done** (PR #159, #142) | worked cases from the consumed proposal §2.13 as tests; reorder and unrelated candidate change no other draw; urgent-need ranking invariant |
| 4 | Generic step executor, attempt conditions, ordered outcomes with odds — **done** (PR #161, #143) | blocked route or rejected start never stalls; a failed attempt is perceived; restore mid-activity |
| 5 | Needs and traits as data, profiles, thirst — **done** (PR #163, #144) | a sixth need by data only; three profiles bootstrap |
| 6 | Experience ledger and generic candidate source — **done** (PR #164, #145) | second object works with no code; nothing hidden read; up to three fetches |
| 7 | Reach, rungs, expressive actions, suggestion rung — **done** (PR #167, #146) | whims only when curious and restless; suggestion opens one rung only |
| 8 | Agenda wants: jump, clear, expiry — **done** (PR #170, #147) | every exit has a reason; no restore without winning |
| 9 | Emotions, appraisal, outbursts; bounded weakening (#83) — **done** (PR #171, #148); #83 still open (death from neglect, death panel and resurrection not implemented) | fear stays on its subject; outbursts compete; one experiment never kills |
| 10 | Gerald selects by tags; his acts are World events — **done, headless** (#149); the living scene still uses its own Gerald rules | theft, perceived, raises anger; chase, or shout and keep working, both reachable |
| 11 | Last-seen location and search (#133, #111 peek) — **done** (PR #165, #133); #111 remainder open | checks in `DOMAIN_EPISTEMIC_INVESTIGATION.md` |
| 12 | Renewal generalised with weather (#128) — **done** (PR #166) | rain refills the spring; bushes unaffected by its scarcity |
| 13 | Transformation with transfer policies — **done** (PR #169, #150) | coconut opens, keeps id; step-12 rule fills it; missing policy rejected at load |
| 14 | Runtime create/destroy, by-products, seeded growth — **done** (PR #172, #151) | mushrooms on the log with replay-stable ids and population cap |
| 15 | Materials layer — **done** (PR #160, #152) | second object inherits behaviour from material alone |
| 16 | Assembly: assembling and break-apart — **done, headless** (PR #175, #153) | axe from three parts; wear kept; optional loss keeps it whole |
| 17 | Project unlock by need and by idea — **done, headless** (project system, six PRs; #154) | shelter-like project unlocks when its interactions are known; an idea can end unworkable |
| 18 | Derived capability/interaction graph report — **partial** (PR #162, #155); gaining-cycle detection missing; #155 stays open | flags unused tags, unsatisfiable requirements, isolated objects, gaining cycles |
| 19 | Test island scene, poses, reason/wants panel, profile choice, probe options; calibration — **in progress**: the first island scene (`scenes/first_island.tscn`) shows him living alone, with pauses, reactions, two hands and a line of thought; calibration, probe options and player intervention are pending (#156 open) | `SCENE_VALIDATION.md` §13 criteria and operator check; then a follow-up PR removes the old scene and authored sources |

### Learning system phases (design accepted 2026-12-24)

- **Phase 1** (lesson and per-feature hunches): done, headless only (#173).
- **Phase 2** (one-step consequence): done, headless only (#131).
- **Phase 3** (emotion, liking, habit and episodes from the lesson) and natural intuition: done, headless only (#131).
- All three phases come **before step 19**.
- The accepted contract is in `DOMAIN_MODEL.md` §15, `DOMAIN_OPERATIONS.md` §13 and `GUARDS_AND_CALIBRATION.md` §11; the proposal is in `design-reviews/`.

Step 17, deferred (the living scene composes none of the project system): wiring it into the scene (step 19); `belief`-outcome (altar) content; calibration of the idea rate and project numbers in the decision study before step 19; several works of one definition and dismantling one project for another (proposal §13, not in step 17).

Steps 12-15 can run in parallel with 3-11 after step 2; they need step 1 for chance. Step 16 needs 4, 6 and 14.

## Local operator audit

From **each checkout/worktree** (PowerShell):

```powershell
git status --short --branch
git branch -vv
git remote -v
git fetch origin --prune
git status --porcelain=v1 -uall
git log --oneline --decorate '@{upstream}..HEAD'
git ls-files --others --exclude-standard
git worktree list --porcelain
```

Inspect large and 3D file candidates without touching them:

```powershell
Get-ChildItem -Recurse -File -Include *.blend,*.blend1,*.glb,*.gltf,*.fbx,*.obj,*.png,*.webp |
  Select-Object FullName,Length,LastWriteTime | Sort-Object LastWriteTime -Descending
```

If a branch has no upstream, the `@{upstream}` command errors; check `git branch -vv` and use `git log origin/main..HEAD --oneline` as a baseline, while remembering it may include already-merged commits after squash. Share the output, **not** whole asset binaries. Do not run `git clean`, `reset --hard`, force push, deletion, or merge before classification.
