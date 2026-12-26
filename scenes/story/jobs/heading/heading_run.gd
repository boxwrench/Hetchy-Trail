class_name HeadingRun
extends RefCounted
## The rules of one shift in the heading. No drawing and no input: hand step()
## what the player is doing and read the state back. All numbers are invented.
##
## Two men carry the risk. Dutch tends the shots, so he is last out and may
## stumble. Mateo sounds the roof, so he stands under the worst of it.

signal called(who: int, text: String, urgent: bool)   ## a crewman speaks
signal marked(x: float, text: String, tone: StringName)   ## words over a spot
signal happened(kind: StringName, x: float)        ## for sound and flying rock

const DUTCH := 0
const MATEO := 1
const FINN := 2

const BAY := 90.0                   # px between timber sets
const PX_FT := 10.0
const ROOF := 310.0
const FLOOR := 500.0
const START_FACE := 900.0
const SHIFT := 148.0
const LONGEST_SHIFT := 171.0        # leaves room for a last fuse and the closing beat
const SAFE := 420.0                 # px from the face that a blast reaches
const FUSE := 6.0
const POWDER_FT: Array[float] = [8.0, 12.0, 16.0]
const TIMBERS := 9
const MOST_HOLES := 6
const HOLE_REACH := 27.0            # px of face each hole breaks, up and down
const FACE_REACH := 75.0
const GOOD_FEET := 65.0
const FAIR_FEET := 25.0

## What the player is doing. "powder" is -1 when not choosing.
const IDLE := {"move": 0.0, "aim": 0.0, "work": false, "use": false, "light": false, "shout": false, "powder": -1}

var rng := RandomNumberGenerator.new()
var pace := 1.0
var clock := SHIFT
var over := false
var knocked_out := false
var mishaps: Array[StringName] = []

var face_x := START_FACE
## {crack, rate, timber, rubble}, one for each BAY from x = 0.
var bays: Array[Dictionary] = []
var muck := 0.0                     # feet of broken rock still to clear
var muck_total := 1.0
var muck_x0 := START_FACE
## {y, depth, bad}
var holes: Array[Dictionary] = []
var seams: Array[float] = []
var powder := 1
var timbers := TIMBERS
var fuse := -1.0
var rounds := 0

var heat := 0.0
var jam := 0.0
var drilling := false
var working := false
var px := 780.0
var pdir := 1.0
var pmove := 0.0
var aim := 405.0
var hp := 2
var stun := 0.0
var setting := 0.0
var helping := 0.0
var shout := 0.0
## {who, x, state (ok, down, out), trip, mv, dir}
var crew: Array[Dictionary] = []


func _init(cfg: MinigameConfig) -> void:
	if cfg.seed != 0:
		rng.seed = cfg.seed
	else:
		rng.randomize()
	pace = JobScreen.help(cfg, "pace")
	clock = clampf(SHIFT * JobScreen.help(cfg, "shift") + cfg.get_int("bonus_seconds", 0), 60.0, LONGEST_SHIFT)
	timbers = roundi(TIMBERS * JobScreen.help(cfg, "stores")) + cfg.get_int("extra_timber", 0)
	for i in 10:
		bays.append({"crack": 0.0, "rate": 0.0, "timber": true, "rubble": 0.0})
	for who in 3:
		if JobScreen.is_here(cfg, who):
			crew.append({"who": who, "x": 700.0 - who * 50.0, "state": &"ok", "trip": -1.0, "mv": 0.0, "dir": 1.0})
	_new_seams()


func result(id: StringName) -> MinigameResult:
	var r := MinigameResult.make(id, int(feet()), tier())
	r.mishaps.assign(mishaps)
	return r


## Strong needs the footage, a crew that all walked out, and you on your feet.
func tier() -> StringName:
	if knocked_out or feet() < FAIR_FEET:
		return &"poor"
	return &"strong" if feet() >= GOOD_FEET and mishaps.is_empty() else &"fair"


func feet() -> float:
	return (face_x - START_FACE) / PX_FT


