extends SceneTree

# Architecture guard against content-specific code (issue #132, part of #131).
#
# Scans every .gd file under res://src and res://tools in sorted order and counts code words
# (identifier parts and string/StringName literal parts; comments ignored) that name a
# content term from tests/architecture/content_terms.txt. Counts per file may only shrink:
#   - a count above the committed baseline fails (new content-specific code);
#   - a count below the baseline also fails, so the baseline is tightened in the same change.
# A term written in quotes is a data id (relation type, weather, need): only an exact
# string literal counts, and only under src/.
# A line with `# PROTOTYPE(#<issue>): <reason>` is exempt, counted and printed. On a
# `class_name` line with no term it marks the whole file for removal (printed; it exempts
# nothing else).
#
# It also checks that every definition, state store and candidate source extends its
# abstract root directly.
#
# Tighten the baseline after removing violations (never raises a count; refuses if any count would rise):
#   <path-to-godot.exe> --headless --path . --script tests/headless/architecture_guard_test.gd -- --tighten-architecture-baseline
# One-time bootstrap only when the baseline file does not exist yet:
#   <path-to-godot.exe> --headless --path . --script tests/headless/architecture_guard_test.gd -- --initialize-architecture-baseline

const TERMS_PATH := "res://tests/architecture/content_terms.txt"
const BASELINE_PATH := "res://tests/architecture/content_baseline.txt"
const SCAN_ROOTS := ["res://src", "res://tools"]
const TIGHTEN_FLAG := "--tighten-architecture-baseline"
const INITIALIZE_FLAG := "--initialize-architecture-baseline"
const TIGHTEN_COMMAND := "godot --headless --path . --script tests/headless/architecture_guard_test.gd -- --tighten-architecture-baseline"

## File name suffix -> the abstract root such a file must extend.
const ROOTS := {
	"_definition.gd": "res://src/domain/content/content_definition.gd",
	"_store.gd": "res://src/domain/core/state_owner.gd",
	"_candidate_source.gd": "res://src/domain/cognition/decision_candidate_source.gd",
}
## Produces worth candidates from wants, not decision candidates.
const ROOTLESS: Array[String] = ["res://src/domain/cognition/search_candidate_source.gd"]

var _failures: Array[String] = []
var _literal_pattern: RegEx
var _camel_lower_upper: RegEx
var _camel_acronym: RegEx
var _token_pattern: RegEx
var _term_pattern: RegEx
var _marker_pattern: RegEx


func _init() -> void:
	_compile_patterns()
	if OS.get_cmdline_user_args().has(TIGHTEN_FLAG):
		_run_tighten()
		return
	if OS.get_cmdline_user_args().has(INITIALIZE_FLAG):
		_run_initialize()
		return
	_run_fixture_tests()
	_run_repository_guard()
	_run_root_guard()
	if _failures.is_empty():
		print("PASS architecture_guard_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL architecture_guard_test: %d failure(s)" % _failures.size())
	quit(1)


func _compile_patterns() -> void:
	_camel_lower_upper = RegEx.create_from_string("([a-z0-9])([A-Z])")
	_camel_acronym = RegEx.create_from_string("([A-Z]+)([A-Z][a-z])")
	_token_pattern = RegEx.create_from_string("[A-Za-z0-9_]+")
	_term_pattern = RegEx.create_from_string("^[a-z0-9]+(_[a-z0-9]+)*$")
	_literal_pattern = RegEx.create_from_string("\"([^\"\\\\]*)\"")
	_marker_pattern = RegEx.create_from_string("#\\s*PROTOTYPE\\(#(\\d+)\\):\\s*(\\S.*?)\\s*$")


# ---------------------------------------------------------------------------
# Scanning (pure functions over text; used by the repository run and by fixtures)
# ---------------------------------------------------------------------------

# Code part of one line: everything before a '#' that is outside a string literal.
func code_part(line: String) -> String:
	var quote := ""
	var escaped := false
	for i in range(line.length()):
		var c := line[i]
		if quote != "":
			if escaped:
				escaped = false
			elif c == "\\":
				escaped = true
			elif c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "#":
			return line.substr(0, i)
	return line


# Words of one identifier-like token: split on '_' and camelCase boundaries, lowercased.
func words_of_token(token: String) -> PackedStringArray:
	var spaced := _camel_lower_upper.sub(token, "$1_$2", true)
	spaced = _camel_acronym.sub(spaced, "$1_$2", true)
	var words := PackedStringArray()
	for part in spaced.to_lower().split("_", false):
		words.append(part)
	return words


