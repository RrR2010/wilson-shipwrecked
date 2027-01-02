extends RefCounted

## The drawing kit of the "patched sail" style (presentation only): palette, fonts and
## the sail cloth, drift wood and rope that every panel is made of.
##
## Example, inside a `_draw()`:
##   SailKit.sail(self, Rect2(0, 0, 320, 90), 3)
##   SailKit.words(self, Vector2(16, 40), "Dia 7", SailKit.head(), 24)

const INK := Color("#2B2320")
const CANVAS := Color("#F4E9CF")
const SHADE := Color("#E4D2A8")
const STITCH := Color("#9A7648")
const ROPE := Color("#D3AE72")
const WOOD := Color("#A57B55")
const WOOD_DARK := Color("#7E5B3E")
const RED := Color("#D4482F")
const SUN := Color("#EBC23C")
const TEAL := Color("#2F8F8B")
const BRASS := Color("#C9A24A")
const HEAD_FONT := "res://assets/fonts/shantell-sans-800.ttf"
const HAND_FONT := "res://assets/fonts/patrick-hand-400.ttf"

static var _fonts: Dictionary = {}
static var _weave: ImageTexture
static var _art: Dictionary = {}


static func head() -> Font:
	return _font(HEAD_FONT)


static func hand() -> Font:
	return _font(HAND_FONT)


## A font of the project, with the engine's own behind it for any missing sign.
static func _font(path: String) -> Font:
	if not _fonts.has(path):
		var made: FontFile = load(path)
		made.fallbacks = [ThemeDB.fallback_font]
		_fonts[path] = made
	return _fonts[path]


## A line of text with its baseline at `at`; `align` 0 left, 1 centred; `rim` outlines it.
static func words(on: CanvasItem, at: Vector2, text: String, font: Font, size: int, colour: Color = INK, centred: bool = false, rim: Color = Color.TRANSPARENT) -> void:
	var from := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, 0) if centred else at
	if rim.a > 0.0:
		on.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 3), rim)
	on.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## The corners of `rect` with edges that sag and fray a little, like cut cloth.
static func torn(rect: Rect2, wave: float, seed: int) -> PackedVector2Array:
	var draw := RandomNumberGenerator.new()
	draw.seed = seed
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var points := PackedVector2Array()
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var steps := maxi(2, int(from.distance_to(to) / 26.0))
		var out := (to - from).orthogonal().normalized()
		for step in steps:
			var share := float(step) / steps
			var push := 0.0 if step == 0 else draw.randf_range(-wave, wave) - sin(share * PI) * wave * 0.8
			points.append(from.lerp(to, share) + out * push)
	return points


static func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var line := points.duplicate()
	line.append(points[0])
	return line


## A panel of sail cloth: shadow, weave, stitched hem, patches and eyelets.
## `on` needs `texture_repeat` enabled for the weave to tile.
static func sail(on: CanvasItem, rect: Rect2, seed: int = 1, patches: Array = [], eyelets: bool = false, fill: Color = CANVAS, wave: float = 3.0) -> void:
	var outline := torn(rect, wave, seed)
	on.draw_set_transform(Vector2(3, 5))
	on.draw_colored_polygon(outline, Color(0, 0, 0, 0.25))
	on.draw_set_transform(Vector2.ZERO)
	on.draw_colored_polygon(outline, fill)
	var uvs := PackedVector2Array()
	for point in outline:
		uvs.append(point / 7.0)
	on.draw_colored_polygon(outline, Color.WHITE, uvs, _cloth())
	# A patch is a darker square held by cross stitches.
	for patch: Rect2 in patches:
		on.draw_rect(patch, SHADE)
		on.draw_rect(patch, STITCH, false, 1.5)
		for corner in [patch.position, patch.end, Vector2(patch.end.x, patch.position.y), Vector2(patch.position.x, patch.end.y)]:
			on.draw_line(corner - Vector2(4, 4), corner + Vector2(4, 4), STITCH, 2.0, true)
			on.draw_line(corner + Vector2(-4, 4), corner + Vector2(4, -4), STITCH, 2.0, true)
	on.draw_polyline(_closed(outline), INK, 3.0, true)
	var hem := rect.grow(-7)
	var corners := [hem.position, Vector2(hem.end.x, hem.position.y), hem.end, Vector2(hem.position.x, hem.end.y)]
	for side in 4:
		on.draw_dashed_line(corners[side], corners[(side + 1) % 4], Color(STITCH, 0.7), 1.6, 7.0)
	if eyelets:
		for corner in [rect.position + Vector2(13, 13), rect.end - Vector2(13, 13), Vector2(rect.end.x - 13, rect.position.y + 13), Vector2(rect.position.x + 13, rect.end.y - 13)]:
			on.draw_circle(corner, 5.0, BRASS, true, -1.0, true)
			on.draw_circle(corner, 5.0, INK, false, 2.0, true)
			on.draw_circle(corner, 1.8, INK, true, -1.0, true)


