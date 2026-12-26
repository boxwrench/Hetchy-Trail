class_name HeadingWorld
extends Node2D
## Draws the heading: rock, timber, men, and the lamps that light them. Lives in
## its own viewport, so its camera and darkness touch nothing else. Reads
## HeadingRun and never changes it.

const ZOOM := 1.2
const BAY := HeadingRun.BAY
const ROOF := HeadingRun.ROOF
const FLOOR := HeadingRun.FLOOR
const INK := Poster.INK
const AMBER := Poster.AMBER
const WOOD := Color("9b7447")
const BORE := Color("2b2520")
const EDGE := Color("120e0b")
const PLAYER := 3                    # drawn as the fourth man
const PLAYER_SHIRT := Color("b98a3a")

var rules: HeadingRun
var art := Poster.new()
var cam := Camera2D.new()
var rng := RandomNumberGenerator.new()    # looks only; the rules have their own
var shake := 0.0
var flash := 0.0
var _lamps: Array[PointLight2D] = []      # 4 hats, 6 along the wall, 1 at the face
## {p, v, l, c, s}: place, speed, life, colour, size. Big ones are dust.
var _bits: Array[Dictionary] = []


func _ready() -> void:
	cam.position = Vector2(rules.px + 130.0, 402)
	cam.zoom = Vector2(ZOOM, ZOOM)
	add_child(cam)
	var dark := CanvasModulate.new()
	dark.color = Color(0.27, 0.25, 0.29)
	add_child(dark)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color.BLACK)
	g.add_point(0.45, Color(0.38, 0.38, 0.38))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 512
	tex.height = 512
	for i in 11:
		var lamp := PointLight2D.new()
		lamp.texture = tex
		add_child(lamp)
		_lamps.append(lamp)
	rules.happened.connect(_on_happened)


## World point to the 1280x720 page.
func on_page(x: float, y: float) -> Vector2:
	return (Vector2(x, y) - cam.position) * ZOOM + Vector2(640, 360)


func _process(dt: float) -> void:
	art.t += dt
	shake = maxf(0.0, shake - dt * 1.7)
	flash = maxf(0.0, flash - dt * 2.4)
	_move_bits(dt)
	if rules.drilling:
		shake = maxf(shake, 0.05 + rules.heat * 0.06)
		if rng.randf() < dt * 36.0:
			_bit(Vector2(rules.face_x - 4, rules.aim), Vector2(rng.randf_range(-190, -40), rng.randf_range(-110, 60)), 0.4, AMBER.lerp(Color.WHITE, rules.heat * 0.6), 2.0)
	for i in rules.bays.size():
		var b := rules.bays[i]
		if not b.timber and b.crack > 0.4 and rng.randf() < b.crack * dt * 18.0:
			_bit(Vector2((i + 0.5) * BAY + rng.randf_range(-40, 40), ROOF + 4), Vector2(0, 40), 0.9, Color("a59680"), rng.randf_range(1.5, 3.5))
	cam.position.x = lerpf(cam.position.x, rules.px + 130.0, 1.0 - exp(-5.0 * dt))
	cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 12.0
	_light()
	queue_redraw()


# ------------------------------------------------------------------ flying things

func _on_happened(kind: StringName, x: float) -> void:
	match kind:
		&"set":
			shake = maxf(shake, 0.12)
		&"blast":
			shake = 1.0
			flash = 1.0
			for i in 90:
				_bit(Vector2(x + rng.randf_range(-10, 30), rng.randf_range(ROOF, FLOOR)), Vector2(rng.randf_range(-620, -60), rng.randf_range(-190, 120)), rng.randf_range(0.5, 1.5), Color("8a7a68"), rng.randf_range(2, 7))
			for i in 26:
				_bit(Vector2(x - rng.randf_range(0, 260), rng.randf_range(ROOF + 20, FLOOR)), Vector2(rng.randf_range(-130, -20), rng.randf_range(-12, 6)), rng.randf_range(1.5, 3.2), Color(0.62, 0.55, 0.46, 0.2), rng.randf_range(30, 70))
		&"fall":
			shake = maxf(shake, 0.6)
			for i in 34:
				_bit(Vector2(x + rng.randf_range(-42, 42), ROOF + rng.randf_range(0, 25)), Vector2(rng.randf_range(-50, 50), rng.randf_range(60, 260)), rng.randf_range(0.6, 1.3), Color("8a7a68"), rng.randf_range(4, 11))


