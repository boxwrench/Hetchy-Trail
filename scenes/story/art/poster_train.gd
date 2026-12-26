class_name PosterTrain
extends RefCounted
## Hetch Hetchy Railroad No. 6 and its cars. Reach it as Poster.trains.

const INK := Poster.INK
const PAPER := Poster.PAPER
const RED := Poster.RED
const AMBER := Poster.AMBER
const CREAM := Poster.CREAM
const SKIN := Poster.SKIN
const WOOD := Color("8a5a2c")
const IRON := Color("34474a")
const DARK := Color("22302f")
const SHINE := Color("8fa9a6")
const GREEN := Color("3f9279")
const STEEL := Color("c3d0cc")
## Axle positions along the engine, in photo pixels.
const AXLES: Array[float] = [185.0, 300.0, 362.0, 470.0, 908.0, 1078.0]

var _poster: WeakRef          # weak, or Poster and this would keep each other alive
var art: Poster:
	get: return _poster.get_ref()


func _init(poster: Poster) -> void:
	_poster = weakref(poster)


## Hetch Hetchy Railroad No. 6 and its cars, railhead at the origin: a
## three-truck Lima Shay of 1921. Three upright cylinders on the right side turn
## a shaft geared to every axle. Oil tank behind the cab, water tank behind that.
## The wooden pilot and paired air pumps follow the National Register form's
## account of the engine as built.
func train(p: Vector2, ang := 0.0, s := 1.0, cars := 4, cargo := false) -> void:
	for i in cars:      # cars run a little smaller than the engine
		art.at(p + Vector2(-134.0 - i * 85.0, 0.9).rotated(ang) * s, ang, s * 0.82)
		car(-98.0, [RED, WOOD][i % 2], (1 + i % 2) if cargo else 0)
	engine(p, ang, s)


## The engine, railhead at p. roll: distance the wheels have turned, in the same
## units as t * 7; left out, they turn with the clock.
func engine(p: Vector2, ang := 0.0, s := 1.0, roll := INF) -> void:
	var a := art.t * 7.0 if is_inf(roll) else roll
	art.at(p, ang, s)
	_trucks(a)
	_tanks()
	_boiler()
	_fittings()
	_pipework()
	_cab()
	_cylinders(a)
	_shaft(a)
	_pilot()
	art.home()


## Drawbar, wheels and truck frames, behind the shaft.
func _trucks(a: float) -> void:
	art.line(Vector2(-134, -11), Vector2(-119, -11), INK, 4.0)
	for x in AXLES:
		art.wheel(_ph(x, 577), 7.8, 8, a * 0.8, Color("6d6155"))
	for d: Array in [[165.0, 320.0], [345.0, 490.0], [885.0, 1105.0]]:
		art.cut([_ph(d[0], 556), _ph(d[0] + 40, 538), _ph(d[1] - 40, 538), _ph(d[1], 556), _ph(d[1] - 14, 570), _ph(d[0] + 14, 570)], IRON, 1.2)
		art.line(_ph(d[0] + 30, 548), _ph(d[1] - 30, 548), SHINE, 0.9)
		for k in 4:
			art.dot(_ph(lerpf(d[0] + 30, d[1] - 30, k / 3.0), 560), 0.8, CREAM)


## Frame, water tank on its own truck, then the fuel-oil tank.
func _tanks() -> void:
	_plate(118, 500, 560, 522, DARK, 1.4)
	_plate(560, 505, 1185, 530, DARK, 1.4)
	_plate(130, 405, 336, 498, IRON)
	art.line(_ph(134, 412), _ph(332, 412), SHINE, 1.2)
	art.line(_ph(138, 492), _ph(330, 492), SHINE, 0.8)
	_plate(182, 394, 222, 405, DARK, 1.0)
	art.text(_ph(131, 466), "H. H. R. R.", 13, CREAM, 44, true)
	_plate(342, 392, 420, 500, IRON)
	_plate(358, 378, 414, 392, DARK, 1.0)
	art.line(_ph(346, 414), _ph(418, 414), SHINE, 1.0)
	for k in 6:
		art.dot(_ph(350, 424 + k * 13), 0.6, SHINE)
		art.dot(_ph(412, 424 + k * 13), 0.6, SHINE)