func bay_at(x: float) -> int:
	return clampi(int(floor(x / BAY)), 0, bays.size() - 1)


## The bay you can timber from here: this one, or the one within arm's reach.
func reach_bay() -> int:
	var i := bay_at(px)
	return bay_at(px + 45.0) if bays[i].timber else i


func at_face() -> bool:
	return px > face_x - FACE_REACH


## The hole the drill would go on with, or an empty dictionary.
func aimed_hole() -> Dictionary:
	for h in holes:
		if absf(h.y - aim) < 15.0:
			return h
	return {}


func blast_ready() -> bool:
	return holes.any(func(h): return h.depth > 0.3)


func on_seam(y: float) -> bool:
	return seams.any(func(s): return absf(s - y) < 14.0)


## The man himself, or an empty dictionary when he is laid up or hurt.
func man(who: int) -> Dictionary:
	for c in crew:
		if c.who == who and c.state != &"out":
			return c
	return {}


func has(who: int) -> bool:
	return not man(who).is_empty()


func fallen() -> Dictionary:
	for c in crew:
		if c.state == &"down":
			return c
	return {}


# ------------------------------------------------------------------ one step

func step(dt: float, inp: Dictionary) -> void:
	if over:
		return
	var before := clock
	clock -= dt
	if before > 30.0 and clock <= 30.0:
		called.emit(FINN, "Thirty seconds to the whistle!", false)
	drilling = false
	working = false
	pmove = 0.0
	stun = maxf(0.0, stun - dt)
	jam = maxf(0.0, jam - dt)
	shout = maxf(0.0, shout - dt)
	if inp.powder >= 0 and fuse < 0.0:
		powder = inp.powder
	if stun <= 0.0:
		_player(dt, inp)
	if not drilling:
		heat = maxf(0.0, heat - dt * (0.75 if has(DUTCH) else 0.5) * pace)
	_crew(dt)
	_roof(dt)
	if fuse > 0.0:
		fuse -= dt
		if fuse <= 0.0:
			_explode()
	if not over and clock <= 0.0 and fuse <= 0.0:
		over = true
		happened.emit(&"whistle", px)


func _player(dt: float, inp: Dictionary) -> void:
	var down := fallen()
	if inp.use and not down.is_empty() and absf(down.x - px) < 55.0:
		helping += dt
		working = true
		if helping > 0.45:
			helping = 0.0
			down.state = &"ok"
			down.trip = -1.0
			called.emit(down.who, "I'm up! Go, go!", false)
		return
	helping = 0.0
	var b := bays[reach_bay()]
	if inp.use and not b.timber and timbers > 0 and fuse < 0.0:
		_set_timber(dt, b)
		return
	setting = 0.0
	b = bays[bay_at(px)]
	if inp.shout and shout <= 0.0 and fuse < 0.0:
		shout = 3.2
		for bay in bays:
			if timbers == 0 and not bay.timber and bay.crack > 0.5:
				bay.shunned = true
		marked.emit(px, "GET BACK!", &"warn")
		happened.emit(&"yell", px)
	if inp.work and fuse < 0.0:
		if muck > 0.0 and px > muck_x0 - 45.0:
			muck = maxf(0.0, muck - dt * 2.6)
			working = true
		elif b.rubble > 0.0:
			b.rubble = maxf(0.0, b.rubble - dt * 2.6)
			working = true
		elif muck <= 0.0 and at_face():
			_drill(dt)
	if at_face() and fuse < 0.0:
		aim = clampf(aim + inp.aim * dt * 170.0, ROOF + 12, FLOOR - 14)
		if inp.light and blast_ready():
			_light_fuse()
	if not drilling and inp.move != 0.0:
		pmove = inp.move
		pdir = signf(pmove)
		var slow: bool = b.rubble > 0.0 or (muck > 0.0 and px > muck_x0)
		px = clampf(px + pmove * (130.0 if slow else 235.0) * dt, face_x - 1100.0, face_x - 34.0)


