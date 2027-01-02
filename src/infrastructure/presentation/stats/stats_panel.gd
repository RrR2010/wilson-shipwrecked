class_name StatsPanel
extends CanvasLayer

## The statistics of the run, hidden until asked for (key G). It keeps adding up while
## hidden, redraws once a second while shown, and copies or saves all of it as text.
## Presentation only: nothing here is read by the simulation.
##
## Example:
##   var stats := StatsPanel.new()
##   add_child(stats)
##   stats.build(words, "explorer, seed 1")
##   stats.add(stats.read(run, null, view, {}))
##   stats.toggle()

const Probe = preload("res://src/infrastructure/presentation/stats/stats_probe.gd")
const Stats = preload("res://src/infrastructure/presentation/stats/run_stats.gd")
const Report = preload("res://src/infrastructure/presentation/stats/stats_report.gd")
const View = preload("res://src/infrastructure/presentation/stats/stats_view.gd")
const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")

const CONFIG := "res://content/stats_look.json"
const RHYTHM := "res://src/infrastructure/presentation/stats/rhythm.json"
## Read only, to tell which feelings reach his face.
const FACES := "res://content/wilson_look.json"
const FOLDER := "user://stats"
const WIDTH := 780.0
const REFRESH_SECONDS := 1.0

var words
var stats
var header := ""
var panel := PanelContainer.new()
var view := View.new()
var tab := "summary"
var _note := Label.new()
var _scroll := ScrollContainer.new()
var _since := 0.0


func build(p_words, p_header: String) -> void:
	# 1. The data and a paper card on the right, over the picture.
	words = p_words
	header = p_header
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	var rhythm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RHYTHM))
	words.add("stats", rhythm.words)
	config.merge({"rhythm": rhythm.rules, "face": JSON.parse_string(FileAccess.get_file_as_string(FACES))})
	stats = Stats.new(config)
	layer = 3
	visible = false
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -WIDTH
	panel.offset_top = 66
	panel.offset_bottom = -90
	panel.offset_right = -12
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events = false
	panel.theme = _theme()
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)
	# 2. The tabs.
	var tabs := HFlowContainer.new()
	column.add_child(tabs)
	var group := ButtonGroup.new()
	for id in Report.TABS:
		var button := _button(tabs, words.of("stats", "tab_" + id), show_tab.bind(id))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = id == tab
	# 3. The drawing, which scrolls.
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(view)
	# 4. What can be done with it.
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override(&"font_size", 12)
	column.add_child(_note)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	_button(actions, words.of("stats", "copy"), copy)
	_button(actions, words.of("stats", "save"), save)
	_button(actions, words.of("stats", "close"), toggle)


## One finished step as plain data; safe to call from the thread that took the step.
func read(run, trace, seen: Dictionary, before: Dictionary) -> Dictionary:
	return Probe.read(run, trace, seen, before)


func add(sample: Dictionary) -> void:
	stats.add(sample)


func toggle() -> void:
	visible = not visible
	if visible:
		refresh()


func show_tab(id: String) -> void:
	tab = id
	_scroll.scroll_vertical = 0
	refresh()


func refresh() -> void:
	_since = 0.0
	view.show_blocks(Report.blocks(stats, words, tab))


func report() -> String:
	return Report.text(stats, words, header)


func copy() -> void:
	DisplayServer.clipboard_set(report())
	_note.text = words.of("stats", "copied")


## Writes the report to a new file under user:// and returns its path, or "".
func save() -> String:
	var path := "%s/wilson_resumo_%s.txt" % [FOLDER, Time.get_datetime_string_from_system().replace(":", "-")]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_note.text = words.of("stats", "not_saved")
		return ""
	file.store_string(report())
	file.close()
	_note.text = "%s %s" % [words.of("stats", "saved"), ProjectSettings.globalize_path(path)]
	return path


func _process(delta: float) -> void:
	_since += delta
	if visible and _since >= REFRESH_SECONDS:
		refresh()


## The ship's log book: cream pages in a leather cover, tabs like ribbons.
static func _theme() -> Theme:
	var theme := Theme.new()
	var page := Kit.patch(Color("#FBF4DF"), 14, 9.0)
	page.border_color = Color("#6E3F2C")
	page.set_content_margin_all(20)
	theme.set_stylebox(&"panel", &"PanelContainer", page)
	for state in [["normal", Kit.CANVAS], ["hover", Color.WHITE], ["pressed", Kit.SUN]]:
		var box := Kit.patch(state[1], 6, 2.0)
		box.shadow_size = 0
		box.set_content_margin_all(5)
		box.content_margin_left = 9
		box.content_margin_right = 9
		theme.set_stylebox(StringName(state[0]), &"Button", box)
	theme.default_font = Kit.hand()
	for colour in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(colour, &"Button", View.INK)
	theme.set_color(&"font_color", &"Label", View.INK)
	theme.set_font_size(&"font_size", &"Button", 15)
	return theme


func _button(row: Control, text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed)
	row.add_child(button)
	return button
