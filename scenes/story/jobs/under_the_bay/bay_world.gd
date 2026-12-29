class_name BayWorld
extends Node2D
## Draws the bay: sky, barge, water, trench, pipe and diver. Reads BayRun and
## never changes it. The murk over the deep is murk.gdshader, laid on by the
## screen; this file tells it where the lamp and the mud are.

const RED := Poster.RED
const INK := Poster.INK
const SAND := Color("6b5136")
const PIPE := Color("7b8f94")
const PAGE := Vector2(1280, 720)

var rules: BayRun
var here: Array[bool] = [true, true, true]     # which of the crew are on the barge
var art := Poster.new()
var rng := RandomNumberGenerator.new()         # looks only; the rules have their own
var cam := Vector2(0, -60)
var zoom := 1.0
var shake := 0.0
var painted := 0
var _bubbles: Array[Vector3] = []
## {p, v, c, l}: place, speed, colour, life.
var _drops: Array[Dictionary] = []
var _diver_x := -70.0
var _tilt := 0.0
var _drift := 0.0                              # how far the tide has carried things


func _ready() -> void:
	art.ci = self
	cam.x = rules.x
	_diver_x = _stand()
	rules.happened.connect(_on_happened)


## World point to the 1280x720 page.
func on_page(at: Vector2) -> Vector2:
	return position + at * zoom


func _on_happened(kind: StringName, power: float) -> void:
	match kind:
		&"clang", &"thud":
			shake = maxf(shake, power * 9.0)
		&"crack":
			shake = 16.0
			for i in 14:
				_drop(Vector2(rules.x - 70 + rng.randf() * 40, rules.y), Vector2(rng.randf_range(-90, 90), rng.randf_range(-130, 20)), 1.6, PIPE)
		&"splash":
			for i in 18:
				_drop(Vector2(rules.x - 75 + i * 9, 0), Vector2(rng.randf_range(-60, 60), rng.randf_range(-220, -70)), 0.9, Poster.CREAM)


func _drop(p: Vector2, v: Vector2, life: float, c: Color) -> void:
	_drops.append({"p": p, "v": v, "l": life, "c": c})


## Beside the last joint, clear of the pipe coming down.
func _stand() -> float:
	return rules.target().x - 128.0


func _process(dt: float) -> void:
	art.t += dt
	_drift += rules.tide() * 1.6 * dt
	_move_bits(dt)
	_diver_x = lerpf(_diver_x, _stand(), 1.0 - exp(-1.6 * dt))
	shake = move_toward(shake, 0.0, 26.0 * dt)
	# close in as she nears the floor, where the work is
	var near := clampf(1.0 - rules.height() / 260.0, 0.0, 1.0) if rules.phase in [&"lower", &"seated"] else 0.0
	_tilt = lerpf(_tilt, clampf((rules.bx - rules.x) * 0.0016, -0.2, 0.2) * (1.0 - near) + BayRun.lie(rules.x) * near, 1.0 - exp(-7.0 * dt))
	zoom = lerpf(zoom, 1.0 + 0.62 * near, 1.0 - exp(-2.2 * dt))
	var home := rules.target()
	var look := Vector2(lerpf(rules.x + 30.0, home.x + 5.0, near), clampf(rules.y + 40.0, -20.0, 900.0))
	if near > 0.3:
		look.y = lerpf(look.y, home.y - 78.0, near)
	cam = cam.lerp(look, 1.0 - exp(-4.5 * dt))
	scale = Vector2(zoom, zoom)
	position = PAGE * 0.5 - _eye() * zoom
	queue_redraw()


func _eye() -> Vector2:
	return cam + Vector2(sin(art.t * 71.0), cos(art.t * 57.0)) * shake


func _move_bits(dt: float) -> void:
	for b in _drops:
		b.l -= dt
		b.p += b.v * dt
		b.v.y += (330.0 if b.p.y < 0.0 else 60.0) * dt
	_drops = _drops.filter(func(b): return b.l > 0.0)
	if rng.randf() < dt * 7.0 and _bubbles.size() < 60:
		_bubbles.append(Vector3(_diver_x + rng.randf_range(-5, 5), BayRun.bed(_diver_x) - 84.0, rng.randf_range(2, 5)))
	for i in range(_bubbles.size() - 1, -1, -1):
		_bubbles[i] += Vector3(rules.tide() * 0.25 + sin(art.t * 4.0 + i) * 12.0, -70.0, 0.4) * dt
		if _bubbles[i].y < 4.0:
			_bubbles.remove_at(i)


