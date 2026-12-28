class_name DioramaPanel
extends CanvasLayer

## What lies over the picture: the thought over his head, the panel that says why he
## does what he does, and the buttons for time and camera. It shows a RunView and asks
## for changes with signals.

signal speed_asked(speed: float)
signal follow_asked
signal mute_asked
signal everything_asked

const Balloon = preload("res://src/infrastructure/presentation/thought_balloon.gd")
const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const PAPER := Color(1.0, 0.99, 0.96, 0.9)
const INK := Color("#2B2320")
const FOR := Color("#5E8A4A")
const AGAINST := Color("#B4573C")
const NEED_WIDTH := 92.0
## The room kept at the top for the buttons, above the card that says why.
const TOP_ROOM := 70.0

var balloon
var balloon_scale := 0.62
## What he says or thinks, in words, and how long it still stays.
var _caption := PanelContainer.new()
var _caption_text := Label.new()
var _caption_left := 0.0
var _words
var _why := PanelContainer.new()
var _lines := VBoxContainer.new()
var _needs := {}
var _condition := Label.new()
var _mute: Button
var _buttons: Array[Button] = []
var _shown := ""


func build(words, library, studio, needs: Array, markers: Dictionary = {}) -> void:
	_words = words
	balloon = Balloon.new(library, studio)
	balloon.markers = markers
	balloon.scale = Vector2.ONE * balloon_scale
	balloon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(balloon)
	var theme := Theme.new()
	theme.set_color(&"font_color", &"Label", INK)
	theme.set_font_size(&"font_size", &"Label", 16)
	_why.theme = theme
	_why.add_theme_stylebox_override(&"panel", _paper())
	_why.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 18)
	_why.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_why.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_why)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 330
	column.add_theme_constant_override(&"separation", 8)
	_why.add_child(column)
	column.add_child(_lines)
	column.add_child(HSeparator.new())
	column.add_child(_need_bars(needs))
	column.add_child(_condition)
	_condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_condition.add_theme_font_size_override(&"font_size", 13)
	add_child(_controls(theme))
	_caption.theme = theme
	_caption.add_theme_stylebox_override(&"panel", _paper(8))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_child(_caption_text)
	_caption.hide()
	add_child(_caption)


## Shows a line of his above his head for as long as it takes to read.
func show_line(text: String) -> void:
	_caption_text.text = text
	_caption_left = clampf(text.length() * 0.09, 2.5, 7.0)
	_caption.show()
	_caption.reset_size()


func _process(delta: float) -> void:
	_caption_left -= delta
	if _caption_left <= 0.0:
		_caption.hide()


func toggle_why() -> void:
	_why.visible = not _why.visible


func show_muted(muted: bool) -> void:
	_mute.text = _words.of("panel", "muted" if muted else "sound")


func show_speed(speed: float) -> void:
	for index in SPEEDS.size():
		_buttons[index].set_pressed_no_signal(is_equal_approx(SPEEDS[index], speed))


## `names` turns an {"thing" or "place": id} of the view into words.
func show_view(view: Dictionary, names: Callable) -> void:
	balloon.show_thought(view.thought)
	for need in _needs:
		_needs[need].value = view.needs.get(need, 0.0)
	var told_day := ""
	if int(view.get("day", 0)) > 0:
		told_day = "%s, %s   ·   " % [_words.of("panel", "day").replace("{number}", str(int(view.day))), _words.of("daylight", String(view.daylight)).to_lower()]
	_condition.text = "%s   ·   %s%s   ·   %s" % [
		_words.of("panel", "condition").replace("{value}", str(roundi(view.vitality * 100.0))),
		told_day,
		_words.of("weather", String(view.weather)),
		"%d:%02d" % [int(view.seconds) / 60, int(view.seconds) % 60],
	]
	var works: Array = view.get("works", [])
	if not works.is_empty():
		_condition.text += "\n%s: %s" % [_words.of("stats", "works_title"), "; ".join(works.map(func(work):
			return "%s (%s)" % [_words.of("works", work.work), _words.of("work_states", work.state)]))]
	# While something holds him, that is what there is to tell.
	var why: Dictionary = view.why if view.moment.is_empty() else {"moment": view.moment}
	# A place may gain its name while he still does the same.
	var told := JSON.stringify([why, view.known.keys()])
	if told == _shown:
		return
	_shown = told
	for line in _lines.get_children():
		line.queue_free()
	if why.has("moment"):
		_lines.add_child(_line(_words.of("moments", why.moment.kind), 24))
		var about: String = names.call({"thing": why.moment.target}) if why.moment.target != "" else ""
		if about != "":
			_lines.add_child(_line(about.capitalize() if about.length() < 2 else about[0].to_upper() + about.substr(1), 18))
		return
	if why.is_empty():
		_lines.add_child(_line(_words.of("panel", "idle"), 20))
		return
	if why.get("purpose", "") != "":
		_lines.add_child(_line(_words.purpose(why.purpose), 24))
		_lines.add_child(_line(_told(why, names), 18))
	else:
		_lines.add_child(_line(_told(why, names), 20))
	if not why.reasons.is_empty():
		_lines.add_child(_line(_words.of("panel", "why"), 13))
	for reason in why.reasons:
		_lines.add_child(_reason(reason))
	if not why.others.is_empty():
		_lines.add_child(_line("%s %s" % [_words.of("panel", "others"), "; ".join(why.others.map(func(other): return _told(other, names).to_lower()))], 13))


