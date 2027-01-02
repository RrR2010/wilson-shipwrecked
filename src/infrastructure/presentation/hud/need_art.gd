extends RefCounted

## The five need icons (side task 7.2), each drawn as the thing it measures. What is
## coloured is what is left; below the urgent line each one also looks damaged.
## Returned as SVG text so that the engine rasterises it at any size.
##
## Example:
##   var svg: String = NeedArt.svg(&"fish", 0.1, true)   # nearly down to the bones

const INK := "#2B2320"
const RED := "#D4482F"
const EMPTY := "#D9D2C2"


## The icon `picture` (which need takes which one is said by `hud_words.json`) with
## `level` (0 to 1) left, on a canvas of -40..40.
static func svg(picture: StringName, level: float, low: bool) -> String:
	var body := ""
	match picture:
		&"fish": body = _fish(level, low)
		&"cup": body = _cup(level, low)
		&"eye": body = _eye(level, low)
		&"hut": body = _hut(level, low)
		_: body = _ball(level, low)
	return '<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80" viewBox="-40 -40 80 80">%s</svg>' % body


## An inked path, the outline every icon of the game has.
static func _line(path: String, fill: String = "none", width: float = 3.5) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % [path, fill, INK, width]


## `body` kept inside `path` and inside the rectangle of what is left.
static func _left(path: String, body: String, rect: Rect2) -> String:
	return ('<clipPath id="p"><path d="%s"/></clipPath><clipPath id="r"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath>' \
			% [path, rect.position.x, rect.position.y, rect.size.x, rect.size.y]) + '<g clip-path="url(#p)"><g clip-path="url(#r)">%s</g></g>' % body


## A fish: hunger eats it from the tail, leaving the bones.
static func _fish(level: float, low: bool) -> String:
	var skin := "M-34 0C-24 -22 4 -26 20 -6L34 -18Q30 0 34 18L20 6C4 26 -24 22 -34 0Z"
	var colour := RED if low else "#F08C3A"
	var flesh := '<path d="%s" fill="%s"/><path d="M-10 -20Q2 0 -10 20M6 -18Q16 0 6 18" stroke="#FBC27A" stroke-width="4" fill="none"/>' % [skin, colour]
	return _line("M-20 0H28M-8 -12V12M3 -13V13M13 -9V9M28 0L34 -14M28 0L34 14", "none", 3.2) \
			+ _left(skin, flesh, Rect2(-36, -36, 36.0 + (-36.0 + 72.0 * level), 72)) + (_line(skin) if level > 0.5 else "") \
			+ _line("M-34 0C-29 -12 -22 -17 -14 -18V18C-22 17 -29 12 -34 0Z", colour, 3.2) \
			+ '<circle cx="-23" cy="-4" r="4" fill="#fff" stroke="%s" stroke-width="2"/><circle cx="-23" cy="-4" r="1.8" fill="%s"/>' % [INK, INK]


## Half a shell as a cup: the water in it goes down; dry, it cracks.
static func _cup(level: float, low: bool) -> String:
	var cup := "M-30 -12H30C30 14 16 30 0 30S-30 14 -30 -12Z"
	var surface := 28.0 - 40.0 * level
	var water := '<path d="%s" fill="#FBF1DC"/><path d="M-32 %sq8 -5 16 0t16 0t16 0t16 0V34H-32Z" fill="%s"/>' % [cup, surface, RED if low else "#3FA7D6"]
	var drop := "M0 -33C6 -25 9 -21 9 -18a9 9 0 0 1 -18 0c0 -3 3 -7 9 -15Z"
	return _line("M-34 -13H34C34 20 18 33 0 33S-34 20 -34 -13ZM-30 -12C-30 14 -16 30 0 30S30 14 30 -12", "#8A5A34", 2.5) \
			+ _left(cup, water, Rect2(-36, -36, 72, 72)) + _line(cup) \
			+ (_line("M-18 -12l6 9l-7 8M16 -12l-4 7", "none", 2.6) + '<path d="%s" fill="none" stroke="%s" stroke-width="3" stroke-dasharray="4 3"/>' % [drop, RED] \
				if low else _line(drop, "#8FD0EE", 2.5))


