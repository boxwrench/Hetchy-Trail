class_name HeadingDriver
extends RefCounted
## Plays The Heading by itself, for checks and films only. Four habits:
## careful, unsure (careful, but stands thinking a third of the time, like a
## first shift), timid (light powder, props everything) and reckless (heavy
## powder, no timber, never goes back for a man).

var run: HeadingRun
var kind: StringName
var inp := {}


func _init(p_run: HeadingRun, p_kind: StringName) -> void:
	run = p_run
	kind = p_kind


## Plays to the end and returns the seconds it took.
func play_out(limit := 400.0) -> float:
	var t := 0.0
	while not run.over and t < limit:
		run.step(1.0 / 60.0, think())
		t += 1.0 / 60.0
	return t


func think() -> Dictionary:
	inp = HeadingRun.IDLE.duplicate()
	inp.powder = {&"reckless": 2, &"timid": 0}.get(kind, 1)
	if kind == &"unsure" and fposmod(run.clock, 1.8) < 0.6:
		return inp
	if run.fuse > 0.0:
		_run_clear()
	elif not _prop_the_roof() and not _clear_rock() and _go(run.face_x - 45.0):
		_drill_the_face()
	return inp


## True once there.
func _go(x: float) -> bool:
	if absf(x - run.px) < 12.0:
		return true
	inp.move = signf(x - run.px)
	return false


func _run_clear() -> void:
	var down := run.fallen()
	if not down.is_empty() and kind != &"reckless":
		var trip: float = (absf(down.x - run.px) + maxf(0.0, down.x - run.face_x + HeadingRun.SAFE)) / 235.0
		if run.fuse > trip + 0.7:
			inp.use = _go(down.x)
			return
	_go(run.face_x - HeadingRun.SAFE - 60.0)


func _prop_the_roof() -> bool:
	if kind == &"reckless" or run.timbers <= 0:
		return false
	var i := run.worst_bay()
	if i < 0 or run.bays[i].crack <= (0.05 if kind == &"timid" else 0.35):
		return false
	if _go(minf((i + 0.5) * HeadingRun.BAY, run.face_x - 36.0)) or run.reach_bay() == i:
		inp.move = 0.0
		inp.use = true
	return true


func _clear_rock() -> bool:
	if run.muck <= 0.0:
		return false
	inp.work = _go(maxf(run.muck_x0 + 5.0, run.face_x - 70.0))
	return true


func _drill_the_face() -> void:
	for y: float in [335.0, 382.0, 429.0, 476.0]:
		for s in run.seams:
			if kind != &"reckless" and absf(s - y) < 16.0:
				y = s + (17.0 if y >= s and s < 465.0 else -17.0)     # stay on the face
		if run.holes.any(func(h): return absf(h.y - y) < 19.0 and h.depth >= 1.0):
			continue
		if absf(run.aim - y) > 4.0:
			inp.aim = signf(y - run.aim)
		else:
			inp.work = run.heat < 0.88 and run.jam <= 0.0
		return
	inp.light = true
