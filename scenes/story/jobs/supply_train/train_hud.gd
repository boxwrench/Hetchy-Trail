class_name TrainHud
extends RefCounted
## The engineer's card along the top and the line ahead along the bottom.

const INK := Poster.INK
const PAPER := Poster.PAPER
const RED := Poster.RED
const AMBER := Poster.AMBER
const GREEN := Color("6d8a55")
const TAN := Color("d8c9a8")
const LOW_LIGHT := 30.0

var _job: WeakRef                     # weak: the job owns this
var job: SupplyTrain:
	get: return _job.get_ref()
var art: Poster:
	get: return job.art
var rules: TrainRun:
	get: return job.rules


func _init(p_job: SupplyTrain) -> void:
	_job = weakref(p_job)


func paint() -> void:
	art.rect(0, 0, 1280, 92, INK)
	art.rect(6, 6, 1268, 80, PAPER)
	art.ci.draw_rect(Rect2(11, 11, 1258, 70), INK, false, 1.5)
	_steam()
	_lever(160, "THROTTLE  >", rules.throttle, GREEN)
	_lever(262, "<  BRAKE", rules.brake, RED)
	art.text(Vector2(326, 34), "SAND", 18, INK)
	art.ci.draw_rect(Rect2(326, 42, 74, 16), INK, false, 2.0)
	art.rect(329, 45, 68 * rules.sand, 10, AMBER)
	art.text(Vector2(326, 78), "SPACE BAR", 16, INK)
	_speed()
	_load()
	_daylight()
	for who in 3:
		art.people.badge(Vector2(1062 + who * 76, 46), 29, who, not rules.here[who])
		if not rules.here[who]:
			art.rect(1036 + who * 76, 58, 52, 20, INK)
			art.text(Vector2(1036 + who * 76, 74), "OUT", 18, PAPER, 52, true)
	for x: float in [526, 774, 1022]:
		art.line(Vector2(x, 11), Vector2(x, 81), INK, 1.5)
	_line_ahead()
	_what_now()


## Stays up for as long as the train is in two pieces.
func _what_now() -> void:
	if rules.whole() or rules.over:
		return
	var s := "HOLD LEFT TO BACK UP TO THE CARS" if rules.tied >= 1.0 else "WAIT.  THE CARS ARE BEING TIED DOWN"
	art.rect(390, 574, 500, 46, INK)
	art.rect(393, 577, 494, 40, RED)
	art.text(Vector2(390, 608), s, 30, PAPER, 500, true)


func _steam() -> void:
	var c := Vector2(66, 62)
	art.dot(c, 44, INK)
	art.dot(c, 40, Poster.CREAM)
	art.ci.draw_arc(c, 33, -PI, -PI * 0.75, 12, RED, 8.0)
	art.ci.draw_arc(c, 33, -PI * 0.75, 0.0, 24, GREEN, 8.0)
	art.line(c, c + Vector2.from_angle(-PI + PI * rules.steam) * 34, INK, 4.0)
	art.dot(c, 6, INK)
	var low := rules.steam < 0.25 and fposmod(art.t, 0.8) < 0.4
	art.text(Vector2(22, 84), "LOW!" if low else "STEAM", 18, RED if low else INK, 88, true)


func _lever(x: float, label: String, u: float, knob: Color) -> void:
	art.box(x - 26, 30, 52, 50, TAN, 2.0)
	var pivot := Vector2(x, 76)
	var tip := pivot + Vector2.from_angle(lerpf(-PI * 0.78, -PI * 0.22, u)) * 40
	art.line(pivot, tip, INK, 7.0)
	art.line(pivot, tip, Color("c3d0cc"), 3.0)
	art.dot(tip, 8, INK)
	art.dot(tip, 5.5, knob)
	art.dot(pivot, 6, INK)
	art.text(Vector2(x - 50, 27), label, 16, INK, 100, true)


func _speed() -> void:
	var mph := absf(rules.v[0]) / TrainRun.MPH
	var fast := rules.sway > 0.0 or (rules.line.on_trestle(rules.x[0]) and mph > TrainRun.TRESTLE_MPH)
	art.text(Vector2(420, 66), "%d" % roundi(mph), 56, RED if fast else INK, 52, true)
	art.text(Vector2(476, 66), "MPH", 22, INK)
	if fast:
		art.text(Vector2(476, 40), "SLOW!", 20, RED)


