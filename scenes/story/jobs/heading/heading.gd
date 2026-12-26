class_name HeadingJob
extends JobScreen
## Job 2, The Heading: reads the keys, shows the heading and the shift card,
## and makes the noise. The rules are HeadingRun; the rock is HeadingWorld.

const CLOSING := 2.4                 # seconds the whistle hangs in the air
const RED := Poster.RED
const INK := Poster.INK
const PAPER := Poster.PAPER
const OCHRE := Color("8a5a14")
const WARN := Color("d0673d")
const POWDER_NAME: Array[String] = ["LIGHT", "MEDIUM", "HEAVY"]
const HELPS: Array[String] = ["cooler bit", "fast sets", "fast shovel"]

var rules: HeadingRun
var world: HeadingWorld
var driver: RefCounted               # set by tools to play by itself; has think()
var painted := 0
var _view := SubViewport.new()
var _sheet := TextureRect.new()
var _words: Array[Dictionary] = []   # {x, y, text, tone, left}
var _closing := 0.0


func build() -> void:
	rules = HeadingRun.new(cfg)
	rules.called.connect(_on_called)
	rules.marked.connect(_on_marked)
	rules.happened.connect(_on_happened)
	world = HeadingWorld.new()
	world.rules = rules
	_view.own_world_3d = false
	_view.world_2d = World2D.new()
	_view.size_2d_override = Vector2i(1280, 720)
	_view.size_2d_override_stretch = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.add_child(world)
	add_child(_view)
	_fit_view()
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://scenes/story/jobs/heading/ink.gdshader")
	_sheet.texture = _view.get_texture()
	_sheet.material = ink
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.show_behind_parent = true
	add_child(_sheet)
	_make_sounds()
	sounds.play(&"shift_whistle")
	say(HeadingRun.DUTCH, "Spread your holes, and keep off the jagged seams.", 4.0)


## The heading is drawn at the window's own size, so it stays sharp.
func _fit_view() -> void:
	var s := clampf(get_viewport().get_final_transform().get_scale().x, 1.0, 3.0)
	var want := Vector2i(roundi(1280 * s), roundi(720 * s))
	if _view.size != want:
		_view.size = want


func _process(dt: float) -> void:
	super(dt)
	if rules.over:
		_closing += dt
		if _closing >= CLOSING:
			finish_with(rules.result(cfg.minigame_id))
			return                          # the page may be gone by now
	var left := minf(dt, 0.25)          # small steps, however slow the machine
	while left > 0.0 and not rules.over:
		rules.step(minf(left, 0.05), driver.think() if driver != null else _keys())
		left -= 0.05
	for w in _words:
		w.left -= dt
		w.y -= dt * 12.0
	_words = _words.filter(func(w): return w.left > 0.0)
	sounds.hold(&"drill", rules.drilling and not rules.over, 0.85 + rules.heat * 0.5)
	sounds.hold(&"fuse", rules.fuse > 0.0 and not rules.over)
	_fit_view()
	_sheet.material.set_shader_parameter("scroll", world.cam.position * HeadingWorld.ZOOM)


func _keys() -> Dictionary:
	return {
		"move": _either(KEY_D, KEY_RIGHT) - _either(KEY_A, KEY_LEFT),
		"aim": _either(KEY_S, KEY_DOWN) - _either(KEY_W, KEY_UP),
		"work": Input.is_key_pressed(KEY_SPACE),
		"use": Input.is_key_pressed(KEY_E),
		"light": Input.is_key_pressed(KEY_F),
		"shout": Input.is_key_pressed(KEY_Q),
		"powder": 0 if Input.is_key_pressed(KEY_1) else (1 if Input.is_key_pressed(KEY_2) else (2 if Input.is_key_pressed(KEY_3) else -1)),
	}


func _either(a: Key, b: Key) -> float:
	return float(Input.is_key_pressed(a) or Input.is_key_pressed(b))


# ------------------------------------------------------------------ news from the rules

