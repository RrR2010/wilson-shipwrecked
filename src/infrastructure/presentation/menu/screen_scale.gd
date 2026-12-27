class_name ScreenScale
extends RefCounted

## Makes the 2D interface readable on a phone (presentation only). A desktop window is
## left as it is; on a phone or tablet one interface unit becomes one "dp" of the device
## (about 1/160 inch), held down so that the widest panel still fits. The 3D picture
## keeps the full resolution of the screen: only what is drawn over it grows.
##
## Example:
##   ScreenScale.follow(get_window())                    # in the game, on any device
##   ScreenScale.follow(get_window(), true, 2.625)       # a phone tried on a computer
##   ScreenScale.factor_for(Vector2(2400, 1080), 2.625)  # 2.625, that is 914 x 411 units

## The least room, in units, the panels are laid out for (the statistics: 780 and margins).
const LEAST := Vector2(820, 400)


## Screen pixels per interface unit for a `window` in pixels on a screen of `density`.
static func factor_for(window: Vector2, density: float) -> float:
	# The density of the device, but never so large that less than LEAST is left.
	return minf(maxf(density, 1.0), minf(window.x / LEAST.x, window.y / LEAST.y))


## Android tells dots per inch; iOS and the browsers tell the scale itself.
static func screen_density() -> float:
	return DisplayServer.screen_get_dpi() / 160.0 if OS.has_feature("android") else DisplayServer.screen_get_scale()


## A phone or a tablet, as an app or inside its browser.
static func is_handheld() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Scales `window` and keeps it so when it changes size (a phone turned around).
static func follow(window: Window, handheld: bool = is_handheld(), density: float = screen_density()) -> void:
	# 1. A computer keeps one unit per pixel, as before.
	if not handheld:
		return
	# 2. Setting the factor tells of a new size again, so only a real change is set.
	var apply := func():
		var factor := factor_for(Vector2(window.size), density)
		if not is_equal_approx(window.content_scale_factor, factor):
			window.content_scale_factor = factor
	apply.call()
	window.size_changed.connect(apply)
