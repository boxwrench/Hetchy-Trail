class_name PosterPeople
extends RefCounted
## The crew and passers-by: full figures, round badges and poster portraits.
## Reach it as Poster.people. Joints come from the caller, so a job and a poster
## share one figure.
## who: 0 Dutch, 1 Mateo, 2 Finn, 3 the player, 4+ passers-by.

const INK := Poster.INK
const RED := Poster.RED
const AMBER := Poster.AMBER
const CREAM := Poster.CREAM
const SHIRTS := Poster.SHIRTS
const SKINS: Array[Color] = [Color("dba982"), Color("b97b52"), Color("ecc3a0"), Color("d59c72")]
const HAIR: Array[Color] = [Color("b9b2a2"), Color("1d1410"), Color("9a4d22"), Color("4a2f1d")]
const FELT: Array[Color] = [Color("8a6a44"), Color("6e5337"), Color("a5835a"), Color("8b7d6c")]
const DENIM := Color("40536a")
const LEATHER := Color("4a3220")
const FRECKLE := Color("b5713f")

# Portrait inks: [1914, 1934]. Finn keeps his colour; he only fills out.
const PORTRAIT_HAIR: Array = [
	[Color("8d8678"), Color("dedad0")],
	[Color("1d1410"), Color("8f8a83")],
	[Color("9a4d22"), Color("9a4d22")],
]
const DUTCH_MOUSTACHE: Array[Color] = [Color("b9b2a2"), Color("ece8de")]
const HAT := Color("8a6a44")
const HAT_SHADE := Color("5f472c")
const BRACES := Color("33475c")
const BRACES_SHADE := Color("1f2d3b")
const BRACES_LIT := Color("7d93a8")

var _poster: WeakRef          # weak, or Poster and this would keep each other alive
var art: Poster:
	get: return _poster.get_ref()


func _init(poster: Poster) -> void:
	_poster = weakref(poster)


## A worker, feet at p. pose: 0 stand, 1 walk, 2 shovel, 3 pull a rope, 4 wave.
## who picks the face and build; -1 works it out from the shirt, and a shirt that
## is not one of the crew's makes him a passer-by.
func man(p: Vector2, dir: float, shirt: Color, pose := 0, s := 1.0, who := -1) -> void:
	art.at(p, 0.0, s)
	if who < 0:
		who = SHIRTS.find(shirt)
	var crew := who >= 0 and who < 4
	if not crew:
		who = int(absf(floorf(p.x / 37.0))) % 4
	var stride := art.t * 9.0 + p.x
	var sw := sin(stride) if pose == 1 else 0.0
	var hip := Vector2(0, -36)
	var neck := Vector2(dir * (2.0 if pose == 0 or pose == 4 else 8.0), -66)
	var sh := neck + Vector2(0, 7)
	var skin: Color = SKINS[who]
	var dim := shirt.darkened(0.3)
	# far arm sits behind the body
	if pose == 3:
		arm(sh, sh + Vector2(dir * 13, 2), sh + Vector2(dir * 25, -1 + sin(art.t * 3.0) * 4.0), dim, dir, skin.darkened(0.2))
	elif pose != 2:
		arm(sh, sh + Vector2(-sw * 12.0 + dir * 2, 12), sh + Vector2(-sw * 15.0 + dir * 7.0, 23), dim, dir, skin.darkened(0.2))
	for k: float in [-1.0, 1.0]:
		var foot := Vector2(k * sw * 16.0 + k * 6.0, -2.0 - maxf(0.0, k * cos(stride)) * 6.0 * (1.0 if pose == 1 else 0.0))
		leg(hip + Vector2(k * 2.0, 0), (hip + foot) * 0.5 + Vector2(dir * 4.0, 0), foot, dir, k < 0)
	torso(hip, neck, dir, shirt, who)
	head(neck + Vector2(dir * 3, -13), dir, who, crew)
	if pose == 2:
		var a := sin(art.t * 5.0 + p.x) * 0.9
		var hand := sh + Vector2(dir * 20, 9 + a * 11.0)
		shovel(hand - Vector2(dir * 12, 13), hand + Vector2(dir * 22, 18 + a * 6.0), dir)
		arm(sh, sh + Vector2(dir * 7, 13 + a * 4.0), hand, shirt, dir, skin)
	elif pose == 3:
		arm(sh, sh + Vector2(dir * 12, 6), sh + Vector2(dir * 27, -8 + sin(art.t * 3.0) * 4.0), shirt, dir, skin)
	elif pose == 4:
		arm(sh, sh + Vector2(dir * 14, 1), sh + Vector2(dir * (23 + sin(art.t * 6.0) * 4.0), -16), shirt, dir, skin)
	else:
		arm(sh, sh + Vector2(sw * 12.0 - dir * 2, 13), sh + Vector2(sw * 15.0 + dir * 3.0, 25), shirt, dir, skin)
	art.home()


