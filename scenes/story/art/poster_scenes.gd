class_name PosterScenes
extends RefCounted
## Full-screen moving pictures, 1280x720. Reach it as Poster.scenes.
## Most keep their subject on the right, clear of a card laid over the left.

const IDS: Array[StringName] = [
	&"title", &"sierra", &"headings", &"foothills", &"valley", &"coast",
	&"bay", &"memorial", &"vote", &"finale", &"idle",
]
const INK := Poster.INK
const PAPER := Poster.PAPER
const RED := Poster.RED
const AMBER := Poster.AMBER
const CREAM := Poster.CREAM
const DEEP := Poster.DEEP
const TEAL := Poster.TEAL
const MID := Poster.MID
const PALE := Poster.PALE
const SHIRTS := Poster.SHIRTS
const WOOD := Color("8a5a2c")
const PIPE := Color("7b8f94")
const PIPE_LIT := Color("c3d0cc")
const PIPE_SHADE := Color("5f7478")
const NIGHT := Color("0d1113")
## Coats for people who are not the crew.
const COATS: Array[Color] = [INK, RED, MID, WOOD]
const GRADE := 0.13               # slope of the Sierra track, radians
const SEA := 372.0                # water line of the bay

var _poster: WeakRef          # weak, or Poster and this would keep each other alive
var art: Poster:
	get: return _poster.get_ref()


func _init(poster: Poster) -> void:
	_poster = weakref(poster)


## Draws one scene, shifted by Poster.off, and leaves the canvas at home().
func draw(id: StringName) -> void:
	art.home()
	match id:
		&"title": _title()
		&"sierra": _sierra()
		&"headings": _headings()
		&"foothills": _foothills()
		&"valley": _valley()
		&"coast": _coast()
		&"bay": _bay()
		&"memorial": _memorial()
		&"vote": _vote()
		&"finale": _finale()
		&"idle": _idle()
		_: push_error("Poster has no scene '%s'" % id)


func _title() -> void:
	art.sky(Color("e9b765"), Color("f1cf8c"), Vector2(640, 330), 104)
	art.ridge(420, 220, 118, 4.0, PALE, Color("a9b9a5"))
	art.ridge(490, 170, 92, 12.0, MID, Color("7e9a8f"))
	art.ridge(570, 120, 104, 23.0, TEAL, Color("4f7371"))
	_trestle(556, -20, 1300)
	var e := fposmod(art.t * 34.0 + 760.0, 1900.0)
	art.smoke(Vector2(e + 112, 458), Vector2(-420, -128))
	art.trains.train(Vector2(e, 548), 0, 1.25, 6)
	for i in 24:
		art.pine(i * 58.0 + art.h(i) * 30.0, 728, 60 + art.h(i + 4.0) * 70.0)


func _sierra() -> void:
	art.sky(Color("a9c0b8"), Color("bccdc1"), Vector2(250, 190), 62)
	art.ridge(400, 300, 150, 31.0, PALE, CREAM)
	art.ridge(500, 210, 120, 44.0, MID, Color("9db3a8"))
	var slope := tan(GRADE)
	# granite wall and the grade cut into it
	art.poly([Vector2(0, 640), Vector2(1280, 640 - 1280 * slope), Vector2(1280, 720), Vector2(0, 720)], Color("8b7d6c"))
	for i in 46:
		var x := i * 29.0
		var y := 640 - x * slope
		art.poly([Vector2(x, y + 8), Vector2(x + 30, y + 4), Vector2(x + 12, y + 60 + art.h(i) * 60)], Color("6d6155") if i % 2 else Color("a39482"))
		art.line(Vector2(x, y - 1), Vector2(x + 13, y - 3), Color("5b4128"), 8.0)
	art.line(Vector2(0, 634), Vector2(1280, 634 - 1280 * slope), INK, 5.0)
	for i in 9:
		art.pine(60 + i * 150.0, 650 - (60 + i * 150.0) * slope - 4, 110 + art.h(i) * 80, TEAL)
	var bob := sin(art.t * 20.0) * 0.8
	var p := Vector2(850, 634 - 850 * slope + bob)
	art.smoke(p + Vector2(124, -120), Vector2(-430, -100), 1.15, Color("f3ead6"))
	art.trains.train(p + Vector2(0, -1.5), -GRADE, 1.5, 5, true)
	_snow(60, 60.0, 40.0, 2.5, CREAM)