func _bit(p: Vector2, v: Vector2, life: float, c: Color, size: float) -> void:
	_bits.append({"p": p, "v": v, "l": life, "c": c, "s": size})


func _move_bits(dt: float) -> void:
	for b in _bits:
		b.l -= dt
		if b.s < 20.0:
			b.v.y += 620.0 * dt
		b.p += b.v * dt
		if b.p.y > FLOOR and b.s < 20.0:
			b.p.y = FLOOR
			b.v = Vector2(b.v.x * 0.4, 0)
	_bits = _bits.filter(func(b): return b.l > 0.0)


# ------------------------------------------------------------------ light

func _light() -> void:
	for i in 4:
		_lamps[i].enabled = i == 0
		_lamps[i].color = Color("ffe2ad")
	_set_lamp(0, Vector2(rules.px + rules.pdir * 40, FLOOR - 78), 1.25, 1.05)
	for c in rules.crew:
		if c.state != &"out":
			_lamps[1 + c.who].enabled = true
			_set_lamp(1 + c.who, Vector2(c.x + c.dir * 30, FLOOR - 74), 0.7, 0.55)
	var first := int(floor((cam.position.x - 640.0) / (BAY * 3.0)))
	for i in 6:
		var x := (first + i) * BAY * 3.0
		var lit: bool = x < rules.face_x - 60 and rules.bays[rules.bay_at(x)].timber
		_lamps[4 + i].color = Color("ffb765")
		_set_lamp(4 + i, Vector2(x, ROOF + 40), 1.0, 0.85 + 0.06 * sin(art.t * 9.0 + i * 2.0) if lit else 0.0)
	_lamps[10].color = AMBER
	if flash > 0.0:
		_set_lamp(10, Vector2(rules.face_x - 60, 405), 5.0, flash * 1.8)
	else:
		var glow := 0.8 + 0.4 * sin(art.t * 40.0) if rules.fuse > 0.0 else (0.7 + rules.heat if rules.drilling else 0.0)
		_set_lamp(10, Vector2(rules.face_x - 10, rules.aim), 0.5, glow)


func _set_lamp(i: int, at: Vector2, size: float, energy: float) -> void:
	_lamps[i].position = at
	_lamps[i].texture_scale = size
	_lamps[i].energy = energy


# ------------------------------------------------------------------ picture

func _draw() -> void:
	art.ci = self
	art.off = Vector2.ZERO
	var l := cam.position.x - 720.0
	var r := cam.position.x + 720.0
	_rock(l, r)
	_bore(l, r)
	_bays(l, r)
	_cart(rules.face_x - 260.0)
	var high := 78.0 * rules.muck / maxf(12.0, rules.muck_total) + 5.0
	if rules.muck > 0.0:
		_pile(rules.muck_x0, rules.face_x, high, rules.rounds * 7.0)
	else:
		_face()
	for c in rules.crew:
		if c.state == &"down":
			_fallen_man(c.x, c.who)
		elif c.state == &"ok":
			var busy: bool = rules.muck > 0.0 and c.mv == 0.0 and rules.fuse < 0.0 and c.x > rules.muck_x0 - 60.0
			_man(c.x, c.dir, Poster.SHIRTS[c.who], c.who, 1 if c.mv != 0.0 else (2 if busy else 0))
	if rules.drilling:
		_driller()
	elif rules.stun > 0.0 or rules.knocked_out:
		_fallen_man(rules.px, PLAYER)
	else:
		_man(rules.px, rules.pdir, PLAYER_SHIRT, PLAYER, 2 if rules.working else (1 if rules.pmove != 0.0 else 0))
	if rules.muck > 0.0:                 # the near edge, so they stand in it
		_pile(rules.muck_x0, rules.face_x, minf(high, 16.0), rules.rounds * 7.0 + 3.0)
	for b in _bits:
		if b.s >= 20.0:
			art.dot(b.p, b.s, Color(b.c, b.c.a * clampf(b.l, 0.0, 1.0)))
		else:
			art.rect(b.p.x - b.s * 0.5, b.p.y - b.s * 0.5, b.s, b.s, b.c)


