class_name TrainRun
extends RefCounted
## The rules of hauling cement up Priest Hill. No drawing, no keys: step() takes
## what the player is holding and moves the train. Every car is its own body on
## a slack coupling, so the train bunches, stretches, bangs and can part.

signal said(who: int, text: String, seconds: float, urgent: bool)
signal noise(key: StringName, strength: float)
signal spilled(car: int, sacks: int)
signal slide_hit

const CARS := 5
const SACKS := 9                      # on each car
const DAY := 150.0                    # seconds of light at usual help
const MPH := 18.0                     # px per second for each mile an hour
const TANK_REACH := Vector2(-60, 100)  # where the engine may stand to take water
const NOSE := 106.0                   # engine's middle to its front
const SLACK := 5.0                    # play in a coupling

const GRAVITY := 600.0
const TOP_SPEED := 250.0
const PULL := 1330.0
const GRIP := 1600.0
const ICY_GRIP := 780.0               # enough to climb the ice at half throttle
const SAND_BACK := 0.02               # Finn shovels a little more in, each second
const SPILL := 39.0                   # speed of a bang that starts throwing sacks
const MOST_SPILL := 3                 # sacks one bang can throw from a car
const CRACK := 42.0                   # and that starts cracking a coupling
const TRESTLE_MPH := 6.6              # a little over the posted six
const SLIDE_HARM := 38.0              # hitting the slide faster than this hurts a man

const STRONG_SACKS := 40
const FAIR_SACKS := 25
const STRONG_LIGHT := 20.0            # seconds of day to spare

const DUTCH := 0
const MATEO := 1
const FINN := 2
const REPEATS: Array[StringName] = [&"spill", &"sway", &"slip", &"no_sand", &"low", &"stall", &"back", &"cow", &"tank_short", &"rock_short"]

var line := TrainLine.new()
var rng := RandomNumberGenerator.new()

# help
var day := DAY
var hands := 1.0                      # how fast the crew works
var sand_use := 0.13                  # of a full box, each second
var here: Array[bool] = [true, true, true]

# the train: 0 is the engine
var x: Array[float] = []
var v: Array[float] = []
var linked: Array[bool] = []          # linked[i] joins body i to body i + 1
var wear: Array[float] = []           # a coupling parts at 1
var sacks: Array[int] = []            # sacks[0] is always 0
var wheel := 0.0
var throttle := 0.0
var brake := 0.0
var steam := 1.0
var sand := 1.0
var sanding := false
var slipping := false

# the day
var time := 0.0
var tied := 0.0                       # handbrakes on a cut of loose cars
var tank_fill := 0.0
var thirsty := false
var cow := 0.0                        # 0 on the line, 1 gone
var rock := 1.0                       # 1 a full slide, 0 clear
var sway := 0.0
var times_parted := 0
var hit_slide := false
var over := false
var arrived := false

var _told := {}
var _steady: Array[float] = []        # when each car can next lose a sack
var _whistling := false
var _sand_out := false                # ran dry; wait for a little more
var _puffed := 0.0
var _settled := 0.0


func _init(cfg: MinigameConfig) -> void:
	if cfg.seed != 0:
		rng.seed = cfg.seed
	else:
		rng.randomize()
	day = minf(DAY * JobScreen.help(cfg, "shift") + cfg.get_int("bonus_seconds", 0), JobScreen.LONGEST)
	hands = JobScreen.help(cfg, "pace")
	sand_use /= JobScreen.help(cfg, "stores")
	for who in 3:
		here[who] = JobScreen.is_here(cfg, who)
	x.append(TrainLine.START)
	v.append(0.0)
	sacks.append(0)
	_steady.append(0.0)
	for i in CARS:
		_steady.append(0.0)
		x.append(x[i] - closest(i) - SLACK * 0.3)
		v.append(0.0)
		linked.append(true)
		wear.append(0.0)
		sacks.append(SACKS)


## How near the middles of body i and the one behind it can come.
static func closest(i: int) -> float:
	return 146.0 if i == 0 else 69.0


func gap(i: int) -> float:
	return x[i] - x[i + 1] - closest(i)


func whole() -> bool:
	return not linked.has(false)


func aboard() -> int:
	var n := 0
	for s in sacks:
		n += s
	return n


func light() -> float:
	return maxf(0.0, day - time)


func warned_of(key: StringName) -> bool:
	return _told.has(key)