## Small round badge of a crewman for a shift card. out: hurt, or off the job.
func badge(c: Vector2, r: float, who: int, out := false) -> void:
	art.dot(c, r, INK)
	art.dot(c, r - 3, Color("c9bda6") if out else SHIRTS[who].lightened(0.25))
	art.at(c + Vector2(-1, 4) * r / 25.0, 0.0, r / 17.0)
	head(Vector2.ZERO, 1.0, who, not out)
	art.home()
	if out:
		art.dot(c, r - 3, Color("c9bda6", 0.6))


## Head-and-shoulders poster portrait of one of the three crew. age: 0 in 1914,
## 1 in 1934. Dutch and Mateo go grey; Finn grows a moustache and a heavier jaw.
func portrait(r: Rect2, who: int, hurt := false, age := 0.0) -> void:
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y)
	var bg: Color = [Color("e9b765"), Color("6f8f90"), Color("c9763f")][who]
	if hurt:
		bg = Color("8c8478")
	art.ci.draw_rect(r.grow(5), INK)
	art.ci.draw_rect(r, bg)
	var o := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.42)
	_rays(r, o, bg)
	var skin: Color = SKINS[who]
	var pair: Array = PORTRAIT_HAIR[who]
	var hair: Color = (pair[0] as Color).lerp(pair[1], age)
	var f := c + Vector2(0, -142)
	_shoulders(c, who, skin)
	_face(f, skin, age if who == 2 else 0.0)
	_features(f, who, skin, hair, age)
	_whiskers(f, who, skin, hair, age)
	_hat(f, hurt)


## Sunburst behind the sitter, clipped to the frame.
func _rays(r: Rect2, o: Vector2, bg: Color) -> void:
	var frame := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for i in range(0, 20, 2):
		var pts := PackedVector2Array([o, o + Vector2.from_angle(i * TAU / 20.0) * 700, o + Vector2.from_angle((i + 1) * TAU / 20.0) * 700])
		for q in Geometry2D.intersect_polygons(pts, frame):
			art.poly(q, bg.lightened(0.18))


