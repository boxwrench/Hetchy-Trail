class_name SupplyTrain
extends JobScreen
## Job 1. Reads the keys, moves TrainRun along, and keeps everything that is
## only for show: camera, steam, sacks in the air, sound.

const ZOOM := 1.2                     # the hill is drawn larger than the page
const STEP := 1.0 / 60.0
const CLOSING := 3.0                  # seconds between the end and the result

var rules: TrainRun
var world: TrainWorld
var hud: TrainHud
var stage: Node2D
var driver: Callable                  # tools drive with this instead of the keys
var drawn := 0

# only for show
var cam := Vector2.ZERO               # track position of the page's top left
var shake := 0.0
var bits: Array[Dictionary] = []      # {kind, at, speed, left, size}
var litter: Array[Vector2] = []       # sacks lying beside the track
var closing := 0.0
var _owed := 0.0


func build() -> void:
	rules = TrainRun.new(cfg)
	rules.said.connect(say)
	rules.noise.connect(_on_noise)
	rules.spilled.connect(_on_spilled)
	rules.slide_hit.connect(_on_slide_hit)
	world = TrainWorld.new(self)
	hud = TrainHud.new(self)
	stage = add_stage(func():
		drawn += 1
		world.paint())
	stage.scale = Vector2(ZOOM, ZOOM)
	stage.position = Vector2(0, -90)
	cam = _camera_goal()
	_make_sounds()
	sounds.play(&"whistle")
	say(TrainRun.DUTCH, "Steam's up. Ease her out and take up the slack.", 5.0)


func _process(dt: float) -> void:
	super(dt)
	_owed = minf(_owed + dt, 0.25)
	while _owed >= STEP and not rules.over:
		_owed -= STEP
		rules.step(STEP, driver.call(rules) if driver.is_valid() else _held())
	_show(dt)
	stage.queue_redraw()
	if rules.over:
		closing += dt
		if closing > CLOSING:
			finish_with(rules.result())


func paint() -> void:
	hud.paint()
	paint_talk(104)


func _held() -> Dictionary:
	return {
		"steam": Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D),
		"brake": Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A),
		"sand": Input.is_key_pressed(KEY_SPACE),
		"whistle": Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W),
	}


# ------------------------------------------------------------------ for show

func _camera_goal() -> Vector2:
	var x := rules.x[0]
	var ahead := clampf(rules.v[0], -40, 200) * 0.6
	return Vector2(x - 500.0 + ahead if rules.whole() else x - 640.0, rules.line.height(x + 120.0) - 485.0)


func _show(dt: float) -> void:
	cam = cam.lerp(_camera_goal(), 1.0 - exp(-3.0 * dt))
	shake = maxf(0.0, shake - dt * 1.4)
	for b in bits:
		b.left -= dt
		b.at += b.speed * dt
		if b.kind == &"smoke":
			b.speed *= maxf(0.0, 1.0 - 0.9 * dt)
			b.size += dt * 11.0
		else:
			b.speed.y += 520.0 * dt
			b.size += dt * 5.0            # turns, for a sack
			var ground := rules.line.height(b.at.x) + 12.0
			if b.at.y > ground and b.speed.y > 0.0:
				b.left = 0.0
				if b.kind == &"sack":
					litter.append(Vector2(b.at.x, ground))
	bits = bits.filter(func(b): return b.left > 0.0)
	var x := rules.x[0]
	var rail := rules.line.height(x)
	if rules.sanding and not rules.over and (rules.slipping or absf(rules.v[0]) > 2.0):
		_bit(&"grit", Vector2(x + randf_range(-90, 90), rail - 8), Vector2(randf_range(-60, 0), -20), 0.25)
	if rules.slipping and not rules.over:
		_bit(&"spark", Vector2(x + randf_range(-100, 90), rail - 2), Vector2(randf_range(-220, -60), randf_range(-120, -20)), 0.3)
	var speed := absf(rules.v[0])
	sounds.hold(&"squeal", rules.brake > 0.3 and speed > 12.0 and not rules.over)
	sounds.hold(&"rumble", speed > 3.0, 0.6 + speed / 260.0)
	sounds.volume(&"rumble", -32.0 + minf(speed, 200.0) * 0.07)
	sounds.hold(&"hiss", rules.steam > 0.97 and not rules.over)