func taking_water() -> bool:
	return tank_fill < 1.0 and x[0] > TrainLine.TANK + TANK_REACH.x and x[0] < TrainLine.TANK + TANK_REACH.y and absf(v[0]) < 6.0


func result() -> MinigameResult:
	var tier := &"poor"
	if arrived and aboard() >= FAIR_SACKS:
		tier = &"strong" if aboard() >= STRONG_SACKS and light() >= STRONG_LIGHT else &"fair"
	var r := MinigameResult.make(&"supply_train", aboard() if arrived else 0, tier)
	if hit_slide:
		r.mishaps.append(&"hit_rockslide")
	return r


# ------------------------------------------------------------------ each moment

## held: {steam, brake, sand, whistle}, all bools.
func step(dt: float, held: Dictionary) -> void:
	if over:
		return
	time += dt
	if held.whistle and not _whistling:
		noise.emit(&"whistle", 1.0)
	_whistling = held.whistle
	throttle = move_toward(throttle, float(held.steam), dt * (0.9 if held.steam else 2.6))
	brake = move_toward(brake, float(held.brake), dt * (1.7 if held.brake else 3.0))
	_sand_out = sand <= 0.0 or (_sand_out and sand < 0.1)
	sanding = held.sand and not _sand_out
	if sanding:
		sand = maxf(0.0, sand - dt * sand_use)
	else:
		sand = minf(1.0, sand + dt * SAND_BACK * hands)
	var push := _push(held)
	_fire(dt)
	for k in 4:
		_move(dt / 4.0, push)
	_turn_wheels(dt)
	_loose_cars(dt)
	_trestle(dt)
	_water(dt)
	_cow(dt, held.whistle)
	_slide(dt)
	_shed(dt)
	if time >= day and not over:
		_finish(false)


## What the engine puts on the rail.
func _push(held: Dictionary) -> float:
	var push := PULL * throttle * (0.42 + 0.58 * steam) * (1.0 - pow(clampf(absf(v[0]) / TOP_SPEED, 0, 1), 1.6))
	if not whole() and tied >= 1.0:   # reversing lever over, to go and fetch them
		# the nearer the cars, the slower she is let back, so a held key is safe
		var fastest := clampf(22.0 + gap(linked.find(false)) * 0.35, 22.0, 95.0)
		push = -520.0 * clampf(1.0 + v[0] / fastest, 0.0, 1.0) if held.brake else 0.0
		if held.steam and v[0] < 0.0:
			push = 500.0
		var drag := clampf((-v[0] - fastest * 0.6) / (fastest * 0.6), 0.0, 1.0)
		brake = drag if held.brake or held.steam else 0.8
	var grip := ICY_GRIP if line.icy(x[0]) and not sanding else GRIP
	slipping = push > grip * (0.7 if slipping else 1.0)
	if slipping:
		if _sand_out:
			_tell(&"no_sand", DUTCH, "Sand's run out! Ease off till she grips!")
		else:
			_tell(&"slip", DUTCH, "She's slipping! Sand, or ease off!")
		push *= 0.42
	return push


func _fire(dt: float) -> void:
	var burn := throttle * (0.036 + 0.15 * absf(v[0]) / TOP_SPEED) * (2.2 if slipping else 1.0)
	var fire := 0.056 * hands * (1.0 if here[DUTCH] else 0.9) * (0.62 if thirsty else 1.0)
	steam = clampf(steam + dt * (fire - burn), 0.0, 1.0)
	if steam < 0.6 and absf(v[0]) < 6.0 and line.grade(x[0]) > 0.1:
		_tell(&"stall", DUTCH, "She's stalled! Hold the brake and let the steam build!")
	if steam < 0.25:
		_tell(&"low", DUTCH, "Steam's low! Coast where you can!")


func _turn_wheels(dt: float) -> void:
	var spin := v[0] + (170.0 * throttle if slipping else 0.0)
	wheel += spin * dt / 9.0
	if throttle > 0.08:
		_puffed += absf(spin) * dt
		if _puffed > 25.0:
			_puffed = 0.0
			noise.emit(&"chuff", throttle)


# ------------------------------------------------------------------ couplings

