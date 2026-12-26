class_name TrainWorld
extends RefCounted
## Draws the hill, what stands beside it, and the train. Display only: it reads
## the job's rules and effects and changes neither.

const INK := Poster.INK
const PAPER := Poster.PAPER
const RED := Poster.RED
const CREAM := Poster.CREAM
const WOOD := Color("8a5a2c")
const PLANK := Color("6b4420")
const SHINGLE := Color("5a2a18")
const ROCK := Color("8b7d6c")
const ROCK_DARK := Color("6d6155")
const ROCK_LIT := Color("a39482")
const ICE := Color("9fd0dc")
const HIDE := Color("6b3a20")
const COATS: Array[Color] = [Color("7d6a8a"), Color("5f7f99"), Color("a87f4c")]
const SCALE := 0.85                   # of the engine as drawn in PosterTrain
const MAN := 0.72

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
	art.ci = job.stage
	art.t = job.t
	art.off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * job.shake * 12.0
	art.home()
	var gone := 1.0 - rules.light() / rules.day
	var dusk := smoothstep(0.45, 1.0, gone)
	var shade := Color.WHITE.lerp(Color("b98a86"), dusk)
	_sky(gone, dusk, shade)
	_ground(shade)
	_signs()
	_yard()
	_tank()
	_cow()
	_slide()
	_shed()
	for at in job.litter:
		if _in_view(at.x):
			_sack(at - job.cam, 0.2 + art.h(at.x))
	_train()
	_bits(shade)
	art.off = Vector2.ZERO
	art.home()


## Where a point beside the track falls on the page. Down is positive.
func _at(x: float, down := 0.0) -> Vector2:
	return Vector2(x, rules.line.height(x) + down) - job.cam


func _in_view(x: float) -> bool:
	return absf(x - job.cam.x - 640.0) < 900.0


# ------------------------------------------------------------------ scenery

func _sky(gone: float, dusk: float, shade: Color) -> void:
	var glow := Color("f0b878")
	art.sky(Color("a9c0b8").lerp(Color("d98a4e"), dusk), Color("bccdc1").lerp(Color("e6a765"), dusk), Vector2(980 + gone * 190, 170 + gone * 330), 58, CREAM.lerp(Color("f2c15a"), dusk))
	_range(430, 300, 190, 0.05, 31.0, Poster.PALE * shade, CREAM.lerp(glow, dusk))
	_range(540, 230, 140, 0.13, 44.0, Poster.MID * shade, Color("9db3a8") * shade)
	var slid := job.cam.x * 0.4
	for i in range(int(slid / 74.0) - 1, int((slid + 1280) / 74.0) + 2):
		art.pine(i * 74.0 - slid + art.h(i) * 40, 700 - art.h(i + 5) * 60, 150 + art.h(i * 3.1) * 90, Poster.TEAL * shade)


## Woodcut mountains that slide past at a share of the train's speed.
func _range(base: float, amp: float, wide: float, rate: float, vary: float, dark: Color, lit: Color) -> void:
	var slid := job.cam.x * rate
	var first := int(floor(slid / wide)) - 1
	for i in range(first, first + int(1280.0 / wide) + 4):
		var a := _peak(i, base, amp, wide, vary) - Vector2(slid, 0)
		var b := _peak(i + 1, base, amp, wide, vary) - Vector2(slid, 0)
		var drop := b.y - a.y
		art.poly([a, b, Vector2(b.x, 720), Vector2(a.x, 720)], dark)
		if drop > 8.0:
			art.poly([a, b, b + Vector2(-wide * 0.25, drop * 0.5), a + Vector2(wide * 0.12, drop * 0.75)], lit)
		else:
			for k in 7:
				var p := a.lerp(b, (k + 0.6) / 7.5) + Vector2(0, 7)
				art.line(p, p + Vector2(-5, 12 + absf(drop) * 0.3 * (k + 1) / 7.0), dark.darkened(0.22), 2.0)


