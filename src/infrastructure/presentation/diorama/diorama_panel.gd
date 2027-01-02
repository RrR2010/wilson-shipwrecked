class_name DioramaPanel
extends CanvasLayer

## What lies over the picture, in the "patched sail" style: the thought over his head,
## a strip of sail cloth glued to the bottom edge (his face, what he does, his five
## needs, "why" and the time speed), the day and the buttons in the top corners, and
## the note that says why. It shows a RunView and asks for changes with signals.
##
## The pieces live in `presentation/hud/`; this places them for the window's size.

signal speed_asked(speed: float)
signal follow_asked
signal mute_asked
signal everything_asked

const Balloon = preload("res://src/infrastructure/presentation/thought_balloon.gd")
const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")
const Signs = preload("res://src/infrastructure/presentation/hud/hud_signs.gd")
const DrawnButton = preload("res://src/infrastructure/presentation/hud/drawn_button.gd")
const NeedGauge = preload("res://src/infrastructure/presentation/hud/need_gauge.gd")
const DayBoard = preload("res://src/infrastructure/presentation/hud/day_board.gd")
const FaceCam = preload("res://src/infrastructure/presentation/hud/face_cam.gd")
const WORDS := "res://src/infrastructure/presentation/hud/hud_words.json"
const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const KNOTS: Array[int] = [0, 1, 2, 4]
const INK := Color("#2B2320")
const FOR := Color("#5E8A4A")
const AGAINST := Color("#D4482F")
const STRIP := 84.0
const KNOT := Vector2(50, 54)
const KNOTS_WIDTH := 228.0
const CORK := 46.0
## Narrower than this (a phone), the camera shrinks and the action goes above the strip.
const NARROW := 1040.0
## The room kept at the top for the buttons, above the note that says why.
const TOP_ROOM := 64.0

var balloon
var balloon_scale := 0.62
var face := FaceCam.new()
## What he says or thinks, in words above his head, and how long it still stays.
var _caption := PanelContainer.new()
var _caption_text := Label.new()
var _caption_left := 0.0
var _words
var _hud: Dictionary = {}
var _why := PanelContainer.new()
var _lines := VBoxContainer.new()
var _footer := Label.new()
var _strip := Control.new()
var _top := Control.new()
var _day := DayBoard.new()
var _gauges := {}
var _corks: Array[Button] = []
var _mute: Button
var _why_button: Button
var _buttons: Array[Button] = []
var _muted := false
var _title := ""
var _detail := ""
var _moment := ""
var _shown := ""
var _seen := Vector2.ZERO


func build(words, library, studio, needs: Array, markers: Dictionary = {}) -> void:
	_words = words
	_hud = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	balloon = Balloon.new(library, studio)
	balloon.markers = markers
	balloon.scale = Vector2.ONE * balloon_scale
	balloon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(balloon)
	_build_top()
	_build_why()
	_build_strip(needs)
	_build_caption()
	get_viewport().size_changed.connect(func(): _layout(get_viewport().get_visible_rect().size))
	_layout(get_viewport().get_visible_rect().size)


## Shows a line of his above his head for as long as it takes to read. The short
## word beside his face gives way to it, so he is not quoted twice.
func show_line(text: String) -> void:
	_caption_text.text = text
	_caption_left = clampf(text.length() * 0.09, 2.5, 7.0)
	_caption.show()
	_caption.reset_size()
	face.say("")


func _process(delta: float) -> void:
	_caption_left -= delta
	if _caption_left <= 0.0:
		_caption.hide()


func toggle_why() -> void:
	_why.visible = not _why.visible
	_why_button.set_pressed_no_signal(_why.visible)
	_why_button.queue_redraw()


func show_muted(muted: bool) -> void:
	_muted = muted
	_mute.tooltip_text = _hud.buttons["muted" if muted else "sound"]
	_mute.queue_redraw()


func show_speed(speed: float) -> void:
	for index in SPEEDS.size():
		_buttons[index].set_pressed_no_signal(is_equal_approx(SPEEDS[index], speed))
		_buttons[index].queue_redraw()


