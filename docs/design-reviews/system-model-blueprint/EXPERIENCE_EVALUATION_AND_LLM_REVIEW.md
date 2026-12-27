# Experience Evaluation and LLM Review

**Status: OPEN — proposal, not a canonical contract.**

## 1. Role

Specify the agent workflow used by the Experience Quality Gate. LLMs are qualitative reviewers of grounded scenario evidence, not autonomous designers whose enthusiasm certifies quality.

## 2. Review roles

| Reviewer | Primary focus |
|---|---|
| Experience Designer | Does the situation support a clear, worthwhile experience? |
| Player Lens Evaluator | Which player motivations and play styles may value or reject it? |
| Emergent Narrative Reviewer | Can coherent stories and meaningful follow-on events arise? |
| Variety Analyst | Does the mechanic create distinct outcomes or collapse into repetition? |
| Friction Analyst | Is the experience confusing, opaque, unfair or needlessly laborious? |
| Longevity Reviewer | Does value survive familiarity, repetition and return after absence? |
| Adversarial Reviewer | What is the strongest case that this is not interesting? |
| Experience Integrator | Consolidates evidence, disagreement, gaps and next actions. |

## 3. Inputs

Provide the same versioned evidence package to independent reviewers:
- scenario and seed;
- player-facing observations and affordances;
- causal trace and relevant state diffs;
- actor perception/cognition available to the scenario;
- player actions and possible alternatives;
- time horizon and familiarity stage;
- experience hypothesis and intended player lenses.

Separate observed facts from design intent and reviewer inference.

## 4. Output contract

Each review returns:
- outcome: promising / conditional / support experience / revise / reject;
- applicable experience dimensions;
- player lenses served and underserved;
- evidence references;
- plausible failure modes;
- repetition and time-horizon assessment;
- strongest counterargument;
- suggested improvement;
- confidence and unresolved questions.

Do not force a numeric fun score. If an internal ranking is later useful, retain the underlying qualitative evidence and calibrate it against human review.

## 5. Reliability and bias controls

- Run reviewers independently before synthesis.
- Rotate and balance player lenses; do not let one persona dominate.
- Include adversarial reviewers and explicit counterexamples.
- Repeat a sample with alternate prompts/models to estimate judgment instability.
- Version prompts, model identifiers, evidence schema and scenario content.
- Preserve disagreement; do not average incompatible judgments into false consensus.
- Blind reviewers to prior approval labels when feasible.
- Periodically compare LLM assessments with human playtest observations and revise the rubric.

## 6. Portfolio analysis

After case-level review, aggregate coverage by:
- mechanics and system interactions;
- experience dimensions;
- player lenses;
- short, session and longitudinal horizons;
- first-time, familiar and repeated exposure;
- Wilson/player/other-actor presence;
- agency level and intervention type.

A portfolio may fail even when every individual case passes: for example, it may over-serve exploration while neglecting quiet observation, or provide many short surprises but no long-term attachment.

## 7. Human validation

Select representative, borderline and disputed cases for playtesting. Capture observed behavior and player feedback without assuming that stated preference, playtime or click count alone equals enjoyment.

Human playtests are required before claiming that the intended experience has been demonstrated.