## Said by the man himself, or by another who is still in the heading.
func _on_called(who: int, text: String, urgent: bool) -> void:
	for k in 3:
		if rules.has((who + k) % 3):
			say((who + k) % 3, text, 3.0, urgent)
			return


func _on_marked(x: float, text: String, tone: StringName) -> void:
	_words.append({"x": x, "y": HeadingRun.ROOF + 30.0 - 26.0 * (_words.size() % 3), "text": text, "tone": tone, "left": 1.9})


func _on_happened(kind: StringName, _x: float) -> void:
	var key: StringName = {&"whistle": &"shift_whistle", &"blast": &"boom", &"set": &"set_thud", &"yell": &"heading_yell"}.get(kind, kind)
	sounds.play(key)


func _make_sounds() -> void:
	sounds.add(&"drill", 0.4, -7.0, func(u, n): return n * (0.5 if fposmod(u * 30.0, 1.0) < 0.45 else 0.08) + 0.2 * sin(u * TAU * 95.0), true)
	sounds.add(&"fuse", 0.5, -7.0, func(_u, n): return n * 0.13, true)
	sounds.add(&"boom", 2.2, -7.0, func(u, n): return (n * 0.7 + sin(u * TAU * (62.0 - 14.0 * u)) * 1.1) * exp(-u * 2.3))
	sounds.add(&"fall", 1.1, -7.0, func(u, n): return (n * 0.6 * (0.4 + 0.6 * absf(sin(u * 23.0))) + sin(u * TAU * 70.0) * 0.5) * exp(-u * 3.4))
	sounds.add(&"groan", 1.0, -7.0, func(u, n): return (sin(u * TAU * (74.0 + 13.0 * sin(u * 19.0))) * 0.5 + n * 0.08) * sin(PI * u))
	sounds.add(&"clink", 0.25, -9.0, func(u, _n): return (sin(u * TAU * 2100.0) + sin(u * TAU * 3170.0)) * 0.22 * exp(-u * 22.0))
	sounds.add(&"set_thud", 0.3, -7.0, func(u, n): return (sin(u * TAU * 125.0) * 0.8 + n * 0.25) * exp(-u * 17.0))
	sounds.add(&"heading_yell", 0.28, -9.0, func(u, _n): return signf(sin(u * TAU * (250.0 - 190.0 * u))) * 0.13 * sin(PI * u / 0.28))
	sounds.add(&"shift_whistle", 1.0, -9.0, func(u, n): return (sin(u * TAU * 640.0) + sin(u * TAU * 806.0) + n * 0.3) * 0.17 * minf(1.0, (1.0 - u) * 5.0))


# ------------------------------------------------------------------ the page

func paint() -> void:
	painted += 1
	if world.flash > 0.0:
		art.rect(0, 0, 1280, 720, Color(1, 0.92, 0.75, world.flash * 0.3))
	_roof_warnings()
	for w in _words:
		var tone: Color = {&"warn": Poster.AMBER, &"good": Color("9fd0dc")}.get(w.tone, PAPER)
		_outlined(world.on_page(w.x, w.y) - Vector2(200, 0), w.text, 28, tone, 400)
	if rules.over:
		_closing_card()
	else:
		_over_my_head()
	paint_talk(104)
	_shift_card()
	art.rect(0, 688, 1280, 32, INK)
	art.text(Vector2(0, 710), "A D  move     W S  aim     SPACE  drill, shovel     E  timber, help     F  light fuse     Q  warn the crew     1 2 3  powder     ESC  leave", 18, PAPER, 1280, true)


func _outlined(p: Vector2, s: String, size_px: int, c: Color, w: float) -> void:
	p.x += (w - art.display.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x) * 0.5
	draw_string_outline(art.display, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 9, Color("14100d"))
	draw_string(art.display, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)


