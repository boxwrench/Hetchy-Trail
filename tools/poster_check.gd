extends Node2D
## Check on the poster drawing kit. Run:
##   godot --headless res://tools/poster_check.tscn      (exit 0 PASS, 1 FAIL)
## Draws every scene, portrait, badge, pose and car load, and fails on any engine
## error, or if the kit outlives its last reference. With a window and a folder,
##   godot res://tools/poster_check.tscn -- /some/folder
## it also saves each picture there, and contact_sheet.png of the scenes.

const AGES: Array[float] = [0.0, 0.5, 1.0]


## Counts errors and warnings the engine prints while drawing.
class ErrorCount extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		lines.append("%s:%d %s %s" % [file, line, code, rationale])


var art := Poster.new()
var log := ErrorCount.new()
var plate: Callable               # what _draw() draws next
var drawn := 0                    # frames that got to the end of _draw()
var checks := 0
var failures: Array[String] = []
var shots := {}                   # name -> Image, when saving


func _ready() -> void:
	OS.add_logger(log)
	art.ci = self
	art.t = 7.3
	var dir := ""
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		dir = OS.get_cmdline_user_args()[0]
	for id in PosterScenes.IDS:
		await _print(String(id), art.scenes.draw.bind(id), dir)
	await _print("people", _people, dir)
	await _print("trains", _trains, dir)
	_ok(PosterScenes.IDS.size() == 11, "there are eleven scenes")
	if dir != "":
		_contact_sheet(dir)
	_check_release()
	OS.remove_logger(log)
	if failures.is_empty():
		print("POSTER PASS (%d checks)" % checks)
	else:
		print("POSTER FAIL (%d failures)" % failures.size())
		for f in failures:
			print("  " + f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _draw() -> void:
	if plate.is_valid():
		plate.call()
		drawn += 1


func _ok(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


## Draws one frame of what, and records whether it went cleanly.
func _print(label: String, what: Callable, dir: String) -> void:
	log.lines.clear()
	var before := drawn
	plate = what
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(drawn > before, "%s was not drawn" % label)
	_ok(log.lines.is_empty(), "%s: %s" % [label, "; ".join(log.lines)])
	if dir != "":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		_ok(img.save_png("%s/%s.png" % [dir, label]) == OK, "could not save %s" % label)
		shots[label] = img


## Each of the crew at three ages, then hurt; badges; every pose.
func _people() -> void:
	art.rect(0, 0, 1280, 720, Poster.TEAL)
	for who in 3:
		for a in AGES.size():
			art.people.portrait(Rect2(12 + (who % 2 * 3 + a) * 211, 20 + who / 2 * 270, 196, 240), who, false, AGES[a])
		art.people.portrait(Rect2(645 + who * 211, 290, 196, 240), who, true, 0.5)
		art.people.badge(Vector2(50 + who * 130, 620), 29, who)
		art.people.badge(Vector2(115 + who * 130, 620), 29, who, true)
	for pose in 5:
		art.people.man(Vector2(470 + pose * 90, 690), 1.0, Poster.SHIRTS[pose % 3], pose, 1.3)
		art.people.man(Vector2(930 + pose * 70, 690), -1.0, Poster.RED, pose, 1.0, pose)


func _trains() -> void:
	art.rect(0, 0, 1280, 720, Poster.PAPER)
	art.trains.train(Vector2(900, 240), -0.05, 1.8, 4, true)
	art.trains.train(Vector2(900, 440), 0.0, 1.2, 3)
	art.trains.engine(Vector2(300, 640), 0.0, 1.5, 12.0)
	for i in 3:
		art.at(Vector2(560 + i * 230, 640), 0.0, 1.8)
		art.trains.car(0.0, Poster.RED, i, 4, 3.0)
	art.home()


## Nothing in the kit may keep itself alive once the last user lets go.
func _check_release() -> void:
	plate = Callable()
	var held: Array[WeakRef] = [weakref(art), weakref(art.people), weakref(art.trains), weakref(art.scenes)]
	art = null
	for w in held:
		_ok(w.get_ref() == null, "the kit leaks: something still refers to it")


func _contact_sheet(dir: String) -> void:
	var sheet := Image.create(640 * 3, 360 * 4, false, Image.FORMAT_RGB8)
	for i in PosterScenes.IDS.size():
		var img: Image = shots[String(PosterScenes.IDS[i])].duplicate()
		img.convert(Image.FORMAT_RGB8)
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
	_ok(sheet.save_png(dir + "/contact_sheet.png") == OK, "could not save the contact sheet")
