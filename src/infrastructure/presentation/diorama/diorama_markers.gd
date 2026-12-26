class_name DioramaMarkers
extends CanvasLayer

## Signs over the points of interest, drawn on the screen so that they read at any
## distance. A place he has not been to shows only as something unknown; once he has
## been, its picture and its name. A landmark thing shows once its place is known.

const PAPER := Color(1.0, 0.99, 0.96, 0.92)
const INK := Color("#2B2320")
const BADGE := 46.0
## Smaller while the picture follows him, so as not to cover what he does.
const NEAR_SCALE := 0.75
## Metres above the ground at which a sign hangs.
const HEIGHT := 3.2

var _look: Dictionary = {}
var _words
## place id -> Vector2
var _places: Dictionary = {}
## key -> {"sign": Control, "picture": TextureRect, "name": Label, "at": Vector2, "place": String}
var _signs: Dictionary = {}


## `look` is the "markers" of the look file, `places` place id -> point.
func build(look: Dictionary, words, places: Dictionary) -> void:
	layer = 0
	_look = look
	_words = words
	_places = places


func show_view(view: Dictionary) -> void:
	if _look.is_empty():
		return
	var landmarks := {}
	for id in view.things:
		landmarks[view.things[id].kind] = view.things[id].at
	for place in _look.get("places", {}):
		if not _places.has(place):
			continue
		var wanted: Dictionary = _look["places"][place]
		var known: bool = view.known.has(place)
		var at: Vector2 = landmarks.get(wanted.get("at", ""), _places[place])
		_set_sign("place:" + place, at, wanted["icon"] if known else String(_look["unknown"]), _words.of("places", place) if known else "")
	for kind in _look.get("things", {}):
		var wanted: Dictionary = _look["things"][kind]
		if landmarks.has(kind) and view.known.has(wanted["place"]):
			_set_sign("thing:" + kind, landmarks[kind], wanted["icon"], _words.of("things", kind))


## What each sign says now, by key: {"icon", "name"}.
func shown() -> Dictionary:
	var result := {}
	for key in _signs:
		result[key] = {"icon": _signs[key].icon, "name": _signs[key].name.text}
	return result


## Puts the signs over their points in the picture of `eye`.
func place(eye: Camera3D, plan, wide: bool) -> void:
	var scale_now := 1.0 if wide else NEAR_SCALE
	for held in _signs.values():
		var at := Vector3(held.at.x, plan.height_at(held.at) + HEIGHT, held.at.y)
		held.sign.visible = not eye.is_position_behind(at)
		if held.sign.visible:
			held.sign.scale = Vector2.ONE * scale_now
			held.sign.position = eye.unproject_position(at) - Vector2(held.sign.size.x * 0.5, BADGE) * scale_now


func _set_sign(key: String, at: Vector2, icon: String, text: String) -> void:
	var held = _signs.get(key)
	if held == null:
		held = _make()
		_signs[key] = held
	held.at = at
	if held.icon == icon and held.name.text == text:
		return
	held.icon = icon
	var path := "%s%s.svg" % [_look["folder"], icon]
	held.picture.texture = load(path) if ResourceLoader.exists(path) else null
	held.name.text = text
	held.tag.visible = text != ""


func _make() -> Dictionary:
	var sign := VBoxContainer.new()
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.alignment = BoxContainer.ALIGNMENT_BEGIN
	sign.add_theme_constant_override(&"separation", 2)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.custom_minimum_size = Vector2(BADGE, BADGE)
	var round := StyleBoxFlat.new()
	round.bg_color = PAPER
	round.set_corner_radius_all(int(BADGE * 0.5))
	round.set_border_width_all(2)
	round.border_color = INK
	round.set_content_margin_all(7)
	badge.add_theme_stylebox_override(&"panel", round)
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.add_child(picture)
	sign.add_child(badge)
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(8)
	paper.content_margin_left = 8
	paper.content_margin_right = 8
	tag.add_theme_stylebox_override(&"panel", paper)
	var name := Label.new()
	name.add_theme_color_override(&"font_color", INK)
	name.add_theme_font_size_override(&"font_size", 15)
	tag.add_child(name)
	sign.add_child(tag)
	add_child(sign)
	return {"sign": sign, "picture": picture, "name": name, "tag": tag, "icon": "", "at": Vector2.ZERO}