func _knot(gx: int, gy: int) -> Vector2:
	var n := gx * 5.3 + gy * 11.9
	return Vector2(gx * 74.0 + art.h(n) * 46.0 - 23.0, gy * 66.0 + art.h(n + 2.0) * 40.0 - 20.0 + sin(gx * 0.5) * 9.0)


## Solid rock in facets, with gouge marks on the shaded ones.
func _rock(l: float, r: float) -> void:
	art.rect(l, 0, r - l, 820, Color("5d5349"))
	for gx in range(int(floorf(l / 74.0)), int(r / 74.0) + 1):
		for gy in 12:
			var a := _knot(gx, gy)
			var b := _knot(gx + 1, gy)
			var c := _knot(gx, gy + 1)
			var d := _knot(gx + 1, gy + 1)
			var k := art.h(gx * 3.7 + gy * 17.0)
			_facet(a, b, d, Color("7c6f61").darkened(k * 0.42))
			_facet(a, d, c, Color("5f554a").darkened(art.h(k * 91.0) * 0.45))
			for m in 4:
				var u := 0.2 + m * 0.18
				art.line(a.lerp(c, u), a.lerp(d, u).lerp(c, 0.25), Color("37302a"), 2.2)
			if k > 0.6:
				art.line(a, b, Color("a39482"), 2.0)