## Where the light falls and the mud hangs, for murk.gdshader.
func light(murk: ShaderMaterial) -> void:
	murk.set_shader_parameter("cam", _eye())
	murk.set_shader_parameter("zoom", zoom)
	murk.set_shader_parameter("lamp", Vector2(_diver_x + 70.0, BayRun.bed(_diver_x) - 45.0))
	murk.set_shader_parameter("lamp2", Vector2(rules.x, rules.y))
	var clouds := rules.mud.slice(-8)
	var eight: Array[Vector4] = []
	for i in 8:
		eight.append(clouds[i] if i < clouds.size() else Vector4.ZERO)
	murk.set_shader_parameter("mud", eight)
	murk.set_shader_parameter("muds", clouds.size())


# ------------------------------------------------------------------ the picture

func _draw() -> void:
	painted += 1
	var x0 := cam.x - 660.0 / zoom
	var n := 1320.0 / zoom
	if cam.y < 420.0:
		_above(x0, n)
	_water(x0, n)
	_fish(x0, n)
	_ground(x0, x0 + n)
	for i in range(maxi(-6, floori(x0 / BayRun.LEN) - 1), rules.laid):
		var at := (i + 0.5) * BayRun.LEN
		_pipe(Vector2(at, BayRun.rest(at)), BayRun.lie(at), i == rules.laid - 1)
	if rules.phase == &"lower" and rules.height() < 420.0 and not rules.over:
		_ghost()
	_diver()
	_load()
	for b in _bubbles:
		draw_arc(Vector2(b.x, b.y), b.z, 0, TAU, 12, Color("cfe3dc"), 1.6)
	for b in _drops:
		art.rect(b.p.x - 3, b.p.y - 3, 6, 6, b.c)
	if cam.y < 420.0:
		_surface(x0, n)


func _water(x0: float, n: float) -> void:
	art.rect(x0, 0, n, 1200, Color("3f7f8c"))
	for k in 7:
		art.rect(x0, 70 + k * 85, n, 900, Color("3f7f8c").lerp(Color("1d3d47"), (k + 1) / 7.0))
	# what the tide carries: this is the current you have to read
	for i in 90:
		var depth := 14.0 + i * 8.6
		var run := rules.tide_at(depth)
		var x := x0 + fposmod(art.h(i) * n * 3.0 + _drift * lerpf(1.0, 0.45, depth / 700.0) - x0, n)
		art.line(Vector2(x, depth), Vector2(x + clampf(absf(run) * 0.75, 3.0, 46.0) * signf(run), depth), Color("8fb9b6", 0.75), 2.0)


func _above(x0: float, n: float) -> void:
	art.rect(x0, -900, n, 900, Color("d9b98a"))
	var sun := Vector2(cam.x + 330.0, -250)
	for i in range(0, 28, 2):
		var a := i * TAU / 28.0 + art.t * 0.006
		art.poly([sun, sun + Vector2.from_angle(a) * 1500, sun + Vector2.from_angle(a + TAU / 28.0) * 1500], Color("e5c99c"))
	art.dot(sun, 52, Poster.CREAM)
	for layer in 2:
		var par := 0.75 - layer * 0.2
		var pts := PackedVector2Array([Vector2(x0, 0)])
		for i in 34:
			var x := x0 + i * n / 33.0
			var q := (x - cam.x * par) / (190.0 - layer * 60.0)
			pts.append(Vector2(x, -46.0 + layer * 22.0 - (24.0 - layer * 9.0) * (sin(q + layer) + 0.5 * sin(q * 2.3))))
		pts.append(Vector2(x0 + n, 0))
		art.poly(pts, [Color("7e9a8f"), Color("5d7c78")][layer])
	# a steamer goes by, and its wake arrives
	for when in rules.steamers:
		var sx := cam.x + 900.0 - (rules.time - when + 14.0) * 90.0
		if absf(sx - cam.x) < 900.0:
			var p := Vector2(sx, -12)
			art.cut([p + Vector2(-88, -14), p + Vector2(80, -14), p + Vector2(70, 12), p + Vector2(-74, 12)], INK, 1.5)
			art.box(p.x - 50, p.y - 34, 100, 20, Poster.CREAM, 2.0)
			for k in 7:
				art.rect(p.x - 43 + k * 14, p.y - 28, 7, 8, INK)
			art.box(p.x - 2, p.y - 66, 15, 32, RED, 2.0)
			art.smoke(p + Vector2(5, -68), Vector2(120, -40), 0.45, Color("6d6155"))