## Boiler, tapering to the smokebox.
func _boiler() -> void:
	art.cut([_ph(690, 400), _ph(840, 392), _ph(1062, 402), _ph(1062, 500), _ph(690, 512)], IRON, 1.6)
	art.poly([_ph(694, 414), _ph(840, 405), _ph(1060, 414), _ph(1060, 422), _ph(840, 415), _ph(694, 424)], SHINE)
	art.poly([_ph(694, 480), _ph(1060, 474), _ph(1060, 499), _ph(694, 510)], DARK)
	for x: float in [780.0, 868.0, 958.0]:
		art.line(_ph(x, 396), _ph(x, 508), INK, 1.8)
	_plate(1062, 400, 1148, 494, Color("9aa3a0"))
	art.line(_ph(1066, 412), _ph(1144, 412), CREAM, 1.4)
	for k in 5:
		art.dot(_ph(1072, 420 + k * 16), 0.7, INK)
	art.cut([_ph(1148, 412), _ph(1160, 430), _ph(1160, 474), _ph(1148, 490)], DARK, 1.2)


## Steam and sand domes, whistle, bell, stack, headlamp, handrail.
func _fittings() -> void:
	for d: Array in [[752.0, 822.0, 328.0, 396.0], [942.0, 1002.0, 334.0, 402.0]]:
		art.cut([_ph(d[0] - 6, d[3]), _ph(d[0], d[3] - 14), _ph(d[0], d[2] + 22), _ph(d[0] + 14, d[2] + 4), _ph(d[1] - 14, d[2] + 4), _ph(d[1], d[2] + 22), _ph(d[1], d[3] - 14), _ph(d[1] + 6, d[3])], IRON, 1.4)
		if d[0] < 900.0:
			art.line(_ph(d[0] + 16, d[2] + 20), _ph(d[0] + 16, d[3] - 12), SHINE, 1.6)
		art.line(_ph(d[0], d[3] - 14), _ph(d[1], d[3] - 14), INK, 1.0)
	art.text(_ph(942, 386), "6", 10, CREAM, 12.9, true)
	art.line(_ph(716, 400), _ph(716, 350), INK, 4.6)
	art.line(_ph(716, 396), _ph(716, 354), AMBER, 2.2)
	var ring := sin(art.t * 5.0) * 1.2
	art.line(_ph(882, 396), _ph(882, 352), INK, 1.6)
	var bell := _ph(882, 356)
	art.cut([bell + Vector2(-1.6 + ring, 0), bell + Vector2(1.6 + ring, 0), bell + Vector2(3.8 + ring, 7), bell + Vector2(-3.8 + ring, 7)], AMBER, 0.9)
	art.cut([_ph(1068, 402), _ph(1064, 312), _ph(1102, 312), _ph(1100, 402)], DARK, 1.4)
	art.line(_ph(1074, 322), _ph(1076, 396), SHINE, 1.4)
	_plate(1060, 306, 1106, 318, IRON, 1.0)
	_plate(1108, 352, 1146, 382, IRON, 1.4)
	art.rect(_ph(1146, 354).x, _ph(1146, 354).y, 2.4, 5.6, CREAM)
	art.line(_ph(1126, 382), _ph(1126, 402), INK, 2.4)
	art.line(_ph(760, 384), _ph(1060, 384), CREAM, 0.9)      # handrail


## Steam pipe, running board, air reservoir and the paired pumps.
func _pipework() -> void:
	art.line(_ph(770, 418), _ph(1062, 404), INK, 4.4)
	art.line(_ph(770, 417), _ph(1062, 403), SHINE, 1.6)
	_plate(690, 466, 1165, 474, DARK, 1.0)
	_plate(862, 484, 1090, 520, IRON, 1.6)
	art.line(_ph(868, 492), _ph(1084, 492), SHINE, 1.6)
	art.line(_ph(902, 484), _ph(902, 520), INK, 1.4)
	art.line(_ph(1050, 484), _ph(1050, 520), INK, 1.4)
	for x: float in [786.0, 822.0]:
		_plate(x - 13, 480, x + 13, 532, IRON, 1.4)
		art.line(_ph(x - 6, 486), _ph(x - 6, 526), SHINE, 1.0)