## Every sack by car, last car first, with the couplings underneath.
func _load() -> void:
	var low := rules.aboard() < TrainRun.FAIR_SACKS
	art.text(Vector2(542, 34), "CEMENT ABOARD", 18, INK)
	art.text(Vector2(684, 34), "%d of %d" % [rules.aboard(), TrainRun.CARS * TrainRun.SACKS], 18, RED if low else INK)
	for i in TrainRun.CARS:
		for k in TrainRun.SACKS:
			var row := k / 5
			art.rect(542 + i * 44 + (k % 5) * 8 + row * 4, 64 - row * 12, 7, 10, RED if k < rules.sacks[TrainRun.CARS - i] else TAN)
	for i in TrainRun.CARS:
		var x := 542.0 + (TrainRun.CARS - i) * 44 - 5
		art.line(Vector2(x - 34, 76), Vector2(x - 8, 76), INK, 3.0)
		if not rules.linked[i]:            # parted: the bar is broken by a cross
			art.line(Vector2(x - 7, 70), Vector2(x + 5, 82), RED, 3.0)
			art.line(Vector2(x - 7, 82), Vector2(x + 5, 70), RED, 3.0)
		elif rules.wear[i] >= 0.5 and fposmod(art.t, 0.6) < 0.35:
			art.rect(x - 6, 70, 10, 12, RED)
		elif rules.gap(i) < TrainRun.SLACK * 0.6:   # slack: an open box
			art.rect(x - 6, 71, 10, 10, INK)
			art.rect(x - 4, 73, 6, 6, AMBER)
		else:                              # taut: a solid bar
			art.rect(x - 8, 74, 14, 4, INK)


func _daylight() -> void:
	var low := rules.light() < LOW_LIGHT
	art.text(Vector2(790, 34), "DAYLIGHT", 18, RED if low else INK)
	if low:
		art.text(Vector2(870, 34), "%d SECONDS" % ceili(rules.light()), 18, RED)
	art.line(Vector2(790, 74), Vector2(1000, 74), INK, 2.0)
	var left := rules.light() / rules.day
	var sun := Vector2(990 - left * 190, 72 - sin(left * PI * 0.5) * 24)
	art.dot(sun, 11, INK)
	art.dot(sun, 8.5, RED if low else AMBER)


## The line as the profile an engineer would carry.
func _line_ahead() -> void:
	art.rect(0, 632, 1280, 88, INK)
	art.rect(6, 638, 1268, 52, PAPER)
	var pts := PackedVector2Array()
	for i in 124:
		pts.append(_on_strip(i * TrainLine.STOPBLOCK / 123.0))
	for i in 123:
		if rules.line.icy(i * TrainLine.STOPBLOCK / 123.0):
			art.line(pts[i] + Vector2(0, 4), pts[i + 1] + Vector2(0, 4), Color("5aa9bd"), 7.0)
	art.ci.draw_polyline(pts, INK, 3.0)
	_mark((TrainLine.TRESTLE.x + TrainLine.TRESTLE.y) * 0.5, "SLOW", RED)
	_mark(TrainLine.TANK, "WATER", Poster.WATER)
	if rules.warned_of(&"cow") and rules.cow < 1.0:
		_mark(TrainLine.COW, "COW", Color("8a5a14"))
	if rules.warned_of(&"rock") and rules.rock > 0.0:
		_mark(TrainLine.ROCK, "ROCKS", RED)
	_mark(TrainLine.SHED, "SHED", RED)
	var me := _on_strip(rules.x[0])
	art.poly([me + Vector2(-9, -15), me + Vector2(9, -15), me], RED)
	art.dot(me + Vector2(0, -15), 6, RED)
	art.text(Vector2(0, 711), "RIGHT  steam        LEFT  brake        SPACE  sand        UP  whistle        ESC  stop", 17, PAPER, 1280, true, true)


func _on_strip(x: float) -> Vector2:
	return Vector2(24 + x * 1230.0 / TrainLine.STOPBLOCK, 684 + rules.line.height(x) * 0.052)


func _mark(x: float, label: String, c: Color) -> void:
	var p := _on_strip(x)
	art.dot(p, 5, INK)
	art.dot(p, 3.4, c)
	art.text(p + Vector2(-40, -8 if p.y > 664 else 20), label, 16, INK, 80, true)