func _surface(x0: float, n: float) -> void:
	art.scenes.barge(Vector2(rules.bx + 80.0, rules.heave - 2.0), sin(art.t * 1.2) * 0.006 + rules.heave * 0.0012)
	art.smoke(Vector2(rules.bx + 228, -150 + rules.heave), Vector2(150, -90), 0.55)
	var pull := 3 if absf(rules.rope_v) > 8.0 or rules.phase == &"away" else 0
	if here[0]:
		art.people.man(Vector2(rules.bx + 102, -36 + rules.heave), 1.0, Poster.SHIRTS[0], pull, 0.95, 0)
	if here[1]:
		art.people.man(Vector2(rules.bx + 168, -36 + rules.heave), -1.0, Poster.SHIRTS[1], pull, 0.95, 1)
	if here[2]:
		art.people.man(Vector2(rules.bx - 62, -36 + rules.heave), -1.0, Poster.SHIRTS[2], 3, 0.9, 2)
	for k in 2:      # mooring lines
		var s := -1.0 if k == 0 else 1.0
		art.line(Vector2(rules.bx + (-85 if k == 0 else 285), -40 + rules.heave), Vector2(rules.bx + 85 + s * 700, 30), INK, 2.0)
	var pts := PackedVector2Array()
	for i in 45:
		var x := x0 + i * n / 44.0
		pts.append(Vector2(x, 3.0 * sin(x * 0.03 + art.t * 1.4) + rules.heave * 0.35 * sin(x * 0.014 + art.t * 2.0)))
	draw_polyline(pts, Color("cfe3dc"), 5.0)


func _fish(x0: float, n: float) -> void:
	for i in 7:
		var y := 190.0 + art.h(i + 3.0) * 260.0
		var x := x0 + fposmod(art.h(i) * 1700.0 - art.t * (20.0 + 14.0 * art.h(i + 9.0)) - x0, n + 200.0) - 100.0
		var p := Vector2(x, y + sin(art.t + i) * 8.0)
		var c := Color("1b3a43")
		if i % 3 == 0:     # leopard shark
			art.poly([p + Vector2(-46, 2), p + Vector2(-20, -9), p + Vector2(24, -5), p + Vector2(52, -1), p + Vector2(24, 5), p + Vector2(-20, 9)], c)
			art.poly([p + Vector2(-10, -8), p + Vector2(4, -22), p + Vector2(8, -6)], c)
			art.poly([p + Vector2(46, 0), p + Vector2(66, -16), p + Vector2(58, 0), p + Vector2(64, 10)], c)
			for k in 5:
				art.dot(p + Vector2(-22 + k * 12, -2), 2.6, Color("3a6470"))
		elif i % 3 == 1:   # bat ray
			var f := sin(art.t * 2.4 + i) * 12.0
			for q: float in [-1.0, 1.0]:      # near and far wing, swept back at the tip
				art.poly([p + Vector2(-16, 0), p + Vector2(-6, q * 9), p + Vector2(8, q * (24 + f)), p + Vector2(24, q * (38 + f * 1.6)), p + Vector2(17, q * (18 + f * 0.6)), p + Vector2(20, 0)], c if q > 0 else c.lightened(0.07))
			art.poly([p + Vector2(-30, -4), p + Vector2(-20, -8), p + Vector2(18, -5), p + Vector2(26, 0), p + Vector2(18, 5), p + Vector2(-20, 8), p + Vector2(-30, 4)], c)
			art.line(p + Vector2(18, 0), p + Vector2(62, 4), c, 2.0)
		else:
			for k in 5:
				var q := p + Vector2(art.h(k + i) * 70, art.h(k * 3.0) * 40)
				art.poly([q, q + Vector2(9, -4), q + Vector2(18, 0), q + Vector2(9, 4)], c)
				art.poly([q + Vector2(16, 0), q + Vector2(23, -5), q + Vector2(23, 5)], c)


