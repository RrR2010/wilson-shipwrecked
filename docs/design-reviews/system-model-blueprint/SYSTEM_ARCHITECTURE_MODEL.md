# System Architecture Model

**Status: OPEN — integrated proposal, not a canonical contract.**

## 1. Architectural thesis

One coherent simulation lifecycle is coordinated across bounded domains with explicit authority. Integration occurs through typed contracts, not shared ownership or a universal controller.

The architecture optimizes for combinatorial reuse: generic mechanisms operate on many definitions, and definitions participate in many mechanisms. Wilson is one actor in a world that continues without him.

## 2. Architectural planes

1. **Semantic language:** identifiers, types, properties, capabilities, relations, predicates, roles, events and effects.
2. **Authored content:** immutable definitions for entities, materials, actions, processes, species, goals, opportunities and scenarios.
3. **Domain interpreters:** bounded code that derives, matches, evaluates and resolves definitions against state.
4. **Authoritative owners:** the only writers of their own durable state.
5. **Projections and adapters:** read models, diagnostics, presentation, persistence and engine integration.

Do not collapse these planes into one framework.

## 3. Integrated domains and authority

| Domain | Owns | Must not own |
|---|---|---|
| World | Physical truth, entity lifecycle, environment, spatial facts and physical relations | Beliefs, motives, presentation |
| Processes | Active process state and progress under the world owner contract | Arbitrary cross-domain mutation |
| Perception | Observer-relative evidence | Durable world truth |
| Cognition | Beliefs, memories, associations and learned knowledge for its observer | Hidden world facts |
| Appraisal | Derived subjective significance and emotional state | Final action choice |
| Needs | Internal pressures | Actions or goals by fiat |
| Goals/works | Desired outcomes and progress toward requirements | Action execution |
| Curiosity/leisure | Exploratory and intrinsically rewarding motives | Agenda or final choice |
| Director | Eligible opportunities, event lifecycle and pacing | Actor's final intention |
| Decision | Selection among bounded candidates | World mutation |
| Agenda | Current/suspended intention continuity | Independent motive generation |
| Action execution | Attempt lifecycle, progress, interruption and commit boundary | Direct arbitrary owner writes |
| Effect resolution | Typed consequence validation and routing | Owning all state |
| Orchestrator / scheduler | Deterministic phase order, eligibility, bounded execution and adaptive fidelity | Domain policy, private state or owner mutations |
| Presentation | Visual/audio expression | Simulation truth |

Existing owners remain authoritative unless a deliberate migration is approved. Wilson-specific cognition must not become a shared store for all animal minds by accident.

## 4. Lifecycle and feedback

```text
World truth + ongoing processes
  -> stimuli and observer evidence
  -> cognition / appraisal / learning
  -> needs + emotion + curiosity + goals + opportunities
  -> attention and candidate generation
  -> decision and intention continuity
  -> action execution and interaction resolution
  -> typed effects committed by authoritative owners
  -> world changes, events and new evidence
  -> repeat when due or relevant
```

This is a dependency map, not a mandatory synchronous pipeline. The orchestrator schedules bounded domain work. Not every model runs every tick.

## 5. Dependency rules

- Definitions depend on semantic vocabulary, not runtime instances.
- Pure evaluators consume explicit snapshots/projections and return proposals.
- Mutations are commands to the owning domain through narrow APIs.
- Cross-domain consequences are typed and traceable.
- Presentation reads projections; it never writes physical truth.
- Engine adapters translate engine facts/commands at explicit boundaries.
- No domain may query hidden world truth when acting as an observer.
- No generic service may bypass mutation authority.
- Candidate sources contribute reasons; only the decision contract selects.
- Director opportunities never become actor commands.
- Agenda stores commitments; it does not become a second goal generator.

## 6. Participants are not synonymous with agents

Distinguish entity, actor, agent capability, environmental context, process and event. An actor remains an entity for physical interactions. Animals can be struck, wet, obstructed, carried, fed or sheltered through shared physical semantics; agency adds behavior, not a separate physics universe.

Environmental context should be scoped to the smallest meaningful source or region. Do not hide rain, wind, heat or terrain inside an omnipotent generic World participant.

## 7. Declarative extensibility

A content definition should not require code when it can be expressed with admitted value types, property schemas, capabilities, constraints, state axes, relations, participant roles, bounded predicates, resolution policies and typed effects.

A genuinely new semantic primitive may require code. The objective is to keep code proportional to new mechanisms, not to pretend every behavior can be represented as data.

## 8. Determinism and reproducibility

Authoritative randomness uses the project's seeded/keyed random contract. Matching and ordering are stable. Rule stacking and conflicts are explicit. Replays identify initial state, content versions and random decisions. Presentation-only variation cannot leak into physical truth.

## 9. Engine independence with early fidelity contracts

The domain kernel must not depend on Godot scene nodes, frame delta, animation callbacks or audio playback. However, engine-relevant dimensions are first-class contracts from the beginning: spatial coordinates, reachability, travel duration, occlusion, perception, action duration, interruption, player input and audiovisual cues.

Use abstract and metric adapters before engine adapters. Fidelity can increase without rewriting behavior semantics.

## 10. Architectural anti-patterns

Avoid universal simulation managers, universal rule engines, universal reaction chains, generic untyped durable dictionaries, object-ID-specific behavior, hidden writes, a second agenda inside Director, and presentation-driven truth. Do not adopt ECS or a scripting VM without a concrete requirement.

## 11. Architecture acceptance tests

The architecture must explain autonomous environmental change without actors; object-object and animal-animal consequences; observers with incomplete/false beliefs; recreation alongside survival pressure; long-term goals interrupted and resumed; player actions that affect the world without scripting Wilson; deterministic replay and save/load through ongoing processes; and new content using existing mechanisms without bespoke code.


## 12. Adaptive computational scheduling

Performance is a transversal concern, not a domain that owns gameplay decisions. The orchestrator and scheduler coordinate eligible work under a bounded budget while preserving domain authority and causal ordering.

Keep simulation time, execution cadence, computational fidelity and presentation cadence distinct. Owners declare which work is mandatory, deferrable, coalescible, resumable or safely approximable. The scheduler selects when and at what owner-approved fidelity it runs; it cannot invent a substitute algorithm or skip a consequential intermediate transition.

Priority is contextual: immediate consequences and threats, active dependencies, actor relevance, player interaction, deadlines and queue age influence scheduling. Camera proximity alone is insufficient. Dormant computation does not stop authoritative time; reactivation uses owner-approved elapsed-time advancement or bounded catch-up followed by revalidation.

See [SIMULATION_PERFORMANCE_AND_SCHEDULING_MODEL.md](SIMULATION_PERFORMANCE_AND_SCHEDULING_MODEL.md) for the detailed scheduling, budget, overload, fidelity, replay and validation proposal.