func _facet(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_primitive([a, b, c], [col, col, col], PackedVector2Array())


func _bore(l: float, r: float) -> void:
	var face := rules.face_x
	var x := floorf(l / 15.0) * 15.0
	while x < minf(face - 6.0, r):
		var top := ROOF - 4.0 + sin(x * 0.045) * 4.0 + art.h(floor(x / 15.0)) * 9.0
		art.rect(x, top, minf(15.5, face - 6.0 - x), FLOOR + 6 - top, BORE)
		x += 15.0
	for i in 10:
		art.rect(face - 7, ROOF + i * 19.6, 7.0 + art.h(i + rules.rounds * 13.0) * 8.0, 20.0, BORE)
	for i in range(int(floorf(l / 38.0)), int(minf(r, face - 50.0) / 38.0) + 1):
		var q := Vector2(i * 38.0 + art.h(i) * 20.0, ROOF + 24.0 + art.h(i + 9.0) * 150.0)
		art.line(q, q + Vector2(18, art.h(i + 4.0) * 10.0 - 5.0), Color("3d352d"))
	art.rect(l, FLOOR, minf(r, face) - l, 7, Color("574b3f"))
	var end := minf(r, face - 130.0)
	var tie := floorf(l / 30.0) * 30.0
	while tie < end:
		art.rect(tie, FLOOR - 1, 16, 5, Color("6e5337"))
		tie += 30.0
	art.line(Vector2(l, FLOOR - 3), Vector2(end, FLOOR - 3), Color("a3a3a0"), 2.5)


func _bays(l: float, r: float) -> void:
	for i in range(maxi(-12, int(l / BAY) - 1), rules.bays.size()):
		var x := i * BAY
		if x > r:
			break
		var w := minf(BAY, rules.face_x - x)
		var b: Dictionary = rules.bays[i] if i >= 0 else {"crack": 0.0, "timber": true, "rubble": 0.0}
		if b.timber:
			_timber_set(x, w, posmod(i, 3) == 0)
		elif b.crack > 0.03:
			_cracks(x, w, b.crack, i)
		if b.rubble > 0.0:
			_pile(x + 5, x + w - 5, b.rubble / 4.0 * 34.0, i * 3.0)


func _timber_set(x: float, w: float, lamp: bool) -> void:
	art.rect(x + 1, ROOF + 3, w, 18, EDGE)
	art.rect(x + 3, ROOF + 15, 17, FLOOR - ROOF - 13, EDGE)
	art.rect(x + 4, ROOF + 6, w - 6, 12, WOOD)
	art.line(Vector2(x + 6, ROOF + 9), Vector2(x + w - 4, ROOF + 9), Color("c39a63"), 1.5)
	art.rect(x + 6, ROOF + 16, 11, FLOOR - ROOF - 16, WOOD.darkened(0.15))
	art.line(Vector2(x + 9, ROOF + 26), Vector2(x + 9, FLOOR - 4), WOOD.lightened(0.25), 2.0)
	art.line(Vector2(x + 13, ROOF + 60), Vector2(x + 13, FLOOR - 30), WOOD.darkened(0.5), 1.5)
	art.line(Vector2(x + 17, ROOF + 42), Vector2(x + 38, ROOF + 17), EDGE, 11.0)
	art.line(Vector2(x + 17, ROOF + 41), Vector2(x + 37, ROOF + 18), WOOD.darkened(0.2), 6.0)
	if lamp:
		art.line(Vector2(x, ROOF + 17), Vector2(x, ROOF + 32), Color("222222"), 2.0)
		art.rect(x - 5, ROOF + 32, 10, 14, Color("ffdc8a"))
		art.rect(x - 6, ROOF + 30, 12, 3, Color("3b3b3b"))


## Cracks lengthen, thicken and sag as the roof works, then tremble.
func _cracks(x: float, w: float, c: float, i: int) -> void:
	var jit := sin(art.t * 60.0) * 2.5 if c > 0.7 else 0.0
	var col := Color("e8c48a").lerp(Color("ff3d14"), clampf((c - 0.35) * 2.2, 0.0, 1.0))
	for k in 4:
		var pts := PackedVector2Array()
		for m in 6:
			pts.append(Vector2(x + (0.15 + k * 0.23) * w + (art.h(i * 9.0 + k * 5.0 + m) - 0.5) * 34.0 + jit, ROOF + 9.0 - m * 15.0 * clampf(c * 1.25, 0.2, 1.0)))
		draw_polyline(pts, Color("0c0907"), 6.0 + c * 6.0)
		draw_polyline(pts, col, 1.5 + c * 4.0)
	if c > 0.3 and w > 12.0:
		var sag := PackedVector2Array([Vector2(x + 4, ROOF + 2), Vector2(x + w * 0.5 + jit, ROOF + 6 + c * 20.0), Vector2(x + w - 3, ROOF + 2)])
		art.poly(sag, Color("6d6155"))
		draw_polyline(sag, col, 2.5)


func _pile(a: float, b: float, high: float, s: float) -> void:
	var n := maxi(5, int((b - a) / 11.0))
	for i in n:
		var u := (i + 0.5) / n
		var top := high * sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0)) + 4.0
		for k in int(top / 9.0) + 1:
			var p := Vector2(lerpf(a, b, u) + art.h(i * 3.0 + k + s) * 8.0 - 4.0, FLOOR - 3.0 - k * 9.0)
			var q := 6.0 + art.h(i + k * 5.0 + s) * 5.0
			art.poly([p + Vector2(-q, 4), p + Vector2(-q * 0.6, -q * 0.8), p + Vector2(q * 0.5, -q), p + Vector2(q, 3)], Color("8b7d6c").darkened(art.h(i * 2.0 + k + s) * 0.45))