func _headings() -> void:
	# cross-section diagram: one bore attacked from many faces
	art.sky(Color("e2c27e"), Color("ecd39a"), Vector2(980, 160), 60)
	art.ridge(330, 190, 130, 9.0, Color("8b7d6c"), Color("b3a48d"))
	for k in 9:
		var pts := PackedVector2Array()
		for i in 34:
			pts.append(Vector2(i * 40.0, 380 + k * 40 + sin(i * 0.4 + k) * 13.0))
		art.ci.draw_polyline(pts, Color("4c433b") if k % 2 else Color("6d6155"), 5.0)
	var y := 520.0
	art.line(Vector2(0, y), Vector2(1280, y), Color("a39482"), 3.0)
	var face := 0
	for s in 7:
		var x := 620.0 + s * 108.0 - 24.0
		var grow := 30.0 + 9.0 * sin(art.t * 0.8 + s)
		art.rect(x - grow, y - 22, grow * 2, 44, INK)
		for d: float in [-1.0, 1.0]:
			if face < 12:
				face += 1
				var q := Vector2(x + d * grow, y)
				art.dot(q, 13 + sin(art.t * 7.0 + face) * 2.0, AMBER)
				art.dot(q, 7, CREAM)
	art.text(Vector2(620, 640), "TWELVE WORKING FACES  -  DIAGRAM, NOT TO SCALE", 24, CREAM)


func _foothills() -> void:
	art.sky(Color("d98a4a"), Color("e39c5b"), Vector2(1010, 250), 84)
	_far_ridge()
	art.hills(400, 34, 170, 0.6, Color("b98645"), Color("8f6330"))
	art.hills(470, 38, 120, 2.0, Color("9a6b38"), Color("70491f"))
	_foothill()
	art.oak(480, 560, 120)
	art.oak(1200, 520, 150)
	_portal()
	_chalkboard()
	for i in 3:
		art.people.man(Vector2(700 - i * 56, 636), 1.0, SHIRTS[i], 1 if i else 4, 1.15)


## Timbered tunnel mouth, dust drifting out, and the track.
func _portal() -> void:
	art.rect(752, 410, 208, 220, Color("9b7447"))
	art.ci.draw_rect(Rect2(752, 410, 208, 220), INK, false, 6.0)
	art.rect(782, 444, 148, 190, INK)
	art.rect(740, 396, 232, 26, Color("b98a55"))
	art.ci.draw_rect(Rect2(740, 396, 232, 26), INK, false, 5.0)
	for k in 4:
		var u := fposmod(art.t * 0.12 + k * 0.25, 1.0)
		art.dot(Vector2(856, 540 + 18 * u), 2 + u * 6, AMBER)
	art.rect(0, 628, 1280, 92, Color("5b4128"))
	art.line(Vector2(0, 640), Vector2(1280, 640), Color("a3a3a0"), 4.0)


## The month's footage, climbing to the record.
func _chalkboard() -> void:
	art.line(Vector2(1010, 640), Vector2(1010, 470), INK, 8.0)
	art.line(Vector2(1160, 640), Vector2(1160, 470), INK, 8.0)
	art.rect(985, 448, 200, 128, Color("9b7447"))
	art.rect(994, 457, 182, 110, DEEP)
	art.text(Vector2(994, 490), "THIS MONTH", 26, PAPER, 182, true)
	art.text(Vector2(994, 552), "%d FT" % mini(803, 640 + int(fposmod(art.t * 22.0, 230.0))), 58, AMBER, 182, true)


