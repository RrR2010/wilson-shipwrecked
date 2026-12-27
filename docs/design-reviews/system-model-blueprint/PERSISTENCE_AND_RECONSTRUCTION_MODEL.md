# Persistence and Reconstruction Model

**Status: OPEN — proposal.**

## Responsibility
Save authoritative state and restore a deterministic, coherent simulation.

## Persist candidates
World truth, active process state, action lifecycle and commit state, actor cognition, goals/projects, intention continuity, Director opportunity lifecycle, random stream state and versioned content identity.

Persist only where continuity or causality requires it. Rebuild indexes, caches, derived properties, candidate projections and presentation state.

## Save consistency
A save occurs at a defined logical barrier or records enough pending work to resume safely. Never save halfway through an untracked multi-owner commit.

## Validation
Round-trip equivalence; save/load during process progression; save/load during action execution; pending consequence exactly once; content version compatibility; deterministic replay after restore; interrupted/expired opportunities; schema migration and invalid-state recovery.