## Shirt, overall braces and neck; a neckerchief for Mateo. c: bottom centre.
func _shoulders(c: Vector2, who: int, skin: Color) -> void:
	var shirt: Color = SHIRTS[who]
	var wide: float = [106.0, 96.0, 84.0][who]
	art.poly([c + Vector2(-wide, 0), c + Vector2(-wide + 14, -58), c + Vector2(-34, -88), c + Vector2(34, -88), c + Vector2(wide - 14, -58), c + Vector2(wide, 0)], INK)
	art.poly([c + Vector2(-wide + 7, 0), c + Vector2(-wide + 20, -53), c + Vector2(-32, -81), c + Vector2(32, -81), c + Vector2(wide - 20, -53), c + Vector2(wide - 7, 0)], shirt)
	for k in 9:
		art.line(c + Vector2(-wide + 14 + k * 5, -2), c + Vector2(-wide + 26 + k * 5, -46 - k * 3), shirt.darkened(0.3), 2.0)
	for k: float in [-1.0, 1.0]:
		art.line(c + Vector2(k * 38, 0), c + Vector2(k * 32, -78), BRACES, 13.0)
	# seams, stitching, buckles, collar
	for k: float in [-1.0, 1.0]:
		art.line(c + Vector2(k * 42, 0), c + Vector2(k * 36, -76), BRACES_SHADE, 2.0)
		art.line(c + Vector2(k * 34, 0), c + Vector2(k * 29, -74), BRACES_LIT, 1.5)
		art.poly([c + Vector2(k * 18, -88), c + Vector2(k * 38, -80), c + Vector2(k * 30, -56), c + Vector2(k * 6, -70)], shirt.lightened(0.16))
		art.ci.draw_polyline(PackedVector2Array([c + Vector2(k * 38, -80), c + Vector2(k * 30, -56), c + Vector2(k * 6, -70)]), INK, 2.5)
	art.rect(c.x - 40, c.y - 26, 80, 26, BRACES)
	art.line(c + Vector2(-40, -26), c + Vector2(40, -26), BRACES_LIT, 2.0)
	art.line(c + Vector2(-40, -21), c + Vector2(40, -21), BRACES_SHADE, 1.5)
	art.ci.draw_rect(Rect2(c.x - 17, c.y - 15, 34, 18), BRACES_LIT, false, 1.5)
	for k: float in [-1.0, 1.0]:
		art.box(c.x + k * 34 - 7, c.y - 34, 14, 12, AMBER, 2.5)
	for k in 2:
		art.dot(c + Vector2(0, -46 - k * 13), 2.6, CREAM)
	art.rect(c.x - 20, c.y - 104, 40, 34, skin.darkened(0.25))
	for k in 5:
		art.line(c + Vector2(-17 + k * 5, -98), c + Vector2(-13 + k * 5, -84), skin.darkened(0.45), 1.8)
	if who == 1:
		art.cut([c + Vector2(-34, -88), c + Vector2(34, -88), c + Vector2(26, -72), c + Vector2(0, -50), c + Vector2(-26, -72)], RED, 2.0)
		for k in 6:
			art.dot(c + Vector2(-20 + k * 8, -80 + (k % 2) * 8), 1.8, CREAM)


## Ears and face, half in shade. jaw: 0 a lad's, 1 a grown man's.
func _face(f: Vector2, skin: Color, jaw: float) -> void:
	for k: float in [-1.0, 1.0]:
		art.dot(f + Vector2(k * 39, 2), 10, INK)
		art.dot(f + Vector2(k * 39, 2), 7, skin.darkened(0.3 if k < 0 else 0.08))
		art.dot(f + Vector2(k * 40, 2), 3, skin.darkened(0.45))
	var side := Vector2(4, 5) * jaw      # how far the jaw's corners move out
	var chin := Vector2(9, 3) * jaw
	art.poly([f + Vector2(-42, -30), f + Vector2(42, -30), f + Vector2(39, 22) + side, f + Vector2(18, 48) + chin, f + Vector2(-18, 48) + chin.reflect(Vector2.UP), f + Vector2(-39, 22) + side.reflect(Vector2.UP)], INK)
	art.poly([f + Vector2(-37, -30), f + Vector2(37, -30), f + Vector2(34, 20) + side, f + Vector2(16, 43) + chin, f + Vector2(-16, 43) + chin.reflect(Vector2.UP), f + Vector2(-34, 20) + side.reflect(Vector2.UP)], skin)
	art.poly([f + Vector2(-37, -30), f + Vector2(-14, -30), f + Vector2(-20, 14), f + Vector2(-8, 43 + chin.y), f + Vector2(-16, 43) + chin.reflect(Vector2.UP), f + Vector2(-34, 20) + side.reflect(Vector2.UP)], skin.darkened(0.28))