func _valley() -> void:
	art.sky(Color("ecc67b"), Color("f3d796"), Vector2(860, 250), 78)
	art.ridge(345, 60, 110, 8.0, PALE, Color("a9b9a5"))
	var hz := 345.0
	art.rect(0, hz, 1280, 375, Color("c79a4c"))
	for i in range(-16, 17):
		var c := Color("b08139") if i % 2 else Color("8b9a55")
		art.poly([Vector2(860 + i * 10, hz), Vector2(860 + (i + 1) * 10, hz), Vector2(860 + (i + 1) * 170, 720), Vector2(860 + i * 170, 720)], c)
	# the hundred-foot strip, staked wide
	art.poly([Vector2(852, hz), Vector2(868, hz), Vector2(1290, 720), Vector2(520, 720)], Color("8a6238"))
	for k in 7:
		var u := pow((k + 1) / 7.0, 2.0)
		for x: float in [lerpf(852, 520, u), lerpf(868, 1290, u)]:
			var y := lerpf(hz, 720, u)
			art.line(Vector2(x, y), Vector2(x, y - 10 - 50 * u), INK, 2 + 4 * u)
			art.poly([Vector2(x, y - 10 - 50 * u), Vector2(x + 6 + 24 * u, y - 7 - 42 * u), Vector2(x, y - 5 - 34 * u)], RED)
	# pipeline running to the horizon
	art.poly([Vector2(857, hz), Vector2(860, hz), Vector2(805, 720), Vector2(640, 720)], INK)
	art.poly([Vector2(857.5, hz), Vector2(859.5, hz), Vector2(792, 720), Vector2(654, 720)], PIPE)
	art.poly([Vector2(858, hz), Vector2(858.6, hz), Vector2(718, 720), Vector2(680, 720)], PIPE_LIT)
	for k in 8:
		var u := pow((k + 1) / 8.5, 2.0)
		art.line(Vector2(lerpf(857, 640, u), lerpf(hz, 720, u)), Vector2(lerpf(860, 805, u), lerpf(hz, 720, u)), INK, 1 + 5 * u)
	_hoist()
	art.people.man(Vector2(890, 660), 1.0, SHIRTS[0], 3, 1.2)
	art.people.man(Vector2(1175, 660), -1.0, SHIRTS[1], 3, 1.2)
	art.people.man(Vector2(840, 540), -1.0, SHIRTS[2], 2, 0.7)
	for i in 9:       # sparks at the joint
		var a := art.h(i + floorf(art.t * 14.0)) * TAU
		art.line(Vector2(800, 548), Vector2(800, 548) + Vector2.from_angle(a) * (10 + art.h(i) * 18), CREAM, 2.0)


## Tripod hoist with the next pipe section on it.
func _hoist() -> void:
	var top := Vector2(1030, 330)
	for q: Vector2 in [Vector2(930, 640), Vector2(1140, 640), Vector2(1050, 600)]:
		art.line(top, q, INK, 11.0)
		art.line(top.lerp(q, 0.05), q, Color("9b7447"), 5.0)
		for k in 3:
			var u := top.lerp(q, 0.3 + k * 0.25)
			art.line(u - Vector2(5, 0), u + Vector2(5, 0), INK, 2.5)
	art.wheel(top + Vector2(0, 14), 14, 6, art.t * 0.6, RED)
	var sway := sin(art.t * 1.1) * 0.05
	var hang := top + Vector2(sway * 160, 150)
	art.line(top, hang, INK, 4.0)
	art.at(hang, sway)
	art.rect(-88, 0, 176, 58, INK)
	art.rect(-82, 6, 164, 46, PIPE)
	art.rect(-82, 12, 164, 8, PIPE_LIT)
	art.rect(-82, 42, 164, 10, PIPE_SHADE)
	for x: float in [-88.0, 76.0]:
		art.box(x, -3, 12, 64, PIPE_SHADE, 2.5)
		for k in 5:
			art.dot(Vector2(x + 6, 4 + k * 12), 1.8, CREAM)
	for k in 14:
		art.dot(Vector2(-65 + k * 10, 27), 1.4, INK)
	for x: float in [-44.0, 44.0]:
		art.line(Vector2(x, -1), Vector2(x, 59), Color("b98a55"), 5.0)
		art.line(Vector2(x, 0), Vector2(0, -44), INK, 3.0)
	art.home()


