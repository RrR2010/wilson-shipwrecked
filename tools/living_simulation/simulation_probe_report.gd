extends RefCounted

## Bounded, human-readable stdout for the living-simulation probe.
## Keeps the default run within about 40 lines; the full detail lives in the log.

const CATEGORY_ORDER := ["decision", "action", "food", "weather", "chest", "drive"]
const EXTRA_KEYS_SKIPPED := ["step", "t", "cat", "kind"]


static func summary_lines(summary: Dictionary, simulated_seconds: float, matching_events: int, log_lines: int, log_path: String) -> PackedStringArray:
	var counts: Dictionary = summary.get("event_counts", {})
	var by_category := PackedStringArray()
	for category in CATEGORY_ORDER:
		by_category.append("%s=%d" % [category, int(counts.get(category, 0))])
	return PackedStringArray([
		"living simulation probe: %.1f simulated s, %d semantic steps (read-only)" % [simulated_seconds, int(summary.get("steps", 0))],
		"events in window: %d, written to log: %d" % [matching_events, log_lines],
		"events by category (all steps): %s" % " ".join(by_category),
		"intention switches: %d (most in any 10 s: %d)" % [int(summary.get("intention_switches", 0)), int(summary.get("max_switches_in_window", 0))],
		"intention-switch bursts (>=%d in 10 s): %d" % [4, int(summary.get("intention_burst_count", 0))],
		"time at maximum hunger: %.1f s (longest continuous %.1f s)" % [
			float(summary.get("hunger_max_seconds", 0.0)),
			float(summary.get("hunger_max_longest_seconds", 0.0)),
		],
		"actions: committed outcomes %d, completed %d, interrupted %d" % [
			int(summary.get("committed_outcomes", 0)),
			int(summary.get("completed_actions", 0)),
			int(summary.get("interrupted_actions", 0)),
		],
		"full log: %s" % log_path,
	])


static func event_lines(events: Array, max_lines: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for event in events:
		if lines.size() >= max_lines:
			break
		lines.append(event_line(event))
	return lines


static func event_line(event: Dictionary) -> String:
	var details := PackedStringArray()
	var keys := event.keys()
	keys.sort()
	for key in keys:
		if EXTRA_KEYS_SKIPPED.has(key):
			continue
		details.append("%s=%s" % [key, str(event[key])])
	return "t=%8.2f %-8s %-24s %s" % [float(event.t), event.cat, event.kind, " ".join(details)]