func _set_timber(dt: float, b: Dictionary) -> void:
	setting += dt * pace / (1.1 if has(MATEO) else 2.2)
	working = true
	if setting < 1.0:
		return
	setting = 0.0
	timbers -= 1
	b.timber = true
	b.crack = minf(b.crack, 0.5)
	happened.emit(&"set", px)
	marked.emit(px, "SET'S IN", &"plain")
	if timbers == 0:
		called.emit(MATEO, "That's the last of the timber!", false)


func _drill(dt: float) -> void:
	if jam > 0.0:
		return
	pdir = 1.0
	var hole := aimed_hole()
	if hole.is_empty():
		if holes.size() >= MOST_HOLES:
			return
		hole = {"y": aim, "depth": 0.0, "bad": on_seam(aim)}
		if hole.bad:
			called.emit(DUTCH, "That's a bad seam! The roof won't like it.", false)
		holes.append(hole)
	if hole.depth >= 1.0:
		return
	drilling = true
	# A hot bit cuts faster. Riding just under the red line is the skill.
	hole.depth = minf(1.0, hole.depth + dt * (0.32 + 0.62 * heat))
	heat += dt * (0.42 if has(DUTCH) else 0.55)
	if hole.depth >= 1.0:
		happened.emit(&"clink", face_x)
	if heat >= 1.0:
		heat = 0.55
		jam = 1.6
		happened.emit(&"clink", face_x)
		called.emit(DUTCH, "Bit's seized! Let it cool.", false)


func _light_fuse() -> void:
	fuse = FUSE
	marked.emit(px, "FIRE IN THE HOLE!", &"warn")
	happened.emit(&"yell", px)
	var dutch := man(DUTCH)
	if not dutch.is_empty() and rng.randf() < 0.6:
		dutch.trip = dutch.x - rng.randf_range(70.0, 170.0)


func _explode() -> void:
	fuse = -1.0
	rounds += 1
	var broken := 0
	for i in 19:
		var y := ROOF + 5.0 + i * 10.0
		if holes.any(func(h): return h.depth > 0.3 and absf(h.y - y) < HOLE_REACH):
			broken += 1
	var depth := 0.0
	var n := 0
	var bad := 0
	for h in holes:
		if h.depth > 0.3:
			depth += h.depth
			n += 1
			bad += int(h.bad)
	var ft: float = POWDER_FT[powder] * (broken / 19.0) * (depth / maxf(1.0, n))
	var old := face_x
	happened.emit(&"blast", old)
	var dutch := man(DUTCH)
	if not dutch.is_empty() and dutch.x > old - SAFE + 30.0:
		_hurt_crew(dutch, &"caught_by_blast")
	if px > old - SAFE + 20.0:
		_hurt_me()
	var had := feet()
	face_x += ft * PX_FT
	for i in range(maxi(0, bays.size() - 4), bays.size()):
		if not bays[i].timber:
			bays[i].crack += 0.08 * (powder + 1)
	while bays.size() * BAY < face_x:
		var badness := 0.22 * powder + 0.35 * bad + rng.randf() * 0.5
		bays.append({"crack": 0.08 + badness * 0.22, "rate": 0.008 + badness * 0.045, "timber": false, "rubble": 0.0})
	muck = ft
	muck_total = maxf(1.0, ft)
	muck_x0 = old - 20.0
	holes = []
	heat = 0.0
	_new_seams()
	marked.emit(old - 100, "+%d FT" % roundi(ft), &"good")
	if had < GOOD_FEET and feet() >= GOOD_FEET and not over:
		called.emit(FINN, "That's good footage! Now keep the roof up!", false)


func _new_seams() -> void:
	seams = [rng.randf_range(ROOF + 25, ROOF + 85), rng.randf_range(ROOF + 105, FLOOR - 25)]