func _coast() -> void:
	art.rect(0, 0, 1280, 720, Color("3a322a"))
	var c := Vector2(860, 380)
	var squeeze := 0.5 + 0.5 * sin(art.t * 0.9)
	# ground wrapped around the bore, crowding inward
	for k in range(13, 0, -1):
		var pts := PackedVector2Array()
		for i in 49:
			var a := i * TAU / 48.0
			var rr := 150.0 + k * 48.0 - squeeze * 10.0 + 13.0 * sin(a * 3.0 + k * 1.3) + 9.0 * sin(a * 7.0 + k)
			pts.append(c + Vector2.from_angle(a) * Vector2(rr * 1.15, rr))
		art.ci.draw_colored_polygon(pts.slice(0, 48), [TEAL, Color("4a3a2b"), Color("6b4a2b")][k % 3])
		if k % 3 == 1:
			art.ci.draw_polyline(pts, Color("a5703c"), 4.0)
	for i in 8:
		var a := i * TAU / 8.0 + 0.39
		var d := Vector2.from_angle(a)
		var q := c + d * (258.0 - squeeze * 16.0)
		art.poly([q, q + d * 42 + d.orthogonal() * 20, q + d * 42 - d.orthogonal() * 20], RED)
		art.line(q + d * 40, q + d * 78, RED, 15.0)
	art.dot(c, 206, INK)
	art.dot(c, 198, Color("b8ad98"))
	for i in 40:
		var a := i * TAU / 40.0
		art.line(c + Vector2.from_angle(a) * 178, c + Vector2.from_angle(a + 0.07) * 196, Color("8b7d6c"), 3.0)
	art.dot(c, 172, INK)
	art.dot(c + Vector2(0, -20), 118 + sin(art.t * 8.0) * 2.0, Color("4a3a2b"))
	art.dot(c + Vector2(0, -40), 60, Color("7a5128"))
	art.rect(c.x - 128, c.y + 104, 256, 9, Color("6e5337"))
	art.line(c + Vector2(0, -170), c + Vector2(0, -112), Color("8b9298"), 3.0)
	art.rect(c.x - 8, c.y - 112, 16, 22, CREAM)
	for i in 3:
		art.people.man(c + Vector2(-70 + i * 66, 104), [1.0, -1.0, 1.0][i], SHIRTS[i], [2, 3, 0][i], 1.25)


func _bay() -> void:
	art.sky(Color("d9b98a"), Color("e5c99c"), Vector2(1080, 210), 66)
	art.hills(330, 26, 150, 1.0, Color("7e9a8f"), Color("5d7c78"))
	art.hills(352, 14, 90, 3.0, Color("5d7c78"), Color("41666d"))
	art.rect(0, SEA, 1280, 348, Color("3f7180"))
	for k in 5:
		art.rect(0, SEA + 60 + k * 58, 1280, 58, Color("3f7180").darkened(0.12 * (k + 1)))
	for i in 34:
		var x := fposmod(art.h(i) * 1280 + art.t * 14.0, 1330.0) - 40
		var y := SEA + 8 + art.h(i + 50.0) * 46
		art.line(Vector2(x, y), Vector2(x + 34, y), Color("9fc0bd"), 3.0)
	# bay floor and the joined line
	art.hills(640, 9, 100, 0.0, Color("4a3a2b"), Color("6b4a2b"))
	for i in 9:
		var x := i * 92.0 - 30
		art.rect(x, 606, 90, 40, INK)
		art.rect(x + 3, 610, 84, 32, PIPE)
		art.rect(x + 3, 614, 84, 6, PIPE_LIT)
		art.rect(x + 80, 602, 14, 48, INK)
	var bob := sin(art.t * 1.2) * 4.0
	barge(Vector2(900, SEA + bob), sin(art.t * 1.2 + 0.6) * 0.008)
	art.smoke(Vector2(1048, 228 + bob), Vector2(170, -90), 0.6)
	_pipe_on_the_hook(bob)
	art.people.man(Vector2(770, SEA - 34 + bob), 1.0, SHIRTS[1], 3)
	art.people.man(Vector2(955, SEA - 34 + bob), -1.0, SHIRTS[2], 4)
	for i in 4:       # gulls
		var g := Vector2(fposmod(art.t * 26.0 + i * 330.0, 1400.0) - 60, 120 + 46 * art.h(i))
		var f := sin(art.t * 5.0 + i) * 9.0
		art.ci.draw_polyline(PackedVector2Array([g + Vector2(-17, -f), g, g + Vector2(17, -f)]), INK, 3.0)


## The derrick barge. at is its waterline, amidships.
func barge(at: Vector2, tilt: float) -> void:
	art.at(at, tilt)
	_hull()
	_deckhouse()
	_winch()
	_boom()
	art.home()


