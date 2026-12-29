class_name BayRun
extends RefCounted
## The rules of one day laying pipe under the bay. No drawing and no input: hand
## step() what the player is doing and read the state back. All numbers are
## invented except the twelve-foot length: 12.5 px is one foot.
##
## y 0 is the surface and down is plus. x runs along the line, seaward plus.

signal called(who: int, text: String, urgent: bool)   ## a crewman speaks
signal happened(kind: StringName, power: float)       ## for sound, words and splashes

const DUTCH := 0                    # on the winch
const MATEO := 1                    # on the mooring lines that haul the barge
const FINN := 2                     # tends the diver's hose, and reads his signals

const LEN := 150.0                  # one length of pipe
const R := 23.0                     # half its thickness
const BOOM := -238.0                # the boom's tip, where the cable starts
const FAR := 420.0                  # how far the barge can stray from the work
const DAY := 152.0
const LONGEST_DAY := 174.0          # leaves room for the closing beat
const FAIR := 3
const GOOD := 5
const MOST := 6
const SPARES: Array[int] = [1, 2, 3]
const SOFT := 42.0                  # the fastest she can slide home
const HARD := 105.0                 # a knock that cracks iron at once
const KNOCKS := 3                   # or this many small ones
const REACH := 34.0                 # px from her place to where the ends meet
const LEVEL := 13.0                 # px off the bottom the socket forgives
const GATHER := 185.0              # how briskly the winch takes hold
const DRAG := 0.95                  # how soon the water stills a swinging pipe
const PULL := 62.0                  # px the barge can stray before it drags her out
const JOINT := 2.8                  # seconds the diver needs
const SHORT_HANDED := 0.85          # a job done without the man who does it
const WAKE := 6.5
const WARNING := 3.5

const IDLE := {"move": 0.0, "winch": 0.0, "work": false}
const JOINT_LINES: Array[Array] = [
	[FINN, "Joint's made! That's one."], [DUTCH, "Two. Keep that hand steady."],
	[MATEO, "Three down. Good iron."], [FINN, "Four! Look at her go."],
	[DUTCH, "Five. That's a day's work."], [FINN, "Six! There's no more trench dug!"]]

var rng := RandomNumberGenerator.new()
var pace := 1.0
var day := DAY
var clock := DAY
var time := 0.0
var over := false

var laid := 0
var spares := 2
var cracked := 0
var phase := &"swing"               # swing (next one coming), lower, seated, away
var wait := 0.0
var broken := false                 # the one on the hook is cracked
var knocks := 0                     # on this length
var joint := 0.0

var bx := 0.0                       # the barge
var bv := 0.0
var x := 0.0                        # the pipe on the hook
var y := 0.0
var vx := 0.0
var rope := 0.0
var rope_v := 0.0
var heave := 0.0                    # the barge riding up and down

var steamers: Array[float] = []     # when each wake arrives
var wake := 0.0
var mud: Array[Vector4] = []        # x, y, radius, thickness

var _met := 0                       # steamers already past
var _swell := 0.0
var _hush := 0.0                    # after a knock
var _settle := 0.0                  # after a thud
var _said := {}
var _winch := 1.0
var _haul := 1.0
var _hands := 1.0


func _init(cfg: MinigameConfig) -> void:
	if cfg.seed != 0:
		rng.seed = cfg.seed
	else:
		rng.randomize()
	pace = JobScreen.help(cfg, "pace")
	day = clampf(DAY * JobScreen.help(cfg, "shift"), 60.0, LONGEST_DAY)
	clock = day
	spares = SPARES[clampi(cfg.get_int("stores", 1), 0, 2)]
	_winch = 1.0 if JobScreen.is_here(cfg, DUTCH) else SHORT_HANDED
	_haul = 1.0 if JobScreen.is_here(cfg, MATEO) else SHORT_HANDED
	_hands = pace * (1.0 if JobScreen.is_here(cfg, FINN) else SHORT_HANDED)
	steamers = [day * rng.randf_range(0.37, 0.45), day * rng.randf_range(0.70, 0.79)]
	_swell = rng.randf_range(0.0, TAU)
	bx = target().x + rng.randf_range(60.0, 130.0)
	_next_pipe(2.0)


func result(id: StringName) -> MinigameResult:
	return MinigameResult.make(id, laid, tier())


func tier() -> StringName:
	return &"strong" if laid >= GOOD else (&"fair" if laid >= FAIR else &"poor")


# ------------------------------------------------------------------ the bay

## The trench floor, sloping down toward the channel.
static func bed(at: float) -> float:
	return 580.0 + 200.0 * smoothstep(-200.0, 1000.0, at)


## Where the middle of a pipe rests, and how it tilts there.
static func rest(at: float) -> float:
	return (bed(at - LEN * 0.5) + bed(at + LEN * 0.5)) * 0.5 - R


