extends Button

## A button that looks like a thing: it keeps everything a `Button` does and lets
## `paint` draw it. It takes no keyboard focus, so Space still pauses.
##
## Example:
##   var wheel := DrawnButton.new(HudSigns.cork.bind(&"menu"), Vector2(44, 44), "Menu")
##   wheel.pressed.connect(open_pause)

var paint: Callable


func _init(p_paint: Callable, extent: Vector2, tip: String) -> void:
	paint = p_paint
	custom_minimum_size = extent
	size = extent
	tooltip_text = tip
	focus_mode = Control.FOCUS_NONE
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	paint.call(self)