func _move(dt: float, push: float) -> void:
	var cut := linked.find(false)
	for i in x.size():
		v[i] += dt * (-GRAVITY * line.grade(x[i]) + (push / 2.0 if i == 0 else 0.0))
		var hold := 140.0
		if i == 0:
			hold = 185.0 if absf(v[i]) > 3.0 else 800.0
		hold = 5.0 + absf(v[i]) * 0.02 + brake * hold
		if cut >= 0 and i > cut:      # the air is gone; only handbrakes now
			hold = 4.0 + tied * 260.0
		v[i] = move_toward(v[i], 0.0, hold * dt)
		x[i] += v[i] * dt
	_ends_of_track()
	for again in 3:
		for i in CARS:
			_couple_up(i)


func _ends_of_track() -> void:
	if x[0] > TrainLine.STOPBLOCK - NOSE and v[0] > 0.0:
		if v[0] > 12.0:
			noise.emit(&"crash", 0.6)
		x[0] = TrainLine.STOPBLOCK - NOSE
		v[0] = 0.0
	for i in x.size():                # the lower yard's stop block
		var lowest := TrainLine.START - 520.0 + (CARS - i) * 72.0
		if x[i] < lowest:
			x[i] = lowest
			v[i] = maxf(0.0, v[i])


func _couple_up(i: int) -> void:
	var room := gap(i)
	var parting := v[i] - v[i + 1]
	if room <= 0.0:
		if not linked[i] and parting <= 0.0:
			linked[i] = true
			wear[i] = 0.0
			tied = 0.0
			_say(MATEO, "Easy! That was a wallop. She's coupled." if parting < -45.0 else "Coupled! Brakes off. Take her up gentle.", 2.6)
		if parting < 0.0:
			_bang(i, -parting, false)
		_shift(i, -room)
	elif room >= SLACK and linked[i]:
		if parting > 0.0:
			_bang(i, parting, true)
		if linked[i]:
			_shift(i, SLACK - room)


## Moves two neighbours apart by d. The engine weighs twice a car.
func _shift(i: int, d: float) -> void:
	var weight := 2.0 if i == 0 else 1.0
	x[i] += d / (weight + 1.0)
	x[i + 1] -= d * weight / (weight + 1.0)


func _bang(i: int, speed: float, stretching: bool) -> void:
	if speed > 5.0:
		noise.emit(&"clank", speed)
	if speed > SPILL:
		_spill(i + 1, mini(int((speed - SPILL) / 16.0) + 1, MOST_SPILL))
	if stretching and speed > CRACK:
		var before := wear[i]
		wear[i] += (speed - CRACK) / 28.0
		if wear[i] >= 1.0 and whole():
			linked[i] = false
			times_parted += 1
			tied = 0.0
			noise.emit(&"crash", 0.5)
			_say(MATEO, "Coupling's parted! I'll tie down the cars!", 3.5, true)
			return
		if before < 0.5 and wear[i] >= 0.5:
			_say(MATEO, "Coupling's cracked! No more bangs, or she'll part!", 3.2)
	var weight := 2.0 if i == 0 else 1.0
	var both := (v[i] * weight + v[i + 1]) / (weight + 1.0)
	v[i] = both
	v[i + 1] = both


func _spill(car: int, n: int, swaying := false) -> void:
	n = mini(n, sacks[car])
	if n <= 0 or time < _steady[car]:
		return
	_steady[car] = time + 1.0         # one crash is one spill, however it rattles
	sacks[car] -= n
	spilled.emit(car, n)
	noise.emit(&"thud", n)
	if swaying:
		_tell(&"sway", MATEO, "She's swaying! Slow down, we're losing sacks!")
	else:
		_tell(&"spill", MATEO, "There goes the cement! Take up slack gentle!")


# ------------------------------------------------------------------ along the way

func _loose_cars(dt: float) -> void:
	if whole():
		return
	tied = move_toward(tied, 1.0, dt * hands / (1.6 if here[MATEO] else 3.2))
	if tied >= 1.0:
		_tell(&"back", MATEO, "Tied down! Hold LEFT to back up, and touch 'em soft.")


func _trestle(dt: float) -> void:
	if x[0] > TrainLine.TRESTLE.x - 750 and x[0] < TrainLine.TRESTLE.x:
		_tell(&"trestle", MATEO, "Trestle ahead! Hold her to six!")
	var too_fast := 0.0
	for i in range(1, x.size()):
		if line.on_trestle(x[i]):
			too_fast = maxf(too_fast, v[i] - TRESTLE_MPH * MPH)
	sway = clampf(sway + dt * too_fast / 45.0, 0.0, 1.5) if too_fast > 0.0 else move_toward(sway, 0.0, dt)
	if sway > 0.75:
		sway = 0.35
		_spill(rng.randi_range(1, CARS), 1, true)