func _contains_run(words: PackedStringArray, run: PackedStringArray) -> bool:
	if run.is_empty() or run.size() > words.size():
		return false
	for start in range(words.size() - run.size() + 1):
		var matched := true
		for k in range(run.size()):
			if words[start + k] != run[k]:
				matched = false
				break
		if matched:
			return true
	return false


# Number of code tokens in `code` that contain at least one content term as a whole-word run.
func count_term_hits(code: String, terms: Array) -> int:
	var hits := 0
	for token_match in _token_pattern.search_all(code):
		var words := words_of_token(token_match.get_string())
		for term in terms:
			if _contains_run(words, term):
				hits += 1
				break
	return hits


# Number of string literals in `code` that are exactly one of the data ids.
func count_literal_hits(code: String, literals: Array) -> int:
	var hits := 0
	for literal in _literal_pattern.search_all(code):
		if literals.has(literal.get_string(1)):
			hits += 1
	return hits


# Scans one source text. Returns {violations:int, violation_lines:Array, prototypes:Array, stale_prototypes:Array}.
func scan_source(text: String, path: String, terms: Array, literals: Array = []) -> Dictionary:
	var result := {"violations": 0, "violation_lines": [], "prototypes": [], "stale_prototypes": []}
	var lines := text.split("\n")
	for index in range(lines.size()):
		var raw := lines[index].rstrip("\r")
		var code := code_part(raw)
		var hits := count_term_hits(code, terms)
		if path.begins_with("src/"):
			hits += count_literal_hits(code, literals)
		var marker := _marker_pattern.search(raw.substr(code.length()))
		if hits == 0:
			if marker != null and code.begins_with("class_name "):
				result.prototypes.append({
					"path": path, "line": index + 1, "issue": marker.get_string(1),
					"reason": marker.get_string(2), "hits": 0,
				})
			elif marker != null:
				result.stale_prototypes.append({"path": path, "line": index + 1, "issue": marker.get_string(1)})
			continue
		if marker != null:
			result.prototypes.append({
				"path": path,
				"line": index + 1,
				"issue": marker.get_string(1),
				"reason": marker.get_string(2),
				"hits": hits,
			})
		else:
			result.violations += hits
			result.violation_lines.append({"path": path, "line": index + 1, "hits": hits})
	return result


# Compares counts with the baseline. Returns the failure messages (empty = pass).
func compare_to_baseline(counts: Dictionary, baseline: Dictionary) -> Array[String]:
	var failures: Array[String] = []
	var keys: Array = counts.keys()
	for key in baseline.keys():
		if not keys.has(key):
			keys.append(key)
	keys.sort()
	for key in keys:
		var count: int = counts.get(key, 0)
		var allowed: int = baseline.get(key, 0)
		if count > allowed:
			failures.append("%s: %d content-term violation(s), baseline allows %d. Remove the content-specific name, or mark the line `# PROTOTYPE(#<issue>): <reason>`." % [key, count, allowed])
		elif count < allowed:
			failures.append("%s: %d violation(s) but baseline records %d. Tighten the baseline: %s" % [key, count, allowed, TIGHTEN_COMMAND])
	return failures


