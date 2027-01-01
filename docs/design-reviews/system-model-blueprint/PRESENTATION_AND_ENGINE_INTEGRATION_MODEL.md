# Presentation and Engine Integration Model

**Status: OPEN — proposal.**

## Responsibility
Translate authoritative simulation state and action lifecycle into spatial embodiment, animation, audio, effects, camera and UI without making presentation authoritative.

## Separate clocks
- Simulation clock: causal world time.
- Action clock: semantic progress and interruption.
- Render clock: frame presentation.
- Animation/audio clocks: playback and synchronization.

Define their relationship during pause, speed changes, slow motion and skipped frames.

## Action embodiment
An action may declare presentation phases or cues (approach, reach, contact, commit, recovery). The semantic commit point belongs to action execution, not an animation callback. Animation may align visually with commit, but missing/delayed animation must not duplicate or prevent authoritative resolution.

## Spatial bridge
Engine adapters provide position, navigation, collision, line-of-sight and sensory inputs through explicit interfaces. The domain kernel consumes stable values and returns intents/targets; it does not depend on Node paths or scene-tree timing.

## Player
Player commands enter as validated external intentions or world interactions with explicit authority. UI selection must not grant Wilson knowledge. Player actions can affect world, actors and opportunities and must be included in simulation tests.

## Risks
Logical/visual position divergence, animation commit races, audio cues after interruption, movement speed mismatch, inaccessible targets, perception mismatch, frame-rate dependence and player command latency.