func _cab() -> void:
	_plate(424, 352, 612, 502, IRON)
	_plate(436, 372, 468, 498, GREEN, 1.2)
	_plate(441, 378, 463, 420, DARK, 0.8)
	_plate(474, 366, 552, 430, GREEN, 1.2)
	_plate(481, 373, 545, 423, AMBER, 1.0)
	_plate(568, 362, 606, 404, AMBER, 1.2)
	art.dot(_ph(520, 398), 3.8, INK)       # engineer
	art.dot(_ph(522, 399), 2.8, SKIN)
	art.line(_ph(500, 387), _ph(543, 387), INK, 1.8)
	art.line(_ph(506, 380), _ph(534, 380), Color("5f7f99"), 2.6)
	art.poly([_ph(490, 423), _ph(500, 413), _ph(538, 413), _ph(545, 423)], Color("5f7f99"))
	art.line(_ph(513, 372), _ph(513, 424), GREEN, 1.2)
	art.text(_ph(472, 486), "6", 14, CREAM, 17, true)
	art.cut([_ph(414, 354), _ph(426, 340), _ph(600, 332), _ph(652, 338), _ph(694, 366), _ph(690, 372), _ph(640, 352)], DARK, 1.4)
	art.line(_ph(430, 344), _ph(640, 340), SHINE, 1.0)
	for k in 4:                        # cab steps
		art.line(_ph(430, 510 + k * 14), _ph(464, 510 + k * 14), INK, 1.4)
	art.line(_ph(430, 504), _ph(428, 556), INK, 1.2)
	art.line(_ph(464, 504), _ph(464, 556), INK, 1.2)


## Three upright cylinders with their crossheads and cranks.
func _cylinders(a: float) -> void:
	_plate(558, 402, 760, 414, DARK, 1.0)
	_plate(562, 536, 734, 592, DARK, 1.4)
	for k in 3:
		var x := 592.0 + k * 65.0
		var bob := sin(a * 1.6 + k * TAU / 3.0) * 13.0
		_plate(x - 25, 414, x + 25, 456, IRON, 1.5)
		art.line(_ph(x - 13, 420), _ph(x - 13, 450), SHINE, 1.8)
		_plate(x - 28, 454, x + 28, 461, AMBER, 0.8)
		for d: float in [-19.0, 19.0]:
			art.line(_ph(x + d, 461), _ph(x + d, 540), INK, 1.8)
		var pin := _ph(x, 497 + bob)
		art.line(_ph(x, 460), pin, STEEL, 1.8)
		var crank := _ph(x + cos(a * 1.6 + k * TAU / 3.0) * 12.0, 566 + bob)
		art.line(pin, crank, INK, 4.6)
		art.line(pin, crank, STEEL, 2.6)
		art.box(pin.x - 3.6, pin.y - 1.8, 7.2, 3.6, RED, 1.0)
		art.dot(crank, 2.8, INK)
		art.dot(crank, 1.4, AMBER)
	art.line(_ph(540, 510), _ph(735, 510), SHINE, 1.3)


## Drive shaft: sleeves, universal joints, bevel gears at the axles.
func _shaft(a: float) -> void:
	art.line(_ph(175, 577), _ph(1100, 577), INK, 4.8)
	art.line(_ph(175, 576), _ph(1100, 576), STEEL, 2.4)
	for k in 26:                      # turning flats, so the shaft reads as spinning
		var x := 182.0 + k * 35.0
		var y := fposmod(a * 0.5 + k * 0.13, 1.0) * 8.0
		art.line(_ph(x, 572 + y), _ph(x + 16, 572 + y), Color("6f8f90"), 0.8)
	for x: float in [330.0, 545.0, 765.0, 878.0]:
		_plate(x - 9, 560, x + 9, 594, IRON, 1.0)
		art.dot(_ph(x, 577), 1.6, RED)
	for x in AXLES:
		_plate(x - 6, 552, x + 6, 602, RED, 1.0)
		for k in 5:
			var y := 555.0 + fposmod(a * 0.5 + k / 5.0, 1.0) * 44.0
			art.line(_ph(x - 6, y), _ph(x + 6, y), INK, 0.9)


## Pilot beam and wooden pilot.
func _pilot() -> void:
	_plate(1160, 494, 1184, 536, WOOD, 1.4)
	art.cut([_ph(1184, 540), _ph(1190, 540), _ph(1240, 600), _ph(1160, 600), _ph(1160, 540)], DARK, 1.0)
	for k in 5:
		art.line(_ph(1166 + k * 5, 543), _ph(1166 + k * 16, 598), Color("a87f4c"), 1.2)


