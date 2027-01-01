# Experience Quality Gate

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Add a qualitative review stage to scenario design and simulation validation. The gate asks whether generated or authored situations plausibly contribute to a worthwhile player experience. It complements, and never replaces, correctness and invariant tests.

## 2. Placement in the workflow

```text
Content / mechanics / authored situation
        -> scenario generation
        -> headless simulation and causal trace
        -> experience evidence package
        -> LLM qualitative review by player lenses
        -> adversarial review and coverage analysis
        -> retain / revise / reject / support-only
        -> human playtest for selected representative cases
```

The gate is external to the Director, scenario generator and simulation kernel. It can evaluate any domain without owning that domain's policy.

## 3. Review outcomes

- **Promising:** clear experience hypothesis, supported by concrete scenario evidence.
- **Conditional:** potentially valuable, but depends on context, frequency, player lens or follow-up.
- **Support experience:** not compelling alone, but provides rhythm, contrast, setup, recovery or continuity.
- **Revise:** identifiable weakness may be addressed by changing content, presentation, agency or domain behavior.
- **Reject:** no convincing player value, or the experience is dominated by confusion, repetition or purposeless friction.

These outcomes are reasoned judgments, not universal numeric thresholds.

## 4. Required evidence package

For each reviewed case provide:
- scenario definition, seed and content version;
- player-facing situation summary;
- relevant causal trace and state changes;
- what the player can perceive and when;
- Wilson's sensory evidence, beliefs, motives and intentions where relevant;
- available player choices and interventions;
- immediate and delayed consequences;
- repetition/familiarity context;
- intended experience hypothesis and coverage tags.

Do not ask reviewers to infer details absent from the evidence. Mark unknowns explicitly.

## 5. Review protocol

Each reviewer must state:
1. What experience could this create?
2. Which player lens might value it, and why?
3. What concrete evidence supports that interpretation?
4. What can the player understand, choose or influence?
5. What could make it dull, opaque, unfair or frustrating?
6. Does it remain meaningful after repetition or over a longer horizon?
7. Is it a standalone experience or a useful supporting beat?
8. What counterexample would weaken the assessment?
9. What change would most improve it?

Require evidence-linked reasoning and at least one plausible failure mode. Do not accept generic praise.

## 6. Breadth and exhausitivity

Aim for exhaustive coverage of experience dimensions, mechanics, player lenses and time horizons—not enumeration of every Cartesian combination.

Use:
- curated anchor situations for each major mechanic and experience pillar;
- pairwise and risk-weighted higher-order combinations;
- player-lens rotation;
- short, session and longitudinal horizons;
- first-time, familiar and repeated exposure;
- presence/absence of Wilson, other actors and player intervention;
- success, failure, interruption, ambiguity and recovery;
- adversarial prompts that challenge the intended experience.

Track uncovered high-risk intersections. Scenario volume alone is not coverage.

## 7. LLM evaluator design

Use multiple specialized review lenses, for example:
- experience designer;
- player-profile evaluator;
- narrative/emergence evaluator;
- repetition and variety analyst;
- friction/accessibility analyst;
- longevity reviewer;
- adversarial critic;
- integrator.

Reviewers should be independently prompted before synthesis to reduce anchoring. The integrator preserves disagreement and evidence rather than forcing artificial consensus. Use multiple runs for unstable judgments and keep model/prompt versions.

LLM reviews are hypothesis generation and structured critique, not proof of fun. Validate representative cases with human playtests.

## 8. Metrics and guardrails

Simulation metrics can flag risks:
- repeated event/action sequences;
- long periods without meaningful player-facing change;
- excessive decision churn or inactivity;
- goal/project stagnation;
- opportunity scarcity or overload;
- player interventions with no observable consequence;
- high event volume but low variety.

These are diagnostic signals, not direct enjoyment scores. Do not optimize them in isolation.

## 9. Gate invariants

- Technical correctness is a separate prerequisite.
- No individual event must be entertaining in isolation.
- Support experiences are allowed and necessary.
- Actor happiness/activity is not player enjoyment.
- LLM approval is not human validation.
- A single aggregate score must not hide missing player lenses or weak experience dimensions.
- A passing case does not prove portfolio-level variety or longevity.
