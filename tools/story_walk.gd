extends Node
## Plays the whole story through the real screens with real key presses.
## Headless it checks the flow and that text fits. With a window and
## "-- --shots=<dir>" it also saves a picture of every page.

## A job that ends when told to.
class StandIn extends JobScreen:
	func end(tier: StringName, mishaps := []) -> void:
		var r := MinigameResult.make(cfg.minigame_id, 0, tier)
		r.mishaps.assign(mishaps)
		finished.emit(r)

	func paint() -> void:
		art.rect(0, 0, 1280, 720, art.MID)


var passed := 0
var failures: Array[String] = []
var shots := ""
var count := 0
var finished: Array[String] = []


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
	await _playable_job(main)
	await _real_jobs(main)
	await _mouse(main)
	await _records(main)
	# a script error ends a section early without failing anything
	_check(finished == ["leave", "job", "real jobs", "mouse", "records"], "every section ran to its end, not only %s" % [finished])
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
		await _press(KEY_C if page is OrderSheet and page.playable else KEY_SPACE)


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
	finished.append("leave")


## The whole life of a playable job: prompt, run again, keep, hand over.
func _playable_job(main: Node) -> void:
	await _settle()
	await _press(KEY_SPACE)
	var story: Story = main.get_child(0)
	story.playable = {&"supply_train": StandIn}
	await _open_stand_in(story)
	_check(story.page is StandIn, "GO TO WORK opens the job")
	await _press(KEY_ESCAPE)
	_check(story.leaving != null and story.leaving.in_job, "ESC in a job offers to hand it over")
	_check(not story.leaving.overflows(), "the prompt fits")
	story.page.end(&"poor", [&"hit_rockslide"])
	_check(story.page is StandIn, "a job ending under the prompt waits")
	await _settle()
	await _snap("leave_job")
	await _press(KEY_SPACE)
	_check(story.page is JobResult and not story.page.overflows(), "the result shows once the prompt closes, and fits")
	await _settle()
	await _snap("mishap")
	await _press(KEY_R)
	_check(story.page is StandIn, "R runs it again")
	_check(story.run.state.tiers.is_empty() and story.run.state.laid_up == &"", "a thrown-away run is not booked")
	story.page.end(&"strong")
	await _press(KEY_SPACE)
	_check(story.page is JobResult, "mashing the work key does not skip the result")
	await _settle()
	await _press(KEY_SPACE)
	_check(story.run.state.tiers == {&"supply_train": &"strong"} and story.run.state.crew == StoryState.new().crew, "only the kept run is booked")
	await _open_stand_in(story)
	await _press(KEY_ESCAPE)
	await _settle()
	await _press(KEY_C)
	_check(story.page is CrewHandlesIt and story.leaving == null, "a job can be handed over halfway")
	story.closed.emit()
	await get_tree().process_frame
	finished.append("job")


func _open_stand_in(story: Story) -> void:
	await _open_job(story, 3)


func _open_job(story: Story, beat: int) -> void:
	story.run.index = beat
	story._show_beat()
	for i in 2:
		await _settle()
		if i == 1:
			_check(not story.page.overflows(), "a playable order sheet fits")
			await _snap("orders")
		await _press(KEY_SPACE)


## Every job in PLAYABLE, worked with real keys, stopped, resumed and handed over.
func _real_jobs(main: Node) -> void:
	await _settle()
	await _press(KEY_SPACE)
	var story: Story = main.get_child(0)
	for i in StoryBeats.BEATS.size():
		if not Story.PLAYABLE.has(StoryBeats.BEATS[i].get("id", &"")):
			continue
		var id: StringName = StoryBeats.BEATS[i].id
		await _open_job(story, i)
		var job := story.page as JobScreen
		_check(job != null and job.get_script() == Story.PLAYABLE[id], "%s opens from its orders" % id)
		await _work_keys(id, job)
		await _snap(id)
		await _press(KEY_ESCAPE)
		_check(story.leaving != null and story.leaving.in_job, "%s can be stopped" % id)
		var stood := job.t
		await _settle()
		await _snap("%s_stopped" % id)
		_check(job.t == stood, "%s waits while it is stopped" % id)
		await _press(KEY_SPACE)
		await _settle()
		_check(story.page == job and job.t > stood, "%s goes on afterwards" % id)
		await _press(KEY_ESCAPE)
		await _settle()
		await _press(KEY_C)
		_check(story.page is CrewHandlesIt, "%s can be handed over" % id)
		await _open_job(story, i)            # and once to its own end
		_run_out_the_clock(story.page)
		await get_tree().create_timer(4.0).timeout
		_check(story.page is JobResult, "%s ends in a result" % id)
	story.closed.emit()
	await get_tree().process_frame
	finished.append("real jobs")