## Sideburns, brows, eyes, nose and mouth.
func _features(f: Vector2, who: int, skin: Color, hair: Color, age: float) -> void:
	for k: float in [-1.0, 1.0]:
		art.poly([f + Vector2(k * 37, -28), f + Vector2(k * 30, -28), f + Vector2(k * 31, 0), f + Vector2(k * 35, 6)], hair)
		art.poly([f + Vector2(k * 8, -9), f + Vector2(k * 17, -14), f + Vector2(k * 27, -10), f + Vector2(k * 17, -9)], hair)
		art.poly([f + Vector2(k * 9, 0), f + Vector2(k * 16, -5), f + Vector2(k * 24, 0), f + Vector2(k * 16, 4)], CREAM)
		art.dot(f + Vector2(k * 16 + 1, -0.5), 3.6, INK)
		art.dot(f + Vector2(k * 16 + 2, -2), 1.1, CREAM)
		art.line(f + Vector2(k * 8, 0), f + Vector2(k * 16, -5), INK, 2.2)
		art.line(f + Vector2(k * 16, -5), f + Vector2(k * 25, 0), INK, 2.2)
		art.line(f + Vector2(k * 11, 7), f + Vector2(k * 20, 6), skin.darkened(0.35), 1.6)
		art.line(f + Vector2(k * 13, 16), f + Vector2(k * 20, 27), skin.darkened(0.35), 1.8 if who != 2 else 0.8 + age)
		if who == 0:
			for q in 3:
				art.line(f + Vector2(k * 26, 1 + q * 2), f + Vector2(k * 32, -3 + q * 5), skin.darkened(0.4), 1.3)
	for k in 6:     # woodcut shading on the dark cheek
		art.line(f + Vector2(-34 + k * 1.5, -4 + k * 6), f + Vector2(-23 + k * 1.6, -8 + k * 6), skin.darkened(0.5), 1.6)
	art.poly([f + Vector2(-1, -6), f + Vector2(4, -6), f + Vector2(10, 13), f + Vector2(4, 17), f + Vector2(-6, 14)], skin.darkened(0.3))
	art.poly([f + Vector2(1, -6), f + Vector2(4, -6), f + Vector2(9, 12), f + Vector2(4, 13)], skin.lightened(0.14))
	art.dot(f + Vector2(-2, 15), 1.5, INK)
	art.dot(f + Vector2(6, 15), 1.5, INK)
	art.line(f + Vector2(-10, 32), f + Vector2(10, 32), INK, 2.5)
	art.line(f + Vector2(-6, 37), f + Vector2(6, 37), skin.darkened(0.35), 2.0)


## What tells the three apart: Dutch's walrus, Mateo's moustache and stubble,
## Finn's freckles and forelock, and the moustache he grows.
func _whiskers(f: Vector2, who: int, skin: Color, hair: Color, age: float) -> void:
	if who == 0:
		art.cut([f + Vector2(-27, 31), f + Vector2(-14, 20), f + Vector2(0, 18), f + Vector2(14, 20), f + Vector2(27, 31), f + Vector2(12, 31), f + Vector2(0, 27), f + Vector2(-12, 31)], DUTCH_MOUSTACHE[0].lerp(DUTCH_MOUSTACHE[1], age), 1.2)
		for k in 9:
			art.line(f + Vector2(-16 + k * 4, 21), f + Vector2(-20 + k * 5, 29), Color("7d776a"), 1.4)
	elif who == 1:
		art.poly([f + Vector2(-20, 28), f + Vector2(-8, 20), f + Vector2(0, 21), f + Vector2(8, 20), f + Vector2(20, 28), f + Vector2(8, 27), f + Vector2(-8, 27)], hair)
		for k in 14:
			art.dot(f + Vector2(-20 + art.h(k) * 40, 34 + art.h(k + 5.0) * 6), 1.0, skin.darkened(0.5))
	else:
		for k in 12:
			art.dot(f + Vector2(-26 + k * 4.7, 9 + art.h(k) * 9), 1.5, FRECKLE)
		art.poly([f + Vector2(-30, -30), f + Vector2(4, -30), f + Vector2(-10, -17), f + Vector2(-14, -24), f + Vector2(-22, -16)], hair)
		if age > 0.2:      # sparse at thirty, full at forty
			var m := remap(age, 0.2, 1.0, 0.45, 1.0)
			art.cut([f + Vector2(-21 * m, 29), f + Vector2(-10 * m, 25 - 4 * m), f + Vector2(0, 24 - 2 * m), f + Vector2(10 * m, 25 - 4 * m), f + Vector2(21 * m, 29), f + Vector2(9 * m, 29), f + Vector2(-9 * m, 29)], hair, 0.8)