func _peak(i: int, base: float, amp: float, wide: float, vary: float) -> Vector2:
	var tall := art.h(i * 2.3 + vary) if posmod(i, 2) == 0 else art.h(i + vary * 3.0) * 0.35
	return Vector2(i * wide + art.h(i + vary) * wide * 0.5, base - amp * tall)


func _ground(shade: Color) -> void:
	var first := int(floor(job.cam.x / 30.0)) - 1
	for i in range(maxi(first, 0), first + 46):
		var x := i * 30.0
		var a := _at(x)
		var b := _at(x + 30.0)
		if x >= TrainLine.TRESTLE.x and x < TrainLine.TRESTLE.y:
			_trestle(i, x, a, b, shade)
		else:
			_bank(i, a, b, shade)
		_rail(i, x, a, b)
	first = int(job.cam.x / 210.0) - 1
	for i in range(first, first + 9):
		var x := i * 210.0 + art.h(i) * 120
		if x > 1000 and x < TrainLine.SHED - 1000 and absf(x - TrainLine.TANK) > 200 and (x < TrainLine.TRESTLE.x - 40 or x > TrainLine.TRESTLE.y + 40):
			var p := _at(x, 4)
			art.pine(p.x, p.y, 100 + art.h(i * 1.7) * 90, Poster.TEAL if i % 2 else Poster.DEEP)


func _bank(i: int, a: Vector2, b: Vector2, shade: Color) -> void:
	art.poly([a + Vector2(0, 4), b + Vector2(0.5, 4), Vector2(b.x + 0.5, maxf(b.y + 40, 1300)), Vector2(a.x, maxf(a.y + 40, 1300))], ROCK * shade)
	art.poly([a + Vector2(0, 16), b + Vector2(0, 14), a + Vector2(12, 74 + art.h(i) * 70)], (ROCK_DARK if posmod(i, 2) else ROCK_LIT) * shade)
	for k in 3:
		var q := a + Vector2(art.h(i + k * 7.0) * 30, 110 + k * 75 + art.h(i * 2.0 + k) * 50)
		art.line(q, q + Vector2(-9, 26), ROCK_DARK * shade, 2.0)
	art.poly([a + Vector2(0, 3), b + Vector2(0, 3), b + Vector2(0, 13), a + Vector2(0, 13)], Color("4c433b"))


func _trestle(i: int, x: float, a: Vector2, b: Vector2, shade: Color) -> void:
	var wide := TrainLine.TRESTLE.y - TrainLine.TRESTLE.x
	var foot := 24 + 520 * sin((x - TrainLine.TRESTLE.x) / wide * PI)
	var next := 24 + 520 * sin(minf((x + 30 - TrainLine.TRESTLE.x) / wide, 1.0) * PI)
	art.poly([a + Vector2(0, foot - 6), b + Vector2(0, next - 6), Vector2(b.x, 1300), Vector2(a.x, 1300)], ROCK_DARK * shade)
	if posmod(i, 2) == 0:
		art.line(a, a + Vector2(-foot * 0.10, foot), INK, 6.0)
		art.line(a + Vector2(9, 0), a + Vector2(9 + foot * 0.10, foot), INK, 6.0)
		var y := 42.0
		while y < foot:
			art.line(a + Vector2(-10 - y * 0.1, y), a + Vector2(19 + y * 0.1, y), INK, 4.0)
			if y + 44 < foot:
				art.line(a + Vector2(19, y), a + Vector2(52, y + 44), INK, 2.5)
			y += 44.0
	art.poly([a, b, b + Vector2(0, 13), a + Vector2(0, 13)], INK)
	art.line(a + Vector2(0, 5), b + Vector2(0, 5), WOOD, 3.0)