## The thought goes with his head, inside the picture.
func place_balloon(head: Vector2, seen: Vector2) -> void:
	_fit_why(seen)
	balloon.scale = Vector2.ONE * balloon_scale
	var extent: Vector2 = balloon.size * balloon_scale
	balloon.position = (head - Vector2(extent.x * 0.5, extent.y)).clamp(Vector2(8, 8), (seen - extent - Vector2(8, 8)).max(Vector2(8, 8)))
	# Above the balloon (or his head); below the balloon when there is no room above.
	var top: float = balloon.position.y if balloon.visible else head.y
	var at := Vector2(head.x - _caption.size.x * 0.5, top - _caption.size.y - 6.0)
	if at.y < 8.0:
		at.y = top + (extent.y if balloon.visible else 0.0) + 6.0
	_caption.position = at.clamp(Vector2(8, 8), (seen - _caption.size - Vector2(8, 8)).max(Vector2(8, 8)))


## Shrinks the card from its foot when it would reach the top buttons (a low screen).
func _fit_why(seen: Vector2) -> void:
	_why.pivot_offset = Vector2(0, _why.size.y)
	_why.scale = Vector2.ONE * minf(1.0, (seen.y - 18.0 - TOP_ROOM) / maxf(_why.size.y, 1.0))


func _told(what: Dictionary, names: Callable) -> String:
	var act: String = _words.of("acts", what.act)
	var about: Array = what.about.map(names).filter(func(name): return name != "")
	return act if about.is_empty() else "%s · %s" % [act, ", ".join(about)]


func _reason(reason: Dictionary) -> Control:
	var row := HBoxContainer.new()
	var against: bool = reason.term in ["effort", "danger"] or reason.value < 0.0
	var bar := ColorRect.new()
	bar.color = AGAINST if against else FOR
	bar.custom_minimum_size = Vector2(6.0 + 70.0 * clampf(absf(reason.value), 0.0, 1.0), 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var room := Control.new()
	room.custom_minimum_size.x = 78
	room.add_child(bar)
	bar.position.y = 7
	bar.size = bar.custom_minimum_size
	row.add_child(room)
	row.add_child(_line(("− " if against else "+ ") + _words.reason(reason), 16))
	return row


func _line(text: String, font_size: int) -> Label:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if font_size != 16 else TextServer.AUTOWRAP_OFF
	line.add_theme_font_size_override(&"font_size", font_size)
	return line


func _need_bars(needs: Array) -> Control:
	var grid := GridContainer.new()
	grid.columns = 4
	for need in needs:
		var name := _line(_words.of("needs", String(need)).capitalize(), 13)
		name.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(name)
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.001
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(NEED_WIDTH, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override(&"fill", _plain(AGAINST))
		bar.add_theme_stylebox_override(&"background", _plain(Color(0, 0, 0, 0.1)))
		grid.add_child(bar)
		_needs[need] = bar
	return grid


func _controls(theme: Theme) -> Control:
	var row := HBoxContainer.new()
	row.theme = theme
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for index in SPEEDS.size():
		var speed: float = SPEEDS[index]
		var button := _button(_words.of("panel", "pause") if speed == 0.0 else "%d×" % speed)
		button.toggle_mode = true
		button.pressed.connect(func(): speed_asked.emit(speed))
		_buttons.append(button)
		row.add_child(button)
	var follow := _button(_words.of("panel", "follow"))
	follow.pressed.connect(func(): follow_asked.emit())
	row.add_child(follow)
	var everything := _button(_words.of("panel", "everything"))
	everything.pressed.connect(func(): everything_asked.emit())
	row.add_child(everything)
	var why := _button(_words.of("panel", "why"))
	why.pressed.connect(toggle_why)
	row.add_child(why)
	_mute = _button(_words.of("panel", "sound"))
	_mute.pressed.connect(func(): mute_asked.emit())
	row.add_child(_mute)
	return row


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	# Space must pause, not press the last button.
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(48, 36)
	button.add_theme_stylebox_override(&"normal", _paper(6))
	button.add_theme_stylebox_override(&"hover", _paper(6, Color(1, 1, 1, 1)))
	button.add_theme_stylebox_override(&"pressed", _paper(6, Color("#EBC23C")))
	for state in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(state, INK)
	return button


static func _paper(margin: float = 14.0, colour: Color = PAPER) -> StyleBoxFlat:
	var box := _plain(colour)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(margin)
	return box


static func _plain(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(4)
	return box
