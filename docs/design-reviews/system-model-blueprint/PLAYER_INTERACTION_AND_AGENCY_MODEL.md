# Player Interaction and Agency Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Represent the player as a distinct participant in the simulation and experience model. The player is not Wilson's cognition, and the player interface must not silently grant Wilson knowledge.

Player participation includes observation, direct action, indirect influence, configuration and deliberate non-intervention, depending on the game's design.

## 2. Player-facing capabilities

Model the available forms of participation explicitly:
- observe the world and receive presentation/UI information;
- issue direct commands where supported;
- manipulate objects or environment through validated interactions;
- create opportunities or influence priorities indirectly;
- configure or personalize the world, where supported;
- pause, accelerate or otherwise control simulation time, if supported;
- leave the world unattended and return later.

These are capability categories, not a commitment that every mode ships in the first release.

## 3. Separate knowledge and control

Maintain distinct boundaries:
- World truth is authoritative.
- Wilson receives only Wilson-accessible sensory evidence and communication.
- Player knowledge is derived from player-facing presentation and prior player experience.
- A player command is an intention/request, not a guaranteed physical outcome.
- UI affordances must reflect actual capabilities and valid interaction contracts.

The player may know something Wilson does not. Wilson may know something the player has not noticed. Neither knowledge store should overwrite the other.

## 4. Agency and feedback

A meaningful intervention should have:
- a legible opportunity or affordance;
- an understandable action or intent;
- validated execution;
- observable feedback;
- consequences that can persist or influence later events.

Not every player action needs to succeed. Failure should be attributable to understandable constraints where practical. Avoid fake agency: choices that appear meaningful but do not alter state, opportunity or interpretation.

## 5. Player profiles as test lenses

Do not define rigid universal personas. Use combinable dimensions and representative profiles:
- observer versus active intervener;
- explorer versus caretaker;
- experimenter versus routine-seeker;
- direct-control versus indirect-influence preference;
- short-session versus long-session play;
- high versus low tolerance for ambiguity;
- story-seeking versus system-mastery preference;
- creative/personalizing versus minimally interventionist play.

A profile is a test lens, not a permanent player identity or a rule that restricts what a player may do.

## 6. Acceptance scenarios

- Player sees an animal that Wilson has not detected.
- Wilson hears something the player cannot identify from the current view.
- Player intervention changes an opportunity but does not directly dictate Wilson's decision.
- Player command is rejected by physical constraints and receives understandable feedback.
- Player leaves; the world continues according to simulation policy.
- Player returns and can understand meaningful changes without receiving an exhaustive event dump.
- A passive observer can enjoy the simulation without constant required input.
- An active player can discover meaningful interventions without bypassing world rules.

## 7. Invariants

- Player cognition and Wilson cognition are separate.
- Player commands pass through explicit action/interaction contracts.
- UI knowledge does not leak into actor beliefs.
- Player agency is evaluated by meaningful consequences, not command count.
- The simulation remains coherent during player absence.