func _hull() -> void:
	art.cut([Vector2(-170, -34), Vector2(210, -34), Vector2(190, 26), Vector2(-150, 26)], Color("3a2c22"), 2.5)
	for k in 3:
		art.line(Vector2(-160 + k * 6, -8 + k * 11), Vector2(200 - k * 6, -8 + k * 11), INK, 2.0)
	for k in 13:
		var x := -152.0 + k * 27.0
		art.line(Vector2(x, -14), Vector2(x, 22), INK, 2.0)
		art.dot(Vector2(x + 5, -9), 1.4, PALE)
		art.dot(Vector2(x + 5, 13), 1.4, PALE)
	art.rect(-166, -31, 372, 12, RED)
	art.line(Vector2(-166, -29), Vector2(206, -29), RED.lightened(0.3), 2.0)
	for k in 6:         # rope fenders
		var x := -132.0 + k * 58.0
		art.line(Vector2(x, -26), Vector2(x, -12), CREAM, 1.6)
		art.cut([Vector2(x - 5, -12), Vector2(x + 5, -12), Vector2(x + 6, 6), Vector2(x - 6, 6)], Color("b98a55"), 1.4)
		for q in 3:
			art.line(Vector2(x - 5, -7 + q * 5), Vector2(x + 5, -10 + q * 5), PosterPeople.LEATHER, 1.4)
	for x: float in [-150.0, 192.0]:       # mooring bitts
		art.box(x, -43, 6, 10, INK, 1.0)
		art.box(x - 3, -46, 12, 4, WOOD, 1.5)


func _deckhouse() -> void:
	art.box(90, -92, 84, 60, WOOD, 4.0)
	for k in 8:
		art.line(Vector2(99 + k * 10, -90), Vector2(99 + k * 10, -34), WOOD.darkened(0.3), 1.6)
	art.cut([Vector2(82, -92), Vector2(88, -100), Vector2(176, -100), Vector2(182, -92)], Color("3a2c22"), 2.0)
	art.box(100, -80, 24, 20, AMBER, 3.0)
	art.line(Vector2(112, -80), Vector2(112, -60), INK, 2.0)
	art.line(Vector2(100, -70), Vector2(124, -70), INK, 2.0)
	art.box(136, -80, 24, 47, WOOD.darkened(0.35), 3.0)
	art.dot(Vector2(155, -56), 2.0, AMBER)
	art.ci.draw_arc(Vector2(80, -62), 9, 0, TAU, 20, INK, 7.0)
	art.ci.draw_arc(Vector2(80, -62), 9, 0, TAU, 20, CREAM, 3.5)
	art.box(139, -142, 16, 42, Color("34474a"), 3.0)
	art.rect(140, -132, 14, 5, RED)
	art.box(136, -147, 22, 6, INK, 1.0)
	art.line(Vector2(144, -124), Vector2(144, -102), PALE, 2.0)


func _winch() -> void:
	art.box(38, -48, 38, 14, Color("34474a"), 2.5)
	art.wheel(Vector2(50, -52), 13, 8, art.t * 1.2, RED)
	art.dot(Vector2(68, -50), 8, INK)
	for k in 3:
		art.line(Vector2(62 + k * 4, -56), Vector2(62 + k * 4, -44), Color("b98a55"), 1.8)


## Mast and lattice boom.
func _boom() -> void:
	art.line(Vector2(20, -34), Vector2(20, -230), INK, 12.0)
	art.line(Vector2(18, -36), Vector2(18, -228), WOOD, 4.0)
	for k in 4:
		art.line(Vector2(13, -70 - k * 44), Vector2(27, -70 - k * 44), PALE, 3.0)
	var b0 := Vector2(20, -50)
	var b1 := Vector2(-80, -238)
	var bn := (b1 - b0).orthogonal().normalized() * 7.0
	for k in 12:
		var u := b0.lerp(b1, k / 12.0)
		var v := b0.lerp(b1, (k + 1) / 12.0)
		art.line(u + bn * (1 if k % 2 else -1), v - bn * (1 if k % 2 else -1), INK, 2.4)
	art.line(b0 + bn, b1 + bn * 0.5, INK, 4.5)
	art.line(b0 - bn, b1 - bn * 0.5, INK, 4.5)
	art.line(Vector2(20, -230), b1, INK, 3.0)
	art.line(Vector2(20, -230), Vector2(150, -100), INK, 3.0)
	art.line(b0 + Vector2(30, -2), b1, INK, 1.6)
	art.wheel(b1, 9, 5, art.t, AMBER)