## Holds each key in turn and looks for what it should do.
func _work_keys(id: StringName, job: JobScreen) -> void:
	var r: Variant = job.rules
	var keys: Array[Array] = []
	match id:
		&"supply_train":
			keys = [
				[KEY_UP, 0.2, func(): return r._whistling],
				[KEY_SPACE, 0.3, func(): return r.sanding],
				[KEY_RIGHT, 3.0, func(): return r.throttle > 0.9 and r.v[0] > 20.0],
				[KEY_LEFT, 1.0, func(): return r.brake > 0.5]]
		&"the_heading":
			r.bays[9].timber = false
			keys = [
				[KEY_A, 0.3, func(): return r.px < 780.0],
				[KEY_D, 1.2, func(): return r.at_face()],
				[KEY_E, 0.4, func(): return r.setting > 0.0],
				[KEY_Q, 0.2, func(): return r.shout > 0.0],
				[KEY_1, 0.2, func(): return r.powder == 0],
				[KEY_3, 0.2, func(): return r.powder == 2],
				[KEY_W, 0.3, func(): return r.aim < 400.0],
				[KEY_S, 0.9, func(): return r.aim > 410.0],
				[KEY_SPACE, 1.5, func(): return r.drilling and r.blast_ready()],
				[KEY_F, 0.2, func(): return r.fuse > 0.0]]
		&"under_the_bay":
			await get_tree().create_timer(2.0).timeout      # the first pipe swings out
			keys = [
				[KEY_D, 0.4, func(): return r.bv > 25.0],
				[KEY_A, 0.8, func(): return r.bv < -25.0],
				[KEY_S, 1.0, func(): return r.rope_v > 100.0],
				[KEY_W, 1.0, func(): return r.rope_v < -100.0],
				[KEY_SPACE, 0.4, func():
					var before: float = r.joint
					r.phase = &"seated"
					r.x = r.bx
					r.step(0.05, job._keys())
					return r.joint > before]]
	_check(not keys.is_empty(), "%s has its keys listed here" % id)
	for k in keys:
		_hold(k[0], true)
		await get_tree().create_timer(k[1]).timeout
		_check(k[2].call(), "%s: %s does its work" % [id, OS.get_keycode_string(k[0])])
		_hold(k[0], false)
		await get_tree().process_frame


func _run_out_the_clock(job: JobScreen) -> void:
	if job is SupplyTrain:
		job.rules.time = job.rules.day - 0.1
	elif job is HeadingJob or job is UnderTheBay:
		job.rules.clock = 0.1


func _hold(key: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _mouse(main: Node) -> void:
	await _settle()
	await _click(main.get_child(0).buttons[0].rect.get_center())
	_check(main.get_child(0) is Story, "a click begins the story")
	var story: Story = main.get_child(0)
	story.run.index = 10                 # a page whose CARRY ON lies over the next choices
	story._show_beat()
	await _settle()
	var at: Vector2 = story.page.buttons[0].rect.get_center()
	await _click(at)
	_check(story.run.index == 11, "a click carries on")
	await _click(at, true)
	await get_tree().create_timer(0.4).timeout
	await _click(at)
	_check(story.run.index == 11, "a double or hasty click does not answer the next card")
	await _settle()
	await _click(story.page.buttons[1].rect.get_center())
	_check(story.run.state.picks.get(&"mud_bay_and_bridge_finance") == 1, "a click answers a choice")
	story.closed.emit()
	await get_tree().process_frame
	finished.append("mouse")


## H lays the real documents over any page that tells history, and never over
## one whose ending is still to come.
func _records(main: Node) -> void:
	var opened: Array[String] = []
	var real := RecordScreen.visit
	RecordScreen.visit = func(url: String): opened.append(url)
	await _settle()
	await _read(main, main.get_child(0), "the title")
	await _press(KEY_SPACE)
	var story: Story = main.get_child(0)
	for i in StoryBeats.BEATS.size():
		var b: Dictionary = StoryBeats.BEATS[i]
		if not b.kind in [&"page", &"after", &"choice", &"memorial", &"roll_call"]:
			continue
		story.run.index = i
		story._show_beat()
		if b.kind in [&"choice", &"memorial"] or (b.kind == &"page" and b.get("split", false)):
			_check(not story.page.buttons.any(func(x): return x.answer == StoryScreen.RECORD), "beat %d keeps the record back" % i)
		else:
			await _settle()
			await _read(story, story.page, "beat %d" % i)
			_check(story.run.index == i, "reading leaves beat %d where it was" % i)
	story.run.index = 3
	story._show_orders()
	await _settle()
	await _read(story, story.page, "the orders")
	story._show_result(MinigameResult.make(&"supply_train", 0, &"fair"), true)
	await _settle()
	await _read(story, story.page, "a result")
	await _press(KEY_H)
	await _settle()
	var paper := story.get_child(-1) as RecordScreen
	await _click(paper.buttons[0].rect.get_center())
	_check(opened.size() == 1 and opened[0].begins_with("https://"), "a click opens the document")
	story.closed.emit()
	await get_tree().process_frame
	RecordScreen.visit = real            # a stand-in left here crashes Godot 4.7 as it quits
	finished.append("records")


func _read(parent: Node, page: StoryScreen, what: String) -> void:
	await _press(KEY_H)
	var paper := parent.get_child(-1) as RecordScreen
	_check(paper != null, "H opens the records from %s" % what)
	if paper == null:
		return
	await _settle()
	await _snap("record_" + what.replace(" ", "_"))
	await _press(KEY_ESCAPE)
	await get_tree().process_frame
	_check(not is_instance_valid(paper) and page.is_inside_tree() and page.can_process(), "ESC goes back to %s" % what)
	await _settle()


func _click(at: Vector2, double := false) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = get_tree().root.get_final_transform() * at
		e.global_position = e.position
		e.pressed = down
		e.double_click = double and down
		Input.parse_input_event(e)
		await get_tree().process_frame


func _settle() -> void:
	await get_tree().create_timer(StoryScreen.LONG_GUARD + 0.15).timeout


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
	RenderingServer.force_draw(false)      # draws even while the window is covered
	get_viewport().get_texture().get_image().save_png("%s/%03d_%s.png" % [shots, count, tag])


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)