func _cart(x: float) -> void:
	var y := FLOOR
	for k in 7:
		var q := Vector2(x - 27 + k * 9, y - 42 - art.h(k * 3.0) * 7)
		art.cut([q + Vector2(-7, 4), q + Vector2(-4, -5), q + Vector2(4, -6), q + Vector2(8, 4)], Color("8b7d6c") if k % 2 else Color("5f554a"), 1.4)
	art.cut([Vector2(x - 36, y - 41), Vector2(x + 36, y - 41), Vector2(x + 27, y - 13), Vector2(x - 27, y - 13)], Color("6a6f73"), 2.0)
	art.poly([Vector2(x - 35, y - 40), Vector2(x - 20, y - 40), Vector2(x - 17, y - 14), Vector2(x - 26, y - 14)], Color("3d4347"))
	for k: float in [-20.0, 0.0, 20.0]:
		art.line(Vector2(x + k, y - 40), Vector2(x + k * 0.78, y - 14), Color("2a2f33"))
		art.dot(Vector2(x + k + 5, y - 34), 1.4, Color("d6d9da"))
		art.dot(Vector2(x + k * 0.8 + 5, y - 19), 1.4, Color("d6d9da"))
	art.line(Vector2(x - 38, y - 41), Vector2(x + 38, y - 41), Color("c8ccca"), 3.5)
	art.line(Vector2(x - 32, y - 12), Vector2(x + 32, y - 12), Color("2a2f33"), 4.0)
	for s in [-15, 15]:
		art.wheel(Vector2(x + s, y - 7), 8.0, 5, 0.4, Color("9aa0a4"))


## Bad seams are jagged; holes are straight; loaded holes carry a round plug.
func _face() -> void:
	var face := rules.face_x
	for s in rules.seams:
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(Vector2(face - 7 + i * 15.0, s + (7.0 if i % 2 else -7.0) + (art.h(i + s) - 0.5) * 6.0))
		draw_polyline(pts, Color("1c0f0a"), 11.0)
		draw_polyline(pts, Color("c0502b"), 3.5)
	for h in rules.holes:
		art.line(Vector2(face - 5, h.y), Vector2(face + 72.0 * h.depth, h.y), Color("0b0807"), 9.0)
		if h.depth >= 1.0:
			art.dot(Vector2(face - 7, h.y), 5.0, AMBER)
		if rules.fuse > 0.0:
			var box := Vector2(face - 34, FLOOR - 12)
			art.line(Vector2(face - 5, h.y), box, Color("d8c9a8"), 2.0)
			art.dot(box.lerp(Vector2(face - 5, h.y), 1.0 - rules.fuse / HeadingRun.FUSE), 4.0 + 2.0 * sin(art.t * 50.0), Color("fff2c0"))
	if rules.at_face() and rules.fuse < 0.0:
		var c := Vector2(face - 6, rules.aim)
		draw_arc(c, 12.0, 0, TAU, 20, Color.WHITE, 2.0)
		if rules.jam > 0.0:
			art.line(c + Vector2(-8, -8), c + Vector2(8, 8), Color.WHITE)
			art.line(c + Vector2(-8, 8), c + Vector2(8, -8), Color.WHITE)
		# how much of the face this hole will break
		var reach := HeadingRun.HOLE_REACH
		art.line(c + Vector2(14, -reach), c + Vector2(14, reach), Color(1, 1, 1, 0.7), 2.0)
		for d: float in [-reach, reach]:
			art.line(c + Vector2(8, d), c + Vector2(20, d), Color(1, 1, 1, 0.7), 2.0)


# ------------------------------------------------------------------ men

