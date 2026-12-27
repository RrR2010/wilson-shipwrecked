class_name GameMenu
extends Node

## The shell around the game (presentation only): title screen, pause, settings
## (volume by category) and the list of controls, in Portuguese. It holds the game
## scene as a child and only asks it for speed, camera, panels and sound levels;
## nothing here is read by the simulation.
##
## Esc opens the pause, goes back one page and resumes. With the statistics open,
## Esc closes them first, as before.
##
## Example (what `res://scenes/game.tscn` does):
##   var menu := GameMenu.new()
##   menu.game_scene = load(path_of_the_game_scene)
##   add_child(menu)
##   menu.show_page(&"settings")

const Game = preload("res://src/infrastructure/presentation/diorama/diorama.gd")
const Scale = preload("res://src/infrastructure/presentation/menu/screen_scale.gd")
const WORDS := "res://src/infrastructure/presentation/menu/menu_words.json"
const INK := Color("#2B2320")
const PAPER := Color(1.0, 0.99, 0.96, 0.95)
const ACCENT := Color("#EBC23C")
const WIDTH := 380.0
## A window lower than this (a phone held sideways) gets a tighter card.
const LOW_WINDOW := 500.0
## One slider each: "" is the master volume, else the audio bus it turns.
const CATEGORIES: Array[String] = ["", "World", "Voice", "Ambience"]

@export var game_scene: PackedScene

var game: Game
## The page shown, or "" while playing.
var page: StringName = &""
var started := false
## Category -> HSlider, filled while the settings are shown.
var sliders: Dictionary = {}

var _text: Dictionary = {}
## Where "back" returns to: the title or the pause.
var _home: StringName = &"title"
var _held_speed := 1.0
var _shade := ColorRect.new()
var _frame := MarginContainer.new()
var _card := PanelContainer.new()
var _open: Button
var _mute_box: CheckButton
var _low := false


func _ready() -> void:
	# 0. The size of the interface first: the camera and the pages measure the window.
	Scale.follow(get_window())
	# 1. The game first; if its run did not start there is nothing to put a menu on.
	game = game_scene.instantiate()
	add_child(game)
	if game.view.is_empty():
		return
	_text = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	# 2. A layer over everything, with the button that opens the pause (needed on touch).
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var theme := _theme()
	_open = _button(layer, "menu", open_pause)
	_open.focus_mode = Control.FOCUS_NONE
	_open.theme = theme
	_open.position = Vector2(18, 18)
	# 3. The menu: a shade that keeps the pointer and the wheel from the camera, and a card.
	_shade.color = Color(0.05, 0.12, 0.16, 0.35)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_force_pass_scroll_events = false
	_shade.theme = theme
	layer.add_child(_shade)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(_frame)
	_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_frame.add_child(_card)
	open_title()


## The first screen: the whole map behind, still, without the game's own panels.
func open_title() -> void:
	_hold()
	_home = &"title"
	_show_game_panels(false)
	game.statistics.visible = false
	game.tuning.visible = false
	game.eye.show_everything()
	game.eye.place_now()
	show_page(&"title")


func open_pause() -> void:
	_hold()
	_home = &"pause"
	show_page(&"pause")


## Leaves the menu: from the title the game begins at 1×, from the pause it goes on
## at the speed it had.
func play() -> void:
	if _home == &"title":
		_show_game_panels(true)
		game.eye.follow()
		_held_speed = 1.0
		started = true
	page = &""
	_shade.visible = false
	_open.visible = true
	game.eye.set_process(true)
	game.set_speed(_held_speed)


## Draws page `id`: "title", "pause", "settings" or "controls".
func show_page(id: StringName) -> void:
	# 1. An empty card, at the left on the title so that the map shows.
	page = id
	_shade.visible = true
	_open.visible = false
	sliders.clear()
	_low = get_viewport().get_visible_rect().size.y < LOW_WINDOW
	for side in ["left", "top", "right", "bottom"]:
		_frame.add_theme_constant_override("margin_" + side, 10 if _low else 32)
	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if _home == &"title" else Control.SIZE_SHRINK_CENTER
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 5 if _low else 10)
	_card.add_child(column)
	_label(column, _text["menu"][String(id)], 22 if _low else 28)
	# 2. What each page holds.
	match id:
		&"title":
			_button(column, "continue" if started else "start", play)
		&"pause":
			_button(column, "continue", play)
		&"settings":
			_fill_settings(column)
		&"controls":
			_fill_controls(column)
	# 3. The ways out of it; a page in a browser cannot quit.
	if id in [&"title", &"pause"]:
		_button(column, "settings", show_page.bind(&"settings"))
		_button(column, "controls", show_page.bind(&"controls"))
		if id == &"pause":
			_button(column, "home", open_title)
		if not OS.has_feature("web"):
			_button(column, "quit", get_tree().quit)
	else:
		_button(column, "back", show_page.bind(_home))
	# 4. The keyboard starts on the first control.
	var reachable := column.find_children("*", "Control", true, false).filter(func(control): return control.focus_mode == Control.FOCUS_ALL)
	_focus.call_deferred(reachable[0])


## The volume of a category of CATEGORIES, 0 to 1.
func volume_of(category: String) -> float:
	return game.sound.volume if category == "" else float(game.sound.levels[category])