## The next length of pipe going down to the line.
func _pipe_on_the_hook(bob: float) -> void:
	var dep := 470.0 + 60.0 * (0.5 + 0.5 * sin(art.t * 0.5))
	art.line(Vector2(820, 134 + bob), Vector2(820, dep), INK, 3.0)
	art.box(812, dep - 24, 16, 20, RED, 2.5)
	art.dot(Vector2(820, dep - 14), 4, INK)
	art.line(Vector2(820, dep), Vector2(785, dep + 26), INK, 3.0)
	art.line(Vector2(820, dep), Vector2(855, dep + 26), INK, 3.0)
	art.rect(772, dep + 26, 96, 42, INK)
	art.rect(776, dep + 30, 88, 34, PIPE)
	art.rect(776, dep + 34, 88, 6, PIPE_LIT)
	for x: int in [776, 858]:
		art.box(x - 3, dep + 24, 11, 46, PIPE_SHADE, 2.0)
		for k in 4:
			art.dot(Vector2(x + 2.5, dep + 31 + k * 11), 1.5, CREAM)


## Mitchell Shaft: still and dark, one lamp left burning.
func _memorial() -> void:
	art.rect(0, 0, 1280, 720, Color("2a2f34"))
	for k in 5:
		art.rect(0, 250 + k * 50, 1280, 50, Color("2a2f34").lerp(Color("a6532e"), (k + 1) * 0.15))
	art.hills(520, 24, 190, 0.8, Color("1d2326"), Color("141a1c"))
	art.rect(0, 600, 1280, 120, Color("12171a"))
	# headframe, still
	var x := 900.0
	for d: float in [-1.0, 1.0]:
		art.line(Vector2(x + d * 74, 606), Vector2(x + d * 26, 230), NIGHT, 12.0)
	art.line(Vector2(x + 26, 236), Vector2(x + 190, 606), NIGHT, 10.0)
	for k in 5:
		var y := 290.0 + k * 68
		var w := lerpf(32, 70, k / 4.6)
		art.line(Vector2(x - w, y), Vector2(x + w, y), NIGHT, 7.0)
		art.line(Vector2(x - w, y), Vector2(x + w + 8, y + 68), NIGHT, 4.0)
	art.ci.draw_arc(Vector2(x, 218), 28, 0, TAU, 40, NIGHT, 8.0)
	art.rect(1010, 530, 170, 76, NIGHT)
	art.poly([Vector2(1000, 532), Vector2(1095, 492), Vector2(1190, 532)], NIGHT)
	# one lamp left burning
	art.dot(Vector2(x, 560), 34 + sin(art.t * 1.5) * 2.0, Color("a6532e", 0.35))
	art.rect(x - 7, 548, 14, 20, Color("f0c98a"))


func _vote() -> void:
	art.sky(Color("a9c0b8"), Color("b9ccc1"), Vector2(1100, 170), 0)
	# invented street, stepping uphill
	for i in 11:
		var x := 560.0 + i * 68.0
		var top := 420.0 - i * 17.0 - art.h(i) * 46
		art.rect(x, top, 66, 720 - top, [Color("b98a55"), Color("c9bda6"), WOOD, PALE][i % 4])
		art.poly([Vector2(x - 3, top), Vector2(x + 33, top - 34), Vector2(x + 69, top)], INK if i % 2 else RED)
		for r in 3:
			for q in 2:
				art.rect(x + 10 + q * 28, top + 22 + r * 44, 17, 26, INK if (i + r + q) % 4 else AMBER)
	art.rect(0, 640, 1280, 80, INK)
	art.rect(700, 250, 470, 376, INK)
	art.rect(710, 260, 450, 356, CREAM)
	art.ci.draw_rect(Rect2(720, 270, 430, 336), RED, false, 4.0)
	art.text(Vector2(710, 335), "MAY 3, 1932", 52, INK, 450, true)
	art.text(Vector2(710, 446), "VOTE YES", 124, RED, 450, true)
	art.text(Vector2(710, 508), "FINISH THE TUNNEL", 50, INK, 450, true)
	art.text(Vector2(710, 576), "$6,500,000", 62, TEAL, 450, true)
	for i in 6:
		art.people.man(Vector2(640 + i * 112, 700), 1.0 if i % 2 else -1.0, COATS[i % 4], 1 if i % 3 == 0 else 0, 1.0)


