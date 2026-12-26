class_name TuningPanel
extends CanvasLayer

## A developer's panel over the game, hidden until asked for: one slider per tunable,
## applied as it moves. It is built from the list alone, so a new tunable needs nothing
## here. The pointer over it does not reach the camera.

const WIDTH := 480.0

var tunables
var panel := PanelContainer.new()
var _rows: Dictionary = {}
var _note := Label.new()


func build(list) -> void:
	tunables = list
	layer = 2
	visible = false
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -WIDTH
	panel.offset_top = 66
	panel.offset_bottom = -12
	panel.offset_right = -12
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# The wheel too: by default it goes through to what is behind.
	panel.mouse_force_pass_scroll_events = false
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.09, 0.08, 0.94)
	back.set_corner_radius_all(10)
	back.set_content_margin_all(12)
	panel.add_theme_stylebox_override(&"panel", back)
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var category := ""
	for item in tunables.items:
		if item["category"] != category:
			category = item["category"]
			var head := Label.new()
			head.text = category
			head.add_theme_color_override(&"font_color", Color("#EBC23C"))
			rows.add_child(head)
		rows.add_child(_row(item))
	column.add_child(_note)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	_button(buttons, "Copiar", func():
		DisplayServer.clipboard_set(tunables.as_text())
		_note.text = "Copiado. Cole na conversa.")
	_button(buttons, "Salvar", func():
		_note.text = "Salvo; volta na próxima vez. Arquivo: %s" % ProjectSettings.globalize_path(tunables.SAVED) if tunables.save() else "Não consegui salvar.")
	_button(buttons, "Restaurar", func():
		tunables.reset()
		show_values()
		_note.text = "Valores dos arquivos do jogo. Salvar para manter.")


func toggle() -> void:
	visible = not visible
	if visible:
		show_values()


func show_values() -> void:
	for item in tunables.items:
		_rows[item["id"]].slider.set_value_no_signal(item["value"])
		_rows[item["id"]].value.text = _told(item)


func _row(item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	var name := Label.new()
	name.text = item["label"]
	name.custom_minimum_size.x = 225
	name.clip_text = true
	row.add_child(name)
	var slider := HSlider.new()
	slider.min_value = item["min"]
	slider.max_value = item["max"]
	slider.step = item["step"]
	slider.value = item["value"]
	slider.scrollable = false
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var value := Label.new()
	value.custom_minimum_size.x = 52
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.text = _told(item)
	row.add_child(value)
	slider.value_changed.connect(func(to: float):
		tunables.set_value(item["id"], to)
		value.text = _told(tunables.item(item["id"])))
	_rows[item["id"]] = {"slider": slider, "value": value}
	return row


static func _told(item: Dictionary) -> String:
	return String.num(item["value"], 0 if item["step"] >= 1.0 else (1 if item["step"] >= 0.1 else 2))


func _button(row: Control, text: String, pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	row.add_child(button)