func _rail(i: int, x: float, a: Vector2, b: Vector2) -> void:
	for k in 2:
		var q := a.lerp(b, k * 0.5)
		art.line(q + Vector2(0, 4), q + Vector2(9, 4), Color("5b4128"), 6.0)
	var icy := rules.line.icy(x + 15)
	art.line(a, b, INK, 5.0)
	art.line(a + Vector2(0, -1), b + Vector2(0, -1), ICE if icy else Color("8fa9a6"), 2.0)
	if icy:                                # frost on the ties, and icicles
		art.line(a + Vector2(3, 9), a + Vector2(21, 8), Color("bfe3ea"), 4.0)
		art.poly([a + Vector2(10, 13), a + Vector2(18, 13), a + Vector2(14, 28 + art.h(i) * 16)], Color("d8eef2"))


func _signs() -> void:
	_sign(TrainLine.TRESTLE.x - 330, "SLOW", "6 MPH", RED)
	_sign(4270, "ICY RAIL", "SAND", Poster.TEAL)
	_sign(TrainLine.TANK - 460, "WATER", "STOP", Poster.TEAL)
	_sign(TrainLine.COW - 640, "SOUND", "WHISTLE", Poster.TEAL)
	_sign(9060, "ICY RAIL", "SAND", Poster.TEAL)
	_sign(TrainLine.SHED - 900, "PRIEST", "STOP", RED)


func _sign(x: float, small: String, large: String, c: Color) -> void:
	if not _in_view(x):
		return
	var p := _at(x, 6)
	art.line(p, p + Vector2(0, -118), INK, 6.0)
	art.box(p.x - 38, p.y - 172, 76, 58, c, 3.0)
	art.text(p + Vector2(-38, -148), small, 20, PAPER, 76, true)
	art.text(p + Vector2(-38, -120), large, 28, PAPER, 76, true)


## A board shed: used for the lower yard and the top.
func _building(p: Vector2, half: float, tall: float, wall: Color, seam: Color, roof: Color, label: String) -> void:
	art.box(p.x - half, p.y - tall, half * 2, tall + 4, wall, 3.0)
	var k := p.x - half + 8
	while k < p.x + half:
		art.line(Vector2(k, p.y - tall + 4), Vector2(k, p.y), seam, 2.0)
		k += 29
	art.cut([Vector2(p.x - half - 24, p.y - tall + 2), Vector2(p.x - half + 24, p.y - tall - 52), Vector2(p.x + half - 24, p.y - tall - 52), Vector2(p.x + half + 24, p.y - tall + 2)], roof, 2.0)
	var w := half * 1.2
	art.box(p.x - w * 0.5, p.y - tall + 12, w, 38, PAPER, 2.0)
	art.text(Vector2(p.x - w * 0.5, p.y - tall + 42), label, 31, INK, w, true)


func _yard() -> void:
	if _in_view(TrainLine.START - 330):
		_building(_at(TrainLine.START - 330), 150, 130, WOOD, PLANK, SHINGLE, "CEMENT")
		art.people.man(_at(TrainLine.START + 230), -1.0, COATS[0], 4, MAN)


func _shed() -> void:
	if not _in_view(TrainLine.SHED):
		return
	_building(_at(TrainLine.SHED - 300), 250, 150, RED, Color("7c2e16"), Color("4c433b"), "PRIEST  -  CEMENT")
	for k in 3:
		art.people.man(_at(TrainLine.SHED + 120 + k * 46), -1.0, COATS[k], 4, MAN)
	var mark := _at(TrainLine.SHED, 16)
	art.rect(mark.x - 120, mark.y, 240, 12, RED)
	var stop := _at(TrainLine.STOPBLOCK)
	art.box(stop.x, stop.y - 42, 22, 44, Color("5b4128"), 3.0)
	art.line(stop + Vector2(20, -36), stop + Vector2(58, 4), INK, 8.0)