func _crew(dt: float) -> void:
	var spot := 0
	for c in crew:
		c.mv = 0.0
		if c.state != &"ok":
			continue
		spot += 1
		var run := fuse > 0.0 or shout > 0.0
		var goal := _goal(c.who, spot)
		var d: float = goal - c.x
		if absf(d) > 6.0:
			c.dir = signf(d)
			c.mv = c.dir
			c.x += c.dir * minf(absf(d), (185.0 if run else 120.0 * pace) * dt)
		else:
			c.dir = 1.0
		if muck > 0.0 and not run and c.x > muck_x0 - 60.0 and c.mv == 0.0:
			muck = maxf(0.0, muck - dt * (0.95 if c.who == FINN else 0.4) * pace)
		if fuse > 0.0 and c.trip > 0.0 and c.x <= c.trip:
			c.state = &"down"
			c.mv = 0.0
			if has(FINN) or has(MATEO):
				called.emit(FINN if has(FINN) else MATEO, "Dutch is down! Haul him up!", true)
			else:
				called.emit(DUTCH, "I'm down! Give me a hand up!", true)
			happened.emit(&"yell", c.x)


## Mateo keeps out from under a roof he has been called back from.
func _goal(who: int, spot: int) -> float:
	var goal := _wanted(who, spot)
	if who == MATEO:
		for i in range(bay_at(goal), -1, -1):
			if bays[i].get("shunned", false):
				goal = minf(goal, i * BAY - 20.0)
	return goal


func _wanted(who: int, spot: int) -> float:
	if fuse > 0.0:
		return face_x - SAFE - 50.0 - spot * 36.0
	if shout > 0.0:
		return face_x - 330.0 - spot * 36.0
	if who == MATEO:
		var worst := worst_bay()
		if worst >= 0 and bays[worst].crack > 0.35:
			return minf((worst + 0.35) * BAY, face_x - 50.0)
	if muck > 0.0:
		return lerpf(muck_x0 - 10.0, face_x - 40.0, spot / 4.0)
	return face_x - 110.0 - spot * 42.0


## The untimbered bay nearest to falling, or -1.
func worst_bay() -> int:
	var worst := -1
	for i in bays.size():
		if not bays[i].timber and (worst < 0 or bays[i].crack > bays[worst].crack):
			worst = i
	return worst


func _roof(dt: float) -> void:
	for i in bays.size():
		var b := bays[i]
		if b.timber:
			continue
		var before: float = b.crack
		b.crack += b.rate * dt
		if before < 0.7 and b.crack >= 0.7:
			happened.emit(&"groan", (i + 0.5) * BAY)
			called.emit(MATEO, "Roof's working! Get a set under it!" if timbers > 0 else "Roof's working, and no timber! Shout us back!", false)
		if b.crack >= 1.0:
			_fall(i)


func _fall(i: int) -> void:
	bays[i].crack = 0.12
	bays[i].rate = 0.004
	bays[i].rubble = 4.0
	bays[i].shunned = false
	happened.emit(&"fall", (i + 0.5) * BAY)
	var mateo := man(MATEO)
	if not mateo.is_empty() and bay_at(mateo.x) == i:
		_hurt_crew(mateo, &"roof_fall")
	if bay_at(px) == i:
		_hurt_me()


## Only one man is ever hurt in a shift. After that it is a near thing.
func _hurt_crew(c: Dictionary, mishap: StringName) -> void:
	if not mishaps.is_empty():
		c.x = maxf(c.x - 100.0, 0.0)
		c.state = &"ok"
		c.trip = -1.0
		called.emit(c.who, "That was too close! Watch us, will you?", false)
		return
	c.state = &"out"
	mishaps.append(mishap)
	happened.emit(&"yell", c.x)
	if mishap == &"caught_by_blast":
		called.emit(MATEO, "Dutch was too close! Get him out to the doctor!", true)
	else:
		called.emit(DUTCH, "The roof caught Mateo! Get him out to the doctor!", true)


func _hurt_me() -> void:
	hp -= 1
	stun = 1.1
	px = maxf(px - 60.0, face_x - 1000.0)
	marked.emit(px, "YOU'RE HURT!", &"warn")
	if hp <= 0:
		knocked_out = true
		over = true
		happened.emit(&"whistle", px)