## The poster man, shifted so his stride follows the ground he covers.
func _man(x: float, dir: float, shirt: Color, who: int, pose: int) -> void:
	var step := x * 0.02
	art.off = Vector2(x - step, 0)
	art.people.man(Vector2(step, FLOOR - 3), dir, shirt, pose, 1.0, who)
	art.off = Vector2.ZERO
	art.home()
	var lamp := Vector2(x + dir * 24, FLOOR - 94)
	_facet(lamp, lamp + Vector2(dir * 135, -22), lamp + Vector2(dir * 135, 52), Color(1.0, 0.88, 0.6, 0.10))


func _fallen_man(x: float, who: int) -> void:
	var y := FLOOR - 5.0
	var shirt: Color = PLAYER_SHIRT if who == PLAYER else Poster.SHIRTS[who]
	art.people.leg(Vector2(x - 2, y - 7), Vector2(x - 17, y - 14), Vector2(x - 33, y), 1.0, true)
	art.people.leg(Vector2(x, y - 6), Vector2(x - 17, y - 5), Vector2(x - 36, y), 1.0, false)
	art.people.torso(Vector2(x, y - 7), Vector2(x + 28, y - 11), 1.0, shirt, who)
	art.people.head(Vector2(x + 41, y - 11), 1.0, who, false)
	var wave := sin(art.t * 9.0) * 3.0
	art.people.arm(Vector2(x + 21, y - 12), Vector2(x + 24, y - 25), Vector2(x + 28 + wave, y - 38), shirt, 1.0, PosterPeople.SKINS[who])


## The player leaning into the drill: column bar, air hose, machine, steel.
func _driller() -> void:
	var x := rules.px
	var y := FLOOR - 5.0
	var face := rules.face_x
	var hip := Vector2(x, y - 34)
	var neck := hip + Vector2(9, -30)
	var sh := neck + Vector2(0, 7)
	for s: float in [-1.0, 1.0]:
		var foot := Vector2(x + s * 10.0, y)
		art.people.leg(hip + Vector2(s * 2.0, 0), (hip + foot) * 0.5 + Vector2(5, 0), foot, 1.0, s < 0)
	art.people.torso(hip, neck, 1.0, PLAYER_SHIRT, PLAYER)
	art.people.head(neck + Vector2(3, -13), 1.0, PLAYER)
	var m := Vector2(maxf(x + 24, face - 62) + sin(art.t * 90.0) * 2.0, rules.aim)
	var steel := Color("a4aaad")
	var foot_bar := Vector2(m.x - 24, FLOOR - 2)
	art.line(m + Vector2(-4, 4), foot_bar, INK, 7.0)
	art.line(m + Vector2(-4, 4), foot_bar, Color("7b8286"), 3.5)
	var hose := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		hose.append(Vector2(m.x - 16 - u * 74, lerpf(m.y + 5, FLOOR - 4, sqrt(u)) + sin(u * 9.0 + art.t * 20.0) * 2.0))
	draw_polyline(hose, INK, 6.0)
	draw_polyline(hose, Color("a8703c"), 2.6)
	var tip := Vector2(face + 4, rules.aim)
	art.line(m + Vector2(22, 0), tip, INK, 7.0)
	art.line(m + Vector2(22, 0), tip, Color("d6d9da").lerp(Color("ff4a1c"), rules.heat), 3.6)
	art.box(m.x - 17, m.y - 8, 32, 15, steel, 2.5)
	art.box(m.x + 14, m.y - 6, 9, 11, steel.darkened(0.3), 2.0)
	art.rect(m.x - 15, m.y - 6, 28, 3, Color("f1f2ec"))
	for k in 4:
		art.line(m + Vector2(-8 + k * 6, -3), m + Vector2(-8 + k * 6, 6), Color("3d4347"), 2.0)
	art.line(m + Vector2(-18, -9), m + Vector2(-18, 9), INK, 5.0)
	art.people.arm(sh, (sh + m) * 0.5 + Vector2(-4, 9), m - Vector2(18, 0), PLAYER_SHIRT, 1.0, PosterPeople.SKINS[PLAYER])
