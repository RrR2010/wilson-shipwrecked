# Sensory and Perception Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Define how an actor receives observer-relative sensory evidence from the world. The model covers the five senses while allowing different species and actors to have different sensory capabilities and fidelity.

Sensory perception is a domain capability. The engine supplies spatial and physical observations through adapters; it does not own the meaning of what an actor perceives or knows.

## 2. Semantic pipeline

```text
World fact / process
  -> stimulus
  -> physical propagation or exposure
  -> sensory detection
  -> perceptual evidence
  -> attention and interpretation
  -> belief / memory / appraisal
```

Keep these concepts distinct:

- **Stimulus:** a world-originating signal or condition that could be sensed.
- **Propagation/exposure:** how the stimulus reaches an observer through space and environment.
- **Detection:** a modality-specific registration, possibly weak or ambiguous.
- **Evidence:** an observer-relative record of what was detected and with what quality.
- **Interpretation:** an inference about identity, source, meaning or cause.
- **Belief:** a cognition-owned claim that may be uncertain, incomplete or wrong.

The world may know the source and cause of a stimulus. The observer receives only what its sensory access supports.

## 3. Sensory modalities

### Vision
Relevant factors include field of view, distance, apparent size, illumination, contrast, occlusion, motion, visual clutter, observer orientation and attention. The domain consumes visibility and visual-feature observations from the spatial adapter and determines what evidence can be formed.

### Hearing
Relevant factors include source intensity, distance, direction estimate, propagation, occlusion, ambient noise, masking and recognizable sound patterns. Hearing can reveal an event without identifying its source.

### Smell
Represent odor emission, strength, diffusion, environmental transport (including wind where modeled), dilution, persistence and degradation. Initial implementations may use abstract odor fields or traces rather than fluid simulation.

### Touch
Touch requires contact or an explicitly modeled near-contact channel. Evidence may include pressure, texture, temperature, pain, resistance, vibration and surface properties. Physical body consequences remain owned by World/body domains.

### Taste
Taste is generally activated through ingestion or deliberate sampling. Evidence may include flavor qualities, freshness or contamination cues. It is not equivalent to authoritative nutritional or toxicity data.

## 4. Actor sensory profiles

Each actor/species may define:
- available modalities;
- sensitivity and range profiles;
- discriminable stimulus qualities;
- environmental vulnerabilities or advantages;
- modality-specific noise and uncertainty;
- optional attention or adaptation effects.

Do not require all actors to implement all five senses. Avoid hard-coded species branches in shared perception logic; use typed capability/content definitions.

## 5. Detection and evidence contract

A detection/evidence record should be able to express, as appropriate:
- observer and modality;
- stimulus or perceived subject reference, if identifiable;
- perceived qualities and approximate location/direction;
- time and duration;
- clarity, confidence or uncertainty;
- distance, occlusion, attenuation or noise context;
- direct, inferred or communicated provenance;
- whether identity/source is unknown or ambiguous.

Do not put hidden causes, exact coordinates or authoritative object state into evidence unless the modality and conditions justify that precision.

Detection quality is not the same as belief confidence. A clear sound can be confidently detected while its source is misidentified.

## 6. Engine and domain boundary

The engine/spatial adapter may provide:
- geometric visibility and occlusion queries;
- observer pose and field-of-view relationships;
- distance and reach/contact observations;
- sound propagation/attenuation estimates;
- environmental spatial fields or sampled values;
- collision/contact and presentation-side stimulus events.

The domain owns:
- sensory capability profiles;
- modality eligibility and interpretation of adapter observations;
- evidence construction and uncertainty;
- observer-relative access rules;
- consequences for cognition and behavior.

Use fidelity tiers:
1. **Abstract:** visible/hidden, audible/not audible, approximate range, contact, odor trace.
2. **Metric:** coordinates, distances, cones, occlusion, attenuation and sampled fields.
3. **Engine:** navigation geometry, actual scene visibility, audio propagation approximations, collisions and device/presentation constraints.

The same domain contracts should operate across tiers. Do not make headless simulation depend on a scene tree, renderer or audio device.

## 7. Attention and state

Attention may prioritize already accessible evidence; it must not create sensory access. Sleep, distraction, stress, injury, posture or active tasks may alter detection quality where supported by explicit actor state and rules.

Do not use one universal sensory multiplier when different modalities have different causes and constraints.

## 8. Tests

- Same event, different observer positions and occlusion.
- Visible movement without reliable identity.
- Nighttime or glare reducing visual clarity.
- Distant impact heard without source identification.
- Rain/wind/ambient activity masking sound.
- Odor trace leading toward, but not exactly locating, food.
- Contact reveals texture or temperature unavailable at a distance.
- Tasting reveals a quality without granting hidden nutritional facts.
- Sleeping or distracted observer misses an otherwise detectable stimulus.
- Two actors perceive the same event differently.
- Player UI knowledge never leaks into Wilson's evidence.
- Abstract, metric and engine adapters preserve domain semantics within declared tolerances.

## 9. Invariants

- No actor receives hidden World truth through perception.
- Sensory detection is not automatically correct interpretation.
- Attention cannot bypass sensory or spatial constraints.
- Evidence preserves uncertainty and provenance.
- Engine adapters provide physical observations; they do not own cognition.
- Different actors may have different sensory capabilities and evidence.