static func lie(at: float) -> float:
	return atan2(bed(at + LEN * 0.5) - bed(at - LEN * 0.5), LEN)


## Where the pipe on the hook belongs.
func target() -> Vector2:
	var at := (laid + 0.5) * LEN
	return Vector2(at, rest(at))


## How far she hangs above the trench floor.
func height() -> float:
	return rest(x) - y


## px a second at the surface: runs in, stands slack, then runs out harder.
func tide() -> float:
	var u := time / day
	var run := lerpf(34.0, 0.0, smoothstep(0.0, 0.32, u)) if u < 0.4 else -66.0 * smoothstep(0.4, 1.0, u)
	return run + 7.0 * sin(time * 0.5 + _swell)


func tide_at(depth: float) -> float:
	return 0.0 if depth < 0.0 else tide() * lerpf(1.0, 0.45, clampf(depth / 700.0, 0.0, 1.0))


## What the diver wants of the barge crew, as a direction. Zero: hold as you are.
func signal_from_below() -> Vector2:
	if phase == &"seated":
		return Vector2.ZERO if absf(bx - x) < 26.0 else Vector2(signf(x - bx), 0)
	if phase != &"lower" or height() > 330.0:
		return Vector2.ZERO
	if wake > 0.8 and height() < 90.0:
		return Vector2.UP
	var off := x - target().x
	if off < 14.0 and height() > LEVEL:
		return Vector2.RIGHT
	if off > 95.0:
		return Vector2.LEFT
	return Vector2.DOWN if height() > 9.0 else Vector2.LEFT


# ------------------------------------------------------------------ one step

func step(dt: float, inp: Dictionary) -> void:
	if over:
		return
	time += dt
	clock -= dt
	if clock <= 0.0 or laid >= MOST:
		over = true
		happened.emit(&"whistle", 1.0)
		return
	_hush = maxf(0.0, _hush - dt)
	_settle = maxf(0.0, _settle - dt)
	_call_the_tide()
	var before := heave
	_steamer(dt)
	_drift_mud(dt)
	_move_barge(dt, inp)
	match phase:
		&"swing":
			wait -= dt
			x = bx
			y = BOOM + rope + heave
			if wait <= 0.0:
				phase = &"lower"
		&"away":
			wait -= dt
			rope = move_toward(rope, -BOOM - 66.0, 420.0 * dt)
			x = move_toward(x, bx, 220.0 * dt)
			y = minf(BOOM + rope + heave, rest(x))
			if wait <= 0.0:
				_next_pipe(0.7)
		&"lower":
			_lower(dt, inp, (heave - before) / dt)
		&"seated":
			_make_joint(dt, inp)


func _next_pipe(delay: float) -> void:
	phase = &"swing"
	wait = delay
	broken = false
	knocks = 0
	joint = 0.0
	rope = -BOOM - 66.0
	rope_v = 0.0
	x = bx
	vx = 0.0
	y = BOOM + rope


func _call_the_tide() -> void:
	if time > day * 0.27:
		_say_once(&"slack", DUTCH, "Slack water! Now's your time.")
	if time > day * 0.52:
		_say_once(&"turn", DUTCH, "Tide's turning. She'll pull the other way now.")
	if clock < 25.0:
		_say_once(&"late", MATEO, "Tide's running hard. One more, maybe.")


func _say_once(key: StringName, who: int, text: String, urgent := false) -> void:
	if not _said.has(key):
		_said[key] = true
		called.emit(who, text, urgent)


func _steamer(dt: float) -> void:
	if _met < steamers.size():
		if time > steamers[_met] - WARNING:
			_say_once(StringName("steamer%d" % _met), MATEO, "Steamer's wake coming! Keep her off the bottom!", true)
		if time > steamers[_met]:
			_met += 1
			wake = WAKE
			happened.emit(&"horn", 1.0)
	wake = maxf(0.0, wake - dt)
	var rough := smoothstep(0.0, 1.5, wake) * smoothstep(WAKE, WAKE - 1.0, wake)
	heave = 3.0 * sin(time * 1.3) + 26.0 * rough * sin(time * 2.9)


func _drift_mud(dt: float) -> void:
	for i in range(mud.size() - 1, -1, -1):
		mud[i] += Vector4(tide_at(700.0) * 0.5, -3.0, 9.0, -0.17) * dt
		if mud[i].w <= 0.0:
			mud.remove_at(i)


## Hauled along its moorings, and shoved by the tide.
func _move_barge(dt: float, inp: Dictionary) -> void:
	var home := target().x
	# the crew brings her along to the next place while you wait for a pipe
	var move: float = clampf((home + 85.0 - bx) / 40.0, -1.0, 1.0) if phase == &"away" else inp.move
	bv += (move * 150.0 * _haul - (bv - tide() * 0.32) * 1.25) * dt
	bx += bv * dt
	if absf(bx - home) > FAR:
		bx = clampf(bx, home - FAR, home + FAR)
		bv = 0.0


