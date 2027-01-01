# Animal Behavior Model

**Status: OPEN — proposal.**

## Responsibility
Give animals autonomous behavior while reusing world, process, perception, interaction and consequence contracts.

## Capability tiers
1. Reactive: flee, approach, feed, drink, rest and respond to stimuli.
2. Opportunity-oriented: choose among food, water, shelter, territory and social opportunities.
3. Persistent dispositions: routes, preferences, routines and attachments.
4. Optional cognition: memory, learned associations and limited beliefs where species behavior justifies them.

Not every species requires every tier. Wilson's cognitive model is not the default template for all animals.

## Shared contracts
Animals are world entities and interaction participants. Their movement, needs, physical state and effects use common domain contracts. Behavior policies produce candidates; they do not mutate the world directly.

## Tests
Animal behavior without Wilson, competition, predator/prey, interrupted feeding, resource depletion, player disturbance, navigation constraints and species-specific capability limits.