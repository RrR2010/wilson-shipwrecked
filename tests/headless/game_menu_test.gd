extends SceneTree

## The menu around the game: the title holds the run still, the keys do not reach the
## game behind it, Esc pauses and resumes at the same speed, the statistics still close
## with Esc, and the volume of each category is applied and kept.
##
## Example: godot --headless --path . --script tests/headless/game_menu_test.gd

const SCENE := "res://scenes/game.tscn"
const Scale = preload("res://src/infrastructure/presentation/menu/screen_scale.gd")
const SoundStage = preload("res://src/infrastructure/presentation/sound/sound_stage.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	# The player's own sound settings are put back as they were.
	var kept := FileAccess.get_file_as_bytes(SoundStage.SETTINGS) if FileAccess.file_exists(SoundStage.SETTINGS) else PackedByteArray()
	await _run()
	if kept.is_empty():
		DirAccess.remove_absolute(SoundStage.SETTINGS)
	else:
		FileAccess.open(SoundStage.SETTINGS, FileAccess.WRITE).store_buffer(kept)
	if _failures.is_empty():
		print("PASS game_menu_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL game_menu_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var menu = load(SCENE).instantiate()
	root.add_child(menu)
	await process_frame
	var game = menu.game
	_expect(not game.view.is_empty(), "the game starts its run")
	if game.view.is_empty():
		return
	_expect(menu.page == &"title" and game.speed == 0.0 and not game.panel.visible and game.eye.wide, "it opens on the title, held")
	await _press(KEY_SPACE)
	await _press(KEY_1)
	await _press(KEY_G)
	_expect(game.speed == 0.0 and not game.statistics.visible, "no key reaches the game behind the title")
	menu.play()
	_expect(menu.page == &"" and game.speed == 1.0 and game.panel.visible and game.eye.following, "start plays at 1x and follows him")
	await _press(KEY_4)
	await _press(KEY_ESCAPE)
	_expect(menu.page == &"pause" and game.speed == 0.0, "Esc pauses")
	await _press(KEY_ESCAPE)
	_expect(menu.page == &"" and game.speed == 4.0, "Esc resumes at the speed it had")
	await _press(KEY_G)
	await _press(KEY_ESCAPE)
	_expect(menu.page == &"" and not game.statistics.visible, "Esc closes the statistics first")
	menu.open_pause()
	menu.show_page(&"controls")
	await process_frame
	await _press(KEY_ESCAPE)
	_expect(menu.page == &"pause", "Esc goes back one page")
	_the_volumes_apply(menu)
	menu.open_title()
	_expect(menu.page == &"title" and menu.started, "the title offers to go on")
	menu.play()
	_expect(game.speed == 1.0 and game.panel.visible, "and goes on")
	await _a_phone_gets_a_readable_size(game)
	game.settle()
	menu.free()


## A computer is left alone; a phone gets its density, and the card stays below the buttons.
func _a_phone_gets_a_readable_size(game) -> void:
	_expect(is_equal_approx(Scale.factor_for(Vector2(2400, 1080), 2.625), 2.625), "a phone held sideways gets its density")
	_expect(is_equal_approx(Scale.factor_for(Vector2(1600, 720), 2.0), 1.8), "a small one keeps the room the panels need")
	Scale.follow(root, false, 3.0)
	_expect(root.content_scale_factor == 1.0, "a computer is left as it is")
	root.size = Vector2i(2400, 1080)
	Scale.follow(root, true, 2.625)
	for frame in 5:
		await process_frame
	_expect(is_equal_approx(root.content_scale_factor, 2.625), "the window takes the factor")
	var card: Rect2 = game.panel._why.get_global_rect()
	_expect(card.position.y >= 62.0, "the card stays below the menu button, not at %d" % card.position.y)


func _the_volumes_apply(menu) -> void:
	var sound = menu.game.sound
	menu.show_page(&"settings")
	_expect(menu.sliders.size() == menu.CATEGORIES.size(), "one slider per category")
	menu.set_muted(true)
	for category in menu.CATEGORIES:
		menu.sliders[category].value = 40.0
		_expect(is_equal_approx(menu.volume_of(category), 0.4), "'%s' follows its slider" % category)
	_expect(not sound.muted, "turning a volume up ends the mute")
	var voice := AudioServer.get_bus_index(&"Voice")
	var base := float(sound._look["buses"]["Voice"])
	_expect(absf(AudioServer.get_bus_volume_db(voice) - base - linear_to_db(0.4)) < 0.01, "the bus gets the player's share")
	menu.sliders["Voice"].value = 0.0
	_expect(AudioServer.is_bus_mute(voice), "a category at zero is silent")
	var saved := ConfigFile.new()
	_expect(saved.load(SoundStage.SETTINGS) == OK and is_equal_approx(saved.get_value("sound", "World", -1.0), 0.4), "it is kept")


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
