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
const HudPanel = preload("res://src/infrastructure/presentation/diorama/diorama_panel.gd")
const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")
const Signs = preload("res://src/infrastructure/presentation/hud/hud_signs.gd")
const DrawnButton = preload("res://src/infrastructure/presentation/hud/drawn_button.gd")
const WORDS := "res://src/infrastructure/presentation/menu/menu_words.json"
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
	# The ship's wheel takes the last place among the game's buttons, top right.
	_open = DrawnButton.new(Signs.cork.bind(&"menu"), Vector2(46, 46), _text["menu"]["menu"])
	_open.pressed.connect(open_pause)
	layer.add_child(_open)
	_open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_open.offset_left = -58
	_open.offset_right = -12
	_open.offset_top = 7
	_open.offset_bottom = 53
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
	# 4. The card is a sail hoisted on a mast, tied at its corners.
	_shade.draw.connect(_draw_mast)
	_card.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_card.draw.connect(func(): Kit.sail(_card, Rect2(Vector2.ZERO, _card.size), 14, [Rect2(18, _card.size.y - 46, 34, 26), Rect2(_card.size.x - 54, 16, 32, 24)], true, Kit.CANVAS, 4.0))
	_card.item_rect_changed.connect(_shade.queue_redraw)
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
	column.add_theme_constant_override(&"separation", 2 if _low else 10)
	_card.add_child(column)
	var room: StyleBox = _shade.theme.get_stylebox(&"panel", &"PanelContainer")
	room.set_content_margin_all(12 if _low else 22)
	if id == &"title":
		var words: PackedStringArray = String(_text["menu"]["title"]).split(" ")
		_heading(column, words[0], 28 if _low else 56, Kit.INK)
		_heading(column, " ".join(words.slice(1)).to_upper(), 15 if _low else 26, Kit.RED)
	else:
		_heading(column, _text["menu"][String(id)], 22 if _low else 34, Kit.INK)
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
	# The way forward is the one in red.
	if id in [&"title", &"pause"]:
		var first: Button = column.find_children("*", "Button", false, false)[0]
		for state in [&"normal", &"hover", &"pressed"]:
			first.add_theme_stylebox_override(state, Kit.patch(Kit.RED if state != &"hover" else Kit.RED.lightened(0.12)))
		for colour in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			first.add_theme_color_override(colour, Kit.CANVAS)
	_shade.queue_redraw()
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
	button.custom_minimum_size = Vector2(88, 32 if _low else 44)
	button.pressed.connect(pressed)
	into.add_child(button)
	return button


## A heading in the hand of the sign painter, centred.
func _heading(into: Node, text: String, size: int, colour: Color) -> void:
	var label := _label(into, text, size)
	label.add_theme_font_override(&"font", Kit.head())
	label.add_theme_color_override(&"font_color", colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## The mast and its yard behind the card, with the ropes that hold the sail.
func _draw_mast() -> void:
	var card := _card.get_global_rect()
	# The strip of the game, when it shows, stays in front of the mast.
	var bottom := _shade.size.y + (-HudPanel.STRIP if game.panel.visible else 20.0)
	var middle := card.get_center().x
	Kit.board(_shade, Rect2(middle - 12, maxf(card.position.y - 46, -10), 24, bottom - card.position.y + 46), 11)
	Kit.board(_shade, Rect2(card.position.x - 30, card.position.y - 15, card.size.x + 60, 20), 12)
	for side in [-1.0, 1.0]:
		var corner := Vector2(middle + side * (card.size.x * 0.5 - 14), card.end.y - 14)
		Kit.rope(_shade, corner, Vector2(corner.x + side * 60, bottom), 4.0)


static func _theme() -> Theme:
	var theme := Theme.new()
	# The sail itself is drawn by the card; the style only keeps the hem free.
	var room := StyleBoxEmpty.new()
	room.set_content_margin_all(22)
	theme.set_stylebox(&"panel", &"PanelContainer", room)
	theme.default_font = Kit.hand()
	for state in [[&"normal", Color("#FBF2DA")], [&"hover", Color.WHITE], [&"pressed", Kit.SUN]]:
		theme.set_stylebox(state[0], &"Button", Kit.patch(state[1]))
	var focus := Kit.patch(Color.TRANSPARENT, 10, 3.0)
	focus.draw_center = false
	focus.shadow_size = 0
	focus.set_expand_margin_all(4)
	focus.border_color = Kit.STITCH
	theme.set_stylebox(&"focus", &"Button", focus)
	theme.set_font(&"font", &"Button", Kit.head())
	for colour in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		theme.set_color(colour, &"Button", Kit.INK)
		theme.set_color(colour, &"CheckButton", Kit.INK)
	theme.set_color(&"font_color", &"Label", Kit.INK)
	for part in [[&"slider", Color(Kit.INK, 0.15)], [&"grabber_area", Kit.SUN], [&"grabber_area_highlight", Kit.SUN]]:
		var track := _box(part[1], 3)
		track.set_content_margin_all(3)
		theme.set_stylebox(part[0], &"HSlider", track)
	for knob in [[&"grabber", Kit.INK], [&"grabber_highlight", Kit.RED]]:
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
