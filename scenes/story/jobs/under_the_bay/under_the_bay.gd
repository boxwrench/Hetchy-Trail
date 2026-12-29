class_name UnderTheBay
extends JobScreen
## Job 3, Under the Bay: reads the keys, shows the bay and the day's card, and
## makes the noise. The rules are BayRun; the water is BayWorld.

const CLOSING := 2.8                 # seconds the whistle hangs in the air
const RED := Poster.RED
const INK := Poster.INK
const PAPER := Poster.PAPER
const OCHRE := Color("8a5a14")
const WET := Color("3f7180")
const GLAD := Color("9fd0dc")
const POSTS: Array[String] = ["on winch", "on lines", "on hose"]
const WORDS := {&"clang": ["CLANG!", Poster.AMBER], &"crack": ["CRACKED!", Poster.AMBER], &"kiss": ["SEATED", GLAD], &"made": ["JOINT MADE", GLAD]}

var rules: BayRun
var world: BayWorld
var driver: RefCounted               # set by tools to play by itself; has think()
var painted := 0
var _murk := ColorRect.new()
var _words: Array[Dictionary] = []   # {p, s, c, l}: place, words, colour, seconds left
var _closing := 0.0


func build() -> void:
	rules = BayRun.new(cfg)
	rules.called.connect(func(who, text, urgent): say(who, text, 3.0, urgent))
	rules.happened.connect(_on_happened)
	world = BayWorld.new()
	world.rules = rules
	for who in 3:
		world.here[who] = is_here(cfg, who)
	world.show_behind_parent = true
	add_child(world)
	_murk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_murk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_murk.show_behind_parent = true
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://scenes/story/jobs/under_the_bay/murk.gdshader")
	_murk.material = ink
	add_child(_murk)
	_make_sounds()
	say(BayRun.DUTCH, "Lower away. Kiss her in, don't kick her in.", 4.0)


func _process(dt: float) -> void:
	super(dt)
	if rules.over:
		_closing += dt
		if _closing >= CLOSING:
			finish_with(rules.result(cfg.minigame_id))
			return                          # the page may be gone by now
	var left := minf(dt, 0.25)          # small steps, however slow the machine
	while left > 0.0 and not rules.over:
		rules.step(minf(left, 1.0 / 60.0), driver.think() if driver != null else _keys())
		left -= 1.0 / 60.0
	for w in _words:
		w.l -= dt
		w.p.y -= 16.0 * dt
	_words = _words.filter(func(w): return w.l > 0.0)
	world.light(_murk.material)
	sounds.hold(&"bay_winch", not rules.over and (absf(rules.rope_v) > 8.0 or rules.phase == &"away"), 0.7 + absf(rules.rope_v) / 260.0)
	sounds.hold(&"bay_water", true)


func _keys() -> Dictionary:
	return {
		"move": _either(KEY_D, KEY_RIGHT) - _either(KEY_A, KEY_LEFT),
		"winch": _either(KEY_S, KEY_DOWN) - _either(KEY_W, KEY_UP),
		"work": Input.is_key_pressed(KEY_SPACE),
	}


func _either(a: Key, b: Key) -> float:
	return float(Input.is_key_pressed(a) or Input.is_key_pressed(b))


# ------------------------------------------------------------------ news from the rules

func _on_happened(kind: StringName, _power: float) -> void:
	sounds.play(StringName("bay_" + kind))
	if WORDS.has(kind):
		_words.append({"p": Vector2(rules.x, rules.y - 60), "s": WORDS[kind][0], "c": WORDS[kind][1], "l": 1.5})


