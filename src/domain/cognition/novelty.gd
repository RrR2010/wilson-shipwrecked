class_name Novelty
extends RefCounted

## Repeating loses its fun: how much of its relief of boredom something still gives
## after it was done or met `times` before (a count that may fade with time). This is
## the one place of that rule, to be replaced by the importance measure
## (design-reviews/2026-12-26-long-term-fun-and-content.md §4.1).


static func worth_left(times: float) -> float:
	return 1.0 / (1.0 + maxf(0.0, times))