func _ground(x0: float, x1: float) -> void:
	var step := 30.0
	var x := floorf(x0 / step) * step
	while x < x1:
		var a := BayRun.bed(x)
		var b := BayRun.bed(x + step)
		var ta := a - 128.0 - 9.0 * sin(x * 0.021) - 5.0 * sin(x * 0.053)
		var tb := b - 128.0 - 9.0 * sin((x + step) * 0.021) - 5.0 * sin((x + step) * 0.053)
		art.poly([Vector2(x, ta), Vector2(x + step + 0.5, tb), Vector2(x + step + 0.5, b), Vector2(x, a)], Color("54402c"))
		art.line(Vector2(x, ta), Vector2(x + step, tb), Color("8d6f49"), 4.0)
		var k := int(x / step)
		for j in 4:      # bucket marks left by the dredge
			var u := art.h(k + j * 7.0)
			var yy := lerpf(ta + 14, a - 12, (j + u) / 4.2)
			art.line(Vector2(x + u * 20, yy), Vector2(x + u * 20 - 9, yy + 17), Color("3a2b1e"), 2.2)
		if k % 5 == 0:
			art.dot(Vector2(x + 9, ta + 30 + art.h(k) * 40), 5 + art.h(k) * 5, Color("7b6a52"))
		if k % 3 == 0:   # eelgrass leaning with the tide
			for j in 3:
				var lean := rules.tide() * 0.35 + sin(art.t * 1.5 + x) * 4.0
				draw_polyline(PackedVector2Array([Vector2(x + j * 5, ta + 2), Vector2(x + j * 5 + lean * 0.4, ta - 14), Vector2(x + j * 5 + lean, ta - 26 - j * 4)]), Color("39604f"), 3.0)
		art.poly([Vector2(x, a - 1), Vector2(x + step + 0.5, b - 1), Vector2(x + step + 0.5, b + 600), Vector2(x, a + 600)], SAND)
		art.line(Vector2(x, a), Vector2(x + step, b), INK, 3.0)
		for j in 5:
			art.line(Vector2(x + art.h(k + j) * 25, a + 16 + j * 26), Vector2(x + art.h(k + j) * 25 + 13, a + 14 + j * 26), Color("4a3826"), 2.4)
		x += step


## Twelve feet of cast iron: ball at the left, socket at the right.
func _pipe(p: Vector2, a: float, open := false, chips := 0) -> void:
	art.at(p, a)
	art.dot(Vector2(-70, 0), 19, INK)
	art.dot(Vector2(-70, 0), 16, Color("96a8aa"))
	art.box(-66, -18, 122, 36, PIPE, 3.0)
	art.rect(-64, -13, 118, 6, Color("c3d0cc"))
	for k in 17:
		art.line(Vector2(-60 + k * 7, 16), Vector2(-54 + k * 7, 5 + (k % 3) * 2), Color("4c6165"), 2.0)
	art.cut([Vector2(48, -19), Vector2(60, -25), Vector2(80, -25), Vector2(84, -21), Vector2(84, 21), Vector2(80, 25), Vector2(60, 25), Vector2(48, 19)], Color("5f7478"), 2.0)
	art.line(Vector2(60, -19), Vector2(80, -19), Color("c3d0cc"), 3.0)
	for k in 4:
		art.dot(Vector2(66, -13 + k * 9), 2.4, Poster.CREAM)
	if open:
		art.poly([Vector2(84, -18), Vector2(84, 18), Vector2(70, 11), Vector2(70, -11)], INK)
	for k in chips:
		draw_polyline(PackedVector2Array([Vector2(-44 + k * 34, -18), Vector2(-38 + k * 34, -6), Vector2(-46 + k * 34, 3), Vector2(-37 + k * 34, 17)]), INK, 3.0)
	art.home()


## Where she goes: a dashed outline on the trench floor.
func _ghost() -> void:
	var t := rules.target()
	art.at(t, BayRun.lie(t.x))
	for k in 12:
		if k % 2 == 0:
			art.line(Vector2(-70 + k * 13, -23), Vector2(-59 + k * 13, -23), Poster.CREAM, 2.6)
			art.line(Vector2(-70 + k * 13, 22), Vector2(-59 + k * 13, 22), Poster.CREAM, 2.6)
	art.home()


func _load() -> void:
	var top := Vector2(rules.bx, BayRun.BOOM + rules.heave)
	if rules.phase == &"away" and not rules.broken:
		art.line(top, Vector2(rules.x, rules.y - 60), INK, 3.0)
		_hook(Vector2(rules.x, rules.y - 60))
		return
	var c := Vector2(rules.x, rules.y)
	var hk := c + Vector2(0, -62)
	art.line(top, hk, INK, 3.0)
	for s: float in [-1.0, 1.0]:
		art.line(hk, c + Vector2(s * 44, -18).rotated(_tilt), INK, 3.0)
	_pipe(c, _tilt, true, BayRun.KNOCKS if rules.broken else rules.knocks)
	for s: float in [-1.0, 1.0]:
		art.at(c, _tilt)
		art.box(s * 44 - 4, -21, 8, 42, Color("b98a55"), 2.0)
		art.home()
	_hook(hk)


