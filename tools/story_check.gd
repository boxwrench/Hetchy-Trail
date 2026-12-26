extends Node
## Plays the story's rules headlessly: godot --headless res://tools/story_check.tscn

var passed := 0
var failures: Array[String] = []


func _ready() -> void:
	_state_rules()
	_walks()
	_abandoned_run()
	_effects()
	for f in failures:
		print("STORY FAIL: ", f)
	if failures.is_empty():
		print("STORY PASS (%d checks)" % passed)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)


func _result(job: StringName, tier: StringName, mishaps: Array[StringName] = []) -> MinigameResult:
	var r := MinigameResult.make(job, 0, tier)
	r.mishaps = mishaps
	return r


func _state_rules() -> void:
	var s := StoryState.new()
	var drain := EventChoice.new()
	drain.funds_delta = -5
	drain.public_support_delta = -5
	drain.crew_wellbeing_delta = -5
	for i in 12:
		s.apply(drain)
	_check(s.funds == 0 and s.support == 0 and s.crew == 0, "metrics stop at zero")
	_check(s.stores() == 0 and s.shift() == 0 and s.pace() == 0, "zero metrics give the leanest help")
	var gain := EventChoice.new()
	gain.public_support_delta = 5
	gain.crew_wellbeing_delta = 5
	gain.funds_delta = 1
	for i in 4:
		s.apply(gain)
	_check(s.support == 10 and s.crew == 10, "support and crew stop at ten")
	_check(s.funds == 4, "money can recover from zero")

	var sheet := JobSheet.new()
	sheet.job_id = &"test"
	for tier in MinigameResult.TIERS:
		sheet.outcomes[tier] = EventChoice.new()
	sheet.mishaps = {&"a": drain, &"b": EventChoice.new(), &"c": EventChoice.new()}
	sheet.lays_up = {&"a": &"finn", &"b": &"mateo"}
	s = StoryState.new()
	s.finish_job(sheet, _result(&"test", &"fair", [&"a", &"b", &"a"]))
	_check(s.laid_up == &"finn", "only the first man is laid up")
	_check(s.funds == 25, "a repeated mishap is charged once")
	s.finish_job(sheet, _result(&"test", &"fair", [&"c"]))
	_check(s.laid_up == &"", "he is back after one job")
	for case in [[&"poor", &"hard_won"], [&"fair", &"steady"], [&"strong", &"proud"]]:
		s = StoryState.new()
		for i in 6:
			s.tiers[i] = case[0]
		_check(s.ending() == case[1], "six %s end %s" % case)


## Plays start to finish. answer -1 takes the canonical choice on every card.
func _play(tier: StringName, answer: int) -> StoryRun:
	var run := StoryRun.new()
	var tag := "%s/%d" % [tier, answer]
	var steps := 0
	while not run.is_last() and steps < 100:
		steps += 1
		var b := run.beat()
		if b.has("id") and b.kind != &"job":
			var c := run.card()
			_check(c != null, "%s: card %s exists" % [tag, b.id])
			_check(c.hazard_kind == &"" and not b.id in [&"sierra_snows", &"red_mountain_bar", &"under_the_san_joaquin"], "%s: %s belongs in the story" % [tag, b.id])
			for flag in c.required_flags:
				_check(run.state.flags.has(flag), "%s: %s needs %s" % [tag, b.id, flag])
		_check(_scene_ids().has(b.scene), "%s: scene %s exists" % [tag, b.scene])
		match b.kind:
			&"choice":
				_check(not run.choose(2) and not run.choose(-1), "%s: %s refuses a missing answer" % [tag, b.id])
				_check(run.choose(answer if answer >= 0 else run.card().canonical_choice), "%s: %s answers" % [tag, b.id])
			&"job":
				_check(run.sheet() != null, "%s: job %s exists" % [tag, b.id])
				_check(not (b.id == &"squeezing_ground" and run.state.laid_up != &""), "%s: nobody is out after the memorial" % tag)
				run.keep(_result(b.id, tier))
			&"memorial":
				var was := [run.state.funds, run.state.support, run.state.readiness, run.state.crew, run.state.seasons]
				run.advance()
				_check(was == [run.state.funds, run.state.support, run.state.readiness, run.state.crew, run.state.seasons], "%s: the memorial costs nothing" % tag)
				continue
		run.advance()
	_check(run.beat().kind == &"roll_call", "%s: reaches roll call" % tag)
	for flag in GameState.SYSTEM_FLAGS:
		_check(run.state.flags.has(flag), "%s: %s granted" % [tag, flag])
	_check(run.state.tiers.size() == 6, "%s: six jobs done" % tag)
	return run


func _scene_ids() -> Array[StringName]:
	return PosterScenes.IDS


func _walks() -> void:
	for answer in [-1, 0, 1]:
		_check(_play(&"poor", answer).state.ending() == &"hard_won", "all poor ends hard-won")
		_check(_play(&"fair", answer).state.ending() == &"steady", "all fair, or all skipped, ends steady")
		_check(_play(&"strong", answer).state.ending() == &"proud", "all strong ends proud")
	var again := StoryRun.new()
	_check(again.index == 0 and again.state.funds == 30 and again.state.flags.is_empty() and again.state.picks.is_empty(), "a second story starts clean")


func _abandoned_run() -> void:
	var a := StoryRun.new()
	while a.beat().kind != &"job":
		if a.beat().kind == &"choice":
			a.choose(0)
		a.advance()
	var before := [a.state.funds, a.state.crew, a.state.laid_up]
	a.job_config()                   # opened, played badly, thrown away
	_check(before == [a.state.funds, a.state.crew, a.state.laid_up], "opening a job costs nothing")
	_check(a.job_config().params.bonus_seconds == 15, "the full road buys daylight")


func _effects() -> void:
	for event_id in StoryBeats.EFFECTS:
		var asked := -1
		var used := {}
		for i in StoryBeats.BEATS.size():
			var b := StoryBeats.BEATS[i]
			if b.get("id", &"") == event_id and asked < 0:
				asked = i
			used[b.get("id", &"")] = i
		for pick in StoryBeats.EFFECTS[event_id]:
			var job: StringName = StoryBeats.EFFECTS[event_id][pick].job
			_check(asked >= 0 and used.get(job, -1) > asked, "%s is asked before %s" % [event_id, job])