## A flashing arrow over any bay about to fall, held at the edge if off screen.
func _roof_warnings() -> void:
	for i in rules.bays.size():
		var b := rules.bays[i]
		if b.timber or b.crack <= 0.7 or fposmod(t, 0.5) > 0.36:
			continue
		var p := world.on_page((i + 0.5) * HeadingRun.BAY, HeadingRun.ROOF) + Vector2(0, -14)
		p.x = clampf(p.x, 50.0, 1230.0)
		art.poly([p + Vector2(-19, -27), p + Vector2(19, -27), p + Vector2(0, 5)], INK)
		art.poly([p + Vector2(-14, -24), p + Vector2(14, -24), p + Vector2(0, -1)], WARN)
		_outlined(p + Vector2(-50, -32), "ROOF!", 28, PAPER, 100)


## The marker, prompt and meters that follow the player.
func _over_my_head() -> void:
	var me := world.on_page(rules.px, HeadingRun.FLOOR)
	var tip := me + Vector2(rules.pdir * 6.0, -118 + sin(t * 4.0) * 2.0)
	art.poly([tip + Vector2(-13, -17), tip + Vector2(13, -17), tip + Vector2(0, 3)], INK)
	art.poly([tip + Vector2(-8, -14), tip + Vector2(8, -14), tip + Vector2(0, -2)], WARN)
	_outlined(me + Vector2(-330, 44), _prompt(), 27, PAPER, 660)
	if (rules.drilling or rules.heat > 0.02 or rules.jam > 0.0) and rules.px > rules.face_x - 110.0:
		var bar := Rect2(me.x - 80, me.y + 60, 160, 14)
		draw_rect(bar.grow(3), PAPER)
		draw_rect(bar, INK)
		art.rect(bar.position.x, bar.position.y, 160 * rules.heat, 14, Poster.AMBER if rules.heat < 0.8 else WARN)
		art.line(bar.position + Vector2(128, -5), bar.position + Vector2(128, 19), PAPER)
		_outlined(bar.position + Vector2(168, 13), "BIT HEAT", 20, PAPER, 70)
	if rules.at_face() and rules.muck <= 0.0 and rules.fuse < 0.0 and rules.on_seam(rules.aim):
		_outlined(world.on_page(rules.face_x + 20, rules.aim) + Vector2(0, 9), "BAD SEAM", 26, PAPER, 120)
	if rules.setting > 0.0:
		art.rect(me.x - 63, me.y - 162, 126, 16, INK)
		art.rect(me.x - 60, me.y - 159, 120, 10, PAPER)
		art.rect(me.x - 60, me.y - 159, 120 * rules.setting, 10, RED)
	if rules.fuse > 0.0:
		var c := Vector2(90, 250)
		art.dot(c, 60, INK)
		draw_arc(c, 52, -PI / 2, -PI / 2 + TAU * rules.fuse / HeadingRun.FUSE, 48, WARN if rules.fuse < 2.5 else Poster.AMBER, 9.0)
		art.text(c + Vector2(-60, 22), "%d" % ceili(rules.fuse), 62, PAPER, 120, true)


func _prompt() -> String:
	if rules.stun > 0.0:
		return ""
	var down := rules.fallen()
	if not down.is_empty():
		return "E  HAUL DUTCH UP!" if absf(down.x - rules.px) < 55.0 else "DUTCH IS DOWN! GET TO HIM!"
	if rules.fuse > 0.0:
		return "<<<  RUN!" if rules.px > rules.face_x - HeadingRun.SAFE + 20.0 else "CLEAR. HOLD HERE."
	var b := rules.bays[rules.reach_bay()]
	if not b.timber and b.crack > 0.35 and rules.timbers > 0:
		return "HOLD E  SET TIMBER HERE"
	if rules.muck > 0.0:
		return "HOLD SPACE  SHOVEL" if rules.px > rules.muck_x0 - 45.0 else "CLEAR THE BROKEN ROCK  >>>"
	if rules.bays[rules.bay_at(rules.px)].rubble > 0.0:
		return "HOLD SPACE  SHOVEL"
	if not rules.at_face():
		return "TO THE FACE  >>>"
	if rules.jam > 0.0:
		return "BIT SEIZED..."
	var hole := rules.aimed_hole()
	var full := rules.holes.size() >= HeadingRun.MOST_HOLES
	if rules.holes.size() >= 3 and rules.blast_ready():
		return "F  LIGHT THE FUSE" if full else "F  LIGHT THE FUSE,  OR DRILL ANOTHER HOLE"
	if full and hole.is_empty():
		return "NO MORE HOLES.  W S  AIM AT ONE TO DEEPEN IT"
	if not hole.is_empty() and hole.depth >= 1.0:
		return "THAT ONE'S DEEP ENOUGH.  W S  AIM ELSEWHERE"
	return "W S  AIM     HOLD SPACE  DRILL"