func _make_sounds() -> void:
	sounds.add(&"bay_winch", 0.36, -14.0, func(u, n): return n * 0.35 * exp(-fposmod(u, 0.09) * 60.0) + 0.1 * sin(u * TAU * 100.0), true)
	sounds.add(&"bay_water", 2.0, -22.0, func(u, n): return n * 0.35 * (0.7 + 0.3 * sin(u * PI)), true)
	sounds.add(&"bay_splash", 1.0, -10.0, func(u, n): return n * 0.55 * exp(-u * 4.5))
	sounds.add(&"bay_clang", 1.3, -10.0, func(u, _n): return (sin(u * TAU * 312.0) + 0.7 * sin(u * TAU * 507.0) + 0.5 * sin(u * TAU * 1130.0) * exp(-u * 9.0)) * 0.34 * exp(-u * 3.6))
	sounds.add(&"bay_crack", 0.9, -9.0, func(u, n): return n * 0.38 * exp(-u * 13.0) + sin(u * TAU * 190.0) * 0.32 * exp(-u * 6.0))
	sounds.add(&"bay_thud", 0.6, -9.0, func(u, n): return (sin(u * TAU * 64.0) * 0.6 + n * 0.18) * exp(-u * 8.0))
	sounds.add(&"bay_kiss", 0.5, -10.0, func(u, _n): return (sin(u * TAU * 220.0) * 0.6 + sin(u * TAU * 440.0) * 0.2) * exp(-u * 9.0))
	sounds.add(&"bay_made", 0.7, -10.0, func(u, _n): return (sin(u * TAU * 880.0) if u < 0.18 else sin(u * TAU * 1175.0)) * 0.3 * exp(-fposmod(u, 0.18 if u < 0.18 else 1.0) * 5.0))
	sounds.add(&"bay_horn", 2.2, -11.0, func(u, n): return (signf(sin(u * TAU * 98.0)) * 0.14 + sin(u * TAU * 147.0) * 0.2 + n * 0.05) * minf(1.0, u * 8.0) * minf(1.0, (2.2 - u) * 3.0))
	sounds.add(&"bay_whistle", 1.0, -10.0, func(u, n): return (sin(u * TAU * 640.0) + sin(u * TAU * 806.0) + n * 0.3) * 0.17 * minf(1.0, (1.0 - u) * 5.0))


# ------------------------------------------------------------------ the page

func paint() -> void:
	painted += 1
	for w in _words:
		_outlined(world.on_page(w.p) - Vector2(150, 0), w.s, 44, w.c, 300)
	if rules.over:
		_closing_card()
	else:
		_outlined(Vector2(0, 664), _prompt(), 32, PAPER, 1280)
		if rules.phase == &"seated":
			_joint_gauges()
		else:
			_diver_says()
	paint_talk(104)
	_day_card()
	art.rect(0, 688, 1280, 32, INK)
	art.text(Vector2(0, 710), "A D  haul the barge     W S  winch up, down  (tap for a hair)     SPACE  make the joint     ESC  leave", 19, PAPER, 1280, true)


func _outlined(p: Vector2, s: String, size_px: int, c: Color, w: float) -> void:
	p.x += (w - art.display.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x) * 0.5
	draw_string_outline(art.display, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 9, Color("14100d"))
	draw_string(art.display, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)


func _prompt() -> String:
	var want := rules.signal_from_below()
	if rules.phase == &"seated":
		if want == Vector2.ZERO:
			return "HOLD SPACE  THE DIVER MAKES THE JOINT"
		return "BARGE IS DRIFTING!  TAP A" if want.x < 0 else "BARGE IS DRIFTING!  TAP D"
	if rules.phase != &"lower":
		return ""
	if want.y < 0:
		return "WAKE!  W  HAUL UP"
	if rules.height() > 330.0:
		return "HOLD S  LOWER AWAY"
	if want.x > 0:
		return "D  CLEAR OF THE LAST PIPE FIRST"
	if want.y > 0:
		return "S  DOWN TO THE TRENCH FLOOR" if rules.height() > 110.0 else "TAP S  GENTLY DOWN"
	return "A  EASE HER INTO THE SOCKET"


## Under the pipe while she sits in her socket: is the barge holding, and how
## far along is the joint.
func _joint_gauges() -> void:
	art.rect(520, 580, 240, 18, INK)
	art.rect(590, 584, 100, 10, GLAD)
	var at := 640.0 + clampf((rules.bx - rules.x) / BayRun.PULL, -1.0, 1.0) * 118.0
	art.poly([Vector2(at - 9, 572), Vector2(at + 9, 572), Vector2(at, 592)], PAPER)
	_outlined(Vector2(770, 598), "BARGE", 22, PAPER, 60)
	art.rect(520, 610, 240, 20, INK)
	art.rect(524, 614, 232, 12, PAPER)
	art.rect(524, 614, 232 * minf(rules.joint, 1.0), 12, RED)
	_outlined(Vector2(770, 630), "JOINT", 22, PAPER, 60)