func _tank() -> void:
	if not _in_view(TrainLine.TANK):
		return
	var p := _at(TrainLine.TANK - 58.0)     # the spout meets the tender's tank
	for k: float in [-46, -16, 16, 46]:
		art.line(p + Vector2(k + 60, 4), p + Vector2(k * 0.85 + 60, -122), INK, 7.0)
	art.line(p + Vector2(14, -10), p + Vector2(100, -108), INK, 4.0)
	art.box(p.x + 6, p.y - 228, 108, 106, WOOD, 3.0)
	for k in 9:
		art.line(p + Vector2(12 + k * 12, -226), p + Vector2(12 + k * 12, -124), PLANK, 2.0)
	for k in 3:
		art.line(p + Vector2(6, -212 + k * 38), p + Vector2(114, -212 + k * 38), INK, 3.0)
	art.cut([p + Vector2(-4, -226), p + Vector2(60, -268), p + Vector2(124, -226)], SHINGLE, 2.0)
	var pouring := rules.taking_water()
	var tip := p + (Vector2(-28, -70) if pouring else Vector2(-30, -150))
	art.line(p + Vector2(8, -136), tip, INK, 12.0)
	art.line(p + Vector2(8, -136), tip, Poster.PALE, 7.0)
	if pouring:
		art.line(tip, tip + Vector2(0, 24 + sin(art.t * 30) * 2), ICE, 8.0)
	# the marks to line up: a bar on the ground, an arrow under the engine
	var bar := _at(TrainLine.TANK, 16)
	var reach := TrainRun.TANK_REACH
	art.rect(bar.x + reach.x, bar.y, reach.y - reach.x, 12, RED)
	art.rect(bar.x + reach.x, bar.y, (reach.y - reach.x) * rules.tank_fill, 12, Poster.WATER)
	if rules.tank_fill < 1.0 and absf(rules.x[0] - TrainLine.TANK) < 420.0:
		var me := _at(rules.x[0], 14)
		art.poly([me + Vector2(-9, 26), me + Vector2(9, 26), me + Vector2(0, 10)], PAPER)


func _slide() -> void:
	if rules.rock <= 0.0 or not _in_view(TrainLine.ROCK):
		return
	var p := _at(TrainLine.ROCK)
	for k in int(ceilf(rules.rock * 13)):
		var row := k / 5
		var q := p + Vector2((k % 5) * 18 - 24 + row * 9, -row * 14 + 2)
		var r := 12.0 + art.h(k + 3.0) * 6
		art.cut([q + Vector2(-r, 2), q + Vector2(-r * 0.6, -r), q + Vector2(r * 0.4, -r * 1.2), q + Vector2(r, -2), q + Vector2(r * 0.7, 4)], [ROCK_LIT, ROCK, Color("c3b49c")][k % 3], 1.6)
	if rules.x[0] + TrainRun.NOSE > TrainLine.ROCK - 210 and absf(rules.v[0]) < 5.0:
		var who := TrainRun.FINN if rules.here[TrainRun.FINN] else TrainRun.MATEO
		art.people.man(p + Vector2(-34, 2), 1.0, art.SHIRTS[who], 2, MAN)


func _cow() -> void:
	if rules.cow >= 1.0 or not _in_view(TrainLine.COW):
		return
	var going := rules.cow
	var trot := art.t * 14.0
	art.at(_at(TrainLine.COW + 20 + going * 60) + Vector2(0, going * 60 - 12.0 * absf(sin(going * 25.0))), 0.0, 0.95)
	for k: float in [-22, -14, 14, 22]:
		var foot := k + (sin(trot + k) * 5 if going > 0.0 else 0.0)
		art.line(Vector2(k, -20), Vector2(foot, 0), INK, 7.0)
		art.line(Vector2(k, -20), Vector2(foot, -4), PAPER, 4.0)
	art.cut([Vector2(-28, -40), Vector2(22, -42), Vector2(28, -34), Vector2(25, -17), Vector2(-26, -17), Vector2(-31, -28)], PAPER, 2.0)
	art.poly([Vector2(-16, -41), Vector2(0, -41), Vector2(3, -27), Vector2(-9, -22)], HIDE)
	art.poly([Vector2(12, -41), Vector2(22, -41), Vector2(24, -30), Vector2(14, -31)], HIDE)
	art.cut([Vector2(-28, -44), Vector2(-40, -50), Vector2(-52, -36), Vector2(-46, -31), Vector2(-30, -34)], HIDE, 2.0)
	art.poly([Vector2(-46, -39), Vector2(-52, -36), Vector2(-46, -31), Vector2(-41, -34)], Color("e0b59a"))
	art.dot(Vector2(-41, -43), 1.8, INK)
	art.line(Vector2(-36, -50), Vector2(-40, -58), CREAM, 3.0)
	art.line(Vector2(-31, -48), Vector2(-30, -57), CREAM, 3.0)
	art.line(Vector2(28, -38), Vector2(35 + sin(art.t * 4) * 3, -18), INK, 2.5)
	art.home()


