class_name MapScreen
extends StoryScreen
## The line, Sierra to San Francisco. Stretches light as their jobs are done,
## out of order, which is how it was really built.

const STOPS := [Vector2(110, 176), Vector2(330, 262), Vector2(530, 318), Vector2(740, 352), Vector2(960, 326), Vector2(1150, 372)]
const NAMES := ["High Sierra", "Mountain Tunnel", "Western Foothills", "San Joaquin Valley", "Coast Range", "Bay and Peninsula"]
const PROFILE := [[0, 150], [60, 92], [110, 170], [170, 96], [240, 226], [300, 176], [360, 262], [430, 246], [520, 330], [600, 356], [800, 362], [880, 300], [940, 236], [1000, 296], [1050, 262], [1100, 372], [1280, 384]]
const LIT := Color("6cc0cf")

var done_stops := {}                 # stop index -> true
var here := -1
var number := 0                      # which job this is, 1-6


func build() -> void:
	for b in StoryBeats.BEATS:
		if b.kind != &"job":
			continue
		if run.state.tiers.has(b.id):
			done_stops[b.stop] = true
	if run.beat().kind == &"job":
		here = run.beat().stop
		number = run.state.tiers.size() + 1
		add_button(Rect2(880, 552, 330, 80), "SEE THE ORDERS", -1, [KEY_SPACE, KEY_ENTER], 42)
	else:
		add_button(Rect2(880, 552, 330, 80), "ROLL CALL", -1, [KEY_SPACE, KEY_ENTER], 46)


func paint() -> void:
	art.sky(Color("e2cf9f"), Color("e9d9b0"), Vector2(1150, 90), 40)
	_land()
	art.rect(0, 476, 1280, 244, art.INK)
	_line()
	for i in 6:
		_stop(i)
	art.text(Vector2(420, 66), "THE LINE", 66, art.INK)
	art.para(Vector2(424, 76), "Sierra to San Francisco. Drawn for effect, not to scale.", 18, art.INK, 500)
	art.paper(Rect2(30, 502, 1220, 184))
	if here >= 0:
		var sheet := run.sheet()
		art.text(Vector2(60, 544), "JOB %d OF 6     %s     %s" % [number, sheet.place.to_upper(), sheet.date_label], 26, art.RED)
		art.headline(Vector2(60, 606), sheet.title.to_upper(), 64, art.INK, 780, false)
		art.para(Vector2(62, 618), sheet.task, 19, art.INK, 780)
	else:
		art.text(Vector2(60, 596), "THE LINE IS CONNECTED", 72, art.INK)
		var wide: bool = run.state.flags.has(&"row_expansion_secured")
		art.para(Vector2(62, 610), "You bought room for four pipes across the valley. The dashed lines are the ones still to come." if wide else "One pipe crosses the valley. The city bought no room for more.", 19, art.INK, 780)


func _land() -> void:
	for i in PROFILE.size() - 1:
		var a := Vector2(PROFILE[i][0], PROFILE[i][1])
		var b := Vector2(PROFILE[i + 1][0], PROFILE[i + 1][1])
		var c: Color = art.MID if a.x < 400 else (Color("c79a4c") if a.x < 840 else (Color("7e8f5f") if a.x < 1080 else art.WATER))
		art.poly([a, b, Vector2(b.x, 480), Vector2(a.x, 480)], c)
		if b.y > a.y + 10:
			art.poly([a, b, b.lerp(a, 0.3) + Vector2(0, 46)], c.lightened(0.28))
		else:
			for k in 6:
				var q := a.lerp(b, k / 6.0) + Vector2(0, 8)
				art.line(q, q + Vector2(-5, 26), c.darkened(0.25), 2.0)
	for i in 12:
		art.pine(16 + i * 34, 300 + (i % 3) * 40, 36, art.TEAL)
	for i in 8:
		art.line(Vector2(610 + i * 28, 400), Vector2(590 + i * 32, 476), Color("8b9a55"), 5.0)
	for i in 7:
		var bh: float = 24.0 + art.h(i) * 40
		art.rect(1206 + i * 11, 384 - bh, 10, bh, art.INK)


func _line() -> void:
	var from := Vector2(20, 176)
	for i in 6:
		var to: Vector2 = STOPS[i]
		art.line(from, to, art.INK, 15.0)
		if done_stops.has(i):
			art.line(from, to, LIT, 8.0)
			# water readiness fills the line: more of it, more water moving
			var drops := clampi(run.state.readiness / 3, 0, 8)
			for k in drops:
				art.dot(from.lerp(to, fposmod(float(k) / drops + t * 0.3, 1.0)), 3.5, art.CREAM)
			if i == 3 and here < 0 and run.state.flags.has(&"row_expansion_secured"):
				for k in 3:
					var drop := Vector2(0, 14 + k * 9)
					draw_dashed_line(from + drop, to + drop, art.INK, 3.0, 9.0)
		else:
			draw_dashed_line(from, to, art.PAPER, 3.0, 9.0)
		from = to
	if done_stops.size() == 6:
		art.line(from, Vector2(1210, 384), art.INK, 15.0)
		art.line(from, Vector2(1210, 384), LIT, 8.0)


func _stop(i: int) -> void:
	var s: Vector2 = STOPS[i]
	var lit := done_stops.has(i)
	var r := 27.0 + (3.0 * sin(t * 4.0) if i == here else 0.0)
	art.dot(s, r + 5, art.INK)
	art.dot(s, r, LIT if lit else (art.AMBER if i == here else art.PAPER))
	if lit:
		art.line(s + Vector2(-11, 0), s + Vector2(-3, 9), art.INK, 6.0)
		art.line(s + Vector2(-3, 9), s + Vector2(12, -10), art.INK, 6.0)
	elif i == here:
		art.text(s + Vector2(-30, 14), str(number), 40, art.INK, 60, true)
	var label: String = NAMES[i].to_upper()
	var w: float = art.display.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 18
	var x := clampf(s.x - w * 0.5, 6, 1274 - w)
	art.rect(x, s.y + 36, w, 29, art.INK)
	art.text(Vector2(x, s.y + 58), label, 22, art.PAPER, w, true)