func _lower(dt: float, inp: Dictionary, lift: float) -> void:
	# the winch takes hold slowly and stops quickly, so a tap moves her a hair
	var want: float = inp.winch * 185.0 * _winch
	var gathering := absf(want) > absf(rope_v) and want * rope_v >= 0.0
	rope_v = move_toward(rope_v, want, (GATHER if gathering else 620.0) * dt)
	rope = clampf(rope + rope_v * dt, -BOOM - 90.0, 1300.0)
	var dry := y <= -R
	vx += (1500.0 / maxf(rope, 120.0) * (bx - x) - (0.25 if dry else DRAG) * (vx - tide_at(y))) * dt
	x += vx * dt
	y = BOOM + rope + heave
	if dry and y > -R:
		happened.emit(&"splash", 1.0)
	_meet_the_line(rope_v + lift)
	if phase == &"lower":
		_meet_the_floor(dt, rope_v + lift)
	y = minf(y, rest(x))


## The last pipe laid: slide into its socket, bump it, or come down on top.
func _meet_the_line(falling: float) -> void:
	var t := target()
	var off := x - t.x
	if off >= 0.0:
		return
	var beside := y > t.y - 2.0 * R + 4.0 - 0.25 * off
	if off > -REACH and beside:
		x = t.x
		var speed := -vx
		if rest(x) - y > LEVEL:
			_knock(maxf(speed, 30.0) * 1.2, "Too high! Down a hair.")
		elif speed > SOFT:
			_knock(speed, "Easy! Ease her in.")
		else:
			phase = &"seated"
			joint = 0.0
			y = t.y
			vx = 0.0
			rope = t.y - BOOM
			rope_v = 0.0
			happened.emit(&"kiss", 1.0)
			called.emit(FINN, "She's in the socket! Hold her there!", false)
			return
		vx = absf(vx) * 0.35 + 10.0
	elif off <= -REACH and y > rest(x) - 2.0 * R:
		y = rest(x) - 2.0 * R
		rope = y - BOOM - heave
		rope_v = minf(rope_v, 0.0)
		if falling > 25.0:
			_knock(falling, "You're on top of the line! Up, and bring her right.")


func _meet_the_floor(dt: float, falling: float) -> void:
	var floor_y := rest(x)
	if y <= floor_y:
		return
	if falling > 62.0 and _settle <= 0.0:
		_settle = 0.8
		mud.append(Vector4(x, floor_y + 6.0, 60.0 + falling * 0.45, clampf(falling / 120.0, 0.5, 1.25)))
		happened.emit(&"thud", falling / 120.0)
		if falling > 150.0:
			_knock(falling * 0.75, "That was the bottom! Go gentle.")
		else:
			_say_once(&"mud", FINN, "Mud's up. The diver can't see. Watch his signals.")
	y = floor_y
	rope = minf(rope, floor_y - BOOM - heave + 3.0)
	rope_v = minf(rope_v, 0.0)
	vx *= exp(-2.2 * dt)


func _knock(power: float, words: String) -> void:
	if _hush > 0.0 or phase != &"lower":
		return
	_hush = 1.0
	knocks += 1
	happened.emit(&"clang", clampf(power / HARD, 0.3, 1.3))
	mud.append(Vector4(x - 60.0, y + 20.0, 60.0, 0.6))
	if power <= HARD and knocks < KNOCKS:
		called.emit(FINN, words, true)
		return
	cracked += 1
	broken = true
	phase = &"away"
	happened.emit(&"crack", 1.0)
	if spares > 0:
		spares -= 1
		wait = 3.2
		called.emit(DUTCH, "Cracked her! Bring the spare.", true)
	else:
		wait = 6.0
		called.emit(DUTCH, "Cracked, and no spares. Wait on the shore boat.", true)


func _make_joint(dt: float, inp: Dictionary) -> void:
	if absf(bx - x) > PULL:
		phase = &"lower"
		joint = 0.0
		vx = 20.0
		x += 26.0
		y = rest(x)
		mud.append(Vector4(x - 70.0, y, 70.0, 0.8))
		happened.emit(&"thud", 0.6)
		called.emit(FINN, "Barge dragged her out! Ease her back.", true)
		return
	if inp.work:
		joint += dt / JOINT * _hands
	if joint >= 1.0:
		laid += 1
		phase = &"away"
		wait = 3.0
		happened.emit(&"made", 1.0)
		called.emit(JOINT_LINES[laid - 1][0], JOINT_LINES[laid - 1][1], false)