## The top strip is a printed shift card, filled in as you go.
func _shift_card() -> void:
	art.rect(0, 0, 1280, 92, INK)
	art.rect(6, 6, 1268, 80, PAPER)
	draw_rect(Rect2(11, 11, 1258, 70), INK, false, 1.5)
	for x: float in [380, 494, 630, 724, 814]:
		art.line(Vector2(x, 11), Vector2(x, 81), INK, 1.5)
	var ft := rules.feet()
	art.text(Vector2(18, 64), "%d" % int(ft), 54, INK, 66, true)
	art.text(Vector2(92, 34), "FEET DRIVEN", 20, INK)
	var wide := 270.0
	draw_rect(Rect2(92, 42, wide, 16), INK, false, 2.0)
	art.rect(95, 45, (wide - 6) * clampf(ft / (HeadingRun.GOOD_FEET * 1.2), 0, 1), 10, Color("3f7180"))
	for mark in [[HeadingRun.FAIR_FEET, "FAIR"], [HeadingRun.GOOD_FEET, "GOOD"]]:
		var x: float = 92 + wide * mark[0] / (HeadingRun.GOOD_FEET * 1.2)
		art.line(Vector2(x, 38), Vector2(x, 62), INK)
		art.text(Vector2(x - 40, 78), "%d  %s" % [mark[0], mark[1]], 17, INK, 80, true)
	var secs := ceili(maxf(0.0, rules.clock))
	_field(380, 114, "WHISTLE IN", "%d:%02d" % [secs / 60, secs % 60], secs < 30)
	_field(494, 136, "POWDER  1 2 3", POWDER_NAME[rules.powder], rules.powder == 2)
	_field(630, 94, "TIMBER", str(rules.timbers), rules.timbers < 3)
	_field(724, 90, "YOU", ["OUT", "HURT", "FIT"][clampi(rules.hp, 0, 2)], rules.hp < 2)
	for who in 3:
		var x := 824.0 + who * 150.0
		var here := rules.has(who)
		var tone := INK if here else Color("7d7365")
		var note := HELPS[who]
		if not is_here(cfg, who):
			note = "laid up"
		elif not here:
			note = "hurt"
		elif rules.man(who).state == &"down":
			note = "DOWN!"
		art.people.badge(Vector2(x + 26, 46), 27, who, not here)
		art.text(Vector2(x + 60, 42), StoryWords.CREW[CREW[who]].name.to_upper(), 27, tone)
		art.text(Vector2(x + 60, 66), note, 16, RED if note in ["DOWN!", "hurt"] else OCHRE, 0, false, true)


func _field(x: float, w: float, head: String, value: String, bad: bool) -> void:
	art.text(Vector2(x, 33), head, 19, INK, w, true)
	art.text(Vector2(x, 71), value, 37, RED if bad else INK, w, true)


func _closing_card() -> void:
	art.paper(Rect2(340, 292, 600, 130))
	art.text(Vector2(340, 354), "THEY CARRY YOU OUT" if rules.knocked_out else "THE WHISTLE. SHIFT OVER.", 56, INK, 600, true)
	art.text(Vector2(340, 398), "%d feet driven." % int(rules.feet()) + ("  You'll be back on your feet." if rules.knocked_out else ""), 24, INK, 600, true, true)
