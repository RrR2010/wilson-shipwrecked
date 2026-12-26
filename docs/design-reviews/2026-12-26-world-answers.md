Status: OPEN

# The world answers: shaking, kicking, blows and a thief that hides

- **Date:** 2026-12-26. **Base:** `origin/main` at `2b90561`. **Scene:** `scenes/first_island.tscn`.
- **Source:** the operator's notes after watching: too little reaction to what he does and to what the world does alone; forms, materials and states must show more; the least one expects is that he shakes a palm and that a coconut now and then lands on his head.
- **Contracts:** `DOMAIN_OPERATIONS.md` §15, `DOMAIN_MODEL.md` §5 and §7, `DOMAIN_CATALOGS.md` §18. Values: `GUARDS_AND_CALIBRATION.md` §11.20.

## Mechanism

1. **Plants and rocks have parts.** Two forms, `trunk` and `crown`, stand rooted: neither can be picked up, built with or cracked. Palms, bushes, stump, log and mussel rock are described by parts like anything else, so what can be done to them follows.
2. **Two verbs by traits.** `shakeable` is what has a trunk, is hollow or is round, up to size M. `kickable` is what is round and light, small and hard, a trunk, or large and hard. No act names a thing.
3. **What hangs.** `hangs_from` is a relation that is `loose` and `out_of_reach`. Fruit grows there first; nobody can touch it until it comes down, by itself or by a shake or a kick.
4. **What comes of it** are rules: loose things fall, light things fly off, heavy hard things hit back. A thing that falls or a thing kicked can also shatter, by the rules that were there.
5. **Blows.** Who stands under what falls is hit three times in ten. A leaf is not felt.
6. **Felt.** One new appraisal, `hurt`, tied to events. Pain, sickness, delight and pride are content. Delight follows how much the food relieved.
7. **Learned.** The blow belongs to the act that brought it on, so he expects harm from shaking or kicking things that look alike, also where nothing hangs: a wrong belief the ledger already allows. He is born believing that shaking brings down what hangs, and is tempted while something hangs and he still believes it. What came down also teaches what shaking gives.
8. **The thief.** Acts gained `but_not`, `unseen_within` and `hides`, profiles `roams`. It takes what Wilson is not near, and leaves it beside something big in another place. Wilson goes on believing it is where it was.

`WorldEvent.details` carries material, form, size, force and what it landed on, for sound.

## Measured

`tools/experience_trace/measure_behaviour.gd`, first island, 900 s, now with counts of what happened and what he felt. Numbers: see the table at the end.

## Left out

- The wreck, the cave, pools, spring, nest, roots, dew and tideline still have no parts: a kick at them says nothing yet.
- Stacking and balancing one thing on another so that it may fall: nothing makes him do it on purpose.
- Animals under what falls are not hit.
- Other actors' reactions to being seen with something in the beak.
- Poses and icons of shaking and kicking reuse those there are.