# Lowers baseline entries to the current counts. Never raises a count.
# Returns {ok:bool, errors:Array[String], baseline:Dictionary}.
func tighten(counts: Dictionary, baseline: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var tightened := {}
	for key in counts.keys():
		var count: int = counts[key]
		if count > baseline.get(key, 0):
			errors.append("%s: %d violation(s) exceed baseline %d; fix the new content-specific name instead of tightening" % [key, count, baseline.get(key, 0)])
		elif count > 0:
			tightened[key] = count
	return {"ok": errors.is_empty(), "errors": errors, "baseline": tightened}


func parse_terms(text: String) -> Dictionary:
	var terms: Array = []
	var literals: Array = []
	var seen := {}
	var errors: Array[String] = []
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var quoted := line.length() > 2 and line.begins_with("\"") and line.ends_with("\"")
		if quoted:
			line = line.substr(1, line.length() - 2)
		if _term_pattern.search(line) == null:
			errors.append("invalid content term '%s': use lowercase words joined by '_'" % line)
			continue
		if seen.has(line):
			errors.append("duplicate content term '%s'" % line)
			continue
		seen[line] = true
		if quoted:
			literals.append(line)
		else:
			terms.append(PackedStringArray(line.split("_", false)))
	return {"terms": terms, "literals": literals, "errors": errors}


func parse_baseline(text: String) -> Dictionary:
	var counts := {}
	var errors: Array[String] = []
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(" ", true, 1)
		if parts.size() != 2 or not parts[0].is_valid_int() or int(parts[0]) < 1:
			errors.append("invalid baseline line '%s': expected '<positive count> <path>'" % line)
			continue
		if counts.has(parts[1]):
			errors.append("duplicate baseline path '%s'" % parts[1])
			continue
		counts[parts[1]] = int(parts[0])
	return {"counts": counts, "errors": errors}


func format_baseline(counts: Dictionary) -> String:
	var lines := PackedStringArray([
		"# Architecture guard baseline: content-term violations per file (issue #132).",
		"# Format: <count> <path relative to res://>. Counts may only shrink; a count below its",
		"# entry fails until this file is tightened. Regenerate with the command in",
		"# tests/headless/architecture_guard_test.gd (never raises a count).",
	])
	var keys: Array = counts.keys()
	keys.sort()
	for key in keys:
		if counts[key] > 0:
			lines.append("%d %s" % [counts[key], key])
	return "\n".join(lines) + "\n"


# Scans every .gd file under SCAN_ROOTS in sorted order.
# Returns {files:int, counts:Dictionary, prototypes:Array, stale_prototypes:Array, violation_lines:Array}.
func scan_repository(parsed: Dictionary) -> Dictionary:
	var files: Array[String] = []
	for root in SCAN_ROOTS:
		_collect_gd_files(root, files)
	files.sort()
	var summary := {"files": files.size(), "counts": {}, "prototypes": [], "stale_prototypes": [], "violation_lines": []}
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var relative := path.trim_prefix("res://")
		var result := scan_source(text, relative, parsed.terms, parsed.literals)
		if result.violations > 0:
			summary.counts[relative] = result.violations
		summary.prototypes.append_array(result.prototypes)
		summary.stale_prototypes.append_array(result.stale_prototypes)
		summary.violation_lines.append_array(result.violation_lines)
	return summary


func _collect_gd_files(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_failures.append("architecture guard cannot open %s" % dir_path)
		return
	var file_names := dir.get_files()
	file_names.sort()
	for file_name in file_names:
		if file_name.get_extension() == "gd":
			out.append(dir_path + "/" + file_name)
	var directory_names := dir.get_directories()
	directory_names.sort()
	for directory_name in directory_names:
		if not directory_name.begins_with("."):
			_collect_gd_files(dir_path + "/" + directory_name, out)


func _load_terms() -> Dictionary:
	if not FileAccess.file_exists(TERMS_PATH):
		_failures.append("missing content terms file %s" % TERMS_PATH)
		return {"terms": [], "literals": []}
	var parsed := parse_terms(FileAccess.get_file_as_string(TERMS_PATH))
	for error in parsed.errors:
		_failures.append("content terms: %s" % error)
	return parsed


func _load_baseline() -> Dictionary:
	if not FileAccess.file_exists(BASELINE_PATH):
		_failures.append("missing baseline file %s" % BASELINE_PATH)
		return {}
	var parsed := parse_baseline(FileAccess.get_file_as_string(BASELINE_PATH))
	for error in parsed.errors:
		_failures.append("baseline: %s" % error)
	return parsed.counts


# ---------------------------------------------------------------------------
# Regeneration / tightening (run with the --tighten-architecture-baseline user argument)
# ---------------------------------------------------------------------------

func _run_tighten() -> void:
	var terms := _load_terms()
	var baseline := _load_baseline()
	if not _failures.is_empty():
		_report_and_quit("architecture guard tighten")
		return
	var summary := scan_repository(terms)
	var outcome := tighten(summary.counts, baseline)
	if not outcome.ok:
		for error in outcome.errors:
			push_error(error)
		print("REFUSED architecture baseline tighten: a count would rise; the baseline was not written")
		quit(1)
		return
	var file := FileAccess.open(BASELINE_PATH, FileAccess.WRITE)
	if file == null:
		print("FAIL architecture baseline: cannot write %s" % BASELINE_PATH)
		quit(1)
		return
	file.store_string(format_baseline(outcome.baseline))
	file.close()
	print("TIGHTENED architecture baseline: %d -> %d violation(s) across %d file(s)" % [_total(baseline), _total(outcome.baseline), outcome.baseline.size()])
	quit(0)


# One-time bootstrap: writes the baseline from the current tree, only when no baseline file exists.
func _run_initialize() -> void:
	if FileAccess.file_exists(BASELINE_PATH):
		print("REFUSED architecture baseline initialize: %s already exists; use --tighten-architecture-baseline" % BASELINE_PATH)
		quit(1)
		return
	var summary := scan_repository(_load_terms())
	if not _failures.is_empty():
		_report_and_quit("architecture guard initialize")
		return
	var file := FileAccess.open(BASELINE_PATH, FileAccess.WRITE)
	if file == null:
		print("FAIL architecture baseline: cannot write %s" % BASELINE_PATH)
		quit(1)
		return
	file.store_string(format_baseline(summary.counts))
	file.close()
	print("INITIALIZED architecture baseline: %d violation(s) across %d file(s)" % [_total(summary.counts), summary.counts.size()])
	quit(0)


func _total(counts: Dictionary) -> int:
	var total := 0
	for key in counts.keys():
		total += int(counts[key])
	return total


func _report_and_quit(label: String) -> void:
	for failure in _failures:
		push_error(failure)
	print("FAIL %s: %d failure(s)" % [label, _failures.size()])
	quit(1)


# ---------------------------------------------------------------------------
# Repository guard
# ---------------------------------------------------------------------------

func _run_repository_guard() -> void:
	var terms := _load_terms()
	var baseline := _load_baseline()
	if not _failures.is_empty():
		return
	var summary := scan_repository(terms)
	for failure in compare_to_baseline(summary.counts, baseline):
		_failures.append(failure)
	for entry in summary.stale_prototypes:
		print("WARNING architecture guard: %s:%d has PROTOTYPE(#%s) but no content term; remove the marker" % [entry.path, entry.line, entry.issue])
	print("ARCHITECTURE GUARD: %d file(s) scanned, %d term(s), baseline total %d, violations %d, PROTOTYPE lines %d" % [
		summary.files,
		terms.terms.size() + terms.literals.size(),
		_total(baseline),
		_total(summary.counts),
		summary.prototypes.size(),
	])
	for entry in summary.prototypes:
		print("PROTOTYPE #%s %s:%d (%d term hit(s)): %s" % [entry.issue, entry.path, entry.line, entry.hits, entry.reason])


# Every domain definition, store and candidate source extends its root directly, so the
# hierarchy stays one level deep.
func _run_root_guard() -> void:
	var files: Array[String] = []
	_collect_gd_files("res://src/domain", files)
	var checked := 0
	for path in files:
		for suffix in ROOTS:
			var root: String = ROOTS[suffix]
			if not path.ends_with(suffix) or path == root or ROOTLESS.has(path):
				continue
			checked += 1
			var base = load(path).get_base_script()
			if base == null or base.resource_path != root:
				_failures.append("%s must extend %s" % [path.trim_prefix("res://"), root.trim_prefix("res://")])
	_expect_true(checked > 0, "the root guard found files to check")


# ---------------------------------------------------------------------------
# Fixture tests of the guard logic (in-memory text, no repository access)
# ---------------------------------------------------------------------------

func _run_fixture_tests() -> void:
	var terms := [PackedStringArray(["shelter"]), PackedStringArray(["food", "patch"]), PackedStringArray(["gerald"])]

	# Matching: whole words, identifier parts, string literals, camelCase; comments and '#' inside strings.
	var matching := scan_source("var a := _shelter_ref\nvar b := food_patch_001\nvar c := \"gerald\"\nvar d := ShelterVisual.new()\n", "src/fixture.gd", terms)
	_expect_equal(matching.violations, 4, "identifier parts, string literals and camelCase words match")
	var non_matching := scan_source("var shelters := sheltered_count\nvar patchy := food\n", "src/fixture.gd", terms)
	_expect_equal(non_matching.violations, 0, "plural, prefixed and generic words do not match")
	var comments := scan_source("# shelter in a comment\nvar x := 1 # gerald note\n", "src/fixture.gd", terms)
	_expect_equal(comments.violations, 0, "comments are ignored")
	var hash_in_string := scan_source("var s := \"a#b\" + _gerald_ref\n", "src/fixture.gd", terms)
	_expect_equal(hash_in_string.violations, 1, "a '#' inside a string literal is not a comment")

	# New violation fails against a baseline that allowed fewer.
	var grown := scan_source("var a := _shelter_ref\nvar b := _shelter_ref\n", "src/fixture.gd", terms)
	var grown_failures := compare_to_baseline({"src/fixture.gd": grown.violations}, {"src/fixture.gd": 1})
	_expect_equal(grown_failures.size(), 1, "a new violation above the baseline fails")
	_expect_true(grown_failures.size() == 1 and grown_failures[0].contains("baseline allows 1"), "over-baseline failure names the allowed count")
	var new_file_failures := compare_to_baseline({"src/new_file.gd": 1}, {})
	_expect_equal(new_file_failures.size(), 1, "a new file with a violation fails")

	# Marker allows a line; it is counted as a prototype, not a violation.
	var marked := scan_source("var a := _shelter_ref # PROTOTYPE(#140): temporary probe\n", "src/fixture.gd", terms)
	_expect_equal(marked.violations, 0, "PROTOTYPE marker exempts the line")
	_expect_equal(marked.prototypes.size(), 1, "PROTOTYPE marker is counted")
	_expect_equal(marked.prototypes[0].issue, "140", "PROTOTYPE marker records the issue number")
	_expect_true(compare_to_baseline({"src/fixture.gd": marked.violations}, {}).is_empty(), "marked line passes with an empty baseline")
	var malformed := scan_source("var a := _shelter_ref # PROTOTYPE: no issue\nvar b := 1 # PROTOTYPE(#): no number\n", "src/fixture.gd", terms)
	_expect_equal(malformed.violations, 1, "a marker without an issue number does not exempt the line")
	var stale := scan_source("var a := 1 # PROTOTYPE(#140): nothing here\n", "src/fixture.gd", terms)
	_expect_equal(stale.stale_prototypes.size(), 1, "a marker on a line without a term is reported as stale")

	# Shrink requires a baseline update; tightening lowers but never raises.
	var shrunk_failures := compare_to_baseline({"src/fixture.gd": 2}, {"src/fixture.gd": 3})
	_expect_equal(shrunk_failures.size(), 1, "a count below the baseline fails until tightened")
	_expect_true(shrunk_failures.size() == 1 and shrunk_failures[0].contains("Tighten the baseline"), "shrink failure tells how to tighten")
	var tightened := tighten({"src/fixture.gd": 2}, {"src/fixture.gd": 3})
	_expect_true(tightened.ok, "tighten accepts a lower count")
	_expect_equal(tightened.baseline, {"src/fixture.gd": 2}, "tighten records the lower count")
	_expect_true(compare_to_baseline({"src/fixture.gd": 2}, tightened.baseline).is_empty(), "tightened baseline passes")
	var raised := tighten({"src/fixture.gd": 3}, {"src/fixture.gd": 2})
	_expect_true(not raised.ok, "tighten refuses a count that would rise")
	_expect_equal(raised.baseline, {}, "refused tighten produces no baseline")
	var cleared := tighten({"src/fixture.gd": 0}, {"src/fixture.gd": 1})
	_expect_equal(cleared.baseline, {}, "tighten drops entries that reach zero")

	# Data ids count only as exact string literals under src/.
	var ids := parse_terms("\"held_by\"\n\"rain\"\n")
	_expect_equal(ids.literals, ["held_by", "rain"], "quoted terms are literal ids")
	_expect_equal(ids.terms.size(), 0, "a quoted term is not an identifier term")
	var source := "var held_by := rain\nvar a := &\"held_by\"\nvar b := \"rain\" # \"rain\"\nvar c := \"rainy %s held_by\"\n"
	_expect_equal(scan_source(source, "src/fixture.gd", [], ids.literals).violations, 2, "exact literals only")
	_expect_equal(scan_source(source, "tools/fixture.gd", [], ids.literals).violations, 0, "tools may name data ids")
	var file_mark := scan_source("class_name Old # PROTOTYPE(#156): goes away\nvar a := _shelter_ref\n", "src/fixture.gd", terms)
	_expect_true(file_mark.prototypes.size() == 1 and file_mark.stale_prototypes.is_empty(), "a class_name line marks the file")
	_expect_equal(file_mark.violations, 1, "a file mark exempts nothing else")

	# Stale entry for a file that no longer violates fails.
	_expect_equal(compare_to_baseline({}, {"src/gone.gd": 1}).size(), 1, "a stale baseline entry fails")

	# Baseline and term files round-trip and reject malformed input.
	var counts := {"tools/b.gd": 4, "src/a.gd": 1, "src/zero.gd": 0}
	var round_trip := parse_baseline(format_baseline(counts))
	_expect_equal(round_trip.counts, {"src/a.gd": 1, "tools/b.gd": 4}, "baseline format round-trips without zero entries")
	_expect_equal(round_trip.errors.size(), 0, "formatted baseline parses without errors")
	_expect_equal(parse_baseline("x src/a.gd\n0 src/b.gd\n").errors.size(), 2, "baseline rejects non-numeric and zero counts")
	_expect_equal(parse_terms("# comment\nshelter\nfood_patch\n").terms.size(), 2, "term file ignores comments and loads terms")
	_expect_equal(parse_terms("Shelter\nfood patch\nshelter\nshelter\n").errors.size(), 3, "term file rejects uppercase, spaces and duplicates")


# ---------------------------------------------------------------------------

func _expect_true(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _expect_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])
