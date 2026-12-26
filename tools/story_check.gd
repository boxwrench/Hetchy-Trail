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


## A thrown-away run leaves no mark, and jobs count toward the time told at the end.
func _abandoned_run() -> void:
	_check(StoryRun.new().sheets[&"forty_seven_miles"].lays_up.is_empty(), "nobody can be laid up going into the memorial")
	var late := _play(&"poor", -1)
	var kept := _play(&"fair", -1)
	_check(kept.seasons_against_history() == 0, "the real choices and fair work keep the real pace")
	_check(late.seasons_against_history() > 0, "poor jobs are told as time lost")
	_check(late.state.seasons - kept.state.seasons == late.seasons_against_history(), "the time told is the time booked")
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
	# every setting, as the job receives it: [card, answer, job, key, value]
	for want in [
			[&"cut_the_first_road", 0, &"supply_train", "bonus_seconds", 15],
			[&"twelve_faces_one_line", 0, &"the_heading", "bonus_seconds", -30],
			[&"twelve_faces_one_line", 0, &"the_heading", "extra_timber", 2],
			[&"mud_bay_and_bridge_finance", 1, &"under_the_bay", "stores", 0],
			[&"six_camps_in_the_foothills", 1, &"record_month", "pace", 1],
			[&"the_803_foot_month", 0, &"record_month", "target", &"record"],
			[&"the_803_foot_month", 1, &"record_month", "target", &"steady"],
			[&"crane_ridge_closes_in", 0, &"squeezing_ground", "support", &"gunite"],
			[&"crane_ridge_closes_in", 1, &"squeezing_ground", "support", &"timber"]]:
		var run := StoryRun.new()
		run.state.picks[want[0]] = want[1]
		while run.beat().get("id", &"") != want[2]:
			run.index += 1
		_check(run.job_config().params.get(want[3]) == want[4], "%s answer %d sets %s" % [want[0], want[1] + 1, want[3]])
		run.state.picks[want[0]] = 1 - want[1]
		_check(run.job_config().params.get(want[3]) != want[4], "the other answer to %s does not" % want[0])
	var out := StoryRun.new()
	out.index = 3
	out.state.laid_up = &"finn"
	_check(out.job_config().params.out == &"finn", "a job is told who is laid up")
