# Motivation and Valuation Model

**Status: OPEN — proposal.**

## Responsibility
Combine heterogeneous reasons for action into comparable, explainable candidate valuations without making all reasons identical.

## Inputs
Needs, appraisal/emotion, goals, curiosity/leisure, habits, preferences, attachment, perceived risk, current intention and eligible opportunities.

## Candidate contract
A candidate describes an actor-relative possible intention, its source/reasons, prerequisites known or believed, expected benefits, costs, risks, urgency, persistence and expiry. Candidate generation is bounded and cannot inspect hidden world truth.

## Valuation
Use explicit dimensions and calibrated normalization. Preserve hard constraints and emergency regimes separately from soft preference scores. Explanations identify strongest reasons and penalties.

## Rules
- Different sources contribute candidates or reasons; they do not run independent action loops.
- No source can force selection.
- Do not double-count the same need through a goal, habit and opportunity.
- Candidate value is contextual and may change with evidence, distance, time or resources.
- Candidate sets are bounded and stable under deterministic ordering.

Calibrate with controlled scenario suites, score distributions, sensitivity analysis and multi-seed population runs. Avoid tuning to one story.