## `names` turns an {"thing" or "place": id} of the view into words.
func show_view(view: Dictionary, names: Callable) -> void:
	balloon.show_thought(view.thought)
	for need in _gauges:
		_gauges[need].level = 1.0 - float(view.needs.get(need, 0.0))
	var day := int(view.get("day", 0))
	var daylight := String(view.daylight)
	var weather: String = _words.of("weather", String(view.weather))
	_day.show_day(_words.of("panel", "day").replace("{number}", str(day)) if day > 0 else weather, day,
			"%s · %s" % [_words.of("daylight", daylight).to_lower(), weather.to_lower()] if day > 0 else _words.of("daylight", daylight), StringName(daylight))
	# What he lets out when something takes hold of him.
	var moment: String = view.moment.get("kind", "")
	if moment != _moment:
		_moment = moment
		if _hud.speech.has(moment) and _caption_left <= 0.0:
			face.say(_hud.speech[moment])
	_footer.text = "%s   ·   %d:%02d" % [_words.of("panel", "condition").replace("{value}", str(roundi(view.vitality * 100.0))), int(view.seconds) / 60, int(view.seconds) % 60]
	var works: Array = view.get("works", [])
	if not works.is_empty():
		_footer.text += "\n%s: %s" % [_words.of("stats", "works_title"), "; ".join(works.map(func(work):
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
		var about: String = names.call({"thing": why.moment.target}) if why.moment.target != "" else ""
		_title = _words.of("moments", why.moment.kind)
		_detail = about.left(1).to_upper() + about.substr(1)
	elif why.is_empty():
		_title = _words.of("panel", "idle")
		_detail = ""
	else:
		_title = _told(why, names)
		_detail = _words.purpose(why.purpose) if why.get("purpose", "") != "" else ""
	_strip.queue_redraw()
	_lines.add_child(_line(_detail if _detail != "" and not why.has("moment") else _title, 24, Kit.head()))
	_lines.add_child(_line(_title if _detail != "" and not why.has("moment") else _detail, 17))
	if why.is_empty() or why.has("moment"):
		return
	if not why.reasons.is_empty():
		_lines.add_child(_line(_words.of("panel", "why"), 18, Kit.head(), AGAINST))
	for reason in why.reasons:
		_lines.add_child(_reason(reason))
	if not why.others.is_empty():
		_lines.add_child(_line("%s %s" % [_words.of("panel", "others"), "; ".join(why.others.map(func(other): return _told(other, names).to_lower()))], 14))


## The thought goes with his head, inside the picture and above the strip.
func place_balloon(head: Vector2, seen: Vector2) -> void:
	_layout(seen)
	_fit_why()
	balloon.scale = Vector2.ONE * balloon_scale
	var extent: Vector2 = balloon.size * balloon_scale
	balloon.position = (head - Vector2(extent.x * 0.5, extent.y)).clamp(Vector2(8, 8), (seen - extent - Vector2(8, STRIP + 8)).max(Vector2(8, 8)))
	# Above the balloon (or his head); below the balloon when there is no room above.
	var top: float = balloon.position.y if balloon.visible else head.y
	var at := Vector2(head.x - _caption.size.x * 0.5, top - _caption.size.y - 6.0)
	if at.y < 8.0:
		at.y = top + (extent.y if balloon.visible else 0.0) + 6.0
	_caption.position = at.clamp(Vector2(8, 8), (seen - _caption.size - Vector2(8, STRIP + 8)).max(Vector2(8, 8)))


func _build_top() -> void:
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_top.draw.connect(func(): Kit.sail(_top, Rect2(0, -14, _top.size.x + 14, _top.size.y + 12), 41))
	add_child(_top)
	add_child(_day)
	var names: Dictionary = _hud.buttons
	for record in [[&"follow", func(): follow_asked.emit()], [&"map", func(): everything_asked.emit()]]:
		var button := DrawnButton.new(Signs.cork.bind(record[0]), Vector2(CORK, CORK), names["follow" if record[0] == &"follow" else "everything"])
		button.pressed.connect(record[1])
		_corks.append(button)
	_mute = DrawnButton.new(func(button: Button): Signs.cork(button, &"muted" if _muted else &"sound"), Vector2(CORK, CORK), names["sound"])
	_mute.pressed.connect(func(): mute_asked.emit())
	_corks.append(_mute)
	for button in _corks:
		add_child(button)


func _build_caption() -> void:
	var paper := Kit.patch(Color("#FFFDF4"), 8, 2.5)
	paper.set_content_margin_all(8)
	_caption.add_theme_stylebox_override(&"panel", paper)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_text.add_theme_font_override(&"font", Kit.hand())
	_caption_text.add_theme_font_size_override(&"font_size", 18)
	_caption_text.add_theme_color_override(&"font_color", INK)
	_caption.add_child(_caption_text)
	_caption.hide()
	add_child(_caption)


func _build_why() -> void:
	var paper := Kit.patch(Color("#FBF2DA"), 8, 3.0)
	paper.set_content_margin_all(16)
	_why.add_theme_stylebox_override(&"panel", paper)
	_why.visible = false
	add_child(_why)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_why.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 8)
	scroll.add_child(column)
	column.add_child(_lines)
	column.add_child(HSeparator.new())
	column.add_child(_footer)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.add_theme_font_override(&"font", Kit.hand())
	_footer.add_theme_font_size_override(&"font_size", 14)
	_footer.add_theme_color_override(&"font_color", INK)


func _build_strip(needs: Array) -> void:
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_strip.draw.connect(_draw_strip)
	add_child(_strip)
	for need in needs:
		var told: Array = _hud.needs.get(String(need), [String(need).capitalize(), "!", "ball"])
		_gauges[need] = NeedGauge.new(StringName(told[2]), told[0], told[1])
		add_child(_gauges[need])
	_why_button = DrawnButton.new(Signs.note, Vector2(46, 60), _hud.buttons["why"])
	_why_button.toggle_mode = true
	_why_button.pressed.connect(toggle_why)
	add_child(_why_button)
	for index in SPEEDS.size():
		var speed := SPEEDS[index]
		var button := DrawnButton.new(Signs.knot.bind(KNOTS[index], _hud.speed_names[index]), KNOT, _hud.speed_names[index])
		button.toggle_mode = true
		button.pressed.connect(func(): speed_asked.emit(speed))
		_buttons.append(button)
		add_child(button)
	face.ready.connect(face.queue_redraw)
	add_child(face)


## Places every piece for a window of `seen` units; does nothing while it stays.
func _layout(seen: Vector2) -> void:
	if seen == _seen:
		return
	_seen = seen
	var narrow := seen.x < NARROW
	var floor_y := seen.y - STRIP
	_strip.position = Vector2(0, floor_y)
	_strip.size = Vector2(seen.x, STRIP)
	face.size = Vector2(150, 130) if narrow else Vector2(204, 170)
	face.position = Vector2(0, seen.y - face.size.y)
	# On a narrow window the action is a tag on top of the camera, under what he says.
	face.say_lift = 82.0 if narrow else 50.0
	var knots_x := seen.x - KNOTS_WIDTH
	for index in _buttons.size():
		_buttons[index].position = Vector2(knots_x + 12 + index * (KNOT.x + 3), seen.y - KNOT.y - 9)
	_why_button.position = Vector2(knots_x - 54, floor_y + 16)
	var step := 66.0 if narrow else 74.0
	var from := knots_x - 58 - step * _gauges.size()
	if not narrow:
		# On a wide window the needs sit nearer the middle, leaving room for the action.
		from = minf(from, maxf(face.size.x + 300.0, seen.x * 0.5 - step * 2.0))
	var index := 0
	for need in _gauges:
		_gauges[need].radius = 26.0 if narrow else 29.0
		_gauges[need].position = Vector2(from + index * step, floor_y)
		_gauges[need].size = Vector2(step, STRIP)
		index += 1
	for slot in _corks.size():
		# The last place on the right is the menu's.
		_corks[slot].position = Vector2(seen.x - 8 - (_corks.size() + 1 - slot) * (CORK + 4), 7)
	_top.position = Vector2(seen.x - (_corks.size() + 1) * (CORK + 4) - 18, 0)
	_top.size = Vector2(seen.x - _top.position.x, CORK + 18)
	_day.position = Vector2.ZERO
	_fit_why()
	_top.queue_redraw()
	_strip.queue_redraw()


## The note is as tall as what it says, up to the strip; then it scrolls.
func _fit_why() -> void:
	var width := minf(340.0, _seen.x * 0.42)
	var content: Control = _why.get_child(0).get_child(0)
	_why.position = Vector2(_seen.x - width, TOP_ROOM)
	_why.size = Vector2(width, minf(content.get_combined_minimum_size().y + 40.0, _seen.y - STRIP - TOP_ROOM - 6.0))


## The sail of the strip and, on it, what he is doing.
func _draw_strip() -> void:
	Kit.sail(_strip, Rect2(-16, 0, _strip.size.x + 32, _strip.size.y + 16), 2, [Rect2(_strip.size.x * 0.34, -4, 30, 18)])
	var narrow := _seen.x < NARROW
	var from := face.size.x + 22.0
	var first: Control = _gauges.values()[0]
	var room := first.position.x - from - 14.0
	if narrow:
		# A tag on top of the camera.
		var wide := minf(Kit.head().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24.0, first.position.x - 12.0)
		var tag := Rect2(6, STRIP - face.size.y - 34, wide, 28)
		_strip.draw_style_box(Kit.patch(Kit.CANVAS, 7, 2.0), tag)
		_strip.draw_string(Kit.head(), tag.position + Vector2(12, 20), _title, HORIZONTAL_ALIGNMENT_LEFT, wide - 20, 17, INK)
		return
	_strip.draw_string(Kit.head(), Vector2(from, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, room, 23, INK)
	_strip.draw_string(Kit.hand(), Vector2(from, 63), _detail, HORIZONTAL_ALIGNMENT_LEFT, room, 16, Color("#5E4B3A"))
	Kit.rope(_strip, Vector2(first.position.x - 8, 12), Vector2(first.position.x - 8, _strip.size.y - 8), 3.0)


func _told(what: Dictionary, names: Callable) -> String:
	var act: String = _words.of("acts", what.act)
	var about: Array = what.about.map(names).filter(func(name): return name != "")
	return act if about.is_empty() else "%s · %s" % [act, ", ".join(about)]


## A reason with its weight as a brush stroke under it.
func _reason(reason: Dictionary) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override(&"separation", 1)
	var against: bool = reason.term in ["effort", "danger"] or reason.value < 0.0
	row.add_child(_line(("− " if against else "+ ") + _words.reason(reason), 17))
	var stroke := ColorRect.new()
	stroke.color = AGAINST if against else FOR
	stroke.custom_minimum_size = Vector2(24.0 + 200.0 * clampf(absf(reason.value), 0.0, 1.0), 6)
	stroke.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(stroke)
	return row


func _line(text: String, font_size: int, font: Font = Kit.hand(), colour: Color = INK) -> Label:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override(&"font", font)
	line.add_theme_font_size_override(&"font_size", font_size)
	line.add_theme_color_override(&"font_color", colour)
	return line
