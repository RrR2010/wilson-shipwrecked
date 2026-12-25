@abstract
class_name StateOwner
extends RefCounted

## Root of a store that owns authoritative run state.

## The durable state as the owner holds it, in a stable order: what a snapshot
## writes. Restore has no common shape: each owner is rebuilt with its own typed
## records through SimulationOwnerBootstrapper.
@abstract func snapshot_entries() -> Variant