# ------------------------------------------------------------------ the train

func _train() -> void:
	for i in range(TrainRun.CARS, 0, -1):
		var seat := _seat(i, 22.0)
		var swing := sin(art.t * 9.0 + i) * rules.sway * 0.05 if rules.line.on_trestle(rules.x[i]) else 0.0
		art.at(seat[0], seat[1] + swing, SCALE * 0.82)
		art.trains.car(-47.0, RED if i % 2 else WOOD, 1, rules.sacks[i], rules.x[i] / 7.0)
		art.home()
	if not rules.whole():                  # a man winding down the handbrakes
		var who := TrainRun.MATEO if rules.here[TrainRun.MATEO] else TrainRun.FINN
		if rules.here[who]:
			art.people.man(_seat(TrainRun.CARS, 22.0)[0] + Vector2(-46, 0), 1.0, art.SHIRTS[who], 3, 0.62)
	var engine := _seat(0, 80.0)
	art.trains.engine(engine[0], engine[1], SCALE, rules.wheel)
	art.home()
	if rules.steam > 0.97 and not rules.over:   # safety valve lifting
		for k in 5:
			var u := fposmod(art.t * 1.6 + k / 5.0, 1.0)
			art.dot(engine[0] + Vector2(8, -58).rotated(engine[1]) + Vector2(-u * 16, -u * 60), 3 + u * 9, Color(PAPER, 0.9 - u * 0.6))


## [middle, tilt] of a vehicle whose wheels reach this far each way.
func _seat(i: int, reach: float) -> Array:
	var a := _at(rules.x[i] - reach)
	var b := _at(rules.x[i] + reach)
	return [(a + b) * 0.5 + Vector2(0, -1), (b - a).angle()]


func _sack(p: Vector2, turned: float) -> void:
	art.at(p, turned, 0.7)
	art.cut([Vector2(-7, -4), Vector2(7, -4), Vector2(9, 0), Vector2(7, 5), Vector2(-7, 5), Vector2(-9, 0)], PAPER, 1.2)
	art.line(Vector2(-4, 0), Vector2(4, 0), RED, 1.4)
	art.home()


func _bits(shade: Color) -> void:
	for b in job.bits:
		var q: Vector2 = b.at - job.cam
		match b.kind:
			&"smoke": art.dot(q, b.size, Color(Color("f3ead6").lerp(Color("dcd5c4"), 1.0 - rules.throttle) * shade, clampf(b.left * 0.8, 0, 0.92)))
			&"sack": _sack(q, b.size)
			&"rock": art.poly([q + Vector2(-8, 4), q + Vector2(-3, -7), q + Vector2(8, 1)], ROCK_DARK)
			&"grit": art.dot(q, 1.8, CREAM)
			&"spark": art.line(q, q + b.speed * 0.04, Poster.AMBER, 2.0)
	if rules.x[0] > 9500:                  # flurries near the top
		for i in 50:
			art.dot(Vector2(fposmod(art.h(i) * 1280 - art.t * 70 - job.cam.x, 1280), fposmod(art.h(i + 90.0) * 720 + art.t * (50 + art.h(i) * 40), 720)), 2.4, CREAM)
