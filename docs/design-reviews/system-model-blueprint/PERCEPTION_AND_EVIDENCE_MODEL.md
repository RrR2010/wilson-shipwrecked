# Perception and Evidence Model

**Status: OPEN — proposal.**

## Responsibility
Transform accessible world stimuli into observer-relative evidence. Perception is constrained by position, senses, attention, occlusion, noise and time.

## Pipeline
World change or stimulus -> propagation/exposure -> sensory eligibility -> observer filter -> evidence record -> cognition.

## Evidence
Evidence may include observed entity/property, approximate location, movement, sound, source hypothesis, visible state, duration, clarity/confidence and provenance. It must not contain hidden causes unless the observer could perceive them.

## Rules
- Perception is not belief; evidence may be ambiguous or misattributed.
- Visibility and audibility depend on spatial/environmental conditions.
- Evidence may be partial, delayed or missed.
- The same event can be perceived differently by different observers.
- Attention prioritizes evidence but does not grant sensory access.
- Player UI knowledge must not leak to autonomous actors.

## Tests
Occluded events, distant sounds, rain masking sound, nighttime visibility, observers at different locations, delayed observation and identical events with different sensory access.