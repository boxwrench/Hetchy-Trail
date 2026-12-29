extends Node
## Plays Under the Bay many times without drawing it, then opens the real screen
## for a moment. Run: godot --headless res://tools/bay_check.tscn

const SEEDS := 40
const USUAL := {"stores": 1, "shift": 1, "pace": 1, "out": &""}
const LEAST := {"stores": 0, "shift": 0, "pace": 0, "out": &""}
const MOST := {"stores": 2, "shift": 2, "pace": 2, "out": &""}
const STEP := 1.0 / 60.0

var passed := 0
var failures: Array[String] = []


func _ready() -> void:
	var careful := _many(&"careful", USUAL)
	var first := _many(&"first", USUAL)
	var timid := _many(&"timid", USUAL)
	var rushed := _many(&"rushed", USUAL)
	_check(careful.strong >= SEEDS * 0.75 and careful.poor == 0, "careful play is usually strong with the usual help")
	_check(first.poor <= SEEDS / 8 and first.strong < careful.strong, "a first try is usually fair, with room to do better")
	_check(timid.strong + rushed.strong == 0, "timid and rushed play are never strong")
	_check(rushed.cracked > careful.cracked, "rushing cracks more pipe")
	for out: StringName in [&"", &"dutch", &"mateo", &"finn"]:
		var least := _with(LEAST, {"out": out})
		_check(_many(&"careful", least, "least, out: %s" % out).poor == 0, "the least help with '%s' out still allows a fair result" % out)
		_check(_many(&"first", least, "least, out: %s" % out).poor <= SEEDS / 4, "a first try on the least help with '%s' out is usually fair" % out)
	_many(&"careful", MOST, "most")
	_many(&"first", MOST, "most")
	_help_counts()
	_signals()
	_iron()
	_edges()
	await _screen()
	for f in failures:
		print("BAY FAIL: ", f)
	if failures.is_empty():
		print("BAY PASS (%d checks)" % passed)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)


func _with(base: Dictionary, more: Dictionary) -> Dictionary:
	return base.merged(more, true)


func _config(params: Dictionary, p_seed: int) -> MinigameConfig:
	var cfg := MinigameConfig.new()
	cfg.minigame_id = &"under_the_bay"
	cfg.params = params
	cfg.seed = p_seed
	return cfg


func _run(params := USUAL, p_seed := 1) -> BayRun:
	return BayRun.new(_config(params, p_seed))


## The same habits on every seed, spread over the processor's cores.
func _many(kind: StringName, params: Dictionary, label := "usual") -> Dictionary:
	var runs: Array[BayRun] = []
	for i in SEEDS:
		runs.append(_run(params, i + 1))
	var job := WorkerThreadPool.add_group_task(func(i: int): BayDriver.new(runs[i], kind).play_out(), SEEDS)
	WorkerThreadPool.wait_for_group_task_completion(job)
	var sum := {"poor": 0, "fair": 0, "strong": 0, "laid": 0, "cracked": 0}
	for run in runs:
		var r := run.result(&"under_the_bay")
		sum[String(r.tier)] += 1
		sum.laid += run.laid
		sum.cracked += run.cracked
		if not r.is_valid() or run.time + UnderTheBay.CLOSING > JobScreen.LONGEST:
			failures.append("%s %s ends well inside the limit (%.0f s)" % [kind, label, run.time])
	print("%-8s %-18s poor %2d fair %2d strong %2d | joints %.1f | cracked %.1f" % [kind, label, sum.poor, sum.fair, sum.strong, sum.laid / float(SEEDS), sum.cracked / float(SEEDS)])
	return sum


## Stores, shift, pace, and each man, all do something.
func _help_counts() -> void:
	var least := _run(LEAST)
	var most := _run(MOST)
	_check(least.spares < _run().spares and _run().spares < most.spares, "stores set the spares")
	_check(least.day < _run().day and _run().day < most.day, "public support sets the length of the day")
	_check(_joint_time(MOST) < _joint_time(USUAL) and _joint_time(USUAL) < _joint_time(LEAST), "a fresh crew makes joints faster")
	_check(_joint_time(_with(USUAL, {"out": &"finn"})) > _joint_time(USUAL), "Finn is missed")
	_check(_after(3.6, {"winch": 1.0}, _with(USUAL, {"out": &"dutch"})).y < _after(3.6, {"winch": 1.0}, USUAL).y, "Dutch is missed")
	_check(_after(2.5, {"move": 1.0}, _with(USUAL, {"out": &"mateo"})).bx < _after(2.5, {"move": 1.0}, USUAL).bx, "Mateo is missed")
	_check(_run(USUAL, 1).steamers != _run(USUAL, 2).steamers, "no two days are the same")


