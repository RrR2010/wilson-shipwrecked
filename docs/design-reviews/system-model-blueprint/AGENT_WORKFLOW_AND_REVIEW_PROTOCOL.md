# Agent Workflow and Review Protocol

**Status: OPEN — proposal.**

## Objective
Use multiple agents to deepen the architecture without parallel work creating incompatible models, duplicate concepts or unreviewed implementation assumptions.

## Roles
1. **Architecture integrator:** owns master vocabulary, dependency map, decision log and cross-model consistency. Does not silently overrule domain owners.
2. **Domain model authors:** each owns a bounded model and contract proposals.
3. **Scenario designer:** expands scenario grammar and identifies missing behaviors; does not dictate implementation.
4. **Adversarial reviewer:** searches for contradictions, hidden coupling, impossible assumptions, unowned state and missing failure paths.
5. **Implementation analyst:** proposes algorithms, data structures and complexity budgets only after reading the model and canonical contracts.
6. **Test engineer:** turns model invariants into executable tests and generated scenarios.
7. **Engine integration analyst:** validates spatial/time/presentation assumptions and adapter contracts.
8. **Calibration analyst:** studies population distributions and parameter sensitivity; does not tune away architectural defects.

## Work unit
Every task includes exact model/sections; canonical documents to read; upstream/downstream contracts; questions; scenarios; expected artifacts; prohibited scope; unresolved decisions to return.

## Contribution analysis
For every proposed field, algorithm or subsystem answer:
1. What concrete behavior does it enable?
2. Which scenario demonstrates the need?
3. Which existing primitive is insufficient?
4. Which domain owns its state?
5. What are its inputs, outputs and mutation boundary?
6. What are complexity and cadence?
7. How is it persisted or reconstructed?
8. How is it tested and diagnosed?
9. What happens on interruption, failure and save/load?
10. What is the simpler alternative?

## Parallelization rules
- Parallelize independent model drafts, not shared canonical edits.
- One integrator reconciles vocabulary and cross-model contracts.
- Do not invent semantic IDs independently; reserve them through a shared registry proposal.
- Agents submit proposals and diffs; one integration pass resolves conflicts.
- Each model change includes impacted scenarios and tests.
- No agent implements runtime or changes canonical contracts unless explicitly assigned.
- Record decisions, rejected alternatives and unresolved questions.

## Review gates
Draft -> domain review -> adversarial review -> scenario coverage -> integration review -> accepted proposal -> canonical adoption -> implementation task.

A model is not complete merely because prose exists. Responsibilities, state ownership, contracts, failure modes, persistence, scheduling, diagnostics and validation must be explicit enough for independent implementation.