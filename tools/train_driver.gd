class_name TrainDriver
extends RefCounted
## Drives TrainRun by rule, for checks and for filming. Not in the game.
##   careful   takes up slack gently, brakes early, obeys the signs
##   heavy     the same, but opens the throttle wide until a coupling parts
##   timid     crawls
##   reckless  flat out, brakes late, skips the water
##   blind     careful, but does not see the rockslide until it hits it
## Hands move only every so often, as a person's do, so no two seeds drive alike.

var kind: StringName
var rng := RandomNumberGenerator.new()
var held := {}
var next_look := 0.0


func _init(p_kind: StringName, p_seed: int) -> void:
	kind = p_kind
	rng.seed = p_seed


func drive(run: TrainRun) -> Dictionary:
	if run.time >= next_look:
		next_look = run.time + rng.randf_range(0.08, 0.22)
		held = hold(run, kind)
	return held


static func hold(run: TrainRun, kind: StringName) -> Dictionary:
	var hands := {"steam": false, "brake": false, "sand": false, "whistle": false}
	var reckless := kind == &"reckless"
	var x := run.x[0]
	var v := run.v[0]
	var nose := x + TrainRun.NOSE
	if run.cow < 0.8 and nose > TrainLine.COW - 700:
		hands.whistle = fposmod(run.time, 2.0) < 1.0
	if not run.whole():               # let her roll back, and touch gently
		var room := run.gap(run.linked.find(false))
		hands.brake = run.tied < 1.0 or v > -minf(80.0, 14.0 + room * 0.4)
		return hands

	var want: float = {&"timid": 75.0, &"reckless": 999.0}.get(kind, 190.0)
	var stops: Array[float] = [TrainLine.SHED + (90.0 if reckless else 0.0)]
	if run.tank_fill < 1.0 and x < TrainLine.TANK + 55 and not reckless:
		stops.append(TrainLine.TANK)
	if run.rock > 0.0 and (kind != &"blind" or run.hit_slide) and (not reckless or nose > TrainLine.ROCK - 260):
		stops.append(TrainLine.ROCK - 95 - TrainRun.NOSE)
	for stop in stops:
		if stop - x > -60.0:
			want = minf(want, sqrt(2.0 * (110.0 if reckless else 55.0) * maxf(stop - x - 6.0, 0.0)))
	if reckless:
		hands.steam = v < want and want > 8.0
		hands.brake = v > want + 25.0 or want <= 8.0
		return hands
	if run.x[TrainRun.CARS] < TrainLine.TRESTLE.y:
		var to_go := maxf(TrainLine.TRESTLE.x - run.x[1], 0.0)
		want = minf(want, sqrt(pow(6.2 * TrainRun.MPH, 2) + 100.0 * to_go))

	var slack := 0.0
	for i in TrainRun.CARS:
		slack += TrainRun.SLACK - run.gap(i)
	# on a hill the cars hang back and hold the slack out by themselves
	var gentle := 0.24 if run.line.grade(run.x[2]) < 0.1 else 0.5
	var ease_to := 1.0 if slack < 2.5 or (kind == &"heavy" and run.times_parted == 0) else gentle
	if run.line.icy(x):
		if run.sand > 0.05:
			hands.sand = run.throttle > 0.3
		else:
			ease_to = minf(ease_to, 0.5)
	hands.steam = v < want - 4.0 and run.throttle < ease_to
	hands.brake = v > want + 9.0 or (want < 8.0 and v > -30.0)
	return hands
