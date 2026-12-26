extends Node
## Plays The Supply Train by rule, many times over, without drawing it, then
## opens the real screen for a moment. Run headlessly:
##   godot --headless res://tools/train_check.tscn

const RUNS := 10
const STEP := 1.0 / 60.0

var passed := 0
var failures: Array[String] = []


func _ready() -> void:
	var usual := {"stores": 1, "shift": 1, "pace": 1}
	var careful := _drive(&"careful", usual)
	var timid := _drive(&"timid", usual)
	var reckless := _drive(&"reckless", usual)
	var heavy := _drive(&"heavy", usual)
	_check(careful.strong == RUNS, "careful driving is strong")
	_check(careful.hurt == 0, "careful driving hurts nobody")
	_check(timid.strong == 0, "crawling is not strong")
	_check(reckless.strong == 0 and reckless.sacks < careful.sacks, "reckless driving is worse than careful")
	var blind := _drive(&"blind", usual)
	_check(blind.hurt == RUNS, "running into the slide lays a man up, once")
	_check(blind.strong == 0 and blind.fair > 0, "the slide costs a strong haul but not the whole load")
	_check(heavy.parted > 0 and heavy.poor == 0, "a parted coupling can be mended and the load brought in")

	var least := {"stores": 0, "shift": 0, "pace": 0}
	_check(_drive(&"careful", least).poor == 0, "the least help still allows a fair result")
	for who in JobScreen.CREW:
		_check(_drive(&"careful", usual.merged({"out": who})).poor == 0, "it can be done without %s" % who)
		_check(_drive(&"careful", least.merged({"out": who})).poor == 0, "it can be done without %s on the least help" % who)
	var most := {"stores": 2, "shift": 2, "pace": 2, "bonus_seconds": 15}
	_check(_run(most, 1).day <= JobScreen.LONGEST, "the longest day keeps to the limit")
	_check(_run(usual.merged({"bonus_seconds": 15}), 1).day == _run(usual, 1).day + 15, "the good road gives more daylight")
	_check(_run(least, 1).sand_use > _run(most, 1).sand_use, "stores set how long the sand lasts")

	_check(_run(least, 1).day < _run(usual, 1).day and _run(usual, 1).day < _run({"shift": 2}, 1).day, "public support sets the length of the day")
	_check(_tie_down({"pace": 0}) > _tie_down({"pace": 2}), "a fresh crew works faster")
	_backing_up()

	var idle := _run(usual, 1)
	while not idle.over:
		idle.step(STEP, {"steam": false, "brake": false, "sand": false, "whistle": false})
	_check(idle.result().tier == &"poor", "doing nothing ends, and ends poor")

	var sheet: JobSheet = StoryRun.new().sheets[&"supply_train"]
	_check(sheet.lays_up.has(&"hit_rockslide"), "the slide is on the job sheet")
	print("rules took %.1f s" % (Time.get_ticks_msec() / 1000.0))
	await _screen()
	print("with the screen %.1f s" % (Time.get_ticks_msec() / 1000.0))
	for f in failures:
		print("TRAIN FAIL: ", f)
	if failures.is_empty():
		print("TRAIN PASS (%d checks)" % passed)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)


func _config(params: Dictionary, p_seed: int) -> MinigameConfig:
	var cfg := MinigameConfig.new()
	cfg.minigame_id = &"supply_train"
	cfg.params = params
	cfg.seed = p_seed
	return cfg


func _run(params: Dictionary, p_seed: int) -> TrainRun:
	return TrainRun.new(_config(params, p_seed))


## The same drive on every seed, spread over the processor's cores.
func _drive(kind: StringName, params: Dictionary) -> Dictionary:
	var runs: Array[TrainRun] = []
	for s in RUNS:
		runs.append(_run(params, s + 1))
	var job := WorkerThreadPool.add_group_task(func(i: int):
		var driver := TrainDriver.new(kind, i + 1)
		while not runs[i].over:
			runs[i].step(STEP, driver.drive(runs[i])), RUNS)
	WorkerThreadPool.wait_for_group_task_completion(job)
	var sum := {"poor": 0, "fair": 0, "strong": 0, "hurt": 0, "sacks": 0.0, "light": 0.0, "parted": 0}
	for run in runs:
		var r := run.result()
		sum[String(r.tier)] += 1
		sum.hurt += r.mishaps.size()
		sum.sacks += float(run.aboard()) / RUNS
		sum.light += run.light() / RUNS
		sum.parted += run.times_parted
	print("%-9s %-24s poor %d fair %d strong %d | hurt %d | sacks %.0f | light %.0f | parted %d" % [kind, params.values(), sum.poor, sum.fair, sum.strong, sum.hurt, sum.sacks, sum.light, sum.parted])
	return sum


func _tie_down(params: Dictionary) -> float:
	var run := _run(params, 1)
	run.linked[2] = false
	while run.tied < 1.0:
		run.step(STEP, {"steam": false, "brake": true, "sand": false, "whistle": false})
	return run.time


## Wherever she parts, and however far she runs on, just holding LEFT brings her
## back to the cars for the loss of one sack at most.
func _backing_up() -> void:
	var sound := true
	for where: float in [1500, 2700, 3900, 4800, 5700, 7000, 8300, 9600, 10300]:
		for cut in TrainRun.CARS:
			var run := _run({}, 1)
			var forward := where - run.x[0]
			for i in run.x.size():
				run.x[i] += forward + (250.0 if i <= cut else 0.0)
			run.linked[cut] = false
			run.rock = 0.0
			run.cow = 1.0
			while not run.whole() and run.time < 60.0:
				run.step(STEP, {"steam": false, "brake": true, "sand": false, "whistle": false})
			if not run.whole() or run.aboard() < TrainRun.CARS * TrainRun.SACKS - 1:
				sound = false
				print("  parted behind %d at %d: coupled %s, sacks %d, gap %.0f, %.0f s" % [cut, where, run.whole(), run.aboard(), run.gap(cut), run.time])
	_check(sound, "holding LEFT couples up again anywhere, for a sack at most")


## The real screen, long enough to draw every part of the hill.
func _screen() -> void:
	var story := StoryRun.new()
	while story.beat().get("id", &"") != &"supply_train":
		story.index += 1
	var job := SupplyTrain.new()
	var results: Array[MinigameResult] = []
	job.finished.connect(func(r): results.append(r))
	add_child(job)
	job.open_job(story, _config({"stores": 1, "shift": 1, "pace": 1}, 1))
	job.driver = TrainDriver.new(&"heavy", 1).drive
	var frames := 0
	while results.is_empty() and frames < 6000:
		job._process(0.2)              # hurried along; the engine still draws it
		await get_tree().process_frame
		frames += 1
	for i in 10:                          # long enough for a second report to show
		job._process(0.2)
		await get_tree().process_frame
	_check(results.size() == 1 and results[0].is_valid(), "the screen plays to its end and reports once")
	_check(job.drawn > 20, "the screen was drawn")
