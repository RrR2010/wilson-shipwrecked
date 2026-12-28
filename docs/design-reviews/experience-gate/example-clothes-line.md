# Example: the gust on the clothes line (filled)

> Illustration of the format. The sequences are hand-written from story 4.1 of the [specification](../2026-12-28-interaction-and-mind-spec.md), and the three reviews were **written by the author, not by independent runs**. They approve nothing.

## 0. Header

| Field | Value |
|---|---|
| Case | example-clothes-line |
| Commit and content version | none: not built |
| Seed and profile | none |
| Source | hand-written |
| Versions | A = gust with a warning, one loose knot; B = the cloth drops with no warning; order shown: A, B |
| Alarm | none |

## 1. SEEN

**Before:** two days ago he built two posts and tied a line. Yesterday a wet cloth dried on it and he looked pleased.
**Familiarity:** first time the line fails. **Player can:** nothing in this version.

**A**

| Time | On screen | Sound | How |
|---|---|---|---|
| 0:00 | He sits by the camp, a coconut in hand; cloth on the line | waves | now |
| 0:04 | Leaves shake hard; grass bends one way | rustle rising | missing |
| 0:08 | He looks up at the leaves | | now |
| 0:12 | One end of the line slips off its post; the cloth swings, then flies | flap, snap | like a falling thing |
| 0:14 | Cloth lands in the pool | splash | now |
| 0:15 | He stands, arms out, looking at the pool, then at the sky; balloon: cloud | short complaint | like frustration |
| 0:22 | Walks to the pool, takes the cloth, wrings it | water | now |
| 0:30 | Looks at the loose end of the line; ties it, slower than the first time | | like tie |

**B**

| Time | On screen | Sound | How |
|---|---|---|---|
| 0:00 | He sits by the camp; cloth on the line | waves | now |
| 0:12 | The cloth is on the ground | | now |
| 0:15 | He stands and picks it up; balloon: cloth | | now |
| 0:22 | Puts it back on the line | | now |

## 2. CAUSE

| Time | World | Mind |
|---|---|---|
| 0:00 | weather storm; the tie was set while energy was low: `loose` | intention: eat; goal `clothes_line` reached |
| 0:04 | occurrence `gust`, warning 8 s | hears it |
| 0:12 | rule `gust_takes_loose_cloth`: unrelate, move | |
| 0:15 | `taint` none; cloth soaked | frustration 0.4; blames `weather`, not the knot |
| 0:30 | tie holds | repair offered by the goal; stake 0.38 |

**Hypothesis:** the player sees the weather coming, sees what gave way, and wonders whether he will notice it was the knot.
**Lenses:** watcher, builder.

## 3. Repetitions

Not available: first time. The longevity review needs three occurrences; with one it can only judge the design.

## 4. Unknowns

Camera distance; whether the loose end is visible at that distance; whether the rustle sound exists.

## Reviews (illustrative)

**Spectator.** 1. A: the wind blew his washing into the pool. B: the cloth fell; I cannot tell why. 2. To keep the cloth dry. 3. A at 0:15, the look at the sky. 4. B at 0:12, lost the thread. 5. That he ties it better. 6. A: I saw it coming. 7. A promising, B revise. 8. Medium.

**Contrarian.** 1. A 0:04 to 0:08: the warning is `missing`, so today A plays almost like B with a splash. 2. That the wind took a well-tied cloth: unfair. 3. Cut B. 4. The knot was loose from tiredness two days ago; nothing on screen ever said so. 5. A player could enjoy the splash and never learn the cause, so the hypothesis would be false and the case would still pass. 6. Show the loose end flapping for a few seconds before the gust. 7. A visible loose end at camera distance. 8. Conditional, medium.

**Longevity.** 1. Only one occurrence. 2. A third identical fall would be noise. 3. It builds on the line if he ties better after it. 4. The one moment the weather touches his work. 5. A, because it can end differently: hold, partial, fly. 6. Let the knot he learned to tie hold the next time, on screen. 7. Conditional, low.

**Synthesis.** A over B. Outcome `conditional`: the warning gust and a visible loose end are needed before A does what it claims. Disagreement: the spectator calls A promising without knowing about the knot; the contrarian says the knot is the point and is invisible.