## Felt hat and carbide lamp; the lamp is out when he is hurt.
func _hat(f: Vector2, hurt: bool) -> void:
	art.line(f + Vector2(-64, -28), f + Vector2(64, -28), INK, 15.0)
	art.line(f + Vector2(-58, -29), f + Vector2(58, -29), HAT, 7.0)
	art.poly([f + Vector2(-44, -32), f + Vector2(-35, -76), f + Vector2(0, -85), f + Vector2(35, -76), f + Vector2(44, -32)], INK)
	art.poly([f + Vector2(-38, -35), f + Vector2(-30, -72), f + Vector2(0, -79), f + Vector2(30, -72), f + Vector2(38, -35)], HAT)
	art.poly([f + Vector2(-38, -35), f + Vector2(-30, -72), f + Vector2(-12, -76), f + Vector2(-16, -35)], HAT_SHADE)
	# crown crease, felt nap, brim stitching, band, lamp bracket and flame
	art.line(f + Vector2(2, -77), f + Vector2(16, -64), HAT_SHADE, 3.0)
	for k in 5:
		art.line(f + Vector2(18 + k * 4, -68 + k * 5), f + Vector2(16 + k * 4, -60 + k * 5), Color("a5835a"), 1.6)
	for k in 14:
		art.line(f + Vector2(-54 + k * 8, -27), f + Vector2(-50 + k * 8, -27), Color("d8b98a"), 1.4)
	art.line(f + Vector2(-41, -38), f + Vector2(41, -38), INK, 8.0)
	art.line(f + Vector2(-38, -40), f + Vector2(38, -40), Color("6d6155"), 1.6)
	art.box(f.x - 8, f.y - 46, 16, 14, AMBER.darkened(0.2), 2.5)
	art.dot(f + Vector2(0, -54), 15, INK)
	art.dot(f + Vector2(0, -54), 12, AMBER)
	art.dot(f + Vector2(0, -54), 9, Color("5b5346") if hurt else CREAM)
	art.dot(f + Vector2(0, -54), 2.5, INK if hurt else AMBER)


# ------------------------------------------------------------------ parts of a figure

## A sleeve or trouser leg: tapered, outlined, shaded down the back edge.
func taper(a: Vector2, b: Vector2, wa: float, wb: float, c: Color, dir: float) -> void:
	var n := (b - a).orthogonal().normalized()
	if n == Vector2.ZERO:
		return
	for g: float in [1.8, 0.0]:
		var cc: Color = INK if g > 0.0 else c
		var u: float = wa * 0.5 + g
		var v: float = wb * 0.5 + g
		art.poly([a + n * u, b + n * v, b - n * v, a - n * u], cc)
		art.dot(a, u, cc)
		art.dot(b, v, cc)
	var back := n if n.x * dir < 0.0 else -n
	art.line(a + back * wa * 0.3, b + back * wb * 0.3, c.darkened(0.32), 1.8)


## Trouser leg and lace-up boot. far: the leg on the shaded side.
func leg(hip: Vector2, knee: Vector2, foot: Vector2, dir: float, far: bool) -> void:
	var c := DENIM.darkened(0.25) if far else DENIM
	taper(knee, foot + Vector2(0, -4), 8.4, 8.0, c, dir)
	taper(hip, knee, 10.5, 8.6, c, dir)
	if not far:
		art.line(knee + Vector2(dir * 0.5, -2.5), knee + Vector2(dir * 3.4, -1), c.lightened(0.3), 1.2)
		art.line(knee + Vector2(-dir * 1.5, 1.5), knee + Vector2(dir * 2.6, 2.5), c.darkened(0.35), 1.2)
	# lace-up boot
	var b := LEATHER if not far else LEATHER.darkened(0.3)
	art.cut([foot + Vector2(-dir * 4.5, -8), foot + Vector2(dir * 3.5, -8), foot + Vector2(dir * 5, -3.5), foot + Vector2(dir * 11, -2), foot + Vector2(dir * 12, 2), foot + Vector2(-dir * 5, 2)], b, 1.4)
	art.line(foot + Vector2(-dir * 5.5, 2.6), foot + Vector2(dir * 12.5, 2.6), INK, 2.0)
	if not far:
		for k in 2:
			art.line(foot + Vector2(dir * 1.5, -6 + k * 2.4), foot + Vector2(dir * 5, -5.4 + k * 2.4), CREAM, 0.9)
	art.line(foot + Vector2(-dir * 5, -8.4), foot + Vector2(dir * 4.5, -8.4), c.lightened(0.25), 2.4)


