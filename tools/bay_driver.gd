class_name BayDriver
extends RefCounted
## Plays Under the Bay by itself, for checks and films only. Four habits:
## careful, first (slow to see and slow to act, like a first try), timid (creeps
## down the whole way) and rushed (drops her and shoves).

const LAG := {&"careful": 10, &"first": 22, &"timid": 14, &"rushed": 10}      # steps behind what is happening
const SLOW_AT := {&"careful": 105.0, &"first": 170.0, &"timid": 260.0}        # px above the floor
const TAP := {&"careful": 0.30, &"first": 0.24, &"timid": 0.17}               # seconds of each 0.55

var run: BayRun
var kind: StringName
var _seen: Array[Dictionary] = []


func _init(p_run: BayRun, p_kind: StringName) -> void:
	run = p_run
	kind = p_kind


func play_out() -> void:
	while not run.over:
		run.step(1.0 / 60.0, think())


func think() -> Dictionary:
	_seen.append({"x": run.x, "vx": run.vx, "bx": run.bx, "bv": run.bv, "h": run.height(), "phase": run.phase})
	if _seen.size() > LAG[kind]:
		_seen.pop_front()
	var s := _seen[0]
	var o := BayRun.IDLE.duplicate()
	var home := run.target().x
	if s.phase == &"seated":
		o.work = true
		o.move = _haul(s, run.x + 6.0, 9.0)
	elif s.phase == &"lower" and kind == &"rushed":
		o.move = _haul(s, home + (-12.0 if s.h < 12.0 else 14.0), 8.0)
		o.winch = 1.0 if s.h > 3.0 else 0.0
	elif s.phase == &"lower" and s.h > 12.0:
		o.move = _haul(s, home + 42.0 - 0.5 * (s.x - s.bx), 7.0)
		o.winch = _ease_down(s, home)
	elif s.phase == &"lower":
		o.move = 1.0 if s.vx < -26.0 else _haul(s, home - 26.0 - 0.3 * (s.x - s.bx), 6.0)
		o.winch = 1.0 if s.h > 5.0 and fposmod(run.time, 0.5) < 0.12 else 0.0
	return o


func _ease_down(s: Dictionary, home: float) -> float:
	if run.wake > 0.5 and s.h < 190.0:
		return -1.0 if s.h < 90.0 else 0.0
	if s.h > SLOW_AT[kind]:
		return 1.0
	if absf(s.x - home - 42.0) > 24.0 or absf(s.vx) > 14.0:
		return 0.0
	return 1.0 if fposmod(run.time, 0.55) < TAP[kind] else 0.0


func _haul(s: Dictionary, want: float, near_enough: float) -> float:
	var e: float = want - s.bx - s.bv * 0.7
	return 0.0 if absf(e) < near_enough else signf(e)
