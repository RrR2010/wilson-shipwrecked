# Process Model

**Status: OPEN — proposal.**

## Responsibility
Represent phenomena that persist and evolve over simulation time. A process has a lifecycle; an event only records that something occurred.

## Process definition
A process definition describes eligible subjects and scope; start conditions and initialization; state variables and progress; evolution law or bounded resolver; environmental inputs and dependencies; continuation, pause and termination conditions; outputs and typed consequences; cadence, precision and offline policy.

## Examples
Rain accumulation, evaporation, spoilage, ripening, combustion, decay, infestation, healing, growth, hunger progression and animal recovery.

## Runtime rules
- A process instance has stable identity and explicit lifecycle.
- Progress is based on simulation time, not render frames.
- Resolution is deterministic under the project's random contract.
- Updates are bounded and may be batched when safe.
- Dependencies are explicit; no process scans the entire world every frame.
- Outputs pass through authoritative mutation contracts.
- Paused, accelerated and offline time have defined semantics.

A process can produce events, but an event does not simulate the process. Persist process state when losing progress would change outcomes.