## An arm with the sleeve rolled to the elbow.
func arm(sh: Vector2, elbow: Vector2, hand: Vector2, shirt: Color, dir: float, skin: Color) -> void:
	taper(elbow, hand, 5.4, 4.2, skin, dir)      # sleeves rolled to the elbow
	art.dot(hand, 4.6, INK)
	art.dot(hand, 3.2, skin)
	taper(sh, elbow, 8.0, 6.6, shirt, dir)
	var n := (hand - elbow).normalized()
	art.line(elbow + n * 3 + n.orthogonal() * 3.6, elbow + n * 3 - n.orthogonal() * 3.6, shirt.lightened(0.3), 2.6)


## Shirt and bib overalls, leaning from hip to neck.
func torso(hip: Vector2, neck: Vector2, dir: float, shirt: Color, who := 0) -> void:
	var up := (neck - hip).normalized()
	var fw := up.orthogonal()
	if fw.x * dir < 0.0:
		fw = -fw
	var ln := hip.distance_to(neck)
	var wide: float = [1.14, 1.0, 0.9, 1.04][who % 4]
	var q := func(f: float, u: float) -> Vector2: return hip + fw * f * wide + up * u * ln
	art.cut([q.call(-7, -0.06), q.call(-8, 0.45), q.call(-9.5, 0.84), q.call(-5, 1.03), q.call(5, 1.03), q.call(9, 0.8), q.call(9.4, 0.5), q.call(7.4, -0.06)], shirt, 1.8)
	art.poly([q.call(-7, 0.1), q.call(-8, 0.45), q.call(-9.2, 0.82), q.call(-5, 0.98), q.call(-4, 0.5)], shirt.darkened(0.3))
	for k in 3:
		art.line(q.call(3.0 - k, 0.64 + k * 0.09), q.call(7.6 - k * 0.6, 0.7 + k * 0.09), shirt.darkened(0.24), 1.1)
	# bib overalls: bib, waistband, pocket, brace and buckle
	art.poly([q.call(-7.2, -0.06), q.call(-7.6, 0.3), q.call(0.4, 0.36), q.call(1.4, 0.68), q.call(8.8, 0.68), q.call(8.8, 0.36), q.call(7.4, -0.06)], DENIM)
	art.line(q.call(-7.4, 0.24), q.call(8.4, 0.24), DENIM.darkened(0.4), 1.4)
	art.line(q.call(1.4, 0.68), q.call(8.8, 0.68), DENIM.lightened(0.3), 1.4)
	art.line(q.call(3.4, 0.5), q.call(7.2, 0.5), DENIM.lightened(0.3), 1.0)
	art.line(q.call(2.2, 0.67), q.call(-3.6, 1.0), DENIM.darkened(0.15), 3.2)
	art.line(q.call(-5.4, 0.26), q.call(-5.6, 0.86), DENIM.darkened(0.3), 2.6)
	art.dot(q.call(2.4, 0.68), 1.6, AMBER)
	# collar, or a neckerchief for Mateo
	if who == 1:
		art.cut([q.call(-6, 1.06), q.call(6, 1.06), q.call(7, 0.94), q.call(2.5, 0.78), q.call(-5, 0.94)], RED, 1.2)
	else:
		art.line(q.call(-4.5, 1.02), q.call(5, 0.98), shirt.lightened(0.35), 2.8)