## An eye: the lid comes down as he tires, and closes with a snore.
static func _eye(level: float, low: bool) -> String:
	var eye := "M-33 0C-20 -24 20 -24 33 0C20 24 -20 24 -33 0Z"
	var lid := -22.0 + 40.0 * (1.0 - level)
	var inside := '<path d="%s" fill="#FFFDF6"/><circle r="13" fill="#7A4A2A"/><circle r="6" fill="%s"/><circle cx="4" cy="-4" r="3" fill="#fff"/>' % [eye, INK] \
			+ '<path d="M-36 -30H36V%sQ0 %s -36 %sZ" fill="%s"/>' % [lid, lid + 12, lid, "#F4A896" if low else "#F2CC4D"] \
			+ '<path d="M-36 %sQ0 %s 36 %s" stroke="%s" stroke-width="3.5" fill="none"/>' % [lid, lid + 12, lid, INK]
	var lashes := _line("M-27 7Q0 %s 27 7M-16 %sl-4 10M0 %sv11M16 %sl4 10" % [lid + 8, lid - 1, lid + 2, lid - 1]) + _line("M18 -30h10l-10 10h10M31 -38h7l-7 7h7", "none", 2.6) \
			if low else _line("M-20 -17l-5 -8M0 -19v-9M20 -17l5 -8", "none", 3.0)
	return _left(eye, inside, Rect2(-36, -36, 72, 72)) + _line(eye) + lashes


## A thatched hut: colour from the floor up; suffering, it loses leaves in the rain.
static func _hut(level: float, low: bool) -> String:
	var hut := "M-34 -2L0 -31L34 -2H26V28H-26V-2Z"
	var thatch := '<path d="%s" fill="%s"/><path d="M-30 -5l8 8M-20 -13l9 10M-9 -22l10 11M9 -22l-10 11M20 -13l-9 10M30 -5l-8 8" stroke="#3F6B2E" stroke-width="3"/>' % [hut, RED if low else "#8DBB5C"]
	var top := 28.0 - 59.0 * level
	var falling := _line("M24 -30q10 -2 12 8q-10 2 -12 -8Z", "#C9A227", 2.5) + _line("M-36 8q-2 10 8 12q2 -10 -8 -12Z", "#C9A227", 2.5) \
			+ '<path d="M-22 -30l-4 10M-10 -36l-4 10" stroke="#3FA7D6" stroke-width="4" stroke-linecap="round"/>' if low else ""
	return '<path d="%s" fill="%s"/>' % [hut, EMPTY] + _left(hut, thatch, Rect2(-36, top, 72, 36.0 - top)) + _line(hut) + _line("M-26 -2H26", "none", 2.5) \
			+ _line("M-9 28V12a9 9 0 0 1 18 0V28Z", "#6E4A2C", 3.0) + falling


## A beach ball: boredom lets the air out of it.
static func _ball(level: float, low: bool) -> String:
	var squash := 0.45 + 0.55 * minf(1.0, level * 1.6)
	var rx := 28.0 * (1.0 + (1.0 - squash) * 0.45)
	var ry := 28.0 * squash
	var cy := 29.0 - ry
	var ball := "M%s %sa%s %s 0 1 0 %s 0a%s %s 0 1 0 %s 0Z" % [-rx, cy, rx, ry, 2.0 * rx, rx, ry, -2.0 * rx]
	var stripes := '<path d="%s" fill="%s"/>' % [ball, RED if low else "#B96FBE"] \
			+ '<path d="M0 %sQ%s %s 0 %sQ%s %s 0 %sZ" fill="#F4E9CF"/>' % [cy - ry, -rx * 1.1, cy, cy + ry, -rx * 0.35, cy, cy - ry] \
			+ '<path d="M0 %sQ%s %s 0 %sQ%s %s 0 %sZ" fill="#F2CC4D"/>' % [cy - ry, rx * 1.1, cy, cy + ry, rx * 0.35, cy, cy - ry]
	var top := 29.0 - 2.0 * ry * level
	return '<path d="%s" fill="%s"/>' % [ball, EMPTY] + _left(ball, stripes, Rect2(-36, top, 72, 34.0 - top)) + _line(ball) \
			+ '<circle cy="%s" r="4" fill="%s"/>' % [cy - ry * 0.55, INK] + (_line("M%s %sl9 -5M%s %sh11" % [rx + 3, cy - 6, rx + 4, cy + 3], "none", 3.0) if low else "")