func _hook(p: Vector2) -> void:
	art.box(p.x - 9, p.y - 18, 18, 22, RED, 2.5)
	art.dot(p + Vector2(0, -7), 4, INK)


## A hard-hat diver: copper helmet, canvas suit, lead boots, hose and line.
func _diver() -> void:
	var f := Vector2(_diver_x, BayRun.bed(_diver_x) - 1.0)
	var busy := rules.phase == &"seated"
	var hose := PackedVector2Array()
	for i in 15:
		var u := i / 14.0
		hose.append(Vector2(lerpf(f.x - 6, rules.bx - 70, u) + sin(u * PI) * rules.tide() * 1.5, lerpf(f.y - 74, -30, u)))
	draw_polyline(hose, INK, 5.0)
	draw_polyline(hose, RED, 2.4)
	var walk := clampf((_stand() - _diver_x) / 30.0, 0, 1)
	var sw := sin(art.t * 5.0) * 9.0 * walk
	var suit := Color("b7a27c")
	var shade := Color("80704f")
	for s: float in [-1.0, 1.0]:
		var foot := f + Vector2(s * 9 + s * sw, 0)
		art.people.taper(f + Vector2(s * 4, -34), foot + Vector2(0, -8), 15, 13, shade if s < 0 else suit, 1.0)
		art.cut([foot + Vector2(-8, -9), foot + Vector2(6, -9), foot + Vector2(15, -3), foot + Vector2(15, 1), foot + Vector2(-8, 1)], Color("4c5a5e"), 1.6)
	art.cut([f + Vector2(-14, -31), f + Vector2(14, -31), f + Vector2(16, -56), f + Vector2(9, -64), f + Vector2(-9, -64), f + Vector2(-16, -56)], suit, 2.0)
	for k in 4:
		art.line(f + Vector2(-13 + k * 3, -34), f + Vector2(-13 + k * 3, -54), shade, 2.0)
	art.box(f.x - 15, f.y - 37, 30, 6, PosterPeople.LEATHER, 1.6)
	art.box(f.x - 5, f.y - 55, 12, 13, Color("4c5a5e"), 1.6)
	var want := rules.signal_from_below()
	var hand := f + Vector2(24, -46)
	if busy: hand = f + Vector2(44 + sin(art.t * 12.0) * 4.0, -30)
	elif want != Vector2.ZERO: hand = f + Vector2(16, -50) + want * 22.0 + Vector2(sin(art.t * 9.0) * 3.0, 0)
	art.people.taper(f + Vector2(-10, -56), f + Vector2(-2, -38), 11, 9, shade, 1.0)
	art.people.taper(f + Vector2(11, -57), (f + Vector2(11, -57) + hand) * 0.5 + Vector2(0, 5), 12, 10, suit, 1.0)
	art.people.taper((f + Vector2(11, -57) + hand) * 0.5 + Vector2(0, 5), hand, 10, 8, suit, 1.0)
	art.dot(hand, 6, INK)
	art.dot(hand, 4, Color("7d6a4a"))
	if busy:
		art.line(hand + Vector2(-9, 7), hand + Vector2(15, -9), INK, 5.0)
	var c := f + Vector2(1, -76)
	art.cut([c + Vector2(-17, 18), c + Vector2(17, 18), c + Vector2(13, 10), c + Vector2(-13, 10)], Color("a8743a"), 2.0)
	art.dot(c, 16, INK)
	art.dot(c, 13.5, Color("c98d45"))
	art.poly([c + Vector2(-12, -5), c + Vector2(-6, -12), c + Vector2(-5, 11), c + Vector2(-11, 6)], Color("8d5d2b"))
	art.dot(c + Vector2(7, 0), 7.5, INK)
	art.dot(c + Vector2(7, 0), 5.2, Color("f3dc9a"))
	art.line(c + Vector2(7, -5), c + Vector2(7, 5), Color("8d5d2b"), 1.6)
	art.dot(c + Vector2(-5, -1), 4, INK)
	art.dot(c + Vector2(-5, -1), 2.4, Color("f3dc9a"))
	art.box(f.x + 16, f.y - 66, 9, 11, Poster.AMBER, 1.6)
	art.dot(f + Vector2(25, -60), 4.5, Poster.CREAM)
