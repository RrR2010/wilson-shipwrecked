Status: OPEN

# Reading Wilson like a person: line of thought, a beat, two hands

- **Date:** 2026-12-26. **Base:** `origin/main` at `e97f263`. **Scene:** `scenes/first_island.tscn`.
- **Source:** the operator's notes after watching the first island. The five decisions at the end of the problem list are accepted; the numbers are for calibration.
- **Contracts:** `DOMAIN_OPERATIONS.md` §13 (attention and line of thought) and §15 (happenings, hands). Values: `GUARDS_AND_CALIBRATION.md` §11.19.

## Problem

He changes activity too fast to follow, carries too much, jumps between unrelated things across the island, stands idle without ever just wandering, and shows no reaction to what he causes.

Decided: a strong line of thought; a beat between activities; two hands; wandering and contemplating; intentions in the balloon.

## Before

`tools/experience_trace/measure_behaviour.gd`, first island, four seeds of 900 s for each profile, mean:

| | explorer | cautious | stubborn |
|---|---|---|---|
| activities per minute | 10.2 | 8.5 | 8.3 |
| next one starts in the step the last one ends | 75% | 58% | 59% |
| pause between two (s) | 2.2 | 3.7 | 3.7 |
| same thing as before | 30% | 34% | 31% |
| next one nearby | 77% | 83% | 82% |
| unrelated and far | 22% | 15% | 16% |
| metres walked between two | 5.3 | 4.0 | 4.3 |
| things in hand, mean / most | 3.0 / 6.3 | 1.8 / 3.5 | 2.6 / 4.3 |

## When the next decision was taken

From code and trace: he waited for the whole duration of an act, but chose and **started** the next activity in the very step the act ended. There was no time in the simulation for a reaction. The picture made it worse: it drew the pose of the end of each interval, half a second before that moment came, so the next pose replaced the last one before it had visibly ended. That is the bell followed at once by sleep.

## Why the broken crate moved nothing

No emotion was raised; none was hidden. A blow counted as something that happened (`struck`), and frustration listened only to misses and to finding nothing. The breaking was a separate event with no act and no actor on it, so learning ignored it and no appraisal looked at events nobody was named for.

## Mechanism

1. **Attention** (`AttentionStore`, saved). Moments that hold him one after the other: watch, take in, feel. While one lasts nothing is chosen. Threats end them; a pressing body shortens them.
2. **Reactions** come from the existing appraisals plus three: something changed before his eyes (the more often seen, the weaker), he found something out, he savoured something. Repeated tries that come to nothing raise frustration, and lower what he expects of trying again.
3. **Happenings** (`HappeningStore`, saved). An event may declare how long it takes to unfold. The World is already changed; the thing cannot be used, and he watches, until that time is over. The picture fits its fall or roll inside it.
4. **Hands.** Content says how many; what is bulky takes two. Taking one thing too many puts something down first, beside him.
5. **Line of thought.** A bounded worth reason for what shares a thing, purpose, kind or neighbourhood with his latest activities. It fades with time, with what came after, and with having had enough of one thing.
6. **Leisure.** Contemplating and strolling are ordinary candidates that give way to any pressure.
7. **Purpose** is read off the strongest reason and stands first in the balloon.

## Open for calibration

- He begins about as many activities per minute as before; each is now separate and nearer. If it still feels hurried, raise `attention.look_seconds` and `reaction_seconds`.
- Shouting at things, and drinking and eating in several small helpings, take up much of what he does.