func _bit(kind: StringName, at: Vector2, speed: Vector2, left: float, size := 0.0) -> void:
	bits.append({"kind": kind, "at": at, "speed": speed, "left": left, "size": size})


func _on_noise(key: StringName, strength: float) -> void:
	match key:
		&"chuff":
			var x := rules.x[0]
			var stack := Vector2(x, rules.line.height(x)) + Vector2(80, -62).rotated(-atan(rules.line.grade(x)))
			_bit(&"smoke", stack, Vector2(rules.v[0] * 0.35 - 14, -70 - strength * 90), 2.6, 7.0 + strength * 6.0 + (4.0 if rules.slipping else 0.0))
			sounds.volume(&"chuff", -15.0 + strength * 8.0)
			sounds.play(&"chuff", randf_range(0.85, 0.95) + (0.35 if rules.slipping else 0.0))
		&"clank":
			sounds.volume(&"clank", clampf(-24.0 + strength * 0.35, -24.0, -3.0))
			sounds.play(&"clank", randf_range(0.85, 1.1))
		&"crash", &"brakes":
			shake = maxf(shake, strength)
			sounds.play(&"crash", 1.0 if key == &"crash" else 1.6)
		&"thud":
			shake = maxf(shake, 0.12)
			sounds.play(&"thud")
		_:
			sounds.play(key)


func _on_spilled(car: int, sacks: int) -> void:
	var at := Vector2(rules.x[car], rules.line.height(rules.x[car]) - 44)
	for k in sacks:
		_bit(&"sack", at + Vector2(randf_range(-25, 25), 0), Vector2(rules.v[car] * 0.6 + randf_range(-60, 60), randf_range(-170, -80)), 9.0)


func _on_slide_hit() -> void:
	for k in 12:
		_bit(&"rock", Vector2(TrainLine.ROCK, rules.line.height(TrainLine.ROCK) - 20), Vector2(randf_range(-60, 260), randf_range(-300, -80)), 2.0)


func _make_sounds() -> void:
	sounds.add(&"chuff", 0.17, -9.0, func(u, n): return n * 1.1 * exp(-u * 19.0) + sin(u * TAU * 85.0) * 0.35 * exp(-u * 26.0))
	sounds.add(&"whistle", 1.3, -10.0, func(u, n): return (sin(u * TAU * 466.0) + sin(u * TAU * 587.0) + sin(u * TAU * 698.0) + n * 0.5) * 0.17 * minf(1.0, u * 14.0) * minf(1.0, (1.3 - u) * 4.0))
	sounds.add(&"clank", 0.4, -10.0, func(u, n): return (sin(u * TAU * 410.0) * 0.4 + sin(u * TAU * 1130.0) * 0.3 + sin(u * TAU * 1790.0) * 0.18 + n * 0.5 * exp(-u * 60.0)) * exp(-u * 13.0))
	sounds.add(&"crash", 1.2, -5.0, func(u, n): return (n * 0.9 * (0.5 + 0.5 * absf(sin(u * 31.0))) + sin(u * TAU * 60.0) * 0.6 + sin(u * TAU * 700.0) * 0.2 * exp(-u * 9.0)) * exp(-u * 4.0))
	sounds.add(&"thud", 0.3, -8.0, func(u, n): return (sin(u * TAU * 105.0) * 0.7 + n * 0.4) * exp(-u * 16.0))
	sounds.add(&"squeal", 0.5, -20.0, func(u, n): return sin(u * TAU * 1880.0) * 0.28 + sin(u * TAU * 2320.0) * 0.18 + n * 0.25, true)
	sounds.add(&"rumble", 1.0, -30.0, func(u, n): return n * 0.5 + sin(u * TAU * 48.0) * 0.4, true)
	sounds.add(&"hiss", 0.6, -28.0, func(_u, n): return n * 0.6, true)