static func _cloth() -> ImageTexture:
	if _weave == null:
		var image := Image.create(7, 7, false, Image.FORMAT_RGBA8)
		for along in 7:
			image.set_pixel(along, 1, Color(STITCH, 0.13))
			image.set_pixel(1, along, Color(1, 1, 1, 0.28))
		_weave = ImageTexture.create_from_image(image)
	return _weave


## A piece of drift wood with grain and two nails.
static func board(on: CanvasItem, rect: Rect2, seed: int = 3) -> void:
	var outline := torn(rect, 2.0, seed)
	on.draw_set_transform(Vector2(3, 5))
	on.draw_colored_polygon(outline, Color(0, 0, 0, 0.25))
	on.draw_set_transform(Vector2.ZERO)
	on.draw_colored_polygon(outline, WOOD)
	var draw := RandomNumberGenerator.new()
	draw.seed = seed
	for height in [0.18, 0.44, 0.68, 0.86]:
		var from := rect.position + Vector2(draw.randf_range(8, rect.size.x * 0.4), rect.size.y * height)
		on.draw_line(from, from + Vector2(draw.randf_range(rect.size.x * 0.25, rect.size.x * 0.5), draw.randf_range(-3, 3)), WOOD_DARK, 1.5, true)
	on.draw_polyline(_closed(outline), INK, 3.0, true)
	for x in [rect.position.x + 9, rect.end.x - 9]:
		on.draw_circle(Vector2(x, rect.get_center().y), 3.2, Color("#6E6A66"), true, -1.0, true)
		on.draw_circle(Vector2(x, rect.get_center().y), 3.2, INK, false, 1.5, true)


## A twisted rope from `from` to `to`.
static func rope(on: CanvasItem, from: Vector2, to: Vector2, width: float = 5.0) -> void:
	on.draw_line(from, to, INK, width + 3.0, true)
	on.draw_line(from, to, ROPE, width, true)
	var along := (to - from).normalized()
	var across := along.orthogonal() * width * 0.5
	var length := from.distance_to(to)
	for index in int(length / 7.0):
		var at := from + along * (index * 7.0 + 3.5)
		on.draw_line(at + across - along * 2.0, at - across + along * 2.0, STITCH, 2.0, true)


## A picture drawn from SVG text at `pixels` across, made once.
static func art(svg: String, pixels: int) -> Texture2D:
	var key := "%d:%d" % [svg.hash(), pixels]
	if not _art.has(key):
		var image := Image.new()
		image.load_svg_from_string(svg, pixels / 80.0)
		_art[key] = ImageTexture.create_from_image(image)
	return _art[key]


## The face of a stitched patch for a button.
static func patch(fill: Color, radius: int = 10, rim: float = 3.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.set_border_width_all(int(rim))
	box.border_color = INK
	box.set_content_margin_all(8)
	box.shadow_color = Color(0, 0, 0, 0.2)
	box.shadow_size = 2
	box.shadow_offset = Vector2(1, 3)
	return box