## Sets and keeps it; turning one up also ends the mute.
func set_volume(category: String, value: float) -> void:
	if category == "":
		game.sound.set_volume(value)
	else:
		game.sound.set_level(category, value)
	if value > 0.0 and game.sound.muted:
		set_muted(false)


func set_muted(muted: bool) -> void:
	game.sound.set_muted(muted)
	game.panel.show_muted(muted)
	if is_instance_valid(_mute_box):
		_mute_box.set_pressed_no_signal(muted)


func _shortcut_input(event: InputEvent) -> void:
	if not event is InputEventKey or _text.is_empty():
		return
	var escape: bool = event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	# 1. Playing: Esc opens the pause, unless the statistics are open (Esc closes them).
	if page == &"":
		if escape and not game.statistics.visible:
			get_viewport().set_input_as_handled()
			open_pause()
		return
	# 2. In the menu no key reaches the game; Esc resumes or goes back one page.
	get_viewport().set_input_as_handled()
	if not escape:
		return
	if page == &"pause":
		play()
	elif page != &"title":
		show_page(_home)


## Deferred: another page may have replaced this control by then.
func _focus(control) -> void:
	if is_instance_valid(control) and control.is_visible_in_tree():
		control.grab_focus()


## Stops time and the camera's keys, keeping the speed to return to.
func _hold() -> void:
	if page == &"":
		_held_speed = game.speed
	game.set_speed(0.0)
	game.eye.set_process(false)


func _show_game_panels(shown: bool) -> void:
	game.panel.visible = shown
	game.markers.visible = shown


func _fill_settings(column: VBoxContainer) -> void:
	# One row per category (name, slider, percent), then the mute.
	_label(column, _text["menu"]["volume"], 19)
	for category in CATEGORIES:
		var row := HBoxContainer.new()
		column.add_child(row)
		_label(row, _text["volume"]["master" if category == "" else category], 16).custom_minimum_size.x = 130
		var slider := HSlider.new()
		slider.max_value = 100.0
		slider.step = 5.0
		slider.custom_minimum_size = Vector2(160, 30 if _low else 36)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.set_value_no_signal(volume_of(category) * 100.0)
		row.add_child(slider)
		var percent := _label(row, "%d%%" % slider.value, 16)
		percent.custom_minimum_size.x = 48
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slider.value_changed.connect(func(value: float):
			set_volume(category, value / 100.0)
			percent.text = "%d%%" % value)
		sliders[category] = slider
	_mute_box = CheckButton.new()
	_mute_box.text = _text["menu"]["mute"]
	_mute_box.button_pressed = game.sound.muted
	_mute_box.toggled.connect(set_muted)
	column.add_child(_mute_box)


func _fill_controls(column: VBoxContainer) -> void:
	# A list that scrolls in a low window: per group, keys beside what they do.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(560, clampf(get_viewport().get_visible_rect().size.y - 240.0, 180.0, 420.0))
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for group in _text["controls"]:
		_label(list, group["title"], 19)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override(&"h_separation", 24)
		list.add_child(grid)
		for pair in group["keys"]:
			_label(grid, pair[0], 15).custom_minimum_size.x = 280
			_label(grid, pair[1], 15)


func _label(into: Node, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	into.add_child(label)
	return label


func _button(into: Node, word: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = _text["menu"][word]
	button.custom_minimum_size = Vector2(88, 36 if _low else 44)
	button.pressed.connect(pressed)
	into.add_child(button)
	return button


static func _theme() -> Theme:
	var theme := Theme.new()
	var paper := _box(PAPER, 14)
	paper.set_content_margin_all(16)
	theme.set_stylebox(&"panel", &"PanelContainer", paper)
	for state in [[&"normal", Color("#F1E9DA")], [&"hover", Color("#FFF6E0")], [&"pressed", ACCENT]]:
		theme.set_stylebox(state[0], &"Button", _box(state[1], 8))
	var focus := _box(Color.TRANSPARENT, 8)
	focus.set_border_width_all(2)
	focus.border_color = INK
	theme.set_stylebox(&"focus", &"Button", focus)
	for colour in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		theme.set_color(colour, &"Button", INK)
		theme.set_color(colour, &"CheckButton", INK)
	theme.set_color(&"font_color", &"Label", INK)
	for part in [[&"slider", Color(INK, 0.15)], [&"grabber_area", ACCENT], [&"grabber_area_highlight", ACCENT]]:
		var track := _box(part[1], 3)
		track.set_content_margin_all(3)
		theme.set_stylebox(part[0], &"HSlider", track)
	for knob in [[&"grabber", INK], [&"grabber_highlight", Color("#B4573C")]]:
		theme.set_icon(knob[0], &"HSlider", _dot(knob[1]))
	return theme


## A round knob of `colour`.
static func _dot(colour: Color) -> GradientTexture2D:
	var shades := Gradient.new()
	shades.offsets = PackedFloat32Array([0.85, 1.0])
	shades.colors = PackedColorArray([colour, Color(colour, 0.0)])
	var dot := GradientTexture2D.new()
	dot.gradient = shades
	dot.width = 20
	dot.height = 20
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot


static func _box(colour: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(8)
	return box