## The diver's signal, read off his line: which way he wants her.
func _diver_says() -> void:
	var want := rules.signal_from_below()
	if want == Vector2.ZERO:
		return
	var c := Vector2(126, 590)
	art.dot(c, 50, INK)
	art.dot(c, 45, Color("c98d45"))
	art.dot(c, 34, Poster.CREAM)
	var q := want.orthogonal()
	var g := want * sin(art.t * 7.0) * 4.0 + c
	art.poly([g + want * 27, g + q * 20, g + q * 8, g + q * 8 - want * 22, g - q * 8 - want * 22, g - q * 8, g - q * 20], RED)
	_outlined(Vector2(26, 664), "DIVER SAYS", 24, PAPER, 200)


## The top strip is a printed day card, filled in as you go.
func _day_card() -> void:
	art.rect(0, 0, 1280, 92, INK)
	art.rect(6, 6, 1268, 80, PAPER)
	draw_rect(Rect2(11, 11, 1258, 70), INK, false, 1.5)
	for x: float in [330, 600, 712, 814]:
		art.line(Vector2(x, 11), Vector2(x, 81), INK, 1.5)
	art.text(Vector2(20, 66), str(rules.laid), 58, INK, 46, true)
	art.text(Vector2(78, 34), "JOINTS MADE", 20, INK)
	for i in BayRun.MOST:
		var x := 78.0 + i * 40
		draw_rect(Rect2(x, 42, 34, 15), INK, false, 2.0)
		if i < rules.laid:
			art.rect(x + 3, 45, 28, 9, WET)
	for mark in [[BayRun.FAIR, "FAIR"], [BayRun.GOOD, "GOOD"]]:
		art.text(Vector2(78 + (mark[0] - 1) * 40, 77), "%d %s" % mark, 17, INK, 34, true)
	_tide_table()
	var secs := ceili(maxf(0.0, rules.clock))
	_field(600, 112, "TIME LEFT", "%d:%02d" % [secs / 60, secs % 60], secs < 25)
	_field(712, 102, "SPARES", str(rules.spares), rules.spares == 0)
	for who in 3:
		var x := 824.0 + who * 150.0
		var here := is_here(cfg, who)
		art.people.badge(Vector2(x + 26, 46), 27, who, not here)
		art.text(Vector2(x + 60, 42), StoryWords.CREW[CREW[who]].name.to_upper(), 27, INK if here else Color("7d7365"))
		art.text(Vector2(x + 60, 66), POSTS[who] if here else "laid up", 16, OCHRE, 0, false, true)


## The tide, as a bar that grows the way it pulls.
func _tide_table() -> void:
	var pull := rules.tide()
	var words := "SLACK WATER"
	if absf(pull) >= 11.0:
		words = "TIDE RUNNING IN  >" if pull > 0 else "<  TIDE RUNNING OUT"
	var ink := RED if absf(pull) > 45.0 else INK
	art.text(Vector2(330, 33), words, 20, ink, 270, true)
	draw_rect(Rect2(350, 44, 230, 20), INK, false, 2.0)
	art.line(Vector2(465, 40), Vector2(465, 68), INK, 2.0)
	var reach := pull / 75.0 * 112.0
	art.rect(minf(465, 465 + reach), 48, absf(reach), 12, RED if absf(pull) > 45.0 else WET)


func _field(x: float, w: float, head: String, value: String, bad: bool) -> void:
	art.text(Vector2(x, 33), head, 19, INK, w, true)
	art.text(Vector2(x, 71), value, 37, RED if bad else INK, w, true)


func _closing_card() -> void:
	art.paper(Rect2(340, 292, 600, 130))
	art.text(Vector2(340, 354), "NO MORE TRENCH DUG!" if rules.laid >= BayRun.MOST else "THE TIDE HAS YOU. DAY'S DONE.", 52, INK, 600, true)
	var made := "%d %s made" % [rules.laid, "joint" if rules.laid == 1 else "joints"]
	var lost := "no pipe cracked" if rules.cracked == 0 else "%d cracked" % rules.cracked
	art.text(Vector2(340, 398), "%s, %s." % [made, lost], 24, INK, 600, true, true)