## Water arriving, and the people who came to see it. Deliberately no temple,
## canopy or other building: what stood at Pulgas in 1934 is an open question.
func _finale() -> void:
	art.sky(Color("e9b765"), Color("f4d798"), Vector2(860, 300), 96)
	art.ridge(390, 110, 120, 15.0, PALE, Color("a9b9a5"))
	art.hills(420, 26, 160, 1.4, Color("7e9a5f"), Color("5d7a45"))
	art.hills(470, 16, 210, 0.2, Color("5d7a45"), Color("44602f"))
	# the water, coming on
	art.poly([Vector2(840, 452), Vector2(880, 452), Vector2(1270, 720), Vector2(470, 720)], INK)
	art.poly([Vector2(844, 452), Vector2(876, 452), Vector2(1240, 720), Vector2(500, 720)], Color("4f9fb0"))
	for i in 38:
		var u := fposmod(art.h(i) + art.t * 0.22, 1.0)
		var uu := u * u
		var x := lerpf(860, lerpf(520, 1220, art.h(i + 7.0)), uu)
		var y := lerpf(452, 720, uu)
		art.line(Vector2(x, y), Vector2(lerpf(x, 860, -0.05), y + 8 + 26 * uu), CREAM, 1 + 6 * uu)
	for i in 15:
		var left := i % 2 == 0
		var u := 0.35 + 0.65 * (i / 15.0)
		var x := lerpf(840, 480, u * u) - 40 * u - art.h(i) * 60 if left else lerpf(880, 1260, u * u) + 40 * u
		art.people.man(Vector2(x, lerpf(452, 716, u * u)), 1.0 if left else -1.0, COATS[i % 4], 4 if i % 3 else 0, 0.35 + 0.75 * u * u)


## Closed for the winter: also the "work stops" picture.
func _idle() -> void:
	art.rect(0, 0, 1280, 720, Color("26343a"))
	art.ridge(400, 210, 130, 6.0, Color("33474d"), Color("7d9392"))
	art.ridge(500, 120, 100, 17.0, Color("1d2b30"), Color("33474d"))
	art.rect(0, 560, 1280, 160, Color("b9c4bd"))
	for i in 20:
		art.line(Vector2(i * 66, 590 + art.h(i) * 100), Vector2(i * 66 + 44, 588 + art.h(i) * 100), Color("8fa09c"), 3.0)
	for i in 3:
		var x := 170.0 + i * 340
		art.rect(x, 470, 210, 100, Color("3a2f27"))
		art.poly([Vector2(x - 16, 474), Vector2(x + 105, 402), Vector2(x + 226, 474)], INK)
		art.poly([Vector2(x - 16, 466), Vector2(x + 105, 394), Vector2(x + 226, 466), Vector2(x + 105, 412)], Color("d6ddd5"))
		art.rect(x + 28, 500, 34, 32, Color("15191b"))
		art.rect(x + 132, 500, 38, 70, Color("15191b"))
	for i in 7:
		art.pine(40 + i * 200, 610, 130 + art.h(i) * 60, Color("15262b"))
	_snow(90, 30.0, 30.0, 2.6, Color("dfe5de"))


# ------------------------------------------------------------------ shared pieces

## A timber railway trestle with its deck at y = deck.
func _trestle(deck: float, x0: float, x1: float) -> void:
	var x := x0
	while x < x1:
		art.line(Vector2(x, deck), Vector2(x - 13, 720), INK, 6.0)
		art.line(Vector2(x + 10, deck), Vector2(x + 23, 720), INK, 6.0)
		for k in 4:
			art.line(Vector2(x - 12, deck + 40 + k * 44), Vector2(x + 24, deck + 40 + k * 44), INK, 4.0)
			art.line(Vector2(x + 14, deck + 40 + k * 44), Vector2(x + 58, deck + 84 + k * 44), INK, 2.5)
		x += 66.0
	art.rect(x0 - 30, deck - 6, x1 - x0 + 30, 13, INK)


## Snow blown leftwards. wind and fall are speeds; no two flakes fall alike.
func _snow(flakes: int, wind: float, fall: float, r: float, c: Color) -> void:
	for i in flakes:
		art.dot(Vector2(fposmod(art.h(i) * 1280 - art.t * wind, 1280), fposmod(art.h(i + 90.0) * 720 + art.t * (fall + art.h(i) * 40), 720)), r, c)


## The ridge behind the portal mountain, further off and paler.
func _far_ridge() -> void:
	var back := [Vector2(330, 470), Vector2(430, 392), Vector2(520, 352), Vector2(600, 300), Vector2(690, 350), Vector2(1000, 372), Vector2(1100, 350), Vector2(1190, 384), Vector2(1280, 360)]
	for i in back.size() - 1:
		var u: Vector2 = back[i]
		var v: Vector2 = back[i + 1]
		art.poly([u, v, Vector2(v.x, 640), Vector2(u.x, 640)], Color("a8713a"))
		if v.y > u.y:
			art.poly([u, v, Vector2(v.x - 14, v.y + 44), Vector2(u.x + 12, u.y + 62)], Color("d09a56"))
		else:
			for k in 5:
				var q := u.lerp(v, (k + 0.7) / 5.5) + Vector2(0, 8)
				art.line(q, q + Vector2(-6, 18 + k * 5), Color("855427"), 2.0)


