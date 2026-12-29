class_name Story
extends Control
## Runs the story on screen: asks StoryRun where we are, shows the page for it,
## and passes the answer back. Rules live in StoryRun; pictures in the screens.

signal closed

## job_id -> preload() of a JobScreen script, for jobs that can be played.
## Everything else is handled by the crew.
const PLAYABLE := {
	&"supply_train": preload("res://scenes/story/jobs/supply_train/supply_train.gd"),
	&"the_heading": preload("res://scenes/story/jobs/heading/heading.gd"),
	&"under_the_bay": preload("res://scenes/story/jobs/under_the_bay/under_the_bay.gd"),
}

var run := StoryRun.new()
var page: StoryScreen
var leaving: LeaveScreen
var playable: Dictionary = PLAYABLE  # tools swap in a stand-in job here
var held: Callable                   # a job that ended while the prompt was up


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	add_child(layer)
	var grain := ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = load("res://scenes/story/art/grain.gdshader")
	grain.material = ink
	layer.add_child(grain)
	_show_beat()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.keycode == KEY_ESCAPE and leaving == null:
		get_viewport().set_input_as_handled()
		_ask_to_leave()


func _ask_to_leave() -> void:
	page.process_mode = Node.PROCESS_MODE_DISABLED
	leaving = LeaveScreen.new()
	leaving.in_job = page is JobScreen and not page is CrewHandlesIt
	add_child(leaving)
	leaving.open(run)
	leaving.done.connect(_on_leave_answer)


func _on_leave_answer(answer: int) -> void:
	leaving.queue_free()
	leaving = null
	var ended := held
	held = Callable()
	match answer:
		LeaveScreen.LEAVE:
			closed.emit()
		LeaveScreen.HAND_OVER:
			_open_job(false)
		_:
			page.process_mode = Node.PROCESS_MODE_INHERIT
			page.rearm()
			if ended.is_valid():
				ended.call()


func _show(screen: StoryScreen, on_done: Callable) -> void:
	if page != null:
		remove_child(page)
		page.queue_free()
	page = screen
	add_child(page)
	page.open(run)
	page.done.connect(on_done)
	page.record_wanted.connect(_show_record)


## The documents behind this page. At the roll call, all of them.
func _show_record() -> void:
	var title := ""
	if run.card() != null:
		title = run.card().title
	elif run.sheet() != null:
		title = run.sheet().title
	RecordScreen.over(self, page, run, run.beat().get("id", &""), title)


func _next(_answer := -1) -> void:
	if run.is_last():
		closed.emit()
		return
	run.advance()
	_show_beat()


func _show_beat() -> void:
	match run.beat().kind:
		&"crew", &"roll_call":
			_show(CrewScreen.new(), _next)
		&"map":
			_show(MapScreen.new(), _next)
		&"memorial":
			_show(MemorialScreen.new(), _next)
		&"choice":
			_show_card(CardScreen.Mode.ASK, _on_choice)
		&"after":
			_show_card(CardScreen.Mode.TELL, _next)
		&"page":
			_show_card(CardScreen.Mode.PAGE, _next)
		&"job":
			_show(MapScreen.new(), func(_a): _show_orders())


func _show_card(mode: CardScreen.Mode, on_done: Callable) -> void:
	var screen := CardScreen.new()
	screen.mode = mode
	_show(screen, on_done)


func _on_choice(answer: int) -> void:
	if not run.choose(answer):
		return
	if run.beat().get("split", false):
		_next()
	else:
		_show_card(CardScreen.Mode.TELL, _next)


func _show_orders() -> void:
	var sheet := OrderSheet.new()
	sheet.playable = playable.has(run.beat().id)
	_show(sheet, func(answer: int): _open_job(answer == OrderSheet.PLAY))


func _open_job(play_it: bool) -> void:
	var job: JobScreen = playable[run.beat().id].new() if play_it else CrewHandlesIt.new()
	if page != null:
		remove_child(page)
		page.queue_free()
	page = job
	add_child(job)
	job.finished.connect(_show_result.bind(play_it), CONNECT_ONE_SHOT)
	job.open_job(run, run.job_config())


func _show_result(result: MinigameResult, played: bool) -> void:
	if leaving != null:
		held = _show_result.bind(result, played)
		return
	var screen := JobResult.new()
	screen.result = result
	screen.can_repeat = played
	_show(screen, func(answer: int):
		if answer == JobResult.AGAIN:
			_open_job(true)
		else:
			run.keep(result)
			_next())