func _after(seconds: float, keys: Dictionary, params: Dictionary) -> BayRun:
	var run := _run(params)
	while run.time < seconds:
		run.step(STEP, _with(BayRun.IDLE, keys))
	return run


func _seated(params := USUAL) -> BayRun:
	var run := _run(params)
	run.phase = &"lower"
	run.x = run.target().x + 2.0
	run.vx = -20.0
	run.rope = run.target().y - BayRun.BOOM
	run.bx = run.target().x - 10.0
	run.step(STEP, BayRun.IDLE)
	while run.phase == &"lower" and run.time < 4.0:
		run.step(STEP, BayRun.IDLE)
	return run


func _joint_time(params: Dictionary) -> float:
	var run := _seated(params)
	var from := run.time
	while run.laid == 0 and run.time < 20.0:
		run.bx = run.x                    # held perfectly still
		run.step(STEP, _with(BayRun.IDLE, {"work": true}))
	return run.time - from


## The diver points the way the prompt says, even when a wake comes.
func _signals() -> void:
	var run := _run()
	run.phase = &"lower"
	run.x = run.target().x + 40.0
	run.y = run.target().y - 60.0
	_check(run.signal_from_below() == Vector2.DOWN, "clear of the line, the diver wants her down")
	run.wake = 3.0
	_check(run.signal_from_below() == Vector2.UP, "in a wake, the diver wants her up")
	run.wake = 0.0
	run.x = run.target().x - 5.0
	_check(run.signal_from_below() == Vector2.RIGHT, "over the last pipe, the diver wants her clear")
	run.x = run.target().x + 40.0
	run.y = BayRun.rest(run.x) - 3.0
	_check(run.signal_from_below() == Vector2.LEFT, "on the floor, the diver wants her home")


## What cracks a pipe, and what only rings it.
func _iron() -> void:
	_check(_seated().phase == &"seated", "a gentle slide seats her")
	var pulled := _seated()
	pulled.bx = pulled.x + BayRun.PULL + 5.0
	pulled.step(STEP, BayRun.IDLE)
	_check(pulled.phase == &"lower" and pulled.laid == 0, "a drifting barge drags her out again")
	var run := _run()
	run.phase = &"lower"
	for i in BayRun.KNOCKS - 1:
		run._knock(50.0, "")
		run._hush = 0.0
	_check(run.cracked == 0, "small knocks are forgiven")
	run._knock(50.0, "")
	_check(run.cracked == 1 and run.spares == 1 and run.phase == &"away", "the third cracks her and costs a spare")
	run.spares = 0
	run.phase = &"lower"
	run._hush = 0.0
	run._knock(BayRun.HARD + 1.0, "")
	_check(run.cracked == 2 and run.spares == 0, "a hard knock cracks her at once")
	while run.phase != &"lower" and not run.over:
		run.step(STEP, BayRun.IDLE)
	_check(run.phase == &"lower" and not run.broken and not run.over, "with no spares another still comes")


## Leaning on any one key all day ends poor, and ends.
func _edges() -> void:
	for keys: Dictionary in [{}, {"move": 1.0}, {"move": -1.0}, {"winch": 1.0}, {"winch": -1.0}, {"move": -1.0, "winch": 1.0, "work": true}]:
		var run := _run()
		var sane := true
		while not run.over:
			run.step(STEP, _with(BayRun.IDLE, keys))
			sane = sane and absf(run.bx - run.target().x) <= BayRun.FAR + BayRun.LEN and is_finite(run.x) and run.height() > -1.0
		_check(run.tier() == &"poor" and sane, "holding %s all day ends poor, with the pipe still in the bay" % keys)


## The real page, played by the driver until it reports a result.
func _screen() -> void:
	var story := StoryRun.new()
	while story.beat().get("id", &"") != &"under_the_bay":
		story.index += 1
	var job := UnderTheBay.new()
	var got: Array[MinigameResult] = []
	job.finished.connect(func(r): got.append(r))
	add_child(job)
	job.open_job(story, _config(USUAL, 3))
	job.driver = BayDriver.new(job.rules, &"careful")
	var frames := 0
	while got.is_empty() and frames < 3000:
		job.driver.kind = &"rushed" if job.rules.laid == 1 and job.rules.cracked == 0 else &"careful"
		job._process(0.1)              # hurried along; the engine still draws it
		await get_tree().process_frame
		frames += 1
	for i in 10:
		job._process(0.2)              # long enough for a second report to show
		await get_tree().process_frame
	_check(got.size() == 1 and got[0].is_valid(), "the screen plays to its end and reports once")
	_check(job.painted > 20 and job.world.painted > 20, "the screen draws its world and its card")
	job.queue_free()
