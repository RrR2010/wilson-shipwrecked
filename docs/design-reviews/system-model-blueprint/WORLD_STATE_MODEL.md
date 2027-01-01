# World State Model

**Status: OPEN — proposal.**

## Responsibility
Own authoritative physical truth: entities, lifecycle, properties, relations, composition, environment and physical process state under established mutation contracts.

## State categories
- Identity and lifecycle: created, active, destroyed or removed where semantically distinct.
- Intrinsic state: material, condition, quantity, quality, temperature and integrity.
- Relations: attached, contained, supported, held/owned, connected and occupying.
- Environment: weather, water, light, temperature and local fields at explicit scope.
- Spatial facts: location, region, occupancy and topology.
- Process state: active process identity, progress and persisted parameters.

## Invariants
- One authoritative owner per fact.
- Derived properties are projections, not duplicate truth.
- Relations are validated by their owning domain.
- Entity destruction and detachment have explicit consequences.
- Observers never receive hidden truth through convenience queries.
- Mutations are typed, validated, deterministic where required and traceable.

## Queries and commands
Read-only projections answer what is true within an authorized scope. Commands express intent to mutate; the owner validates preconditions and commits atomically or returns structured failure. Cross-owner effects are coordinated, not direct writes.

## Save/load
Persist minimum authoritative facts needed to reconstruct the world. Rebuild caches, indexes and derived capabilities. Migrations preserve semantic meaning, not merely field shape.