func _water(dt: float) -> void:
	if tank_fill >= 1.0:
		return
	if x[0] > TrainLine.TANK - 1000 and x[0] < TrainLine.TANK - 60:
		_tell(&"tank", DUTCH, "Water tank ahead. Stop with the red marks lined up.")
	if taking_water():
		tank_fill += dt * hands / 2.4
		if tank_fill >= 1.0:
			thirsty = false
			steam = 1.0
			sand = 1.0
			_say(DUTCH, "Full of water, and sand topped up. Go!", 2.5)
			noise.emit(&"clank", 30.0)
	elif x[0] > TrainLine.TANK - 420 and x[0] < TrainLine.TANK and absf(v[0]) < 5.0:
		_tell(&"tank_short", DUTCH, "Not there yet! Bring her up to the red mark.")
	elif x[0] > TrainLine.TANK + TANK_REACH.y and not thirsty:
		thirsty = true
		_say(DUTCH, "We ran past the water! She'll steam slow now.", 3.5)


func _cow(dt: float, whistle: bool) -> void:
	var nose := x[0] + NOSE
	if cow <= 0.0 and nose > TrainLine.COW - 800:
		_tell(&"cow", FINN, "Cow on the line! Give her the whistle!")
		if whistle:
			cow = 0.001
	if cow > 0.0 and cow < 1.0:
		cow = minf(1.0, cow + dt / 1.9)
	if cow < 0.8 and nose > TrainLine.COW - 24 and v[0] > 0.0:
		if v[0] > 20.0:
			noise.emit(&"brakes", 0.4)
			_say(DUTCH, "Whoa! Full stop! That cow won't budge.", 3.0)
		v[0] *= 0.1 if v[0] > 20.0 else 0.0
		x[0] = TrainLine.COW - 24 - NOSE


func _slide(dt: float) -> void:
	if rock <= 0.0:
		return
	var nose := x[0] + NOSE
	if nose > TrainLine.ROCK - 850:
		_tell(&"rock", FINN, "Rocks on the line! Stop short and we'll clear 'em!")
	if nose > TrainLine.ROCK - 700 and nose < TrainLine.ROCK - 210 and absf(v[0]) < 5.0:
		_tell(&"rock_short", FINN, "Bring her closer! We can't reach the rocks from here!")
	if nose > TrainLine.ROCK - 210 and absf(v[0]) < 5.0:
		rock = maxf(0.0, rock - dt * hands / (3.0 if here[FINN] else 5.0))
		if rock <= 0.0:
			_say(FINN, "All clear! Open her up!", 2.5)
	elif nose > TrainLine.ROCK - 30 and v[0] > 0.0:
		x[0] = TrainLine.ROCK - 30 - NOSE
		if v[0] > SLIDE_HARM:
			if not hit_slide and here[FINN]:
				hit_slide = true
				here[FINN] = false
				_say(MATEO, "We hit the slide! Finn's hurt!", 4.0, true)
			noise.emit(&"crash", 1.0)
			slide_hit.emit()
			rock = minf(rock, 0.6)    # the engine knocks some of it clear
			v[0] *= 0.08
		else:
			v[0] = 0.0


func _shed(dt: float) -> void:
	if x[0] + NOSE > TrainLine.SHED - 1300:
		_tell(&"shed", MATEO, "That's the shed! Stop with the cars at the platform.")
	if whole() and absf(v[0]) < 5.0 and x[0] > TrainLine.SHED - 130:
		_settled += dt
		if _settled > 0.7:
			_finish(true)
	else:
		_settled = 0.0


func _finish(made_it: bool) -> void:
	over = true
	arrived = made_it
	throttle = 0.0
	noise.emit(&"whistle", 1.0)
	if made_it:
		_say(MATEO, "Cement's in the shed!", 4.0)
	else:
		_say(DUTCH, "That's the last of the light. We tie up here tonight.", 4.0)


## A warning: said once, or for the ones that keep happening, now and then.
func _tell(key: StringName, who: int, text: String) -> void:
	if _told.has(key) and (key not in REPEATS or time - _told[key] < 9.0):
		return
	_told[key] = time
	_say(who, text, 3.2)


## A man who is not here cannot speak, so the next one does.
func _say(who: int, text: String, seconds: float, urgent := false) -> void:
	while not here[who]:
		who = (who + 1) % 3
	said.emit(who, text, seconds, urgent)
