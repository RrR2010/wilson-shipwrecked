# Content Pack and Modding Model

**Status: OPEN — future-facing proposal, not a modding implementation contract.**

## 1. Goal

Design authored content so that a new object, material, animal, region or interaction can be added without recompiling the game whenever it can be expressed through the admitted semantic vocabulary and registered interpreters.

The first target is **data-only content expansion**. Executable third-party extensions are a separate, later capability and are not required to achieve useful modding.

## 2. Three extension levels

### Level 1 — content-only packs

No new runtime code. A pack may define or extend:

- objects and entity definitions;
- materials, forms and composition;
- state axes and capabilities using admitted schemas;
- actor/species profiles using admitted behavior primitives;
- actions and interaction rules using admitted triggers, predicates and resolutions;
- events, stimuli, environmental settings and scenarios;
- presentation references such as icons, models and sounds.

This is the primary modding target.

### Level 2 — semantic vocabulary extensions

New property schemas, predicates, resolution policies, effect operations or other semantic primitives may require a runtime version that registers their interpreter. A pack can declare its dependency on that capability, but cannot invent executable semantics merely by naming a new operation.

A property without a consumer may be accepted as inert metadata with a diagnostic. A declared effect without a registered implementation must be rejected, not silently ignored.

### Level 3 — programmatic extensions

A future plugin API may support new executable mechanisms. This requires a separate security, sandboxing, determinism, compatibility and distribution design. Lua, WebAssembly or another runtime are candidates only if a concrete requirement emerges.

Do not execute arbitrary GDScript or arbitrary mod-supplied code as part of the initial content-pack architecture.

## 3. Pack manifest

A pack manifest should declare:

- stable pack ID and semantic version;
- human-readable name/description/author;
- minimum and maximum compatible game/content API versions;
- dependencies and version ranges;
- load-order constraints only where necessary;
- namespaces owned by the pack;
- declared capabilities/extension requirements;
- optional content entry points;
- license/provenance metadata.

All IDs must be stable and namespaced, for example `core:coconut` or `islandlife:clay_pot`. Display names and file paths are not identities.

## 4. Dependency and override policy

Packs should compose by adding definitions. Overrides are exceptional and explicit.

The loader should detect:

- duplicate IDs;
- missing dependencies;
- incompatible versions;
- circular pack dependencies;
- ambiguous override ownership;
- attempts to redefine protected core semantics;
- invalid references across packs.

Do not use implicit "last file wins" behavior as the conflict model. If override/patch support is introduced, it needs a declared target, compatibility expectation, provenance and deterministic precedence.

## 5. Validation pipeline

A candidate pack should pass staged validation before it becomes available to a run:

1. Parse manifest and data files.
2. Validate schema/version compatibility.
3. Resolve dependencies and namespaces.
4. Register definitions in an isolated candidate registry.
5. Resolve all references.
6. Validate types, units, bounds and enum values.
7. Validate predicate/effect/trigger support.
8. Detect cycles and unbounded emission/process chains.
9. Detect unreachable or inert definitions where possible.
10. Produce a human-readable report with pack/file/definition provenance.
11. Freeze the validated registry for the run.

A failed pack should not leave a partially registered content universe.

## 6. Runtime immutability and save compatibility

Authored definitions should be immutable during a run. Runtime instances refer to stable definition IDs and store only admitted mutable state.

A save should record enough information to identify the content universe it depends on:

- game/content schema version;
- pack IDs and exact versions;
- relevant content hashes or equivalent immutable identity;
- stable definition IDs referenced by instances;
- migration policy/version where needed.

A save must not silently load against materially different definitions. Missing definitions require an explicit policy (migration, compatibility shim, recovery placeholder or refusal); never invent physical truth during loading.

## 7. Content diagnostics and authoring feedback

Provide diagnostics for:

- unused properties/capabilities;
- rules with no possible participant binding;
- conditions that are impossible under known ranges;
- effects with no registered consumer;
- unreachable event/stimulus definitions;
- conflicting rules;
- missing presentation assets;
- invalid transformations or quantity conservation;
- definitions that can never be instantiated;
- dependency and override conflicts.

Diagnostics should name the pack, file, definition ID, field and reason. A graph/report view can show which definitions feed which rules, effects and consumers.

## 8. Determinism and trust

Content packs are untrusted input even when they contain no executable code.

The loader must bound file size, collection size, nesting depth, numeric ranges, rule fan-out, process rates, event chains and other resource-sensitive dimensions.

All authoritative random outcomes use the host simulation's deterministic random contract. Pack load order and registry enumeration must not change outcomes accidentally.

## 9. Authoring workflow

A future mod author should be able to:

1. declare a pack and dependencies;
2. define a material or reuse an existing one;
3. define an object using forms, materials, parts and state axes;
4. derive or declare capabilities;
5. bind existing actions and interaction rules;
6. add new rules using supported triggers/predicates/resolutions/effects;
7. validate the pack and inspect diagnostics;
8. launch a run with the pack;
9. share the pack without changing the game executable.

The game should expose the same validation logic to internal content authors and external modders. There should not be a permissive "mod path" and a stricter "core path."

## 10. Acceptance scenarios

- A pack adds a new wooden bowl that can hold rainwater using existing container, capacity and exposure semantics.
- A pack adds a brittle ceramic object that responds to existing impact rules.
- A pack adds an animal profile that uses existing movement, feeding and stimulus-response primitives.
- A pack adds a new interaction using only already registered predicates, resolution policies and effects.
- A pack with an unknown effect operation is rejected with a precise diagnostic.
- A save identifies the pack versions required to reconstruct its content universe.

## 11. Non-goals for the first implementation

- arbitrary user scripts;
- runtime code hot-reloading;
- networked mod distribution/workshop;
- unrestricted patching of core definitions;
- dynamic changes to semantic schemas during an active run;
- guaranteed compatibility across every future game version.

The initial architecture should make these decisions possible later without pretending they are already solved.