## The portal mountain: faceted, lit from the sun on its right.
func _foothill() -> void:
	var top := Vector2(796, 200)
	var a := Vector2(738, 276)
	var b := Vector2(652, 342)
	var c := Vector2(604, 446)
	var d := Vector2(540, 660)
	var e := Vector2(866, 268)
	var f := Vector2(934, 330)
	var g := Vector2(1044, 376)
	var hh := Vector2(1112, 474)
	var i2 := Vector2(1172, 660)
	var m := Vector2(812, 292)
	var n := Vector2(780, 372)
	var o := Vector2(740, 470)
	var q2 := Vector2(966, 440)
	art.poly([top, e, f, g, hh, i2, d, c, b, a], Color("5a3b21"))
	# shadow side
	art.poly([top, m, a], Color("6b4a2b"))
	art.poly([a, m, n, b], Color("543619"))
	art.poly([b, n, o], Color("6b4a2b"))
	art.poly([b, o, c], Color("4a3018"))
	art.poly([c, o, Vector2(752, 660), d], Color("5f4025"))
	# sunlit side
	art.poly([top, e, m], Color("e0ab66"))
	art.poly([e, f, m], Color("c98d4c"))
	art.poly([f, n, m], Color("a5703c"))
	art.poly([f, q2, n], Color("bd8145"))
	art.poly([f, g, q2], Color("d9a05b"))
	art.poly([g, hh, q2], Color("b0773f"))
	art.poly([hh, i2, Vector2(960, 660), q2], Color("97632f"))
	for k in 9:     # woodcut strokes down the shaded faces
		var u := a.lerp(c, (k + 0.5) / 9.0) + Vector2(12, 10)
		art.line(u, u + Vector2(-5, 24 + art.h(k) * 22), Color("35210f"), 2.5)
	for k in 6:
		var u := e.lerp(g, (k + 0.6) / 6.5) + Vector2(-3, 10)
		art.line(u, u + Vector2(-9, 18 + art.h(k) * 14), Color("8f5c2c"), 2.0)
	# bedded rock on both sides of the door
	for k in 5:
		var y := 486.0 + k * 31.0
		var l := lerpf(c.x, d.x, (y - c.y) / (d.y - c.y)) + 8.0
		var r := lerpf(hh.x, i2.x, (y - hh.y) / (i2.y - hh.y)) - 8.0
		var lp := PackedVector2Array()
		var rp := PackedVector2Array()
		for j in 7:
			lp.append(Vector2(lerpf(l, 750, j / 6.0), y - j * 3 + sin(j * 1.9 + k) * 5))
			rp.append(Vector2(lerpf(962, r, j / 6.0), y - 18 + j * 3 + sin(j * 1.7 + k) * 5))
		art.ci.draw_polyline(lp, Color("35210f") if k % 2 else Color("8a5f36"), 4.0)
		art.ci.draw_polyline(rp, Color("6b431f") if k % 2 else Color("d9a05b"), 4.0)
	# loose stone fallen either side
	for k in 26:
		var left := k % 2 == 0
		var u := art.h(k + 3.0)
		var x := 742.0 - u * 150.0 if left else 972.0 + u * 190.0
		var z := (6.0 + art.h(k + 40.0) * 13.0) * (1.15 - u * 0.5)
		var y := 630.0 - (1.0 - u) * 34.0 * art.h(k + 11.0)
		art.cut([Vector2(x - z, y), Vector2(x - z * 0.6, y - z * 0.9), Vector2(x + z * 0.3, y - z * 1.1), Vector2(x + z, y - z * 0.3), Vector2(x + z * 0.8, y)], Color("7a5128") if left else Color("b0773f"), 1.4)
		art.poly([Vector2(x - z * 0.1, y - z * 0.9), Vector2(x + z * 0.3, y - z), Vector2(x + z * 0.9, y - z * 0.3), Vector2(x + z * 0.2, y - z * 0.4)], Color("b98645") if left else Color("e0ab66"))
