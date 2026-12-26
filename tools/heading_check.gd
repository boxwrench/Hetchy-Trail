extends Node
## Plays The Heading many times without drawing it, then opens the real screen
## for a moment. Run: godot --headless res://tools/heading_check.tscn

const SEEDS := 40
const USUAL := {"stores": 1, "shift": 1, "pace": 1, "out": &""}
const LEAST := {"stores": 0, "shift": 0, "pace": 0, "out": &""}
const MOST := {"stores": 2, "shift": 2, "pace": 2, "out": &""}

var passed := 0
var failures: Array[String] = []
var sheet: JobSheet = StoryRun.new().sheets[&"the_heading"]


func _ready() -> void:
	var careful := _many(&"careful", USUAL)
	var timid := _many(&"timid", USUAL)
	var reckless := _many(&"reckless", USUAL)
	var unsure := _many(&"unsure", USUAL)
	_check(unsure.poor <= SEEDS / 8 and unsure.strong < careful.strong, "a first shift is usually fair, with room to do better")
	_check(careful.points > timid.points and careful.points > reckless.points, "careful play does best")
	_check(careful.strong >= SEEDS / 2, "careful play is usually strong with the usual help")
	_check(timid.strong + reckless.strong <= SEEDS / 4, "timid and reckless play are rarely strong")
	_check(reckless.mishaps > careful.mishaps, "reckless play gets more men hurt")
	var short := _many(&"careful", _with(USUAL, {"bonus_seconds": -30, "extra_timber": 2}), "short shift")
	_check(short.seconds < careful.seconds - 20.0, "bonus_seconds changes the shift")
	_check(HeadingRun.new(_config(_with(USUAL, {"extra_timber": 2}), 1)).timbers == HeadingRun.new(_config(USUAL, 1)).timbers + 2, "extra_timber reaches the stack")
	for out: StringName in [&"", &"dutch", &"mateo", &"finn"]:
		var least := _many(&"careful", _with(LEAST, {"out": out}), "least, out: %s" % out)
		_check(least.fair + least.strong >= SEEDS * 0.75, "the least help with '%s' out still allows a fair result" % out)
	var worst := _many(&"careful", _with(LEAST, {"bonus_seconds": -30, "extra_timber": 2}), "least, short")
	_check(worst.fair + worst.strong >= SEEDS / 2, "the least help and the short shift still allow a fair result")
	_many(&"careful", MOST, "most")
	_someone_out()
	_one_man_at_most()
	_called_back()
	await _screen()
	for f in failures:
		print("HEADING FAIL: ", f)
	if failures.is_empty():
		print("HEADING PASS (%d checks)" % passed)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)


func _with(base: Dictionary, more: Dictionary) -> Dictionary:
	var p := base.duplicate()
	p.merge(more, true)
	return p


func _config(params: Dictionary, p_seed: int) -> MinigameConfig:
	var cfg := MinigameConfig.new()
	cfg.minigame_id = &"the_heading"
	cfg.params = params
	cfg.seed = p_seed
	return cfg


## The same habits on every seed, spread over the processor's cores.
func _play(kind: StringName, params: Dictionary, count: int, hp := 2) -> Array[Dictionary]:
	var shifts: Array[Dictionary] = []
	for i in count:
		var run := HeadingRun.new(_config(params, i + 1))
		run.hp = hp
		shifts.append({"run": run, "timbers": run.timbers, "seconds": 0.0})
	var job := WorkerThreadPool.add_group_task(func(i: int):
		shifts[i].seconds = HeadingDriver.new(shifts[i].run, kind).play_out(), count)
	WorkerThreadPool.wait_for_group_task_completion(job)
	return shifts


func _many(kind: StringName, params: Dictionary, label := "usual") -> Dictionary:
	var sum := {"poor": 0, "fair": 0, "strong": 0, "points": 0, "mishaps": 0, "seconds": 0.0}
	var ft := 0.0
	var knocked := 0
	var used := 0
	var shifts := _play(kind, params, SEEDS)
	for i in SEEDS:
		var run: HeadingRun = shifts[i].run
		var had: int = shifts[i].timbers
		var secs: float = shifts[i].seconds
		var r := run.result(&"the_heading")
		sum[String(r.tier)] += 1
		sum.points += MinigameResult.TIERS.find(r.tier)
		sum.mishaps += r.mishaps.size()
		sum.seconds += secs / SEEDS
		ft += run.feet() / SEEDS
		knocked += int(run.knocked_out)
		used += had - run.timbers
		if not r.is_valid() or not run.over or secs + HeadingJob.CLOSING > JobScreen.LONGEST:
			failures.append("%s %s seed %d ends well inside the limit (%.0f s)" % [kind, label, i + 1, secs])
		for m in r.mishaps:
			if not sheet.mishaps.has(m):
				failures.append("mishap %s is not on the job sheet" % m)
	print("%-9s %-18s poor %2d fair %2d strong %2d | %.0f ft | mishaps %2d | knocked out %d | sets %.1f | %.0f s" % [kind, label, sum.poor, sum.fair, sum.strong, ft, sum.mishaps, knocked, used / float(SEEDS), sum.seconds])
	return sum


## A man who is laid up is not in the heading, and cannot be hurt there.
func _someone_out() -> void:
	for pair in [[&"dutch", &"caught_by_blast"], [&"mateo", &"roof_fall"]]:
		var clean := true
		for i in SEEDS:
			var run := HeadingRun.new(_config(_with(USUAL, {"out": pair[0]}), i + 1))
			clean = clean and run.crew.size() == 2
			HeadingDriver.new(run, &"reckless").play_out()
			clean = clean and not run.mishaps.has(pair[1])
		_check(clean, "%s cannot be hurt while he is laid up" % pair[0])


## Reckless hands on many seeds: one man hurt at the very most.
func _one_man_at_most() -> void:
	var most := 0
	# 99: you are never carried out, so there is time for it to go wrong twice
	for shift in _play(&"reckless", MOST, SEEDS * 2, 99):
		most = maxi(most, shift.run.mishaps.size())
	_check(most == 1, "a bad shift hurts one man, not %d" % most)


## With no timber left, one shout keeps Mateo out from under a bad roof.
func _called_back() -> void:
	var run := HeadingRun.new(_config(USUAL, 1))
	run.timbers = 0
	run.bays[9].merge({"timber": false, "crack": 0.75, "rate": 0.03}, true)
	var inp := HeadingRun.IDLE.duplicate()
	inp.shout = true
	run.step(1.0 / 60.0, inp)
	inp.shout = false
	while run.bays[9].rubble <= 0.0 and not run.over:
		run.step(1.0 / 60.0, inp)
	_check(run.bays[9].rubble > 0.0 and run.mishaps.is_empty(), "Mateo stays out once he is shouted back")


## The real page, played by the driver at speed until it reports a result.
func _screen() -> void:
	var story := StoryRun.new()
	while story.beat().get("id", &"") != &"the_heading":
		story.index += 1
	var job := HeadingJob.new()
	var got: Array[MinigameResult] = []
	add_child(job)
	job.finished.connect(func(r): got.append(r))
	var cfg := _config(_with(USUAL, {"bonus_seconds": -200}), 3)
	job.open_job(story, cfg)
	job.driver = HeadingDriver.new(job.rules, &"careful")
	Engine.time_scale = 12.0
	await get_tree().create_timer(HeadingJob.CLOSING + 90.0).timeout
	Engine.time_scale = 1.0
	_check(got.size() == 1 and got[0].is_valid(), "the screen reports one result")
	_check(job.painted > 20, "the screen draws its world and its card")
	job.queue_free()
