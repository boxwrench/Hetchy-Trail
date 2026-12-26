extends Node
## Plays the whole story through the real screens with real key presses.
## Headless it checks the flow and that text fits. With a window and
## "-- --shots=<dir>" it also saves a picture of every page.

var passed := 0
var failures: Array[String] = []
var shots := ""
var count := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	Engine.time_scale = 10.0
	var main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _settle()
	await _snap("title")
	await _press(KEY_SPACE)
	_check(main.get_child(0) is Story, "SPACE begins the story")
	await _play(main.get_child(0), 0)
	_check(main.get_child(0) is TitleScreen, "roll call returns to the title")
	if shots == "":                      # once more, taking every second option
		await _settle()
		await _press(KEY_SPACE)
		await _play(main.get_child(0), 1)
	await _leave(main)
	for f in failures:
		print("WALK FAIL: ", f)
	if failures.is_empty():
		print("STORY WALK PASS (%d checks, %d pages)" % [passed, count])
	get_tree().quit(0 if failures.is_empty() else 1)


func _play(story: Story, option: int) -> void:
	var beats_seen := {}
	var held_back := 0
	for i in 200:
		await _settle()
		if not is_instance_valid(story) or not story.is_inside_tree() or story.page == null:
			break
		var page := story.page
		var kind: String = page.get_script().get_global_name()
		beats_seen[story.run.index] = true
		count += 1
		_check(not page.overflows(), "%s at beat %d fits" % [kind, story.run.index])
		_check(page.buttons.all(func(b): return Rect2(0, 0, 1280, 720).encloses(b.rect)), "%s at beat %d keeps its buttons on screen" % [kind, story.run.index])
		await _snap("%02d_%s" % [story.run.index, kind])
		if page is CrewHandlesIt:
			await get_tree().create_timer(CrewHandlesIt.SECONDS + 0.2).timeout
			continue
		if page is CardScreen and page.mode == CardScreen.Mode.ASK:
			await _press(KEY_SPACE)
			_check(story.page == page, "SPACE does not answer beat %d" % story.run.index)
			held_back += 1
			await _press(KEY_1 + option)
			_check(not is_instance_valid(page) or story.page != page, "a number answers beat %d" % story.run.index)
			continue
		if story.run.is_last():
			_check(beats_seen.size() == StoryBeats.BEATS.size(), "every beat was shown")
			_check(held_back == 9, "nine choices were asked, not %d" % held_back)
			_check(story.run.state.ending() == &"steady", "a handed-over story ends steady")
		await _press(KEY_SPACE)


## ESC asks first, and staying keeps the page.
func _leave(main: Node) -> void:
	await _settle()
	await _press(KEY_SPACE)
	var story: Story = main.get_child(0)
	await _settle()
	var page := story.page
	await _press(KEY_ESCAPE)
	_check(story.leaving != null, "ESC asks before leaving")
	await _settle()
	await _snap("leave")
	await _press(KEY_SPACE)
	_check(story.leaving == null and story.page == page, "staying keeps the page")
	await _press(KEY_ESCAPE)
	await _settle()
	await _press(KEY_Y)
	_check(main.get_child(0) is TitleScreen, "leaving returns to the title")


func _settle() -> void:
	await get_tree().create_timer(StoryScreen.GUARD + 0.15).timeout


func _press(key: int) -> void:
	for echo in [false, true]:           # a real press, then the repeat of holding it
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = true
		e.echo = echo
		Input.parse_input_event(e)
		await get_tree().process_frame
	var up := InputEventKey.new()
	up.keycode = key
	Input.parse_input_event(up)
	await get_tree().process_frame


func _snap(tag: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%03d_%s.png" % [shots, count, tag])


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)