## Profile head in a felt hat. lit: carbide lamp on the hat.
func head(p: Vector2, dir: float, who := 0, lit := true) -> void:
	var skin: Color = SKINS[who % 4]
	var hair: Color = HAIR[who % 4]
	var m := func(x: float, y: float) -> Vector2: return p + Vector2(x * dir, y)
	art.line(m.call(-2, 5), m.call(-3, 12), INK, 9.0)
	art.line(m.call(-2, 5), m.call(-3, 12), skin.darkened(0.25), 6.0)
	art.cut([m.call(-8, -5), m.call(7, -5), m.call(7.6, -2), m.call(11, 2), m.call(7.8, 3.2), m.call(8.2, 6), m.call(6.6, 9.4), m.call(1, 10), m.call(-5, 6), m.call(-8, 1)], skin, 1.6)
	art.poly([m.call(-8, -5), m.call(-3, -5), m.call(-3.4, 3), m.call(1, 9.6), m.call(-5, 6), m.call(-8, 1)], skin.darkened(0.26))
	art.poly([m.call(-8.4, -5), m.call(-2, -5), m.call(-3, 1), m.call(-5.4, 3.6), m.call(-8.4, 2)], hair)
	art.dot(m.call(-2.2, 1), 2.3, skin.darkened(0.12))
	art.line(m.call(-2.6, 0), m.call(-1.8, 2), skin.darkened(0.5), 1.0)
	art.dot(m.call(5, -0.4), 1.25, INK)
	art.line(m.call(3, -2.8), m.call(7, -2.4), hair.darkened(0.2), 1.6)
	match who % 4:
		0:
			art.poly([m.call(3, 6), m.call(5, 3.2), m.call(9.6, 3.6), m.call(9.4, 6.4)], hair)
		1:
			art.line(m.call(4, 4.6), m.call(9, 4.8), hair, 2.4)
		2:
			art.line(m.call(5.4, 6), m.call(8.2, 5.8), skin.darkened(0.5), 1.2)
			art.dot(m.call(3, 3), 0.7, FRECKLE)
			art.dot(m.call(5, 3.6), 0.7, FRECKLE)
		3:
			art.poly([m.call(-3, 3), m.call(0, 6), m.call(3, 4), m.call(8.6, 4.4), m.call(7.4, 10.4), m.call(1, 11), m.call(-4, 7)], hair)
	# hat: curled brim, pinched crown, band
	var felt: Color = FELT[who % 4]
	art.cut([m.call(-13, -7), m.call(-8, -5), m.call(8, -4.6), m.call(15, -5.4), m.call(8, -8), m.call(-8, -8)], felt.darkened(0.2), 1.6)
	art.cut([m.call(-8, -7.4), m.call(-7, -15), m.call(-3, -17), m.call(1, -15.4), m.call(5, -16.4), m.call(7.4, -13), m.call(8, -7.4)], felt, 1.6)
	art.poly([m.call(-7.4, -8), m.call(-6.6, -14.4), m.call(-3, -16), m.call(-3.6, -8)], felt.darkened(0.28))
	art.line(m.call(-7.8, -8.8), m.call(7.8, -8.8), INK, 2.4)
	if lit:
		art.box(p.x + dir * 9.4 - 2.4, p.y - 15.4, 4.8, 6.4, AMBER.darkened(0.15), 1.2)
		art.dot(m.call(12.6, -12.4), 3.4, INK)
		art.dot(m.call(12.6, -12.4), 2.2, CREAM)


## A shovel from grip a to blade b.
func shovel(a: Vector2, b: Vector2, dir: float) -> void:
	var n := (b - a).normalized()
	art.line(a, b, INK, 5.0)
	art.line(a, b, Color("a87f4c"), 2.6)
	art.line(a - n.orthogonal() * 4, a + n.orthogonal() * 4, INK, 4.0)
	var o := n.orthogonal() * (1.0 if n.orthogonal().y * dir < 0.0 else -1.0)
	art.cut([b - o * 4.6, b + o * 4.6, b + o * 4.8 + n * 8, b + n * 14, b - o * 4.8 + n * 8], Color("8b9298"), 1.5)
	art.line(b + n * 1, b + n * 10, Color("c3d0cc"), 1.6)