## A flat car, from cx rightwards. load_kind: 0 empty, 1 cement in sacks,
## 2 sawn timber. sacks counts how many of the 9 are still aboard.
func car(cx: float, col: Color, load_kind: int, sacks := 9, roll := INF) -> void:
	if load_kind == 1:      # cement in sacks
		for row in 2:
			for k in 5 - row:
				if k + row * 5 >= sacks:
					continue
				var q := Vector2(cx + 7 + k * 16.4 + row * 8, -50 - row * 9)
				art.cut([q + Vector2(1, 0), q + Vector2(14, 0), q + Vector2(16, 4), q + Vector2(14, 9), q + Vector2(1, 9), q + Vector2(-1, 4)], PAPER if (k + row) % 3 else Color("d8c9a8"), 1.2)
				art.line(q + Vector2(4, 3), q + Vector2(11, 3), RED, 1.4)
	elif load_kind == 2:    # sawn timber, chained down
		for k in 5:
			var y := -44.0 - k * 4.6
			art.line(Vector2(cx + 4, y), Vector2(cx + 90, y), INK, 5.4)
			art.line(Vector2(cx + 5, y), Vector2(cx + 89, y), Color("c39a63") if k % 2 else Color("a87f4c"), 3.4)
			art.line(Vector2(cx + 14 + art.h(k + cx) * 30, y), Vector2(cx + 50 + art.h(k) * 30, y), Color("80603a"), 0.9)
			art.rect(cx + 86, y - 1.7, 3, 3.4, Color("ecd39a"))
		for k: int in [24, 68]:
			art.line(Vector2(cx + k, -66), Vector2(cx + k, -40), INK, 2.2)
	art.box(cx, -40, 94, 28, col, 3.0)
	for k in 3:
		art.line(Vector2(cx + 2, -33 + k * 7), Vector2(cx + 92, -33 + k * 7), col.darkened(0.28), 1.2)
	art.line(Vector2(cx + 2, -38), Vector2(cx + 92, -38), col.lightened(0.28), 1.6)
	for k in 6:             # stakes and their bolts
		var x := cx + 4 + k * 16.4
		art.rect(x, -41, 4, 29, col.darkened(0.4))
		art.dot(Vector2(x + 2, -35), 0.9, CREAM)
		art.dot(Vector2(x + 2, -18), 0.9, CREAM)
	for k in 3:             # grab irons
		art.line(Vector2(cx + 85, -34 + k * 6), Vector2(cx + 92, -34 + k * 6), CREAM, 1.2)
	art.rect(cx - 1, -13, 96, 4, INK)
	art.line(Vector2(cx + 28, -9), Vector2(cx + 47, -5), INK, 1.6)
	art.line(Vector2(cx + 47, -5), Vector2(cx + 66, -9), INK, 1.6)
	_truck(cx + 18, roll)
	_truck(cx + 76, roll)
	art.line(Vector2(cx + 94, -11), Vector2(cx + 104, -11), INK, 4.0)
	art.rect(cx + 97, -14, 5, 6, INK)


## One four-wheeled truck, centred on x.
func _truck(x: float, roll := INF) -> void:
	for k: float in [-9.0, 9.0]:
		art.wheel(Vector2(x + k, -3), 8, 4, art.t * 11.0 if is_inf(roll) else roll, Color("6d6155"))
	art.line(Vector2(x - 15, -4), Vector2(x + 15, -4), INK, 4.0)
	art.line(Vector2(x - 13, -4.5), Vector2(x + 13, -4.5), Color("8b7d6c"), 1.6)
	art.rect(x - 4, -10, 8, 8, INK)
	for k in 3:
		art.line(Vector2(x - 3, -9 + k * 2.4), Vector2(x + 3, -8 + k * 2.4), Color("8b7d6c"), 1.0)


## Photo pixels to drawing units. Positions below were read off a side view of
## the surviving engine (Wikimedia Commons, Hetch_Hetchy_RR_engine_9.JPG).
func _ph(x: float, y: float) -> Vector2:
	return Vector2(122.0 + (x - 1230.0) * 0.215, 5.0 + (y - 612.0) * 0.215)


func _plate(x0: float, y0: float, x1: float, y1: float, c: Color, edge := 1.8) -> void:
	var p := _ph(x0, y0)
	var q := _ph(x1, y1)
	art.box(p.x, p.y, q.x - p.x, q.y - p.y, c, edge)
